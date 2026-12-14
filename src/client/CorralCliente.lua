-- Corral del lado del cliente: mientras cargas un animal, tus espacios libres brillan
-- y muestran "Colocar animal". Solo en TU corral. Los espacios bloqueados muestran un candado
-- y de tus animales saltan números "+$X" de vez en cuando. Los focos de Navidad de las cercas
-- parpadean por grupos (así se notan también de día).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Formulas = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Formulas"))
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
		if espacio:IsA("BasePart") and numero and not espacio:GetAttribute("Ocupado") and not espacio:GetAttribute("Bloqueado") then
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

local candados: { Instance } = {}
local function ponerCandados()
	for _, c in ipairs(candados) do
		c:Destroy()
	end
	table.clear(candados)
	local corral = miCorral()
	if not corral then
		return
	end
	for _, espacio in ipairs(corral:GetChildren()) do
		if espacio:IsA("BasePart") and espacio:GetAttribute("Numero") and espacio:GetAttribute("Bloqueado") then
			local g = Instance.new("BillboardGui")
			g.Size = UDim2.fromOffset(40, 40)
			g.StudsOffset = Vector3.new(0, 1.5, 0)
			g.MaxDistance = 60
			g.Parent = espacio
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.TextScaled = true
			t.Text = "🔒"
			t.Parent = g
			table.insert(candados, g)
		end
	end
end

local function numeroDinero(modelo: Model)
	local base = modelo.PrimaryPart
	local ingreso = modelo:GetAttribute("Ingreso")
	if not base or type(ingreso) ~= "number" then
		return
	end
	local _, caja = modelo:GetBoundingBox()
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(120, 30)
	g.StudsOffset = Vector3.new(0, caja.Y + 2, 0)
	g.MaxDistance = 70
	g.Parent = base
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(255, 80, 80)
	t.TextStrokeTransparency = 0
	t.Text = "+" .. Formulas.Dinero(ingreso * 3)
	t.Parent = g
	TweenService:Create(g, TweenInfo.new(1.2), { StudsOffset = g.StudsOffset + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(1.2), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.25, function()
		g:Destroy()
	end)
end

-- Focos de Navidad: la mitad prendida (neón) y la otra mitad apagada (más oscura), y se turnan.
local function parpadearLuces()
	local turno = 0
	while true do
		task.wait(0.6)
		turno = 1 - turno
		for _, luz in ipairs(CollectionService:GetTagged("LuzNavidad")) do
			local base = luz:GetAttribute("ColorBase")
			if luz:IsA("BasePart") and typeof(base) == "Color3" then
				local prendida = luz:GetAttribute("Grupo") == turno
				luz.Material = prendida and Enum.Material.Neon or Enum.Material.SmoothPlastic
				luz.Color = prendida and base or base:Lerp(Color3.new(0, 0, 0), 0.6)
			end
		end
	end
end

function CorralCliente.Iniciar()
	task.spawn(parpadearLuces)
	task.spawn(function()
		while true do
			task.wait(3)
			local corral = miCorral()
			if corral then
				for _, m in ipairs(corral:GetChildren()) do
					if m:IsA("Model") and m:GetAttribute("Ingreso") then
						task.delay(math.random() * 2, numeroDinero, m)
					end
				end
			end
		end
	end)
	jugador:GetAttributeChangedSignal("Espacios"):Connect(function()
		task.wait(0.2)
		ponerCandados()
	end)
	jugador:GetAttributeChangedSignal("Corral"):Connect(ponerCandados)
	task.delay(2, ponerCandados)
	jugador:GetAttributeChangedSignal("Cargando"):Connect(actualizar)
	jugador:GetAttributeChangedSignal("Corral"):Connect(actualizar)
	actualizar()
end

return CorralCliente
