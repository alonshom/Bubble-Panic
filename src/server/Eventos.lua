-- Eventos del servidor (plan 1.11) y el reparto de regalos de temporada.
--  * Viento a favor: cada 30 min, 5 min de burbujas +30% más lejos.
--  * Hora Arcoíris: cada hora, 10 min de x2 suerte.
--  * Animal Estrella: cada 15 min aparece un animal raro brillante (suerte x3 al atraparlo).
--  * Reparto de regalos: cada 30 min, cada ticket (1 por animal atrapado) da dinero. Nadie pierde:
--    no es una rifa ni se paga nada.
-- Los tiempos se publican como atributos de ReplicatedStorage (hora del servidor) para el cliente.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotos = require(script.Parent.Remotos)
local Mapa = require(script.Parent.Mapa)
local Estado = require(script.Parent.Estado)
local Animales = require(script.Parent.Animales)

local E = Config.Eventos
local Eventos = {}

local function ahora(): number
	return Workspace:GetServerTimeNow()
end

local function poner(nombre: string, valor: number)
	ReplicatedStorage:SetAttribute(nombre, valor)
end

local function leer(nombre: string): number
	return ReplicatedStorage:GetAttribute(nombre) or 0
end

function Eventos.Alcance(): number
	return ahora() < leer("VientoHasta") and E.Viento.Alcance or 1
end

function Eventos.Suerte(): number
	return ahora() < leer("ArcoirisHasta") and E.Arcoiris.Suerte or 1
end

local function avisarTodos(texto: string, color: string?)
	for _, j in ipairs(Players:GetPlayers()) do
		Remotos.Avisar(j, texto, color)
	end
end

local function reloj(seg: number): string
	seg = math.max(0, math.floor(seg))
	return string.format("%d:%02d", seg // 60, seg % 60)
end

local function repartir()
	for _, j in ipairs(Players:GetPlayers()) do
		local d = Estado.Obtener(j)
		if d and d.Tickets > 0 then
			local ingreso = j:GetAttribute("Ingreso") or 0
			local premio = math.floor(math.max(100, ingreso * E.Regalos.DineroPorTicket) * d.Tickets)
			d.Dinero += premio
			Remotos.Sonar(j, "Nuevo")
			Remotos.Avisar(j, "🎁 ¡Reparto de regalos! " .. d.Tickets .. " tickets = " .. Formulas.Dinero(premio), "oro")
			d.Tickets = 0
			Estado.Publicar(j)
		elseif d then
			Remotos.Avisar(j, "🎁 Reparto de regalos: atrapa animales para ganar tickets", "azul")
		end
	end
end

function Eventos.Iniciar()
	local t = ahora()
	poner("VientoProximo", t + E.Viento.CadaMinutos * 60)
	poner("ArcoirisProximo", t + E.Arcoiris.CadaMinutos * 60)
	poner("EstrellaProximo", t + E.Estrella.CadaMinutos * 60)
	poner("RegalosProximo", t + E.Regalos.CadaMinutos * 60)
	poner("VientoHasta", 0)
	poner("ArcoirisHasta", 0)

	task.spawn(function()
		while true do
			task.wait(1)
			local n = ahora()
			if n >= leer("VientoProximo") then
				poner("VientoHasta", n + E.Viento.DuraMinutos * 60)
				poner("VientoProximo", n + E.Viento.CadaMinutos * 60)
				avisarTodos("🌬 ¡VIENTO A FAVOR! Burbujas +" .. math.floor((E.Viento.Alcance - 1) * 100 + 0.5) .. "% más lejos por " .. E.Viento.DuraMinutos .. " min", "azul")
			end
			if n >= leer("ArcoirisProximo") then
				poner("ArcoirisHasta", n + E.Arcoiris.DuraMinutos * 60)
				poner("ArcoirisProximo", n + E.Arcoiris.CadaMinutos * 60)
				avisarTodos("🌈 ¡HORA ARCOÍRIS! x" .. E.Arcoiris.Suerte .. " suerte por " .. E.Arcoiris.DuraMinutos .. " min", "oro")
			end
			if n >= leer("EstrellaProximo") then
				poner("EstrellaProximo", n + E.Estrella.CadaMinutos * 60)
				local nombre, zona = Animales.AparecerEstrella()
				if nombre then
					avisarTodos("⭐ ¡Animal Estrella! Un " .. nombre .. " brillante apareció en " .. zona .. ". ¡RÁPIDO!", "oro")
				end
			end
			if n >= leer("RegalosProximo") then
				poner("RegalosProximo", n + E.Regalos.CadaMinutos * 60)
				repartir()
			end

			local tablero = Mapa.Tablero()
			if tablero then
				local lineas = { "🎄 EVENTOS 🎄" }
				local vh, ah = leer("VientoHasta"), leer("ArcoirisHasta")
				table.insert(lineas, vh > n and ("🌬 Viento a favor: ¡ACTIVO! " .. reloj(vh - n)) or ("🌬 Viento a favor en " .. reloj(leer("VientoProximo") - n)))
				table.insert(lineas, ah > n and ("🌈 Hora Arcoíris: ¡ACTIVA! " .. reloj(ah - n)) or ("🌈 Hora Arcoíris en " .. reloj(leer("ArcoirisProximo") - n)))
				table.insert(lineas, "⭐ Animal Estrella en " .. reloj(leer("EstrellaProximo") - n))
				table.insert(lineas, "🎁 PRÓXIMO REPARTO " .. reloj(leer("RegalosProximo") - n))
				tablero.Text = table.concat(lineas, "\n")
			end
		end
	end)
end

return Eventos
