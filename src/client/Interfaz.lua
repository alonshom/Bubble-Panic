-- Interfaz: kit de botones y paneles, HUD (botones a los lados, contadores abajo a la izquierda),
-- avisos de colores arriba, tarjeta de revelación (letras que aparecen de a una + ¡NUEVO!),
-- "¡SUBIR DE NIVEL!", "¡PERFECTO!", aviso de jabón nuevo y la ventana "¡Bienvenido de nuevo!".
-- Los paneles grandes (Jabones, Mis animales, Índice, Evento, Ajustes) están en Paneles.lua.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Sonidos = require(script.Parent.Sonidos)

local jugador = Players.LocalPlayer
local Interfaz = {}

local FUENTE = Enum.Font.FredokaOne
local OSCURO = Color3.fromRGB(28, 24, 48)
Interfaz.Fuente = FUENTE
Interfaz.Oscuro = OSCURO
Interfaz.Colores = {
	Verde = Color3.fromRGB(70, 205, 95),
	Azul = Color3.fromRGB(60, 150, 255),
	Rojo = Color3.fromRGB(240, 70, 75),
	Naranja = Color3.fromRGB(255, 150, 40),
	Rosa = Color3.fromRGB(255, 95, 170),
	Cian = Color3.fromRGB(60, 215, 235),
	Gris = Color3.fromRGB(120, 120, 140),
	Oro = Color3.fromRGB(255, 200, 50),
	Cuerpo = Color3.fromRGB(38, 34, 62),
}
local C = Interfaz.Colores

-- ───────────────────────────── kit

local function crear(clase: string, props: { [string]: any }, padre: Instance?): any
	local obj = Instance.new(clase)
	for k, v in pairs(props) do
		obj[k] = v
	end
	if padre then
		obj.Parent = padre
	end
	return obj
end

local function redondear(obj: Instance, radio: number)
	crear("UICorner", { CornerRadius = UDim.new(0, radio) }, obj)
end

local function borde(obj: Instance, grosor: number, color: Color3?)
	crear("UIStroke", { Thickness = grosor, Color = color or OSCURO, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, obj)
end

local function texto(props: { [string]: any }, padre: Instance): TextLabel
	local t = crear("TextLabel", {
		BackgroundTransparency = 1,
		Font = FUENTE,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
	}, padre)
	for k, v in pairs(props) do
		t[k] = v
	end
	crear("UIStroke", { Thickness = 2, Color = OSCURO }, t)
	return t
end

-- Botón de color con borde oscuro y letra blanca con contorno. Rebota al tocarlo.
function Interfaz.Boton(nombre: string, color: Color3, props: { [string]: any }, padre: Instance): TextButton
	local b = crear("TextButton", {
		Name = nombre,
		BackgroundColor3 = color,
		Font = FUENTE,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = true,
	}, padre)
	for k, v in pairs(props) do
		b[k] = v
	end
	redondear(b, 12)
	borde(b, 3)
	crear("UIStroke", { Thickness = 2, Color = OSCURO, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, b)
	crear("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, b)
	crear("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)), Rotation = 90 }, b)
	b.Activated:Connect(function()
		Sonidos.Tocar("Boton")
		local escala = b:FindFirstChild("Rebote") or crear("UIScale", { Name = "Rebote" }, b)
		escala.Scale = 0.9
		TweenService:Create(escala, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	return b
end

-- Botón cuadrado con ícono grande y etiqueta debajo (los del costado de la pantalla).
function Interfaz.BotonIcono(nombre: string, icono: string, etiqueta: string, color: Color3, padre: Instance): TextButton
	local b = Interfaz.Boton(nombre, color, { Text = "", Size = UDim2.fromOffset(64, 64) }, padre)
	texto({ Name = "Icono", Text = icono, Size = UDim2.fromScale(1, 0.78), Position = UDim2.fromScale(0, -0.02) }, b)
	texto({ Name = "Etiqueta", Text = etiqueta, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.78, 0), Size = UDim2.new(1.4, 0, 0, 20), ZIndex = 3 }, b)
	local badge = crear("TextLabel", {
		Name = "Badge", Text = "!", Visible = false, Font = FUENTE, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = C.Rojo, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(22, 22), ZIndex = 4,
	}, b)
	redondear(badge, 11)
	borde(badge, 2)
	return b
end

Interfaz.Crear = crear
Interfaz.Texto = texto
Interfaz.Redondear = redondear
Interfaz.Borde = borde

-- Panel: cabecera de color con título, cuerpo oscuro y X roja. Solo uno abierto a la vez.
local paneles: { [string]: Frame } = {}
function Interfaz.Panel(nombre: string, titulo: string, colorCabecera: Color3, ancho: number, alto: number): (Frame, Frame)
	local p = crear("Frame", {
		Name = "Panel_" .. nombre, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(ancho, alto), BackgroundColor3 = C.Cuerpo, Visible = false, ZIndex = 20,
	}, Interfaz.Gui)
	redondear(p, 16)
	borde(p, 4)
	crear("UISizeConstraint", { MinSize = Vector2.new(320, 240), MaxSize = Vector2.new(900, 560) }, p)
	local cab = crear("Frame", { Name = "Cabecera", BackgroundColor3 = colorCabecera, Size = UDim2.new(1, 0, 0, 46), ZIndex = 21 }, p)
	redondear(cab, 16)
	crear("Frame", { BackgroundColor3 = colorCabecera, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -16), Size = UDim2.new(1, 0, 0, 16), ZIndex = 21 }, cab)
	texto({ Name = "Titulo", Text = titulo, Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -80, 0, 34), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 }, cab)
	local x = Interfaz.Boton("Cerrar", C.Rojo, { Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 5), Size = UDim2.fromOffset(36, 36), ZIndex = 23 }, cab)
	x.Activated:Connect(function()
		p.Visible = false
	end)
	local cuerpo = crear("Frame", { Name = "Cuerpo", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 54), Size = UDim2.new(1, -24, 1, -64), ZIndex = 21 }, p)
	paneles[nombre] = p
	return p, cuerpo
end

local alAbrir: { [string]: () -> () } = {}
function Interfaz.AlAbrir(nombre: string, fn: () -> ())
	alAbrir[nombre] = fn
end

function Interfaz.Abrir(nombre: string, alternar: boolean?)
	local p = paneles[nombre]
	if not p then
		return
	end
	local abrir = not (alternar and p.Visible)
	for n, otro in pairs(paneles) do
		otro.Visible = (n == nombre) and abrir
	end
	if abrir then
		if alAbrir[nombre] then
			alAbrir[nombre]()
		end
		local escala = p:FindFirstChild("Escala") or crear("UIScale", { Name = "Escala" }, p)
		escala.Scale = 0.85
		TweenService:Create(escala, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

function Interfaz.Cerrar(nombre: string)
	if paneles[nombre] then
		paneles[nombre].Visible = false
	end
end

-- ───────────────────────────── avisos (toasts)

local gui: ScreenGui
local avisos: Frame
local COLOR_AVISO = { verde = C.Verde, azul = C.Azul, rojo = C.Rojo, oro = C.Naranja }

function Interfaz.Avisar(mensaje: string, color: string?)
	if not mensaje or mensaje == "" then
		return
	end
	local caja = crear("Frame", { BackgroundColor3 = COLOR_AVISO[color or ""] or Color3.fromRGB(45, 40, 80), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 0.05 }, avisos)
	redondear(caja, 10)
	borde(caja, 3)
	texto({ Text = mensaje, Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -20, 1, -6) }, caja)
	if color == "rojo" then
		Sonidos.Tocar("Error")
	end
	local hijos = 0
	for _, h in ipairs(avisos:GetChildren()) do
		if h:IsA("Frame") then
			hijos += 1
		end
	end
	if hijos > 3 then
		for _, h in ipairs(avisos:GetChildren()) do
			if h:IsA("Frame") and h ~= caja then
				h:Destroy()
				break
			end
		end
	end
	task.delay(2.8, function()
		if caja.Parent then
			caja:Destroy()
		end
	end)
end

-- Texto grande que aparece y se va (¡PERFECTO!, ¡SUBIR DE NIVEL!).
function Interfaz.Grande(titulo: string, sub: string, color: Color3)
	local f = crear("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(520, 130), ZIndex = 40 }, gui)
	local t = texto({ Text = titulo, TextColor3 = color, Size = UDim2.fromScale(1, 0.62), ZIndex = 41 }, f)
	t.UIStroke.Thickness = 4
	texto({ Text = sub, TextColor3 = Color3.fromRGB(120, 230, 255), Position = UDim2.fromScale(0.1, 0.64), Size = UDim2.fromScale(0.8, 0.34), ZIndex = 41 }, f)
	local escala = crear("UIScale", { Scale = 0.3 }, f)
	TweenService:Create(escala, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.6, function()
		TweenService:Create(escala, TweenInfo.new(0.25), { Scale = 0 }):Play()
		task.wait(0.3)
		f:Destroy()
	end)
end

-- Destello blanco de pantalla completa.
function Interfaz.Destello(color: Color3?)
	local f = crear("Frame", { BackgroundColor3 = color or Color3.new(1, 1, 1), BackgroundTransparency = 0.2, Size = UDim2.fromScale(1, 1), ZIndex = 60 }, gui)
	TweenService:Create(f, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	task.delay(0.65, function()
		f:Destroy()
	end)
end

-- ───────────────────────────── tarjeta de revelación

local tarjeta: Frame

local function cartaRevelar(datos)
	local especie = Config.Animales[datos.Especie]
	if not especie then
		return
	end
	local rareza = Config.Rarezas[especie.Rareza]
	local tam = Formulas.PorId(Config.Tamanos, datos.Tamano)
	local mut = Formulas.PorId(Config.Mutaciones, datos.Mutacion)
	local extra = {}
	if tam and tam.Nombre ~= "" then
		table.insert(extra, tam.Nombre)
	end
	if mut and mut.Nombre ~= "" then
		table.insert(extra, "✨" .. mut.Nombre .. "✨")
	end
	local token = {}
	tarjeta:SetAttribute("Token", tostring(token))
	local function vigente()
		return tarjeta:GetAttribute("Token") == tostring(token)
	end
	tarjeta.UnoEn.Text = "[" .. datos.UnoEn .. "]  ·  🍀 Suerte x" .. Formulas.Corto(datos.Suerte or 1)
	tarjeta.Extra.Text = table.concat(extra, " · ")
	tarjeta.Extra.Visible = false
	tarjeta.Rareza.Text = Formulas.Mayus(rareza.Nombre)
	tarjeta.Rareza.TextColor3 = rareza.Color
	tarjeta.Rareza.Visible = false
	tarjeta.Ingreso.Text = "+" .. Formulas.Dinero(datos.Ingreso) .. "/s"
	tarjeta.Ingreso.Visible = false
	tarjeta.Nuevo.Visible = false
	tarjeta.Seguir.Visible = false
	tarjeta.UIStroke.Color = rareza.Color
	tarjeta.Nombre.TextColor3 = Color3.new(1, 1, 1)
	tarjeta.Visible = true
	local escala = tarjeta:FindFirstChild("Escala") or crear("UIScale", { Name = "Escala" }, tarjeta)
	escala.Scale = 0.5
	TweenService:Create(escala, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	-- el nombre se revela letra por letra
	local nombre = Formulas.Mayus(especie.Nombre)
	local letras = {}
	for _, cp in utf8.codes(nombre) do
		table.insert(letras, utf8.char(cp))
	end
	local visible = {}
	for k, l in ipairs(letras) do
		visible[k] = (l == " ")
	end
	local function dibujar()
		local partes = {}
		for k, l in ipairs(letras) do
			table.insert(partes, visible[k] and l or "_")
		end
		tarjeta.Nombre.Text = table.concat(partes, " ")
	end
	dibujar()
	local orden = {}
	for k in ipairs(letras) do
		if not visible[k] then
			table.insert(orden, k)
		end
	end
	for k = #orden, 2, -1 do
		local j = math.random(1, k)
		orden[k], orden[j] = orden[j], orden[k]
	end
	task.spawn(function()
		task.wait(0.35)
		local pausa = math.clamp(1.6 / math.max(#orden, 1), 0.08, 0.22)
		for _, k in ipairs(orden) do
			if not vigente() then
				return
			end
			visible[k] = true
			dibujar()
			Sonidos.Tocar("Letra")
			task.wait(pausa)
		end
		if not vigente() then
			return
		end
		tarjeta.Nombre.Text = nombre
		tarjeta.Nombre.TextColor3 = rareza.Color
		tarjeta.Rareza.Visible = true
		tarjeta.Ingreso.Visible = true
		tarjeta.Extra.Visible = #extra > 0
		tarjeta.Nuevo.Visible = datos.Nuevo == true
		tarjeta.Seguir.Visible = true
		Sonidos.Tocar("Nuevo")
		if rareza.Orden >= 5 then
			Interfaz.Destello(rareza.Color)
		end
		task.wait(10)
		if vigente() then
			tarjeta.Visible = false
		end
	end)
end

local function construirTarjeta()
	tarjeta = crear("Frame", {
		Name = "Tarjeta", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(440, 300), BackgroundColor3 = C.Cuerpo, Visible = false, ZIndex = 30,
	}, gui)
	redondear(tarjeta, 20)
	crear("UIStroke", { Thickness = 5, Color = Color3.new(1, 1, 1) }, tarjeta)
	crear("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 160, 210)), Rotation = 90 }, tarjeta)
	local filas = {
		{ "UnoEn", 0.04, 0.12, Color3.fromRGB(255, 240, 150) },
		{ "Extra", 0.17, 0.11, Color3.fromRGB(255, 210, 90) },
		{ "Nombre", 0.3, 0.2, Color3.new(1, 1, 1) },
		{ "Rareza", 0.52, 0.11, Color3.new(1, 1, 1) },
		{ "Ingreso", 0.64, 0.14, Color3.fromRGB(130, 255, 130) },
	}
	for _, f in ipairs(filas) do
		texto({ Name = f[1], Position = UDim2.fromScale(0.05, f[2]), Size = UDim2.fromScale(0.9, f[3]), TextColor3 = f[4], ZIndex = 31 }, tarjeta)
	end
	local nuevo = crear("TextLabel", {
		Name = "Nuevo", Text = "¡NUEVO!", Font = FUENTE, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = C.Naranja,
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 12, 0.5, -10), Size = UDim2.fromOffset(110, 38), Rotation = 12, ZIndex = 33, Visible = false,
	}, tarjeta)
	redondear(nuevo, 10)
	borde(nuevo, 3)
	local seguir = Interfaz.Boton("Seguir", C.Azul, { Text = "TOCA PARA CONTINUAR", Position = UDim2.fromScale(0.15, 0.82), Size = UDim2.fromScale(0.7, 0.13), ZIndex = 31 }, tarjeta)
	seguir.Activated:Connect(function()
		tarjeta.Visible = false
	end)
end

-- ───────────────────────────── jabón desbloqueado y bienvenida

local function avisoJabon(nombre: string)
	local f = crear("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 70), Size = UDim2.fromOffset(300, 96), BackgroundColor3 = C.Cuerpo, ZIndex = 35 }, gui)
	redondear(f, 14)
	borde(f, 3, C.Oro)
	texto({ Text = "¡Nuevo jabón desbloqueado!", TextColor3 = C.Oro, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 24), ZIndex = 36 }, f)
	texto({ Text = "Ahora puedes comprar: " .. nombre, Position = UDim2.fromOffset(10, 32), Size = UDim2.new(1, -20, 0, 22), ZIndex = 36 }, f)
	local b = Interfaz.Boton("IrTienda", C.Verde, { Text = "TIENDA", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.fromOffset(120, 32), ZIndex = 36 }, f)
	b.Activated:Connect(function()
		Interfaz.Abrir("Tienda")
		f:Destroy()
	end)
	task.delay(7, function()
		if f.Parent then
			f:Destroy()
		end
	end)
end

local bienvenida: Frame
local function mostrarBienvenida()
	local cant = jugador:GetAttribute("OfflinePendiente") or 0
	if cant <= 0 then
		bienvenida.Visible = false
		return
	end
	local seg = jugador:GetAttribute("OfflineSegundos") or 0
	local horas, minutos = seg // 3600, (seg % 3600) // 60
	bienvenida.Cantidad.Text = "💵 " .. Formulas.Dinero(cant)
	bienvenida.Tiempo.Text = "Fuera durante " .. (horas > 0 and (horas .. " h ") or "") .. minutos .. " minutos"
	bienvenida.Visible = true
end

local function construirBienvenida()
	bienvenida = crear("Frame", { Name = "Bienvenida", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(420, 250), BackgroundColor3 = C.Cuerpo, Visible = false, ZIndex = 50 }, gui)
	redondear(bienvenida, 18)
	borde(bienvenida, 4)
	local cab = crear("Frame", { BackgroundColor3 = C.Cian, Size = UDim2.new(1, 0, 0, 50), ZIndex = 51 }, bienvenida)
	redondear(cab, 18)
	texto({ Text = "¡Bienvenido de nuevo!", Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 38), ZIndex = 52 }, cab)
	texto({ Text = "Mientras estuviste fuera, tus animales ganaron", Position = UDim2.fromOffset(16, 60), Size = UDim2.new(1, -32, 0, 24), ZIndex = 51 }, bienvenida)
	texto({ Name = "Cantidad", Text = "", TextColor3 = Color3.fromRGB(130, 255, 130), Position = UDim2.fromOffset(16, 88), Size = UDim2.new(1, -32, 0, 56), ZIndex = 51 }, bienvenida)
	texto({ Name = "Tiempo", Text = "", TextColor3 = Color3.fromRGB(190, 190, 220), Position = UDim2.fromOffset(16, 146), Size = UDim2.new(1, -32, 0, 22), ZIndex = 51 }, bienvenida)
	local hayX2 = Config.Productos.OfflineX2 ~= 0
	local rec = Interfaz.Boton("Reclamar", C.Verde, { Text = "RECLAMAR", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(hayX2 and 0.3 or 0.5, 0, 1, -14), Size = UDim2.fromOffset(170, 52), ZIndex = 51 }, bienvenida)
	rec.Activated:Connect(function()
		Remotes.Offline:FireServer("Reclamar")
		bienvenida.Visible = false
	end)
	if hayX2 then
		local x2 = Interfaz.Boton("X2", C.Naranja, { Text = "2X  (Robux)", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.72, 0, 1, -14), Size = UDim2.fromOffset(170, 52), ZIndex = 51 }, bienvenida)
		x2.Activated:Connect(function()
			Remotes.Offline:FireServer("X2")
		end)
	end
	jugador:GetAttributeChangedSignal("OfflinePendiente"):Connect(mostrarBienvenida)
	task.delay(1.5, mostrarBienvenida)
end

-- ───────────────────────────── HUD

local function contador(padre: Instance, orden: number, icono: string, color: Color3): TextLabel
	local f = crear("Frame", { Name = "Contador" .. orden, LayoutOrder = orden, BackgroundColor3 = Color3.fromRGB(28, 24, 48), BackgroundTransparency = 0.25, Size = UDim2.fromOffset(190, 34) }, padre)
	redondear(f, 10)
	borde(f, 2)
	texto({ Text = icono, Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(30, 30) }, f)
	return texto({ Name = "Valor", Text = "0", TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(38, 4), Size = UDim2.new(1, -44, 1, -8) }, f)
end

function Interfaz.Iniciar()
	gui = crear("ScreenGui", { Name = "BubblePanicUI", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, jugador:WaitForChild("PlayerGui"))
	Interfaz.Gui = gui

	avisos = crear("Frame", { Name = "Avisos", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.55, 0, 0, 160), ZIndex = 45 }, gui)
	crear("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center }, avisos)
	crear("UISizeConstraint", { MaxSize = Vector2.new(560, 160) }, avisos)

	-- izquierda, en 2 columnas: Jabones, Índice, Animales, Evento y Ajustes (las etiquetas de abajo
	-- miden 90 px: con 30 px entre columnas no se tocan y la primera no se sale de la pantalla)
	local izq = crear("Frame", { Name = "Izquierda", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.42, 0), Size = UDim2.fromOffset(160, 260) }, gui)
	crear("UIGridLayout", { CellSize = UDim2.fromOffset(64, 64), CellPadding = UDim2.fromOffset(30, 30), SortOrder = Enum.SortOrder.LayoutOrder }, izq)
	local bJabones = Interfaz.BotonIcono("Jabones", "🧼", "Jabones", C.Cian, izq)
	local bIndice = Interfaz.BotonIcono("Indice", "📘", "Índice", C.Azul, izq)
	local bAnimales = Interfaz.BotonIcono("Animales", "🐾", "Animales", C.Naranja, izq)
	bJabones.Activated:Connect(function()
		Interfaz.Abrir("Tienda", true)
	end)
	bIndice.Activated:Connect(function()
		Interfaz.Abrir("Indice", true)
	end)
	bAnimales.Activated:Connect(function()
		Interfaz.Abrir("Animales", true)
	end)

	-- Evento y Ajustes también a la izquierda (a la derecha los tapaba la lista de jugadores)
	local bEvento = Interfaz.BotonIcono("Evento", "🎁", "Evento", C.Rojo, izq)
	local bAjustes = Interfaz.BotonIcono("Ajustes", "⚙", "Ajustes", C.Gris, izq)
	-- orden fijo en la cuadrícula: Jabones, Índice / Animales, Evento / Ajustes
	for orden, boton in ipairs({ bJabones, bIndice, bAnimales, bEvento, bAjustes }) do
		boton.LayoutOrder = orden
	end
	bEvento.Activated:Connect(function()
		Interfaz.Abrir("Evento", true)
	end)
	bAjustes.Activated:Connect(function()
		Interfaz.Abrir("Ajustes", true)
	end)
	Interfaz.BotonEvento = bEvento

	-- abajo a la izquierda: tickets, Pulmones (con nivel) y dinero
	local abajo = crear("Frame", { Name = "Contadores", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -12), Size = UDim2.fromOffset(200, 120) }, gui)
	Interfaz.Contadores = abajo
	crear("UIListLayout", { Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }, abajo)
	local tickets = contador(abajo, 1, "🎟", Color3.fromRGB(255, 120, 120))
	local pulmones = contador(abajo, 2, "🫁", Color3.fromRGB(120, 200, 255))
	local dinero = contador(abajo, 3, "💵", Color3.fromRGB(130, 255, 130))

	-- en pantallas bajitas (celular acostado) los botones de la izquierda y los contadores se
	-- achican un poco para no encimarse
	local escalaIzq = crear("UIScale", {}, izq)
	local escalaAbajo = crear("UIScale", {}, abajo)
	local function ajustarEscala()
		local alto = gui.AbsoluteSize.Y
		if alto > 0 then
			local e = math.clamp((0.58 * alto - 20) / 250, 0.6, 1)
			escalaIzq.Scale = e
			escalaAbajo.Scale = e
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajustarEscala)
	ajustarEscala()

	-- abajo a la derecha: SOPLAR y RECOGER (encima del botón de saltar del celular)
	local recoger = Interfaz.Boton("Recoger", C.Azul, { Text = "RECOGER", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -238), Size = UDim2.fromOffset(170, 52) }, gui)
	recoger.Activated:Connect(function()
		Remotes.Recoger:FireServer()
	end)
	Interfaz.BotonSoplar = Interfaz.Boton("Soplar", C.Cian, { Text = "🫧 SOPLAR (E)", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -160), Size = UDim2.fromOffset(200, 72) }, gui)

	construirTarjeta()
	construirBienvenida()

	local function refrescar()
		local ingreso = jugador:GetAttribute("Ingreso") or 0
		dinero.Text = Formulas.Dinero(jugador:GetAttribute("Dinero") or 0) .. (ingreso > 0 and ("  +" .. Formulas.Corto(ingreso) .. "/s") or "")
		pulmones.Text = Formulas.Corto(jugador:GetAttribute("Pulmones") or 0) .. "  ·  Nv " .. tostring(jugador:GetAttribute("Nivel") or 1)
		tickets.Text = Formulas.Plural(jugador:GetAttribute("Tickets") or 0, "ticket")
		local pendiente = jugador:GetAttribute("Pendiente") or 0
		recoger.Text = pendiente > 0 and ("RECOGER " .. Formulas.Dinero(pendiente)) or "RECOGER"
		local enRecamara = jugador:GetAttribute("EnRecamara") == true
		Interfaz.BotonSoplar.Visible = Interfaz.BotonSoplar.Visible and not enRecamara
		recoger.Visible = not enRecamara
	end
	jugador.AttributeChanged:Connect(refrescar)
	refrescar()
	jugador:GetAttributeChangedSignal("EnRecamara"):Connect(function()
		Interfaz.BotonSoplar.Visible = not jugador:GetAttribute("EnRecamara")
	end)

	-- carteles del mapa que abren paneles (puesto de jabones, libro del Índice, duende)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local abre = prompt:GetAttribute("Abre")
		if type(abre) == "string" then
			Interfaz.Abrir(abre)
		end
	end)

	Remotes.Notificar.OnClientEvent:Connect(Interfaz.Avisar)
	Remotes.Revelar.OnClientEvent:Connect(cartaRevelar)
	Remotes.Recamara.OnClientEvent:Connect(function(evento, a, b)
		if evento == "Nivel" then
			Sonidos.Tocar("Nivel")
			Interfaz.Destello(Color3.fromRGB(200, 120, 255))
			Interfaz.Grande("¡SUBIR DE NIVEL!", "Nivel " .. a .. "  ·  Pulmones +" .. Formulas.Corto(b), Color3.fromRGB(255, 230, 90))
		elseif evento == "Jabon" then
			avisoJabon(a)
		elseif evento == "Calabaza" then
			Sonidos.Tocar("Nivel")
			Interfaz.Destello(Color3.fromRGB(255, 200, 120))
			Interfaz.Grande("¡CALABAZA DE " .. Formulas.Mayus(tostring(a)) .. "!", "🫁 +" .. Formulas.Corto(tonumber(b) or 0) .. " Pulmones por segundo", Color3.fromRGB(255, 160, 220))
		end
	end)
end

return Interfaz
