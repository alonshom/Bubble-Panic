-- Calabaza de Entrenamiento (plan 1.7; en el código se sigue llamando "Recamara"): una calabaza del
-- alto de un jugador al lado de tu corral (la arma Calabaza.lua). Si te paras un ratito en su círculo,
-- el servidor te pone DETRÁS de ella, mirando a las plataformas, y soplas por la boquilla: farmeas
-- Pulmones por segundo (la animación de abrazarla y soplar la hace RecamaraCliente.lua). Tocar la
-- pantalla da x2 mientras sigas tocando. Para dejar de soplar: PARAR, o caminar (te alejas de tu
-- puesto); para volver a soplar hay que salir del círculo y entrar otra vez. Los Pulmones ganados
-- llenan la barra de NIVEL: al subir de nivel ganas Pulmones extra y se desbloquean jabones nuevos.
-- Mejorar la CALABAZA (más Pulmones por segundo) se paga con monedas y no tiene fin: Barro, Plata,
-- Oro, Diamante (con alas)... Supernova, Supernova II... (Formulas.Calabaza). Todo se calcula aquí.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotos = require(script.Parent.Remotos)
local Mapa = require(script.Parent.Mapa)
local Estado = require(script.Parent.Estado)

local R = Config.Recamara
local PASO = 0.25
local GRACIA = 1 -- segundos después de ponerte a soplar en que no se revisa si te moviste (la red tarda)

local Recamara = {}
local ultimoToque: { [Player]: number } = {}
local ultimoEnvio: { [Player]: number } = {}
local entroEn: { [Player]: number } = {} -- desde cuándo está parado en el círculo (sin soplar)
local debeSalir: { [Player]: boolean } = {} -- dejó de soplar dentro del círculo: tiene que salir primero
local graciaHasta: { [Player]: number } = {}

-- Piezas de cada calabaza por tipo ("Cuerpo", "Cordon", "Ala", "Hueco"), para pintarlas rápido.
local piezas: { [number]: { [string]: { BasePart } } } = {}
local function piezasDe(indice: number, r: Model): { [string]: { BasePart } }
	local t = piezas[indice]
	if not t then
		t = { Cuerpo = {}, Cordon = {}, Ala = {}, Hueco = {} }
		for _, d in ipairs(r:GetDescendants()) do
			local tipo = d:GetAttribute("Pieza")
			if d:IsA("BasePart") and type(tipo) == "string" and t[tipo] then
				table.insert(t[tipo], d)
			end
		end
		piezas[indice] = t
	end
	return t
end

-- Pinta la calabaza según el nivel n: color y material (barro, plata, oro, diamante...), cordón,
-- alas (desde Diamante), destellos, el cartel y el botón de mejorar.
local function pintar(indice: number, nivel: number)
	local r = Mapa.Recamara(indice)
	if not r then
		return
	end
	nivel = math.max(1, math.floor(nivel))
	local c = Formulas.Calabaza(nivel)
	local material = (Enum.Material :: any)[c.Material] or Enum.Material.SmoothPlastic
	local t = piezasDe(indice, r)
	for _, p in ipairs(t.Cuerpo) do
		p.Color = c.Color
		p.Material = material
		p.Reflectance = c.Reflejo
	end
	for _, p in ipairs(t.Cordon) do
		p.Color = c.Cordon
		p.Material = c.Gema and material or Enum.Material.SmoothPlastic
	end
	for _, p in ipairs(t.Ala) do
		p.Color = c.Color:Lerp(Color3.new(1, 1, 1), 0.35)
		p.Material = material
		p.Reflectance = c.Reflejo
		p.Transparency = c.Alas and 0 or 1
	end
	for _, p in ipairs(t.Hueco) do
		p.Color = c.Color:Lerp(Color3.new(0, 0, 0), 0.7)
	end
	r:SetAttribute("Arcoiris", c.Arcoiris) -- el cliente la pinta de todos los colores
	r:SetAttribute("Alas", c.Alas) -- (y hace aletear las alas)
	local brillo = r:FindFirstChild("Brillo", true)
	if brillo and brillo:IsA("ParticleEmitter") then
		brillo.Enabled = c.Gema
	end
	local ancla = r:FindFirstChild("Ancla")
	local titulo = ancla and ancla:FindFirstChild("Titulo")
	local texto = titulo and titulo:FindFirstChild("Texto") :: TextLabel?
	if texto then
		texto.Text = "Calabaza de " .. c.Nombre .. "\n🫁 +" .. Formulas.Corto(c.PorSegundo) .. " por segundo"
	end
	local boton = r:FindFirstChild("Mejorar")
	local prompt = boton and boton:FindFirstChild("Prompt") :: ProximityPrompt?
	if prompt then
		local sig = Formulas.Calabaza(nivel + 1)
		prompt.ObjectText = "Calabaza de " .. sig.Nombre .. ": " .. Formulas.Dinero(sig.Precio)
	end
end

local function raizDe(jugador: Player): BasePart?
	local personaje = jugador.Character
	return personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Centro del círculo de la calabaza del jugador y el piso (o nil si no tiene corral).
local function circuloDe(jugador: Player): (Vector3?, number?)
	local indice = jugador:GetAttribute("Corral")
	if typeof(indice) ~= "number" then
		return nil, nil
	end
	local r = Mapa.Recamara(indice)
	local centro = r and r:FindFirstChild("Centro") :: BasePart?
	if not r or not centro then
		return nil, nil
	end
	local piso = r:GetAttribute("Piso")
	return centro.Position, typeof(piso) == "number" and piso or centro.Position.Y
end

local function plano(d: Vector3): number
	return Vector3.new(d.X, 0, d.Z).Magnitude
end

-- ¿Está parado dentro del círculo de SU calabaza?
local function enCirculo(jugador: Player): boolean
	local centro = circuloDe(jugador)
	local raiz = raizDe(jugador)
	if not centro or not raiz then
		return false
	end
	local d = raiz.Position - centro
	return plano(d) <= R.Radio and math.abs(d.Y) < 8
end

-- Donde sopla: detrás de la calabaza (hacia el corral), mirando a las plataformas (+Z).
local function puesto(jugador: Player): Vector3?
	local centro, piso = circuloDe(jugador)
	if not centro or not piso then
		return nil
	end
	return Vector3.new(centro.X, piso, centro.Z - R.PuestoAtras)
end

-- Pone al avatar en su puesto, con los pies en el piso.
local function colocar(jugador: Player): boolean
	local personaje = jugador.Character
	local humanoide = personaje and personaje:FindFirstChildOfClass("Humanoid")
	local raiz = raizDe(jugador)
	local pies = puesto(jugador)
	if not personaje or not humanoide or not raiz or not pies then
		return false
	end
	local alto = humanoide.RigType == Enum.HumanoidRigType.R6 and 3 or humanoide.HipHeight + raiz.Size.Y / 2
	local pos = pies + Vector3.new(0, alto + 0.05, 0)
	personaje:PivotTo(CFrame.lookAt(pos, pos + Vector3.zAxis))
	raiz.AssemblyLinearVelocity = Vector3.zero
	return true
end

-- ¿Sigue en su puesto (no se fue caminando)?
local function enPuesto(jugador: Player): boolean
	local pies = puesto(jugador)
	local raiz = raizDe(jugador)
	return pies ~= nil and raiz ~= nil and plano(raiz.Position - pies) <= R.RadioQuieto and math.abs(raiz.Position.Y - pies.Y) < 8
end

local function jabonesDeNivel(nivel: number): { string }
	local out = {}
	for _, j in ipairs(Config.Jabones) do
		if j.Nivel == nivel then
			table.insert(out, j.Nombre)
		end
	end
	return out
end

local function ganar(jugador: Player, d, cantidad: number)
	d.Pulmones += cantidad
	d.XP += cantidad
	while d.XP >= Formulas.XPNecesaria(d.Nivel) do
		d.XP -= Formulas.XPNecesaria(d.Nivel)
		d.Nivel += 1
		local bono = R.BonoNivel * d.Nivel
		d.Pulmones += bono
		Remotos.Recamara:FireClient(jugador, "Nivel", d.Nivel, bono)
		for _, nombre in ipairs(jabonesDeNivel(d.Nivel)) do
			Remotos.Recamara:FireClient(jugador, "Jabon", nombre)
		end
	end
end

local function mejorar(jugador: Player)
	local d = Estado.Obtener(jugador)
	local indice = jugador:GetAttribute("Corral")
	if not d or typeof(indice) ~= "number" then
		return
	end
	local sig = Formulas.Calabaza(d.Recamara + 1)
	if d.Dinero < sig.Precio then
		Remotos.Sonar(jugador, "Error")
		Remotos.Avisar(jugador, "Te faltan " .. Formulas.Dinero(sig.Precio - d.Dinero), "rojo")
		return
	end
	d.Dinero -= sig.Precio
	d.Recamara += 1
	pintar(indice, d.Recamara)
	Estado.Publicar(jugador)
	Remotos.Sonar(jugador, "Compra")
	-- el cliente lo celebra en grande: "¡CALABAZA DE ORO!" y cuántos Pulmones por segundo da ahora
	Remotos.Recamara:FireClient(jugador, "Calabaza", sig.Nombre, sig.PorSegundo)
end

-- PARAR: te saca del círculo hacia el lado de tu portón, mirando hacia las plataformas de soplado.
local function salir(jugador: Player)
	local indice = jugador:GetAttribute("Corral")
	local personaje = jugador.Character
	local centro = circuloDe(jugador)
	if typeof(indice) ~= "number" or not personaje or not centro then
		return
	end
	if not jugador:GetAttribute("EnRecamara") and not enCirculo(jugador) then
		return
	end
	local x = Mapa.CentroCorral(indice)
	local lado = x >= centro.X and 1 or -1
	local pos = centro + Vector3.new(lado * (R.Radio + 2), 3.5, 0)
	personaje:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)))
	jugador:SetAttribute("EnRecamara", false)
	entroEn[jugador] = nil
	debeSalir[jugador] = nil
end

function Recamara.Entrar(jugador: Player)
	local d = Estado.Obtener(jugador)
	local indice = jugador:GetAttribute("Corral")
	if d and typeof(indice) == "number" then
		pintar(indice, d.Recamara)
	end
end

function Recamara.Salir(jugador: Player)
	local indice = jugador:GetAttribute("Corral")
	if typeof(indice) == "number" then
		pintar(indice, 1)
	end
	ultimoToque[jugador] = nil
	ultimoEnvio[jugador] = nil
	entroEn[jugador] = nil
	debeSalir[jugador] = nil
	graciaHasta[jugador] = nil
end

function Recamara.Iniciar()
	Remotos.Recamara.OnServerEvent:Connect(function(jugador, accion, n)
		if accion == "Toque" then
			-- el cliente manda cuántos toques hizo; solo importa que esté tocando (con límite humano)
			if typeof(n) == "number" and n >= 1 and n == n then
				local ahora = os.clock()
				if ahora - (ultimoEnvio[jugador] or 0) >= 0.15 then
					ultimoEnvio[jugador] = ahora
					ultimoToque[jugador] = ahora
				end
			end
		elseif accion == "Salir" then
			salir(jugador)
		elseif accion == "Mejorar" then
			mejorar(jugador)
		end
	end)

	for indice = 1, Config.Mapa.Corrales do
		local r = Mapa.Recamara(indice)
		local boton = r and r:FindFirstChild("Mejorar")
		local prompt = boton and boton:FindFirstChild("Prompt") :: ProximityPrompt?
		if prompt then
			prompt.Triggered:Connect(function(jugador)
				if Mapa.DuenoDe(indice) == jugador then
					mejorar(jugador)
				else
					Remotos.Avisar(jugador, "Esta no es tu calabaza", "rojo")
				end
			end)
		end
		pintar(indice, 1)
	end

	task.spawn(function()
		while true do
			task.wait(PASO)
			for _, jugador in ipairs(Players:GetPlayers()) do
				local d = Estado.Obtener(jugador)
				if d then
					local ahora = os.clock()
					local cargando = jugador:GetAttribute("Cargando") == true
					local esta = jugador:GetAttribute("EnRecamara") == true
					if esta then
						-- dejó de soplar si agarró un animal, se fue caminando o ya no tiene personaje
						local quieto = ahora < (graciaHasta[jugador] or 0) or enPuesto(jugador)
						if cargando or not raizDe(jugador) or not quieto then
							esta = false
							debeSalir[jugador] = enCirculo(jugador)
							entroEn[jugador] = nil
						end
					elseif not enCirculo(jugador) then
						entroEn[jugador] = nil
						debeSalir[jugador] = nil
					elseif not debeSalir[jugador] and not cargando then
						-- parado en el círculo un ratito (no solo cruzándolo): a soplar
						entroEn[jugador] = entroEn[jugador] or ahora
						if ahora - entroEn[jugador] >= R.EsperaEntrar - 0.01 and colocar(jugador) then
							esta = true
							entroEn[jugador] = nil
							graciaHasta[jugador] = ahora + GRACIA
						end
					end
					if jugador:GetAttribute("EnRecamara") ~= esta then
						jugador:SetAttribute("EnRecamara", esta)
					end
					if esta then
						local tocando = ahora - (ultimoToque[jugador] or 0) <= R.ToqueDuraSegundos
						local n = Formulas.Calabaza(d.Recamara)
						local mult = tocando and R.MultiToque or 1
						jugador:SetAttribute("RecamaraX2", tocando)
						ganar(jugador, d, n.PorSegundo * mult * PASO)
						Estado.Publicar(jugador)
					end
				end
			end
		end
	end)
end

return Recamara
