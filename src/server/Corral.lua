-- El corral de cada jugador: cargar el animal en brazos, colocarlo en un espacio, generar monedas
-- y recogerlas (botón RECOGER o tocando el montón de billetes).
-- También: inventario "Mis animales" (corral + mochila), guardar en la mochila, colocar desde la
-- mochila, vender (con confirmación en el cliente), EQUIPAR LO MEJOR, ampliar espacios y
-- ganancias offline ("¡Bienvenido de nuevo!").
-- Lo que hay en el corral se guarda en d.Corral (cada animal con su Espacio). El animal en brazos
-- también se anota (d.EnBrazos) para que no se pierda si el servidor se cae.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Formulas = require(Shared:WaitForChild("Formulas"))
local Remotos = require(script.Parent.Remotos)
local Mapa = require(script.Parent.Mapa)
local Estado = require(script.Parent.Estado)
local Animales = require(script.Parent.Animales)

local Corral = {}

type Info = {
	Indice: number,
	Espacios: { [number]: any }, -- datos del animal en cada espacio
	Modelos: { [number]: Model },
	Cargando: any?, -- datos del animal en brazos
	ModeloCargado: Model?,
}
local info: { [Player]: Info } = {}

-- ───────────────────────────── ayudas

local function enviarInventario(jugador: Player)
	local d = Estado.Obtener(jugador)
	if not d then
		return
	end
	local function lista(origen)
		local out = {}
		for _, a in ipairs(origen) do
			table.insert(out, { Id = a.Id, Especie = a.Especie, Zona = a.Zona, Tamano = a.Tamano, Mutacion = a.Mutacion, Ingreso = a.Ingreso, Espacio = a.Espacio })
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

-- Pone el modelo del animal en un espacio del corral.
local function mostrar(i: Info, numero: number, datos)
	local corral = Mapa.Corral(i.Indice)
	local espacio = corral and corral:FindFirstChild("Espacio_" .. numero) :: BasePart?
	if not espacio then
		return
	end
	local tam = Formulas.PorId(Config.Tamanos, datos.Tamano)
	local modelo = Animales.Modelo(datos.Especie, tam and tam.Escala or 1, datos.Mutacion)
	modelo:PivotTo(CFrame.new(espacio.Position + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, math.pi, 0))
	modelo:SetAttribute("Anim", "corral") -- el cliente alterna reposo, comer, dormir y feliz
	modelo:SetAttribute("Ingreso", datos.Ingreso) -- el cliente hace saltar "+$X" de vez en cuando
	modelo:SetAttribute("Dueno", corral:GetAttribute("Dueno"))
	local _, caja = modelo:GetBoundingBox()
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
	espacio:SetAttribute("Ocupado", true)
	i.Espacios[numero] = datos
	i.Modelos[numero] = modelo
end

local function quitarDeEspacio(i: Info, numero: number)
	local m = i.Modelos[numero]
	if m then
		m:Destroy()
	end
	i.Modelos[numero] = nil
	i.Espacios[numero] = nil
	local corral = Mapa.Corral(i.Indice)
	local espacio = corral and corral:FindFirstChild("Espacio_" .. numero)
	if espacio then
		espacio:SetAttribute("Ocupado", false)
	end
end

local function cartelTexto(indice: number): TextLabel?
	local corral = Mapa.Corral(indice)
	local poste = corral and corral:FindFirstChild("Cartel")
	local gui = poste and poste:FindFirstChild("Cartel")
	return gui and gui:FindFirstChild("Texto") :: TextLabel?
end

local function espacioLibre(i: Info, d): number?
	for n = 1, d.Espacios do
		if not i.Espacios[n] then
			return n
		end
	end
	return nil
end

-- Pinta los espacios: libres claros, bloqueados oscuros, y el cartel de ampliar.
local function pintarEspacios(jugador: Player?, indice: number)
	local corral = Mapa.Corral(indice)
	if not corral then
		return
	end
	local d = jugador and Estado.Obtener(jugador)
	local abiertos = d and d.Espacios or Config.Corral.EspaciosIniciales
	for n = 1, Config.Corral.EspaciosMax do
		local e = corral:FindFirstChild("Espacio_" .. n) :: BasePart?
		if e then
			local bloqueado = n > abiertos
			e:SetAttribute("Bloqueado", bloqueado)
			e.Color = bloqueado and Color3.fromRGB(90, 95, 110) or Color3.fromRGB(220, 225, 235)
			e.Transparency = bloqueado and 0.4 or 0
		end
	end
	local tabla = corral:FindFirstChild("Ampliar")
	if tabla then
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
	datos.Espacio = nil
	if #d.Mochila >= Config.Mochila.Max then
		local precio = Formulas.PrecioVenta(datos.Ingreso)
		d.Dinero += precio
		Remotos.Avisar(jugador, "Mochila llena: vendiste " .. Config.Animales[datos.Especie].Nombre .. " por " .. Formulas.Dinero(precio), "azul")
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

-- ───────────────────────────── entrar / salir

function Corral.Entrar(jugador: Player, indice: number)
	local i: Info = { Indice = indice, Espacios = {}, Modelos = {}, Cargando = nil, ModeloCargado = nil }
	info[jugador] = i
	jugador:SetAttribute("Cargando", false)
	local d = Estado.Obtener(jugador)
	if d then
		d.Espacios = math.clamp(d.Espacios, Config.Corral.EspaciosIniciales, Config.Corral.EspaciosMax)
		-- reconstruir el corral guardado (lo que no sea válido va a la mochila)
		local validos = {}
		for _, datos in ipairs(d.Corral) do
			local n = datos.Espacio
			if type(n) == "number" and n >= 1 and n <= d.Espacios and not i.Espacios[n] and Config.Animales[datos.Especie] then
				table.insert(validos, datos)
				mostrar(i, n, datos)
			else
				aMochila(jugador, d, datos)
			end
		end
		d.Corral = validos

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
	pintarEspacios(jugador, indice)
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
	local corral = Mapa.Corral(i.Indice)
	for n = 1, Config.Corral.EspaciosMax do
		local espacio = corral and corral:FindFirstChild("Espacio_" .. n)
		if espacio then
			espacio:SetAttribute("Ocupado", false)
		end
	end
	if i.ModeloCargado then
		i.ModeloCargado:Destroy()
	end
	-- el animal que llevabas en brazos se guarda en la mochila
	local d = Estado.Obtener(jugador)
	if d and i.Cargando then
		table.insert(d.Mochila, i.Cargando)
		d.EnBrazos = nil
	end
	info[jugador] = nil
	pintarEspacios(nil, i.Indice)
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
	if not espacioLibre(i, d) then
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
	Remotos.Avisar(jugador, "Lleva tu animal al corral", "azul")
end

local function colocar(jugador: Player, numero: any)
	local i = info[jugador]
	local d = Estado.Obtener(jugador)
	if not i or not i.Cargando or not d then
		return
	end
	if typeof(numero) ~= "number" or numero ~= math.floor(numero) or numero < 1 or numero > d.Espacios then
		return
	end
	if i.Espacios[numero] then
		Remotos.Avisar(jugador, "Ese espacio ya está ocupado", "rojo")
		return
	end
	local corral = Mapa.Corral(i.Indice)
	local espacio = corral:FindFirstChild("Espacio_" .. numero) :: BasePart?
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not espacio or not raiz then
		return
	end
	if (raiz.Position - espacio.Position).Magnitude > 14 then
		return -- demasiado lejos (el cliente no debería permitirlo)
	end

	local datos = i.Cargando
	i.Cargando = nil
	jugador:SetAttribute("Cargando", false)
	if i.ModeloCargado then
		i.ModeloCargado:Destroy()
		i.ModeloCargado = nil
	end

	datos.Espacio = numero
	table.insert(d.Corral, datos)
	d.EnBrazos = nil
	mostrar(i, numero, datos)
	Estado.Publicar(jugador)
	enviarInventario(jugador)
	Remotos.Sonar(jugador, "Nuevo")
	Remotos.Avisar(jugador, "¡" .. Config.Animales[datos.Especie].Nombre .. " ya genera +" .. Formulas.Dinero(datos.Ingreso) .. "/s!", "verde")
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
	if a.Espacio then
		quitarDeEspacio(i, a.Espacio)
	end
	a.Espacio = nil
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
	local n = espacioLibre(i, d)
	if not n then
		Remotos.Avisar(jugador, "¡Tu corral está lleno! (" .. d.Espacios .. " animales)", "rojo")
		return
	end
	table.remove(d.Mochila, k)
	a.Espacio = n
	table.insert(d.Corral, a)
	mostrar(i, n, a)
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
		if a.Espacio then
			quitarDeEspacio(i, a.Espacio)
		end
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
	for n in pairs(i.Modelos) do
		quitarDeEspacio(i, n)
	end
	d.Corral, d.Mochila = {}, {}
	for k, a in ipairs(todos) do
		if k <= d.Espacios then
			a.Espacio = k
			table.insert(d.Corral, a)
			mostrar(i, k, a)
		else
			a.Espacio = nil
			table.insert(d.Mochila, a)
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
	pintarEspacios(jugador, i.Indice)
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
	Remotos.Colocar.OnServerEvent:Connect(colocar)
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
		if accion == "Reclamar" then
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
		pintarEspacios(nil, indice)
	end

	task.spawn(function()
		while true do
			task.wait(Config.Corral.SegundosPorCobro)
			for _, jugador in ipairs(Players:GetPlayers()) do
				local i = info[jugador]
				local d = Estado.Obtener(jugador)
				if i and d then
					local suma = 0
					for _, datos in pairs(i.Espacios) do
						suma += datos.Ingreso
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
