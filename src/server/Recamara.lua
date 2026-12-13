-- Recámara de Globo (plan 1.7): en tu corral. Si te paras dentro, farmeas Pulmones por segundo.
-- Tocar la pantalla dentro da x2 mientras sigas tocando. Los Pulmones ganados llenan la barra de
-- NIVEL: al subir de nivel ganas Pulmones extra y se desbloquean jabones nuevos.
-- Mejorar la recámara (más Pulmones por segundo) se paga con monedas. Todo se calcula aquí.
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

-- Cambia el color del marco y el título según el nivel.
local function pintar(indice: number, nivel: number)
	local r = Mapa.Recamara(indice)
	if not r then
		return
	end
	local n = R.Niveles[nivel] or R.Niveles[1]
	for _, p in ipairs(r:GetChildren()) do
		if p:IsA("BasePart") and p:GetAttribute("Marco") then
			local oscuro = p.Name == "Columna" and (math.floor(p.Position.Y / 2.4) % 2 == 1)
			p.Color = oscuro and n.Color:Lerp(Color3.new(0, 0, 0), 0.25) or n.Color
			p.Material = nivel >= 4 and Enum.Material.Glass or Enum.Material.SmoothPlastic
		end
	end
	local techo = r:FindFirstChild("Techo")
	local titulo = techo and techo:FindFirstChild("Titulo")
	local t = titulo and titulo:FindFirstChild("Texto") :: TextLabel?
	if t then
		t.Text = "RECÁMARA DE GLOBO\nNivel " .. nivel .. " · " .. n.Nombre .. " · +" .. Formulas.Corto(n.PorSegundo) .. "/s"
	end
	local pedestal = r:FindFirstChild("Mejorar")
	local prompt = pedestal and pedestal:FindFirstChild("Prompt") :: ProximityPrompt?
	if prompt then
		local sig = R.Niveles[nivel + 1]
		prompt.ObjectText = sig and ("Mejorar a " .. sig.Nombre .. ": " .. Formulas.Dinero(sig.Precio)) or "Recámara al máximo"
		prompt.Enabled = sig ~= nil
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
	local sig = R.Niveles[d.Recamara + 1]
	if not sig then
		Remotos.Avisar(jugador, "Tu recámara ya está al máximo", "azul")
		return
	end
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
	Remotos.Avisar(jugador, "¡Recámara de " .. sig.Nombre .. "! +" .. Formulas.Corto(sig.PorSegundo) .. " Pulmones/s", "verde")
end

-- PARAR: te saca de la recámara (un paso hacia adelante).
local function salir(jugador: Player)
	local indice = jugador:GetAttribute("Corral")
	local personaje = jugador.Character
	if typeof(indice) ~= "number" or not personaje or not dentro(jugador) then
		return
	end
	local centro = Mapa.Recamara(indice).Centro :: BasePart
	personaje:PivotTo(CFrame.new(centro.Position + Vector3.new(0, 3.5, 9)))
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
		local pedestal = r and r:FindFirstChild("Mejorar")
		local prompt = pedestal and pedestal:FindFirstChild("Prompt") :: ProximityPrompt?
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
						local n = R.Niveles[d.Recamara] or R.Niveles[1]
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
