--[[
	ReceiptLedger — idempotencia de compras (DOC 06 §6.5 "ProcessReceipt idempotente", DOC 08 QA-04).

	QA-04 (bloqueante): "Compra con fallo de red → inaceptable: cobro doble".
	Regla: un PurchaseId se concede UNA sola vez. Si el guardado falla, se devuelve
	NotProcessedYet para que Roblox reintente; el reintento no vuelve a conceder si ya se registró.

	`store` abstrae el DataStore de historial: store.update(key, fn) -> (ok, newValue).
]]

local ReceiptLedger = {}

export type Decision = "Granted" | "AlreadyGranted" | "Retry"

--[[
	process(store, purchaseId, grantFn)
	  grantFn() -> boolean: aplica la concesión al perfil y lo guarda. Debe ser segura de reintentar
	  (el perfil también guarda el purchaseId, por lo que conceder dos veces es imposible).
]]
function ReceiptLedger.process(store, purchaseId: string, grantFn: () -> boolean): Decision
	-- 1) ¿Ya concedido? (lectura atómica del historial)
	local okRead, already = store.update(purchaseId, function(prev)
		return prev -- sin cambios: solo lectura atómica
	end)
	if not okRead then
		return "Retry"
	end
	if already and already.granted then
		return "AlreadyGranted"
	end

	-- 2) Conceder y guardar el perfil.
	local granted = grantFn()
	if not granted then
		return "Retry"
	end

	-- 3) Marcar como concedido. Si falla, el reintento verá el recibo en el perfil (grantFn idempotente).
	local okWrite = store.update(purchaseId, function(prev)
		if prev and prev.granted then
			return prev
		end
		return { granted = true }
	end)
	if not okWrite then
		return "Retry"
	end
	return "Granted"
end

-- Concesión idempotente sobre el perfil: no repite si el recibo ya está en la lista reciente del perfil
-- (`shop.recentReceipts`, segunda red de seguridad además de `receipts_{userId}_{purchaseId}`).
function ReceiptLedger.applyOnce(profile, purchaseId: string, apply: (any) -> ()): boolean
	local list = if profile.shop and profile.shop.recentReceipts then profile.shop.recentReceipts else profile.receipts
	if table.find(list, purchaseId) then
		return false -- ya aplicado
	end
	apply(profile)
	table.insert(list, purchaseId)
	while #list > 100 do
		table.remove(list, 1)
	end
	return true
end

-- Clave del recibo en su almacén (DOC 06 §6.8).
function ReceiptLedger.key(userId: number, purchaseId: string): string
	return "receipts_" .. tostring(userId) .. "_" .. purchaseId
end

return ReceiptLedger
