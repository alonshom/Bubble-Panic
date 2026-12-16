-- Tarjeta del animal atrapado, como el video de ejemplo: el animal aparece donde reventó la burbuja
-- (lo pone el servidor, ver Soplido.lua) y la cámara lo mira de frente: destello blanco, RAYOS de luz
-- girando detrás del animal (del color de su rareza), brillos, "[1 en X]" arriba, "¡NUEVA!" si es la
-- primera vez, el nombre y la RAREZA en grande. Dura Config.Revelar.Segundos; después el animal pasa
-- a tus brazos y la cámara vuelve a la normal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Formulas = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Formulas"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Sonidos = require(script.Parent.Sonidos)
local Efectos = require(script.Parent.Efectos)

local jugador = Players.LocalPlayer
local FUENTE = Enum.Font.FredokaOne
local AZUL_OSCURO = Color3.fromRGB(25, 35, 80)
local RAYOS = 14

local Revelacion = {}
local token = 0

local function texto(props, padre: Instance, grosor: number?, colorBorde: Color3?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = FUENTE
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	for k, v in pairs(props) do
		(t :: any)[k] = v
	end
	local borde = Instance.new("UIStroke")
	borde.Thickness = grosor or 4
	borde.Color = colorBorde or AZUL_OSCURO
	borde.Parent = t
	t.Parent = padre
	return t
end

-- Aparece "saltando" (chico -> grande con rebote).
local function saltar(obj: GuiObject, demora: number, sonido: string?)
	local escala = Instance.new("UIScale")
	escala.Scale = 0
	escala.Parent = obj
	obj.Visible = false
	task.delay(demora, function()
		if not obj.Parent then
			return
		end
		obj.Visible = true
		TweenService:Create(escala, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if sonido then
			Sonidos.Tocar(sonido)
		end
	end)
end

-- Rayos de luz detrás del animal: un cartel en el mundo (así el animal los tapa) con franjas que giran.
local function rayos(centro: Vector3, tam: number, color: Color3): (Part, Frame)
	local ancla = Instance.new("Part")
	ancla.Name = "RayosRevelacion"
	ancla.Size = Vector3.one * 0.2
	ancla.Transparency = 1
	ancla.Anchored = true
	ancla.CanCollide = false
	ancla.CanQuery = false
	ancla.CanTouch = false
	ancla.CFrame = CFrame.new(centro)
	ancla.Parent = Workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(tam, tam) -- en studs
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.MaxDistance = 300
	gui.Parent = ancla
	local giro = Instance.new("Frame")
	giro.Name = "Giro"
	giro.AnchorPoint = Vector2.new(0.5, 0.5)
	giro.Position = UDim2.fromScale(0.5, 0.5)
	giro.Size = UDim2.fromScale(1, 1)
	giro.BackgroundTransparency = 1
	giro.Parent = gui
	local claro = color:Lerp(Color3.new(1, 1, 1), 0.35)
	-- cada franja cruza todo el centro (un GuiObject gira sobre su propio medio): RAYOS/2 franjas = RAYOS rayos
	for i = 1, RAYOS // 2 do
		local r = Instance.new("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(0.5, 0.5)
		r.Size = UDim2.fromScale(i % 2 == 0 and 0.09 or 0.05, 1)
		r.Rotation = i * 360 / RAYOS
		r.BackgroundColor3 = claro
		r.BorderSizePixel = 0
		r.Parent = giro
		-- brilla al medio y se apaga en las puntas
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.05), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = r
	end
	-- resplandor redondo al medio
	for i, k in ipairs({ 0.55, 0.38, 0.22 }) do
		local brillo = Instance.new("Frame")
		brillo.AnchorPoint = Vector2.new(0.5, 0.5)
		brillo.Position = UDim2.fromScale(0.5, 0.5)
		brillo.Size = UDim2.fromScale(k, k)
		brillo.BackgroundColor3 = claro:Lerp(Color3.new(1, 1, 1), i * 0.25)
		brillo.BackgroundTransparency = 0.55
		brillo.BorderSizePixel = 0
		brillo.Parent = gui
		local esquina = Instance.new("UICorner")
		esquina.CornerRadius = UDim.new(0.5, 0)
		esquina.Parent = brillo
	end
	return ancla, giro
end

-- Lluvia de confeti en la pantalla (tarjeta Épica o mejor). `n` papelitos; algunos del color de la rareza.
local function confeti(gui: ScreenGui, n: number, color: Color3)
	local colores = { color, Color3.fromRGB(255, 90, 160), Color3.fromRGB(90, 200, 255), Color3.fromRGB(255, 225, 70), Color3.fromRGB(120, 235, 90) }
	for i = 1, n do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = colores[(i % #colores) + 1]
		f.Size = UDim2.fromOffset(math.random(8, 14), math.random(14, 22))
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		local x = math.random()
		f.Position = UDim2.fromScale(x, -0.05 - math.random() * 0.25)
		f.Rotation = math.random(0, 360)
		f.ZIndex = 14
		f.Parent = gui
		local dura = 1.6 + math.random() * 1.2
		TweenService:Create(f, TweenInfo.new(dura, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.25, 1.1),
			Rotation = f.Rotation + math.random(-540, 540),
		}):Play()
		task.delay(dura, function()
			f:Destroy()
		end)
	end
end

local function mostrar(datos)
	local especie = Config.Animales[datos.Especie]
	if not especie then
		return
	end
	token += 1
	local mio = token
	Efectos.UltimaRevelacion = os.clock()
	local rareza = Config.Rarezas[especie.Rareza]
	local arcoiris = Config.Burbuja.Arcoiris[especie.Rareza] == true
	local segundos = tonumber(datos.Segundos) or Config.Revelar.Segundos

	-- dónde está el animal (si todavía no llega por la red, se espera un poquito)
	local modelo = datos.Modelo
	local t0 = os.clock()
	while (typeof(modelo) ~= "Instance" or not modelo.Parent) and os.clock() - t0 < 1 do
		task.wait()
	end
	local cf, tam
	if typeof(modelo) == "Instance" and modelo:IsA("Model") and modelo.Parent then
		cf, tam = modelo:GetBoundingBox()
	else
		local r = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		cf, tam = CFrame.new(r and r.Position or Vector3.zero), Vector3.new(3, 3, 3)
	end
	local centro = cf.Position
	local alto = tam.Y
	local grande = math.max(tam.X, tam.Y, tam.Z)

	-- cámara de frente al animal (el animal mira hacia la línea: -Z)
	local camara = Workspace.CurrentCamera
	camara.CameraType = Enum.CameraType.Scriptable
	local lejos = math.max(7, grande * 2.3)
	local ojo = centro + Vector3.new(0, alto * 0.25 + 0.8, -lejos)
	local mira = centro + Vector3.new(0, alto * 0.05, 0)
	TweenService:Create(camara, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.lookAt(ojo, mira),
		FieldOfView = 55,
	}):Play()
	-- después se acerca despacito al animal mientras dura la tarjeta
	task.delay(0.35, function()
		if token == mio then
			TweenService:Create(camara, TweenInfo.new(math.max(0.5, segundos - 0.6), Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
				CFrame = CFrame.lookAt(ojo:Lerp(mira, 0.12), mira),
			}):Play()
		end
	end)

	-- destello blanco
	local gui = Instance.new("ScreenGui")
	gui.Name = "Revelacion"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 40
	gui.Parent = jugador:WaitForChild("PlayerGui")
	local blanco = Instance.new("Frame")
	blanco.Size = UDim2.fromScale(1, 1)
	blanco.BackgroundColor3 = Color3.new(1, 1, 1)
	blanco.BorderSizePixel = 0
	blanco.ZIndex = 10
	blanco.Parent = gui
	TweenService:Create(blanco, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	Sonidos.Tocar("Pop")

	-- rayos detrás del animal + brillos alrededor
	local ancla, giro = rayos(centro + Vector3.new(0, 0, tam.Z / 2 + 1.5), math.max(16, grande * 4.5), rareza.Color)
	local chispasAdj = Instance.new("Attachment")
	local chispasParte = Instance.new("Part")
	chispasParte.Size = Vector3.new(tam.X + 2, tam.Y + 1, tam.Z + 2)
	chispasParte.Transparency = 1
	chispasParte.Anchored = true
	chispasParte.CanCollide = false
	chispasParte.CanQuery = false
	chispasParte.CanTouch = false
	chispasParte.CFrame = CFrame.new(centro)
	chispasParte.Parent = Workspace
	chispasAdj.Parent = chispasParte
	local chispas = Instance.new("ParticleEmitter")
	chispas.Shape = Enum.ParticleEmitterShape.Box
	chispas.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	chispas.Color = ColorSequence.new(Color3.new(1, 1, 1), rareza.Color:Lerp(Color3.new(1, 1, 1), 0.3))
	chispas.LightEmission = 1
	chispas.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(1, 0) })
	chispas.Lifetime = NumberRange.new(0.6, 1.1)
	chispas.Speed = NumberRange.new(0.5, 1.5)
	chispas.Rate = 22
	chispas.Parent = chispasParte
	chispas:Emit(30)

	-- letras (como el video): [1 en X] arriba, ¡NUEVA!, nombre y rareza abajo
	local unoEn = texto({ Text = "[" .. tostring(datos.UnoEn or "") .. "]", Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.42, 0.1), ZIndex = 12 }, gui, 5)
	saltar(unoEn, 0.15, "Letra")
	if datos.Nuevo then
		local nuevo = texto({
			Text = "¡NUEVA!", TextColor3 = Color3.fromRGB(120, 235, 60), AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(0.36, 0.075), Size = UDim2.fromScale(0.14, 0.06), Rotation = -14, ZIndex = 13,
		}, gui, 3, Color3.fromRGB(20, 80, 20))
		saltar(nuevo, 0.4, "Nuevo")
	end
	local nombre = texto({ Text = especie.Nombre, Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromScale(0.4, 0.075), ZIndex = 12 }, gui, 4)
	saltar(nombre, 0.5)
	local textoRareza = texto({ Text = Formulas.Mayus(rareza.Nombre), TextColor3 = rareza.Color, Position = UDim2.fromScale(0.5, 0.81), Size = UDim2.fromScale(0.5, 0.1), ZIndex = 12 }, gui, 5, Color3.fromRGB(60, 30, 10))
	local brilloRareza = Instance.new("UIGradient")
	brilloRareza.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.8, 0.8, 0.8))
	brilloRareza.Rotation = 90
	brilloRareza.Parent = textoRareza
	saltar(textoRareza, 0.8, rareza.Orden >= 5 and "TarjetaLegendaria" or (rareza.Orden == 4 and "TarjetaEpica" or "TarjetaNormal"))
	if rareza.Orden >= 4 then
		task.delay(0.85, function()
			if gui.Parent then
				confeti(gui, rareza.Orden >= 5 and 70 or 45, rareza.Color)
				Sonidos.Tocar("Confeti")
			end
		end)
	end
	-- variantes (si salió gigante o de oro)
	local extras = {}
	for _, v in ipairs(Config.Burbuja.Variantes) do
		if (v.Tamano and v.Tamano == datos.Tamano) or (v.Mutacion and v.Mutacion == datos.Mutacion) then
			table.insert(extras, v.Nombre)
		end
	end
	if #extras > 0 then
		local linea = texto({ Text = "✨ " .. table.concat(extras, " ") .. " ✨", TextColor3 = Color3.fromRGB(255, 220, 90), Position = UDim2.fromScale(0.5, 0.895), Size = UDim2.fromScale(0.4, 0.055), ZIndex = 12 }, gui, 3)
		saltar(linea, 1.05, "Perfecto")
	end

	-- giro de los rayos (y arcoíris si es Mítico)
	local inicio = os.clock()
	local tiras = {}
	for _, r in ipairs(giro:GetChildren()) do
		if r:IsA("Frame") then
			table.insert(tiras, r)
		end
	end
	local conexion = RunService.RenderStepped:Connect(function(dt)
		giro.Rotation += dt * 22
		if arcoiris then
			local c = Color3.fromHSV((os.clock() * 0.5) % 1, 0.6, 1)
			textoRareza.TextColor3 = c
			for _, r in ipairs(tiras) do
				r.BackgroundColor3 = c:Lerp(Color3.new(1, 1, 1), 0.3)
			end
		end
		-- los rayos crecen al empezar
		local k = math.clamp((os.clock() - inicio) / 0.4, 0, 1)
		giro.Size = UDim2.fromScale(0.3 + 0.7 * k, 0.3 + 0.7 * k)
	end)

	-- al final: todo se apaga y la cámara vuelve a la normal
	task.delay(math.max(0.5, segundos - 0.4), function()
		for _, d in ipairs(gui:GetDescendants()) do
			if d:IsA("TextLabel") then
				TweenService:Create(d, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, TweenInfo.new(0.35), { Transparency = 1 }):Play()
			end
		end
		chispas.Rate = 0
	end)
	task.delay(segundos, function()
		conexion:Disconnect()
		gui:Destroy()
		ancla:Destroy()
		chispasParte:Destroy()
		if token == mio then
			camara.CameraType = Enum.CameraType.Custom
			camara.FieldOfView = Config.Soplido.FOV
			Sonidos.Vuelo(false)
		end
	end)
end

function Revelacion.Iniciar()
	Remotes.Revelar.OnClientEvent:Connect(function(datos)
		if type(datos) == "table" then
			task.spawn(mostrar, datos)
		end
	end)
end

return Revelacion
