-- Efectos: burbuja volando en arco, ¡POP!, susto del animal y, para TU burbuja, la cámara que la
-- sigue con un cartel arriba que muestra la zona por la que pasa y la suerte que va subiendo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Formulas = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Formulas"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Interfaz = require(script.Parent.Interfaz)
local Sonidos = require(script.Parent.Sonidos)

local jugador = Players.LocalPlayer
local Efectos = {}
Efectos.SuerteExtra = 1 -- la pone Soplar.lua al terminar el soplido (jabón x índice x eventos x perfecto)

local cartel: Frame? = nil
local function cartelZona(): Frame
	if cartel and cartel.Parent then
		return cartel
	end
	local f = Interfaz.Crear("Frame", { Name = "CartelZona", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52), Size = UDim2.fromOffset(260, 74), BackgroundColor3 = Color3.fromRGB(60, 150, 255), Visible = false, ZIndex = 12 }, Interfaz.Gui)
	Interfaz.Redondear(f, 14)
	Interfaz.Borde(f, 3)
	Interfaz.Texto({ Name = "Suerte", Text = "", TextColor3 = Color3.fromRGB(255, 240, 120), Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 0, 40), ZIndex = 13 }, f)
	Interfaz.Texto({ Name = "Zona", Text = "", Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -16, 0, 24), ZIndex = 13 }, f)
	cartel = f
	return f
end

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

local function vuelo(origen: Vector3, destino: Vector3, duracion: number, userId: number?)
	local burbuja = bola(3, Color3.fromRGB(170, 230, 255), 0.45)
	burbuja.Parent = Workspace
	local altura = math.min((destino - origen).Magnitude * Config.Soplido.AlturaArco, Config.Soplido.AlturaArcoMax)
	local mia = userId == jugador.UserId
	local camara = Workspace.CurrentCamera
	local c = mia and cartelZona() or nil
	local suerteMostrada = 0
	if mia then
		camara.CameraType = Enum.CameraType.Scriptable
		Sonidos.Tocar("Soplar")
		Sonidos.Vuelo(true)
	end
	local t = 0
	local conexion
	conexion = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local a = math.clamp(t / duracion, 0, 1)
		local pos = origen:Lerp(destino + Vector3.new(0, 2, 0), a) + Vector3.new(0, altura * 4 * a * (1 - a), 0)
		burbuja.CFrame = CFrame.new(pos)
		burbuja.Size = Vector3.one * (3 + a * 1.5)
		burbuja.Color = Color3.fromHSV((t * 0.6) % 1, 0.35, 1) -- brillo arcoíris
		if mia and c then
			local adelante = (destino - origen) * Vector3.new(1, 0, 1)
			adelante = adelante.Magnitude > 0.1 and adelante.Unit or Vector3.new(0, 0, 1)
			local objetivo = CFrame.lookAt(pos - adelante * 14 + Vector3.new(0, 6, 0), pos + adelante * 6)
			camara.CFrame = camara.CFrame:Lerp(objetivo, math.clamp(dt * 8, 0, 1))
			local zi = Formulas.ZonaEnZ(pos.Z)
			if zi then
				local zona = Config.Zonas[zi]
				local meta = zona.Suerte * Efectos.SuerteExtra
				suerteMostrada += (meta - suerteMostrada) * math.clamp(dt * 6, 0, 1)
				c.Suerte.Text = (string.format("🍀 %.2fX", suerteMostrada):gsub("%.", ","))
				c.Zona.Text = zona.Icono .. " " .. zona.Nombre
				c.BackgroundColor3 = zona.Muro[1]
				c.Visible = true
			end
		end
		if a >= 1 then
			conexion:Disconnect()
			burbuja:Destroy()
			if mia then
				task.delay(0.9, function()
					if c then
						c.Visible = false
					end
					camara.CameraType = Enum.CameraType.Custom
					Sonidos.Vuelo(false)
				end)
			end
		end
	end)
end

local function pop(pos: Vector3)
	Sonidos.Tocar("Pop")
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
	Sonidos.Tocar("Susto")
	Debris:AddItem(gui, 1.4)
end

function Efectos.Iniciar()
	Remotes.Efectos.OnClientEvent:Connect(function(evento, a, b, c, d)
		if evento == "Vuelo" then
			vuelo(a, b, c, d)
		elseif evento == "Pop" then
			pop(a)
		elseif evento == "Susto" then
			susto(a)
		end
	end)
end

return Efectos
