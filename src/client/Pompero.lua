-- Pompero (varita de burbujas) en la mano DERECHA del avatar y su animación en la línea de soplado.
-- Lo ven TODOS: el servidor pone en el jugador el atributo "Pompero" = "Intro" | "Soplando" | "Inflar" y
-- "PomperoT" = hora del servidor en que empezó esa parte (ver Soplido.lua). Sin atributo, se guarda.
--   Intro (Config.Soplido.IntroSegundos): la mano va al "bolsillo" (no hay bolsillo: el pompero aparece
--     en la mano con un ¡puf! de brillos, como por magia), lo levanta bien alto (¡tadá!, destellos) y
--     lo lleva frente a la boca.
--   Soplando: el pompero frente a la boca, la cabeza empuja con cada soplido y salen burbujitas.
--   Inflar: soplido largo mientras la burbuja crece en el aro (Efectos.lua la dibuja).
-- Las poses se revisaron con un R15 de bloques en el visor. El brazo se mueve girando la base de cada
-- articulación (sirve con Motor6D y con el AnimationConstraint nuevo de Roblox; ver buscarJunta). El pompero es de bloques, hecho aquí (nada de la Toolbox).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Sonidos = require(script.Parent.Sonidos)

local S = Config.Soplido
local jugador = Players.LocalPlayer
local rad = math.rad

local Pompero = {}

-- ───────────────────────────── poses (R15): hombro, codo y muñeca derechos

type Pose = { Hombro: CFrame, Codo: CFrame, Muneca: CFrame }
local ABAJO: Pose = { Hombro = CFrame.identity, Codo = CFrame.identity, Muneca = CFrame.identity }
local BOLSILLO: Pose = { Hombro = CFrame.Angles(rad(-40), 0, rad(15)), Codo = CFrame.Angles(rad(50), 0, 0), Muneca = CFrame.identity }
local ARRIBA: Pose = { Hombro = CFrame.Angles(rad(170), 0, rad(-10)), Codo = CFrame.Angles(rad(15), 0, 0), Muneca = CFrame.identity }
local BOCA: Pose = { Hombro = CFrame.Angles(rad(-10), rad(40), rad(25)), Codo = CFrame.Angles(rad(130), 0, 0), Muneca = CFrame.Angles(0, rad(40), 0) }

-- Momentos de la entrada (fracción de IntroSegundos)
local T_BOLSILLO, T_SACA, T_ARRIBA, T_BRILLA, T_BOCA = 0.1, 0.25, 0.32, 0.5, 0.62
local T_EN_BOCA = 0.8

local function suave(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function mezcla(a: Pose, b: Pose, t: number): Pose
	t = suave(t)
	return { Hombro = a.Hombro:Lerp(b.Hombro, t), Codo = a.Codo:Lerp(b.Codo, t), Muneca = a.Muneca:Lerp(b.Muneca, t) }
end

-- Pose de la entrada en el momento u (0..1).
local function poseIntro(u: number): Pose
	if u < T_BOLSILLO then
		return ABAJO
	elseif u < T_SACA then
		return mezcla(ABAJO, BOLSILLO, (u - T_BOLSILLO) / (T_SACA - T_BOLSILLO))
	elseif u < T_ARRIBA then
		return BOLSILLO
	elseif u < T_BRILLA then
		return mezcla(BOLSILLO, ARRIBA, (u - T_ARRIBA) / (T_BRILLA - T_ARRIBA))
	elseif u < T_BOCA then
		return ARRIBA
	elseif u < T_EN_BOCA then
		return mezcla(ARRIBA, BOCA, (u - T_BOCA) / (T_EN_BOCA - T_BOCA))
	end
	return BOCA
end

-- ───────────────────────────── el pompero (piezas soldadas a la mano)

local AMARILLO = Color3.fromRGB(255, 214, 51)
local ROSADO = Color3.fromRGB(255, 105, 180)
local LARGO = 0.7 -- largo del palito (sale de la mano hacia los dedos)
local ARO = CFrame.new(0, -0.15 - LARGO - 0.5, 0) -- centro del aro, relativo a la mano
local RADIO = 0.5

type Pieza = { Parte: BasePart, Weld: Weld, Tam: Vector3, Desde: CFrame }
type Estado = {
	Personaje: Model,
	Mano: BasePart,
	Modelo: Model,
	Piezas: { Pieza },
	Pelicula: BasePart,
	Chispas: ParticleEmitter,
	Visible: boolean,
	Escala: number,
	Fase: string?,
	Hitos: { [string]: boolean },
	ProximaBurbujita: number,
	Impulso: number,
	Hasta: number?, -- se guarda en este momento (después de soltar la burbuja)
	Juntas: { [string]: Junta }, -- hombro, codo, muñeca y cuello (con su posición original)
}
local estados: { [Player]: Estado } = {}

-- Articulaciones del avatar. Roblox tiene DOS tipos: el viejo Motor6D y el nuevo AnimationConstraint
-- (la "mejora de articulaciones" de los avatares). Las animaciones del avatar escriben su .Transform en
-- cada cuadro, así que NO lo usamos: giramos la base de la articulación (Motor6D.C0 o el Attachment0
-- del AnimationConstraint) y guardamos la original para devolverla al terminar.
type Junta = { Obj: Instance, Orig: CFrame }
local function buscarJunta(personaje: Model, parte: string, nombre: string): Junta?
	local p = personaje:FindFirstChild(parte)
	local m = p and p:FindFirstChild(nombre)
	if not (m and (m:IsA("Motor6D") or m:IsA("AnimationConstraint"))) then
		m = nil
		for _, d in ipairs(personaje:GetDescendants()) do
			if d.Name == nombre and (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) then
				m = d
				break
			end
		end
	end
	if m and m:IsA("Motor6D") then
		return { Obj = m, Orig = m.C0 }
	elseif m and m:IsA("AnimationConstraint") and m.Attachment0 then
		return { Obj = m, Orig = m.Attachment0.CFrame }
	end
	return nil
end

local function ponerJunta(j: Junta?, giro: CFrame)
	if not j then
		return
	end
	local o = j.Obj
	if o:IsA("Motor6D") then
		o.C0 = j.Orig * giro
	elseif o:IsA("AnimationConstraint") and o.Attachment0 then
		o.Attachment0.CFrame = j.Orig * giro
	end
end

local function nuevaPieza(e: Estado, nombre: string, tam: Vector3, desde: CFrame, color: Color3, forma: Enum.PartType?): Pieza
	local p = Instance.new("Part")
	p.Name = nombre
	p.Size = tam
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Shape = forma or Enum.PartType.Block
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Transparency = 1
	p.CFrame = e.Mano.CFrame * desde
	p.Parent = e.Modelo
	local w = Instance.new("Weld")
	w.Part0 = e.Mano
	w.Part1 = p
	w.C0 = desde
	w.Parent = p
	local pieza: Pieza = { Parte = p, Weld = w, Tam = tam, Desde = desde }
	table.insert(e.Piezas, pieza)
	return pieza
end

local function crear(p: Player, personaje: Model, mano: BasePart): Estado
	local modelo = Instance.new("Model")
	modelo.Name = "Pompero"
	local e: Estado = {
		Personaje = personaje,
		Mano = mano,
		Modelo = modelo,
		Piezas = {},
		Pelicula = nil :: any,
		Chispas = nil :: any,
		Visible = false,
		Escala = 0,
		Fase = nil,
		Hitos = {},
		ProximaBurbujita = 0,
		Impulso = 0,
		Juntas = {},
	}
	for clave, par in pairs({ Hombro = { "RightUpperArm", "RightShoulder" }, Codo = { "RightLowerArm", "RightElbow" }, Muneca = { "RightHand", "RightWrist" }, Cuello = { "Head", "Neck" } }) do
		local j = buscarJunta(personaje, par[1], par[2])
		if j then
			e.Juntas[clave] = j
		end
	end
	local r15 = mano.Name == "RightHand"
	-- en R6 la mano es el brazo entero: el pompero sale del puño (abajo del brazo)
	local base = r15 and CFrame.identity or CFrame.new(0, -0.85, 0)
	nuevaPieza(e, "Palito", Vector3.new(0.2, LARGO, 0.2), base * CFrame.new(0, -0.15 - LARGO / 2, 0), AMARILLO)
	nuevaPieza(e, "Anillo", Vector3.new(0.3, 0.12, 0.3), base * CFrame.new(0, -0.15 - LARGO, 0), ROSADO)
	local centro = base * ARO
	for i = 0, 9 do
		local giro = CFrame.Angles(0, 0, i / 10 * math.pi * 2)
		nuevaPieza(e, "Aro", Vector3.new(0.34, 0.18, 0.18), centro * giro * CFrame.new(0, RADIO, 0), ROSADO)
	end
	-- la telita de jabón adentro del aro (brilla con colores)
	local pelicula = nuevaPieza(e, "Pelicula", Vector3.new(0.04, RADIO * 1.75, RADIO * 1.75), centro * CFrame.Angles(0, rad(90), 0), Color3.fromRGB(200, 240, 255), Enum.PartType.Cylinder)
	pelicula.Parte.Material = Enum.Material.Glass
	e.Pelicula = pelicula.Parte
	local adj = Instance.new("Attachment")
	adj.Name = "Brillos"
	adj.Parent = pelicula.Parte
	local chispas = Instance.new("ParticleEmitter")
	chispas.Name = "Chispas"
	chispas.Color = ColorSequence.new(Color3.new(1, 1, 1), ROSADO)
	chispas.LightEmission = 1
	chispas.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	chispas.Lifetime = NumberRange.new(0.4, 0.8)
	chispas.Speed = NumberRange.new(3, 7)
	chispas.SpreadAngle = Vector2.new(180, 180)
	chispas.Rate = 0
	chispas.Parent = adj
	e.Chispas = chispas
	modelo.Parent = personaje
	estados[p] = e
	return e
end

-- Tamaño y transparencia del pompero (0 = guardado, 1 = normal).
local function escalar(e: Estado, k: number)
	e.Escala = k
	for _, pz in ipairs(e.Piezas) do
		pz.Parte.Size = pz.Tam * math.max(k, 0.01)
		pz.Weld.C0 = CFrame.new(pz.Desde.Position * k) * pz.Desde.Rotation
		pz.Parte.Transparency = k <= 0.01 and 1 or (pz.Parte == e.Pelicula and 0.55 or 0)
	end
end

-- ¡Puf! de brillos y nubecita (al aparecer y al guardarse).
local function puf(e: Estado, cantidad: number)
	e.Chispas:Emit(cantidad)
	local donde = e.Pelicula.Position
	for _ = 1, 6 do
		local nube = Instance.new("Part")
		nube.Shape = Enum.PartType.Ball
		nube.Size = Vector3.one * 0.5
		nube.Color = Color3.new(1, 1, 1)
		nube.Material = Enum.Material.Neon
		nube.Transparency = 0.2
		nube.Anchored = true
		nube.CanCollide = false
		nube.CanQuery = false
		nube.CanTouch = false
		nube.CastShadow = false
		nube.CFrame = CFrame.new(donde)
		nube.Parent = Workspace
		local dir = Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5).Unit
		TweenService:Create(nube, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(donde + dir * 1.6),
			Size = Vector3.one * 1.1,
			Transparency = 1,
		}):Play()
		Debris:AddItem(nube, 0.5)
	end
end

-- Burbujita chica que sale del aro hacia adelante.
local function burbujita(e: Estado)
	local aro = Pompero.Aro(e)
	local b = Instance.new("Part")
	b.Shape = Enum.PartType.Ball
	local tam = 0.2 + math.random() * 0.3
	b.Size = Vector3.one * tam
	b.Color = Color3.fromHSV(math.random(), 0.25, 1)
	b.Material = Enum.Material.Glass
	b.Transparency = 0.35
	b.Anchored = true
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.CastShadow = false
	b.CFrame = CFrame.new(aro.Position)
	b.Parent = Workspace
	local hacia = aro.Position + aro.LookVector * (1.5 + math.random() * 2) + Vector3.new((math.random() - 0.5) * 1.5, 0.5 + math.random(), (math.random() - 0.5) * 1.5)
	TweenService:Create(b, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = CFrame.new(hacia), Transparency = 1 }):Play()
	Debris:AddItem(b, 0.95)
end

-- CFrame del centro del aro mirando hacia AFUERA (lejos de la cara). nil si no hay pompero visible.
function Pompero.Aro(e: Estado): CFrame
	local p = e.Pelicula.Position
	local adelante = Vector3.zAxis
	local raiz = e.Personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
	if raiz then
		adelante = raiz.CFrame.LookVector
	end
	local normal = e.Pelicula.CFrame.XVector -- el cilindro mira por su eje X
	if normal:Dot(adelante) < 0 then
		normal = -normal
	end
	return CFrame.lookAt(p, p + normal)
end

-- Centro del aro del pompero de un jugador (para que la burbuja crezca ahí). nil si no lo tiene.
function Pompero.AroDe(p: Player): CFrame?
	local e = estados[p]
	if e and e.Modelo.Parent and e.Escala > 0.5 then
		return Pompero.Aro(e)
	end
	return nil
end

-- Punto que mira la cámara en la entrada: el aro del pompero si ya apareció, si no la mano derecha.
function Pompero.Foco(p: Player): Vector3?
	local e = estados[p]
	if e and e.Escala > 0.3 and e.Pelicula.Parent then
		return e.Pelicula.Position
	end
	local personaje = p.Character
	local mano = personaje and (personaje:FindFirstChild("RightHand") or personaje:FindFirstChild("Right Arm"))
	return (mano and mano:IsA("BasePart")) and mano.Position or nil
end

-- Tu avatar sopla más fuerte con cada toque (solo se ve en tu pantalla; los demás soplan parejo).
function Pompero.Soplo()
	local e = estados[jugador]
	if e then
		e.Impulso = math.min(1, e.Impulso + 0.35)
		if math.random() < 0.6 then
			burbujita(e)
		end
	end
end

-- Devuelve el brazo y el cuello a su lugar original.
local function soltarPose(e: Estado)
	for _, j in pairs(e.Juntas) do
		ponerJunta(j, CFrame.identity)
	end
end

local function quitar(p: Player)
	local e = estados[p]
	if e then
		estados[p] = nil
		e.Modelo:Destroy()
		if e.Personaje.Parent then
			soltarPose(e.Personaje)
		end
	end
end

local function paso(p: Player, dt: number, ahora: number)
	local personaje = p.Character
	local nombre = p:GetAttribute("Pompero")
	local desde = p:GetAttribute("PomperoT")
	local e = estados[p]
	if e and (e.Personaje ~= personaje or not e.Mano.Parent) then
		quitar(p) -- reapareció con otro personaje
		e = nil
	end
	if typeof(nombre) ~= "string" or typeof(desde) ~= "number" then
		-- se guarda: ¡puf! y se encoge
		if e then
			if e.Visible then
				e.Visible = false
				puf(e, 18)
				e.Hasta = os.clock() + 0.25
			end
			if e.Hasta and os.clock() < e.Hasta then
				escalar(e, (e.Hasta - os.clock()) / 0.25)
			else
				quitar(p)
			end
		end
		return
	end
	if not personaje then
		return
	end
	local mano = personaje:FindFirstChild("RightHand") or personaje:FindFirstChild("Right Arm")
	if not mano or not mano:IsA("BasePart") then
		return
	end
	local est: Estado = e or crear(p, personaje :: Model, mano)
	est.Hasta = nil
	if est.Fase ~= nombre then
		est.Fase = nombre
		table.clear(est.Hitos)
	end
	local mio = p == jugador
	local t = ahora - desde
	local pose = BOCA
	local cuello = 0 -- cabeza hacia adelante (0..1)
	local mostrar = true
	if nombre == "Intro" then
		local u = t / S.IntroSegundos
		pose = poseIntro(u)
		mostrar = u >= T_ARRIBA
		if mostrar and not est.Hitos.Saca then
			est.Hitos.Saca = true -- ¡aparece en la mano!
			escalar(est, 0.3)
			puf(est, 25)
			if mio then
				Sonidos.Tocar("Pop")
			end
		end
		if u >= T_BRILLA and not est.Hitos.Brilla then
			est.Hitos.Brilla = true -- ¡tadá! bien alto y brillando
			est.Chispas:Emit(45)
			if mio then
				Sonidos.Tocar("Nivel")
			end
		end
		if u >= T_EN_BOCA and os.clock() >= est.ProximaBurbujita then
			est.ProximaBurbujita = os.clock() + 0.18
			burbujita(est)
		end
		cuello = u >= T_EN_BOCA and 0.4 + 0.3 * math.sin(t * 10) or 0
	elseif nombre == "Soplando" then
		if mio then
			est.Impulso = math.max(0, est.Impulso - dt * 3)
			cuello = est.Impulso
		else
			cuello = 0.5 + 0.5 * math.sin(t * 9)
			if os.clock() >= est.ProximaBurbujita then
				est.ProximaBurbujita = os.clock() + 0.3
				burbujita(est)
			end
		end
	elseif nombre == "Inflar" then
		cuello = 1 -- soplido largo
	end
	if mostrar then
		est.Visible = true
		-- aparece chiquito y crece rápido hasta su tamaño
		if est.Escala < 1 then
			escalar(est, math.min(1, est.Escala + dt * 4))
		end
		est.Pelicula.Color = Color3.fromHSV((os.clock() * 0.15) % 1, 0.25, 1)
	elseif est.Escala > 0 then
		escalar(est, 0)
	end
	-- brazo derecho (R15) y cuello
	if est.Juntas.Hombro and est.Juntas.Codo and est.Juntas.Muneca then
		ponerJunta(est.Juntas.Hombro, pose.Hombro)
		ponerJunta(est.Juntas.Codo, pose.Codo)
		ponerJunta(est.Juntas.Muneca, pose.Muneca)
	end
	ponerJunta(est.Juntas.Cuello, CFrame.Angles(-rad(7) * cuello, 0, 0) * CFrame.new(0, 0, -0.12 * cuello))
end

function Pompero.Iniciar()
	Players.PlayerRemoving:Connect(quitar)
	-- después de las animaciones del avatar (igual que la calabaza): así el brazo queda en la pose
	RunService.PreSimulation:Connect(function(dt)
		local ahora = Workspace:GetServerTimeNow()
		for _, p in ipairs(Players:GetPlayers()) do
			paso(p, dt, ahora)
		end
	end)
end

return Pompero
