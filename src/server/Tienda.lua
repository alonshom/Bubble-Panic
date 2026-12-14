-- Tienda de jabones (10 jabones, cada uno pide un nivel de soplador). Todo se valida en el servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotos = require(script.Parent.Remotos)
local Estado = require(script.Parent.Estado)

local Tienda = {}

local function comprar(jugador: Player, id: any)
	local d = Estado.Obtener(jugador)
	local jabon = typeof(id) == "string" and Formulas.Jabon(id)
	if not d or not jabon then
		return
	end
	if d.Jabones[jabon.Id] then
		d.Jabon = jabon.Id
		Estado.Publicar(jugador)
		return
	end
	if d.Nivel < jabon.Nivel then
		Remotos.Sonar(jugador, "Error")
		Remotos.Avisar(jugador, "Necesitas nivel " .. jabon.Nivel .. " (sube de nivel soplando tu Calabaza de Entrenamiento)", "rojo")
		return
	end
	if d.Dinero < jabon.Precio then
		Remotos.Sonar(jugador, "Error")
		Remotos.Avisar(jugador, "Te faltan " .. Formulas.Dinero(jabon.Precio - d.Dinero), "rojo")
		return
	end
	d.Dinero -= jabon.Precio
	d.Jabones[jabon.Id] = true
	d.Jabon = jabon.Id
	Estado.Publicar(jugador)
	Remotos.Sonar(jugador, "Compra")
	Remotos.Avisar(jugador, "¡Compraste " .. jabon.Nombre .. "!", "verde")
end

local function equipar(jugador: Player, id: any)
	local d = Estado.Obtener(jugador)
	if d and typeof(id) == "string" and d.Jabones[id] and Formulas.Jabon(id) then
		d.Jabon = id
		Estado.Publicar(jugador)
	end
end

function Tienda.Iniciar()
	Remotos.Tienda.OnServerEvent:Connect(function(jugador, accion, id)
		if accion == "Comprar" then
			comprar(jugador, id)
		elseif accion == "Equipar" then
			equipar(jugador, id)
		end
	end)
end

return Tienda
