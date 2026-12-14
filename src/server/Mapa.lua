-- Construye el mapa estilo bloques y reparte los corrales.
-- El Sendero es un PASILLO ANGOSTO (48 studs) hundido entre muros altos de tierra a cuadros; arriba
-- de los muros hay pasto con los adornos de cada zona. En la boca del pasillo hay una franja a
-- cuadros naranja y amarillo con las 6 plataformas de soplado en fila, cada una del color de su
-- corral. Detrás de la franja están los 6 corrales en UNA SOLA FILA de lado a lado (nada atrás),
-- en el mismo orden que sus plataformas, y la plaza a un costado. Los corrales NO tienen espacios:
-- los animales pasean libres (ver src/shared/Paseo.lua). Al lado de cada corral flota su Recámara
-- de Globos: un ramo de globos amarrado a una pesa sobre un círculo brillante (no es un edificio).
-- Pasto a cuadros de dos tonos, 6 zonas con adornos, cartel para ampliar, billetes, plaza con puesto
-- de jabones, tablero de eventos y el duende Pompón. Todo con bloques (Parts): nada de la Toolbox.
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Formulas = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Formulas"))
local M = Config.Mapa

local Mapa = {}
local carpeta: Folder
local corrales: { Model } = {}
local duenos: { [number]: Player? } = {}
local rng = Random.new(7)

local FUENTE = Enum.Font.FredokaOne
local PLAZA_MEDIO = 46 -- la plaza mide 92 (en X) x 44 (en Z)
local PISO_CORRAL = 1.05 -- arriba del suelo a cuadros del corral (ahí pisan los animales)
local PISO_PASTO = 0.95 -- arriba del pasto de alrededor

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

-- Cartel flotante medido en STUDS (ancho x alto), como un cartel de verdad: de lejos se ve chico,
-- así los carteles de distintos corrales nunca se enciman en la pantalla.
local function cartel(parte: BasePart, texto: string, alto: number, color: Color3?, ancho: number?, altoCartel: number?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Cartel"
	gui.Size = UDim2.fromScale(ancho or 9, altoCartel or 2.4)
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
local function letrero(parte: BasePart, cara: Enum.NormalId, texto: string, fondo: Color3, colorTexto: Color3?, pixeles: number?): TextLabel
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Letrero"
	sg.Face = cara
	sg.PixelsPerStud = pixeles or 40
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
		-- 0,1 más alto que el borde de los muros en Z: donde se cruzan no quedan caras parejas (parpadeo)
		bloque("Borde", Vector3.new(lx, 2.1, 7), Vector3.new(x0 + (i + 0.5) * lx, filas * paso + 1.05, z), colores[3], padre)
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
	local puestos: { Vector3 } = {}
	local function punto(): Vector3
		-- arriba de los muros (en el pasto de la meseta), a los dos lados del pasillo, separados entre
		-- sí: dos adornos encimados tendrían caras parejas que parpadean
		local p = Vector3.zero
		for _ = 1, 12 do
			local lado = rng:NextNumber() < 0.5 and -1 or 1
			local x = lado * rng:NextNumber(M.CampoX + 12, M.CampoX + M.Meseta - 8)
			local z = rng:NextNumber(zona.ZDesde + 6, zona.ZHasta - 6)
			p = Vector3.new(x, M.ParedAlto + 1 + rng:NextNumber(0, 0.06), z)
			local libre = true
			for _, q in ipairs(puestos) do
				if (q - p).Magnitude < 10 then
					libre = false
					break
				end
			end
			if libre then
				break
			end
		end
		table.insert(puestos, p)
		return p
	end
	for _ = 1, 14 do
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

-- Centro del corral: los 6 en UNA fila (todos a la misma distancia del pasillo). Mirando hacia el
-- pasillo, el 1 queda a la izquierda (+X) y el 6 a la derecha (-X), igual que sus plataformas.
-- Ojo: mirando hacia +Z, la izquierda es +X.
function Mapa.CentroCorral(indice: number): (number, number)
	return ((M.Corrales + 1) / 2 - indice) * M.Separacion, M.CorralZ
end

-- Hacia qué lado queda "afuera" (lejos del pasillo): +1 si el corral está en +X, -1 si está en -X.
-- La Recámara de Globos va hacia afuera; el cartel de ampliar y los billetes, hacia el pasillo.
function Mapa.LadoAfuera(indice: number): number
	local x = Mapa.CentroCorral(indice)
	return x >= 0 and 1 or -1
end

-- X de la plataforma de soplado: todas en fila en la boca del pasillo. Para quien mira hacia el
-- pasillo (al aparecer, al volver del corral) la 1 queda a la izquierda (+X) y la 6 a la derecha.
function Mapa.XPlataforma(indice: number): number
	return ((M.Corrales + 1) / 2 - indice) * M.PlataformaSeparacion
end

-- Orden en que se reparten los corrales: primero los del centro (los más cerca del pasillo).
local ORDEN: { number } = {}
for i = 1, M.Corrales do
	table.insert(ORDEN, i)
end
table.sort(ORDEN, function(a, b)
	local xa, xb = math.abs((Mapa.CentroCorral(a))), math.abs((Mapa.CentroCorral(b)))
	if math.abs(xa - xb) > 1e-6 then
		return xa < xb
	end
	return a < b
end)

-- Un color por corral (cartel, borde de la plataforma y número) para encontrar el tuyo rápido.
local COLORES = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 170, 40), Color3.fromRGB(255, 225, 60),
	Color3.fromRGB(90, 210, 90), Color3.fromRGB(70, 160, 255), Color3.fromRGB(190, 110, 255),
}
Mapa.Colores = COLORES

-- Interior de la cerca del corral: x0, x1, z0 (atrás), z1 (adelante, el portón).
function Mapa.InteriorCorral(indice: number): (number, number, number, number)
	local x, cz = Mapa.CentroCorral(indice)
	local mx, mz = M.CorralAncho / 2 - 0.6, M.CorralFondo / 2 - 0.6
	return x - mx, x + mx, cz - mz, cz + mz
end

-- ¿Está este punto dentro de la cerca del corral? (para soltar al animal que llevas en brazos)
function Mapa.DentroCorral(indice: number, pos: Vector3): boolean
	local x0, x1, z0, z1 = Mapa.InteriorCorral(indice)
	return pos.X > x0 and pos.X < x1 and pos.Z > z0 and pos.Z < z1 - 0.4 and pos.Y < PISO_CORRAL + 12
end

-- Área donde pasean los animales: centro (Y = el piso) y medio ancho (X) / medio fondo (Y del
-- Vector2). Deja libre la franja de adelante (portón, cartel y billetes). Corral.lua le resta medio
-- animal a cada lado para que los grandes no atraviesen la cerca.
function Mapa.AreaCorral(indice: number): (Vector3, Vector2)
	local P = Config.Corral.Paseo
	local x0, x1, z0, z1 = Mapa.InteriorCorral(indice)
	x0, x1, z0, z1 = x0 + P.Margen, x1 - P.Margen, z0 + P.Margen, z1 - P.FrenteLibre
	return Vector3.new((x0 + x1) / 2, PISO_CORRAL, (z0 + z1) / 2), Vector2.new((x1 - x0) / 2, (z1 - z0) / 2)
end

-- Cerca de madera. Con Navidad lleva una guirnalda con focos grandes encima (el cliente los hace
-- parpadear por grupos para que se vean de día). `saltar(p)` = true deja ese foco sin poner.
local function cerca(nombre: string, desde: Vector3, hasta: Vector3, padre: Instance, saltar: ((Vector3) -> boolean)?)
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
		local colores = { Color3.fromRGB(255, 50, 50), Color3.fromRGB(40, 230, 80), Color3.fromRGB(255, 215, 40), Color3.fromRGB(60, 150, 255) }
		local nl = math.floor(largo / 2.5)
		-- la guirnalda va apoyada arriba de los postes y los focos, parados encima (se ven de lejos)
		local cable = adorno("Guirnalda", Vector3.new(0.5, 0.5, largo), medio, Color3.fromRGB(30, 120, 50), padre)
		cable.CFrame = cf + Vector3.new(0, 4.85, 0)
		for i = 1, nl do
			local p = desde + d * (i / (nl + 1)) + Vector3.new(0, 5.85, 0)
			if not (saltar and saltar(p)) then
				local color = colores[(i % 4) + 1]
				local luz = adorno("Luz", Vector3.new(1.1, 1.5, 1.1), p, color, padre, Enum.Material.Neon)
				luz.CFrame = cf.Rotation + p
				luz.CastShadow = false
				luz:SetAttribute("Grupo", i % 2)
				luz:SetAttribute("ColorBase", color)
				CollectionService:AddTag(luz, "LuzNavidad")
			end
		end
	end
end

-- Lugar de cada globo del ramo (relativo al centro del círculo; Y = altura sobre el piso) y su
-- tamaño. El 1 va arriba (el más nuevo); los siguientes se reparten alrededor para que el ramo se
-- vea parejo con cualquier cantidad de globos. El 2 y el 3 van a la derecha y a la izquierda (X):
-- así, desde las plataformas, el ramo de 3 globos se ve como un triángulo en todas las granjas.
local RAMO: { { Pos: Vector3, Tam: number } } = {}
do
	table.insert(RAMO, { Pos = Vector3.new(0, 17.2, 0), Tam = 4.2 })
	for _, grados in ipairs({ 0, 180, 90, 270 }) do
		local a = math.rad(grados)
		table.insert(RAMO, { Pos = Vector3.new(math.cos(a) * 3.3, 14.6, math.sin(a) * 3.3), Tam = 3.6 })
	end
	for _, j in ipairs({ 0, 3, 6, 2, 5, 1, 4 }) do
		local a = math.rad(10 + j * 360 / 7)
		table.insert(RAMO, { Pos = Vector3.new(math.cos(a) * 4.9, 11.5, math.sin(a) * 4.9), Tam = 3.2 })
	end
end
local ALTO_JUNTA = 7.5 -- ahí se juntan los hilos de todos los globos (y de ahí baja uno a la pesa)

local function hilo(a0: Attachment, a1: Attachment, padre: Instance): Beam
	local b = Instance.new("Beam")
	b.Name = "Cuerda"
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0 = 0.1
	b.Width1 = 0.1
	b.Segments = 1
	b.FaceCamera = true
	b.Color = ColorSequence.new(Color3.fromRGB(250, 250, 255))
	b.Transparency = NumberSequence.new(0)
	b.LightInfluence = 1
	b.Parent = padre
	return b
end

local function disco(nombre: string, radio: number, grosor: number, pos: Vector3, color: Color3, padre: Instance, material: Enum.Material?): Part
	local d = adorno(nombre, Vector3.new(grosor, radio * 2, radio * 2), pos, color, padre, material)
	d.Shape = Enum.PartType.Cylinder
	d.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2) -- el cilindro de Roblox va en X: se acuesta
	d.CastShadow = false
	return d
end

-- Recámara de Globos: NO es un edificio. Un círculo brillante del color del corral con borde
-- punteado, una pesa en el centro y un ramo de globos amarrado a ella (Recamara.lua los pinta según
-- tu nivel y RecamaraCliente.lua los hace flotar). Adelante, un círculo amarillo para MEJORAR.
local function construirRecamara(modelo: Model, x: number, z: number, color: Color3)
	local R = Config.Recamara
	local r = Instance.new("Model")
	r.Name = "Recamara"
	-- el círculo (parado aquí inflas globos): no estorba, se camina encima
	local centro = disco("Centro", R.Radio - 0.5, 0.2, Vector3.new(x, PISO_PASTO + 0.07, z), color, r, Enum.Material.Neon)
	centro.Transparency = 0.45
	r.PrimaryPart = centro
	for k = 0, 15 do
		local a = k / 16 * 2 * math.pi
		local raya = adorno("Raya", Vector3.new(0.5, 0.14, 1.6), Vector3.zero, Color3.new(1, 1, 1), r)
		raya.CFrame = CFrame.new(x + math.cos(a) * R.Radio, PISO_PASTO + 0.05, z + math.sin(a) * R.Radio) * CFrame.Angles(0, -a, 0)
		raya.CastShadow = false
	end
	-- la pesa (un saquito dorado con moño) donde se amarran los hilos
	local pesa = adorno("Pesa", Vector3.new(1.4, 1.1, 1.4), Vector3.new(x, PISO_PASTO + 0.6, z), Color3.fromRGB(240, 185, 60), r)
	adorno("Mono", Vector3.new(1.5, 0.3, 0.4), pesa.Position + Vector3.new(0, 0.62, 0), color, r)
	local amarre = Instance.new("Attachment")
	amarre.Name = "Amarre"
	amarre.Position = Vector3.new(0, 0.55, 0)
	amarre.Parent = pesa
	local junta = Instance.new("Attachment")
	junta.Name = "Junta"
	junta.Position = Vector3.new(0, ALTO_JUNTA - pesa.Position.Y, 0)
	junta.Parent = pesa
	hilo(amarre, junta, pesa)
	-- el ramo: todos los globos existen; Recamara.lua muestra n + 2 (los demás quedan invisibles)
	for n, g in ipairs(RAMO) do
		local pos = Vector3.new(x, 0, z) + g.Pos
		local globo = adorno("Globo_" .. n, Vector3.one * g.Tam, pos, Color3.fromRGB(255, 90, 160), r)
		globo.Shape = Enum.PartType.Ball
		globo:SetAttribute("Numero", n)
		globo:SetAttribute("Base", pos) -- el cliente lo hace flotar alrededor de aquí
		globo:SetAttribute("Tam", g.Tam) -- (y hace crecer el globo nuevo al mejorar)
		local nudo = adorno("Nudo", Vector3.new(0.5, 0.45, 0.5), pos - Vector3.new(0, g.Tam / 2 + 0.12, 0), globo.Color, globo)
		nudo.Anchored = false
		nudo.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0 = globo
		w.Part1 = nudo
		w.Parent = nudo
		local a = Instance.new("Attachment")
		a.Name = "Punta"
		a.Position = Vector3.new(0, -g.Tam / 2 - 0.3, 0)
		a.Parent = globo
		hilo(junta, a, globo)
	end
	-- el nombre y qué globo tienes (lo escribe Recamara.lua), arriba del ramo
	local ancla = adorno("Ancla", Vector3.new(0.4, 0.4, 0.4), Vector3.new(x, 22.6, z), color, r)
	ancla.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Name = "Titulo"
	gui.Size = UDim2.fromScale(13, 4.6)
	gui.MaxDistance = 170
	gui.Parent = ancla
	local nombre = Instance.new("TextLabel")
	nombre.Name = "Nombre"
	nombre.Size = UDim2.fromScale(1, 0.36)
	nombre.BackgroundTransparency = 1
	nombre.Font = FUENTE
	nombre.TextScaled = true
	nombre.TextColor3 = Color3.new(1, 1, 1)
	nombre.TextStrokeTransparency = 0
	nombre.TextStrokeColor3 = color:Lerp(Color3.new(0, 0, 0), 0.55)
	nombre.Text = "RECÁMARA DE GLOBOS"
	nombre.Parent = gui
	local texto = Instance.new("TextLabel")
	texto.Name = "Texto"
	texto.Position = UDim2.fromScale(0, 0.38)
	texto.Size = UDim2.fromScale(1, 0.62)
	texto.BackgroundTransparency = 1
	texto.Font = FUENTE
	texto.TextScaled = true
	texto.TextColor3 = Color3.fromRGB(255, 200, 240)
	texto.TextStrokeTransparency = 0
	texto.Text = ""
	texto.Parent = gui
	-- círculo amarillo para MEJORAR los globos (lo atiende Recamara.lua en el servidor)
	local mejorar = disco("Mejorar", 2.2, 0.24, Vector3.new(x, PISO_PASTO + 0.08, z + M.MejorarAdelante), Color3.fromRGB(255, 200, 40), r, Enum.Material.Neon)
	mejorar.Transparency = 0.1
	local flecha = cartel(mejorar, "⬆ MEJORAR", 3.2, Color3.fromRGB(255, 230, 90), 6, 1.5)
	local bbm = flecha.Parent :: BillboardGui
	bbm.MaxDistance = 90
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Prompt"
	prompt.ActionText = "Mejorar globos"
	prompt.ObjectText = "Recámara de Globos"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = mejorar
	r.Parent = modelo
	return r
end

local function construirCorral(indice: number): Model
	local x, cz = Mapa.CentroCorral(indice)
	local afuera = Mapa.LadoAfuera(indice)
	local color = COLORES[indice] or Color3.new(1, 1, 1)
	local modelo = Instance.new("Model")
	modelo.Name = "Corral_" .. indice
	modelo:SetAttribute("Indice", indice)
	modelo:SetAttribute("Dueno", 0)

	local mx, mz = M.CorralAncho / 2, M.CorralFondo / 2
	local suelo = cuadros("Suelo", x - mx, x + mx, cz - mz, cz + mz, { Color3.fromRGB(110, 225, 80), Color3.fromRGB(135, 240, 100) }, modelo, 0.55)
	suelo.Name = "SueloCorral"
	local base = bloque("Base", Vector3.new(2, 1, 2), Vector3.new(x, 0.5, cz), Color3.fromRGB(110, 225, 80), modelo)
	base.Transparency = 1
	base.CanCollide = false
	modelo.PrimaryPart = base

	-- cerca de madera con luces (abertura adelante, en el centro). Hacia el pasillo va el cartel de
	-- ampliar (en la cerca) y los billetes; hacia afuera, el cartel del dueño y la Recámara de Globos.
	local z0, z1 = cz - mz, cz + mz
	cerca("Atras", Vector3.new(x - mx, 0, z0), Vector3.new(x + mx, 0, z0), modelo)
	cerca("Izq", Vector3.new(x - mx, 0, z0), Vector3.new(x - mx, 0, z1), modelo)
	cerca("Der", Vector3.new(x + mx, 0, z0), Vector3.new(x + mx, 0, z1), modelo)
	local xAmpliar = x - afuera * (mx - 8)
	local function sinFocos(p: Vector3): boolean
		return math.abs(p.X - xAmpliar) < 5.4 -- sin focos detrás del cartel de ampliar
	end
	cerca("FrenteI", Vector3.new(x - mx, 0, z1), Vector3.new(x - 6, 0, z1), modelo, sinFocos)
	cerca("FrenteD", Vector3.new(x + 6, 0, z1), Vector3.new(x + mx, 0, z1), modelo, sinFocos)
	-- portón con el número y el color del corral
	for _, ox in ipairs({ -6.5, 6.5 }) do
		bloque("Porton", Vector3.new(1.4, 8, 1.4), Vector3.new(x + ox, 4, z1), color, modelo)
	end
	local arco = bloque("PortonArco", Vector3.new(14.4, 2, 1.4), Vector3.new(x, 8.6, z1), color, modelo)
	letrero(arco, Enum.NormalId.Back, "CORRAL " .. indice, color:Lerp(Color3.new(0, 0, 0), 0.3))

	-- (los animales NO tienen espacios: pasean libres por el corral; ver Corral.lua y Paseo.lua)

	-- cartel con el dueño y las monedas pendientes
	local poste = bloque("Cartel", Vector3.new(1, 6, 1), Vector3.new(x + afuera * 9, 4, z1 - 1.5), Color3.fromRGB(130, 95, 60), modelo)
	cartel(poste, "Corral libre", 5, nil, 10, 2.6)

	-- cartel de ampliar (🐾 8 > 10 — $2K) en la cerca de adelante
	local tabla = bloque("Ampliar", Vector3.new(9, 4.5, 0.6), Vector3.new(xAmpliar, 4.2, z1 + 0.6), Color3.fromRGB(240, 240, 250), modelo)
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
	local billetes = bloque("Billetes", Vector3.new(4, 0.8, 2.6), Vector3.new(x - afuera * 10, 1.4, z1 - 5), Color3.fromRGB(80, 200, 90), modelo)
	billetes.CanCollide = false
	billetes.Transparency = 1
	billetes:SetAttribute("Billetes", true)

	-- la Recámara de Globos: afuera de la cerca, al lado del portón (hacia afuera del pasillo)
	construirRecamara(modelo, x + afuera * M.RecamaraLado, z1 + M.RecamaraAdelante, color)

	-- plataforma de soplado: un cuadro del color del corral sobre la franja a cuadros de la boca del
	-- pasillo, con borde blanco y un letrero bajito detrás ("3 · Nombre") que se lee al volver del corral
	local px = Mapa.XPlataforma(indice)
	local t = M.PlataformaTam
	local yFranja = 1.2 -- arriba de la franja
	bloque("Plataforma", Vector3.new(t, 0.5, t), Vector3.new(px, yFranja + 0.25, M.PlataformaZ), color, modelo)
	bloque("PlataformaBorde", Vector3.new(t + 0.8, 0.3, t + 0.8), Vector3.new(px, yFranja + 0.15, M.PlataformaZ), Color3.new(1, 1, 1), modelo)
	local tablaP = adorno("CartelPlataforma", Vector3.new(t, 1.6, 0.3), Vector3.new(px, yFranja + 0.8, M.PlataformaZ - t / 2 - 0.9), color:Lerp(Color3.new(0, 0, 0), 0.3), modelo)
	letrero(tablaP, Enum.NormalId.Front, "Plataforma " .. indice, color:Lerp(Color3.new(0, 0, 0), 0.3))

	modelo.Parent = carpeta:FindFirstChild("Corrales")
	return modelo
end

-- ───────────────────────────── el pasillo, la plaza y alrededores

-- Franja a cuadros naranja y amarillo en la boca del pasillo (ahí van las 6 plataformas).
local function construirFranja(padre: Instance)
	local f = Instance.new("Folder")
	f.Name = "Franja"
	f.Parent = padre
	local X = M.CampoX
	local z0, z1 = M.FranjaZ, Config.Zonas[1].ZDesde
	local nx = math.max(1, math.floor(2 * X / 4 + 0.5))
	local nz = math.max(1, math.floor((z1 - z0) / 3.5 + 0.5))
	local lx, lz = 2 * X / nx, (z1 - z0) / nz
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local c = ((i + j) % 2 == 0) and Color3.fromRGB(255, 150, 40) or Color3.fromRGB(255, 215, 60)
			bloque("Cuadro", Vector3.new(lx, 0.4, lz), Vector3.new(-X + (i + 0.5) * lx, 1, z0 + (j + 0.5) * lz), c, f)
		end
	end
end

local function construirCampo()
	local campo = Instance.new("Folder")
	campo.Name = "Sendero"
	campo.Parent = carpeta
	local X = M.CampoX
	local A = M.ParedAlto
	local W = M.Meseta
	construirFranja(campo)
	for i, zona in ipairs(Config.Zonas) do
		local f = cuadros("Zona_" .. zona.Id, -X, X, zona.ZDesde, zona.ZHasta, zona.Tonos, campo)
		f:SetAttribute("Zona", i)
		for _, lado in ipairs({ -1, 1 }) do
			-- meseta: bloque de tierra alto con pasto a cuadros arriba. Empieza 1 stud DENTRO del muro
			-- a cuadros: si su cara quedara pareja con la del muro, las dos parpadearían.
			local cx = lado * (X + 1 + (W - 1) / 2)
			bloque("Meseta", Vector3.new(W - 1, A, zona.ZHasta - zona.ZDesde), Vector3.new(cx, A / 2, (zona.ZDesde + zona.ZHasta) / 2), zona.Muro[2], campo)
			local x0, x1 = X + 3, X + W
			if lado < 0 then
				x0, x1 = -X - W, -X - 3
			end
			cuadros("Arriba", x0, x1, zona.ZDesde, zona.ZHasta, zona.Tonos, campo, A + 0.5)
			-- cara del muro hacia el pasillo, a cuadros, con borde de pasto
			muroZ(lado * (X + 3), zona.ZDesde, zona.ZHasta, zona.Muro, campo)
		end
		-- arco de entrada con el nombre y la suerte pintados en la viga (letrero de verdad: los 6
		-- arcos se ven uno detrás de otro sin que sus textos se encimen)
		local alto = A + 8
		for _, sx in ipairs({ -1, 1 }) do
			adorno("ArcoPilar", Vector3.new(4, alto, 4), Vector3.new(sx * (X - 2), alto / 2, zona.ZDesde), zona.Muro[1], campo)
		end
		local viga = adorno("ArcoViga", Vector3.new(2 * X, 4, 4), Vector3.new(0, alto + 2, zona.ZDesde), zona.Muro[3], campo)
		letrero(viga, Enum.NormalId.Front, zona.Icono .. " " .. Formulas.Mayus(zona.Nombre) .. "  ·  SUERTE x" .. zona.Suerte, zona.Muro[2], nil, 30)
		decorarZona(zona, campo)
	end
	-- línea blanca en el centro (por donde vuela la burbuja)
	for z = Config.Zonas[1].ZDesde + 4, M.CampoZFin - 4, 10 do
		adorno("Linea", Vector3.new(1, 0.1, 6), Vector3.new(0, 1.05, z), Color3.new(1, 1, 1), campo)
	end
	-- fondo del pasillo
	local ultima = Config.Zonas[#Config.Zonas]
	muroX(M.CampoZFin + 3, -X - W - 0.5, X + W + 0.5, ultima.Muro, campo)
	bloque("Tapa", Vector3.new(2 * (X + W) - 0.2, A, 6), Vector3.new(0, A / 2, M.CampoZFin + 6), ultima.Muro[2], campo)
end

local function construirPlaza()
	local plaza = Instance.new("Folder")
	plaza.Name = "Plaza"
	plaza.Parent = carpeta
	local zc = M.CorralZ - M.CorralFondo / 2 - 26
	-- suelo de la plaza
	cuadros("Suelo", -PLAZA_MEDIO, PLAZA_MEDIO, zc - 22, zc + 22, { Color3.fromRGB(230, 215, 190), Color3.fromRGB(245, 232, 210) }, plaza, 0.6)

	-- puesto de jabones (toldo a rayas)
	local px = -32
	local mostrador = bloque("Mostrador", Vector3.new(16, 3.5, 4), Vector3.new(px, 2.3, zc + 3), Color3.fromRGB(160, 105, 60), plaza)
	for _, ox in ipairs({ -7.4, 7.4 }) do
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
		bloque("PataTablero", Vector3.new(1, 2, 0.8), Vector3.new(26 + ox, 1, zc - 4), Color3.fromRGB(140, 90, 50), plaza)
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
	cartel(cuerpo, "Duende Pompón", 5.5, Color3.fromRGB(255, 240, 150), 8, 1.8)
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
		for _, p in ipairs({ Vector3.new(-40, 1, zc - 16), Vector3.new(40, 1, zc - 16), Vector3.new(-40, 1, zc + 16), Vector3.new(40, 1, zc + 16) }) do
			arbol(p, plaza, Color3.fromRGB(30, 130, 70), 4, true)
			adorno("Estrella", Vector3.new(1.6, 1.6, 0.6), p + Vector3.new(0, 12.4, 0), Color3.fromRGB(255, 220, 60), plaza, Enum.Material.Neon)
		end
		for k = 1, 6 do
			local c = ({ Color3.fromRGB(230, 50, 60), Color3.fromRGB(60, 160, 255), Color3.fromRGB(255, 210, 60) })[(k % 3) + 1]
			local r = bloque("Regalo", Vector3.new(2.4, 2.2, 2.4), Vector3.new(-50 + k * 3.2, 1.7, zc - 15), c, plaza)
			adorno("Lazo", Vector3.new(2.5, 2.3, 0.5), r.Position, Color3.new(1, 1, 1), plaza)
		end
	end
	-- se arma en el centro y se mueve a su lugar (a un costado de los corrales)
	local mover = Vector3.new(M.PlazaX, 0, M.PlazaZ - zc)
	for _, d in ipairs(plaza:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CFrame = d.CFrame + mover
		end
	end
	return plaza
end

local function construirAlrededores()
	local f = Instance.new("Folder")
	f.Name = "Alrededores"
	f.Parent = carpeta
	-- desde el último corral del lado -X hasta la plaza (lado +X), con 20 studs de margen
	local xIzq = -math.max((M.Corrales - 1) / 2 * M.Separacion + M.CorralAncho / 2 + 20, M.CampoX + M.Meseta)
	local xDer = math.max(M.PlazaX + PLAZA_MEDIO + 6, (M.Corrales - 1) / 2 * M.Separacion + M.CorralAncho / 2 + 20, M.CampoX + M.Meseta)
	local zFrente = Config.Zonas[1].ZDesde
	local zAtras = M.CorralZ - M.CorralFondo / 2 - 22
	-- pasto bajo corrales, plataformas y plaza (llega hasta el muro de adelante, no por debajo de él)
	cuadros("Pasto", xIzq, xDer, zAtras, zFrente - 6, { Color3.fromRGB(84, 214, 64), Color3.fromRGB(110, 232, 84) }, f, 0.45)
	local muro = Config.Zonas[1].Muro
	-- los muros de los costados terminan donde empieza el muro de adelante (sin caras parejas)
	muroZ(xIzq - 3, zAtras, zFrente - 6, muro, f)
	muroZ(xDer + 3, zAtras, zFrente - 6, muro, f)
	muroX(zAtras - 3, xIzq - 6, xDer + 6, muro, f)
	-- frente: muro alto a los lados de la boca del pasillo (el único camino es el pasillo)
	muroX(zFrente - 3, xIzq - 6, -M.CampoX, muro, f)
	muroX(zFrente - 3, M.CampoX, xDer + 6, muro, f)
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
		spawn.Position = Vector3.new(M.PlazaX, 1, M.PlazaZ)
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

local function textoPlataforma(indice: number, nombre: string?)
	local tabla = corrales[indice] and corrales[indice]:FindFirstChild("CartelPlataforma")
	local t = tabla and tabla:FindFirstChild("Texto", true) :: TextLabel?
	if t then
		t.Text = nombre and (indice .. " · " .. nombre) or ("Plataforma " .. indice)
	end
end

function Mapa.AsignarCorral(jugador: Player): number?
	for _, i in ipairs(ORDEN) do
		if not duenos[i] then
			duenos[i] = jugador
			local corral = corrales[i]
			corral:SetAttribute("Dueno", jugador.UserId)
			textoDueno(corral, "Corral de " .. jugador.DisplayName)
			textoPlataforma(i, jugador.DisplayName)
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
			textoPlataforma(i, nil)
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
