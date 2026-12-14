-- Paneles grandes: Jabones (cartas deslizables), Mis animales (corral + mochila), Índice,
-- Evento (duende Pompón y tiempos) y Ajustes. Todo pide acciones al servidor; aquí solo se muestra.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Interfaz = require(script.Parent.Interfaz)
local Retratos = require(script.Parent.Retratos)

local jugador = Players.LocalPlayer
local C = Interfaz.Colores
local crear, texto, redondear, borde = Interfaz.Crear, Interfaz.Texto, Interfaz.Redondear, Interfaz.Borde

local Paneles = {}
local inv = { Corral = {}, Mochila = {}, Indice = {}, Premios = {} }

local function limpiar(contenedor: Instance)
	for _, h in ipairs(contenedor:GetChildren()) do
		if h:IsA("GuiObject") then
			h:Destroy()
		end
	end
end

local function lista(padre: Instance, horizontal: boolean?): ScrollingFrame
	local s = crear("ScrollingFrame", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScrollBarThickness = 8, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = horizontal and Enum.AutomaticSize.X or Enum.AutomaticSize.Y,
		ScrollingDirection = horizontal and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y, ZIndex = 22,
	}, padre)
	crear("UIListLayout", {
		Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
	}, s)
	crear("UIPadding", { PaddingBottom = UDim.new(0, 6), PaddingRight = UDim.new(0, 10) }, s)
	return s
end

local function etiqueta(padre: Instance, txt: string, color: Color3, pos: UDim2, ancho: number)
	local e = crear("TextLabel", { Text = txt, Font = Interfaz.Fuente, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = color, Position = pos, Size = UDim2.fromOffset(ancho, 18), ZIndex = 25 }, padre)
	redondear(e, 6)
	crear("UIStroke", { Thickness = 1.5, Color = Interfaz.Oscuro }, e)
	return e
end

-- ───────────────────────────── confirmación

local confirmar: Frame
local alConfirmar: (() -> ())? = nil
local function preguntar(pregunta: string, fn: () -> ())
	confirmar.Pregunta.Text = pregunta
	alConfirmar = fn
	confirmar.Visible = true
end

local function construirConfirmar()
	confirmar = crear("Frame", { Name = "Confirmar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(340, 150), BackgroundColor3 = C.Cuerpo, Visible = false, ZIndex = 70 }, Interfaz.Gui)
	redondear(confirmar, 14)
	borde(confirmar, 4)
	texto({ Name = "Pregunta", Text = "", Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 60), ZIndex = 71 }, confirmar)
	local si = Interfaz.Boton("Si", C.Verde, { Text = "SÍ", Position = UDim2.new(0.1, 0, 1, -62), Size = UDim2.new(0.35, 0, 0, 48), ZIndex = 71 }, confirmar)
	local no = Interfaz.Boton("No", C.Rojo, { Text = "NO", Position = UDim2.new(0.55, 0, 1, -62), Size = UDim2.new(0.35, 0, 0, 48), ZIndex = 71 }, confirmar)
	si.Activated:Connect(function()
		confirmar.Visible = false
		if alConfirmar then
			alConfirmar()
		end
	end)
	no.Activated:Connect(function()
		confirmar.Visible = false
	end)
end

-- ───────────────────────────── jabones (tienda)

local tiendaLista: ScrollingFrame
local tiendaPanel: Frame

local function refrescarTienda()
	if not tiendaLista then
		return
	end
	local tienes = string.split(tostring(jugador:GetAttribute("JabonesTienes") or ""), ",")
	local equipado = jugador:GetAttribute("Jabon")
	local dinero = jugador:GetAttribute("Dinero") or 0
	local nivel = jugador:GetAttribute("Nivel") or 1
	for _, j in ipairs(Config.Jabones) do
		local carta = tiendaLista:FindFirstChild(j.Id)
		if carta then
			local b = carta.Accion :: TextButton
			if equipado == j.Id then
				b.Text = "EQUIPADO"
				b.BackgroundColor3 = C.Gris
			elseif table.find(tienes, j.Id) then
				b.Text = "EQUIPAR"
				b.BackgroundColor3 = C.Verde
			elseif nivel < j.Nivel then
				b.Text = "🔒 Nivel " .. j.Nivel
				b.BackgroundColor3 = C.Rojo
			else
				b.Text = Formulas.Dinero(j.Precio)
				b.BackgroundColor3 = dinero >= j.Precio and C.Naranja or C.Rojo
			end
		end
	end
end

local function construirTienda()
	local panel, cuerpo = Interfaz.Panel("Tienda", "🧼 Tienda de jabones", C.Cian, 0.78, 0.62)
	tiendaPanel = panel
	texto({ Text = "El jabón equipado sube la SUERTE (tamaños y mutaciones). Sube de nivel soplando tu Calabaza de Entrenamiento para desbloquear más.", TextColor3 = Color3.fromRGB(200, 200, 230), Size = UDim2.new(1, 0, 0, 22), ZIndex = 22 }, cuerpo)
	local zona = crear("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 1, -28), ZIndex = 22 }, cuerpo)
	tiendaLista = lista(zona, true)
	for orden, j in ipairs(Config.Jabones) do
		local rareza = Config.Rarezas[j.Rareza]
		local carta = crear("Frame", { Name = j.Id, LayoutOrder = orden, BackgroundColor3 = rareza.Color:Lerp(Color3.new(0, 0, 0), 0.35), Size = UDim2.new(0, 160, 1, -12), ZIndex = 23 }, tiendaLista)
		redondear(carta, 12)
		borde(carta, 3)
		crear("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)), Rotation = 90 }, carta)
		texto({ Text = j.Nombre, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 24), ZIndex = 24 }, carta)
		texto({ Text = rareza.Nombre, TextColor3 = rareza.Color, Position = UDim2.fromOffset(6, 30), Size = UDim2.new(1, -12, 0, 16), ZIndex = 24 }, carta)
		-- jabón 3D girando: usa el espacio que queda entre la rareza y la línea de suerte (en pantallas
		-- muy bajitas se achica, pero nunca tapa el texto ni el botón)
		local vp = crear("ViewportFrame", { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 48), Size = UDim2.new(1, -20, 1, -116), ZIndex = 24, Ambient = Color3.fromRGB(180, 180, 190), LightColor = Color3.new(1, 1, 1) }, carta)
		crear("UISizeConstraint", { MinSize = Vector2.new(0, 0) }, vp)
		local barra = crear("Part", { Anchored = true, Size = Vector3.new(3, 1.3, 2), Color = j.Color, Material = Enum.Material.SmoothPlastic }, vp)
		crear("Part", { Anchored = true, Size = Vector3.new(2.2, 0.2, 1.3), CFrame = CFrame.new(0, 0.7, 0), Color = j.Color:Lerp(Color3.new(1, 1, 1), 0.4), Material = Enum.Material.SmoothPlastic }, vp)
		for k = 1, 3 do
			crear("Part", { Anchored = true, Shape = Enum.PartType.Ball, Size = Vector3.one * (0.5 + k * 0.15), CFrame = CFrame.new(-1 + k * 0.7, 1.2 + k * 0.35, 0), Color = Color3.fromRGB(200, 240, 255), Transparency = 0.35, Material = Enum.Material.Glass }, vp)
		end
		local cam = crear("Camera", { FieldOfView = 40, CFrame = CFrame.lookAt(Vector3.new(3.5, 3, 4.5), Vector3.new(0, 0.6, 0)) }, vp)
		vp.CurrentCamera = cam
		barra:SetAttribute("Gira", true)
		-- suerte y nivel en UNA línea, pegada justo encima del botón (el botón ya no la tapa)
		texto({ Text = "🍀 Suerte x" .. j.Suerte .. " · Nivel " .. j.Nivel, TextColor3 = Color3.fromRGB(150, 255, 150), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -46), Size = UDim2.new(1, -12, 0, 20), ZIndex = 24 }, carta)
		local b = Interfaz.Boton("Accion", C.Naranja, { Text = "", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -16, 0, 34), ZIndex = 24 }, carta)
		b.Activated:Connect(function()
			local tienes = string.split(tostring(jugador:GetAttribute("JabonesTienes") or ""), ",")
			Remotes.Tienda:FireServer(table.find(tienes, j.Id) and "Equipar" or "Comprar", j.Id)
		end)
	end
	-- los jabones giran mientras la tienda está abierta
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		if tiendaPanel.Visible then
			t += dt
			for _, carta in ipairs(tiendaLista:GetChildren()) do
				local vp = carta:FindFirstChildOfClass("ViewportFrame")
				local cam = vp and vp.CurrentCamera
				if cam then
					cam.CFrame = CFrame.lookAt(Vector3.new(math.sin(t) * 5.5, 3, math.cos(t) * 5.5), Vector3.new(0, 0.6, 0))
				end
			end
		end
	end)
	Interfaz.AlAbrir("Tienda", refrescarTienda)
	refrescarTienda()
end

-- ───────────────────────────── mis animales

local animCuerpo: Frame
local animLista: ScrollingFrame
local animTitulo: TextLabel
local botonAmpliar: TextButton

local function filaAnimal(a, orden: number, enCorral: boolean)
	local especie = Config.Animales[a.Especie]
	if not especie then
		return
	end
	local rareza = Config.Rarezas[especie.Rareza]
	local tam = Formulas.PorId(Config.Tamanos, a.Tamano)
	local mut = Formulas.PorId(Config.Mutaciones, a.Mutacion)
	local f = crear("Frame", { LayoutOrder = orden, BackgroundColor3 = Color3.fromRGB(55, 50, 88), Size = UDim2.new(1, -4, 0, 74), ZIndex = 23 }, animLista)
	redondear(f, 10)
	borde(f, 2, rareza.Color)
	local marco = crear("Frame", { BackgroundColor3 = rareza.Color:Lerp(Color3.new(0, 0, 0), 0.55), Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(62, 62), ZIndex = 24 }, f)
	redondear(marco, 8)
	Retratos.Poner(marco, a.Especie)
	local x = 76
	etiqueta(f, Formulas.Mayus(rareza.Nombre), rareza.Color, UDim2.fromOffset(x, 6), 82)
	local ex = x + 86
	if tam and tam.Nombre ~= "" then
		etiqueta(f, tam.Nombre, C.Azul, UDim2.fromOffset(ex, 6), 66)
		ex += 70
	end
	if mut and mut.Nombre ~= "" then
		etiqueta(f, mut.Nombre, mut.Color or C.Oro, UDim2.fromOffset(ex, 6), 86)
	end
	texto({ Text = especie.Nombre, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(x, 26), Size = UDim2.new(1, -x - 200, 0, 24), ZIndex = 24 }, f)
	texto({ Text = "+" .. Formulas.Dinero(a.Ingreso) .. "/s", TextColor3 = Color3.fromRGB(130, 255, 130), TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(x, 50), Size = UDim2.new(1, -x - 200, 0, 18), ZIndex = 24 }, f)
	local accion = Interfaz.Boton("Accion", enCorral and C.Azul or C.Verde, { Text = enCorral and "GUARDAR" or "COLOCAR", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -100, 0, 16), Size = UDim2.fromOffset(92, 40), ZIndex = 24 }, f)
	accion.Activated:Connect(function()
		Remotes.Animales:FireServer(enCorral and "Guardar" or "Colocar", a.Id)
	end)
	local vender = Interfaz.Boton("Vender", C.Rojo, { Text = "VENDER", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 16), Size = UDim2.fromOffset(88, 40), ZIndex = 24 }, f)
	vender.Activated:Connect(function()
		preguntar("¿Vender " .. especie.Nombre .. " por " .. Formulas.Dinero(Formulas.PrecioVenta(a.Ingreso)) .. "?", function()
			Remotes.Animales:FireServer("Vender", a.Id)
		end)
	end)
end

local function seccion(txt: string, orden: number)
	texto({ Text = txt, LayoutOrder = orden, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.Oro, Size = UDim2.new(1, 0, 0, 24), ZIndex = 23 }, animLista)
end

local function refrescarAnimales()
	if not animLista or not (animCuerpo.Parent :: Frame).Visible then
		return
	end
	limpiar(animLista)
	local espacios = jugador:GetAttribute("Espacios") or Config.Corral.EspaciosIniciales
	animTitulo.Text = "🐾 Mis animales  " .. #inv.Corral .. "/" .. espacios
	local orden = 0
	local function sig()
		orden += 1
		return orden
	end
	seccion("EN TU CORRAL " .. #inv.Corral .. "/" .. espacios, sig())
	local corral = table.clone(inv.Corral)
	table.sort(corral, function(x, y)
		return x.Ingreso > y.Ingreso
	end)
	for _, a in ipairs(corral) do
		filaAnimal(a, sig(), true)
	end
	seccion("MOCHILA " .. #inv.Mochila .. "/" .. Config.Mochila.Max, sig())
	local mochila = table.clone(inv.Mochila)
	table.sort(mochila, function(x, y)
		return x.Ingreso > y.Ingreso
	end)
	for _, a in ipairs(mochila) do
		filaAnimal(a, sig(), false)
	end
	if #inv.Corral + #inv.Mochila == 0 then
		texto({ Text = "Todavía no tienes animales. ¡Sopla una burbuja hacia uno!", LayoutOrder = sig(), Size = UDim2.new(1, 0, 0, 30), ZIndex = 23 }, animLista)
	end
	if espacios >= Config.Corral.EspaciosMax then
		botonAmpliar.Text = "🐾 " .. espacios .. " (MÁXIMO)"
		botonAmpliar.BackgroundColor3 = C.Gris
	else
		local precio = Formulas.PrecioAmpliar(espacios)
		botonAmpliar.Text = "🐾 " .. espacios .. " > " .. (espacios + Config.Corral.AmpliarDe) .. "  " .. Formulas.Dinero(precio)
		botonAmpliar.BackgroundColor3 = (jugador:GetAttribute("Dinero") or 0) >= precio and C.Verde or C.Rojo
	end
end

local function construirAnimales()
	local panel, cuerpo = Interfaz.Panel("Animales", "🐾 Mis animales", C.Naranja, 0.7, 0.74)
	animCuerpo = cuerpo
	animTitulo = panel.Cabecera.Titulo
	local zona = crear("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -58), ZIndex = 22 }, cuerpo)
	animLista = lista(zona)
	local mejor = Interfaz.Boton("Mejor", C.Naranja, { Text = "⭐ EQUIPAR LO MEJOR", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(0.55, -6, 0, 50), ZIndex = 22 }, cuerpo)
	mejor.Activated:Connect(function()
		Remotes.Animales:FireServer("Mejor")
	end)
	botonAmpliar = Interfaz.Boton("Ampliar", C.Verde, { Text = "", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.new(0.45, -6, 0, 50), ZIndex = 22 }, cuerpo)
	botonAmpliar.Activated:Connect(function()
		Remotes.Animales:FireServer("Ampliar")
	end)
	Interfaz.AlAbrir("Animales", function()
		task.defer(refrescarAnimales)
	end)
end

-- ───────────────────────────── índice

local indiceLista: ScrollingFrame
local indicePanel: Frame
local function refrescarIndice()
	if not indiceLista or not indicePanel.Visible then
		return
	end
	limpiar(indiceLista)
	local total, tienes = 0, 0
	for zOrden, zona in ipairs(Config.Zonas) do
		local cuantos = 0
		for _, par in ipairs(zona.Animales) do
			if (inv.Indice[par[1]] or 0) > 0 then
				cuantos += 1
			end
		end
		total += #zona.Animales
		tienes += cuantos
		local cab = crear("Frame", { LayoutOrder = zOrden * 2 - 1, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), ZIndex = 23 }, indiceLista)
		texto({ Text = zona.Icono .. " " .. zona.Nombre .. "  " .. cuantos .. "/" .. #zona.Animales, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = zona.Color:Lerp(Color3.new(1, 1, 1), 0.3), Size = UDim2.new(1, -200, 1, -8), Position = UDim2.fromOffset(0, 4), ZIndex = 24 }, cab)
		local completa = cuantos == #zona.Animales
		if inv.Premios[zona.Id] then
			etiqueta(cab, "✔ +" .. math.floor(Config.Indice.SuertePorZona * 100) .. "% SUERTE", C.Verde, UDim2.new(1, -190, 0, 10), 180)
		elseif completa then
			local b = Interfaz.Boton("Reclamar", C.Verde, { Text = "RECLAMAR", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 2), Size = UDim2.fromOffset(150, 36), ZIndex = 24 }, cab)
			b.Activated:Connect(function()
				Remotes.Indice:FireServer("Reclamar", zona.Id)
			end)
		else
			etiqueta(cab, "Premio: +" .. math.floor(Config.Indice.SuertePorZona * 100) .. "% suerte", C.Gris, UDim2.new(1, -190, 0, 10), 180)
		end
		local grilla = crear("Frame", { LayoutOrder = zOrden * 2, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 120), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 23 }, indiceLista)
		crear("UIGridLayout", { CellSize = UDim2.fromOffset(104, 116), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grilla)
		local orden = table.clone(zona.Animales)
		table.sort(orden, function(a, b)
			return a[2] > b[2]
		end)
		for k, par in ipairs(orden) do
			local especie = Config.Animales[par[1]]
			local rareza = Config.Rarezas[especie.Rareza]
			local visto = (inv.Indice[par[1]] or 0) > 0
			local celda = crear("Frame", { LayoutOrder = k, BackgroundColor3 = rareza.Color:Lerp(Color3.new(0, 0, 0), 0.6), ZIndex = 24 }, grilla)
			redondear(celda, 10)
			borde(celda, 2, rareza.Color)
			local marco = crear("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 76), ZIndex = 24 }, celda)
			Retratos.Poner(marco, par[1], not visto)
			texto({ Text = visto and especie.Nombre or "???", Position = UDim2.fromOffset(4, 80), Size = UDim2.new(1, -8, 0, 18), ZIndex = 25 }, celda)
			texto({ Text = rareza.Nombre, TextColor3 = rareza.Color, Position = UDim2.fromOffset(4, 98), Size = UDim2.new(1, -8, 0, 14), ZIndex = 25 }, celda)
		end
	end
	indicePanel.Cabecera.Titulo.Text = "📘 Índice  " .. tienes .. "/" .. total
end

local function construirIndice()
	local panel, cuerpo = Interfaz.Panel("Indice", "📘 Índice", C.Azul, 0.74, 0.76)
	indicePanel = panel
	indiceLista = lista(cuerpo)
	Interfaz.AlAbrir("Indice", function()
		task.defer(refrescarIndice)
	end)
end

-- ───────────────────────────── evento

local eventoTextos: { TextLabel } = {}
local function reloj(seg: number): string
	seg = math.max(0, math.floor(seg))
	return string.format("%d:%02d", seg // 60, seg % 60)
end

local function lineasEvento(): { string }
	local n = Workspace:GetServerTimeNow()
	local function a(nombre)
		return ReplicatedStorage:GetAttribute(nombre) or 0
	end
	local vh, ah = a("VientoHasta"), a("ArcoirisHasta")
	return {
		vh > n and ("🌬 Viento a favor: ¡ACTIVO! (" .. reloj(vh - n) .. ") burbujas +30% más lejos") or ("🌬 Viento a favor en " .. reloj(a("VientoProximo") - n)),
		ah > n and ("🌈 Hora Arcoíris: ¡ACTIVA! (" .. reloj(ah - n) .. ") x2 suerte") or ("🌈 Hora Arcoíris en " .. reloj(a("ArcoirisProximo") - n)),
		"⭐ Animal Estrella en " .. reloj(a("EstrellaProximo") - n),
		"🎁 PRÓXIMO REPARTO " .. reloj(a("RegalosProximo") - n) .. "  ·  tienes " .. Formulas.Plural(jugador:GetAttribute("Tickets") or 0, "ticket"),
	}
end

local function construirEvento()
	local panel, cuerpo = Interfaz.Panel("Evento", "🎄 Evento de invierno", C.Rojo, 0.6, 0.6)
	local globo = crear("Frame", { BackgroundColor3 = Color3.fromRGB(255, 250, 235), Size = UDim2.new(1, 0, 0, 74), ZIndex = 22 }, cuerpo)
	redondear(globo, 12)
	borde(globo, 3)
	local dialogo = crear("TextLabel", {
		Text = "Duende Pompón: «¡Hola! Cada animal que atrapas te da un TICKET 🎟. En cada reparto, cada ticket se convierte en dinero. ¡Nadie pierde!»",
		Font = Interfaz.Fuente, TextScaled = true, TextWrapped = true, TextColor3 = Interfaz.Oscuro, BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 1, -12), ZIndex = 23,
	}, globo)
	dialogo.TextXAlignment = Enum.TextXAlignment.Left
	for k = 1, 4 do
		local t = texto({ Text = "", TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 4, 0, 84 + (k - 1) * 40), Size = UDim2.new(1, -8, 0, 32), ZIndex = 22 }, cuerpo)
		table.insert(eventoTextos, t)
	end
	task.spawn(function()
		while true do
			local l = lineasEvento()
			if panel.Visible then
				for k, t in ipairs(eventoTextos) do
					t.Text = l[k] or ""
				end
			end
			local n = Workspace:GetServerTimeNow()
			local activo = (ReplicatedStorage:GetAttribute("VientoHasta") or 0) > n or (ReplicatedStorage:GetAttribute("ArcoirisHasta") or 0) > n
			if Interfaz.BotonEvento then
				Interfaz.BotonEvento.Badge.Visible = activo
			end
			task.wait(1)
		end
	end)
end

-- ───────────────────────────── ajustes

local function construirAjustes()
	local _, cuerpo = Interfaz.Panel("Ajustes", "⚙ Ajustes", C.Gris, 0.42, 0.42)
	local function interruptor(nombre: string, atributo: string, clave: string, y: number)
		texto({ Text = nombre, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(4, y), Size = UDim2.new(0.55, 0, 0, 40), ZIndex = 22 }, cuerpo)
		local b = Interfaz.Boton(clave, C.Verde, { Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, y), Size = UDim2.fromOffset(120, 44), ZIndex = 22 }, cuerpo)
		local function pintar()
			local on = jugador:GetAttribute(atributo) ~= false
			b.Text = on and "SÍ" or "NO"
			b.BackgroundColor3 = on and C.Verde or C.Rojo
		end
		b.Activated:Connect(function()
			Remotes.Ajustes:FireServer(clave, jugador:GetAttribute(atributo) == false)
		end)
		jugador:GetAttributeChangedSignal(atributo):Connect(pintar)
		pintar()
	end
	interruptor("🎵 Música", "Musica", "Musica", 8)
	interruptor("🔊 Efectos de sonido", "EfectosSonido", "Efectos", 64)
end

function Paneles.Iniciar()
	construirConfirmar()
	construirTienda()
	construirAnimales()
	construirIndice()
	construirEvento()
	construirAjustes()
	Remotes.Inventario.OnClientEvent:Connect(function(datos)
		inv = datos
		refrescarAnimales()
		refrescarIndice()
	end)
	jugador.AttributeChanged:Connect(function(nombre)
		if nombre == "Dinero" or nombre == "Nivel" or nombre == "Jabon" or nombre == "JabonesTienes" then
			refrescarTienda()
		end
		if nombre == "Espacios" then
			refrescarAnimales()
		end
	end)
	Remotes.Animales:FireServer("Pedir")
end

return Paneles
