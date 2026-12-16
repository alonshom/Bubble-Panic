-- El soplido con dos pulmones, calculado en el SERVIDOR.
-- LÍNEA DE SOPLADO: el servidor vigila quién pisa la línea (la franja a cuadros de la boca del
-- pasillo). Al pisarla: te deja parado ahí (en el punto donde entraste) mirando derecho al pasillo,
-- quieto; el cliente oscurece la pantalla un momento y después el soplido empieza SOLO. La burbuja va
-- siempre derecho por el pasillo. Al terminar quedas libre; para volver a soplar hay que salir de la
-- línea y entrar otra vez. El cliente solo manda cuántos toques hizo en cada pulmón (por tandas).
-- Al soltar la burbuja el servidor ya sortea qué sale: la burbuja vuela subiendo de color (blanco,
-- verde, azul, morado, dorado, arcoíris = la rareza; ver Config.Burbuja) y al hacer ¡POP! el animal
-- aparece donde reventó, con su tarjeta (Revelacion.lua del cliente), y después pasa a tus brazos.
-- POMPERO: el jugador tiene el atributo "Pompero" ("Intro", "Soplando", "Inflar") y "PomperoT" (hora del
-- servidor en que empezó esa parte); con eso TODOS los clientes animan su avatar (Pompero.lua).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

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
	TotalIzq: number, -- toques aceptados en todo el soplido (límite humano por sesión, no por paquete)
	TotalDer: number,
	Dir: Vector3,
	Origen: Vector3, -- desde aquí se mide la distancia (en tu X, en Config.Mapa.DistanciaDesdeZ)
	Humanoide: Humanoid,
	Velocidad: number,
	Salto: number,
	AlturaSalto: number,
}

local Soplido = {}
local sesiones: { [Player]: Sesion } = {}
local ocupado: { [Player]: boolean } = {} -- burbuja volando
local ultimoFin: { [Player]: number } = {}
local debeSalir: { [Player]: boolean } = {} -- ya sopló (o lo rechazó) en la línea: tiene que salir y volver a entrar
local ADELANTE = Vector3.zAxis -- la burbuja va siempre derecho por el pasillo

local function toquesValidos(n: any): number?
	if typeof(n) ~= "number" or n ~= n or n < 0 or n ~= math.floor(n) then
		return nil
	end
	return n
end

-- Parte de la animación del pompero (la ven todos). nil = guardar el pompero.
local function fase(jugador: Player, nombre: string?, desde: number?)
	jugador:SetAttribute("Pompero", nombre)
	jugador:SetAttribute("PomperoT", nombre and (desde or Workspace:GetServerTimeNow()) or nil)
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

-- Sortea lo que sale de la burbuja (antes de que vuele, para que el cliente la vea subir de color).
-- Devuelve los datos del animal, los escalones de color (Ids de rareza, del blanco al final) y las
-- variantes que salieron (Ids de Config.Burbuja.Variantes).
local function sortear(zona: number, extra: number, forzada: string?)
	local escalera = Formulas.Escalera(zona)
	local dados = Formulas.Dados(extra)
	local final = 1
	if forzada then
		-- Animal Estrella: sube justo hasta su color
		local r = Config.Animales[forzada].Rareza
		for i, e in ipairs(escalera) do
			if e.Rareza == r then
				final = i
			end
		end
	else
		while final < #escalera and rng:NextNumber() < Formulas.ProbSubir(escalera, final, dados) do
			final += 1
		end
	end
	local escalon = escalera[final]
	local especie, prob = forzada, 0
	if forzada then
		prob = Animales.ProbEspecie(zona, forzada)
	else
		local r = rng:NextNumber() * escalon.Peso
		for _, e in ipairs(escalon.Especies) do
			especie = e.Id
			r -= e.Peso
			if r <= 0 then
				break
			end
		end
		local pesoEspecie = 0
		for _, e in ipairs(escalon.Especies) do
			if e.Id == especie then
				pesoEspecie = e.Peso
			end
		end
		prob = Formulas.ProbEscalon(escalera, final, dados) * pesoEspecie / escalon.Peso
	end

	-- variantes: usan toda la suerte (la zona también)
	local suerte = Config.Zonas[zona].Suerte * extra
	local tamano, mutacion, variantes = "Normal", "Ninguna", {}
	for _, v in ipairs(Config.Burbuja.Variantes) do
		local p = Formulas.ProbVariante(v, suerte)
		if rng:NextNumber() < p then
			prob *= p
			table.insert(variantes, v.Id)
			tamano = v.Tamano or tamano
			mutacion = v.Mutacion or mutacion
		end
	end
	local escalones = {}
	for i = 1, final do
		table.insert(escalones, escalera[i].Rareza)
	end
	local datos = {
		Especie = especie :: string,
		Zona = zona,
		Tamano = tamano,
		Mutacion = mutacion,
		Ingreso = Formulas.Ingreso(especie :: string, zona, tamano, mutacion),
		UnoEn = Formulas.UnoEn(prob),
	}
	return datos, escalones, variantes, suerte
end

local function terminar(jugador: Player, s: Sesion)
	if sesiones[jugador] ~= s then
		return
	end
	sesiones[jugador] = nil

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
		fase(jugador, nil)
		liberarHumanoide(s)
		return
	end
	if promedio < S.PromedioMinimo then
		fase(jugador, nil)
		liberarHumanoide(s)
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

	-- zona donde revienta (antes de la primera zona cuenta como la primera)
	local zonas = Config.Zonas
	local zona = Formulas.ZonaEnZ(destino.Z) or (destino.Z < zonas[1].ZDesde and 1 or #zonas)
	-- ¿revienta cerca del Animal Estrella? te llevas ese (con suerte x3 para las variantes)
	local estrella = Animales.ReservarEstrella(destino, S.RadioEstrella)
	if estrella then
		zona = estrella.Zona
		extra *= 3
	end
	local datos, escalones, variantes, suerte = sortear(zona, extra, estrella and estrella.Especie)

	-- la burbuja crece en el pompero según la fuerza del soplido y después sale volando
	local B = Config.Burbuja
	local tamano = B.TamanoMin + (B.TamanoMax - B.TamanoMin) * math.clamp(promedio, 0, 1)
	local inflar = S.InflarSegundos
	fase(jugador, "Inflar")
	Remotos.SoplidoCliente:FireClient(jugador, "Fin", promedio, distancia, perfecto, extra)
	Remotos.Efectos:FireAllClients("Vuelo", origen, destino, vuelo, jugador.UserId, escalones, variantes, tamano, inflar)

	ocupado[jugador] = true
	task.wait(inflar)
	fase(jugador, nil) -- la burbuja ya salió: se guarda el pompero
	liberarHumanoide(s)
	task.wait(vuelo)
	Remotos.Efectos:FireAllClients("Plop", destino, tamano)
	if estrella then
		Animales.Quitar(estrella)
	end
	if not jugador.Parent or not Estado.Obtener(jugador) then
		ocupado[jugador] = nil
		return
	end

	-- el animal aparece donde reventó la burbuja, con su tarjeta, y después pasa a tus brazos
	task.wait(Config.Revelar.EsperaPop)
	local tam = Formulas.PorId(Config.Tamanos, datos.Tamano)
	local modelo = Animales.Modelo(datos.Especie, tam and tam.Escala or 1, datos.Mutacion)
	modelo.Name = "Revelado"
	modelo:SetAttribute("Anim", "feliz")
	modelo:PivotTo(CFrame.new(destino.X, destino.Y - 0.05, destino.Z)) -- mirando hacia la línea (-Z)
	modelo.Parent = Mapa.Carpeta("Animales")
	local aviso = table.clone(datos)
	aviso.Nuevo = Corral.EsNuevo(jugador, datos.Especie)
	aviso.Suerte = suerte
	aviso.Modelo = modelo
	aviso.Segundos = Config.Revelar.Segundos
	Remotos.Revelar:FireClient(jugador, aviso)
	task.wait(Config.Revelar.Segundos)
	modelo:Destroy()
	if jugador.Parent and Estado.Obtener(jugador) then
		local raizAhora = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if raizAhora then
			Remotos.Efectos:FireAllClients("Pop", raizAhora.Position + Vector3.new(0, 1, 0))
		end
		Corral.Dar(jugador, datos)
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

	-- pantalla negra -> animación de entrada (pompero) -> soplido
	local ahora = os.clock()
	local espera = S.FundidoSegundos + S.IntroSegundos
	local s: Sesion = {
		Inicio = ahora + espera,
		Ultimo = ahora + espera,
		Izq = 0,
		Der = 0,
		TotalIzq = 0,
		TotalDer = 0,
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
	fase(jugador, "Intro", Workspace:GetServerTimeNow() + S.FundidoSegundos)
	Remotos.SoplidoCliente:FireClient(jugador, "Llegada", S.FundidoSegundos, S.IntroSegundos)
	task.delay(espera, function()
		if sesiones[jugador] == s then
			fase(jugador, "Soplando")
			Remotos.SoplidoCliente:FireClient(jugador, "Empezado", S.DuracionSegundos)
		end
	end)
	-- si se reinicia o muere en la línea (antes de que termine el soplido): se cancela sin burbuja
	humanoide.Died:Once(function()
		if sesiones[jugador] == s then
			sesiones[jugador] = nil
			ultimoFin[jugador] = os.clock()
			if jugador.Parent then
				fase(jugador, nil)
				Remotos.SoplidoCliente:FireClient(jugador, "Fin", 0, 0)
			end
		end
	end)
	-- pequeño margen para que llegue la última tanda de toques por la red
	task.delay(espera + S.DuracionSegundos + 0.2, terminar, jugador, s)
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
	-- límite humano: no más de ToquesMaxPorSegundo por pulmón desde que empezó (+ margen por la red).
	-- Se cuenta en TODO el soplido: mandar muchos paquetes seguidos no da toques extra.
	local permitido = math.ceil(S.ToquesMaxPorSegundo * (ahora - s.Inicio)) + 3
	izq = math.clamp(izq, 0, math.max(0, permitido - s.TotalIzq))
	der = math.clamp(der, 0, math.max(0, permitido - s.TotalDer))
	s.TotalIzq += izq
	s.TotalDer += der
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
	if jugador.Parent then
		fase(jugador, nil)
	end
	sesiones[jugador] = nil
	ocupado[jugador] = nil
	ultimoFin[jugador] = nil
	debeSalir[jugador] = nil
end

return Soplido
