--!strict
--[[
	NoticeQueue — avisos de uno en uno (Vol. III DOC 05 §5.13 y §5.16, D-53; US-58). Lógica pura.

	Un aviso entra, permanece 3 s y sale; los demás esperan en cola. Si el mismo aviso ya está en pantalla o en
	cola no se repite. Si llegan demasiados, se descartan los más viejos que esperan (nunca el que se ve).
]]

local NoticeQueue = {}

export type Item = { key: string, text: string?, params: any?, stay: number? }
export type Queue = { items: { Item }, current: Item?, shownAt: number, stay: number, max: number }

function NoticeQueue.new(cfg): Queue
	return { items = {}, current = nil, shownAt = -math.huge, stay = cfg.Notices.Stay, max = cfg.Notices.QueueMax }
end

local function same(a: Item?, b: Item): boolean
	return a ~= nil and a.key == b.key and (a.text or "") == (b.text or "")
end

function NoticeQueue.push(q: Queue, item: Item)
	if same(q.current, item) then
		return
	end
	for _, it in q.items do
		if same(it, item) then
			return
		end
	end
	table.insert(q.items, item)
	while #q.items > q.max do
		table.remove(q.items, 1)
	end
end

-- Aviso que se ve ahora (avanza la cola cuando vence el anterior). Devuelve (aviso o nil, ¿es nuevo?).
function NoticeQueue.update(q: Queue, now: number): (Item?, boolean)
	local cur = q.current
	if cur and now - q.shownAt < (cur.stay or q.stay) then
		return cur, false
	end
	q.current = table.remove(q.items, 1)
	if q.current then
		q.shownAt = now
		return q.current, true
	end
	return nil, false
end

return NoticeQueue
