-- Recámara de Globos (plan 1.7): NO es un edificio. Es un ramo de globos amarrado a una pesa sobre
-- un círculo brillante, al lado de tu corral (lo arma Mapa.lua). Si te paras en el círculo, INFLAS
-- UN GLOBO y farmeas Pulmones por segundo (la animación de inflar y el ramo que flota los hace
-- RecamaraCliente.lua). Tocar la pantalla dentro da x2 mientras sigas tocando. Los Pulmones ganados
-- llenan la barra de NIVEL: al subir de nivel ganas Pulmones extra y se desbloquean jabones nuevos.
-- Mejorar los GLOBOS (más Pulmones por segundo) se paga con monedas y no tiene fin: Madera, Piedra,
-- Hierro, Oro, Diamante... Supernova, Supernova II... (Formulas.Globo). Cada mejora suma un globo
-- nuevo arriba del ramo (el más nuevo arriba, los anteriores debajo). Todo se calcula aquí.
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

local Recamara = {}
local ultimoToque: { [Player]: number } = {}
local ultimoEnvio: { [Player]: number } = {}

-- Pinta la recámara según el globo n: el ramo (n + 2 globos: el globo n arriba, debajo los de antes
-- y los primeros de Madera), el cartel y el botón de mejorar.
local function pintar(indice: number, nivel: number)
	local r = Mapa.Recamara(indice)
	if not r then
		return
	end
	nivel = math.max(1, math.floor(nivel))
	local visibles = math.min(R.GlobosAlEmpezar + nivel - 1, R.GlobosRamo)
	for n = 1, R.GlobosRamo do
		local globo = r:FindFirstChild("Globo_" .. n) :: BasePart?
		if globo then
			local activo = n <= visibles
			local g = Formulas.Globo(math.max(1, nivel - n + 1))
			local material = (Enum.Material :: any)[g.Material] or Enum.Material.SmoothPlastic
			local transparencia = activo and (g.Material == "Glass" and 0.15 or 0) or 1
			globo.Color = g.Color
			globo.Material = material
			globo.Reflectance = g.Material == "Foil" and 0.3 or 0
			globo.Transparency = transparencia
			globo:SetAttribute("Activo", activo) -- el cliente hace flotar solo los que se ven
			globo:SetAttribute("Arcoiris", activo and g.Arcoiris == true) -- el cliente lo pinta de todos los colores
			local nudo = globo:FindFirstChild("Nudo") :: BasePart?
			if nudo then
				nudo.Color = g.Color
				nudo.Material = material
				nudo.Transparency = transparencia
			end
			local cuerda = globo:FindFirstChildOfClass("Beam")
			if cuerda then
				cuerda.Enabled = activo
			end
		end
	end
	local g = Formulas.Globo(nivel)
	local ancla = r:FindFirstChild("Ancla")
	local titulo = ancla and ancla:FindFirstChild("Titulo")
	local t = titulo and titulo:FindFirstChild("Texto") :: TextLabel?
	if t then
		t.Text = "🎈 Globo de " .. g.Nombre .. "\n🫁 +" .. Formulas.Corto(g.PorSegundo) .. " por segundo"
	end
	local boton = r:FindFirstChild("Mejorar")
	local prompt = boton and boton:FindFirstChild("Prompt") :: ProximityPrompt?
	if prompt then
		local sig = Formulas.Globo(nivel + 1)
		prompt.ObjectText = "Globo de " .. sig.Nombre .. ": " .. Formulas.Dinero(sig.Precio)
	end
end

local function dentro(jugador: Player): boolean
	local indice = jugador:GetAttribute("Corral")
	if typeof(indice) ~= "number" then
		return false
	end
	local r = Mapa.Recamara(indice)
	local centro = r and r:FindFirstChild("Centro") :: BasePart?
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not centro or not raiz then
		return false
	end
	local d = raiz.Position - centro.Position
	return Vector3.new(d.X, 0, d.Z).Magnitude <= R.Radio and math.abs(d.Y) < 8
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
	local sig = Formulas.Globo(d.Recamara + 1)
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
	-- el cliente lo celebra en grande: "¡GLOBO DE ORO!" y cuántos Pulmones por segundo da ahora
	Remotos.Recamara:FireClient(jugador, "Globo", sig.Nombre, sig.PorSegundo)
end

-- PARAR: te saca del círculo hacia el lado de tu portón, mirando hacia las plataformas de soplado.
local function salir(jugador: Player)
	local indice = jugador:GetAttribute("Corral")
	local personaje = jugador.Character
	if typeof(indice) ~= "number" or not personaje or not dentro(jugador) then
		return
	end
	local centro = Mapa.Recamara(indice).Centro :: BasePart
	local x = Mapa.CentroCorral(indice)
	local lado = x >= centro.Position.X and 1 or -1
	local pos = centro.Position + Vector3.new(lado * (R.Radio + 2), 3.5, 0)
	personaje:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)))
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
					Remotos.Avisar(jugador, "Esta no es tu recámara", "rojo")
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
					local esta = dentro(jugador) and not jugador:GetAttribute("Cargando")
					if jugador:GetAttribute("EnRecamara") ~= esta then
						jugador:SetAttribute("EnRecamara", esta)
					end
					if esta then
						local tocando = os.clock() - (ultimoToque[jugador] or 0) <= R.ToqueDuraSegundos
						local n = Formulas.Globo(d.Recamara)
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
