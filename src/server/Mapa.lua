-- Construye el mapa del prototipo (bloques grises) y reparte los corrales.
-- Etapa 3 lo reemplaza por el kit de mapa estilo STUD.
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local M = Config.Mapa

local Mapa = {}
local carpeta: Folder
local corrales: { Model } = {}
local duenos: { [number]: Player? } = {}

local function bloque(nombre: string, tam: Vector3, pos: Vector3, color: Color3, padre: Instance, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = nombre
	p.Anchored = true
	p.Size = tam
	p.Position = pos
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = padre
	return p
end

local function cartel(parte: BasePart, texto: string, alto: number, color: Color3?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Cartel"
	gui.Size = UDim2.fromOffset(260, 60)
	gui.StudsOffset = Vector3.new(0, alto, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 250
	gui.Parent = parte
	local t = Instance.new("TextLabel")
	t.Name = "Texto"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.2
	t.Text = texto
	t.Parent = gui
	return t
end

function Mapa.XCorral(indice: number): number
	return (indice - (M.Corrales + 1) / 2) * M.Separacion
end

local function construirCorral(indice: number): Model
	local x = Mapa.XCorral(indice)
	local modelo = Instance.new("Model")
	modelo.Name = "Corral_" .. indice
	modelo:SetAttribute("Indice", indice)
	modelo:SetAttribute("Dueno", 0)

	local gris = Color3.fromRGB(150, 150, 155)
	local suelo = bloque("Suelo", Vector3.new(M.CorralAncho, 1, M.CorralFondo), Vector3.new(x, 0.5, M.CorralZ), Color3.fromRGB(120, 170, 100), modelo)
	modelo.PrimaryPart = suelo

	-- cerca baja (con abertura adelante)
	local mitadX, mitadZ = M.CorralAncho / 2, M.CorralFondo / 2
	bloque("CercaAtras", Vector3.new(M.CorralAncho, 2, 1), Vector3.new(x, 2, M.CorralZ - mitadZ), gris, modelo)
	bloque("CercaIzq", Vector3.new(1, 2, M.CorralFondo), Vector3.new(x - mitadX, 2, M.CorralZ), gris, modelo)
	bloque("CercaDer", Vector3.new(1, 2, M.CorralFondo), Vector3.new(x + mitadX, 2, M.CorralZ), gris, modelo)
	bloque("CercaFrenteI", Vector3.new(mitadX - 5, 2, 1), Vector3.new(x - (mitadX + 5) / 2, 2, M.CorralZ + mitadZ), gris, modelo)
	bloque("CercaFrenteD", Vector3.new(mitadX - 5, 2, 1), Vector3.new(x + (mitadX + 5) / 2, 2, M.CorralZ + mitadZ), gris, modelo)

	-- espacios para animales
	local columnas = Config.Corral.Columnas
	local filas = math.ceil(Config.Corral.EspaciosIniciales / columnas)
	for n = 1, Config.Corral.EspaciosIniciales do
		local col = (n - 1) % columnas
		local fila = math.floor((n - 1) / columnas)
		local ex = x + (col - (columnas - 1) / 2) * 9
		local ez = M.CorralZ - 4 + (fila - (filas - 1) / 2) * 10
		local espacio = bloque("Espacio_" .. n, Vector3.new(7, 0.4, 7), Vector3.new(ex, 1.2, ez), Color3.fromRGB(200, 200, 205), modelo)
		espacio:SetAttribute("Numero", n)
		-- el aviso "Colocar animal" lo crea el cliente solo en SU corral
	end

	-- cartel con el dueño y las monedas pendientes
	local poste = bloque("Cartel", Vector3.new(1, 6, 1), Vector3.new(x + mitadX - 3, 4, M.CorralZ + mitadZ - 2), Color3.fromRGB(130, 95, 60), modelo)
	cartel(poste, "Corral libre", 5)

	-- plataforma de soplado, mirando al Sendero de Zonas
	local plataforma = bloque("Plataforma", Vector3.new(12, 1, 8), Vector3.new(x, 0.6, M.PlataformaZ), Color3.fromRGB(230, 240, 255), modelo)
	cartel(plataforma, "Plataforma de soplado", 4, Color3.fromRGB(170, 220, 255))

	modelo.Parent = carpeta:FindFirstChild("Corrales")
	return modelo
end

local function construirCampo()
	local campo = Instance.new("Folder")
	campo.Name = "Sendero"
	campo.Parent = carpeta
	local ancho = M.CampoX * 2
	for i, zona in ipairs(Config.Zonas) do
		local largo = zona.ZHasta - zona.ZDesde
		local suelo = bloque("Zona_" .. zona.Id, Vector3.new(ancho, 1, largo), Vector3.new(0, 0.5, zona.ZDesde + largo / 2), zona.Color, campo, Enum.Material.Grass)
		suelo:SetAttribute("Zona", i)
		local marca = bloque("Marca_" .. zona.Id, Vector3.new(ancho, 0.2, 1.5), Vector3.new(0, 1.1, zona.ZDesde), Color3.new(1, 1, 1), campo)
		cartel(marca, zona.Nombre, 10, Color3.new(1, 1, 1))
	end
	-- franja entre plataformas y campo
	local desde = M.PlataformaZ - 6
	local hasta = Config.Zonas[1].ZDesde
	bloque("Borde", Vector3.new(ancho, 1, hasta - desde), Vector3.new(0, 0.45, (desde + hasta) / 2), Color3.fromRGB(160, 160, 160), campo)
	-- muros de tierra
	local tierra = Color3.fromRGB(140, 100, 70)
	local alto = M.ParedAlto
	bloque("MuroIzq", Vector3.new(4, alto, M.CampoZFin + 10), Vector3.new(-M.CampoX - 2, alto / 2, M.CampoZFin / 2), tierra, campo)
	bloque("MuroDer", Vector3.new(4, alto, M.CampoZFin + 10), Vector3.new(M.CampoX + 2, alto / 2, M.CampoZFin / 2), tierra, campo)
	bloque("MuroFondo", Vector3.new(ancho + 8, alto, 4), Vector3.new(0, alto / 2, M.CampoZFin + 2), tierra, campo)
end

local function construirPlaza()
	local plaza = Instance.new("Folder")
	plaza.Name = "Plaza"
	plaza.Parent = carpeta
	local suelo = bloque("Suelo", Vector3.new(80, 1, 30), Vector3.new(0, 0.5, M.CorralZ - M.CorralFondo / 2 - 20), Color3.fromRGB(215, 205, 185), plaza)
	cartel(suelo, "Plaza de las Pompas (tiendas: próximamente)", 6, Color3.fromRGB(255, 240, 200))
end

function Mapa.Construir()
	local viejo = Workspace:FindFirstChild("Mapa")
	if viejo then
		viejo:Destroy()
	end
	carpeta = Instance.new("Folder")
	carpeta.Name = "Mapa"
	carpeta.Parent = Workspace
	local c = Instance.new("Folder")
	c.Name = "Corrales"
	c.Parent = carpeta
	local a = Instance.new("Folder")
	a.Name = "Animales"
	a.Parent = carpeta
	construirCampo()
	construirPlaza()
	for i = 1, M.Corrales do
		corrales[i] = construirCorral(i)
	end
end

function Mapa.Carpeta(nombre: string): Instance
	return carpeta:FindFirstChild(nombre) :: Instance
end

function Mapa.Corral(indice: number): Model
	return corrales[indice]
end

function Mapa.Plataforma(indice: number): BasePart
	return corrales[indice]:FindFirstChild("Plataforma") :: BasePart
end

function Mapa.AsignarCorral(jugador: Player): number?
	for i = 1, M.Corrales do
		if not duenos[i] then
			duenos[i] = jugador
			local corral = corrales[i]
			corral:SetAttribute("Dueno", jugador.UserId)
			local cartelTexto = corral.Cartel:FindFirstChild("Cartel") and corral.Cartel.Cartel:FindFirstChild("Texto")
			if cartelTexto then
				cartelTexto.Text = "Corral de " .. jugador.DisplayName
			end
			jugador:SetAttribute("Corral", i)
			return i
		end
	end
	return nil
end

function Mapa.LiberarCorral(jugador: Player)
	for i = 1, M.Corrales do
		if duenos[i] == jugador then
			duenos[i] = nil
			local corral = corrales[i]
			corral:SetAttribute("Dueno", 0)
			local cartelTexto = corral.Cartel:FindFirstChild("Cartel") and corral.Cartel.Cartel:FindFirstChild("Texto")
			if cartelTexto then
				cartelTexto.Text = "Corral libre"
			end
		end
	end
end

-- Dónde aparece el jugador: sobre su plataforma, mirando al campo.
function Mapa.CFrameSalida(indice: number): CFrame
	local p = Mapa.Plataforma(indice).Position
	return CFrame.lookAt(p + Vector3.new(0, 4, 0), p + Vector3.new(0, 4, 10))
end

-- Mantiene un punto dentro del campo.
function Mapa.LimitarAlCampo(pos: Vector3): Vector3
	local primera = Config.Zonas[1]
	return Vector3.new(
		math.clamp(pos.X, -M.CampoX + 3, M.CampoX - 3),
		1,
		math.clamp(pos.Z, primera.ZDesde, M.CampoZFin - 3)
	)
end

return Mapa
