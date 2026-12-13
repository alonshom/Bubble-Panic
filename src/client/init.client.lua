-- Bubble Panic: punto de entrada del cliente.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Interfaz = require(script.Interfaz)
local Soplar = require(script.Soplar)
local Efectos = require(script.Efectos)
local CorralCliente = require(script.CorralCliente)

Interfaz.Iniciar()
Soplar.Iniciar()
Efectos.Iniciar()
CorralCliente.Iniciar()

print(("[Bubble Panic] Cliente listo (versión %s)."):format(Config.Version))
