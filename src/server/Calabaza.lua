-- Arma la CALABAZA DE ENTRENAMIENTO (la usa Mapa.lua, una al lado de cada corral). Es una calabaza
-- de dos bolas, del alto de un jugador: el avatar se para detrás, la abraza y sopla por la boquilla.
-- Estilo bloques biselados: cada bola es un octágono con caras planas (cuñas inclinadas arriba y
-- abajo), con un cordón de cuadritos amarrado en la cintura, nudo y borla, y alas de cristal que
-- solo se ven desde la de Diamante. Todo con Parts (nada de la Toolbox) y sin choques, salvo un
-- cilindro invisible para no atravesarla. Cada pieza lleva el atributo "Pieza" para que
-- Recamara.lua la pinte según tu nivel: "Cuerpo", "Cordon", "Ala" o "Hueco" (el hoyo de la boquilla).
-- Medidas en studs sobre el piso; el frente (el lado del nudo) mira a +Z, hacia la línea de soplado.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Calabaza = {}

local ESCALA = Config.Recamara.Tamano -- las medidas de abajo son para tamaño 1
local TAN = math.tan(math.rad(22.5)) -- medio lado de un octágono = apotema x esto

-- Perfil del cuerpo: { altura, apotema del octágono }. Entre dos puntos seguidos va un prisma (misma
-- apotema) o un tronco con caras inclinadas. Bola de abajo, cintura (ahí va el cordón), bola de
-- arriba y hombro hasta la boquilla.
local PERFIL = {
	{ 0.00, 0.80 },
	{ 0.30, 1.25 },
	{ 0.75, 1.55 },
	{ 1.65, 1.55 },
	{ 2.10, 1.25 },
	{ 2.40, 0.90 },
	{ 2.75, 0.90 },
	{ 3.00, 1.12 },
	{ 3.55, 1.12 },
	{ 3.82, 0.80 },
	{ 3.95, 0.50 },
}
local BOCA_ABAJO, BOCA_ARRIBA, BOCA_APOTEMA, BOCA_GROSOR = 3.95, 4.25, 0.5, 0.16
Calabaza.Alto = BOCA_ARRIBA * ESCALA -- la boquilla queda a esta altura (a la boca de un avatar inclinado)

-- Apotema del cuerpo a la altura y (para que el cordón vaya pegado por fuera).
local function apotema(y: number): number
	for i = 1, #PERFIL - 1 do
		local a, b = PERFIL[i], PERFIL[i + 1]
		if y >= a[1] and y <= b[1] then
			return a[2] + (b[2] - a[2]) * (y - a[1]) / (b[1] - a[1])
		end
	end
	return PERFIL[#PERFIL][2]
end

local function normal(k: number): Vector3
	local a = math.rad(k * 45)
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

-- Centro del piso de la calabaza que se está armando: cada pieza se achica hacia aquí (ESCALA).
local origen = Vector3.zero
local function escalar(pos: Vector3): Vector3
	return origen + (pos - origen) * ESCALA
end

local function pieza(clase: string, nombre: string, tipo: string, tam: Vector3, cf: CFrame, padre: Instance): BasePart
	tam *= ESCALA
	cf = CFrame.new(escalar(cf.Position)) * cf.Rotation
	local p = Instance.new(clase) :: BasePart
	p.Name = nombre
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = tam
	p.CFrame = cf
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("Pieza", tipo)
	p.Parent = padre
	return p
end

-- Prisma octagonal macizo: 4 barras cruzadas (0°, 45°, 90° y 135°); juntas forman el octágono exacto.
local function prisma(base: Vector3, a: number, y0: number, y1: number, tipo: string, padre: Instance): BasePart
	local centro = base + Vector3.new(0, (y0 + y1) / 2, 0)
	local primera
	for k = 0, 3 do
		local p = pieza("Part", tipo, tipo, Vector3.new(2 * a, y1 - y0, 2 * a * TAN), CFrame.new(centro) * CFrame.Angles(0, -math.rad(k * 45), 0), padre)
		primera = primera or p
	end
	return primera :: BasePart
end

-- Tronco: va de la apotema a0 (abajo, en y0) a la a1 (arriba, en y1). Cada una de sus 8 caras es un
-- TRAPECIO exacto (más ancho del lado de la bola) hecho con una placa al medio y dos cuñas triangulares
-- a los lados: así los bordes de caras vecinas calzan justo, sin huecos ni puntas que se salgan. Las
-- placas tienen GROSOR hacia adentro; por dentro queda hueco, pero no se ve: arriba y abajo lo tapan
-- los tramos vecinos (y arriba de todo, el hoyo de la boquilla).
local GROSOR = 0.15
local function tronco(base: Vector3, a0: number, a1: number, y0: number, y1: number, padre: Instance)
	for k = 0, 7 do
		local n = normal(k)
		local u = Vector3.new(-n.Z, 0, n.X) -- a lo largo de la cara (horizontal)
		-- borde ancho (cw, ww) y borde angosto (cn, wn) de la cara
		local cAbajo = base + n * a0 + Vector3.new(0, y0, 0)
		local cArriba = base + n * a1 + Vector3.new(0, y1, 0)
		local cw, cn, ww, wn = cAbajo, cArriba, 2 * a0 * TAN, 2 * a1 * TAN
		if a1 > a0 then
			cw, cn, ww, wn = cArriba, cAbajo, wn, ww
		end
		local v = (cn - cw).Unit -- sube por la cara, del borde ancho al angosto
		local largo = (cn - cw).Magnitude
		local fuera = u:Cross(v)
		if fuera:Dot(n) < 0 then
			fuera = -fuera
		end
		local adentro = -fuera * (GROSOR / 2)
		-- la placa del medio (ancho del borde angosto)
		pieza("Part", "Cuerpo", "Cuerpo", Vector3.new(wn, largo, GROSOR), CFrame.fromMatrix((cw + cn) / 2 + adentro, u, v, u:Cross(v)), padre)
		-- las dos cuñas de los lados: su ángulo recto va junto a la placa, en el borde ancho
		local ala = (ww - wn) / 2
		if ala > 0.001 then
			for _, lado in ipairs({ 1, -1 }) do
				local z = -u * lado -- hacia la placa
				local centro = cw + u * (lado * (wn + ww) / 4) + v * (largo / 2) + adentro
				pieza("WedgePart", "Cuerpo", "Cuerpo", Vector3.new(GROSOR, largo, ala), CFrame.fromMatrix(centro, v:Cross(z), v, z), padre)
			end
		end
	end
end

-- Un tramo del cordón (cuadrito alargado) de a hasta b. `costado` es perpendicular al tramo (así
-- también sirve cuando el tramo baja derecho, sin que el giro quede indefinido).
local function tramo(a: Vector3, b: Vector3, costado: Vector3, grueso: number, padre: Instance)
	local largo = (b - a).Magnitude
	local medio = (a + b) / 2
	local atras = (a - b).Unit
	local derecha = costado:Cross(atras).Unit
	pieza("Part", "Cordon", "Cordon", Vector3.new(grueso, grueso, math.max(0.05, largo - 0.02)), CFrame.fromMatrix(medio, derecha, atras:Cross(derecha), atras), padre)
end

-- Cordón: dos vueltas de cuadritos en la cintura, nudo adelante a la derecha y dos colas que bajan
-- por la bola de abajo; la más larga termina en una borla.
local function cordon(base: Vector3, padre: Instance)
	local r = 1.0 -- apotema del centro del cordón (la cintura mide 0.9)
	local lado = 2 * r * TAN
	for _, y in ipairs({ 2.5, 2.68 }) do
		for k = 0, 7 do
			local n = normal(k)
			local t = Vector3.new(-n.Z, 0, n.X)
			for _, o in ipairs({ -lado / 4, lado / 4 }) do
				local pos = base + n * r + t * o + Vector3.new(0, y, 0)
				pieza("Part", "Cordon", "Cordon", Vector3.new(lado / 2 - 0.04, 0.17, 0.2), CFrame.lookAt(pos, pos + n), padre)
			end
		end
	end
	-- el nudo (en la cara de 45°: adelante y a la derecha vista de frente)
	local n = normal(1)
	local nudo = base + n * 1.17 + Vector3.new(0, 2.6, 0)
	pieza("Part", "Cordon", "Cordon", Vector3.new(0.42, 0.42, 0.34), CFrame.lookAt(nudo, nudo + n), padre)
	local nudo2 = base + n * 1.2 + Vector3.new(0, 2.32, 0)
	pieza("Part", "Cordon", "Cordon", Vector3.new(0.3, 0.2, 0.28), CFrame.lookAt(nudo2, nudo2 + n), padre)
	-- las dos colas: cuelgan del nudo como un cordón de verdad: bajan pegadas a la bola hasta su parte
	-- más ancha y desde ahí caen derecho (nunca vuelven a meterse). Pasos cortos: sin puntas que se salgan.
	for c, cola in ipairs({ { Grados = 50, Hasta = 0.85 }, { Grados = 38, Hasta = 1.35 } }) do
		local a = math.rad(cola.Grados)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local puntos = {}
		local y = 2.22
		local radio = 0
		while y >= cola.Hasta - 0.01 do
			radio = math.max(radio, apotema(y) / math.cos(math.rad(math.abs(cola.Grados - 45))) + 0.13)
			table.insert(puntos, base + dir * radio + Vector3.new(0, y, 0))
			y -= 0.2
		end
		for i = 1, #puntos - 1 do
			tramo(puntos[i], puntos[i + 1], Vector3.new(-dir.Z, 0, dir.X), 0.2, padre)
		end
		local fin = puntos[#puntos]
		if c == 1 then
			-- la borla: un capuchón y flecos que cuelgan
			local cap = fin - Vector3.new(0, 0.12, 0)
			pieza("Part", "Cordon", "Cordon", Vector3.new(0.32, 0.2, 0.32), CFrame.lookAt(cap, cap + dir), padre)
			for f = 0, 5 do
				local af = math.rad(f * 60)
				local o = Vector3.new(math.cos(af), 0, math.sin(af)) * 0.11
				local pos = cap + o + Vector3.new(0, -0.34, 0)
				pieza("Part", "Cordon", "Cordon", Vector3.new(0.08, 0.48, 0.08), CFrame.new(pos) * CFrame.Angles(o.Z * 0.6, 0, -o.X * 0.6), padre)
			end
		else
			pieza("Part", "Cordon", "Cordon", Vector3.new(0.26, 0.22, 0.26), CFrame.lookAt(fin, fin + dir), padre)
		end
	end
end

-- Boquilla: un aro de 8 bloques arriba y, adentro, un hoyo oscuro. Ahí sale el aire al soplar.
local function boquilla(base: Vector3, padre: Instance): BasePart
	local alto = BOCA_ARRIBA - BOCA_ABAJO
	local lado = 2 * BOCA_APOTEMA * TAN
	for k = 0, 7 do
		local n = normal(k)
		local pos = base + n * (BOCA_APOTEMA - BOCA_GROSOR / 2) + Vector3.new(0, BOCA_ABAJO + alto / 2, 0)
		pieza("Part", "Cuerpo", "Cuerpo", Vector3.new(lado, alto, BOCA_GROSOR), CFrame.lookAt(pos, pos + n), padre)
	end
	-- el hoyo: un octágono oscuro un poco más abajo del borde (queda metido en el aro)
	return prisma(base, BOCA_APOTEMA - BOCA_GROSOR + 0.02, BOCA_ARRIBA - 0.32, BOCA_ARRIBA - 0.09, "Hueco", padre)
end

-- Alas de cristal (desde la de Diamante): plumas en abanico a cada lado de la bola de arriba, con
-- punta. Cada pluma guarda su bisagra para que el cliente las haga aletear.
local PLUMAS = { -- { grados sobre la horizontal, largo, adelante (capa) }
	{ 12, 1.0, 0 },
	{ 30, 1.15, 0 },
	{ 48, 1.05, 0 },
	{ 66, 0.8, 0 },
	{ 21, 0.7, 0.14 },
	{ 40, 0.75, 0.14 },
	{ 57, 0.6, 0.14 },
}
local function alas(base: Vector3, padre: Instance)
	for _, lado in ipairs({ 1, -1 }) do
		local bisagra = base + Vector3.new(lado * 1.0, 3.4, 0.12)
		for _, pl in ipairs(PLUMAS) do
			local a = math.rad(pl[1])
			local dir = Vector3.new(lado * math.cos(a), math.sin(a), 0)
			local inicio = bisagra + Vector3.new(0, 0, pl[3]) + dir * 0.12
			local centro = inicio + dir * (pl[2] / 2)
			local pluma = pieza("Part", "Ala", "Ala", Vector3.new(0.12, 0.28, pl[2]), CFrame.lookAt(centro, centro + dir), padre)
			local puntaPos = inicio + dir * (pl[2] + 0.16)
			local punta = pieza("WedgePart", "Ala", "Ala", Vector3.new(0.12, 0.28, 0.32), CFrame.lookAt(puntaPos, puntaPos + dir), padre)
			for _, p in ipairs({ pluma, punta }) do
				p.CastShadow = false
				p.Transparency = 1
				p:SetAttribute("Bisagra", escalar(bisagra))
				p:SetAttribute("Lado", lado)
				p:SetAttribute("Base", p.CFrame)
			end
		end
	end
end

local function emisor(nombre: string, padre: Instance, colores: ColorSequence): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = nombre
	e.Color = colores
	e.LightEmission = 0.6
	e.Enabled = false
	e.Parent = padre
	return e
end

-- Arma la calabaza con su base (el centro del piso) en `base`. Devuelve el modelo "Calabaza".
function Calabaza.Construir(base: Vector3, padre: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Calabaza"
	m:SetAttribute("Base", base) -- el cliente la infla y desinfla desde aquí (el centro del piso)
	origen = base
	for i = 1, #PERFIL - 1 do
		local a, b = PERFIL[i], PERFIL[i + 1]
		if a[2] == b[2] then
			prisma(base, a[2], a[1], b[1], "Cuerpo", m)
		else
			tronco(base, a[2], b[2], a[1], b[1], m)
		end
	end
	local hueco = boquilla(base, m)
	cordon(base, m)
	alas(base, m)

	-- para no atravesarla (invisible): un cilindro un poco más chico que la bola de abajo
	local choque = Instance.new("Part")
	choque.Name = "Choque"
	choque.Shape = Enum.PartType.Cylinder
	choque.Anchored = true
	choque.Transparency = 1
	choque.CanTouch = false
	choque.Size = Vector3.new(4, 2.7, 2.7) * ESCALA
	choque.CFrame = CFrame.new(escalar(base + Vector3.new(0, 2, 0))) * CFrame.Angles(0, 0, math.pi / 2)
	choque.Parent = m
	m.PrimaryPart = choque

	-- la boquilla: de aquí sale una bocanada de aire con cada soplido (la lanza el cliente)
	local soplo = Instance.new("Attachment")
	soplo.Name = "Soplo"
	soplo.Position = Vector3.new(0, 0.2 * ESCALA, 0)
	soplo.Parent = hueco
	local bocanada = emisor("Bocanada", soplo, ColorSequence.new(Color3.fromRGB(235, 250, 255)))
	bocanada.Size = NumberSequence.new(0.35, 1.3)
	bocanada.Transparency = NumberSequence.new(0.25, 1)
	bocanada.Lifetime = NumberRange.new(0.6, 0.9)
	bocanada.Speed = NumberRange.new(2.5, 4)
	bocanada.SpreadAngle = Vector2.new(18, 18)
	bocanada.EmissionDirection = Enum.NormalId.Top

	-- destellos: siempre en las de gema (los prende Recamara.lua) y en ráfaga al mejorar (el cliente)
	local brillo = emisor("Brillo", choque, ColorSequence.new(Color3.fromRGB(255, 255, 255)))
	brillo.Size = NumberSequence.new(0.3, 0)
	brillo.Transparency = NumberSequence.new(0, 1)
	brillo.Lifetime = NumberRange.new(0.5, 0.9)
	brillo.Speed = NumberRange.new(0.3, 0.8)
	brillo.Rate = 6
	brillo.Shape = Enum.ParticleEmitterShape.Cylinder
	brillo.LightEmission = 1
	local mejora = emisor("Mejora", choque, ColorSequence.new(Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 255, 255)))
	mejora.Size = NumberSequence.new(0.6, 0)
	mejora.Transparency = NumberSequence.new(0, 1)
	mejora.Lifetime = NumberRange.new(0.7, 1.2)
	mejora.Speed = NumberRange.new(6, 10)
	mejora.SpreadAngle = Vector2.new(180, 180)
	mejora.LightEmission = 1

	m.Parent = padre
	return m
end

return Calabaza
