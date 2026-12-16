-- El corral de cada jugador: cargar el animal en brazos, SOLTARLO al entrar a tu corral (solo, sin
-- botones), generar monedas y recogerlas (botón RECOGER o tocando el montón de billetes).
-- Los animales NO tienen un espacio asignado: pasean libres por todo el corral (src/shared/Paseo.lua;
-- el servidor solo les pone los datos del paseo y el cliente los mueve). "Espacios" = cuántos caben.
-- También: inventario "Mis animales" (corral + mochila), guardar en la mochila, colocar desde la
-- mochila, vender (con confirmación en el cliente), EQUIPAR LO MEJOR, ampliar espacios y
-- ganancias offline ("¡Bienvenido de nuevo!").
-- Lo que hay en el corral se guarda en d.Corral (lista de animales). El animal en brazos también se
-- anota (d.EnBrazos) para que no se pierda si el servidor se cae.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Paseo = require(Shared:WaitForChild("Paseo"))
local Remotos = require(script.Parent.Remotos)
local Mapa = require(script.Parent.Mapa)
local Estado = require(script.Parent.Estado)
local Animales = require(script.Parent.Animales)

local Corral = {}

type Info = {
	Indice: number,
	Modelos: { [string]: Model }, -- modelo de cada animal del corral, por su Id
	Cargando: any?, -- datos del animal en brazos
	ModeloCargado: Model?,
}
local info: { [Player]: Info } = {}
local rng = Random.new()

-- ───────────────────────────── ayudas

local function enviarInventario(jugador: Player)
	local d = Estado.Obtener(jugador)
	if not d then
		return
	end
	local function lista(origen)
		local out = {}
		for _, a in ipairs(origen) do
			table.insert(out, { Id = a.Id, Especie = a.Especie, Zona = a.Zona, Tamano = a.Tamano, Mutacion = a.Mutacion, Ingreso = a.Ingreso })
		end
		return out
	end
	Remotos.Inventario:FireClient(jugador, {
		Corral = lista(d.Corral),
		Mochila = lista(d.Mochila),
		Indice = d.Indice,
		Premios = d.IndicePremios,
	})
end
Corral.EnviarInventario = enviarInventario

local function ponerEnBrazos(jugador: Player)
	local i = info[jugador]
	if not i or not i.Cargando then
		return
	end
	if i.ModeloCargado then
		i.ModeloCargado:Destroy()
		i.ModeloCargado = nil
	end
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not raiz then
		return
	end
	local datos = i.Cargando
	local tam = Formulas.PorId(Config.Tamanos, datos.Tamano)
	local modelo = Animales.Modelo(datos.Especie, Config.Arte.EnBrazosEscala * (tam and tam.Escala or 1), datos.Mutacion)
	modelo.Name = "AnimalEnBrazos"
	modelo:SetAttribute("Anim", "brazos")
	modelo:PivotTo(raiz.CFrame * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.pi, 0))
	-- con rig (Motor6D) solo se suelda la base; las demás piezas cuelgan de sus articulaciones
	local conRig = modelo:GetAttribute("Familia") ~= nil
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") and (not conRig or p == modelo.PrimaryPart) then
			p.Anchored = false
			p.Massless = true
			p.CanCollide = false
			local w = Instance.new("WeldConstraint")
			w.Part0 = raiz
			w.Part1 = p
			w.Parent = p
		end
	end
	modelo.Parent = personaje
	i.ModeloCargado = modelo
end

-- Modelo de bloques (especie sin rig): todas sus piezas quedan soldadas a la base, así el cliente
-- lo mueve entero cambiando una sola parte.
local function soldarABase(modelo: Model)
	local base = modelo.PrimaryPart
	if not base then
		return
	end
	for _, p in ipairs(modelo:GetDescendants()) do
		if p:IsA("BasePart") and p ~= base then
			p.Anchored = false
			p.Massless = true
			p.CanCollide = false
			local w = Instance.new("WeldConstraint")
			w.Part0 = base
			w.Part1 = p
			w.Parent = p
		end
	end
end

local function quitarModelo(i: Info, id: string?)
	if id and i.Modelos[id] then
		i.Modelos[id]:Destroy()
		i.Modelos[id] = nil
	end
end

-- Pone al animal en el corral, paseando libre. `desde` = dónde aparece (lo soltaste ahí); sin
-- `desde`, aparece en algún punto de su paseo.
local function mostrar(i: Info, datos, desde: Vector3?)
	local corral = Mapa.Corral(i.Indice)
	if not corral or type(datos.Id) ~= "string" then
		return
	end
	quitarModelo(i, datos.Id)
	local tam = Formulas.PorId(Config.Tamanos, datos.Tamano)
	local escala = tam and tam.Escala or 1
	local modelo = Animales.Modelo(datos.Especie, escala, datos.Mutacion)
	local conRig = modelo:GetAttribute("Familia") ~= nil
	if not conRig then
		modelo:SetAttribute("Escala", escala) -- el cliente lo hace saltar al caminar según su tamaño
	end

	-- área de paseo: la del corral menos medio animal a cada lado (los grandes no atraviesan la cerca)
	local _, caja = modelo:GetBoundingBox()
	local margen = math.max(caja.X, caja.Z) / 2 + 0.3
	local centro, medio = Mapa.AreaCorral(i.Indice)
	medio = Vector2.new(math.max(0, medio.X - margen), math.max(0, medio.Y - margen))
	local inicio: number? = nil
	if desde then
		-- dentro de la cerca (puede ser en la franja del portón: de ahí camina hacia adentro)
		local x0, x1, z0, z1 = Mapa.InteriorCorral(i.Indice)
		local m = margen + 0.4
		local x = (x0 + x1) / 2
		local z = (z0 + z1) / 2
		if x1 - x0 > 2 * m then
			x = math.clamp(desde.X, x0 + m, x1 - m)
		end
		if z1 - z0 > 2 * m then
			z = math.clamp(desde.Z, z0 + m, z1 - m)
		end
		desde = Vector3.new(x, centro.Y, z)
		inicio = Workspace:GetServerTimeNow()
	end
	local semilla = rng:NextInteger(1, 2 ^ 30)
	local paseo = Paseo.Nuevo(centro, medio, semilla, desde, inicio)

	modelo:PivotTo(Paseo.CFrame(paseo, inicio or Workspace:GetServerTimeNow()))
	if not conRig then
		soldarABase(modelo)
	end
	modelo:SetAttribute("PaseoCentro", centro)
	modelo:SetAttribute("PaseoMedio", medio)
	modelo:SetAttribute("PaseoSemilla", semilla)
	if desde and inicio then
		modelo:SetAttribute("PaseoDesde", desde)
		modelo:SetAttribute("PaseoInicio", inicio)
	end
	CollectionService:AddTag(modelo, "Paseo") -- el cliente (Animador.lua) lo hace pasear
	modelo:SetAttribute("Ingreso", datos.Ingreso) -- el cliente hace saltar "+$X" de vez en cuando
	modelo:SetAttribute("Dueno", corral:GetAttribute("Dueno"))
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(110, 28)
	gui.StudsOffset = Vector3.new(0, caja.Y + 1, 0)
	gui.MaxDistance = 80
	gui.Parent = modelo.PrimaryPart
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(120, 255, 120)
	t.TextStrokeTransparency = 0.2
	t.Text = "+" .. Formulas.Dinero(datos.Ingreso) .. "/s"
	t.Parent = gui
	modelo.Parent = corral
	i.Modelos[datos.Id] = modelo
end

local function cartelTexto(indice: number): TextLabel?
	local corral = Mapa.Corral(indice)
	local poste = corral and corral:FindFirstChild("Cartel")
	local gui = poste and poste:FindFirstChild("Cartel")
	return gui and gui:FindFirstChild("Texto") :: TextLabel?
end

local function hayLugar(d): boolean
	return #d.Corral < d.Espacios
end

-- Cartel de ampliar de la cerca: 🐾 8 > 10 y el precio (o ¡MÁXIMO!).
local function pintarAmpliar(jugador: Player?, indice: number)
	local corral = Mapa.Corral(indice)
	local tabla = corral and corral:FindFirstChild("Ampliar")
	if not tabla then
		return
	end
	local d = jugador and Estado.Obtener(jugador)
	local abiertos = d and d.Espacios or Config.Corral.EspaciosIniciales
	local texto
	if abiertos >= Config.Corral.EspaciosMax then
		texto = "🐾 " .. abiertos .. "\n¡MÁXIMO!"
	else
		texto = "🐾 " .. abiertos .. " > " .. (abiertos + Config.Corral.AmpliarDe) .. "\n" .. Formulas.Dinero(Formulas.PrecioAmpliar(abiertos))
	end
	for _, l in ipairs(tabla:GetChildren()) do
		local t = l:FindFirstChild("Texto", true)
		if t then
			(t :: TextLabel).Text = texto
		end
	end
end

local function actualizarBilletes(i: Info, d)
	local corral = Mapa.Corral(i.Indice)
	local b = corral and corral:FindFirstChild("Billetes") :: BasePart?
	if not b then
		return
	end
	if d.Pendiente < 1 then
		b.Transparency = 1
		return
	end
	local alto = math.clamp(0.4 + math.log10(d.Pendiente + 1) * 0.35, 0.4, 3.6)
	local base = b.Position.Y - b.Size.Y / 2
	b.Size = Vector3.new(4, alto, 2.6)
	b.Position = Vector3.new(b.Position.X, base + alto / 2, b.Position.Z)
	b.Transparency = 0
end

local function anotarIndice(d, especie: string): boolean
	local nuevo = (d.Indice[especie] or 0) == 0
	d.Indice[especie] = (d.Indice[especie] or 0) + 1
	return nuevo
end

-- Mete un animal en la mochila. Si está llena, se vende solo (para no perderlo).
local function aMochila(jugador: Player, d, datos)
	if #d.Mochila >= Config.Mochila.Max then
		-- mochila llena: se vende sola (y avisa si el jugador sigue en el juego)
		local precio = Formulas.PrecioVenta(tonumber(datos.Ingreso) or 0)
		d.Dinero += precio
		local especie = Config.Animales[datos.Especie]
		if jugador.Parent and especie then
			Remotos.Avisar(jugador, "Mochila llena: vendiste " .. especie.Nombre .. " por " .. Formulas.Dinero(precio), "azul")
		end
		return
	end
	table.insert(d.Mochila, datos)
end

local function buscar(lista, id): (number?, any)
	for k, a in ipairs(lista) do
		if a.Id == id then
			return k, a
		end
	end
	return nil, nil
end

-- Justo adentro del portón: ahí aparece el animal que sacas de la mochila (y entra caminando).
local function puntoPorton(indice: number): Vector3
	local x0, x1, _, z1 = Mapa.InteriorCorral(indice)
	return Vector3.new((x0 + x1) / 2, 0, z1 - 3)
end

-- ───────────────────────────── entrar / salir

function Corral.Entrar(jugador: Player, indice: number)
	local i: Info = { Indice = indice, Modelos = {}, Cargando = nil, ModeloCargado = nil }
	info[jugador] = i
	jugador:SetAttribute("Cargando", false)
	local d = Estado.Obtener(jugador)
	if d then
		d.Espacios = math.clamp(d.Espacios, Config.Corral.EspaciosIniciales, Config.Corral.EspaciosMax)
		-- reconstruir el corral guardado (lo que no sea válido o no quepa va a la mochila)
		local validos = {}
		for _, datos in ipairs(d.Corral) do
			if type(datos) == "table" and Config.Animales[datos.Especie] then
				if #validos < d.Espacios then
					table.insert(validos, datos)
				else
					aMochila(jugador, d, datos)
				end
			end -- (lo que no es un animal válido se descarta: no se puede vender ni mostrar)
		end
		d.Corral = validos
		for _, datos in ipairs(d.Corral) do
			mostrar(i, datos)
		end

		-- ganancias offline: lo que produjo tu corral mientras no estabas (máximo X horas)
		if d.UltimaVez > 0 then
			local fuera = math.min(os.time() - d.UltimaVez, Config.Offline.MaximoHoras * 3600)
			local ingreso = 0
			for _, a in ipairs(d.Corral) do
				ingreso += a.Ingreso or 0
			end
			if fuera >= Config.Offline.MinimoSegundos and ingreso > 0 then
				d.OfflinePendiente += math.floor(ingreso * fuera * Config.Offline.Factor)
				jugador:SetAttribute("OfflineSegundos", fuera)
			end
		end
		jugador:SetAttribute("OfflinePendiente", d.OfflinePendiente)
		Estado.Publicar(jugador)
	end
	pintarAmpliar(jugador, indice)
	enviarInventario(jugador)
	jugador.CharacterAdded:Connect(function()
		task.wait(0.2)
		ponerEnBrazos(jugador)
	end)
end

function Corral.Salir(jugador: Player)
	local i = info[jugador]
	if not i then
		return
	end
	for _, m in pairs(i.Modelos) do
		m:Destroy()
	end
	if i.ModeloCargado then
		i.ModeloCargado:Destroy()
	end
	-- el animal que llevabas en brazos se guarda en la mochila
	local d = Estado.Obtener(jugador)
	if d and i.Cargando then
		aMochila(jugador, d, i.Cargando)
		d.EnBrazos = nil
	end
	info[jugador] = nil
	pintarAmpliar(nil, i.Indice)
	local corral = Mapa.Corral(i.Indice)
	local b = corral and corral:FindFirstChild("Billetes") :: BasePart?
	if b then
		b.Transparency = 1
	end
end

function Corral.EstaCargando(jugador: Player): boolean
	local i = info[jugador]
	return i ~= nil and i.Cargando ~= nil
end

-- ¿Es la primera vez que atrapa esta especie? (para la etiqueta ¡NUEVO!)
function Corral.EsNuevo(jugador: Player, especie: string): boolean
	local d = Estado.Obtener(jugador)
	return d ~= nil and (d.Indice[especie] or 0) == 0
end

-- El animal atrapado salta a los brazos del jugador (o a la mochila si el corral está lleno).
function Corral.Dar(jugador: Player, datos)
	local i = info[jugador]
	local d = Estado.Obtener(jugador)
	if not i or not d then
		return
	end
	datos.Id = Estado.NuevoId()
	anotarIndice(d, datos.Especie)
	d.Atrapados += 1
	d.Tickets += Config.Eventos.Regalos.TicketPorAtrapado
	if not hayLugar(d) then
		aMochila(jugador, d, datos)
		Estado.Publicar(jugador)
		enviarInventario(jugador)
		Remotos.Avisar(jugador, "¡Tu corral está lleno! (" .. d.Espacios .. " animales) El animal fue a tu mochila.", "rojo")
		return
	end
	i.Cargando = datos
	d.EnBrazos = datos
	jugador:SetAttribute("Cargando", true)
	ponerEnBrazos(jugador)
	Estado.Publicar(jugador)
	enviarInventario(jugador)
	Remotos.Avisar(jugador, "¡Llévalo a tu corral! Entra por el portón y se suelta solo", "azul")
end

-- Entraste a tu corral con el animal en brazos: lo sueltas justo delante de ti y empieza a pasear.
local function soltar(jugador: Player, raiz: BasePart)
	local i = info[jugador]
	local d = Estado.Obtener(jugador)
	if not i or not i.Cargando or not d then
		return
	end
	local datos = i.Cargando
	i.Cargando = nil
	d.EnBrazos = nil
	jugador:SetAttribute("Cargando", false)
	if i.ModeloCargado then
		i.ModeloCargado:Destroy()
		i.ModeloCargado = nil
	end
	local nombre = Config.Animales[datos.Especie].Nombre
	if not hayLugar(d) then
		-- se llenó mientras lo traías (por ejemplo, colocaste otro desde la mochila)
		aMochila(jugador, d, datos)
		Estado.Publicar(jugador)
		enviarInventario(jugador)
		Remotos.Sonar(jugador, "Error")
		Remotos.Avisar(jugador, "¡Tu corral está lleno! (" .. d.Espacios .. " animales) " .. nombre .. " fue a tu mochila.", "rojo")
		return
	end
	local frente = raiz.CFrame.LookVector
	local plano = Vector3.new(frente.X, 0, frente.Z)
	local delante = plano.Magnitude > 0.1 and plano.Unit * 3 or Vector3.zero
	table.insert(d.Corral, datos)
	mostrar(i, datos, raiz.Position + delante)
	Estado.Publicar(jugador)
	enviarInventario(jugador)
	Remotos.Sonar(jugador, "Nuevo")
	Remotos.Avisar(jugador, "¡" .. nombre .. " ya genera +" .. Formulas.Dinero(datos.Ingreso) .. "/s!", "verde")
end

local function recoger(jugador: Player)
	local d = Estado.Obtener(jugador)
	local i = info[jugador]
	if not d or d.Pendiente < 1 then
		return
	end
	local cantidad = math.floor(d.Pendiente)
	d.Pendiente -= cantidad
	d.Dinero += cantidad
	Estado.Publicar(jugador)
	if i then
		actualizarBilletes(i, d)
	end
	Remotos.Sonar(jugador, "Moneda")
	Remotos.Avisar(jugador, "+" .. Formulas.Dinero(cantidad), "verde")
end

-- ───────────────────────────── inventario

local function guardarEnMochila(jugador: Player, id: any)
	local i, d = info[jugador], Estado.Obtener(jugador)
	if not i or not d or typeof(id) ~= "string" then
		return
	end
	local k, a = buscar(d.Corral, id)
	if not k then
		return
	end
	if #d.Mochila >= Config.Mochila.Max then
		Remotos.Avisar(jugador, "Tu mochila está llena", "rojo")
		return
	end
	table.remove(d.Corral, k)
	quitarModelo(i, a.Id)
	table.insert(d.Mochila, a)
	Estado.Publicar(jugador)
	enviarInventario(jugador)
	Remotos.Sonar(jugador, "Boton")
end

local function colocarDesdeMochila(jugador: Player, id: any)
	local i, d = info[jugador], Estado.Obtener(jugador)
	if not i or not d or typeof(id) ~= "string" then
		return
	end
	local k, a = buscar(d.Mochila, id)
	if not k then
		return
	end
	if not hayLugar(d) then
		Remotos.Avisar(jugador, "¡Tu corral está lleno! (" .. d.Espacios .. " animales)", "rojo")
		return
	end
	table.remove(d.Mochila, k)
	table.insert(d.Corral, a)
	mostrar(i, a, puntoPorton(i.Indice)) -- aparece en el portón y entra caminando
	Estado.Publicar(jugador)
	enviarInventario(jugador)
	Remotos.Sonar(jugador, "Boton")
end

local function vender(jugador: Player, id: any)
	local i, d = info[jugador], Estado.Obtener(jugador)
	if not i or not d or typeof(id) ~= "string" then
		return
	end
	local a
	local k = buscar(d.Mochila, id)
	if k then
		a = table.remove(d.Mochila, k)
	else
		k = buscar(d.Corral, id)
		if not k then
			return
		end
		a = table.remove(d.Corral, k)
		quitarModelo(i, a.Id)
	end
	local precio = Formulas.PrecioVenta(a.Ingreso)
	d.Dinero += precio
	Estado.Publicar(jugador)
	enviarInventario(jugador)
	Remotos.Sonar(jugador, "Venta")
	Remotos.Avisar(jugador, "¡Vendido por " .. Formulas.Dinero(precio) .. "!", "verde")
end

-- Los animales que más dan van al corral; el resto, a la mochila.
local function equiparMejor(jugador: Player)
	local i, d = info[jugador], Estado.Obtener(jugador)
	if not i or not d then
		return
	end
	local todos = {}
	for _, a in ipairs(d.Corral) do
		table.insert(todos, a)
	end
	for _, a in ipairs(d.Mochila) do
		table.insert(todos, a)
	end
	table.sort(todos, function(x, y)
		return (x.Ingreso or 0) > (y.Ingreso or 0)
	end)
	-- solo se rehacen los modelos que cambian: los que ya estaban paseando siguen igual
	local antes: { [string]: boolean } = {}
	for _, a in ipairs(d.Corral) do
		antes[a.Id] = true
	end
	d.Corral, d.Mochila = {}, {}
	for k, a in ipairs(todos) do
		if k <= d.Espacios then
			table.insert(d.Corral, a)
		else
			table.insert(d.Mochila, a)
			quitarModelo(i, a.Id)
		end
	end
	for _, a in ipairs(d.Corral) do
		if not antes[a.Id] or not i.Modelos[a.Id] then
			mostrar(i, a)
		end
	end
	Estado.Publicar(jugador)
	enviarInventario(jugador)
	Remotos.Sonar(jugador, "Compra")
	Remotos.Avisar(jugador, "¡Tus mejores animales ya están en tu corral!", "azul")
end

local function ampliar(jugador: Player)
	local i, d = info[jugador], Estado.Obtener(jugador)
	if not i or not d then
		return
	end
	if d.Espacios >= Config.Corral.EspaciosMax then
		Remotos.Avisar(jugador, "Tu corral ya tiene el máximo de espacios", "azul")
		return
	end
	local precio = Formulas.PrecioAmpliar(d.Espacios)
	if d.Dinero < precio then
		Remotos.Sonar(jugador, "Error")
		Remotos.Avisar(jugador, "Te faltan " .. Formulas.Dinero(precio - d.Dinero), "rojo")
		return
	end
	d.Dinero -= precio
	d.Espacios = math.min(d.Espacios + Config.Corral.AmpliarDe, Config.Corral.EspaciosMax)
	pintarAmpliar(jugador, i.Indice)
	Estado.Publicar(jugador)
	Remotos.Sonar(jugador, "Compra")
	Remotos.Avisar(jugador, "¡Corral ampliado! Ahora caben " .. d.Espacios .. " animales", "verde")
end

-- ───────────────────────────── offline

local function reclamarOffline(jugador: Player, multiplicador: number)
	local d = Estado.Obtener(jugador)
	if not d or d.OfflinePendiente <= 0 then
		return
	end
	local cantidad = d.OfflinePendiente * multiplicador
	d.OfflinePendiente = 0
	d.Dinero += cantidad
	jugador:SetAttribute("OfflinePendiente", 0)
	Estado.Publicar(jugador)
	Remotos.Sonar(jugador, "Moneda")
	Remotos.Avisar(jugador, "+" .. Formulas.Dinero(cantidad), "verde")
end
Corral.ReclamarOffline = reclamarOffline

-- ───────────────────────────── inicio

function Corral.Iniciar()
	Remotos.Recoger.OnServerEvent:Connect(recoger)
	Remotos.Animales.OnServerEvent:Connect(function(jugador, accion, id)
		if accion == "Vender" then
			vender(jugador, id)
		elseif accion == "Guardar" then
			guardarEnMochila(jugador, id)
		elseif accion == "Colocar" then
			colocarDesdeMochila(jugador, id)
		elseif accion == "Mejor" then
			equiparMejor(jugador)
		elseif accion == "Ampliar" then
			ampliar(jugador)
		elseif accion == "Pedir" then
			enviarInventario(jugador)
		end
	end)
	Remotos.Offline.OnServerEvent:Connect(function(jugador, accion)
		if accion == "Reclamar" and not jugador:GetAttribute("CompraX2") then
			reclamarOffline(jugador, 1)
		end
		-- "X2" se paga con Robux: lo entrega Compras.lua (ProcessReceipt)
	end)

	-- Índice: completar una zona -> RECLAMAR = suerte permanente
	Remotos.Indice.OnServerEvent:Connect(function(jugador, accion, zonaId)
		local d = Estado.Obtener(jugador)
		if not d or accion ~= "Reclamar" or typeof(zonaId) ~= "string" or d.IndicePremios[zonaId] then
			return
		end
		for _, zona in ipairs(Config.Zonas) do
			if zona.Id == zonaId then
				for _, par in ipairs(zona.Animales) do
					if (d.Indice[par[1]] or 0) == 0 then
						return -- falta alguno
					end
				end
				d.IndicePremios[zonaId] = true
				Estado.Publicar(jugador)
				enviarInventario(jugador)
				Remotos.Sonar(jugador, "Nivel")
				Remotos.Avisar(jugador, "📘 ¡" .. zona.Nombre .. " completa! +" .. math.floor(Config.Indice.SuertePorZona * 100) .. "% suerte para siempre", "oro")
				return
			end
		end
	end)
	-- ajustes (música y efectos)
	Remotos.Ajustes.OnServerEvent:Connect(function(jugador, clave, valor)
		local d = Estado.Obtener(jugador)
		if d and (clave == "Musica" or clave == "Efectos") and typeof(valor) == "boolean" then
			d.Ajustes[clave] = valor
			Estado.Publicar(jugador)
		end
	end)

	-- carteles de ampliar y montones de billetes (se atienden en el servidor)
	for indice = 1, Config.Mapa.Corrales do
		local corral = Mapa.Corral(indice)
		local tabla = corral:FindFirstChild("Ampliar")
		local prompt = tabla and tabla:FindFirstChild("Prompt") :: ProximityPrompt?
		if prompt then
			prompt.Triggered:Connect(function(jugador)
				if Mapa.DuenoDe(indice) == jugador then
					ampliar(jugador)
				else
					Remotos.Avisar(jugador, "Este no es tu corral", "rojo")
				end
			end)
		end
		local billetes = corral:FindFirstChild("Billetes") :: BasePart?
		if billetes then
			billetes.Touched:Connect(function(otra)
				local jugador = Players:GetPlayerFromCharacter(otra.Parent)
				if jugador and Mapa.DuenoDe(indice) == jugador then
					recoger(jugador)
				end
			end)
		end
		pintarAmpliar(nil, indice)
	end

	-- ¿ya entró a su corral con el animal en brazos? -> se suelta solo
	task.spawn(function()
		while true do
			task.wait(Config.Corral.AsentarCada)
			for jugador, i in pairs(info) do
				if i.Cargando then
					local personaje = jugador.Character
					local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
					if raiz and Mapa.DentroCorral(i.Indice, raiz.Position) then
						soltar(jugador, raiz)
					end
				end
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Corral.SegundosPorCobro)
			for _, jugador in ipairs(Players:GetPlayers()) do
				local i = info[jugador]
				local d = Estado.Obtener(jugador)
				if i and d then
					local suma = 0
					for _, datos in ipairs(d.Corral) do
						suma += datos.Ingreso or 0
					end
					d.Pendiente += suma * Config.Corral.SegundosPorCobro
					Estado.Publicar(jugador)
					actualizarBilletes(i, d)
					local texto = cartelTexto(i.Indice)
					if texto then
						texto.Text = "Corral de " .. jugador.DisplayName .. "\n" .. Formulas.Dinero(math.floor(d.Pendiente)) .. " por recoger"
					end
				end
			end
		end
	end)
end

return Corral
