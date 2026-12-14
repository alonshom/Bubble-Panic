-- El soplido con dos pulmones, calculado en el SERVIDOR.
-- El cliente solo manda cuántos toques hizo en cada pulmón (por tandas) y hacia dónde mira.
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
	Humanoide: Humanoid,
	Velocidad: number,
	Salto: number,
	AlturaSalto: number,
}

local Soplido = {}
local sesiones: { [Player]: Sesion } = {}
local ocupado: { [Player]: boolean } = {} -- burbuja volando o animal corriendo
local ultimoFin: { [Player]: number } = {}

-- Dirección horizontal válida hacia el campo (+Z).
local function limpiarDir(dir: any): Vector3?
	if typeof(dir) ~= "Vector3" then
		return nil
	end
	if dir.Magnitude ~= dir.Magnitude then
		return nil -- NaN
	end
	return Formulas.DireccionSoplido(dir)
end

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
	local plataforma = Mapa.Plataforma(indice).Position
	local destino = Mapa.LimitarAlCampo(Vector3.new(plataforma.X, 1, plataforma.Z) + s.Dir * distancia)
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
	local origen = (raiz and raiz.Position or plataforma) + Vector3.new(0, 1.5, 0) + s.Dir * 2
	-- la burbuja sale siempre por dentro del pasillo (aunque estés en la orilla de la plataforma)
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

local function empezar(jugador: Player, dirCruda: any)
	if sesiones[jugador] or ocupado[jugador] then
		return
	end
	local function rechazar(motivo: string)
		Remotos.SoplidoCliente:FireClient(jugador, "Rechazado", motivo)
	end
	if Corral.EstaCargando(jugador) then
		return rechazar("Primero lleva tu animal al corral")
	end
	if jugador:GetAttribute("EnRecamara") then
		return rechazar("Deja de soplar la calabaza para soplar burbujas")
	end
	if os.clock() - (ultimoFin[jugador] or 0) < S.EsperaEntreSoplidos then
		return rechazar("")
	end
	local dir = limpiarDir(dirCruda)
	local indice = jugador:GetAttribute("Corral")
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoide = personaje and personaje:FindFirstChildOfClass("Humanoid")
	if not dir or typeof(indice) ~= "number" or not raiz or not humanoide or humanoide.Health <= 0 then
		return rechazar("")
	end
	local p = Mapa.Plataforma(indice).Position
	if Vector3.new(raiz.Position.X - p.X, 0, raiz.Position.Z - p.Z).Magnitude > S.RadioPlataforma then
		return rechazar("Párate en tu plataforma de soplado")
	end

	local ahora = os.clock()
	local s: Sesion = {
		Inicio = ahora,
		Ultimo = ahora,
		Izq = 0,
		Der = 0,
		Dir = dir,
		Humanoide = humanoide,
		Velocidad = humanoide.WalkSpeed,
		Salto = humanoide.JumpPower,
		AlturaSalto = humanoide.JumpHeight,
	}
	sesiones[jugador] = s
	humanoide.WalkSpeed = 0
	humanoide.JumpPower = 0
	humanoide.JumpHeight = 0
	Remotos.SoplidoCliente:FireClient(jugador, "Empezado", S.DuracionSegundos)
	-- pequeño margen para que llegue la última tanda de toques por la red
	task.delay(S.DuracionSegundos + 0.2, terminar, jugador, s)
end

local function toques(jugador: Player, izqCruda: any, derCruda: any, dirCruda: any)
	local s = sesiones[jugador]
	if not s then
		return
	end
	local izq, der = toquesValidos(izqCruda), toquesValidos(derCruda)
	if not izq or not der then
		return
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
	local dir = limpiarDir(dirCruda)
	if dir then
		s.Dir = dir
	end
end

function Soplido.Iniciar()
	Remotos.Soplido.OnServerEvent:Connect(function(jugador, accion, a, b, c)
		if accion == "Empezar" then
			empezar(jugador, a)
		elseif accion == "Toques" then
			toques(jugador, a, b, c)
		end
	end)
end

function Soplido.Salir(jugador: Player)
	sesiones[jugador] = nil
	ocupado[jugador] = nil
	ultimoFin[jugador] = nil
end

return Soplido
