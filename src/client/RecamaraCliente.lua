-- Calabaza de Entrenamiento del lado del cliente (en el código, "Recamara"): mientras soplas aparece
-- la barra de NIVEL ("Nivel 4 — 120/164"), el botón PARAR, MEJORAR y el aviso de tocar para x2. Cada
-- toque en la pantalla se manda al servidor (él decide). El avatar brilla con un aura celeste.
-- ANIMACIÓN DE SOPLAR (todos la ven): el servidor pone al avatar detrás de su calabaza; aquí la abraza,
-- se inclina y sopla por la boquilla (le sale aire de la boca), toma aire y vuelve a soplar. Con cada
-- soplido sale una bocanada de aire por la boquilla.
-- LAS CALABAZAS: las alas (desde Diamante) aletean, la de Arcoíris cambia de color y, al mejorar,
-- la calabaza suelta una lluvia de destellos.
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

local sin = math.sin

local panel: Frame
local relleno: Frame
local textoNivel: TextLabel
local mano: TextLabel
local botonMejorar: TextButton
local textoCalabaza: TextLabel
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
	textoCalabaza = texto({ Text = "", TextColor3 = Color3.fromRGB(255, 200, 240), AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 0, 0, 104), Size = UDim2.new(0.55, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 }, panel)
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
	local c, sig = Formulas.Calabaza(n), Formulas.Calabaza(n + 1)
	textoCalabaza.Text = "🫁 Calabaza de " .. c.Nombre .. " · +" .. Formulas.Corto(c.PorSegundo) .. "/s"
	botonMejorar.Text = "⬆ " .. sig.Nombre .. "\n" .. Formulas.Dinero(sig.Precio)
	botonMejorar.BackgroundColor3 = (jugador:GetAttribute("Dinero") or 0) >= sig.Precio and C.Verde or C.Rojo
end

-- ───────────────────────────── las calabazas de todos los corrales

type Calabaza = { Corral: Model, Recamara: Model, Centro: BasePart?, Cuerpo: { BasePart }, Alas: { BasePart }, Bocanada: ParticleEmitter?, Mejora: ParticleEmitter?, Nivel: number? }
local calabazas: { [Instance]: Calabaza } = {}

-- Busca las calabazas (y sus piezas). Se repite de vez en cuando: las partes pueden llegar tarde por la red.
local function buscarCalabazas()
	local mapa = Workspace:FindFirstChild("Mapa")
	local corrales = mapa and mapa:FindFirstChild("Corrales")
	if not corrales then
		return
	end
	for _, c in ipairs(corrales:GetChildren()) do
		local r = c:FindFirstChild("Recamara")
		if c:IsA("Model") and r and r:IsA("Model") then
			local cuerpo, alas = {}, {}
			local bocanada, mejora
			for _, d in ipairs(r:GetDescendants()) do
				local tipo = d:GetAttribute("Pieza")
				if d:IsA("BasePart") and tipo == "Cuerpo" then
					table.insert(cuerpo, d)
				elseif d:IsA("BasePart") and tipo == "Ala" then
					table.insert(alas, d)
				elseif d:IsA("ParticleEmitter") and d.Name == "Bocanada" then
					bocanada = d
				elseif d:IsA("ParticleEmitter") and d.Name == "Mejora" then
					mejora = d
				end
			end
			local cal: Calabaza = calabazas[r] or { Corral = c, Recamara = r, Cuerpo = cuerpo, Alas = alas, Centro = nil, Bocanada = nil, Mejora = nil, Nivel = nil }
			calabazas[r] = cal
			cal.Centro = r:FindFirstChild("Centro") :: BasePart?
			cal.Cuerpo, cal.Alas, cal.Bocanada, cal.Mejora = cuerpo, alas, bocanada, mejora
		end
	end
	for r in pairs(calabazas) do
		if not r.Parent then
			calabazas[r] = nil
		end
	end
end

-- La calabaza del corral del jugador p (o nil).
local function calabazaDe(p: Player): Calabaza?
	for _, cal in pairs(calabazas) do
		if cal.Corral:GetAttribute("Dueno") == p.UserId then
			return cal
		end
	end
	return nil
end

local function pasoCalabazas(t: number)
	local cam = Workspace.CurrentCamera
	local ojo = cam and cam.CFrame.Position or Vector3.zero
	for _, cal in pairs(calabazas) do
		local dueno = cal.Corral:GetAttribute("Dueno")
		local p = (typeof(dueno) == "number" and dueno ~= 0) and Players:GetPlayerByUserId(dueno) or nil
		local nivel = p and p:GetAttribute("Recamara") or 1
		if typeof(nivel) == "number" and cal.Nivel and nivel > cal.Nivel and cal.Mejora then
			cal.Mejora:Emit(40) -- mejoró: lluvia de destellos
		end
		cal.Nivel = typeof(nivel) == "number" and nivel or 1
		local lejos = cal.Centro and (cal.Centro.Position - ojo).Magnitude > 220
		if not lejos then
			if cal.Recamara:GetAttribute("Alas") then
				-- aletean despacio (más rápido si su dueño está soplando)
				local soplando = p ~= nil and p:GetAttribute("EnRecamara") == true
				local ang = math.rad(soplando and 14 or 7) * sin(t * (soplando and 7 or 2.2))
				for _, ala in ipairs(cal.Alas) do
					local bisagra, lado, base = ala:GetAttribute("Bisagra"), ala:GetAttribute("Lado"), ala:GetAttribute("Base")
					if typeof(bisagra) == "Vector3" and typeof(lado) == "number" and typeof(base) == "CFrame" then
						ala.CFrame = CFrame.new(bisagra) * CFrame.Angles(0, 0, lado * ang) * CFrame.new(-bisagra) * base
					end
				end
			end
			if cal.Recamara:GetAttribute("Arcoiris") then
				local color = Color3.fromHSV((t * 0.2) % 1, 0.55, 1)
				for _, parte in ipairs(cal.Cuerpo) do
					parte.Color = color
				end
			end
		end
	end
end

-- ───────────────────────────── animación de soplar la calabaza (para todos los jugadores)

type Soplador = { Aire: ParticleEmitter, Boca: Attachment, Fase: number }
local BOCA = CFrame.new(0, -0.22, -0.62) -- la boca, delante de la cara (relativo a la cabeza)
local sopladores: { [Player]: Soplador } = {}

local function motor(personaje: Model, parte: string, nombre: string): Motor6D?
	local p = personaje:FindFirstChild(parte)
	local m = p and p:FindFirstChild(nombre)
	return (m and m:IsA("Motor6D")) and m or nil
end

-- Brazos abrazando la calabaza, cintura inclinada hacia la boquilla y cabeza un poco abajo (R15).
-- `inclina` va de 0 (derecho, tomando aire) a 1 (soplando).
local POSE: { { Parte: string, Motor: string, Giro: CFrame } } = {
	{ Parte = "RightUpperArm", Motor = "RightShoulder", Giro = CFrame.Angles(math.rad(62), 0, -math.rad(24)) },
	{ Parte = "LeftUpperArm", Motor = "LeftShoulder", Giro = CFrame.Angles(math.rad(62), 0, math.rad(24)) },
	{ Parte = "RightLowerArm", Motor = "RightElbow", Giro = CFrame.Angles(math.rad(22), 0, 0) },
	{ Parte = "LeftLowerArm", Motor = "LeftElbow", Giro = CFrame.Angles(math.rad(22), 0, 0) },
}
local function pose(personaje: Model, inclina: number)
	for _, pz in ipairs(POSE) do
		local m = motor(personaje, pz.Parte, pz.Motor)
		if m then
			m.Transform = pz.Giro
		end
	end
	local cintura = motor(personaje, "UpperTorso", "Waist")
	if cintura then
		cintura.Transform = CFrame.Angles(-math.rad(6 + 10 * inclina), 0, 0)
	end
	local cuello = motor(personaje, "Head", "Neck")
	if cuello then
		cuello.Transform = CFrame.Angles(-math.rad(3 + 6 * inclina), 0, 0)
	end
end

-- Al dejar de soplar: brazos, cintura y cuello vuelven a su lugar (las animaciones normales no
-- siempre los tocan).
local function soltarPose(personaje: Model?)
	if not personaje then
		return
	end
	local juntas = { { "UpperTorso", "Waist" }, { "Head", "Neck" } }
	for _, pz in ipairs(POSE) do
		table.insert(juntas, { pz.Parte, pz.Motor })
	end
	for _, par in ipairs(juntas) do
		local m = motor(personaje, par[1], par[2])
		if m then
			m.Transform = CFrame.identity
		end
	end
end

local function nuevoSoplador(cabeza: BasePart): Soplador
	local boca = Instance.new("Attachment")
	boca.Name = "BocaSoplo"
	-- delante de la cara, apuntando abajo y adelante (pasoSoplador lo apunta justo a la boquilla)
	boca.CFrame = BOCA * CFrame.Angles(-math.rad(32), 0, 0)
	boca.Parent = cabeza
	local aire = Instance.new("ParticleEmitter")
	aire.Name = "Aire"
	aire.Color = ColorSequence.new(Color3.fromRGB(225, 248, 255))
	aire.LightEmission = 0.5
	aire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.32) })
	aire.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	aire.Lifetime = NumberRange.new(0.25, 0.35)
	aire.Speed = NumberRange.new(3.5, 4.5)
	aire.SpreadAngle = Vector2.new(7, 7)
	aire.EmissionDirection = Enum.NormalId.Front
	aire.Rate = 45
	aire.Enabled = false
	aire.Parent = boca
	return { Aire = aire, Boca = boca, Fase = 0 }
end

local function quitarSoplador(p: Player)
	local s = sopladores[p]
	if s then
		s.Boca:Destroy()
		sopladores[p] = nil
		soltarPose(p.Character)
	end
end

local function pasoSoplador(p: Player, dt: number)
	local personaje = p.Character
	local cabeza = personaje and personaje:FindFirstChild("Head") :: BasePart?
	local dentro = p:GetAttribute("EnRecamara") == true
	local s = sopladores[p]
	if s and (not dentro or not cabeza or s.Boca.Parent ~= cabeza) then
		quitarSoplador(p) -- dejó de soplar (o reapareció con otro personaje)
		s = nil
	end
	if not dentro or not cabeza then
		return
	end
	local sp: Soplador = s or nuevoSoplador(cabeza)
	sopladores[p] = sp
	local cal = calabazaDe(p)
	-- cada soplido: 70% soplando (inclinado, sale aire) y 30% tomando aire (se endereza)
	local dur = Config.Recamara.SoploSegundos / ((p:GetAttribute("RecamaraX2") and Config.Recamara.MultiToque) or 1)
	local antes = sp.Fase
	sp.Fase += dt / dur
	if sp.Fase >= 1 then
		sp.Fase -= math.floor(sp.Fase)
	end
	if antes < 0.6 and sp.Fase >= 0.6 and cal and cal.Bocanada then
		cal.Bocanada:Emit(4) -- al final del soplido, el aire sale por la boquilla
	end
	local f = sp.Fase
	local soplando = f < 0.7
	sp.Aire.Enabled = soplando
	local inclina = soplando and math.min(1, f / 0.12) or 1 - (f - 0.7) / 0.3
	pose(personaje :: Model, inclina)
	-- el aire va de la boca al hoyo de la boquilla (sirve con avatares altos o bajos)
	local destino = cal and cal.Bocanada and cal.Bocanada.Parent
	if destino and destino:IsA("Attachment") then
		local desde = (cabeza.CFrame * BOCA).Position
		if (destino.WorldPosition - desde).Magnitude > 0.05 then
			sp.Boca.WorldCFrame = CFrame.lookAt(desde, destino.WorldPosition)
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

-- Aura celeste y brillo blanco en quien esté soplando su calabaza (se ve en todos los jugadores).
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
	-- después de las animaciones del avatar: así los brazos quedan abrazando la calabaza
	RunService.PreSimulation:Connect(function(dt)
		for _, p in ipairs(Players:GetPlayers()) do
			pasoSoplador(p, dt)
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
		pasoCalabazas(t)
	end)
	-- las calabazas de todos los corrales (se buscan otra vez cada tanto)
	task.spawn(function()
		while true do
			buscarCalabazas()
			task.wait(2)
		end
	end)
end

return RecamaraCliente
