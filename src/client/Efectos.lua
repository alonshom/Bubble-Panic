-- Efectos: burbuja volando en arco que SUBE DE COLOR (blanco, verde, azul, morado, dorado, arcoíris;
-- lo sorteó el servidor, ver Config.Burbuja), sus saltos de variante (gigante, de oro), el ¡POP! y,
-- para TU burbuja, la cámara que la sigue con un cartel arriba (zona por la que pasa y suerte).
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

local B = Config.Burbuja

-- Destello de un salto de color: un anillo del color nuevo que crece y se apaga.
local function destello(pos: Vector3, color: Color3, tam: number)
	local anillo = bola(tam, color, 0.35)
	anillo.Material = Enum.Material.Neon
	anillo.CFrame = CFrame.new(pos)
	anillo.Parent = Workspace
	TweenService:Create(anillo, TweenInfo.new(0.3), { Size = Vector3.one * tam * 2.4, Transparency = 1 }):Play()
	Debris:AddItem(anillo, 0.35)
end

local function vuelo(origen: Vector3, destino: Vector3, duracion: number, userId: number?, escalones: { string }?, variantes: { string }?)
	escalones = (type(escalones) == "table" and #escalones > 0) and escalones or { "Comun" }
	variantes = type(variantes) == "table" and variantes or {}
	local burbuja = bola(3, B.Colores.Comun, 0.3)
	burbuja.Parent = Workspace
	local luz = Instance.new("PointLight")
	luz.Range = 12
	luz.Brightness = 1.5
	luz.Color = B.Colores.Comun
	luz.Parent = burbuja
	-- nombre del color arriba de la burbuja ("Verde", "Azul"...)
	local letrero = Instance.new("BillboardGui")
	letrero.Size = UDim2.fromOffset(170, 44)
	letrero.StudsOffset = Vector3.new(0, 4, 0)
	letrero.AlwaysOnTop = true
	letrero.MaxDistance = 160
	letrero.Enabled = false
	letrero.Parent = burbuja
	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Font = Enum.Font.FredokaOne
	texto.TextScaled = true
	texto.TextStrokeTransparency = 0
	texto.Parent = letrero

	-- los saltos se reparten en el vuelo: primero los colores, al final las variantes
	local saltos = {}
	for k = 2, #escalones do
		table.insert(saltos, { Rareza = escalones[k] })
	end
	for _, id in ipairs(variantes) do
		table.insert(saltos, { Variante = Formulas.PorId(B.Variantes, id) })
	end
	for k, salto in ipairs(saltos) do
		salto.T = duracion * (0.15 + 0.7 * k / #saltos)
	end
	local rareza = "Comun"
	local tamBase = 3
	local brillo: Sparkles? = nil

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
	local siguiente = 1
	local conexion
	conexion = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local a = math.clamp(t / duracion, 0, 1)
		local pos = origen:Lerp(destino + Vector3.new(0, 2, 0), a) + Vector3.new(0, altura * 4 * a * (1 - a), 0)
		-- ¿toca un salto de color o de variante?
		local salto = saltos[siguiente]
		if salto and t >= salto.T then
			siguiente += 1
			local color: Color3
			if salto.Rareza then
				rareza = salto.Rareza
				color = B.Colores[rareza] or B.Colores.Comun
				texto.Text = B.Nombres[rareza] or ""
				Sonidos.Tocar("Letra")
			else
				local v = salto.Variante
				color = v and v.Color or Color3.new(1, 1, 1)
				texto.Text = v and v.Nombre or ""
				if v and v.Tamano then
					tamBase = 4.5 -- ¡GIGANTE!: la burbuja crece
				end
				if not brillo then
					brillo = Instance.new("Sparkles")
					brillo.Parent = burbuja
				end
				brillo.SparkleColor = color
				Sonidos.Tocar("Perfecto")
			end
			texto.TextColor3 = color
			letrero.Enabled = true
			burbuja.Size = Vector3.one * (tamBase + 1.5) -- saltito
			destello(pos, color, tamBase)
		end
		burbuja.CFrame = CFrame.new(pos)
		local crecer = tamBase + a * 1.5
		burbuja.Size = burbuja.Size:Lerp(Vector3.one * crecer, math.clamp(dt * 10, 0, 1))
		local color = B.Arcoiris[rareza] and Color3.fromHSV((t * 0.8) % 1, 0.55, 1) or B.Colores[rareza] or B.Colores.Comun
		burbuja.Color = color
		luz.Color = color
		if B.Arcoiris[rareza] then
			texto.TextColor3 = color
		end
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

function Efectos.Iniciar()
	Remotes.Efectos.OnClientEvent:Connect(function(evento, a, b, c, d, e, f)
		if evento == "Vuelo" then
			vuelo(a, b, c, d, e, f)
		elseif evento == "Pop" then
			pop(a)
		end
	end)
end

return Efectos
