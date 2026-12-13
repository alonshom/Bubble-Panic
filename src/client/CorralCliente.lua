-- Corral del lado del cliente: mientras cargas un animal, tus espacios libres brillan
-- y muestran "Colocar animal". Solo en TU corral.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local jugador = Players.LocalPlayer

local CorralCliente = {}
local creados: { Instance } = {}

local function limpiar()
	for _, obj in ipairs(creados) do
		obj:Destroy()
	end
	table.clear(creados)
end

local function miCorral(): Model?
	local indice = jugador:GetAttribute("Corral")
	local mapa = Workspace:FindFirstChild("Mapa")
	local corrales = mapa and mapa:FindFirstChild("Corrales")
	return corrales and corrales:FindFirstChild("Corral_" .. tostring(indice)) :: Model?
end

local function actualizar()
	limpiar()
	if not jugador:GetAttribute("Cargando") then
		return
	end
	local corral = miCorral()
	if not corral then
		return
	end
	for _, espacio in ipairs(corral:GetChildren()) do
		local numero = espacio:GetAttribute("Numero")
		if espacio:IsA("BasePart") and numero and not espacio:GetAttribute("Ocupado") then
			local brillo = Instance.new("Highlight")
			brillo.FillColor = Color3.fromRGB(120, 255, 140)
			brillo.FillTransparency = 0.5
			brillo.OutlineColor = Color3.new(1, 1, 1)
			brillo.Adornee = espacio
			brillo.Parent = espacio
			table.insert(creados, brillo)

			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Colocar animal"
			prompt.ObjectText = "Espacio " .. numero
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 10
			prompt.RequiresLineOfSight = false
			prompt.Triggered:Connect(function()
				Remotes.Colocar:FireServer(numero)
			end)
			prompt.Parent = espacio
			table.insert(creados, prompt)
		end
	end
end

function CorralCliente.Iniciar()
	jugador:GetAttributeChangedSignal("Cargando"):Connect(actualizar)
	jugador:GetAttributeChangedSignal("Corral"):Connect(actualizar)
	actualizar()
end

return CorralCliente
