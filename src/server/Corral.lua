-- El corral de cada jugador: cargar el animal en brazos, colocarlo en un espacio,
-- generar monedas y recogerlas. (Mochila completa: Etapa 5)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotos = require(script.Parent.Remotos)
local Mapa = require(script.Parent.Mapa)
local Estado = require(script.Parent.Estado)
local Animales = require(script.Parent.Animales)

local Corral = {}

type Info = {
	Indice: number,
	Espacios: { [number]: any }, -- datos del animal en cada espacio
	Modelos: { [number]: Model },
	Cargando: any?, -- datos del animal en brazos
	ModeloCargado: Model?,
}
local info: { [Player]: Info } = {}

local function ponerEnBrazos(jugador: Player)
	local i = info[jugador]
	if not i or not i.Cargando then
		return
	end
	if i.ModeloCargado then
		i.ModeloCargado:Destroy()
		i.ModeloCargado = nil
	end
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not raiz then
		return
	end
	local datos = i.Cargando
	local tam = Formulas.PorId(Config.Tamanos, datos.Tamano)
	local modelo = Animales.Modelo(datos.Especie, 0.7 * (tam and tam.Escala or 1), datos.Mutacion)
	modelo.Name = "AnimalEnBrazos"
	modelo:PivotTo(raiz.CFrame * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.pi, 0))
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.Massless = true
			p.CanCollide = false
			local w = Instance.new("WeldConstraint")
			w.Part0 = raiz
			w.Part1 = p
			w.Parent = p
		end
	end
	modelo.Parent = personaje
	i.ModeloCargado = modelo
end

local function cartelTexto(indice: number): TextLabel?
	local corral = Mapa.Corral(indice)
	local poste = corral and corral:FindFirstChild("Cartel")
	local gui = poste and poste:FindFirstChild("Cartel")
	return gui and gui:FindFirstChild("Texto") :: TextLabel?
end

local function espacioLibre(i: Info): number?
	for n = 1, Config.Corral.EspaciosIniciales do
		if not i.Espacios[n] then
			return n
		end
	end
	return nil
end

function Corral.Entrar(jugador: Player, indice: number)
	info[jugador] = { Indice = indice, Espacios = {}, Modelos = {}, Cargando = nil, ModeloCargado = nil }
	jugador:SetAttribute("Cargando", false)
	jugador.CharacterAdded:Connect(function()
		task.wait(0.2)
		ponerEnBrazos(jugador)
	end)
end

function Corral.Salir(jugador: Player)
	local i = info[jugador]
	if not i then
		return
	end
	for _, m in pairs(i.Modelos) do
		m:Destroy()
	end
	local corral = Mapa.Corral(i.Indice)
	for n = 1, Config.Corral.EspaciosIniciales do
		local espacio = corral and corral:FindFirstChild("Espacio_" .. n)
		if espacio then
			espacio:SetAttribute("Ocupado", false)
		end
	end
	if i.ModeloCargado then
		i.ModeloCargado:Destroy()
	end
	info[jugador] = nil
end

function Corral.EstaCargando(jugador: Player): boolean
	local i = info[jugador]
	return i ~= nil and i.Cargando ~= nil
end

-- El animal atrapado salta a los brazos del jugador (o a la mochila si el corral está lleno).
function Corral.Dar(jugador: Player, datos)
	local i = info[jugador]
	local d = Estado.Obtener(jugador)
	if not i or not d then
		return
	end
	if not espacioLibre(i) then
		table.insert(d.Mochila, datos)
		Estado.Publicar(jugador)
		Remotos.Avisar(jugador, "¡Tu corral está lleno! El animal fue a tu mochila.")
		return
	end
	i.Cargando = datos
	jugador:SetAttribute("Cargando", true)
	ponerEnBrazos(jugador)
	Remotos.Avisar(jugador, "Lleva tu animal al corral")
end

local function colocar(jugador: Player, numero: any)
	local i = info[jugador]
	if not i or not i.Cargando then
		return
	end
	if typeof(numero) ~= "number" or numero ~= math.floor(numero) or numero < 1 or numero > Config.Corral.EspaciosIniciales then
		return
	end
	if i.Espacios[numero] then
		Remotos.Avisar(jugador, "Ese espacio ya está ocupado")
		return
	end
	local corral = Mapa.Corral(i.Indice)
	local espacio = corral:FindFirstChild("Espacio_" .. numero) :: BasePart?
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not espacio or not raiz then
		return
	end
	if (raiz.Position - espacio.Position).Magnitude > 14 then
		return -- demasiado lejos (el cliente no debería permitirlo)
	end

	local datos = i.Cargando
	i.Cargando = nil
	jugador:SetAttribute("Cargando", false)
	if i.ModeloCargado then
		i.ModeloCargado:Destroy()
		i.ModeloCargado = nil
	end

	local tam = Formulas.PorId(Config.Tamanos, datos.Tamano)
	local modelo = Animales.Modelo(datos.Especie, tam and tam.Escala or 1, datos.Mutacion)
	modelo:PivotTo(CFrame.new(espacio.Position + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, math.pi, 0))
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(110, 28)
	gui.StudsOffset = Vector3.new(0, 5 * (tam and tam.Escala or 1), 0)
	gui.MaxDistance = 80
	gui.Parent = modelo.PrimaryPart
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(120, 255, 120)
	t.TextStrokeTransparency = 0.2
	t.Text = "+" .. Formulas.Dinero(datos.Ingreso) .. "/s"
	t.Parent = gui
	modelo.Parent = corral
	espacio:SetAttribute("Ocupado", true)
	i.Espacios[numero] = datos
	i.Modelos[numero] = modelo
	Remotos.Avisar(jugador, "¡" .. Config.Animales[datos.Especie].Nombre .. " ya genera +" .. Formulas.Dinero(datos.Ingreso) .. "/s!")
end

local function recoger(jugador: Player)
	local d = Estado.Obtener(jugador)
	if not d or d.Pendiente < 1 then
		return
	end
	local cantidad = math.floor(d.Pendiente)
	d.Pendiente -= cantidad
	d.Dinero += cantidad
	Estado.Publicar(jugador)
	Remotos.Avisar(jugador, "+" .. Formulas.Dinero(cantidad))
end

function Corral.Iniciar()
	Remotos.Colocar.OnServerEvent:Connect(colocar)
	Remotos.Recoger.OnServerEvent:Connect(recoger)

	task.spawn(function()
		while true do
			task.wait(Config.Corral.SegundosPorCobro)
			for _, jugador in ipairs(Players:GetPlayers()) do
				local i = info[jugador]
				local d = Estado.Obtener(jugador)
				if i and d then
					local suma = 0
					for _, datos in pairs(i.Espacios) do
						suma += datos.Ingreso
					end
					d.Pendiente += suma * Config.Corral.SegundosPorCobro
					Estado.Publicar(jugador)
					local texto = cartelTexto(i.Indice)
					if texto then
						texto.Text = "Corral de " .. jugador.DisplayName .. "\n" .. Formulas.Dinero(math.floor(d.Pendiente)) .. " por recoger"
					end
				end
			end
		end
	end)
end

return Corral
