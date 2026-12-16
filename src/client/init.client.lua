-- Bubble Panic: punto de entrada del cliente.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Sonidos = require(script.Sonidos)
local Interfaz = require(script.Interfaz)
local Paneles = require(script.Paneles)
local RecamaraCliente = require(script.RecamaraCliente)
local Pompero = require(script.Pompero)
local Soplar = require(script.Soplar)
local Efectos = require(script.Efectos)
local Revelacion = require(script.Revelacion)
local CorralCliente = require(script.CorralCliente)
local Animador = require(script.Animador)

Sonidos.Iniciar()
Interfaz.Iniciar()
Paneles.Iniciar()
RecamaraCliente.Iniciar()
Pompero.Iniciar()
Soplar.Iniciar()
Efectos.Iniciar()
Revelacion.Iniciar()
CorralCliente.Iniciar()
Animador.Iniciar()

-- Al aparecer, la cámara mira hacia el campo (+Z), detrás del personaje.
local function mirarAlCampo(personaje: Model)
	local raiz = personaje:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not raiz then
		return
	end
	task.wait(0.4) -- el servidor te lleva delante de tu corral justo después de aparecer
	local camara = Workspace.CurrentCamera
	local p = raiz.Position
	camara.CFrame = CFrame.lookAt(p + Vector3.new(0, 9, -16), p + Vector3.new(0, 2, 12))
end
local jugador = Players.LocalPlayer
jugador.CharacterAdded:Connect(mirarAlCampo)
if jugador.Character then
	task.spawn(mirarAlCampo, jugador.Character)
end

print(("[Bubble Panic] Cliente listo (versión %s)."):format(Config.Version))
