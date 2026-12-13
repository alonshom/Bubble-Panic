-- Bubble Panic: punto de entrada del servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotos = require(script.Remotos)
local Mapa = require(script.Mapa)
local Datos = require(script.Datos)
local Estado = require(script.Estado)
local Animales = require(script.Animales)
local Corral = require(script.Corral)
local Soplido = require(script.Soplido)
local Tienda = require(script.Tienda)
local Recamara = require(script.Recamara)
local Eventos = require(script.Eventos)
local Compras = require(script.Compras)

Datos.Iniciar()
Mapa.Construir()
Animales.Iniciar()
Corral.Iniciar()
Soplido.Iniciar()
Tienda.Iniciar()
Recamara.Iniciar()
Eventos.Iniciar()
Compras.Iniciar()

local function entrar(jugador: Player)
	local d = Datos.Cargar(jugador) -- espera; nil = expulsado o ya se fue
	if not d then
		return
	end
	if not jugador.Parent then
		Datos.Salir(jugador) -- se fue mientras cargaba: soltar el bloqueo
		return
	end
	Estado.Crear(jugador, d)
	local indice = Mapa.AsignarCorral(jugador)
	if not indice then
		Remotos.Avisar(jugador, "El servidor está lleno de corrales. Prueba otro servidor.")
		return
	end
	Corral.Entrar(jugador, indice)
	Recamara.Entrar(jugador)
	local function aparecer(personaje: Model)
		task.wait()
		personaje:PivotTo(Mapa.CFrameSalida(indice))
	end
	jugador.CharacterAdded:Connect(aparecer)
	if jugador.Character then
		aparecer(jugador.Character)
	end
end

Players.PlayerAdded:Connect(entrar)
for _, jugador in ipairs(Players:GetPlayers()) do
	task.spawn(entrar, jugador)
end

Players.PlayerRemoving:Connect(function(jugador)
	Soplido.Salir(jugador)
	Corral.Salir(jugador)
	Recamara.Salir(jugador)
	Mapa.LiberarCorral(jugador)
	Datos.Salir(jugador) -- guarda y suelta el bloqueo (después de que Corral pase a la mochila lo que llevabas)
	Estado.Quitar(jugador)
end)

print(("[Bubble Panic] Servidor listo (versión %s). ¡Rojo conectado!"):format(Config.Version))
