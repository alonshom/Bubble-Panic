-- Bubble Panic: punto de entrada del servidor.
-- Etapa 0: solo comprueba que Rojo está conectado.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

print(("[Bubble Panic] Servidor listo (versión %s). ¡Rojo conectado!"):format(Config.Version))
