-- Soplido del lado del cliente: las dos barras de pulmón, la marca de destino y los toques.
-- El cliente solo MUESTRA una predicción; el servidor calcula el resultado real.
-- LÍNEA DE SOPLADO: cuando el servidor avisa "Llegada" (pisaste la línea), la pantalla se oscurece,
-- la cámara queda FIJA detrás del avatar mirando derecho al pasillo, se esconden los botones de los
-- lados y, al aclarar, viene la ANIMACIÓN DE ENTRADA (3 s): la cámara enfoca el pompero mientras el
-- avatar lo saca y lo lleva a la boca (Pompero.lua), se acerca a la cara y vuelve detrás del avatar.
-- Recién ahí empieza el soplido ("Empezado"). La burbuja va siempre derecho.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Interfaz = require(script.Parent.Interfaz)
local Efectos = require(script.Parent.Efectos)
local Sonidos = require(script.Parent.Sonidos)
local Pompero = require(script.Parent.Pompero)

local S = Config.Soplido
local jugador = Players.LocalPlayer

local Soplar = {}

local soplando = false
local camaraFija = false -- cámara detrás del avatar mirando al pasillo (desde la llegada hasta el vuelo)
local origenLinea = Vector3.zero -- donde quedaste parado en la línea (la burbuja sale de ahí)
local introDesde: number? = nil -- os.clock() en que empieza la animación de entrada (cámara)
local introDura = 3
local izq, der = 0, 0
local pendIzq, pendDer = 0, 0
local finLocal = 0
local ultimoEnvio = 0

local panel: Frame
local barraIzq: { Frame } -- los 5 rellenos de cada barra (de abajo hacia arriba)
local barraDer: { Frame }

-- Cada barra son 5 cuadritos apilados que se encienden a medida que se llena (de abajo hacia arriba).
local TRAMOS = {
	Color3.fromRGB(235, 55, 55), -- rojo
	Color3.fromRGB(255, 145, 35), -- naranjo
	Color3.fromRGB(255, 220, 45), -- amarillo
	Color3.fromRGB(30, 140, 65), -- verde oscuro
	Color3.fromRGB(90, 230, 90), -- verde
}
local cuenta: TextLabel
local prediccion: TextLabel
local marca: Part
local negro: Frame -- pantalla negra del fundido

local function raiz(): BasePart?
	local personaje = jugador.Character
	return personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Cámara fija detrás del avatar, mirando derecho al pasillo.
local function camaraDetras(p: Vector3): CFrame
	return CFrame.lookAt(p + Vector3.new(0, 5.5, -11), p + Vector3.new(0, 2.5, 22))
end
local function ponerCamara()
	local r = raiz()
	if r then
		local camara = Workspace.CurrentCamera
		camara.CameraType = Enum.CameraType.Scriptable
		camara.CFrame = camaraDetras(r.Position)
	end
end

-- Cámara de la animación de entrada: ENFOCA EL POMPERO. Va por la derecha del avatar (que mira a +Z; su
-- mano derecha queda hacia -X) siguiendo la mano: baja al "bolsillo", ¡puf! aparece el pompero, lo
-- levanta bien alto y lo lleva a la boca; ahí la cámara queda cerca de la cara con el pompero y al final
-- vuelve rápido detrás del avatar para el soplido.
-- Cada fila: { u, ángulo°, distancia, altura, mira al pompero (1) o a la cara (0), campo de visión }
-- (ángulo 0 = detrás, 90 = a su derecha, 180 = de frente)
local TOMAS = {
	{ 0.00, 95, 7.5, 1.8, 0.5, 62 }, -- a su derecha, de cuerpo entero
	{ 0.22, 115, 6.0, 0.6, 1, 52 }, -- baja: la mano va al "bolsillo"
	{ 0.36, 112, 5.6, 0.8, 1, 50 }, -- ¡puf! aparece el pompero
	{ 0.52, 112, 6.2, 1.2, 1, 58 }, -- lo levanta bien alto
	{ 0.66, 120, 5.6, 1.6, 0.8, 54 }, -- lo baja hacia la boca
	{ 0.80, 130, 3.6, 1.7, 0.35, 48 }, -- de cerca: cara + pompero en la boca
	{ 0.87, 132, 3.4, 1.7, 0.35, 46 },
}
local function camaraIntro(u: number): (CFrame, number)
	local r = raiz()
	if not r then
		return Workspace.CurrentCamera.CFrame, S.FOV
	end
	local p = r.Position
	local personaje = jugador.Character
	local cabeza = personaje and personaje:FindFirstChild("Head") :: BasePart?
	local cara = (cabeza and cabeza.Position or p + Vector3.new(0, 1.5, 0)) + Vector3.new(0, 0, 0.6)
	local foco = Pompero.Foco(jugador) or cara
	local function toma(f): (CFrame, number)
		local ang = math.rad(f[2])
		-- detrás = -Z; a su derecha = -X
		local dir = Vector3.new(-math.sin(ang), 0, -math.cos(ang))
		local pos = p + Vector3.new(0, f[4], 0) + dir * f[3]
		-- sin meterse en los muros si estás parado en la orilla de la línea
		local borde = Config.Mapa.CampoX - 1
		pos = Vector3.new(math.clamp(pos.X, -borde, borde), pos.Y, pos.Z)
		local mira = cara:Lerp(foco, f[5])
		return CFrame.lookAt(pos, mira), f[6]
	end
	local ultima = TOMAS[#TOMAS]
	if u >= ultima[1] then
		-- vuelta rápida a quedar detrás del avatar
		local a = math.clamp((u - ultima[1]) / (1 - ultima[1]), 0, 1)
		a = a * a * (3 - 2 * a)
		local cf, fov = toma(ultima)
		return cf:Lerp(camaraDetras(p), a), fov + (S.FOV - fov) * a
	end
	for i = 1, #TOMAS - 1 do
		local a, b = TOMAS[i], TOMAS[i + 1]
		if u <= b[1] then
			local t = math.clamp((u - a[1]) / (b[1] - a[1]), 0, 1)
			t = t * t * (3 - 2 * t)
			local mezcla = {}
			for k = 1, 6 do
				mezcla[k] = a[k] + (b[k] - a[k]) * t
			end
			return toma(mezcla)
		end
	end
	return toma(TOMAS[1])
end

local function soltarCamara()
	introDesde = nil
	Workspace.CurrentCamera.FieldOfView = S.FOV
	if camaraFija then
		camaraFija = false
		Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
end

local function tocar(lado: string)
	if not soplando then
		return
	end
	Pompero.Soplo() -- tu avatar sopla con cada toque
	if lado == "Izq" then
		pendIzq += 1
		izq = math.min(1, izq + S.SubidaPorToque)
	else
		pendDer += 1
		der = math.min(1, der + S.SubidaPorToque)
	end
end

local function accionPulmon(nombre: string, estado: Enum.UserInputState)
	if estado == Enum.UserInputState.Begin then
		tocar(nombre == "PulmonIzq" and "Izq" or "Der")
	end
	return Enum.ContextActionResult.Sink
end

local function enviar()
	Remotes.Soplido:FireServer("Toques", pendIzq, pendDer)
	pendIzq, pendDer = 0, 0
end

local function terminarLocal()
	if not soplando then
		return
	end
	soplando = false
	enviar()
	ContextActionService:UnbindAction("PulmonIzq")
	ContextActionService:UnbindAction("PulmonDer")
	panel.Visible = false
	Interfaz.OcultarLados(false)
	task.delay(1.5, function()
		if not soplando then
			marca.Parent = nil
		end
	end)
	-- por si el servidor no manda el vuelo: la cámara vuelve a la normal
	task.delay(2, function()
		if not soplando and camaraFija then
			soltarCamara()
		end
	end)
end

-- Pisaste la línea: se oscurece la pantalla, quedas mirando al pasillo, se aclara y viene la entrada.
local function alLlegar(fundido: number, intro: number)
	local r = raiz()
	-- igual que el servidor: la distancia se mide desde DistanciaDesdeZ, en tu X
	local x = r and math.clamp(r.Position.X, -Config.Mapa.CampoX + 2.5, Config.Mapa.CampoX - 2.5)
	origenLinea = x and Vector3.new(x, 1, Config.Mapa.DistanciaDesdeZ) or origenLinea
	local mitad = math.max(0.05, fundido / 2)
	TweenService:Create(negro, TweenInfo.new(mitad), { BackgroundTransparency = 0 }):Play()
	task.delay(mitad, function()
		-- la animación de entrada empieza cuando la pantalla termina de aclarar (igual que el avatar)
		introDesde = os.clock() + mitad
		introDura = math.max(0.1, intro)
		camaraFija = true
		local cf, fov = camaraIntro(0)
		local camara = Workspace.CurrentCamera
		camara.CameraType = Enum.CameraType.Scriptable
		camara.CFrame = cf
		camara.FieldOfView = fov
		Interfaz.OcultarLados(true)
		TweenService:Create(negro, TweenInfo.new(mitad), { BackgroundTransparency = 1 }):Play()
	end)
end

local function alEmpezar(duracion: number)
	soplando = true
	camaraFija = true
	introDesde = nil
	Workspace.CurrentCamera.FieldOfView = S.FOV
	izq, der, pendIzq, pendDer = 0, 0, 0, 0
	finLocal = os.clock() + duracion
	ultimoEnvio = os.clock()
	panel.Visible = true
	Interfaz.OcultarLados(true)
	marca.Parent = Workspace
	local prioridad = Enum.ContextActionPriority.High.Value + 10
	ContextActionService:BindActionAtPriority("PulmonIzq", accionPulmon, false, prioridad, S.TeclasPC.Izquierdo, Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonL1)
	ContextActionService:BindActionAtPriority("PulmonDer", accionPulmon, false, prioridad, S.TeclasPC.Derecho, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonR1)
end

-- Las dos barras van JUNTAS en el centro de la pantalla (lado 0 = izquierda, 1 = derecha), separadas
-- por SEPARACION píxeles. Para soplar se toca la MITAD de la pantalla de cada lado (ver crearZona).
local SEPARACION = 14
local function crearBarra(nombre: string, lado: number, tecla: string): { Frame }
	local C = Interfaz.Crear
	local marco = C("Frame", {
		Name = nombre,
		Active = false,
		AnchorPoint = Vector2.new(lado == 0 and 1 or 0, 1),
		Position = UDim2.new(0.5, lado == 0 and -SEPARACION / 2 or SEPARACION / 2, 0.86, 0),
		Size = UDim2.new(0.11, 0, 0.42, 0),
		BackgroundColor3 = Color3.fromRGB(40, 35, 70),
		BackgroundTransparency = 0.1,
		ZIndex = 2,
	}, panel)
	C("UISizeConstraint", { MinSize = Vector2.new(80, 140), MaxSize = Vector2.new(130, 380) }, marco)
	Interfaz.Redondear(marco, 18)
	Interfaz.Borde(marco, 4)
	-- los 5 cuadritos: apagados se ven oscuritos (se nota el color); el relleno sube adentro de cada uno
	local zona = C("Frame", { Name = "Tramos", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.97), Size = UDim2.fromScale(0.82, 0.94), ZIndex = 3 }, marco)
	local rellenos = {}
	local hueco = 0.025 -- separación entre cuadritos (fracción del alto)
	for i, color in ipairs(TRAMOS) do
		local alto = (1 - hueco * (#TRAMOS - 1)) / #TRAMOS
		local cuadro = C("Frame", {
			Name = "Tramo" .. i,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1 - (i - 1) * (alto + hueco)),
			Size = UDim2.fromScale(1, alto),
			BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.55),
			BackgroundTransparency = 0.35,
			ClipsDescendants = true,
			ZIndex = 3,
		}, zona)
		Interfaz.Redondear(cuadro, 6)
		local relleno = C("Frame", {
			Name = "Relleno",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.fromScale(1, 0),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = 4,
		}, cuadro)
		rellenos[i] = relleno
	end
	Interfaz.Texto({ Text = tecla, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.new(1, 0, 0, 40), ZIndex = 3 }, marco)
	return rellenos
end

-- Llena los cuadritos de una barra según v (0..1).
local function pintarBarra(rellenos: { Frame }, v: number)
	local n = #rellenos
	for i, r in ipairs(rellenos) do
		r.Size = UDim2.fromScale(1, math.clamp(v * n - (i - 1), 0, 1))
	end
end

-- Celular: la mitad izquierda de la pantalla es el pulmón izquierdo y la derecha el derecho. Cada toque
-- (no mantener) llena un poco. Son invisibles y quedan debajo de las barras.
local function crearZona(nombre: string, lado: number)
	local zona = Interfaz.Crear("TextButton", {
		Name = nombre,
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(lado * 0.5, 0),
		Size = UDim2.fromScale(0.5, 1),
		ZIndex = 1,
	}, panel)
	zona.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			tocar(lado == 0 and "Izq" or "Der")
		end
	end)
end

function Soplar.Iniciar()
	local C = Interfaz.Crear
	panel = C("Frame", { Name = "PanelSoplido", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, Interfaz.Gui)
	crearZona("ZonaIzq", 0)
	crearZona("ZonaDer", 1)
	barraIzq = crearBarra("BarraIzq", 0, "PULMÓN IZQ\n(A)")
	barraDer = crearBarra("BarraDer", 1, "PULMÓN DER\n(D)")
	-- arriba de las barras: cuenta, instrucción y predicción
	cuenta = Interfaz.Texto({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.12), Size = UDim2.fromOffset(240, 56), Text = string.format("%.1f", S.DuracionSegundos), ZIndex = 3 }, panel)
	Interfaz.Texto({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.12, 58), Size = UDim2.fromOffset(420, 32), Text = "¡TOCA RÁPIDO LOS DOS PULMONES!", TextColor3 = Color3.fromRGB(255, 230, 120), ZIndex = 3 }, panel)
	prediccion = Interfaz.Texto({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.12, 92), Size = UDim2.fromOffset(420, 28), Text = "", ZIndex = 3 }, panel)

	marca = Instance.new("Part")
	marca.Name = "MarcaDestino"
	marca.Shape = Enum.PartType.Cylinder
	marca.Size = Vector3.new(0.3, S.RadioEstrella * 2, S.RadioEstrella * 2)
	marca.Anchored = true
	marca.CanCollide = false
	marca.CanQuery = false
	marca.CanTouch = false
	marca.Material = Enum.Material.Neon
	marca.Color = Color3.fromRGB(120, 220, 255)
	marca.Transparency = 0.6

	-- pantalla negra del fundido (encima de todo, también de la barra de arriba)
	local fundidoGui = C("ScreenGui", { Name = "Fundido", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50 }, jugador:WaitForChild("PlayerGui"))
	negro = C("Frame", { Name = "Negro", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Active = false }, fundidoGui)

	Remotes.SoplidoCliente.OnClientEvent:Connect(function(evento, a, b, perfecto, extra)
		if evento == "Llegada" then
			alLlegar(tonumber(a) or 0.4, tonumber(b) or S.IntroSegundos)
		elseif evento == "Empezado" then
			alEmpezar(a)
		elseif evento == "Rechazado" then
			if typeof(a) == "string" and a ~= "" then
				Interfaz.Avisar(a)
			end
		elseif evento == "Fin" then
			terminarLocal()
			Interfaz.OcultarLados(false) -- (también si se canceló durante la entrada)
			if not (b and b > 0) then
				soltarCamara() -- burbuja floja: no hay vuelo
			else
				camaraFija = false -- ahora la cámara sigue a la burbuja (Efectos) y después vuelve sola
			end
			Efectos.SuerteExtra = tonumber(extra) or 1
			if perfecto then
				Sonidos.Tocar("Perfecto")
				Interfaz.Grande("¡PERFECTO!", "🍀 Suerte x" .. Config.Pulmones.PerfectoSuerte .. " en este soplido", Color3.fromRGB(120, 255, 140))
			elseif b and b > 0 then
				Interfaz.Avisar("¡Soplido al " .. math.floor(a * 100 + 0.5) .. "%! Llegó a " .. math.floor(b) .. " studs", "azul")
			end
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		if introDesde and camaraFija then
			local u = math.clamp((os.clock() - introDesde) / introDura, 0, 1)
			local cf, fov = camaraIntro(u)
			local camara = Workspace.CurrentCamera
			camara.CameraType = Enum.CameraType.Scriptable
			-- suave: la mano se mueve rápido y la cámara la sigue sin tirones
			local k = math.clamp(dt * 10, 0, 1)
			camara.CFrame = camara.CFrame:Lerp(cf, k)
			camara.FieldOfView += (fov - camara.FieldOfView) * k
		elseif camaraFija then
			ponerCamara()
		end
		if not soplando then
			return
		end
		izq = Formulas.PasoBarra(izq, dt, 0)
		der = Formulas.PasoBarra(der, dt, 0)
		pintarBarra(barraIzq, izq)
		pintarBarra(barraDer, der)
		local resta = math.max(0, finLocal - os.clock())
		cuenta.Text = string.format("%.1f", resta)

		-- predicción: dónde caería si terminara ahora
		local promedio = (izq + der) / 2
		local viento = (ReplicatedStorage:GetAttribute("VientoHasta") or 0) > Workspace:GetServerTimeNow() and Config.Eventos.Viento.Alcance or 1
		local distancia = (jugador:GetAttribute("DistMax") or 0) * promedio * viento
		do
			-- siempre derecho por el pasillo desde donde quedaste parado en la línea
			local destino = origenLinea + Vector3.zAxis * distancia
			local zx = math.clamp(destino.X, -Config.Mapa.CampoX + 3, Config.Mapa.CampoX - 3)
			local zz = math.clamp(destino.Z, Config.Zonas[1].ZDesde, Config.Mapa.CampoZFin - 3)
			marca.CFrame = CFrame.new(zx, 1.15 - Config.Mapa.Bajada, zz) * CFrame.Angles(0, 0, math.rad(90))
			local zona = Formulas.ZonaEnZ(zz)
			prediccion.Text = (zona and (Config.Zonas[zona].Icono .. " " .. Config.Zonas[zona].Nombre) or "Cerca") .. " · " .. math.floor(promedio * 100) .. "%" .. (promedio >= Config.Pulmones.PerfectoDesde and " · ¡PERFECTO!" or "")
		end

		if os.clock() - ultimoEnvio >= 0.1 then
			ultimoEnvio = os.clock()
			enviar()
		end
		if resta <= 0 then
			terminarLocal()
		end
	end)
end

return Soplar
