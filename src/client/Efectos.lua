-- Efectos visuales del prototipo: burbuja volando en arco, ¡POP! y susto del animal.
-- (Etapa 4: burbuja iridiscente, sonidos y animaciones finales)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local Efectos = {}

local function bola(tam: number, color: Color3, transparencia: number): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * tam
	p.Color = color
	p.Material = Enum.Material.Glass
	p.Transparency = transparencia
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function vuelo(origen: Vector3, destino: Vector3, duracion: number)
	local burbuja = bola(3, Color3.fromRGB(170, 230, 255), 0.45)
	burbuja.Parent = Workspace
	local altura = math.min((destino - origen).Magnitude * Config.Soplido.AlturaArco, Config.Soplido.AlturaArcoMax)
	local t = 0
	local conexion
	conexion = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local a = math.clamp(t / duracion, 0, 1)
		local pos = origen:Lerp(destino + Vector3.new(0, 2, 0), a) + Vector3.new(0, altura * 4 * a * (1 - a), 0)
		burbuja.CFrame = CFrame.new(pos)
		burbuja.Size = Vector3.one * (3 + a * 1.5)
		if a >= 1 then
			conexion:Disconnect()
			burbuja:Destroy()
		end
	end)
end

local function pop(pos: Vector3)
	local anillo = bola(2, Color3.fromRGB(200, 240, 255), 0.3)
	anillo.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0))
	anillo.Parent = Workspace
	TweenService:Create(anillo, TweenInfo.new(0.35), { Size = Vector3.one * 12, Transparency = 1 }):Play()
	Debris:AddItem(anillo, 0.4)
	for _ = 1, 10 do
		local gota = bola(0.6, Color3.fromRGB(220, 245, 255), 0.2)
		gota.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0))
		gota.Parent = Workspace
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit
		TweenService:Create(gota, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(pos + Vector3.new(0, 2, 0) + dir * 7),
			Transparency = 1,
		}):Play()
		Debris:AddItem(gota, 0.55)
	end
end

local function susto(modelo: Model)
	if not modelo or not modelo.PrimaryPart then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(80, 60)
	gui.StudsOffset = Vector3.new(0, 6, 0)
	gui.AlwaysOnTop = true
	gui.Parent = modelo.PrimaryPart
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(255, 80, 80)
	t.TextStrokeTransparency = 0
	t.Text = "!!"
	t.Parent = gui
	Debris:AddItem(gui, 1.4)
end

function Efectos.Iniciar()
	Remotes.Efectos.OnClientEvent:Connect(function(evento, a, b, c)
		if evento == "Vuelo" then
			vuelo(a, b, c)
		elseif evento == "Pop" then
			pop(a)
		elseif evento == "Susto" then
			susto(a)
		end
	end)
end

return Efectos
