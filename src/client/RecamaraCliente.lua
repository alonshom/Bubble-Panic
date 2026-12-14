-- Recámara de Globo del lado del cliente: mientras estás dentro aparece la barra de NIVEL
-- ("Nivel 4 — 120/164"), el botón PARAR, MEJORAR GLOBO y el aviso de tocar para x2. Cada toque en
-- la pantalla se manda al servidor (él decide). El avatar brilla con un aura celeste.
-- ANIMACIÓN DE INFLAR: quien está en su recámara levanta los brazos y sopla un globo (del material
-- de su nivel: madera, oro, diamante...) que crece soplo a soplo; al llenarse se amarra y sale volando.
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
local botonMejorar: TextButton
local textoGlobo: TextLabel
local toques = 0
local ultimoEnvio = 0
local pulmonesAntes = 0

local function construir()
	local crear, texto = Interfaz.Crear, Interfaz.Texto
	panel = crear("Frame", { Name = "PanelRecamara", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(520, 128), Visible = false, ZIndex = 15 }, Interfaz.Gui)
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
	textoGlobo = texto({ Text = "", TextColor3 = Color3.fromRGB(255, 200, 240), AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 0, 0, 104), Size = UDim2.new(0.55, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 }, panel)
	botonMejorar = Interfaz.Boton("Mejorar", C.Verde, { Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(150, 50), ZIndex = 16 }, panel)
	botonMejorar.Activated:Connect(function()
		Remotes.Recamara:FireServer("Mejorar")
	end)
	mano = texto({ Text = "👆 x" .. Config.Recamara.MultiToque, TextColor3 = Color3.fromRGB(255, 120, 200), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0, 25), Size = UDim2.fromOffset(110, 44), Visible = false, ZIndex = 16 }, panel)

	-- en pantallas angostas el panel se achica (desde abajo al centro) para no encimarse con los
	-- contadores de abajo a la izquierda
	local escala = crear("UIScale", {}, panel)
	local function ajustar()
		local ancho = Interfaz.Gui.AbsoluteSize.X
		local contadores = Interfaz.Contadores
		if ancho <= 0 or not contadores then
			return
		end
		local derecha = contadores.AbsolutePosition.X + contadores.AbsoluteSize.X
		escala.Scale = math.clamp((ancho / 2 - derecha - 12) / 260, 0.6, 1)
	end
	Interfaz.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
	if Interfaz.Contadores then
		Interfaz.Contadores:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustar)
	end
	ajustar()
end

local function refrescar()
	local nivel = jugador:GetAttribute("Nivel") or 1
	local xp = jugador:GetAttribute("XP") or 0
	local necesita = jugador:GetAttribute("XPNecesaria") or 1
	textoNivel.Text = "Nivel " .. nivel .. " — " .. Formulas.Corto(xp) .. "/" .. Formulas.Corto(necesita)
	TweenService:Create(relleno, TweenInfo.new(0.2), { Size = UDim2.fromScale(math.clamp(xp / necesita, 0, 1), 1) }):Play()
	mano.Visible = jugador:GetAttribute("RecamaraX2") == true
	local n = jugador:GetAttribute("Recamara") or 1
	local g, sig = Formulas.Globo(n), Formulas.Globo(n + 1)
	textoGlobo.Text = "🎈 Globo de " .. g.Nombre .. " · +" .. Formulas.Corto(g.PorSegundo) .. "/s"
	botonMejorar.Text = "🎈 " .. sig.Nombre .. "\n" .. Formulas.Dinero(sig.Precio)
	botonMejorar.BackgroundColor3 = (jugador:GetAttribute("Dinero") or 0) >= sig.Precio and C.Verde or C.Rojo
end

-- ───────────────────────────── animación de inflar el globo (para todos los jugadores)

type Soplador = { Globo: BasePart, Nudo: BasePart, Fase: number, Soltando: number?, Nivel: number }
local sopladores: { [Player]: Soplador } = {}

-- Color y material del globo según el globo que tiene el jugador (madera, oro, diamante...).
local function vestir(s: Soplador, nivel: number)
	local g = Formulas.Globo(nivel)
	s.Nivel = nivel
	for _, parte in ipairs({ s.Globo, s.Nudo }) do
		parte.Color = g.Color
		parte.Material = (Enum.Material :: any)[g.Material] or Enum.Material.SmoothPlastic
		parte.Reflectance = g.Material == "Foil" and 0.3 or 0
		parte.Transparency = g.Material == "Glass" and 0.15 or 0
	end
	s.Globo:SetAttribute("Arcoiris", g.Arcoiris == true)
end

local function nuevoGlobo(p: Player): Soplador
	local globo = Instance.new("Part")
	globo.Name = "GloboInflando"
	globo.Shape = Enum.PartType.Ball
	globo.Anchored = true
	globo.CanCollide = false
	globo.CanQuery = false
	globo.CanTouch = false
	globo.CastShadow = false
	globo.Parent = Workspace
	local nudo = globo:Clone()
	nudo.Name = "Nudo"
	nudo.Shape = Enum.PartType.Block
	nudo.Size = Vector3.new(0.3, 0.3, 0.35)
	nudo.Parent = Workspace
	local s: Soplador = { Globo = globo, Nudo = nudo, Fase = 0, Soltando = nil, Nivel = 0 }
	vestir(s, p:GetAttribute("Recamara") or 1)
	return s
end

local function quitarSoplador(p: Player)
	local s = sopladores[p]
	if s then
		s.Globo:Destroy()
		s.Nudo:Destroy()
		sopladores[p] = nil
	end
end

-- Brazos arriba sosteniendo el globo frente a la boca (solo avatares R15).
local function brazos(personaje: Model, tamano: number)
	local apertura = math.rad(math.clamp(tamano * 9, 10, 35))
	for _, lado in ipairs({ { "RightUpperArm", "RightShoulder", -1 }, { "LeftUpperArm", "LeftShoulder", 1 } }) do
		local brazo = personaje:FindFirstChild(lado[1])
		local m = brazo and brazo:FindFirstChild(lado[2]) :: Motor6D?
		if m then
			m.Transform = CFrame.Angles(math.rad(80), 0, lado[3] * (math.rad(40) - apertura))
		end
	end
	for _, lado in ipairs({ { "RightLowerArm", "RightElbow" }, { "LeftLowerArm", "LeftElbow" } }) do
		local b = personaje:FindFirstChild(lado[1])
		local m = b and b:FindFirstChild(lado[2]) :: Motor6D?
		if m then
			m.Transform = CFrame.Angles(math.rad(25), 0, 0)
		end
	end
end

local function pasoSoplador(p: Player, dt: number, t: number)
	local personaje = p.Character
	local cabeza = personaje and personaje:FindFirstChild("Head") :: BasePart?
	local dentro = p:GetAttribute("EnRecamara") == true
	if not dentro or not cabeza then
		quitarSoplador(p)
		return
	end
	local s = sopladores[p]
	if not s then
		s = nuevoGlobo(p)
		sopladores[p] = s
	end
	local nivel = p:GetAttribute("Recamara") or 1
	if nivel ~= s.Nivel and not s.Soltando then
		vestir(s, nivel) -- mejoró el globo mientras inflaba: el que está inflando cambia al nuevo
	end
	local dur = Config.Recamara.InflarSegundos / ((p:GetAttribute("RecamaraX2") and Config.Recamara.MultiToque) or 1)
	if s.Soltando then
		-- el globo lleno se amarra y sale volando
		s.Soltando += dt
		local k = s.Soltando
		s.Globo.CFrame = s.Globo.CFrame + Vector3.new(math.sin(k * 6) * 0.05, dt * 9, 0)
		s.Nudo.CFrame = s.Globo.CFrame * CFrame.new(0, -s.Globo.Size.Y / 2 - 0.1, 0)
		s.Globo.Transparency = math.min(1, k / 1.2)
		s.Nudo.Transparency = s.Globo.Transparency
		if k >= 1.2 then
			quitarSoplador(p)
		end
		brazos(personaje :: Model, 0.6)
		return
	end
	s.Fase += dt / dur
	-- crece a soplidos: cada soplido (6 por globo) empuja y después se asienta un poco
	local soplidos = 6
	local f = math.clamp(s.Fase, 0, 1)
	local paso = f * soplidos
	local dentroSoplido = paso % 1
	local empuje = math.floor(paso) + math.min(1, dentroSoplido / 0.6)
	local tam = 0.6 + (empuje / soplidos) * 3.4 + math.sin(t * 20) * 0.03
	s.Globo.Size = Vector3.one * tam
	if s.Globo:GetAttribute("Arcoiris") then
		s.Globo.Color = Color3.fromHSV((t * 0.3) % 1, 0.6, 1)
	end
	local cf = cabeza.CFrame * CFrame.new(0, -0.25, -0.6)
	s.Nudo.CFrame = cf * CFrame.new(0, 0, -0.15)
	s.Globo.CFrame = cf * CFrame.new(0, 0.05 * tam, -0.2 - tam / 2)
	brazos(personaje :: Model, tam)
	if s.Fase >= 1 then
		s.Soltando = 0
		if p == jugador then
			Interfaz.Destello(s.Globo.Color)
		end
	end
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
		if nombre == "XP" or nombre == "Nivel" or nombre == "RecamaraX2" or nombre == "Recamara" or nombre == "Dinero" then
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
	-- después de las animaciones del avatar: así los brazos quedan sosteniendo el globo
	RunService.PreSimulation:Connect(function(dt)
		for _, p in ipairs(Players:GetPlayers()) do
			pasoSoplador(p, dt, t)
		end
	end)
	Players.PlayerRemoving:Connect(quitarSoplador)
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
					if globo:GetAttribute("Arcoiris") then
						globo.Color = Color3.fromHSV((t * 0.25) % 1, 0.6, 1)
					end
				end
			end
		end
	end)
end

return RecamaraCliente
