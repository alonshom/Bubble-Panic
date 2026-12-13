-- Compras con Robux (Developer Products). ProcessReceipt IDEMPOTENTE:
--  * Cada compra trae un PurchaseId; se anota en d.Recibos y se guarda ANTES de decir "entregado".
--  * Si el recibo ya estaba anotado, se responde "entregado" sin dar nada otra vez.
--  * Si los datos del jugador no están cargados, se responde "todavía no" y Roblox reintenta.
-- Los IDs van en Config.Productos (0 = producto no creado todavía: el botón no aparece).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotos = require(script.Parent.Remotos)
local Estado = require(script.Parent.Estado)
local Datos = require(script.Parent.Datos)
local Corral = require(script.Parent.Corral)

local Compras = {}
local MAX_RECIBOS = 100

-- Qué da cada producto. Devuelve true si se pudo entregar.
local ENTREGAR: { [string]: (Player, any) -> boolean } = {
	OfflineX2 = function(jugador, d)
		if d.OfflinePendiente <= 0 then
			return true -- nada que duplicar: igual se cobra una sola vez y no se repite
		end
		Corral.ReclamarOffline(jugador, 2)
		return true
	end,
}

local function nombreDe(productId: number): string?
	for nombre, id in pairs(Config.Productos) do
		if id ~= 0 and id == productId then
			return nombre
		end
	end
	return nil
end

local function procesar(recibo)
	local jugador = Players:GetPlayerByUserId(recibo.PlayerId)
	local d = jugador and Estado.Obtener(jugador)
	if not jugador or not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if table.find(d.Recibos, recibo.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- ya entregado antes
	end
	local nombre = nombreDe(recibo.ProductId)
	local fn = nombre and ENTREGAR[nombre]
	if not fn then
		warn("[Compras] Producto desconocido: " .. tostring(recibo.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, entregado = pcall(fn, jugador, d)
	if not ok or not entregado then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(d.Recibos, recibo.PurchaseId)
	while #d.Recibos > MAX_RECIBOS do
		table.remove(d.Recibos, 1)
	end
	Datos.Guardar(jugador, false) -- guardar ya, antes de confirmar
	Estado.Publicar(jugador)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Compras.Iniciar()
	MarketplaceService.ProcessReceipt = procesar
	Remotos.Offline.OnServerEvent:Connect(function(jugador, accion)
		if accion == "X2" and Config.Productos.OfflineX2 ~= 0 then
			MarketplaceService:PromptProductPurchase(jugador, Config.Productos.OfflineX2)
		end
	end)
end

return Compras
