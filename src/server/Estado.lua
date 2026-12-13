-- Estado de cada jugador en memoria. Los datos vienen de Datos.Cargar (DataStore) y son
-- la MISMA tabla que se guarda: cambiar d.Dinero aquí es lo que luego se guarda.
-- Publica lo que el cliente necesita como atributos del Player (solo lectura para el cliente).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))

local Estado = {}
local datos: { [Player]: any } = {}

local function pruebasActivas(): boolean
	return Config.Pruebas.Activo == true and RunService:IsStudio()
end

function Estado.Crear(jugador: Player, d)
	local pruebas = pruebasActivas()
	if pruebas then
		-- con la ayuda de prueba la partida NO se guarda (ver Datos.lua), así que se puede pisar
		d.Dinero = math.max(d.Dinero, Config.Pruebas.Dinero)
		d.Pulmones = math.max(d.Pulmones, Config.Pruebas.Pulmones)
	end
	-- animal que estaba en brazos cuando el servidor se cerró: a la mochila
	if d.EnBrazos then
		table.insert(d.Mochila, d.EnBrazos)
		d.EnBrazos = nil
	end
	datos[jugador] = d

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local dinero = Instance.new("NumberValue")
	dinero.Name = "Dinero"
	dinero.Parent = ls
	ls.Parent = jugador

	if pruebas then
		warn("[Bubble Panic] AYUDA DE PRUEBA ACTIVA (Config.Pruebas). Apágala al terminar.")
	end
	Estado.Publicar(jugador)
	return d
end

function Estado.Obtener(jugador: Player)
	return datos[jugador]
end

function Estado.Quitar(jugador: Player)
	datos[jugador] = nil
end

-- Copia el estado a atributos del jugador para que la interfaz lo muestre.
function Estado.Publicar(jugador: Player)
	local d = datos[jugador]
	if not d then
		return
	end
	local ls = jugador:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Dinero")
	if v then
		(v :: NumberValue).Value = math.floor(d.Dinero)
	end
	jugador:SetAttribute("Dinero", d.Dinero)
	jugador:SetAttribute("Pulmones", d.Pulmones)
	jugador:SetAttribute("DistMax", Formulas.DistanciaMaxima(d.Pulmones))
	jugador:SetAttribute("Jabon", d.Jabon)
	local tienes = {}
	for id in pairs(d.Jabones) do
		table.insert(tienes, id)
	end
	jugador:SetAttribute("JabonesTienes", table.concat(tienes, ","))
	jugador:SetAttribute("Mochila", #d.Mochila)
	jugador:SetAttribute("Pendiente", math.floor(d.Pendiente))
end

function Estado.SumarDinero(jugador: Player, cantidad: number)
	local d = datos[jugador]
	if d then
		d.Dinero += cantidad
		Estado.Publicar(jugador)
	end
end

return Estado
