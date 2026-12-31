-- TRADER: comerciante Vólkov (compra/venta en Rublos) y progreso/recompensas de misiones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Grid = require(Shared.Grid)
local Inv = require(Shared.Inv)
local Items = require(Shared.Items)
local Quests = require(Shared.Quests)
local Core = require(script.Parent.Core)
local Loadouts = require(script.Parent.Loadouts)

local Trader = {}

local function makeFreshItem(id: string, count: number?): any
	local def = Items.Defs[id]
	if def.weapon then
		local ammo = if def.weapon.cal == "762"
			then "a762_ps"
			elseif def.weapon.cal == "762r" then "a762r_lps"
			elseif def.weapon.cal == "12g" then "a12g_buck"
			else "a9_fmj"
		return Loadouts.gun(id, ammo)
	elseif def.mag then
		local ammo = if def.mag.cal == "762"
			then "a762_ps"
			elseif def.mag.cal == "762r" then "a762r_lps"
			elseif def.mag.cal == "12g" then "a12g_buck"
			else "a9_fmj"
		return Loadouts.mag(id, ammo)
	end
	return Grid.item(id, count)
end

local function ensureState(s: any, qid: string): { progress: number, claimed: boolean }
	s.quests = s.quests or {}
	local st = s.quests[qid]
	if type(st) ~= "table" then
		st = { progress = 0, claimed = false }
		s.quests[qid] = st
	end
	return st
end

function Trader.buy(player: Player, itemId: any)
	local s = Core.sessions[player]
	if not s or s.state ~= "menu" or type(itemId) ~= "string" then
		return
	end
	local offer = Quests.ShopById[itemId]
	if not offer or not Items.Defs[itemId] then
		return
	end
	if (s.money or 0) < offer.price then
		Core.notice(player, "No tienes suficientes rublos")
		return
	end
	local item = makeFreshItem(itemId, offer.count)
	if not Grid.add(s.stash, item) then
		Core.notice(player, "Sin espacio libre en el alijo")
		return
	end
	s.money -= offer.price
	s.dirty = true
	Core.sendInv(player)
	Core.sendProfile(player)
	Core.notice(player, "Comprado: " .. Items.Defs[itemId].name)
end

function Trader.sell(player: Player, uid: any)
	local s = Core.sessions[player]
	if not s or s.state ~= "menu" or type(uid) ~= "string" then
		return
	end
	local item = s.stash.items[uid]
	if not item then
		Core.notice(player, "Solo puedes vender objetos desde tu alijo")
		return
	end
	local raw = Inv.value({ items = { item } })
	local price = math.max(100, math.floor(raw * Quests.SellRate))
	s.stash.items[uid] = nil
	s.money = (s.money or 0) + price
	s.dirty = true
	Core.sendInv(player)
	Core.sendProfile(player)
	Core.notice(player, string.format("Vendido %s por %d ₽", Items.Defs[item.id].name, price))
end

function Trader.sellJunk(player: Player)
	local s = Core.sessions[player]
	if not s or s.state ~= "menu" then
		return
	end
	local total, sold = 0, 0
	for uid, item in pairs(table.clone(s.stash.items)) do
		local def = Items.Defs[item.id]
		if def and def.kind == "junk" then
			local price = math.max(100, math.floor(Inv.value({ items = { item } }) * Quests.SellRate))
			s.stash.items[uid] = nil
			total += price
			sold += 1
		end
	end
	if sold == 0 then
		Core.notice(player, "No tienes objetos de valor/chatarra en el alijo")
		return
	end
	s.money = (s.money or 0) + total
	s.dirty = true
	Core.sendInv(player)
	Core.sendProfile(player)
	Core.notice(player, string.format("Vendidos %d objetos por %d ₽", sold, total))
end

-- Entrega objetos del alijo para misiones tipo "deliver".
function Trader.deliver(player: Player, questId: any)
	local s = Core.sessions[player]
	if not s or s.state ~= "menu" or type(questId) ~= "string" then
		return
	end
	local q = Quests.ById[questId]
	if not q or q.kind ~= "deliver" then
		return
	end
	local st = ensureState(s, questId)
	if st.claimed or st.progress >= q.goal then
		return
	end
	local delivered = 0
	for uid, item in pairs(table.clone(s.stash.items)) do
		if st.progress >= q.goal then
			break
		end
		if item.id == q.itemId then
			s.stash.items[uid] = nil
			st.progress += 1
			delivered += 1
		end
	end
	if delivered == 0 then
		local def = Items.Defs[q.itemId]
		Core.notice(player, "Necesitas tener " .. (if def then def.name else q.itemId) .. " en tu alijo")
		return
	end
	s.dirty = true
	Core.sendInv(player)
	Core.sendProfile(player)
	if st.progress >= q.goal then
		Core.notice(player, "¡Misión completada: " .. q.title .. "! Ya puedes reclamar la recompensa.")
	else
		Core.notice(player, string.format("Entregado (%d/%d) para %s", st.progress, q.goal, q.title))
	end
end

function Trader.claim(player: Player, questId: any)
	local s = Core.sessions[player]
	if not s or s.state ~= "menu" or type(questId) ~= "string" then
		return
	end
	local q = Quests.ById[questId]
	if not q then
		return
	end
	local st = ensureState(s, questId)
	if st.claimed or st.progress < q.goal then
		return
	end
	-- Comprobar que caben todos los objetos de recompensa antes de reclamar
	local created = {}
	for _, rw in ipairs(q.rewardItems or {}) do
		local it = makeFreshItem(rw.id, rw.count)
		if Grid.add(s.stash, it) then
			table.insert(created, it)
		else
			-- Revertir si no hubo espacio en el alijo
			for _, c in ipairs(created) do
				s.stash.items[c.uid] = nil
			end
			Core.notice(player, "Haz espacio en tu alijo para recibir la recompensa")
			return
		end
	end
	st.claimed = true
	s.money = (s.money or 0) + (q.rewardMoney or 0)
	s.dirty = true
	Core.sendInv(player)
	Core.sendProfile(player)
	Core.notice(player, string.format("Recompensa reclamada: +%d ₽ (%s)", q.rewardMoney or 0, q.title))
	task.spawn(Core.save, s, true)
end

-- Progreso en tiempo real durante incursiones (bajas y extracciones)
function Trader.recordKill(player: Player, enemyKind: string)
	local s = Core.sessions[player]
	if not s then
		return
	end
	local changed = false
	for _, q in ipairs(Quests.List) do
		if q.kind == "kill" and (q.target == enemyKind or q.target == "any") then
			local st = ensureState(s, q.id)
			if not st.claimed and st.progress < q.goal then
				st.progress += 1
				changed = true
				if st.progress >= q.goal then
					Core.notice(player, "¡Misión lista: " .. q.title .. "! Reclámala con Vólkov en el menú.")
				else
					Core.notice(player, string.format("Misión: %s (%d/%d)", q.title, st.progress, q.goal))
				end
			end
		end
	end
	if changed then
		s.dirty = true
		Core.sendProfile(player)
	end
end

function Trader.recordExtract(player: Player)
	local s = Core.sessions[player]
	if not s then
		return
	end
	local changed = false
	for _, q in ipairs(Quests.List) do
		if q.kind == "extract" then
			local st = ensureState(s, q.id)
			if not st.claimed and st.progress < q.goal then
				st.progress += 1
				changed = true
				if st.progress >= q.goal then
					Core.notice(player, "¡Misión lista: " .. q.title .. "! Reclámala con Vólkov.")
				end
			end
		end
	end
	if changed then
		s.dirty = true
		Core.sendProfile(player)
	end
end

return Trader
