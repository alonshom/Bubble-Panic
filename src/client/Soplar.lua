-- Soplido del lado del cliente: las dos barras de pulmón, la marca de destino y los toques.
-- El cliente solo MUESTRA una predicción; el servidor calcula el resultado real.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Interfaz = require(script.Parent.Interfaz)
local Efectos = require(script.Parent.Efectos)
local Sonidos = require(script.Parent.Sonidos)

local S = Config.Soplido
local jugador = Players.LocalPlayer

local Soplar = {}

local soplando = false
local esperando = false
local izq, der = 0, 0
local pendIzq, pendDer = 0, 0
local finLocal = 0
local ultimoEnvio = 0

-- Botones del mapa (ProximityPrompt: mejorar calabaza, ampliar...) que se ven ahora. Con uno a la vista,
-- la tecla de soplar (E) es para ese botón: así no sale además "Párate en tu plataforma de soplado".
local promptsVisibles: { [ProximityPrompt]: boolean } = {}
local function hayBotonCerca(): boolean
	for p in pairs(promptsVisibles) do
		if p.Parent and p.Enabled then
			return true
		end
		promptsVisibles[p] = nil
	end
	return false
end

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

local function direccion(): Vector3
	local camara = Workspace.CurrentCamera
	local d = Formulas.DireccionSoplido(camara.CFrame.LookVector) or Vector3.new(0, 0, 1)
	return d
end

local function plataforma(): BasePart?
	local indice = jugador:GetAttribute("Corral")
	local mapa = Workspace:FindFirstChild("Mapa")
	local corral = mapa and mapa:FindFirstChild("Corrales") and mapa.Corrales:FindFirstChild("Corral_" .. tostring(indice))
	return corral and corral:FindFirstChild("Plataforma") :: BasePart?
end

local function tocar(lado: string)
	if not soplando then
		return
	end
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
	Remotes.Soplido:FireServer("Toques", pendIzq, pendDer, direccion())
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
	Interfaz.BotonSoplar.Visible = true
	task.delay(1.5, function()
		if not soplando then
			marca.Parent = nil
		end
	end)
end

local function empezar(silencioso: boolean?)
	if soplando or esperando then
		return
	end
	if jugador:GetAttribute("Cargando") then
		-- con la tecla E callado: la misma tecla sirve para los botones del mapa (ampliar, mejorar...)
		if not silencioso then
			Interfaz.Avisar("Primero lleva tu animal al corral")
		end
		return
	end
	esperando = true
	Remotes.Soplido:FireServer("Empezar", direccion())
	task.delay(2, function()
		esperando = false
	end)
end

local function alEmpezar(duracion: number)
	esperando = false
	soplando = true
	izq, der, pendIzq, pendDer = 0, 0, 0, 0
	finLocal = os.clock() + duracion
	ultimoEnvio = os.clock()
	panel.Visible = true
	Interfaz.BotonSoplar.Visible = false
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
	marca.Size = Vector3.new(0.3, S.RadioSusto * 2, S.RadioSusto * 2)
	marca.Anchored = true
	marca.CanCollide = false
	marca.CanQuery = false
	marca.CanTouch = false
	marca.Material = Enum.Material.Neon
	marca.Color = Color3.fromRGB(120, 220, 255)
	marca.Transparency = 0.6

	Interfaz.BotonSoplar.Activated:Connect(function()
		empezar(false)
	end)
	ProximityPromptService.PromptShown:Connect(function(p)
		promptsVisibles[p] = true
	end)
	ProximityPromptService.PromptHidden:Connect(function(p)
		promptsVisibles[p] = nil
	end)
	ContextActionService:BindAction("Soplar", function(_, estado)
		if estado == Enum.UserInputState.Begin and not hayBotonCerca() then
			empezar(true)
		end
		return Enum.ContextActionResult.Pass
	end, false, S.TeclaSoplar, Enum.KeyCode.ButtonX)

	Remotes.SoplidoCliente.OnClientEvent:Connect(function(evento, a, b, perfecto, extra)
		if evento == "Empezado" then
			alEmpezar(a)
		elseif evento == "Rechazado" then
			esperando = false
			Interfaz.Avisar(a)
		elseif evento == "Fin" then
			terminarLocal()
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
		local p = plataforma()
		if p then
			local destino = Vector3.new(p.Position.X, 1, p.Position.Z) + direccion() * distancia
			local zx = math.clamp(destino.X, -Config.Mapa.CampoX + 3, Config.Mapa.CampoX - 3)
			local zz = math.clamp(destino.Z, Config.Zonas[1].ZDesde, Config.Mapa.CampoZFin - 3)
			marca.CFrame = CFrame.new(zx, 1.15, zz) * CFrame.Angles(0, 0, math.rad(90))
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
