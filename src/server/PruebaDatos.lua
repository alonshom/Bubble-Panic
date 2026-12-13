-- PRUEBA DE DUPLICACIÓN del guardado (solo Studio, solo la base de datos de PRUEBA).
-- Simula dos servidores ("A" y "B") usando la misma clave, como si un jugador entrara
-- a dos servidores a la vez para duplicar dinero o animales.
-- Cómo correrla (en Studio, con Play, desde la línea de comandos del SERVIDOR):
--   require(game.ServerScriptService.Server.PruebaDatos).Correr()
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Datos = require(script.Parent.Datos)

local PruebaDatos = {}

local CLAVE = "prueba_duplicacion"

function PruebaDatos.Correr()
	if not RunService:IsStudio() then
		warn("[PruebaDatos] Solo se puede correr en Studio.")
		return false
	end
	local st = DataStoreService:GetDataStore(Config.DataStore.Prueba)
	local bien, mal = 0, 0
	local function revisar(nombre: string, condicion: boolean, detalle: any?)
		if condicion then
			bien += 1
			print("[PruebaDatos] PASS  " .. nombre)
		else
			mal += 1
			warn("[PruebaDatos] FAIL  " .. nombre .. (detalle ~= nil and ("  (" .. tostring(detalle) .. ")") or ""))
		end
	end

	print("[PruebaDatos] Usando " .. Config.DataStore.Prueba .. ", clave " .. CLAVE)
	pcall(function()
		st:RemoveAsync(CLAVE)
	end)

	-- 1) A abre los datos
	local e, dA = Datos._Abrir(st, CLAVE, "A", false)
	revisar("A abre los datos", e == "ok" and dA ~= nil, e)

	-- 2) B intenta abrir mientras A los tiene
	local e2 = Datos._Abrir(st, CLAVE, "B", false)
	revisar("B queda bloqueado mientras A juega", e2 == "bloqueado", e2)

	-- 3) B intenta robar el bloqueo, pero el de A es reciente
	local e3 = Datos._Abrir(st, CLAVE, "B", true)
	revisar("B no puede robar un bloqueo reciente", e3 == "bloqueado", e3)

	-- 4) A gana dinero y guarda
	dA.Dinero = 100
	table.insert(dA.Mochila, { Especie = "Prueba" })
	local e4 = Datos._Guardar(st, CLAVE, "A", dA, false)
	revisar("A guarda (Dinero 100)", e4 == "ok", e4)

	-- 5) INTENTO DE DUPLICAR: B escribe sin ser el dueño
	local falso = Datos.Plantilla()
	falso.Dinero = 999999
	local e5 = Datos._Guardar(st, CLAVE, "B", falso, false)
	revisar("B NO puede guardar encima de A (anti-duplicación)", e5 == "perdida", e5)

	-- 6) A sale y suelta el bloqueo
	local e6 = Datos._Guardar(st, CLAVE, "A", dA, true)
	revisar("A sale y suelta el bloqueo", e6 == "ok", e6)

	-- 7) Ahora B sí entra y ve lo que guardó A (no lo de B)
	local e7, dB = Datos._Abrir(st, CLAVE, "B", false)
	revisar("B entra después de que A sale", e7 == "ok", e7)
	revisar("B ve Dinero 100 (no 999999)", dB ~= nil and dB.Dinero == 100, dB and dB.Dinero)
	revisar("B ve 1 animal en la mochila", dB ~= nil and #dB.Mochila == 1, dB and #dB.Mochila)

	-- 8) A guarda tarde (servidor viejo): no debe pisar a B
	dA.Dinero = 5000
	local e8 = Datos._Guardar(st, CLAVE, "A", dA, true)
	revisar("A (tarde) NO pisa los datos de B", e8 == "perdida", e8)

	-- 9) B se "cae" sin soltar: su bloqueo envejece y A puede tomarlo
	st:UpdateAsync(CLAVE, function(registro)
		registro.Sesion.Tiempo = os.time() - Config.Datos.BloqueoSegundos - 10
		return registro
	end)
	local e9a = Datos._Abrir(st, CLAVE, "A", false)
	revisar("Bloqueo viejo: sin permiso de robar sigue bloqueado", e9a == "bloqueado", e9a)
	local e9b, dA2 = Datos._Abrir(st, CLAVE, "A", true)
	revisar("Bloqueo viejo: A lo toma", e9b == "ok" and dA2 ~= nil and dA2.Dinero == 100, e9b)
	local e9c = Datos._Guardar(st, CLAVE, "B", dB, false)
	revisar("B (caído) ya no puede guardar", e9c == "perdida", e9c)
	Datos._Guardar(st, CLAVE, "A", nil, true)

	-- 10) Migración: datos viejos (versión 0, faltan campos) se completan sin perder nada
	st:SetAsync(CLAVE, { Datos = { Dinero = 77 }, Version = 0 })
	local e10, dM = Datos._Abrir(st, CLAVE, "A", false)
	revisar(
		"Migración: conserva Dinero y agrega campos nuevos",
		e10 == "ok" and dM ~= nil and dM.Dinero == 77 and dM.Pulmones == Config.Pulmones.Iniciales and type(dM.Corral) == "table",
		e10
	)
	local leido = st:GetAsync(CLAVE)
	revisar("Migración: queda guardada la versión actual", leido and leido.Version == Config.Datos.Version, leido and leido.Version)

	pcall(function()
		st:RemoveAsync(CLAVE)
	end)

	local resumen = ("[PruebaDatos] %d PASS, %d FAIL"):format(bien, mal)
	if mal == 0 then
		print(resumen .. "  ✅ TODO BIEN")
	else
		warn(resumen)
	end
	return mal == 0
end

return PruebaDatos
