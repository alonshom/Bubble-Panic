-- Efectos: la burbuja CRECE en el pompero (más grande con más fuerza), vuela en arco SUBIENDO DE COLOR
-- (blanco, verde, azul, morado, dorado, arcoíris; lo sorteó el servidor, ver Config.Burbuja), sus saltos
-- de variante (gigante, de oro) y el ¡PLOP! al tocar el piso (aro, gotitas, letras y pedacitos del piso
-- de esa zona). Para TU burbuja: la cámara enfoca la cabeza del avatar mientras la burbuja crece, después
-- se va a donde va a caer (la ves llegar y explotar), con rayitas de velocidad y un cartel (zona y suerte).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Formulas = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Formulas"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Interfaz = require(script.Parent.Interfaz)
local Sonidos = require(script.Parent.Sonidos)
local Pompero = require(script.Parent.Pompero)

local jugador = Players.LocalPlayer
local Efectos = {}
Efectos.SuerteExtra = 1 -- la pone Soplar.lua al terminar el soplido (jabón x índice x eventos x perfecto)
Efectos.UltimaRevelacion = 0 -- os.clock() de la última tarjeta (Revelacion.lua): así el vuelo no le quita la cámara

local cartel: Frame? = nil
local function cartelZona(): Frame
	if cartel and cartel.Parent then
		return cartel
	end
	local f = Interfaz.Crear("Frame", { Name = "CartelZona", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52), Size = UDim2.fromOffset(260, 74), BackgroundColor3 = Color3.fromRGB(60, 150, 255), Visible = false, ZIndex = 12 }, Interfaz.Gui)
	Interfaz.Redondear(f, 14)
	Interfaz.Borde(f, 3)
	Interfaz.Texto({ Name = "Suerte", Text = "", TextColor3 = Color3.fromRGB(255, 240, 120), Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 0, 40), ZIndex = 13 }, f)
	Interfaz.Texto({ Name = "Zona", Text = "", Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -16, 0, 24), ZIndex = 13 }, f)
	cartel = f
	return f
end

local function bola(tam: number, color: Color3, transparencia: number): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * tam
	p.Color = color
	p.Material = Enum.Material.Glass
	p.Transparency = transparencia
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local B = Config.Burbuja

-- Destello de un salto de color: un anillo del color nuevo que crece y se apaga.
local function destello(pos: Vector3, color: Color3, tam: number)
	local anillo = bola(tam, color, 0.35)
	anillo.Material = Enum.Material.Neon
	anillo.CFrame = CFrame.new(pos)
	anillo.Parent = Workspace
	TweenService:Create(anillo, TweenInfo.new(0.3), { Size = Vector3.one * tam * 2.4, Transparency = 1 }):Play()
	Debris:AddItem(anillo, 0.35)
end

-- Rayitas de velocidad en la pantalla mientras vuela TU burbuja (como en el video de ejemplo).
local function rayita()
	local gui = Interfaz.Gui
	local lado = math.random() < 0.5 and -1 or 1
	local y = math.random()
	local f = Interfaz.Crear("Frame", {
		Name = "Rayita",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5 + lado * (0.3 + math.random() * 0.15), y),
		Size = UDim2.fromScale(0.07 + math.random() * 0.06, 0.004),
		Rotation = lado * (y - 0.5) * 50,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, gui)
	TweenService:Create(f, TweenInfo.new(0.28, Enum.EasingStyle.Linear), {
		Position = UDim2.fromScale(0.5 + lado * 0.62, y + (y - 0.5) * 0.25),
		BackgroundTransparency = 1,
	}):Play()
	Debris:AddItem(f, 0.3)
end

-- Cámara mientras TU burbuja crece en el pompero: de cerca, enfocando la cabeza del avatar (desde
-- adelante a su derecha) y alejándose un poco a medida que la burbuja crece.
local function camaraInflar(camara: Camera, centro: Vector3, r: number, dt: number)
	local personaje = jugador.Character
	local cabeza = personaje and personaje:FindFirstChild("Head") :: BasePart?
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (cabeza and raiz) then
		return
	end
	camara.CameraType = Enum.CameraType.Scriptable
	local adelante = raiz.CFrame.LookVector * Vector3.new(1, 0, 1)
	adelante = adelante.Magnitude > 0.1 and adelante.Unit or Vector3.zAxis
	local derecha = raiz.CFrame.RightVector
	local dir = (adelante * 0.64 + derecha * 0.77).Unit
	local pos = cabeza.Position + dir * (4 + r * 1.1) + Vector3.new(0, 0.4 + r * 0.25, 0)
	local borde = Config.Mapa.CampoX - 1
	pos = Vector3.new(math.clamp(pos.X, -borde, borde), pos.Y, pos.Z)
	local k = math.clamp(dt * 8, 0, 1)
	camara.CFrame = camara.CFrame:Lerp(CFrame.lookAt(pos, cabeza.Position:Lerp(centro, 0.5)), k)
	camara.FieldOfView += (Config.Soplido.FOVInflar - camara.FieldOfView) * k
end

-- La burbuja: primero CRECE en el aro del pompero (inflar segundos, hasta `tamano` según la fuerza
-- del soplido) y después vuela en arco hasta tocar el piso, subiendo de color (Config.Burbuja).
local function vuelo(origen: Vector3, destino: Vector3, duracion: number, userId: number?, escalones: { string }?, variantes: { string }?, tamanoFinal: number?, inflar: number?)
	escalones = (type(escalones) == "table" and #escalones > 0) and escalones or { "Comun" }
	variantes = type(variantes) == "table" and variantes or {}
	local tamano = tonumber(tamanoFinal) or 3
	local tInflar = math.max(0, tonumber(inflar) or 0)
	local dueno = userId and Players:GetPlayerByUserId(userId)
	local burbuja = bola(0.3, B.Colores.Comun, 0.3)
	burbuja.Parent = Workspace
	local luz = Instance.new("PointLight")
	luz.Range = 12
	luz.Brightness = 1.5
	luz.Color = B.Colores.Comun
	luz.Parent = burbuja
	-- nombre del color arriba de la burbuja ("Verde", "Azul"...)
	local letrero = Instance.new("BillboardGui")
	letrero.Size = UDim2.fromOffset(170, 44)
	letrero.StudsOffset = Vector3.new(0, 1 + tamano * 0.6, 0)
	letrero.AlwaysOnTop = true
	letrero.MaxDistance = 160
	letrero.Enabled = false
	letrero.Parent = burbuja
	local texto = Instance.new("TextLabel")
	texto.Size = UDim2.fromScale(1, 1)
	texto.BackgroundTransparency = 1
	texto.Font = Enum.Font.FredokaOne
	texto.TextScaled = true
	texto.TextStrokeTransparency = 0
	texto.Parent = letrero

	-- los saltos se reparten en el vuelo: primero los colores, al final las variantes
	local saltos = {}
	for k = 2, #escalones do
		table.insert(saltos, { Rareza = escalones[k] })
	end
	for _, id in ipairs(variantes) do
		table.insert(saltos, { Variante = Formulas.PorId(B.Variantes, id) })
	end
	for k, salto in ipairs(saltos) do
		salto.T = duracion * (0.15 + 0.7 * k / #saltos)
	end
	local rareza = "Comun"
	local tamBase = tamano
	local brillo: Sparkles? = nil

	-- el vuelo termina con la burbuja apoyada en el piso
	local llegada = destino + Vector3.new(0, tamano / 2, 0)
	local salida = origen
	local mia = userId == jugador.UserId
	local camara = Workspace.CurrentCamera
	local c = mia and cartelZona() or nil
	local suerteMostrada = 0
	local altura = 0
	local t = -tInflar -- negativo mientras crece en el pompero
	local siguiente = 1
	local proximaRayita = 0
	local despego = false
	local conexion
	conexion = RunService.RenderStepped:Connect(function(dt)
		t += dt
		if t < 0 then
			-- creciendo en el aro del pompero (se bambolea un poquito)
			local k = 1 - (-t / math.max(tInflar, 0.01))
			local r = 0.3 + (tamano - 0.3) * (k * k * (3 - 2 * k))
			local aro = dueno and Pompero.AroDe(dueno)
			local centro = aro and (aro.Position + aro.LookVector * (r / 2)) or origen
			salida = centro
			burbuja.CFrame = CFrame.new(centro)
			burbuja.Size = Vector3.new(r * (1 + 0.05 * math.sin(t * 25)), r * (1 - 0.05 * math.sin(t * 25)), r)
			if mia then
				camaraInflar(camara, centro, r, dt)
			end
			return
		end
		if not despego then
			despego = true
			altura = math.min((llegada - salida).Magnitude * Config.Soplido.AlturaArco, Config.Soplido.AlturaArcoMax)
			if mia then
				camara.CameraType = Enum.CameraType.Scriptable
				Sonidos.Tocar("Soplar")
				Sonidos.Vuelo(true)
			end
		end
		local a = math.clamp(t / duracion, 0, 1)
		local pos = salida:Lerp(llegada, a) + Vector3.new(0, altura * 4 * a * (1 - a), 0)
		-- ¿toca un salto de color o de variante?
		local salto = saltos[siguiente]
		if salto and t >= salto.T then
			siguiente += 1
			local color: Color3
			if salto.Rareza then
				rareza = salto.Rareza
				color = B.Colores[rareza] or B.Colores.Comun
				texto.Text = B.Nombres[rareza] or ""
				Sonidos.Tocar("Letra")
			else
				local v = salto.Variante
				color = v and v.Color or Color3.new(1, 1, 1)
				texto.Text = v and v.Nombre or ""
				if v and v.Tamano then
					tamBase = tamano * 1.5 -- ¡GIGANTE!: la burbuja crece
				end
				if not brillo then
					brillo = Instance.new("Sparkles")
					brillo.Parent = burbuja
				end
				brillo.SparkleColor = color
				Sonidos.Tocar("Perfecto")
			end
			texto.TextColor3 = color
			letrero.Enabled = true
			burbuja.Size = Vector3.one * (tamBase * 1.3) -- saltito
			destello(pos, color, tamBase)
		end
		burbuja.CFrame = CFrame.new(pos)
		burbuja.Size = burbuja.Size:Lerp(Vector3.one * tamBase, math.clamp(dt * 10, 0, 1))
		local color = B.Arcoiris[rareza] and Color3.fromHSV((t * 0.8) % 1, 0.55, 1) or B.Colores[rareza] or B.Colores.Comun
		burbuja.Color = color
		luz.Color = color
		if B.Arcoiris[rareza] then
			texto.TextColor3 = color
		end
		if mia and c then
			-- la cámara sale de la cara del avatar, sigue un poquito a la burbuja y se va a esperarla
			-- donde va a caer: la ves llegar, tocar el piso y explotar
			local adelante = (llegada - salida) * Vector3.new(1, 0, 1)
			adelante = adelante.Magnitude > 0.1 and adelante.Unit or Vector3.new(0, 0, 1)
			local lejos = 10 + tamBase * 1.2
			local sigue = pos - adelante * lejos + Vector3.new(0, 4 + tamBase * 0.4, 0)
			local espera = llegada - adelante * (14 + tamBase * 1.5) + Vector3.new(0, 6 + tamBase * 0.6, 0)
			local w = math.clamp((a - 0.1) / 0.55, 0, 1)
			w = w * w * (3 - 2 * w)
			local objetivo = CFrame.lookAt(sigue:Lerp(espera, w), (pos + adelante * 6):Lerp(pos:Lerp(llegada, 0.5), w))
			local k = math.clamp(dt * 6, 0, 1)
			camara.CFrame = camara.CFrame:Lerp(objetivo, k)
			camara.FieldOfView += (Config.Soplido.FOV - camara.FieldOfView) * k
			if a < 0.97 and os.clock() >= proximaRayita then
				proximaRayita = os.clock() + 0.045
				rayita()
			end
			local zi = Formulas.ZonaEnZ(pos.Z)
			if zi then
				local zona = Config.Zonas[zi]
				local meta = zona.Suerte * Efectos.SuerteExtra
				suerteMostrada += (meta - suerteMostrada) * math.clamp(dt * 6, 0, 1)
				c.Suerte.Text = (string.format("🍀 %.2fX", suerteMostrada):gsub("%.", ","))
				c.Zona.Text = zona.Icono .. " " .. zona.Nombre
				c.BackgroundColor3 = zona.Muro[1]
				c.Visible = true
			end
		end
		if a >= 1 then
			conexion:Disconnect()
			burbuja:Destroy()
			if mia then
				if c then
					c.Visible = false
				end
				-- la cámara se queda mirando el ¡PLOP! y la tarjeta (Revelacion.lua) la devuelve; por si
				-- la tarjeta no llega, vuelve sola
				local fin = os.clock()
				task.delay(Config.Revelar.EsperaPop + 2, function()
					if Efectos.UltimaRevelacion < fin then
						camara.CameraType = Enum.CameraType.Custom
						camara.FieldOfView = Config.Soplido.FOV
						Sonidos.Vuelo(false)
					end
				end)
			end
		end
	end)
end

local function pop(pos: Vector3)
	Sonidos.Tocar("Pop")
	local anillo = bola(2, Color3.fromRGB(200, 240, 255), 0.3)
	anillo.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0))
	anillo.Parent = Workspace
	TweenService:Create(anillo, TweenInfo.new(0.35), { Size = Vector3.one * 12, Transparency = 1 }):Play()
	Debris:AddItem(anillo, 0.4)
	for _ = 1, 10 do
		local gota = bola(0.6, Color3.fromRGB(220, 245, 255), 0.2)
		gota.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0))
		gota.Parent = Workspace
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit
		TweenService:Create(gota, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(pos + Vector3.new(0, 2, 0) + dir * 7),
			Transparency = 1,
		}):Play()
		Debris:AddItem(gota, 0.55)
	end
end

-- Pedacitos del piso que saltan con el ¡PLOP!: pasto (hojitas paradas), arena, nieve o ceniza
-- (Config.Zonas[n].Suelo), con los colores del piso de esa zona.
local function pedacitos(pos: Vector3, tamano: number)
	local zi = Formulas.ZonaEnZ(pos.Z) or 1
	local zona = Config.Zonas[zi]
	local tipo = zona.Suelo or "pasto"
	local n = 10 + math.floor(tamano * 2)
	for i = 1, n do
		local p = Instance.new("Part")
		local color = zona.Tonos[(i % 2) + 1]
		if tipo == "pasto" then
			p.Size = Vector3.new(0.18, 0.5 + math.random() * 0.5, 0.18)
			color = color:Lerp(Color3.new(1, 1, 1), math.random() * 0.15)
		elseif tipo == "ceniza" and i % 3 == 0 then
			p.Size = Vector3.one * 0.25
			color = Color3.fromRGB(255, 130 + math.random(0, 60), 40) -- brasitas
			p.Material = Enum.Material.Neon
		else
			p.Size = Vector3.one * (0.2 + math.random() * 0.25)
			color = color:Lerp(Color3.new(1, 1, 1), tipo == "nieve" and 0.4 or math.random() * 0.2)
		end
		p.Color = color
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		local ang = math.random() * math.pi * 2
		local radio = tamano * (0.4 + math.random() * 0.6)
		local desde = pos + Vector3.new(math.cos(ang) * radio * 0.3, p.Size.Y / 2, math.sin(ang) * radio * 0.3)
		p.CFrame = CFrame.new(desde)
		p.Parent = Workspace
		local hasta = pos + Vector3.new(math.cos(ang) * radio * 1.6, p.Size.Y / 2, math.sin(ang) * radio * 1.6)
		local alto = 1 + math.random() * 1.5
		local giro = CFrame.Angles(math.random() * 2, math.random() * 2, math.random() * 2)
		local t0 = os.clock()
		local dura = 0.55
		local conexion
		conexion = RunService.RenderStepped:Connect(function()
			local a = math.clamp((os.clock() - t0) / dura, 0, 1)
			local q = desde:Lerp(hasta, a) + Vector3.new(0, alto * 4 * a * (1 - a), 0)
			p.CFrame = CFrame.new(q) * CFrame.identity:Lerp(giro, a)
			if a >= 1 then
				conexion:Disconnect()
				TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play()
				Debris:AddItem(p, 0.65)
			end
		end)
	end
end

-- La burbuja toca el piso y revienta: ¡PLOP! (aro blanco en el piso, gotitas, letras y pedacitos del piso).
local function plop(pos: Vector3, tamano: number)
	tamano = tonumber(tamano) or 3
	local piso = pos - Vector3.new(0, 0.05, 0)
	Sonidos.Tocar("Pop")
	-- aro blanco que se abre en el piso
	local aro = Instance.new("Part")
	aro.Shape = Enum.PartType.Cylinder
	aro.Size = Vector3.new(0.12, tamano, tamano)
	aro.CFrame = CFrame.new(piso + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
	aro.Color = Color3.new(1, 1, 1)
	aro.Material = Enum.Material.Neon
	aro.Transparency = 0.2
	aro.Anchored = true
	aro.CanCollide = false
	aro.CanQuery = false
	aro.CanTouch = false
	aro.CastShadow = false
	aro.Parent = Workspace
	TweenService:Create(aro, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.12, tamano * 3.2, tamano * 3.2), Transparency = 1 }):Play()
	Debris:AddItem(aro, 0.65)
	-- la burbuja se rompe en gotitas
	local centro = piso + Vector3.new(0, tamano / 2, 0)
	local onda = bola(tamano, Color3.fromRGB(200, 240, 255), 0.3)
	onda.CFrame = CFrame.new(centro)
	onda.Parent = Workspace
	TweenService:Create(onda, TweenInfo.new(0.3), { Size = Vector3.one * tamano * 2.2, Transparency = 1 }):Play()
	Debris:AddItem(onda, 0.35)
	for _ = 1, 10 + math.floor(tamano * 3) do
		local gota = bola(0.35 + math.random() * 0.3, Color3.fromRGB(120, 215, 255), 0.15)
		gota.Material = Enum.Material.Neon
		gota.CFrame = CFrame.new(centro)
		gota.Parent = Workspace
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.9, math.random() - 0.5).Unit
		TweenService:Create(gota, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(centro + dir * tamano * 1.6),
			Transparency = 1,
		}):Play()
		Debris:AddItem(gota, 0.65)
	end
	pedacitos(piso, tamano)
	-- "¡PLOP!" en letras grandes
	local ancla = Instance.new("Part")
	ancla.Size = Vector3.one * 0.2
	ancla.Transparency = 1
	ancla.Anchored = true
	ancla.CanCollide = false
	ancla.CanQuery = false
	ancla.CanTouch = false
	ancla.CFrame = CFrame.new(piso + Vector3.new(0, tamano + 2, 0))
	ancla.Parent = Workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 90)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 200
	gui.Parent = ancla
	local letras = Instance.new("TextLabel")
	letras.Size = UDim2.fromScale(1, 1)
	letras.BackgroundTransparency = 1
	letras.Font = Enum.Font.FredokaOne
	letras.TextScaled = true
	letras.Text = "¡PLOP!"
	letras.TextColor3 = Color3.new(1, 1, 1)
	letras.Parent = gui
	local contorno = Instance.new("UIStroke")
	contorno.Thickness = 4
	contorno.Color = Color3.fromRGB(40, 90, 200)
	contorno.Parent = letras
	local escala = Instance.new("UIScale")
	escala.Scale = 0.3
	escala.Parent = letras
	TweenService:Create(escala, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(gui, TweenInfo.new(1.2), { StudsOffset = Vector3.new(0, 1.5, 0) }):Play()
	task.delay(0.8, function()
		TweenService:Create(letras, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(contorno, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(ancla, 1.3)
end

function Efectos.Iniciar()
	Remotes.Efectos.OnClientEvent:Connect(function(evento, a, b, c, d, e, f, g, h)
		if evento == "Vuelo" then
			vuelo(a, b, c, d, e, f, g, h)
		elseif evento == "Plop" then
			plop(a, b)
		elseif evento == "Pop" then
			pop(a)
		end
	end)
end

return Efectos
