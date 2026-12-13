-- Bubble Panic: punto de entrada del servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotos = require(script.Remotos)
local Mapa = require(script.Mapa)
local Estado = require(script.Estado)
local Animales = require(script.Animales)
local Corral = require(script.Corral)
local Soplido = require(script.Soplido)
local Tienda = require(script.Tienda)

Mapa.Construir()
Animales.Iniciar()
Corral.Iniciar()
Soplido.Iniciar()
Tienda.Iniciar()

local function entrar(jugador: Player)
	Estado.Crear(jugador)
	local indice = Mapa.AsignarCorral(jugador)
	if not indice then
		Remotos.Avisar(jugador, "El servidor está lleno de corrales. Prueba otro servidor.")
		return
	end
	Corral.Entrar(jugador, indice)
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
	Mapa.LiberarCorral(jugador)
	Estado.Quitar(jugador)
end)

print(("[Bubble Panic] Servidor listo (versión %s). ¡Rojo conectado!"):format(Config.Version))
