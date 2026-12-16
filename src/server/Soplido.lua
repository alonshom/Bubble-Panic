-- El soplido con dos pulmones, calculado en el SERVIDOR.
-- LÍNEA DE SOPLADO: el servidor vigila quién pisa la línea (la franja a cuadros de la boca del
-- pasillo). Al pisarla: te deja parado ahí (en el punto donde entraste) mirando derecho al pasillo,
-- quieto; el cliente oscurece la pantalla un momento y después el soplido empieza SOLO. La burbuja va
-- siempre derecho por el pasillo. Al terminar quedas libre; para volver a soplar hay que salir de la
-- línea y entrar otra vez. El cliente solo manda cuántos toques hizo en cada pulmón (por tandas).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotos = require(script.Parent.Remotos)
local Mapa = require(script.Parent.Mapa)
local Estado = require(script.Parent.Estado)
local Animales = require(script.Parent.Animales)
local Corral = require(script.Parent.Corral)
local Eventos = require(script.Parent.Eventos)

local S = Config.Soplido
local rng = Random.new()

type Sesion = {
	Inicio: number,
	Ultimo: number,
	Izq: number,
	Der: number,
	Dir: Vector3,
	Origen: Vector3, -- desde aquí se mide la distancia (en tu X, en Config.Mapa.DistanciaDesdeZ)
	Humanoide: Humanoid,
	Velocidad: number,
	Salto: number,
	AlturaSalto: number,
}

local Soplido = {}
local sesiones: { [Player]: Sesion } = {}
local ocupado: { [Player]: boolean } = {} -- burbuja volando o animal corriendo
local ultimoFin: { [Player]: number } = {}
local debeSalir: { [Player]: boolean } = {} -- ya sopló (o lo rechazó) en la línea: tiene que salir y volver a entrar
local ADELANTE = Vector3.zAxis -- la burbuja va siempre derecho por el pasillo

local function toquesValidos(n: any): number?
	if typeof(n) ~= "number" or n ~= n or n < 0 or n ~= math.floor(n) then
		return nil
	end
	return n
end

local function liberarHumanoide(s: Sesion)
	if s.Humanoide and s.Humanoide.Parent then
		s.Humanoide.WalkSpeed = s.Velocidad
		s.Humanoide.JumpPower = s.Salto
		s.Humanoide.JumpHeight = s.AlturaSalto
	end
end

-- Suerte de un soplido sin contar la zona: jabón x Índice x eventos x perfecto.
local function suerteExtra(d, perfecto: boolean): number
	local jabon = Formulas.Jabon(d.Jabon)
	return (jabon and jabon.Suerte or 1) * Estado.SuerteIndice(d) * Eventos.Suerte() * (perfecto and Config.Pulmones.PerfectoSuerte or 1)
end

local function revelar(jugador: Player, especie: string, zona: number, extra: number)
	local d = Estado.Obtener(jugador)
	if not d then
		return
	end
	local suerte = Config.Zonas[zona].Suerte * extra
	local pt, tt = Formulas.Pesos(Config.Tamanos, suerte)
	local tam, pTam = Formulas.Elegir(Config.Tamanos, pt, tt, rng)
	local pm, tm = Formulas.Pesos(Config.Mutaciones, suerte)
	local mut, pMut = Formulas.Elegir(Config.Mutaciones, pm, tm, rng)
	local prob = Animales.ProbEspecie(zona, especie)
	-- solo cuentan para el "1 en X" los tamaños y mutaciones especiales
	if tam.Suerte then
		prob *= pTam
	end
	if mut.Suerte then
		prob *= pMut
	end
	local datos = {
		Especie = especie,
		Zona = zona,
		Tamano = tam.Id,
		Mutacion = mut.Id,
		Ingreso = Formulas.Ingreso(especie, zona, tam.Id, mut.Id),
		UnoEn = Formulas.UnoEn(prob),
	}
	local aviso = table.clone(datos)
	aviso.Nuevo = Corral.EsNuevo(jugador, especie)
	aviso.Suerte = suerte
	Remotos.Revelar:FireClient(jugador, aviso)
	Corral.Dar(jugador, datos)
end

local function terminar(jugador: Player, s: Sesion)
	if sesiones[jugador] ~= s then
		return
	end
	sesiones[jugador] = nil
	liberarHumanoide(s)

	-- última bajada hasta el final exacto del soplido
	local fin = s.Inicio + S.DuracionSegundos
	local dt = math.max(0, fin - s.Ultimo)
	s.Izq = Formulas.PasoBarra(s.Izq, dt, 0)
	s.Der = Formulas.PasoBarra(s.Der, dt, 0)
	local promedio = (s.Izq + s.Der) / 2
	ultimoFin[jugador] = os.clock()

	local d = Estado.Obtener(jugador)
	local indice = jugador:GetAttribute("Corral")
	if not d or typeof(indice) ~= "number" then
		return
	end
	if promedio < S.PromedioMinimo then
		Remotos.SoplidoCliente:FireClient(jugador, "Fin", promedio, 0)
		Remotos.Avisar(jugador, "La burbuja salió floja… ¡toca más rápido los dos pulmones!")
		return
	end

	local perfecto = promedio >= Config.Pulmones.PerfectoDesde
	local extra = suerteExtra(d, perfecto)
	local distancia = Formulas.DistanciaMaxima(d.Pulmones) * promedio * Eventos.Alcance()
	local destino = Mapa.LimitarAlCampo(s.Origen + s.Dir * distancia)
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
	local origen = (raiz and raiz.Position or s.Origen) + Vector3.new(0, 1.5, 0) + s.Dir * 2
	-- la burbuja sale siempre por dentro del pasillo (aunque estés en la orilla de la línea)
	local bordeX = Config.Mapa.CampoX - 1.5
	origen = Vector3.new(math.clamp(origen.X, -bordeX, bordeX), origen.Y, origen.Z)
	local vuelo = math.max(S.VueloSegundosMin, (destino - origen).Magnitude * S.VueloSegundosPorStud)

	Remotos.SoplidoCliente:FireClient(jugador, "Fin", promedio, distancia, perfecto, extra)
	Remotos.Efectos:FireAllClients("Vuelo", origen, destino, vuelo, jugador.UserId)

	ocupado[jugador] = true
	task.wait(vuelo)
	Remotos.Efectos:FireAllClients("Pop", destino)

	local salvaje = Animales.MasCercano(destino, S.RadioSusto)
	if not salvaje then
		ocupado[jugador] = nil
		Remotos.Avisar(jugador, "¡POP! No había ningún animal cerca. ¡Apunta a uno!")
		return
	end
	local especie, zona = salvaje.Especie, salvaje.Zona
	if salvaje.Estrella then
		extra *= 3
	end
	local llego = Animales.Asustar(salvaje, jugador)
	if llego and jugador.Parent then
		revelar(jugador, especie, zona, extra)
	end
	ocupado[jugador] = nil
end

-- Pisó la línea: lo deja parado en ella (donde entró) mirando derecho al pasillo, quieto; el cliente
-- oscurece la pantalla (FundidoSegundos) y después empieza el soplido.
local function empezar(jugador: Player, raiz: BasePart)
	local function rechazar(motivo: string)
		Remotos.SoplidoCliente:FireClient(jugador, "Rechazado", motivo)
	end
	debeSalir[jugador] = true -- pase lo que pase, para la próxima hay que salir y volver a entrar
	if Corral.EstaCargando(jugador) then
		rechazar("Primero lleva tu animal al corral")
		return
	end
	local indice = jugador:GetAttribute("Corral")
	local personaje = jugador.Character
	local humanoide = personaje and personaje:FindFirstChildOfClass("Humanoid")
	if typeof(indice) ~= "number" or not personaje or not humanoide or humanoide.Health <= 0 then
		return
	end

	-- su lugar en la línea: donde entró (sin pegarse al muro), en la fila de la línea, mirando a +Z
	local x = math.clamp(raiz.Position.X, -Config.Mapa.CampoX + 2.5, Config.Mapa.CampoX - 2.5)
	local pos = Vector3.new(x, raiz.Position.Y, Config.Mapa.LineaZ)
	personaje:PivotTo(CFrame.lookAt(pos, pos + ADELANTE))
	raiz.AssemblyLinearVelocity = Vector3.zero

	local ahora = os.clock()
	local s: Sesion = {
		Inicio = ahora + S.FundidoSegundos,
		Ultimo = ahora + S.FundidoSegundos,
		Izq = 0,
		Der = 0,
		Dir = ADELANTE,
		Origen = Vector3.new(x, 1, Config.Mapa.DistanciaDesdeZ), -- (así el alcance de cada zona no cambia)
		Humanoide = humanoide,
		Velocidad = humanoide.WalkSpeed,
		Salto = humanoide.JumpPower,
		AlturaSalto = humanoide.JumpHeight,
	}
	sesiones[jugador] = s
	humanoide.WalkSpeed = 0
	humanoide.JumpPower = 0
	humanoide.JumpHeight = 0
	Remotos.SoplidoCliente:FireClient(jugador, "Llegada", S.FundidoSegundos)
	task.delay(S.FundidoSegundos, function()
		if sesiones[jugador] == s then
			Remotos.SoplidoCliente:FireClient(jugador, "Empezado", S.DuracionSegundos)
		end
	end)
	-- pequeño margen para que llegue la última tanda de toques por la red
	task.delay(S.FundidoSegundos + S.DuracionSegundos + 0.2, terminar, jugador, s)
end

-- Vigila la línea: quien la pisa (y puede soplar) empieza; quien sale, puede volver a entrar.
local function vigilarLinea()
	for _, jugador in ipairs(Players:GetPlayers()) do
		local personaje = jugador.Character
		local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not raiz or not Mapa.EnLinea(raiz.Position) then
			debeSalir[jugador] = nil
		elseif not debeSalir[jugador] and not sesiones[jugador] and not ocupado[jugador]
			and not jugador:GetAttribute("EnRecamara")
			and os.clock() - (ultimoFin[jugador] or 0) >= S.EsperaEntreSoplidos then
			-- (si la burbuja anterior sigue volando, espera parado en la línea y empieza al terminar)
			empezar(jugador, raiz)
		end
	end
end

local function toques(jugador: Player, izqCruda: any, derCruda: any)
	local s = sesiones[jugador]
	if not s then
		return
	end
	local izq, der = toquesValidos(izqCruda), toquesValidos(derCruda)
	if not izq or not der then
		return
	end
	if os.clock() < s.Inicio then
		return -- todavía está oscureciendo la pantalla
	end
	local ahora = math.min(os.clock(), s.Inicio + S.DuracionSegundos)
	local dt = math.max(0, ahora - s.Ultimo)
	-- límite humano: no más de ToquesMaxPorSegundo por pulmón (+ margen por la red)
	local maximo = math.ceil(S.ToquesMaxPorSegundo * dt) + 2
	izq = math.min(izq, maximo)
	der = math.min(der, maximo)
	s.Izq = Formulas.PasoBarra(s.Izq, dt, izq)
	s.Der = Formulas.PasoBarra(s.Der, dt, der)
	s.Ultimo = ahora
end

function Soplido.Iniciar()
	Remotos.Soplido.OnServerEvent:Connect(function(jugador, accion, a, b)
		if accion == "Toques" then
			toques(jugador, a, b)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			vigilarLinea()
		end
	end)
end

function Soplido.Salir(jugador: Player)
	sesiones[jugador] = nil
	ocupado[jugador] = nil
	ultimoFin[jugador] = nil
	debeSalir[jugador] = nil
end

return Soplido
