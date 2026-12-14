-- Anima a los animales que tienen rig (etiqueta "Animal", los arma src/server/ModeloAnimal.lua).
-- Lee el atributo "Anim" del modelo (reposo, caminar, correr, susto, feliz, comer, dormir, brazos)
-- y mueve cada pieza con Motor6D.Transform. También cambia ojos y boca según la animación.
-- Los animales del corral (etiqueta "Paseo", ver Corral.lua) además PASEAN LIBRES: en cada cuadro se
-- calcula dónde van con src/shared/Paseo.lua (con el reloj del servidor: todos los ven igual) y se
-- mueve su base; la animación la decide el paseo (caminar, comer, dormir...). Los de bloques (sin rig)
-- también pasean: van dando saltitos.
-- Las animaciones son LAS MISMAS que en tools/modelos/visor.html: si cambias una, cambia la otra.
-- Convención (grados): rot X positivo = el frente sube / la pata va hacia adelante.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Rigs = require(Shared:WaitForChild("Rigs"))
local Paseo = require(Shared:WaitForChild("Paseo"))

local Animador = {}

type Registro = {
	modelo: Model,
	rig: any, -- nil = modelo de bloques (sin articulaciones: solo pasea)
	k: number,
	motores: { [string]: Motor6D },
	trans: { [string]: CFrame },
	caras: { [string]: { BasePart } },
	caraActual: string,
	fase: number,
	paseo: Paseo.Datos?, -- solo los animales del corral
}

local registros: { [Model]: Registro } = {}

local sin, cos, abs, rad = math.sin, math.cos, math.abs, math.rad

-- ===== estado del animal que se está animando =====
local cur: Registro = nil :: any

local function has(n: string): boolean
	return cur.motores[n] ~= nil
end
-- giro (grados) y desplazamiento (unidades del modelo) de una pieza; se juntan en Transform
local giros: { [string]: CFrame } = {}
local desp: { [string]: Vector3 } = {}
local function rot(n: string, x: number?, y: number?, z: number?)
	if cur.motores[n] then
		giros[n] = CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0))
	end
end
local function off(n: string, x: number?, y: number?, z: number?)
	if cur.motores[n] then
		desp[n] = Vector3.new(x or 0, y or 0, z or 0)
	end
end
local function cadera(): number
	for _, p in ipairs({ "PataDI", "PataI" }) do
		local pz = cur.rig.Piezas[p]
		if pz then
			return pz.Pivote.Y
		end
	end
	return 0
end

local function colaDragon(a: number, f: number, fase: number)
	rot("Cola1", 0, sin(f) * a)
	rot("Cola2", 0, sin(f - fase) * a * 1.3)
	rot("Cola3", 0, sin(f - 2 * fase) * a * 1.6)
end
local function nada(): boolean
	return has("AletaI") or has("Tentaculo1")
end
local function nadar(t: number, v: number)
	if has("AletaI") then
		off("Cuerpo", 0, sin(t * 2) * 0.1, 0)
		rot("Cuerpo", 0, -sin(t * 6 * v) * 5)
		rot("Cola", 0, sin(t * 6 * v) * 25)
		rot("AletaI", 0, sin(t * 6 * v) * 30)
		rot("AletaD", 0, -sin(t * 6 * v) * 30)
		rot("AletaArriba", 0, sin(t * 6 * v - 1) * 10)
	end
	if has("Tentaculo1") then
		off("Cuerpo", 0, sin(t * 3 * v) * 0.15, 0)
		local i = 0
		for n in pairs(cur.motores) do
			if string.sub(n, 1, 9) == "Tentaculo" then
				rot(n, sin(t * 4 * v + i) * 25, 0, cos(t * 4 * v + i) * 12)
				i += 1
			end
		end
	end
end

local ANIM: { [string]: (number, number?) -> () } = {}

ANIM.reposo = function(t)
	local s = sin(t * 2.2)
	if nada() then
		nadar(t, 0.5)
		return
	end
	off("Cuerpo", 0, s * 0.03, 0)
	rot("Cuello", s * 3)
	rot("Cabeza", -s * 4, sin(t * 0.9) * 12, 0)
	rot("OrejaI", 0, 0, sin(t * 1.3) * 6)
	rot("OrejaD", 0, 0, -sin(t * 1.3) * 6)
	rot("Cola", 0, sin(t * 1.6) * 15)
	colaDragon(12, t * 1.6, 0.6)
	rot("AlaI", 0, 0, -8 + s * 6)
	rot("AlaD", 0, 0, 8 - s * 6)
	rot("BrazoI", 0, 0, -s * 5)
	rot("BrazoD", 0, 0, s * 5)
end

ANIM.caminar = function(t, vel)
	local v = vel or 1
	if nada() then
		nadar(t, v)
		return
	end
	local bip = has("PataI")
	local w = t * (bip and 10 or 7) * v
	local s = sin(w)
	local A = 30 * math.min(v, 1.5)
	off("Cuerpo", 0, abs(cos(w)) * 0.06 * v, 0)
	rot("Cuerpo", v > 1 and -4 or 0, 0, s * (bip and 7 or 2))
	rot("PataDI", s * A)
	rot("PataTD", s * A)
	rot("PataDD", -s * A)
	rot("PataTI", -s * A)
	rot("PataDI2", math.max(0, -cos(w)) * -35)
	rot("PataTD2", math.max(0, -cos(w)) * -35)
	rot("PataDD2", math.max(0, cos(w)) * -35)
	rot("PataTI2", math.max(0, cos(w)) * -35)
	rot("PataI", s * (A + 5))
	rot("PataD", -s * (A + 5))
	rot("BrazoI", -s * 25)
	rot("BrazoD", s * 25)
	rot("Cuello", sin(w * 2) * 4)
	rot("Cabeza", -sin(w * 2) * 5)
	rot("OrejaI", v > 1 and 30 or sin(w * 2) * 6)
	rot("OrejaD", v > 1 and 30 or sin(w * 2) * 6)
	rot("Cola", v > 1 and -20 or 0, -s * 14 * v)
	colaDragon(14, -w, 0.7)
	if v > 1 then
		local f = abs(sin(w))
		rot("AlaI", 0, 0, -15 - f * 35)
		rot("AlaD", 0, 0, 15 + f * 35)
	else
		rot("AlaI", 0, 0, -10 + s * 5)
		rot("AlaD", 0, 0, 10 + s * 5)
	end
end

ANIM.correr = function(t)
	ANIM.caminar(t, 2)
end

ANIM.susto = function(t)
	local k = abs(sin(t * 6))
	if nada() then
		nadar(t, 3)
		off("Cuerpo", 0, k * 0.4, 0)
		return
	end
	off("Cuerpo", 0, k * 0.4, 0)
	rot("Cuerpo", 10 * k)
	rot("Cabeza", 15)
	rot("Cuello", 10)
	rot("OrejaI", -10, 0, -12)
	rot("OrejaD", -10, 0, 12)
	rot("PataDI", 25)
	rot("PataDD", 25)
	rot("PataTI", -25)
	rot("PataTD", -25)
	rot("PataI", 0, 0, -15)
	rot("PataD", 0, 0, 15)
	rot("AlaI", 0, 0, -60)
	rot("AlaD", 0, 0, 60)
	rot("BrazoI", 0, 0, -70)
	rot("BrazoD", 0, 0, 70)
	rot("Cola", -35)
	rot("Cola1", -25)
	rot("Cola2", -15)
end

ANIM.feliz = function(t)
	local k = abs(sin(t * 5))
	if nada() then
		nadar(t, 1.5)
		rot("Cuerpo", 0, t * 120 % 360)
		return
	end
	off("Cuerpo", 0, k * 0.25, 0)
	rot("Cuerpo", 0, sin(t * 2.5) * 15)
	rot("Cabeza", 8 + sin(t * 5) * 6)
	rot("Cola", 0, sin(t * 14) * 30)
	colaDragon(25, t * 14, 0.5)
	rot("OrejaI", 0, 0, sin(t * 10) * 15)
	rot("OrejaD", 0, 0, -sin(t * 10) * 15)
	local f = 20 + sin(t * 12) * 25
	rot("AlaI", 0, 0, -f)
	rot("AlaD", 0, 0, f)
	local b = 60 + sin(t * 10) * 25
	rot("BrazoI", 0, 0, -b)
	rot("BrazoD", 0, 0, b)
	rot("PataDI", 20 * k)
	rot("PataDD", 20 * k)
	rot("PataTI", -20 * k)
	rot("PataTD", -20 * k)
end

ANIM.comer = function(t)
	ANIM.reposo(t)
	if nada() then
		return
	end
	rot("Cuerpo", -5)
	rot("Cuello", -25)
	rot("Cabeza", -30 + sin(t * 8) * 6, sin(t * 1.3) * 8)
end

ANIM.dormir = function(t)
	local r = sin(t * 1.5)
	if nada() then
		nadar(t, 0.25)
		return
	end
	off("Cuerpo", 0, -cadera() * 0.8 + r * 0.02, 0)
	rot("Cabeza", -20)
	rot("Cuello", -15)
	rot("PataDI", 80)
	rot("PataDD", 80)
	rot("PataTI", -80)
	rot("PataTD", -80)
	rot("PataDI2", -10)
	rot("PataDD2", -10)
	rot("PataTI2", 10)
	rot("PataTD2", 10)
	rot("PataI", 75)
	rot("PataD", 75)
	rot("OrejaI", 0, 0, 25)
	rot("OrejaD", 0, 0, -25)
	rot("AlaI", 0, 0, 5)
	rot("AlaD", 0, 0, -5)
	rot("BrazoI", 0, 0, 5)
	rot("BrazoD", 0, 0, -5)
	rot("Cola", 20)
	colaDragon(4, t, 0.6)
end

ANIM.brazos = function(t)
	if nada() then
		nadar(t, 2)
		return
	end
	rot("PataDI", sin(t * 8) * 30)
	rot("PataDD", sin(t * 8 + math.pi) * 30)
	rot("PataTI", sin(t * 8 + math.pi / 2) * 25)
	rot("PataTD", sin(t * 8 + math.pi * 1.5) * 25)
	rot("PataI", sin(t * 8) * 35)
	rot("PataD", sin(t * 8 + math.pi) * 35)
	rot("Cola", 0, sin(t * 10) * 25)
	colaDragon(18, t * 10, 0.5)
	rot("Cabeza", 5, sin(t * 2) * 20)
	local f = 10 + sin(t * 14) * 20
	rot("AlaI", 0, 0, -f)
	rot("AlaD", 0, 0, f)
	rot("BrazoI", 0, 0, -40 - sin(t * 9) * 20)
	rot("BrazoD", 0, 0, 40 + sin(t * 9) * 20)
end

-- Modelos de bloques (sin patas que se muevan): al caminar van dando saltitos y, contentos, saltan.
local function saltito(anim: string, t: number, vel: number): number
	if anim == "caminar" then
		return abs(sin(t * 8 * math.max(vel, 0.6))) * 0.35
	elseif anim == "feliz" then
		return abs(sin(t * 5)) * 0.6
	end
	return 0
end

-- ===== caras =====
local EXP: { [string]: { string } } = {
	reposo = { "defecto", "defecto" },
	caminar = { "defecto", "defecto" },
	correr = { "decidido", "abierta" },
	susto = { "susto", "grito" },
	feliz = { "feliz", "abierta" },
	comer = { "feliz", "mastica" },
	dormir = { "cerrado", "dormido" },
	brazos = { "estrellas", "sonrisa" },
}

local function contiene(lista: { string }, x: string): boolean
	return table.find(lista, x) ~= nil
end

local function mostrar(r: Registro, nombre: string?, si: boolean)
	if not nombre then
		return
	end
	local partes = r.caras[nombre]
	if partes then
		for _, p in ipairs(partes) do
			p.LocalTransparencyModifier = 0
			p.Transparency = si and 0 or 1
		end
	end
end

local function expresion(r: Registro, anim: string, t: number)
	local cara = r.rig.Cara
	if not cara then
		return
	end
	local e = EXP[anim] or EXP.reposo
	local o = e[1] == "defecto" and cara.Ojos or e[1]
	local b: string? = e[2] == "defecto" and cara.Boca or e[2]
	if anim == "comer" and math.floor(t * 4) % 2 == 1 then
		b = "plana" -- masticar
	end
	if (anim == "reposo" or anim == "caminar") and (t % 3) > 2.85 then
		o = "cerrado" -- parpadeo
	end
	if not contiene(cara.VariantesOjos, o) then
		o = cara.Ojos
	end
	if b and not contiene(cara.VariantesBoca, b) then
		b = cara.Boca
	end
	local clave = o .. "|" .. tostring(b)
	if clave == r.caraActual then
		return
	end
	local antes = string.split(r.caraActual, "|")
	mostrar(r, "Ojos_" .. antes[1], false)
	if antes[2] and antes[2] ~= "nil" then
		mostrar(r, "Boca_" .. antes[2], false)
	end
	mostrar(r, "Ojos_" .. o, true)
	if b then
		mostrar(r, "Boca_" .. b, true)
	end
	r.caraActual = clave
end

-- ===== registro de modelos =====

-- Datos del paseo (atributos que pone Corral.lua en el servidor). nil si faltan.
local function leerPaseo(modelo: Model): Paseo.Datos?
	local centro = modelo:GetAttribute("PaseoCentro")
	local medio = modelo:GetAttribute("PaseoMedio")
	local semilla = modelo:GetAttribute("PaseoSemilla")
	if typeof(centro) ~= "Vector3" or typeof(medio) ~= "Vector2" or type(semilla) ~= "number" then
		return nil
	end
	local desde = modelo:GetAttribute("PaseoDesde")
	local inicio = modelo:GetAttribute("PaseoInicio")
	if typeof(desde) == "Vector3" and type(inicio) == "number" then
		return Paseo.Nuevo(centro, medio, semilla, desde, inicio)
	end
	return Paseo.Nuevo(centro, medio, semilla)
end

local function registrar(modelo: Instance)
	if not modelo:IsA("Model") or registros[modelo] then
		return
	end
	local rig = Rigs[modelo:GetAttribute("Especie") or ""]
	local pasea = CollectionService:HasTag(modelo, "Paseo")
	if not rig and not pasea then
		return
	end
	local r: Registro = {
		modelo = modelo,
		rig = rig,
		k = modelo:GetAttribute("Escala") or 1,
		motores = {},
		trans = {},
		caras = {},
		caraActual = "",
		fase = math.random() * 20,
		paseo = pasea and leerPaseo(modelo) or nil,
	}
	if pasea then
		-- por si los atributos llegan después que el modelo
		modelo.AttributeChanged:Connect(function(nombre)
			if string.sub(nombre, 1, 5) == "Paseo" then
				r.paseo = leerPaseo(modelo)
			end
		end)
	end
	if not rig then
		registros[modelo] = r
		return
	end
	-- las piezas llegan por la red de a poco: se buscan otra vez si faltan
	local function buscar()
		for _, d in ipairs(modelo:GetDescendants()) do
			if d:IsA("Motor6D") and rig.Piezas[d.Name] then
				r.motores[d.Name] = d
			end
		end
		if rig.Cara then
			for _, grupo in ipairs(modelo:GetChildren()) do
				local n = grupo.Name
				local pre = string.sub(n, 1, 5)
				if grupo:IsA("Model") and (pre == "Ojos_" or pre == "Boca_") then
					local lista = {}
					for _, p in ipairs(grupo:GetChildren()) do
						if p:IsA("BasePart") and not p:GetAttribute("Invisible") then
							table.insert(lista, p)
						end
					end
					r.caras[n] = lista
				end
			end
			local c = rig.Cara
			r.caraActual = c.Ojos .. "|" .. tostring(c.Boca)
		end
	end
	buscar()
	modelo.DescendantAdded:Connect(function(d)
		if d:IsA("Motor6D") or d:IsA("BasePart") then
			task.defer(buscar)
		end
	end)
	registros[modelo] = r
end

local function quitar(modelo: Instance)
	registros[modelo :: Model] = nil
end

local function paso()
	local cam = Workspace.CurrentCamera
	local ojo = cam and cam.CFrame.Position or Vector3.zero
	local lejos = Config.Arte.DistanciaAnimar
	local ahora = os.clock()
	local reloj = Workspace:GetServerTimeNow()
	for modelo, r in pairs(registros) do
		if not modelo.Parent then
			registros[modelo] = nil
			continue
		end
		local base = modelo.PrimaryPart
		if base and (base.Position - ojo).Magnitude > lejos then
			continue
		end
		local t = ahora + r.fase
		local anim: string
		local vel: number? = nil
		local paseo = r.paseo
		if paseo then
			if not base then
				continue -- la base todavía no llega por la red
			end
			local x, z, ang, a, v = Paseo.Pose(paseo, reloj)
			local y = paseo.Y
			if not r.rig then
				y += saltito(a, t, v) * r.k
			end
			base.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, ang, 0)
			anim, vel = a, v
		else
			anim = modelo:GetAttribute("Anim") or "reposo"
		end
		if not r.rig then
			continue
		end
		cur = r
		table.clear(giros)
		table.clear(desp)
		local f = ANIM[anim] or ANIM.reposo
		f(t, vel)
		for n, m in pairs(r.motores) do
			local g = giros[n]
			local d = desp[n]
			if g or d then
				m.Transform = CFrame.new((d or Vector3.zero) * r.k) * (g or CFrame.identity)
			else
				m.Transform = CFrame.identity
			end
		end
		expresion(r, anim, t)
	end
end

function Animador.Iniciar()
	-- "Animal" = tiene rig; "Paseo" = está en un corral (puede ser de bloques)
	for _, etiqueta in ipairs({ "Animal", "Paseo" }) do
		for _, m in ipairs(CollectionService:GetTagged(etiqueta)) do
			registrar(m)
		end
		CollectionService:GetInstanceAddedSignal(etiqueta):Connect(registrar)
		CollectionService:GetInstanceRemovedSignal(etiqueta):Connect(quitar)
	end
	RunService.PreSimulation:Connect(paso)
end

return Animador
