-- Construye el mapa estilo bloques y reparte los corrales.
-- Pasto a cuadros de dos tonos, muros de tierra con borde de pasto, 6 zonas con adornos,
-- corrales con Recámara de Globo, cartel para ampliar y billetes, plaza con puesto de jabones,
-- tablero de eventos y el duende Pompón. Todo con bloques (Parts): nada de la Toolbox.
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local M = Config.Mapa

local Mapa = {}
local carpeta: Folder
local corrales: { Model } = {}
local duenos: { [number]: Player? } = {}
local rng = Random.new(7)

local FUENTE = Enum.Font.FredokaOne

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

-- adorno sin colisión (no estorba a jugadores ni animales)
local function adorno(nombre: string, tam: Vector3, pos: Vector3, color: Color3, padre: Instance, material: Enum.Material?): Part
	local p = bloque(nombre, tam, pos, color, padre, material)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function cartel(parte: BasePart, texto: string, alto: number, color: Color3?, ancho: number?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Cartel"
	gui.Size = UDim2.fromOffset(ancho or 260, 60)
	gui.StudsOffset = Vector3.new(0, alto, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 250
	gui.Parent = parte
	local t = Instance.new("TextLabel")
	t.Name = "Texto"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = FUENTE
	t.TextScaled = true
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.Text = texto
	t.Parent = gui
	return t
end

-- Cartel plano pegado a una cara de un bloque (SurfaceGui).
local function letrero(parte: BasePart, cara: Enum.NormalId, texto: string, fondo: Color3, colorTexto: Color3?): TextLabel
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Letrero"
	sg.Face = cara
	sg.PixelsPerStud = 40
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.Parent = parte
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = fondo
	f.Parent = sg
	local t = Instance.new("TextLabel")
	t.Name = "Texto"
	t.Size = UDim2.fromScale(0.94, 0.9)
	t.Position = UDim2.fromScale(0.03, 0.05)
	t.BackgroundTransparency = 1
	t.Font = FUENTE
	t.TextScaled = true
	t.TextColor3 = colorTexto or Color3.new(1, 1, 1)
	t.Text = texto
	t.Parent = f
	local borde = Instance.new("UIStroke")
	borde.Thickness = 3
	borde.Parent = t
	return t
end

-- Suelo a cuadros de dos tonos.
local function cuadros(nombre: string, x0: number, x1: number, z0: number, z1: number, tonos: { Color3 }, padre: Instance, y: number?)
	local L = M.Losa
	local f = Instance.new("Folder")
	f.Name = nombre
	f.Parent = padre
	local nx = math.max(1, math.floor((x1 - x0) / L + 0.5))
	local nz = math.max(1, math.floor((z1 - z0) / L + 0.5))
	local lx, lz = (x1 - x0) / nx, (z1 - z0) / nz
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local c = tonos[((i + j) % 2) + 1]
			bloque("Losa", Vector3.new(lx, 1, lz), Vector3.new(x0 + (i + 0.5) * lx, (y or 0.5), z0 + (j + 0.5) * lz), c, f)
		end
	end
	return f
end

-- Muro de tierra a cuadros con borde de pasto arriba (a lo largo de Z).
local function muroZ(x: number, z0: number, z1: number, colores: { Color3 }, padre: Instance)
	local alto = M.ParedAlto
	local paso = 8
	local filas = math.floor(alto / paso)
	local n = math.floor((z1 - z0) / paso + 0.5)
	local lz = (z1 - z0) / n
	for i = 0, n - 1 do
		for fila = 0, filas - 1 do
			local c = colores[((i + fila) % 2) + 1]
			bloque("Muro", Vector3.new(6, paso, lz), Vector3.new(x, fila * paso + paso / 2, z0 + (i + 0.5) * lz), c, padre)
		end
		bloque("Borde", Vector3.new(7, 2, lz), Vector3.new(x, filas * paso + 1, z0 + (i + 0.5) * lz), colores[3], padre)
	end
end

local function muroX(z: number, x0: number, x1: number, colores: { Color3 }, padre: Instance)
	local alto = M.ParedAlto
	local paso = 8
	local filas = math.floor(alto / paso)
	local n = math.floor((x1 - x0) / paso + 0.5)
	local lx = (x1 - x0) / n
	for i = 0, n - 1 do
		for fila = 0, filas - 1 do
			local c = colores[((i + fila) % 2) + 1]
			bloque("Muro", Vector3.new(lx, paso, 6), Vector3.new(x0 + (i + 0.5) * lx, fila * paso + paso / 2, z), c, padre)
		end
		bloque("Borde", Vector3.new(lx, 2, 7), Vector3.new(x0 + (i + 0.5) * lx, filas * paso + 1, z), colores[3], padre)
	end
end

-- ───────────────────────────── adornos por zona

local function arbol(pos: Vector3, padre: Instance, hojas: Color3, alto: number, nieve: boolean?)
	adorno("Tronco", Vector3.new(2, alto, 2), pos + Vector3.new(0, alto / 2, 0), Color3.fromRGB(120, 80, 45), padre)
	for k = 0, 2 do
		local a = 9 - k * 2.6
		adorno("Hojas", Vector3.new(a, 3, a), pos + Vector3.new(0, alto + k * 3, 0), hojas, padre)
		if nieve then
			adorno("Nieve", Vector3.new(a - 1, 0.6, a - 1), pos + Vector3.new(0, alto + k * 3 + 1.8, 0), Color3.new(1, 1, 1), padre)
		end
	end
end

local function decorarZona(zona, padre: Instance)
	local f = Instance.new("Folder")
	f.Name = "Deco_" .. zona.Id
	f.Parent = padre
	local function punto(): Vector3
		-- a los costados del campo, dejando libre el centro (por donde vuela la burbuja)
		local lado = rng:NextNumber() < 0.5 and -1 or 1
		local x = lado * rng:NextNumber(40, M.CampoX - 10)
		local z = rng:NextNumber(zona.ZDesde + 6, zona.ZHasta - 6)
		return Vector3.new(x, 1, z)
	end
	for _ = 1, 12 do
		local p = punto()
		if zona.Deco == "flores" then
			local c = ({ Color3.fromRGB(255, 90, 140), Color3.fromRGB(255, 230, 70), Color3.fromRGB(160, 110, 255) })[rng:NextInteger(1, 3)]
			adorno("Tallo", Vector3.new(0.6, 2, 0.6), p + Vector3.new(0, 1, 0), Color3.fromRGB(40, 150, 50), f)
			adorno("Flor", Vector3.new(2.2, 1, 2.2), p + Vector3.new(0, 2.4, 0), c, f)
			adorno("Centro", Vector3.new(1, 1.1, 1), p + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 240, 120), f)
			adorno("Arbusto", Vector3.new(5, 3, 4), p + Vector3.new(6, 1.5, 2), Color3.fromRGB(60, 180, 60), f)
		elseif zona.Deco == "arboles" then
			arbol(p, f, Color3.fromRGB(40, 140, 60), rng:NextNumber(5, 9))
		elseif zona.Deco == "cactus" then
			local h = rng:NextNumber(5, 9)
			adorno("Cactus", Vector3.new(2.4, h, 2.4), p + Vector3.new(0, h / 2, 0), Color3.fromRGB(70, 170, 80), f)
			adorno("Brazo", Vector3.new(3, 1.6, 1.6), p + Vector3.new(1.8, h * 0.55, 0), Color3.fromRGB(70, 170, 80), f)
			adorno("Brazo2", Vector3.new(1.6, 3, 1.6), p + Vector3.new(2.6, h * 0.55 + 1.6, 0), Color3.fromRGB(70, 170, 80), f)
			adorno("Roca", Vector3.new(4, 2, 3), p + Vector3.new(-5, 1, 3), Color3.fromRGB(200, 150, 90), f)
		elseif zona.Deco == "pinos" then
			arbol(p, f, Color3.fromRGB(30, 110, 70), rng:NextNumber(4, 7), true)
			adorno("Monticulo", Vector3.new(6, 1.4, 5), p + Vector3.new(-6, 0.7, 2), Color3.fromRGB(250, 252, 255), f)
		elseif zona.Deco == "agua" then
			local charco = adorno("Agua", Vector3.new(14, 0.4, 10), p + Vector3.new(0, 0.2, 0), Color3.fromRGB(60, 170, 235), f, Enum.Material.Glass)
			charco.Transparency = 0.25
			local h = rng:NextNumber(3, 6)
			adorno("Coral", Vector3.new(1.4, h, 1.4), p + Vector3.new(8, h / 2, 0), Color3.fromRGB(255, 110, 140), f)
			adorno("Coral2", Vector3.new(3, 1.2, 1.2), p + Vector3.new(8.8, h * 0.6, 0), Color3.fromRGB(255, 110, 140), f)
			adorno("Palmera", Vector3.new(1.6, 9, 1.6), p + Vector3.new(-9, 4.5, 2), Color3.fromRGB(150, 110, 60), f)
			adorno("Hojas", Vector3.new(8, 1, 8), p + Vector3.new(-9, 9.3, 2), Color3.fromRGB(60, 190, 90), f)
		elseif zona.Deco == "lava" then
			local lava = adorno("Lava", Vector3.new(12, 0.4, 8), p + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 110, 30), f, Enum.Material.Neon)
			lava.Name = "Lava"
			local h = rng:NextNumber(3, 7)
			adorno("Roca", Vector3.new(3, h, 3), p + Vector3.new(8, h / 2, 2), Color3.fromRGB(50, 35, 45), f)
			adorno("Brasa", Vector3.new(3.2, 0.8, 3.2), p + Vector3.new(8, h + 0.2, 2), Color3.fromRGB(255, 140, 40), f, Enum.Material.Neon)
		end
	end
end

-- ───────────────────────────── corrales

function Mapa.XCorral(indice: number): number
	return (indice - (M.Corrales + 1) / 2) * M.Separacion
end

-- Posición de un espacio del corral (6 columnas x 4 filas, en la parte de atrás).
local function posEspacio(x: number, n: number): Vector3
	local cols = Config.Corral.Columnas
	local col = (n - 1) % cols
	local fila = math.floor((n - 1) / cols)
	return Vector3.new(x + (col - (cols - 1) / 2) * 8.6, 1.2, M.CorralZ - M.CorralFondo / 2 + 4 + fila * 8.4)
end

local function cerca(nombre: string, desde: Vector3, hasta: Vector3, padre: Instance)
	local madera = Color3.fromRGB(150, 100, 55)
	local clara = Color3.fromRGB(185, 130, 75)
	local d = hasta - desde
	local largo = d.Magnitude
	local n = math.max(1, math.floor(largo / 4))
	for i = 0, n do
		local p = desde + d * (i / n)
		bloque(nombre .. "Poste", Vector3.new(1, 3.6, 1), p + Vector3.new(0, 2.8, 0), madera, padre)
	end
	local medio = (desde + hasta) / 2
	local cf = CFrame.lookAt(medio, hasta)
	for _, y in ipairs({ 2.2, 3.6 }) do
		local t = bloque(nombre .. "Tabla", Vector3.new(0.6, 0.6, largo), medio, clara, padre)
		t.CFrame = cf + Vector3.new(0, y, 0)
	end
	if M.Navidad then
		local colores = { Color3.fromRGB(255, 60, 60), Color3.fromRGB(60, 220, 90), Color3.fromRGB(255, 220, 60), Color3.fromRGB(80, 160, 255) }
		local nl = math.floor(largo / 2.5)
		for i = 1, nl do
			local p = desde + d * (i / (nl + 1)) + Vector3.new(0, 4.3 - math.abs(math.sin(i * 0.9)) * 0.5, 0)
			local luz = adorno("Luz", Vector3.new(0.5, 0.7, 0.5), p, colores[(i % 4) + 1], padre, Enum.Material.Neon)
			luz.CastShadow = false
		end
	end
end

local function construirRecamara(modelo: Model, x: number, z: number)
	local r = Instance.new("Model")
	r.Name = "Recamara"
	local color = Config.Recamara.Niveles[1].Color
	local piso = bloque("Centro", Vector3.new(10, 0.6, 10), Vector3.new(x, 1.3, z), Color3.fromRGB(60, 30, 90), r)
	piso.Material = Enum.Material.Neon
	piso.Transparency = 0.3
	-- arco de bloques (dos columnas y techo)
	for _, ox in ipairs({ -5.5, 5.5 }) do
		for k = 0, 4 do
			local c = (k % 2 == 0) and color or color:Lerp(Color3.new(0, 0, 0), 0.25)
			local b = bloque("Columna", Vector3.new(2, 2.4, 2), Vector3.new(x + ox, 2.4 + k * 2.4, z), c, r)
			b:SetAttribute("Marco", true)
		end
	end
	local techo = bloque("Techo", Vector3.new(13, 2, 3), Vector3.new(x, 14, z), color, r)
	techo:SetAttribute("Marco", true)
	-- el globo gigante que se infla y desinfla (el cliente lo anima)
	local globo = adorno("Globo", Vector3.new(6, 6, 6), Vector3.new(x, 19.5, z), Color3.fromRGB(255, 90, 160), r, Enum.Material.SmoothPlastic)
	globo.Shape = Enum.PartType.Ball
	globo:SetAttribute("Y", 19.5)
	adorno("Nudo", Vector3.new(0.8, 1.2, 0.8), Vector3.new(x, 16.1, z), Color3.fromRGB(230, 70, 140), r)
	local t = cartel(techo, "RECÁMARA DE GLOBO\nNivel 1 · Madera", 4.5, Color3.fromRGB(255, 200, 240), 300)
	t.Parent.Name = "Titulo"
	r.PrimaryPart = piso
	r.Parent = modelo
	-- botón para mejorar la recámara (lo atiende Recamara.lua en el servidor)
	local pedestal = bloque("Mejorar", Vector3.new(2.4, 3, 2.4), Vector3.new(x - 8.2, 2.5, z + 3.5), Color3.fromRGB(255, 190, 60), r)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Prompt"
	prompt.ActionText = "Mejorar recámara"
	prompt.ObjectText = "Recámara de Globo"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = pedestal
	return r
end

local function construirCorral(indice: number): Model
	local x = Mapa.XCorral(indice)
	local modelo = Instance.new("Model")
	modelo.Name = "Corral_" .. indice
	modelo:SetAttribute("Indice", indice)
	modelo:SetAttribute("Dueno", 0)

	local mx, mz = M.CorralAncho / 2, M.CorralFondo / 2
	local suelo = cuadros("Suelo", x - mx, x + mx, M.CorralZ - mz, M.CorralZ + mz, { Color3.fromRGB(110, 225, 80), Color3.fromRGB(135, 240, 100) }, modelo, 0.55)
	local base = bloque("Base", Vector3.new(2, 1, 2), Vector3.new(x, 0.5, M.CorralZ), Color3.fromRGB(110, 225, 80), modelo)
	base.Transparency = 1
	base.CanCollide = false
	modelo.PrimaryPart = base
	suelo.Name = "SueloCorral"

	-- cerca de madera (abertura adelante, en el centro)
	local y = 0
	local z0, z1 = M.CorralZ - mz, M.CorralZ + mz
	cerca("Atras", Vector3.new(x - mx, y, z0), Vector3.new(x + mx, y, z0), modelo)
	cerca("Izq", Vector3.new(x - mx, y, z0), Vector3.new(x - mx, y, z1), modelo)
	cerca("Der", Vector3.new(x + mx, y, z0), Vector3.new(x + mx, y, z1), modelo)
	cerca("FrenteI", Vector3.new(x - mx, y, z1), Vector3.new(x - 6, y, z1), modelo)
	cerca("FrenteD", Vector3.new(x + 6, y, z1), Vector3.new(x + mx, y, z1), modelo)

	-- espacios para animales (los bloqueados se ven grises con candado; ver Corral.lua)
	for n = 1, Config.Corral.EspaciosMax do
		local espacio = bloque("Espacio_" .. n, Vector3.new(7, 0.4, 7), posEspacio(x, n), Color3.fromRGB(200, 200, 205), modelo)
		espacio:SetAttribute("Numero", n)
	end

	-- cartel con el dueño y las monedas pendientes
	local poste = bloque("Cartel", Vector3.new(1, 6, 1), Vector3.new(x + 8, 4, z1 - 1.5), Color3.fromRGB(130, 95, 60), modelo)
	cartel(poste, "Corral libre", 5)

	-- cartel de ampliar (🐾 8 > 10 — $2K) en la cerca de adelante
	local tabla = bloque("Ampliar", Vector3.new(9, 4.5, 0.6), Vector3.new(x - mx + 8, 4.2, z1 + 0.6), Color3.fromRGB(240, 240, 250), modelo)
	letrero(tabla, Enum.NormalId.Front, "🐾 8 > 10\n$2K", Color3.fromRGB(40, 35, 70))
	letrero(tabla, Enum.NormalId.Back, "🐾 8 > 10\n$2K", Color3.fromRGB(40, 35, 70))
	local pa = Instance.new("ProximityPrompt")
	pa.Name = "Prompt"
	pa.ActionText = "Ampliar corral"
	pa.ObjectText = "Más espacios"
	pa.HoldDuration = 0
	pa.MaxActivationDistance = 10
	pa.RequiresLineOfSight = false
	pa.Parent = tabla

	-- montón de billetes (crece con lo que generan tus animales; tócalo para recoger)
	local billetes = bloque("Billetes", Vector3.new(4, 0.8, 2.6), Vector3.new(x - 10, 1.4, z1 - 5), Color3.fromRGB(80, 200, 90), modelo)
	billetes.CanCollide = false
	billetes.Transparency = 1
	billetes:SetAttribute("Billetes", true)

	construirRecamara(modelo, x + mx - 9, z1 - 7)

	-- plataforma de lanzamiento a cuadros naranja y amarillo, mirando al Sendero de Zonas
	local pf = Instance.new("Model")
	pf.Name = "PlataformaDeco"
	pf.Parent = modelo
	for i = 0, 5 do
		for j = 0, 3 do
			local c = ((i + j) % 2 == 0) and Color3.fromRGB(255, 150, 40) or Color3.fromRGB(255, 215, 60)
			bloque("Cuadro", Vector3.new(2, 0.3, 2), Vector3.new(x - 5 + i * 2, 1.2, M.PlataformaZ - 3 + j * 2), c, pf)
		end
	end
	local plataforma = bloque("Plataforma", Vector3.new(12, 1, 8), Vector3.new(x, 0.6, M.PlataformaZ), Color3.fromRGB(255, 180, 50), modelo)
	cartel(plataforma, "¡Sopla aquí!", 4, Color3.fromRGB(255, 230, 120))

	modelo.Parent = carpeta:FindFirstChild("Corrales")
	return modelo
end

-- ───────────────────────────── campo, plaza y alrededores

local function construirCampo()
	local campo = Instance.new("Folder")
	campo.Name = "Sendero"
	campo.Parent = carpeta
	local X = M.CampoX
	for i, zona in ipairs(Config.Zonas) do
		local f = cuadros("Zona_" .. zona.Id, -X, X, zona.ZDesde, zona.ZHasta, zona.Tonos, campo)
		f:SetAttribute("Zona", i)
		muroZ(-X - 3, zona.ZDesde, zona.ZHasta, zona.Muro, campo)
		muroZ(X + 3, zona.ZDesde, zona.ZHasta, zona.Muro, campo)
		-- arco de entrada con el nombre y la suerte
		local alto = M.ParedAlto + 6
		for _, sx in ipairs({ -1, 1 }) do
			adorno("ArcoPilar", Vector3.new(4, alto, 4), Vector3.new(sx * 30, alto / 2, zona.ZDesde), zona.Muro[1], campo)
		end
		local viga = adorno("ArcoViga", Vector3.new(64, 3, 4), Vector3.new(0, alto + 1.5, zona.ZDesde), zona.Muro[3], campo)
		cartel(viga, zona.Icono .. " " .. zona.Nombre .. "\nSuerte x" .. zona.Suerte, 4, Color3.new(1, 1, 1), 420)
		decorarZona(zona, campo)
	end
	-- línea blanca en el centro (por donde suele ir la burbuja)
	for z = Config.Zonas[1].ZDesde + 4, M.CampoZFin - 4, 10 do
		adorno("Linea", Vector3.new(1, 0.1, 6), Vector3.new(0, 1.05, z), Color3.new(1, 1, 1), campo)
	end
	-- fondo
	local ultima = Config.Zonas[#Config.Zonas]
	muroX(M.CampoZFin + 3, -X - 6, X + 6, ultima.Muro, campo)
end

local function construirPlaza()
	local plaza = Instance.new("Folder")
	plaza.Name = "Plaza"
	plaza.Parent = carpeta
	local zc = M.CorralZ - M.CorralFondo / 2 - 26
	-- suelo de la plaza
	cuadros("Suelo", -70, 70, zc - 20, zc + 20, { Color3.fromRGB(230, 215, 190), Color3.fromRGB(245, 232, 210) }, plaza, 0.6)

	-- puesto de jabones (toldo a rayas)
	local px = -32
	local mostrador = bloque("Mostrador", Vector3.new(16, 3.5, 4), Vector3.new(px, 2.3, zc + 3), Color3.fromRGB(160, 105, 60), plaza)
	for _, ox in ipairs({ -7.5, 7.5 }) do
		bloque("Poste", Vector3.new(1, 10, 1), Vector3.new(px + ox, 5.5, zc + 3), Color3.fromRGB(140, 90, 50), plaza)
	end
	for k = 0, 7 do
		local c = (k % 2 == 0) and Color3.fromRGB(80, 200, 240) or Color3.new(1, 1, 1)
		local t = bloque("Toldo", Vector3.new(2, 0.6, 7), Vector3.new(px - 7 + k * 2, 10.7, zc + 4), c, plaza)
		t.CFrame = t.CFrame * CFrame.Angles(math.rad(-12), 0, 0)
	end
	for k = 0, 5 do
		local j = Config.Jabones[k + 1]
		adorno("Jabon", Vector3.new(1.8, 1, 1.2), Vector3.new(px - 5 + k * 2, 4.6, zc + 3), j.Color, plaza)
	end
	letrero(mostrador, Enum.NormalId.Back, "🧼 JABONES", Color3.fromRGB(80, 200, 240))
	local pt = Instance.new("ProximityPrompt")
	pt.ActionText = "Ver jabones"
	pt.ObjectText = "Tienda"
	pt.HoldDuration = 0
	pt.MaxActivationDistance = 12
	pt.RequiresLineOfSight = false
	pt:SetAttribute("Abre", "Tienda")
	pt.Parent = mostrador

	-- libro del Índice
	local libro = bloque("Indice", Vector3.new(5, 6, 1.5), Vector3.new(-6, 4, zc - 6), Color3.fromRGB(60, 120, 230), plaza)
	letrero(libro, Enum.NormalId.Back, "📘 ÍNDICE", Color3.fromRGB(60, 120, 230))
	bloque("Atril", Vector3.new(3, 2, 3), Vector3.new(-6, 1.6, zc - 6), Color3.fromRGB(140, 90, 50), plaza)
	local pi = Instance.new("ProximityPrompt")
	pi.ActionText = "Abrir Índice"
	pi.ObjectText = "Colección"
	pi.HoldDuration = 0
	pi.MaxActivationDistance = 10
	pi.RequiresLineOfSight = false
	pi:SetAttribute("Abre", "Indice")
	pi.Parent = libro

	-- tablero de eventos (el servidor escribe los tiempos)
	local tablero = bloque("TableroEventos", Vector3.new(18, 9, 1), Vector3.new(26, 6, zc - 4), Color3.fromRGB(40, 35, 70), plaza)
	tablero.CFrame = CFrame.new(tablero.Position) * CFrame.Angles(0, math.rad(180), 0)
	local tt = letrero(tablero, Enum.NormalId.Front, "EVENTOS", Color3.fromRGB(40, 35, 70))
	tt.Name = "Texto"
	tt.TextXAlignment = Enum.TextXAlignment.Center
	for _, ox in ipairs({ -8, 8 }) do
		bloque("PataTablero", Vector3.new(1, 2, 1), Vector3.new(26 + ox, 1, zc - 4), Color3.fromRGB(140, 90, 50), plaza)
	end

	-- el duende Pompón (habla del evento)
	local duende = Instance.new("Model")
	duende.Name = "Pompon"
	local dx, dz = 14, zc + 2
	local cuerpo = bloque("Cuerpo", Vector3.new(2.4, 2.6, 1.6), Vector3.new(dx, 2.6, dz), Color3.fromRGB(60, 180, 90), duende)
	bloque("Cabeza", Vector3.new(2, 2, 2), Vector3.new(dx, 4.9, dz), Color3.fromRGB(255, 210, 180), duende)
	bloque("Gorro", Vector3.new(2.2, 1, 2.2), Vector3.new(dx, 6.4, dz), Color3.fromRGB(230, 50, 60), duende)
	bloque("Gorro2", Vector3.new(1.2, 1, 1.2), Vector3.new(dx, 7.4, dz), Color3.fromRGB(230, 50, 60), duende)
	bloque("Pompom", Vector3.new(0.8, 0.8, 0.8), Vector3.new(dx, 8.2, dz), Color3.new(1, 1, 1), duende)
	for _, ox in ipairs({ -0.5, 0.5 }) do
		bloque("Ojo", Vector3.new(0.4, 0.5, 0.1), Vector3.new(dx + ox, 5.1, dz - 1.01), Color3.fromRGB(30, 30, 40), duende)
		bloque("Pie", Vector3.new(0.9, 1.3, 1.2), Vector3.new(dx + ox * 1.4, 0.65 + 0.5, dz), Color3.fromRGB(40, 120, 60), duende)
	end
	bloque("Cinturon", Vector3.new(2.5, 0.4, 1.7), Vector3.new(dx, 2.2, dz), Color3.fromRGB(40, 30, 30), duende)
	duende.PrimaryPart = cuerpo
	duende:PivotTo(CFrame.new(dx, 2.6, dz) * CFrame.Angles(0, math.rad(180), 0))
	cartel(cuerpo, "Duende Pompón", 5.5, Color3.fromRGB(255, 240, 150), 200)
	local ph = Instance.new("ProximityPrompt")
	ph.ActionText = "Hablar"
	ph.ObjectText = "Pompón"
	ph.HoldDuration = 0
	ph.MaxActivationDistance = 10
	ph.RequiresLineOfSight = false
	ph:SetAttribute("Abre", "Evento")
	ph.Parent = cuerpo
	duende.Parent = plaza

	-- adornos de temporada
	if M.Navidad then
		for _, p in ipairs({ Vector3.new(-62, 1, zc - 14), Vector3.new(62, 1, zc - 14), Vector3.new(-62, 1, zc + 14), Vector3.new(62, 1, zc + 14) }) do
			arbol(p, plaza, Color3.fromRGB(30, 130, 70), 4, true)
			adorno("Estrella", Vector3.new(1.6, 1.6, 0.6), p + Vector3.new(0, 12.4, 0), Color3.fromRGB(255, 220, 60), plaza, Enum.Material.Neon)
		end
		for k = 1, 6 do
			local c = ({ Color3.fromRGB(230, 50, 60), Color3.fromRGB(60, 160, 255), Color3.fromRGB(255, 210, 60) })[(k % 3) + 1]
			local r = bloque("Regalo", Vector3.new(2.4, 2.2, 2.4), Vector3.new(-50 + k * 3.2, 1.7, zc - 15), c, plaza)
			adorno("Lazo", Vector3.new(2.5, 2.3, 0.5), r.Position, Color3.new(1, 1, 1), plaza)
		end
	end
	return plaza
end

local function construirAlrededores()
	local f = Instance.new("Folder")
	f.Name = "Alrededores"
	f.Parent = carpeta
	local X = M.CampoX
	local zFrente = Config.Zonas[1].ZDesde
	local zAtras = M.CorralZ - M.CorralFondo / 2 - 50
	-- pasto bajo corrales, plataformas y plaza
	cuadros("Pasto", -X, X, zAtras, zFrente, { Color3.fromRGB(84, 214, 64), Color3.fromRGB(110, 232, 84) }, f, 0.45)
	local muro = Config.Zonas[1].Muro
	muroZ(-X - 3, zAtras, zFrente, muro, f)
	muroZ(X + 3, zAtras, zFrente, muro, f)
	muroX(zAtras - 3, -X - 6, X + 6, muro, f)
end

local function luces()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.6
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 160)
	Lighting.GlobalShadows = true
	if not Lighting:FindFirstChild("BubbleAtmosfera") then
		local a = Instance.new("Atmosphere")
		a.Name = "BubbleAtmosfera"
		a.Density = 0.25
		a.Color = Color3.fromRGB(200, 230, 255)
		a.Decay = Color3.fromRGB(120, 180, 255)
		a.Glare = 0
		a.Haze = 0.6
		a.Parent = Lighting
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "BubbleColor"
		cc.Saturation = 0.18
		cc.Contrast = 0.05
		cc.Parent = Lighting
	end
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
	luces()
	construirAlrededores()
	construirCampo()
	construirPlaza()
	for i = 1, M.Corrales do
		corrales[i] = construirCorral(i)
	end
	-- la base vieja del lugar (si existe) queda tapada; el SpawnLocation se mueve a la plaza
	local spawn = Workspace:FindFirstChildOfClass("SpawnLocation")
	if spawn then
		spawn.Position = Vector3.new(0, 1, M.CorralZ - M.CorralFondo / 2 - 26)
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

function Mapa.Recamara(indice: number): Model
	return corrales[indice]:FindFirstChild("Recamara") :: Model
end

function Mapa.Tablero(): TextLabel?
	local plaza = carpeta:FindFirstChild("Plaza")
	local t = plaza and plaza:FindFirstChild("TableroEventos")
	local l = t and t:FindFirstChild("Letrero")
	return l and l:FindFirstChild("Texto", true) :: TextLabel?
end

local function textoDueno(corral: Model, texto: string)
	local cartelTexto = corral.Cartel:FindFirstChild("Cartel") and corral.Cartel.Cartel:FindFirstChild("Texto")
	if cartelTexto then
		cartelTexto.Text = texto
	end
end

function Mapa.AsignarCorral(jugador: Player): number?
	for i = 1, M.Corrales do
		if not duenos[i] then
			duenos[i] = jugador
			local corral = corrales[i]
			corral:SetAttribute("Dueno", jugador.UserId)
			textoDueno(corral, "Corral de " .. jugador.DisplayName)
			jugador:SetAttribute("Corral", i)
			return i
		end
	end
	return nil
end

function Mapa.DuenoDe(indice: number): Player?
	return duenos[indice]
end

function Mapa.LiberarCorral(jugador: Player)
	for i = 1, M.Corrales do
		if duenos[i] == jugador then
			duenos[i] = nil
			local corral = corrales[i]
			corral:SetAttribute("Dueno", 0)
			textoDueno(corral, "Corral libre")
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
