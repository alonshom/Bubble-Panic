-- Corral del lado del cliente. Los animales pasean libres (Animador.lua + Paseo.lua): aquí no hay
-- espacios ni botón de colocar. Mientras cargas un animal, sobre el portón de TU corral aparece una
-- flecha grande "¡ENTRA AQUÍ!" (al entrar, el servidor lo suelta solo). De tus animales saltan
-- números "+$X" de vez en cuando. Los botones de los corrales de otros (ampliar, mejorar calabaza) no
-- se te muestran. Los focos de Navidad de las cercas parpadean por grupos (se notan también de día).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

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

local function corrales(): Instance?
	local mapa = Workspace:FindFirstChild("Mapa")
	return mapa and mapa:FindFirstChild("Corrales")
end

local function miCorral(): Model?
	local indice = jugador:GetAttribute("Corral")
	local c = corrales()
	return c and c:FindFirstChild("Corral_" .. tostring(indice)) :: Model?
end

-- Con un animal en brazos: flecha que sube y baja sobre tu portón y el portón brillando.
local function actualizar()
	limpiar()
	if not jugador:GetAttribute("Cargando") then
		return
	end
	local corral = miCorral()
	local arco = corral and corral:FindFirstChild("PortonArco") :: BasePart?
	if not arco then
		return
	end
	local brillo = Instance.new("Highlight")
	brillo.FillColor = Color3.fromRGB(120, 255, 140)
	brillo.FillTransparency = 0.4
	brillo.OutlineColor = Color3.new(1, 1, 1)
	brillo.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	brillo.Adornee = arco
	brillo.Parent = arco
	table.insert(creados, brillo)

	local gui = Instance.new("BillboardGui")
	gui.Name = "EntraAqui"
	gui.Size = UDim2.fromOffset(230, 90)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 1000
	gui.Parent = arco
	table.insert(creados, gui)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(120, 255, 140)
	t.TextStrokeTransparency = 0
	t.Text = "¡ENTRA AQUÍ!\n⬇"
	t.Parent = gui
	TweenService:Create(gui, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffset = Vector3.new(0, 6, 0) }):Play()
end

-- Los botones de ampliar y de mejorar la calabaza solo se ven en TU corral (el servidor igual revisa).
local function ajustarBotones()
	local c = corrales()
	if not c then
		return
	end
	local mio = jugador:GetAttribute("Corral")
	for _, corral in ipairs(c:GetChildren()) do
		local esMio = corral:GetAttribute("Indice") == mio
		local tabla = corral:FindFirstChild("Ampliar")
		local recamara = corral:FindFirstChild("Recamara")
		local boton = recamara and recamara:FindFirstChild("Mejorar")
		for _, parte in ipairs({ tabla, boton }) do
			local prompt = parte and parte:FindFirstChild("Prompt")
			if prompt and prompt:IsA("ProximityPrompt") then
				prompt.Enabled = esMio
			end
		end
		local cartelMejorar = boton and boton:FindFirstChild("Cartel")
		if cartelMejorar and cartelMejorar:IsA("BillboardGui") then
			cartelMejorar.Enabled = esMio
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
	-- los botones de otros corrales se esconden (y otra vez cada tanto: las partes llegan por la red)
	task.spawn(function()
		while true do
			ajustarBotones()
			task.wait(3)
		end
	end)
	jugador:GetAttributeChangedSignal("Corral"):Connect(ajustarBotones)
	jugador:GetAttributeChangedSignal("Cargando"):Connect(actualizar)
	jugador:GetAttributeChangedSignal("Corral"):Connect(actualizar)
	actualizar()
end

return CorralCliente
