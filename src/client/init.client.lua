-- Bubble Panic: punto de entrada del cliente.
-- Etapa 0: solo comprueba que Rojo está conectado.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

print(("[Bubble Panic] Cliente listo (versión %s)."):format(Config.Version))
