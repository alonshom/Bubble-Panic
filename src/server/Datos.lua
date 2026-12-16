-- Guardado de datos de los jugadores en DataStore.
-- * UpdateAsync siempre (nunca SetAsync): lee y escribe en una sola operación.
-- * Bloqueo de sesión: solo UN servidor puede tener abiertos los datos de un jugador.
--   Así nadie puede duplicar cosas entrando a dos servidores a la vez.
-- * Reintentos con espera creciente si Roblox falla.
-- * Versión de datos y migraciones: se pueden agregar campos sin borrar el progreso.
-- * Autoguardado, guardado al salir y BindToClose al cerrar el servidor.
-- * En Studio usa SIEMPRE la base de datos de prueba (Config.DataStore.Prueba).
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local D = Config.Datos

local Datos = {}

-- Identificador de ESTE servidor (en Studio game.JobId viene vacío).
local ID_SERVIDOR = game.JobId ~= "" and game.JobId or ("studio-" .. HttpService:GenerateGUID(false))
Datos.IdServidor = ID_SERVIDOR

local esStudio = RunService:IsStudio()
local NOMBRE_STORE = esStudio and Config.DataStore.Prueba or Config.DataStore.Real

local store: DataStore? = nil
local okStore, errStore = pcall(function()
	store = DataStoreService:GetDataStore(NOMBRE_STORE)
end)
if not okStore then
	warn("[Datos] No se pudo abrir el DataStore (" .. tostring(errStore) .. "). Se jugará SIN GUARDAR.")
end

-- ─────────────────────────────── plantilla y migraciones

-- Datos de un jugador nuevo. Si agregas un campo, súbele la versión y agrega una migración.
local function plantilla()
	return {
		Dinero = 0,
		Pulmones = Config.Pulmones.Iniciales,
		Jabon = "Comun",
		Jabones = { Comun = true },
		Mochila = {}, -- lista de animales
		Corral = {}, -- lista de animales del corral (pasean libres: no tienen espacio asignado)
		Pendiente = 0,
		Atrapados = 0,
		-- versión 2 (v0.4.0)
		Nivel = 1, -- nivel de soplador (barra de la Calabaza de Entrenamiento)
		XP = 0,
		Recamara = 1, -- nivel de la Calabaza de Entrenamiento (Barro, Plata, Oro...)
		Espacios = Config.Corral.EspaciosIniciales,
		Indice = {}, -- [especie] = veces atrapado
		IndicePremios = {}, -- [zonaId] = true
		Tickets = 0,
		UltimaVez = 0, -- os.time() del último guardado (ganancias offline)
		OfflinePendiente = 0,
		Recibos = {}, -- PurchaseId ya entregados (Robux, idempotente)
		Ajustes = { Musica = true, Efectos = true },
	}
end

-- MIGRACIONES[n] convierte datos de la versión n-1 a la versión n.
local MIGRACIONES: { [number]: (any) -> () } = {
	[1] = function(_d)
		-- versión 1: primera versión guardada (no hay nada que convertir)
	end,
	[2] = function(d)
		-- versión 2: nivel, calabaza ("Recamara"), espacios, índice, offline... (los rellena completar()).
		-- El índice arranca con lo que ya tenías en el corral y la mochila.
		d.Indice = d.Indice or {}
		for _, lista in ipairs({ d.Corral or {}, d.Mochila or {} }) do
			for _, a in ipairs(lista) do
				if type(a) == "table" and a.Especie then
					d.Indice[a.Especie] = (d.Indice[a.Especie] or 0) + 1
				end
			end
		end
	end,
	[3] = function(d)
		-- versión 3 (v0.5.0): los animales ya no tienen un espacio asignado (pasean libres)
		for _, lista in ipairs({ d.Corral or {}, d.Mochila or {} }) do
			for _, a in ipairs(lista) do
				if type(a) == "table" then
					a.Espacio = nil
				end
			end
		end
		if type(d.EnBrazos) == "table" then
			d.EnBrazos.Espacio = nil
		end
	end,
}

local function copiar(t)
	if type(t) ~= "table" then
		return t
	end
	local c = {}
	for k, v in pairs(t) do
		c[k] = copiar(v)
	end
	return c
end

-- Rellena los campos que falten con los de la plantilla (sin pisar los existentes).
local function completar(datos, base)
	for k, v in pairs(base) do
		if datos[k] == nil then
			datos[k] = copiar(v)
		elseif type(v) == "table" and type(datos[k]) == "table" and next(v) ~= nil and #v == 0 then
			completar(datos[k], v)
		end
	end
end

function Datos.Migrar(datos, version: number)
	version = version or 0
	for v = version + 1, D.Version do
		local m = MIGRACIONES[v]
		if m then
			m(datos)
		end
	end
	completar(datos, plantilla())
	return datos
end

-- ─────────────────────────────── reintentos

local function reintentar(nombre: string, fn: () -> any): (boolean, any)
	local espera = 1
	local ultimoError
	for intento = 1, D.Reintentos do
		local ok, resultado = pcall(fn)
		if ok then
			return true, resultado
		end
		ultimoError = resultado
		warn(("[Datos] %s falló (intento %d/%d): %s"):format(nombre, intento, D.Reintentos, tostring(resultado)))
		if intento < D.Reintentos then
			task.wait(espera)
			espera = math.min(espera * 2, 16)
		end
	end
	return false, ultimoError
end

-- ─────────────────────────────── operaciones con un "servidor" (para poder probarlas)

-- Intenta abrir los datos de una clave con el bloqueo de sesión de `servidor`.
-- Devuelve: "ok", datos   |   "bloqueado", nil   |   "error", mensaje
function Datos._Abrir(st: DataStore, clave: string, servidor: string, robarSiViejo: boolean)
	local resultado, datosLeidos = "error", nil
	local ok, err = reintentar("Abrir " .. clave, function()
		st:UpdateAsync(clave, function(registro)
			registro = registro or {}
			local sesion = registro.Sesion
			local ahora = os.time()
			if sesion and sesion.Servidor ~= servidor then
				local vieja = (ahora - (sesion.Tiempo or 0)) > D.BloqueoSegundos
				if not (vieja and robarSiViejo) then
					resultado = "bloqueado"
					return nil -- no escribir nada
				end
			end
			local datos = registro.Datos or plantilla()
			datos = Datos.Migrar(datos, registro.Version or 0)
			registro.Datos = datos
			registro.Version = D.Version
			registro.Sesion = { Servidor = servidor, Tiempo = ahora }
			resultado, datosLeidos = "ok", datos
			return registro
		end)
	end)
	if not ok then
		return "error", tostring(err)
	end
	return resultado, datosLeidos
end

-- Guarda los datos SOLO si esta sesión sigue siendo la dueña. soltar = liberar el bloqueo.
-- Devuelve: "ok" | "perdida" (otro servidor tomó los datos) | "error"
function Datos._Guardar(st: DataStore, clave: string, servidor: string, datos, soltar: boolean)
	local resultado = "error"
	local ok = reintentar("Guardar " .. clave, function()
		st:UpdateAsync(clave, function(registro)
			registro = registro or {}
			local sesion = registro.Sesion
			if sesion and sesion.Servidor ~= servidor then
				resultado = "perdida"
				return nil -- otro servidor es el dueño: NO pisar sus datos
			end
			if datos ~= nil then
				registro.Datos = datos
				registro.Version = D.Version
			end
			registro.Sesion = (not soltar) and { Servidor = servidor, Tiempo = os.time() } or nil
			registro.GuardadoEn = os.time()
			resultado = "ok"
			return registro
		end)
	end)
	if not ok then
		return "error"
	end
	return resultado
end

-- ─────────────────────────────── API para el juego

local cargados: { [Player]: any } = {}
local guardando: { [Player]: boolean } = {}
local saliendo: { [Player]: boolean } = {} -- ya se está guardando su salida: el autoguardado no toca nada

local function clave(jugador: Player): string
	return "u_" .. jugador.UserId
end

local function sinGuardar(): boolean
	return store == nil or (Config.Pruebas.Activo == true and esStudio)
end

-- Carga los datos (espera). Si están abiertos en otro servidor, espera y reintenta;
-- si nunca se liberan y el bloqueo es viejo, lo toma. Devuelve nil si hay que expulsar.
function Datos.Cargar(jugador: Player)
	if store == nil then
		local d = plantilla()
		cargados[jugador] = d
		return d
	end
	local inicio = os.clock()
	while jugador.Parent do
		local robar = (os.clock() - inicio) >= D.EsperaBloqueoSegundos
		local estado, datos = Datos._Abrir(store :: DataStore, clave(jugador), ID_SERVIDOR, robar)
		if estado == "ok" then
			cargados[jugador] = datos
			return datos
		elseif estado == "error" then
			jugador:Kick("No pudimos cargar tus datos de Bubble Panic. Vuelve a entrar en un momento.")
			return nil
		end
		-- bloqueado: otro servidor todavía tiene tus datos abiertos.
		-- Si ya se podía robar el bloqueo y sigue bloqueado, es que está en uso de verdad.
		if robar then
			jugador:Kick("Tus datos se están usando en otro servidor. Vuelve a entrar en un momento.")
			return nil
		end
		task.wait(5)
	end
	return nil
end

function Datos.Obtener(jugador: Player)
	return cargados[jugador]
end

-- Devuelve "ok" si quedó guardado (o si esta partida no guarda), si no "perdida" | "error" | "nada".
function Datos.Guardar(jugador: Player, soltar: boolean): string
	local datos = cargados[jugador]
	if not datos or store == nil then
		return store == nil and "ok" or "nada"
	end
	if not soltar and saliendo[jugador] then
		return "nada" -- ya se está guardando su salida (si no, volvería a tomar el bloqueo de sesión)
	end
	if sinGuardar() then
		if soltar then
			-- la ayuda de prueba no guarda, pero hay que liberar el bloqueo de sesión
			Datos._Guardar(store :: DataStore, clave(jugador), ID_SERVIDOR, nil, true)
		end
		return "ok"
	end
	while guardando[jugador] do
		task.wait(0.1)
	end
	-- mientras esperaba pudo haber salido: un guardado normal ya no debe tomar el bloqueo otra vez
	if not soltar and (saliendo[jugador] or cargados[jugador] ~= datos) then
		return "nada"
	end
	guardando[jugador] = true
	datos.UltimaVez = os.time()
	local resultado = Datos._Guardar(store :: DataStore, clave(jugador), ID_SERVIDOR, datos, soltar)
	guardando[jugador] = nil
	if resultado == "perdida" then
		warn("[Datos] Otro servidor tomó los datos de " .. jugador.Name .. ". No se guardó para no duplicar.")
		if not soltar and jugador.Parent then
			jugador:Kick("Tu partida se abrió en otro servidor.")
		end
	end
	return resultado
end

-- Al salir: guarda, suelta el bloqueo y olvida los datos.
function Datos.Salir(jugador: Player)
	if cargados[jugador] then
		saliendo[jugador] = true
		Datos.Guardar(jugador, true)
		cargados[jugador] = nil
		saliendo[jugador] = nil
	end
end

function Datos.Iniciar()
	if sinGuardar() then
		warn("[Datos] Esta partida NO se guarda (" .. (store == nil and "sin DataStore" or "ayuda de prueba activa") .. ").")
	else
		print("[Datos] Usando DataStore: " .. NOMBRE_STORE)
	end
	-- autoguardado
	task.spawn(function()
		while true do
			task.wait(D.AutoguardadoSegundos)
			for jugador in pairs(cargados) do
				task.spawn(Datos.Guardar, jugador, false)
			end
		end
	end)
	-- al cerrar el servidor: guardar a todos en paralelo y esperar
	game:BindToClose(function()
		local pendientes = 0
		for _, jugador in ipairs(Players:GetPlayers()) do
			if cargados[jugador] then
				pendientes += 1
				task.spawn(function()
					Datos.Guardar(jugador, true)
					pendientes -= 1
				end)
			end
		end
		local limite = os.clock() + 25
		while pendientes > 0 and os.clock() < limite do
			task.wait(0.2)
		end
	end)
end

Datos.Store = function()
	return store
end
Datos.Plantilla = plantilla

return Datos
