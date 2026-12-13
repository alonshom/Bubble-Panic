-- Interfaz del prototipo: barra superior, botones, avisos, tienda de jabones y tarjeta "1 en X".
-- (Etapa 9: kit de UI definitivo)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local jugador = Players.LocalPlayer
local Interfaz = {}

local FUENTE = Enum.Font.FredokaOne
local OSCURO = Color3.fromRGB(35, 30, 60)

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

local function borde(obj: Instance, grosor: number)
	crear("UIStroke", { Thickness = grosor, Color = OSCURO, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, obj)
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
	redondear(b, 14)
	borde(b, 3)
	crear("UIStroke", { Thickness = 2, Color = OSCURO, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, b)
	crear("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
	return b
end

Interfaz.Crear = crear
Interfaz.Texto = texto
Interfaz.Redondear = redondear
Interfaz.Borde = borde

local gui: ScreenGui
local aviso: TextLabel
local tarjeta: Frame
local avisoN = 0

function Interfaz.Avisar(mensaje: string)
	if mensaje == "" then
		return
	end
	avisoN += 1
	local n = avisoN
	aviso.Text = mensaje
	aviso.TextTransparency = 0
	-- si está la tarjeta "1 en X", el aviso va debajo de ella para no taparla
	if tarjeta and tarjeta.Visible then
		aviso.Position = UDim2.new(0.5, 0, 0.45, 155)
	else
		aviso.Position = UDim2.fromScale(0.5, 0.13)
	end
	aviso.Visible = true
	task.delay(2.6, function()
		if n == avisoN then
			aviso.Visible = false
		end
	end)
end

-- Tarjeta "1 en X"
function Interfaz.Revelar(datos)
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
	tarjeta.UnoEn.Text = "[" .. datos.UnoEn .. "]"
	tarjeta.Extra.Text = table.concat(extra, " · ")
	tarjeta.Extra.Visible = #extra > 0
	tarjeta.Nombre.Text = especie.Nombre
	tarjeta.Nombre.TextColor3 = rareza.Color
	tarjeta.Rareza.Text = rareza.Nombre
	tarjeta.Rareza.TextColor3 = rareza.Color
	tarjeta.Ingreso.Text = "+" .. Formulas.Dinero(datos.Ingreso) .. "/s"
	tarjeta.UIStroke.Color = rareza.Color
	tarjeta.Visible = true
	tarjeta.Size = UDim2.fromOffset(200, 140)
	TweenService:Create(tarjeta, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(420, 290) }):Play()
	local esta = {}
	tarjeta:SetAttribute("Token", tostring(esta))
	task.delay(12, function()
		if tarjeta:GetAttribute("Token") == tostring(esta) then
			tarjeta.Visible = false
		end
	end)
end

local function construirTarjeta()
	tarjeta = crear("Frame", {
		Name = "Tarjeta",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(420, 290),
		BackgroundColor3 = Color3.fromRGB(45, 40, 80),
		Visible = false,
		ZIndex = 10,
	}, gui)
	redondear(tarjeta, 20)
	crear("UIStroke", { Thickness = 5, Color = Color3.new(1, 1, 1) }, tarjeta)
	crear("UISizeConstraint", { MaxSize = Vector2.new(420, 290) }, tarjeta)
	local filas = {
		{ "UnoEn", 0.04, 0.16, Color3.fromRGB(255, 240, 150) },
		{ "Extra", 0.21, 0.12, Color3.fromRGB(255, 210, 90) },
		{ "Nombre", 0.34, 0.2, Color3.new(1, 1, 1) },
		{ "Rareza", 0.55, 0.11, Color3.new(1, 1, 1) },
		{ "Ingreso", 0.67, 0.13, Color3.fromRGB(130, 255, 130) },
	}
	for _, f in ipairs(filas) do
		texto({ Name = f[1], Position = UDim2.fromScale(0.05, f[2]), Size = UDim2.fromScale(0.9, f[3]), TextColor3 = f[4], ZIndex = 11 }, tarjeta)
	end
	local seguir = Interfaz.Boton("Seguir", Color3.fromRGB(90, 200, 255), {
		Text = "TOCA PARA CONTINUAR",
		Position = UDim2.fromScale(0.15, 0.83),
		Size = UDim2.fromScale(0.7, 0.13),
		ZIndex = 11,
	}, tarjeta)
	seguir.Activated:Connect(function()
		tarjeta.Visible = false
	end)
end

-- Tienda de jabones
local tienda: Frame
local function refrescarTienda()
	local tienes = string.split(tostring(jugador:GetAttribute("JabonesTienes") or ""), ",")
	local equipado = jugador:GetAttribute("Jabon")
	for _, j in ipairs(Config.Jabones) do
		local fila = tienda.Lista:FindFirstChild(j.Id)
		if fila then
			local b = fila.Accion :: TextButton
			if equipado == j.Id then
				b.Text = "EQUIPADO"
				b.BackgroundColor3 = Color3.fromRGB(120, 120, 140)
			elseif table.find(tienes, j.Id) then
				b.Text = "EQUIPAR"
				b.BackgroundColor3 = Color3.fromRGB(90, 200, 255)
			else
				b.Text = Formulas.Dinero(j.Precio)
				b.BackgroundColor3 = Color3.fromRGB(90, 210, 110)
			end
		end
	end
end

local function construirTienda()
	tienda = crear("Frame", {
		Name = "Tienda",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.5, 0.55),
		BackgroundColor3 = Color3.fromRGB(60, 55, 100),
		Visible = false,
		ZIndex = 5,
	}, gui)
	redondear(tienda, 18)
	borde(tienda, 4)
	crear("UISizeConstraint", { MinSize = Vector2.new(320, 260), MaxSize = Vector2.new(560, 420) }, tienda)
	texto({ Text = "🧼 JABONES", Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.7, 0.13), ZIndex = 6 }, tienda)
	local cerrar = Interfaz.Boton("Cerrar", Color3.fromRGB(240, 80, 80), { Text = "X", Position = UDim2.fromScale(0.85, 0.03), Size = UDim2.fromScale(0.11, 0.13), ZIndex = 6 }, tienda)
	cerrar.Activated:Connect(function()
		tienda.Visible = false
	end)
	local lista = crear("Frame", { Name = "Lista", BackgroundTransparency = 1, Position = UDim2.fromScale(0.05, 0.2), Size = UDim2.fromScale(0.9, 0.76), ZIndex = 6 }, tienda)
	crear("UIListLayout", { Padding = UDim.new(0.03, 0), SortOrder = Enum.SortOrder.LayoutOrder }, lista)
	for orden, j in ipairs(Config.Jabones) do
		local fila = crear("Frame", { Name = j.Id, LayoutOrder = orden, BackgroundColor3 = Color3.fromRGB(80, 75, 130), Size = UDim2.fromScale(1, 0.3), ZIndex = 6 }, lista)
		redondear(fila, 12)
		texto({ Text = j.Nombre, Position = UDim2.fromScale(0.03, 0.08), Size = UDim2.fromScale(0.6, 0.5), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7 }, fila)
		texto({ Text = "Suerte x" .. j.Suerte .. " (tamaños y mutaciones)", Position = UDim2.fromScale(0.03, 0.58), Size = UDim2.fromScale(0.6, 0.32), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 230, 150), ZIndex = 7 }, fila)
		local b = Interfaz.Boton("Accion", Color3.fromRGB(90, 210, 110), { Text = "", Position = UDim2.fromScale(0.66, 0.15), Size = UDim2.fromScale(0.31, 0.7), ZIndex = 7 }, fila)
		b.Activated:Connect(function()
			local tienes = string.split(tostring(jugador:GetAttribute("JabonesTienes") or ""), ",")
			Remotes.Tienda:FireServer(table.find(tienes, j.Id) and "Equipar" or "Comprar", j.Id)
		end)
	end
	refrescarTienda()
end

function Interfaz.Iniciar()
	gui = crear("ScreenGui", { Name = "BubblePanicUI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, jugador:WaitForChild("PlayerGui"))
	Interfaz.Gui = gui

	-- barra superior
	local barra = crear("Frame", { Name = "Barra", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.62, 0, 0, 46), BackgroundColor3 = Color3.fromRGB(45, 40, 80), BackgroundTransparency = 0.15 }, gui)
	redondear(barra, 14)
	borde(barra, 3)
	local dinero = texto({ Name = "Dinero", Position = UDim2.fromScale(0.02, 0.1), Size = UDim2.fromScale(0.3, 0.8), TextColor3 = Color3.fromRGB(255, 225, 90) }, barra)
	local pulmones = texto({ Name = "Pulmones", Position = UDim2.fromScale(0.34, 0.1), Size = UDim2.fromScale(0.36, 0.8), TextColor3 = Color3.fromRGB(150, 220, 255) }, barra)
	local mochila = texto({ Name = "Mochila", Position = UDim2.fromScale(0.72, 0.1), Size = UDim2.fromScale(0.26, 0.8) }, barra)

	aviso = texto({ Name = "Aviso", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.13), Size = UDim2.new(0.7, 0, 0, 40), Visible = false, ZIndex = 20 }, gui)

	-- botones
	local recoger = Interfaz.Boton("Recoger", Color3.fromRGB(90, 210, 110), { Text = "RECOGER", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -112), Size = UDim2.fromOffset(170, 56) }, gui)
	recoger.Activated:Connect(function()
		Remotes.Recoger:FireServer()
	end)
	local botonTienda = Interfaz.Boton("BotonTienda", Color3.fromRGB(255, 160, 60), { Text = "🧼 JABONES", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -112), Size = UDim2.fromOffset(170, 56) }, gui)
	botonTienda.Activated:Connect(function()
		tienda.Visible = not tienda.Visible
	end)
	Interfaz.BotonSoplar = Interfaz.Boton("Soplar", Color3.fromRGB(80, 180, 255), { Text = "SOPLAR (E)", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -24), Size = UDim2.fromOffset(200, 80) }, gui)

	construirTienda()
	construirTarjeta()

	local function refrescar()
		dinero.Text = "💰 " .. Formulas.Dinero(jugador:GetAttribute("Dinero") or 0)
		local p = jugador:GetAttribute("Pulmones") or 0
		pulmones.Text = "🫁 Pulmones " .. Formulas.Corto(p) .. " · alcance " .. math.floor(jugador:GetAttribute("DistMax") or 0)
		mochila.Text = "🎒 " .. tostring(jugador:GetAttribute("Mochila") or 0)
		local pendiente = jugador:GetAttribute("Pendiente") or 0
		recoger.Text = pendiente > 0 and ("RECOGER " .. Formulas.Dinero(pendiente)) or "RECOGER"
		refrescarTienda()
	end
	jugador.AttributeChanged:Connect(refrescar)
	refrescar()

	Remotes.Notificar.OnClientEvent:Connect(Interfaz.Avisar)
	Remotes.Revelar.OnClientEvent:Connect(Interfaz.Revelar)
end

return Interfaz
