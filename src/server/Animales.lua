-- Animales salvajes del Sendero de Zonas: aparecen, pasean, se asustan con el ¡POP!
-- y corren hacia el jugador. Si la especie tiene rig (Rigs.lua) se arma con ModeloAnimal (mallas reales
-- o bloques de respaldo, animado por el cliente); si no, con el modelo de prototipo.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotos = require(script.Parent.Remotos)
local Mapa = require(script.Parent.Mapa)
local ModeloAnimal = require(script.Parent.ModeloAnimal)

local M = Config.Mapa
local rng = Random.new()

type Salvaje = {
	Modelo: Model,
	Especie: string,
	Zona: number,
	Destino: Vector3,
	Reservado: boolean,
	Pausa: number?,
	Estrella: boolean?,
}

local Animales = {}
local salvajes: { Salvaje } = {}

local function parte(nombre: string, tam: Vector3, color: Color3, padre: Instance): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Size = tam
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = padre
	return p
end

-- Brillo de rareza y de mutación (para que den ganas de apuntarles).
local function adornos(modelo: Model, cuerpo: BasePart, especieId: string, escala: number, mut: any)
	local rareza = Config.Rarezas[Config.Animales[especieId].Rareza]
	if mut and mut.Id ~= "Ninguna" then
		local brillo = Instance.new("Sparkles")
		brillo.SparkleColor = mut.Color
		brillo.Parent = cuerpo
	end
	if rareza.Orden >= 3 then
		local luz = Instance.new("PointLight")
		luz.Color = rareza.Color
		luz.Range = 10 * escala
		luz.Brightness = 2
		luz.Parent = cuerpo
	end
	if rareza.Orden >= 4 then
		local h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineColor = rareza.Color
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = modelo
	end
end

-- Modelo de un animal. Mira hacia -Z (frente de Roblox); la base (pies) queda en el origen del pivote.
function Animales.Modelo(especieId: string, escala: number, mutacionId: string?): Model
	local mut = mutacionId and Formulas.PorId(Config.Mutaciones, mutacionId)
	if ModeloAnimal.TieneRig(especieId) then
		local colorMut = (mut and mut.Id ~= "Ninguna") and mut.Color or nil
		local modelo = ModeloAnimal.Crear(especieId, escala, colorMut)
		local cuerpo = modelo:FindFirstChild("Cuerpo")
		local host = cuerpo and cuerpo:FindFirstChild("Host") :: BasePart?
		adornos(modelo, host or modelo.PrimaryPart :: BasePart, especieId, escala, mut)
		return modelo
	end
	return Animales.ModeloBloques(especieId, escala, mutacionId)
end

-- Modelo de prototipo (especies que aún no tienen rig): cuerpo, cabeza, 4 patas y ojos.
function Animales.ModeloBloques(especieId: string, escala: number, mutacionId: string?): Model
	local especie = Config.Animales[especieId]
	local mut = mutacionId and Formulas.PorId(Config.Mutaciones, mutacionId)
	local colorCuerpo = (mut and mut.Color) or especie.Color
	local colorCabeza = (mut and mut.Color) and especie.Color or especie.Cabeza
	local e = escala

	local modelo = Instance.new("Model")
	modelo.Name = especieId
	local cuerpo = parte("Cuerpo", Vector3.new(2.2, 1.6, 3) * e, colorCuerpo, modelo)
	cuerpo.CFrame = CFrame.new(0, 1.9 * e, 0)
	local cabeza = parte("Cabeza", Vector3.new(1.8, 1.7, 1.7) * e, colorCabeza, modelo)
	cabeza.CFrame = CFrame.new(0, 2.9 * e, -1.6 * e)
	for _, ox in ipairs({ -0.7, 0.7 }) do
		local ojo = parte("Ojo", Vector3.new(0.35, 0.45, 0.1) * e, Color3.fromRGB(30, 30, 40), modelo)
		ojo.CFrame = CFrame.new(ox * 0.6 * e, 3.05 * e, -2.46 * e)
	end
	for i, pos in ipairs({ Vector3.new(-0.7, 0, -0.9), Vector3.new(0.7, 0, -0.9), Vector3.new(-0.7, 0, 0.9), Vector3.new(0.7, 0, 0.9) }) do
		local pata = parte("Pata" .. i, Vector3.new(0.6, 1.1, 0.6) * e, especie.Color:Lerp(Color3.new(0, 0, 0), 0.25), modelo)
		pata.CFrame = CFrame.new(pos.X * e, 0.55 * e, pos.Z * e)
	end
	-- pivote en los pies
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Size = Vector3.new(0.2, 0.2, 0.2)
	base.Transparency = 1
	base.Anchored = true
	base.CanCollide = false
	base.CanQuery = false
	base.CanTouch = false
	base.CFrame = CFrame.new()
	base.Parent = modelo
	modelo.PrimaryPart = base
	adornos(modelo, cuerpo, especieId, e, mut)
	modelo:SetAttribute("Especie", especieId)
	return modelo
end

local function etiqueta(modelo: Model, especieId: string)
	local especie = Config.Animales[especieId]
	local rareza = Config.Rarezas[especie.Rareza]
	local gui = Instance.new("BillboardGui")
	gui.Name = "Etiqueta"
	gui.Size = UDim2.fromOffset(140, 34)
	local _, tam = modelo:GetBoundingBox()
	gui.StudsOffset = Vector3.new(0, tam.Y + 1.2, 0)
	gui.MaxDistance = rareza.Orden >= 3 and 220 or 70
	gui.Parent = modelo.PrimaryPart
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = rareza.Color
	t.TextStrokeTransparency = 0.3
	t.Text = (rareza.Orden >= 3 and "★ " or "") .. especie.Nombre
	t.Parent = gui
end

local function puntoEnZona(zona: number): Vector3
	local z = Config.Zonas[zona]
	return Vector3.new(rng:NextNumber(-M.CampoX + 6, M.CampoX - 6), 1 - M.Bajada, rng:NextNumber(z.ZDesde + 4, z.ZHasta - 4))
end

local function elegirEspecie(zona: number): string
	local lista = Config.Zonas[zona].Animales
	local total = 0
	for _, par in ipairs(lista) do
		total += par[2]
	end
	local r = rng:NextNumber() * total
	for _, par in ipairs(lista) do
		r -= par[2]
		if r <= 0 then
			return par[1]
		end
	end
	return lista[1][1]
end

-- Probabilidad de que en esa zona aparezca esa especie (para el "1 en X").
function Animales.ProbEspecie(zona: number, especieId: string): number
	local total, w = 0, 0
	for _, par in ipairs(Config.Zonas[zona].Animales) do
		total += par[2]
		if par[1] == especieId then
			w = par[2]
		end
	end
	return total > 0 and w / total or 0
end

local function aparecer(zona: number, forzada: string?, estrella: boolean?)
	local especie = forzada or elegirEspecie(zona)
	local modelo = Animales.Modelo(especie, estrella and 1.4 or 1, estrella and "Dorado" or nil)
	etiqueta(modelo, especie)
	if estrella then
		local cuerpo = modelo.PrimaryPart :: BasePart
		local brillo = Instance.new("Sparkles")
		brillo.SparkleColor = Color3.fromRGB(255, 230, 90)
		brillo.Parent = cuerpo
		local h = Instance.new("Highlight")
		h.FillColor = Color3.fromRGB(255, 220, 80)
		h.FillTransparency = 0.6
		h.OutlineColor = Color3.fromRGB(255, 255, 255)
		h.Parent = modelo
		local et = modelo.PrimaryPart:FindFirstChild("Etiqueta") :: BillboardGui?
		if et then
			et.MaxDistance = 400
			et.AlwaysOnTop = true
			local tl = et:FindFirstChildOfClass("TextLabel")
			if tl then
				tl.Text = "⭐ " .. tl.Text .. " ⭐"
			end
		end
		modelo:SetAttribute("Estrella", true)
	end
	local pos = puntoEnZona(zona)
	modelo:PivotTo(CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	modelo:SetAttribute("Anim", "caminar")
	modelo.Parent = Mapa.Carpeta("Animales")
	table.insert(salvajes, {
		Modelo = modelo,
		Especie = especie,
		Zona = zona,
		Destino = puntoEnZona(zona),
		Reservado = false,
		Estrella = estrella,
	})
end

-- Animal Estrella: uno de los dos más raros de una zona al azar, grande y dorado (suerte x3).
-- Devuelve el nombre del animal y de la zona.
function Animales.AparecerEstrella(): (string?, string?)
	local zona = rng:NextInteger(1, #Config.Zonas)
	local lista = table.clone(Config.Zonas[zona].Animales)
	table.sort(lista, function(a, b)
		return a[2] < b[2]
	end)
	local especie = lista[rng:NextInteger(1, math.min(2, #lista))][1]
	aparecer(zona, especie, true)
	return Config.Animales[especie].Nombre, Config.Zonas[zona].Nombre
end

local function quitar(s: Salvaje)
	local i = table.find(salvajes, s)
	if i then
		table.remove(salvajes, i)
	end
	if s.Modelo then
		s.Modelo:Destroy()
	end
	if not s.Estrella then
		task.delay(M.RespawnSegundos, aparecer, s.Zona)
	end
end

-- Altura del suelo para un animal en z: el pasillo está Bajada studs más abajo que la línea. Al
-- correr hacia el jugador, en los últimos SALTO studs antes del borde da un salto para subir.
local SALTO = 3
local function suelo(z: number): number
	local borde = Config.Zonas[1].ZDesde
	if z <= borde then
		return 1
	elseif z >= borde + SALTO then
		return 1 - M.Bajada
	end
	local t = (borde + SALTO - z) / SALTO -- 0 abajo -> 1 arriba
	return 1 - M.Bajada + M.Bajada * t + 1.5 * math.sin(math.pi * t)
end

-- Mueve un modelo hacia un punto a cierta velocidad. Devuelve true si llegó.
local function avanzar(modelo: Model, hacia: Vector3, velocidad: number, dt: number): boolean
	local actual = modelo:GetPivot().Position
	local delta = Vector3.new(hacia.X - actual.X, 0, hacia.Z - actual.Z)
	local dist = delta.Magnitude
	if dist < 0.5 then
		return true
	end
	local paso = math.min(dist, velocidad * dt)
	local nueva = actual + delta.Unit * paso
	nueva = Vector3.new(nueva.X, suelo(nueva.Z), nueva.Z)
	-- el frente del modelo es -Z: mirar hacia el destino
	modelo:PivotTo(CFrame.lookAt(nueva, nueva + delta.Unit))
	return dist - paso < 0.5
end

function Animales.Iniciar()
	for zona = 1, #Config.Zonas do
		for _ = 1, Config.Zonas[zona].Cantidad or M.AnimalesPorZona do
			aparecer(zona)
		end
	end
	RunService.Heartbeat:Connect(function(dt)
		for _, s in ipairs(salvajes) do
			if not s.Reservado and s.Modelo.Parent then
				if s.Pausa then
					s.Pausa -= dt
					if s.Pausa <= 0 then
						s.Pausa = nil
						s.Modelo:SetAttribute("Anim", "caminar")
					end
				elseif avanzar(s.Modelo, s.Destino, M.VelocidadPaseo, dt) then
					s.Destino = puntoEnZona(s.Zona)
					-- a veces se queda quieto un rato (reposo o comiendo pasto)
					if rng:NextNumber() < 0.5 then
						s.Pausa = rng:NextNumber(1.5, 4)
						s.Modelo:SetAttribute("Anim", rng:NextNumber() < 0.5 and "comer" or "reposo")
					end
				end
			end
		end
	end)
end

-- El animal libre más cercano a un punto (dentro del radio).
function Animales.MasCercano(pos: Vector3, radio: number): Salvaje?
	local mejor, mejorDist = nil, radio
	for _, s in ipairs(salvajes) do
		if not s.Reservado then
			local p = s.Modelo:GetPivot().Position
			local d = Vector3.new(p.X - pos.X, 0, p.Z - pos.Z).Magnitude
			if d <= mejorDist then
				mejor, mejorDist = s, d
			end
		end
	end
	return mejor
end

-- Susto + carrera hacia el jugador. Espera hasta que llega. Devuelve true si llegó.
function Animales.Asustar(s: Salvaje, jugador: Player): boolean
	s.Reservado = true
	local modelo = s.Modelo
	modelo:SetAttribute("Anim", "susto")
	Remotos.Efectos:FireAllClients("Susto", modelo)

	-- salto de susto
	local inicio = modelo:GetPivot()
	local t = 0
	while t < 0.35 do
		t += RunService.Heartbeat:Wait()
		local y = math.sin(math.clamp(t / 0.35, 0, 1) * math.pi) * 2.5
		modelo:PivotTo(inicio + Vector3.new(0, y, 0))
	end
	modelo:PivotTo(inicio)
	task.wait(0.15)
	modelo:SetAttribute("Anim", "correr")

	-- carrera hacia el jugador
	local limite = os.clock() + 10
	local llego = false
	local raiz0 = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local velocidad = Config.Soplido.VelocidadCarrera
	if raiz0 then
		local dist = (modelo:GetPivot().Position - raiz0.Position).Magnitude
		velocidad = math.max(velocidad, dist / Config.Soplido.CarreraSegundosMax)
	end
	while os.clock() < limite do
		local dt = RunService.Heartbeat:Wait()
		local personaje = jugador.Character
		local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not raiz or not jugador.Parent then
			break
		end
		if avanzar(modelo, raiz.Position, velocidad, dt) then
			llego = true
			break
		end
		local p = modelo:GetPivot().Position
		if Vector3.new(p.X - raiz.Position.X, 0, p.Z - raiz.Position.Z).Magnitude < 3.5 then
			llego = true
			break
		end
	end
	quitar(s)
	return llego
end

return Animales
