-- Recámara de Globo del lado del cliente: mientras estás dentro aparece la barra de NIVEL
-- ("Nivel 4 — 120/164"), el botón PARAR y el aviso de tocar para x2. Cada toque en la pantalla
-- se manda al servidor (él decide). El avatar brilla con un aura celeste y los globos respiran.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Interfaz = require(script.Parent.Interfaz)

local jugador = Players.LocalPlayer
local C = Interfaz.Colores
local RecamaraCliente = {}

local panel: Frame
local relleno: Frame
local textoNivel: TextLabel
local mano: TextLabel
local toques = 0
local ultimoEnvio = 0
local pulmonesAntes = 0

local function construir()
	local crear, texto = Interfaz.Crear, Interfaz.Texto
	panel = crear("Frame", { Name = "PanelRecamara", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(520, 120), Visible = false, ZIndex = 15 }, Interfaz.Gui)
	local parar = Interfaz.Boton("Parar", C.Rosa, { Text = "PARAR", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(170, 50), ZIndex = 16 }, panel)
	parar.Activated:Connect(function()
		Remotes.Recamara:FireServer("Salir")
	end)
	local barra = crear("Frame", { BackgroundColor3 = Color3.fromRGB(28, 24, 48), Position = UDim2.new(0, 0, 0, 62), Size = UDim2.new(1, 0, 0, 40), ZIndex = 16 }, panel)
	Interfaz.Redondear(barra, 12)
	Interfaz.Borde(barra, 3)
	relleno = crear("Frame", { BackgroundColor3 = C.Cian, Size = UDim2.fromScale(0, 1), ZIndex = 17 }, barra)
	Interfaz.Redondear(relleno, 12)
	crear("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(120, 230, 255), Color3.fromRGB(190, 120, 255)) }, relleno)
	textoNivel = texto({ Text = "", Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 1, -8), ZIndex = 18 }, barra)
	texto({ Name = "Pista", Text = "¡Toca la pantalla para ganar x" .. Config.Recamara.MultiToque .. "!", TextColor3 = Color3.fromRGB(255, 230, 120), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -6), Size = UDim2.fromOffset(380, 26), ZIndex = 16 }, panel)
	mano = texto({ Text = "👆 x" .. Config.Recamara.MultiToque, TextColor3 = Color3.fromRGB(255, 120, 200), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, -150, 0, 25), Size = UDim2.fromOffset(110, 44), Visible = false, ZIndex = 16 }, panel)
end

local function refrescar()
	local nivel = jugador:GetAttribute("Nivel") or 1
	local xp = jugador:GetAttribute("XP") or 0
	local necesita = jugador:GetAttribute("XPNecesaria") or 1
	textoNivel.Text = "Nivel " .. nivel .. " — " .. Formulas.Corto(xp) .. "/" .. Formulas.Corto(necesita)
	TweenService:Create(relleno, TweenInfo.new(0.2), { Size = UDim2.fromScale(math.clamp(xp / necesita, 0, 1), 1) }):Play()
	mano.Visible = jugador:GetAttribute("RecamaraX2") == true
end

-- "+N" que sube desde la cabeza
local function numeroFlotante(cantidad: number)
	local personaje = jugador.Character
	local cabeza = personaje and personaje:FindFirstChild("Head") :: BasePart?
	if not cabeza or cantidad <= 0 then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 36)
	gui.StudsOffset = Vector3.new(math.random(-15, 15) / 10, 2.5, 0)
	gui.AlwaysOnTop = true
	gui.Parent = cabeza
	local t = Interfaz.Texto({ Text = "+" .. Formulas.Corto(cantidad) .. " 🫁", TextColor3 = Color3.fromRGB(120, 220, 255), Size = UDim2.fromScale(1, 1) }, gui)
	TweenService:Create(gui, TweenInfo.new(1), { StudsOffset = gui.StudsOffset + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(1), { TextTransparency = 1 }):Play()
	task.delay(1.05, function()
		gui:Destroy()
	end)
end

-- Aura celeste y brillo blanco en quien esté dentro de su recámara (se ve en todos los jugadores).
local function aura(p: Player)
	local personaje = p.Character
	if not personaje then
		return
	end
	local dentro = p:GetAttribute("EnRecamara") == true
	local h = personaje:FindFirstChild("AuraRecamara")
	if dentro and not h then
		local hl = Instance.new("Highlight")
		hl.Name = "AuraRecamara"
		hl.FillColor = Color3.new(1, 1, 1)
		hl.FillTransparency = 0.25
		hl.OutlineColor = Color3.fromRGB(90, 230, 255)
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = personaje
		local raiz = personaje:FindFirstChild("HumanoidRootPart")
		if raiz then
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "AuraParticulas"
			pe.Color = ColorSequence.new(Color3.fromRGB(120, 235, 255))
			pe.LightEmission = 1
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
			pe.Transparency = NumberSequence.new(0.3, 1)
			pe.Lifetime = NumberRange.new(0.8, 1.2)
			pe.Rate = 25
			pe.Speed = NumberRange.new(2, 4)
			pe.SpreadAngle = Vector2.new(180, 180)
			pe.Parent = raiz
		end
	elseif not dentro and h then
		h:Destroy()
		local raiz = personaje:FindFirstChild("HumanoidRootPart")
		local pe = raiz and raiz:FindFirstChild("AuraParticulas")
		if pe then
			pe:Destroy()
		end
	end
end

local function vigilar(p: Player)
	p:GetAttributeChangedSignal("EnRecamara"):Connect(function()
		aura(p)
	end)
	p.CharacterAdded:Connect(function()
		task.wait(0.5)
		aura(p)
	end)
	aura(p)
end

function RecamaraCliente.Iniciar()
	construir()
	pulmonesAntes = jugador:GetAttribute("Pulmones") or 0
	jugador:GetAttributeChangedSignal("EnRecamara"):Connect(function()
		panel.Visible = jugador:GetAttribute("EnRecamara") == true
		refrescar()
	end)
	jugador.AttributeChanged:Connect(function(nombre)
		if nombre == "XP" or nombre == "Nivel" or nombre == "RecamaraX2" then
			refrescar()
		elseif nombre == "Pulmones" then
			local ahora = jugador:GetAttribute("Pulmones") or 0
			if jugador:GetAttribute("EnRecamara") and math.random() < 0.5 then
				numeroFlotante(ahora - pulmonesAntes)
			end
			pulmonesAntes = ahora
		end
	end)
	-- toques en cualquier parte de la pantalla (no en botones)
	UserInputService.InputBegan:Connect(function(input, procesado)
		if procesado or not jugador:GetAttribute("EnRecamara") then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			toques += 1
		end
	end)
	for _, p in ipairs(Players:GetPlayers()) do
		vigilar(p)
	end
	Players.PlayerAdded:Connect(vigilar)

	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		if toques > 0 and os.clock() - ultimoEnvio >= 0.2 then
			ultimoEnvio = os.clock()
			Remotes.Recamara:FireServer("Toque", math.min(toques, Config.Recamara.ToquesMaxPorSegundo))
			toques = 0
		end
		-- los globos de todas las recámaras se inflan y desinflan
		local mapa = Workspace:FindFirstChild("Mapa")
		local corrales = mapa and mapa:FindFirstChild("Corrales")
		if corrales then
			for _, c in ipairs(corrales:GetChildren()) do
				local r = c:FindFirstChild("Recamara")
				local globo = r and r:FindFirstChild("Globo") :: BasePart?
				if globo then
					local dueno = c:GetAttribute("Dueno")
					local p = dueno and Players:GetPlayerByUserId(dueno)
					local activo = p and p:GetAttribute("EnRecamara")
					local k = activo and (6.5 + math.sin(t * 3) * 1.5) or (5.5 + math.sin(t * 1.2) * 0.4)
					globo.Size = Vector3.one * k
				end
			end
		end
	end)
end

return RecamaraCliente
