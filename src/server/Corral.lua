-- El corral de cada jugador: cargar el animal en brazos, colocarlo en un espacio,
-- generar monedas y recogerlas. (Mochila completa: Etapa 5)
-- Lo que hay en el corral se guarda en los datos del jugador (d.Corral, cada animal con su Espacio).
-- El animal en brazos también se anota (d.EnBrazos) para que no se pierda si el servidor se cae:
-- al volver a entrar aparece en la mochila.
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
	local modelo = Animales.Modelo(datos.Especie, Config.Arte.EnBrazosEscala * (tam and tam.Escala or 1), datos.Mutacion)
	modelo.Name = "AnimalEnBrazos"
	modelo:SetAttribute("Anim", "brazos")
	modelo:PivotTo(raiz.CFrame * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.pi, 0))
	-- con rig (Motor6D) solo se suelda la base; las demás piezas cuelgan de sus articulaciones
	local conRig = modelo:GetAttribute("Familia") ~= nil
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") and (not conRig or p == modelo.PrimaryPart) then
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

-- Pone el modelo del animal en un espacio del corral.
local function mostrar(i: Info, numero: number, datos)
	local corral = Mapa.Corral(i.Indice)
	local espacio = corral and corral:FindFirstChild("Espacio_" .. numero) :: BasePart?
	if not espacio then
		return
	end
	local tam = Formulas.PorId(Config.Tamanos, datos.Tamano)
	local modelo = Animales.Modelo(datos.Especie, tam and tam.Escala or 1, datos.Mutacion)
	modelo:PivotTo(CFrame.new(espacio.Position + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, math.pi, 0))
	modelo:SetAttribute("Anim", "corral") -- el cliente alterna reposo, comer, dormir y feliz
	local _, caja = modelo:GetBoundingBox()
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(110, 28)
	gui.StudsOffset = Vector3.new(0, caja.Y + 1, 0)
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
	local i: Info = { Indice = indice, Espacios = {}, Modelos = {}, Cargando = nil, ModeloCargado = nil }
	info[jugador] = i
	jugador:SetAttribute("Cargando", false)
	-- reconstruir el corral guardado (lo que no sea válido va a la mochila)
	local d = Estado.Obtener(jugador)
	if d then
		local validos = {}
		for _, datos in ipairs(d.Corral) do
			local n = datos.Espacio
			if type(n) == "number" and n >= 1 and n <= Config.Corral.EspaciosIniciales and not i.Espacios[n] and Config.Animales[datos.Especie] then
				table.insert(validos, datos)
				mostrar(i, n, datos)
			else
				datos.Espacio = nil
				table.insert(d.Mochila, datos)
			end
		end
		d.Corral = validos
		Estado.Publicar(jugador)
	end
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
	-- el animal que llevabas en brazos se guarda en la mochila
	local d = Estado.Obtener(jugador)
	if d and i.Cargando then
		table.insert(d.Mochila, i.Cargando)
		d.EnBrazos = nil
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
		d.Atrapados += 1
		Estado.Publicar(jugador)
		Remotos.Avisar(jugador, "¡Tu corral está lleno! El animal fue a tu mochila.")
		return
	end
	i.Cargando = datos
	d.EnBrazos = datos
	d.Atrapados += 1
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

	datos.Espacio = numero
	local d = Estado.Obtener(jugador)
	if d then
		table.insert(d.Corral, datos)
		d.EnBrazos = nil
	end
	mostrar(i, numero, datos)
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
