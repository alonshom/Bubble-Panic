-- Calabaza de Entrenamiento del lado del cliente (en el código, "Recamara"): mientras soplas aparece
-- la barra de NIVEL ("Nivel 4 — 120/164") y MEJORAR. Se farmea solo. Cada tanto el servidor manda un
-- círculo con 👆 (en un lugar al azar): tocarlo a tiempo da x2 un momento, y mientras tanto el avatar se ve
-- morado con borde negro y sopla el doble de rápido. SALTAR = dejar de soplar. El cliente avisa al servidor
-- cuando tocas algo (pantalla, teclas, mouse): si pasas mucho rato sin tocar nada, el servidor te saca.
-- El avatar brilla con un aura celeste mientras sopla.
-- ANIMACIÓN DE SOPLAR (todos la ven): el servidor pone al avatar detrás de su calabaza; aquí la abraza,
-- se inclina y sopla por la boquilla (le sale aire de la boca), toma aire y vuelve a soplar. Con cada
-- soplido sale una bocanada de aire por la boquilla.
-- La cabeza se mueve con cada bocanada y la calabaza SE INFLA mientras soplas y se desinfla al tomar
-- aire (sin crecer de verdad: vuelve a su tamaño).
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
local botonMejorar: TextButton
local textoCalabaza: TextLabel
local botonDedo: TextButton
local escalaDedo: UIScale
local dedoId = 0 -- el 👆 que está en pantalla (0 = ninguno)
local activo = false -- tocó algo desde el último aviso al servidor
local ultimoActivo = 0
local ultimoSalto = 0
local pulmonesAntes = 0

local R = Config.Recamara
local MORADO = Color3.fromRGB(165, 70, 255)

local function construir()
	local crear, texto = Interfaz.Crear, Interfaz.Texto
	panel = crear("Frame", { Name = "PanelRecamara", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(520, 128), Visible = false, ZIndex = 15 }, Interfaz.Gui)
	local barra = crear("Frame", { BackgroundColor3 = Color3.fromRGB(28, 24, 48), Position = UDim2.new(0, 0, 0, 62), Size = UDim2.new(1, 0, 0, 40), ZIndex = 16 }, panel)
	Interfaz.Redondear(barra, 12)
	Interfaz.Borde(barra, 3)
	relleno = crear("Frame", { BackgroundColor3 = C.Cian, Size = UDim2.fromScale(0, 1), ZIndex = 17 }, barra)
	Interfaz.Redondear(relleno, 12)
	crear("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(120, 230, 255), Color3.fromRGB(190, 120, 255)) }, relleno)
	textoNivel = texto({ Text = "", Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 1, -8), ZIndex = 18 }, barra)
	texto({ Name = "Pista", Text = "Salta para dejar de entrenar", TextColor3 = Color3.fromRGB(255, 230, 120), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -6), Size = UDim2.fromOffset(380, 26), ZIndex = 16 }, panel)
	textoCalabaza = texto({ Text = "", TextColor3 = Color3.fromRGB(255, 200, 240), AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 0, 0, 104), Size = UDim2.new(0.55, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 16 }, panel)
	botonMejorar = Interfaz.Boton("Mejorar", C.Verde, { Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(150, 50), ZIndex = 16 }, panel)
	botonMejorar.Activated:Connect(function()
		Remotes.Recamara:FireServer("Mejorar")
	end)

	-- el círculo rosado/morado con 👆 (aparece en un lugar al azar; ver mostrarDedo)
	botonDedo = crear("TextButton", {
		Name = "Dedo",
		Text = "👆",
		Font = Interfaz.Fuente,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(96, 96),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Visible = false,
		ZIndex = 30,
	}, Interfaz.Gui)
	crear("UICorner", { CornerRadius = UDim.new(0.5, 0) }, botonDedo)
	crear("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromRGB(255, 110, 200), MORADO) }, botonDedo)
	crear("UIStroke", { Thickness = 4, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, botonDedo)
	crear("UIPadding", { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0), PaddingLeft = UDim.new(0.18, 0), PaddingRight = UDim.new(0.18, 0) }, botonDedo)
	escalaDedo = crear("UIScale", {}, botonDedo)
	botonDedo.Activated:Connect(function()
		if dedoId ~= 0 then
			Remotes.Recamara:FireServer("Dedo", dedoId)
			dedoId = 0
			botonDedo.Visible = false
		end
	end)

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
	local n = jugador:GetAttribute("Recamara") or 1
	local c, sig = Formulas.Calabaza(n), Formulas.Calabaza(n + 1)
	textoCalabaza.Text = "🫁 Calabaza de " .. c.Nombre .. " · +" .. Formulas.Corto(c.PorSegundo) .. "/s"
	botonMejorar.Text = "⬆ " .. sig.Nombre .. "\n" .. Formulas.Dinero(sig.Precio)
	botonMejorar.BackgroundColor3 = (jugador:GetAttribute("Dinero") or 0) >= sig.Precio and C.Verde or C.Rojo
end

-- Muestra el 👆 en un lugar al azar (lejos de los bordes y del panel de abajo) durante `segundos`.
local function mostrarDedo(id: number, segundos: number)
	if not jugador:GetAttribute("EnRecamara") then
		return
	end
	dedoId = id
	botonDedo.Position = UDim2.fromScale(0.15 + math.random() * 0.7, 0.2 + math.random() * 0.45)
	botonDedo.Visible = true
	escalaDedo.Scale = 0.2
	TweenService:Create(escalaDedo, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(segundos, function()
		if dedoId == id then
			dedoId = 0
			botonDedo.Visible = false
		end
	end)
end

-- ───────────────────────────── las calabazas de todos los corrales

type Calabaza = { Corral: Model, Recamara: Model, Centro: BasePart?, Cuerpo: { BasePart }, Alas: { BasePart }, Bocanada: ParticleEmitter?, Mejora: ParticleEmitter?, Nivel: number?, Partes: { BasePart }, Base: Vector3?, K: number }
local calabazas: { [Instance]: Calabaza } = {}
-- Forma original de cada pieza de las calabazas (para inflarlas y volver)
local cfOriginal: { [BasePart]: CFrame } = {}
local tamOriginal: { [BasePart]: Vector3 } = {}
-- Cuánto está inflando cada jugador ahora (0 = nada, 1 = al máximo); lo pone pasoSoplador
local infladoDe: { [Player]: number } = {}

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
			local cuerpo, alas, partes = {}, {}, {}
			local bocanada, mejora
			local modelo = r:FindFirstChild("Calabaza")
			local base = modelo and modelo:GetAttribute("Base")
			for _, d in ipairs(r:GetDescendants()) do
				local tipo = d:GetAttribute("Pieza")
				if d:IsA("BasePart") and typeof(tipo) == "string" and modelo and d:IsDescendantOf(modelo) then
					table.insert(partes, d)
					if not cfOriginal[d] then
						-- las alas guardan su forma en "Base" (el resto, tal como llegó del servidor)
						local b = d:GetAttribute("Base")
						cfOriginal[d] = typeof(b) == "CFrame" and b or d.CFrame
						tamOriginal[d] = d.Size
					end
				end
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
			local cal: Calabaza = calabazas[r] or { Corral = c, Recamara = r, Cuerpo = cuerpo, Alas = alas, Centro = nil, Bocanada = nil, Mejora = nil, Nivel = nil, Partes = partes, Base = nil, K = 1 }
			calabazas[r] = cal
			cal.Centro = r:FindFirstChild("Centro") :: BasePart?
			cal.Cuerpo, cal.Alas, cal.Bocanada, cal.Mejora, cal.Partes = cuerpo, alas, bocanada, mejora, partes
			cal.Base = typeof(base) == "Vector3" and base or nil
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
			-- inflado: la calabaza se hincha mientras su dueño sopla y se deshincha al tomar aire
			local k = 1 + Config.Recamara.Inflar * ((p and infladoDe[p]) or 0)
			local conAlas = cal.Recamara:GetAttribute("Alas") == true
			local cambia = math.abs(k - cal.K) > 0.0005
			if cambia and cal.Base then
				-- todas las piezas se alejan del centro del piso y crecen igual (así no se abren huecos)
				cal.K = k
				local base = cal.Base
				for _, parte in ipairs(cal.Partes) do
					local cf, tam = cfOriginal[parte], tamOriginal[parte]
					if cf and tam and parte:GetAttribute("Pieza") ~= "Ala" then
						parte.CFrame = CFrame.new(base + (cf.Position - base) * k) * cf.Rotation
						parte.Size = tam * k
					end
				end
			end
			if conAlas then
				-- aletean despacio (más rápido si su dueño está soplando); también se inflan con la calabaza
				local soplando = p ~= nil and p:GetAttribute("EnRecamara") == true
				local ang = math.rad(soplando and 14 or 7) * sin(t * (soplando and 7 or 2.2))
				local base = cal.Base or Vector3.zero
				for _, ala in ipairs(cal.Alas) do
					local bisagra, lado, original = ala:GetAttribute("Bisagra"), ala:GetAttribute("Lado"), ala:GetAttribute("Base")
					if typeof(bisagra) == "Vector3" and typeof(lado) == "number" and typeof(original) == "CFrame" then
						local cf = CFrame.new(bisagra) * CFrame.Angles(0, 0, lado * ang) * CFrame.new(-bisagra) * original
						ala.CFrame = CFrame.new(base + (cf.Position - base) * cal.K) * cf.Rotation
						local tam = tamOriginal[ala]
						if tam and cambia then
							ala.Size = tam * cal.K
						end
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
local function pose(personaje: Model, inclina: number, fase: number)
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
		-- soplando: la cabeza empuja hacia la boquilla en 3 bocanadas y se mece de lado a lado;
		-- tomando aire: se levanta un poco hacia atrás
		local cabeceo, ladeo, giro = -math.rad(4 + 8 * inclina), 0, 0
		if fase < 0.7 then
			local s = fase / 0.7
			cabeceo -= math.rad(7) * math.abs(sin(s * math.pi * 3))
			ladeo = math.rad(6) * sin(s * math.pi * 2)
			giro = math.rad(4) * sin(s * math.pi * 2 + 0.6)
		else
			cabeceo += math.rad(14) * sin(math.pi * (fase - 0.7) / 0.3)
		end
		cuello.Transform = CFrame.Angles(cabeceo, giro, ladeo)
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
	infladoDe[p] = nil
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
	local dur = R.SoploSegundos / ((p:GetAttribute("RecamaraX2") and R.DedoMulti) or 1)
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
	pose(personaje :: Model, inclina, f)
	-- la calabaza se infla mientras soplas (0 -> 1) y se desinfla mientras tomas aire (1 -> 0)
	infladoDe[p] = soplando and sin(math.pi / 2 * f / 0.7) or 0.5 + 0.5 * math.cos(math.pi * (f - 0.7) / 0.3)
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
		h = hl
	elseif not dentro and h then
		h:Destroy()
		h = nil
		local raiz = personaje:FindFirstChild("HumanoidRootPart")
		for _, nombre in ipairs({ "AuraParticulas", "BrilloX2", "LuzX2" }) do
			local pe = raiz and raiz:FindFirstChild(nombre)
			if pe then
				pe:Destroy()
			end
		end
	end
	-- con el x2 del 👆: morado, borde blanco, destellos y una luz morada alrededor
	if h and h:IsA("Highlight") then
		local x2 = p:GetAttribute("RecamaraX2") == true
		h.FillColor = x2 and MORADO or Color3.new(1, 1, 1)
		h.FillTransparency = x2 and 0.1 or 0.25
		h.OutlineColor = x2 and Color3.new(1, 1, 1) or Color3.fromRGB(90, 230, 255)
		h.OutlineTransparency = 0
		local raiz = personaje:FindFirstChild("HumanoidRootPart")
		if raiz then
			local chispas = raiz:FindFirstChild("BrilloX2") :: ParticleEmitter?
			if not chispas then
				local pe = Instance.new("ParticleEmitter")
				pe.Name = "BrilloX2"
				pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				pe.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), MORADO)
				pe.LightEmission = 1
				pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
				pe.Transparency = NumberSequence.new(0, 1)
				pe.Lifetime = NumberRange.new(0.5, 0.8)
				pe.Rate = 45
				pe.Speed = NumberRange.new(3, 6)
				pe.SpreadAngle = Vector2.new(180, 180)
				pe.Enabled = false
				pe.Parent = raiz
				chispas = pe
			end
			local luz = raiz:FindFirstChild("LuzX2") :: PointLight?
			if not luz then
				local l = Instance.new("PointLight")
				l.Name = "LuzX2"
				l.Color = MORADO
				l.Brightness = 4
				l.Range = 12
				l.Enabled = false
				l.Parent = raiz
				luz = l
			end
			if chispas then
				chispas.Enabled = x2
				if x2 then
					chispas:Emit(20) -- estallido al empezar
				end
			end
			if luz then
				luz.Enabled = x2
			end
		end
	end
end

local function vigilar(p: Player)
	p:GetAttributeChangedSignal("EnRecamara"):Connect(function()
		aura(p)
	end)
	p:GetAttributeChangedSignal("RecamaraX2"):Connect(function()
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
		if not panel.Visible then
			dedoId = 0
			botonDedo.Visible = false
		end
		refrescar()
	end)
	Remotes.Recamara.OnClientEvent:Connect(function(evento, a, b)
		if evento == "Dedo" and typeof(a) == "number" and typeof(b) == "number" then
			mostrarDedo(a, b)
		end
	end)
	jugador.AttributeChanged:Connect(function(nombre)
		if nombre == "XP" or nombre == "Nivel" or nombre == "Recamara" or nombre == "Dinero" then
			refrescar()
		elseif nombre == "Pulmones" then
			local ahora = jugador:GetAttribute("Pulmones") or 0
			if jugador:GetAttribute("EnRecamara") and math.random() < 0.5 then
				numeroFlotante(ahora - pulmonesAntes)
			end
			pulmonesAntes = ahora
		end
	end)
	-- cualquier toque, tecla o movimiento del mouse cuenta como "estoy aquí" (para no sacarte por inactivo)
	UserInputService.InputBegan:Connect(function()
		activo = true
	end)
	UserInputService.InputChanged:Connect(function(input)
		local tipo = input.UserInputType
		if tipo == Enum.UserInputType.MouseMovement or tipo == Enum.UserInputType.Touch or tipo == Enum.UserInputType.MouseWheel then
			activo = true
		end
	end)
	-- SALTAR = dejar de soplar
	UserInputService.JumpRequest:Connect(function()
		if jugador:GetAttribute("EnRecamara") and os.clock() - ultimoSalto >= 0.5 then
			ultimoSalto = os.clock()
			Remotes.Recamara:FireServer("Salir")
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
		if activo and jugador:GetAttribute("EnRecamara") and os.clock() - ultimoActivo >= 5 then
			ultimoActivo = os.clock()
			activo = false
			Remotes.Recamara:FireServer("Activo")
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
