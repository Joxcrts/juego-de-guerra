-- LOADOUTS: con qué equipo empieza cada uno (jugador nuevo, emergencia y enemigos).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Grid = require(Shared.Grid)
local Inv = require(Shared.Inv)
local Items = require(Shared.Items)

local Loadouts = {}

function Loadouts.mag(id: string, ammo: string, n: number?): any
	local item = Grid.item(id)
	item.round = ammo
	item.rounds = math.min(n or 1e9, Items.Defs[id].mag.cap)
	return item
end

function Loadouts.gun(id: string, ammo: string, n: number?): any
	local item = Grid.item(id)
	item.mag = Loadouts.mag("mag_" .. id, ammo, n)
	return item
end

-- Objeto de contenedor: las armas traen un cargador a medias, los cargadores algunas balas y lo usado viene gastado.
function Loadouts.found(id: string, count: number?): any
	local def = Items.Defs[id]
	local ammo = if def.weapon then def.weapon.cal elseif def.mag then def.mag.cal else nil
	local round = if ammo == "762"
		then "a762_ps"
		elseif ammo == "762r" then "a762r_lps"
		elseif ammo == "12g" then "a12g_buck"
		else "a9_fmj"
	if def.weapon then
		return Loadouts.gun(id, round, math.random(3, 20))
	elseif def.mag then
		return Loadouts.mag(id, round, math.random(0, def.mag.cap))
	end
	local item = Grid.item(id, count)
	if def.armor then
		item.dur = math.floor(def.armor.max * (0.45 + math.random() * 0.55))
	elseif def.uses and def.uses > 10 then
		item.uses = math.floor(def.uses * (0.4 + math.random() * 0.6))
	end
	return item
end

-- Equipo inicial: puesto y con el arma cargada, más reserva en el alijo.
function Loadouts.starter(stash: any, me: any)
	local function add(item: any)
		Grid.add(stash, item)
	end
	me.slots.primary = Loadouts.gun("kv7", "a762_ps")
	me.slots.holster = Loadouts.gun("pm9", "a9_fmj")
	for slot, id in pairs({
		armor = "chaleco_medio",
		rig = "rig_tactico",
		helmet = "casco_tactico",
		headset = "auriculares",
		face = "pasamontanas",
		backpack = "mochila_tactica",
	}) do
		me.slots[slot] = Grid.item(id)
	end
	for _ = 1, 3 do
		Inv.stow(me, Loadouts.mag("mag_kv7", "a762_ps"))
	end
	for _, id in ipairs({ "botiquin", "venda", "torniquete", "analgesico" }) do
		Inv.stow(me, Grid.item(id))
	end
	Inv.stow(me, Grid.item("agua"))
	-- Un segundo equipo por si pierdes el primero.
	add(Loadouts.gun("sp9", "a9_fmj"))
	add(Loadouts.gun("pm9", "a9_fmj"))
	add(Grid.item("mochila_pequena"))
	add(Grid.item("chaleco_ligero"))
	add(Grid.item("rig_basico"))
	add(Grid.item("casco_acero"))
	for _ = 1, 3 do
		add(Loadouts.mag("mag_sp9", "a9_fmj"))
	end
	add(Loadouts.mag("mag_pm9", "a9_fmj"))
	for _, i in ipairs({
		{ "a762_ps", 60 },
		{ "a762_ps", 60 },
		{ "a9_fmj", 50 },
		{ "a762_bp", 20 },
		{ "botiquin", 1 },
		{ "botiquin", 1 },
		{ "venda", 1 },
		{ "venda", 1 },
		{ "torniquete", 1 },
		{ "torniquete", 1 },
		{ "ferula", 1 },
		{ "analgesico", 1 },
		{ "cirugia", 1 },
		{ "agua", 1 },
		{ "conserva", 1 },
	}) do
		add(Grid.item(i[1] :: string, i[2] :: number))
	end
end

-- "Equipar rápido": completa las ranuras vacías con lo mejor del alijo y mete cargadores y curas.
function Loadouts.quick(stash: any, me: any)
	local function best(test: (any) -> boolean): any
		local pick = nil
		for _, item in pairs(stash.items) do
			if test(item) and (not pick or Inv.value({ items = { item } }) > Inv.value({ items = { pick } })) then
				pick = item
			end
		end
		return pick
	end
	for _, s in ipairs(Items.Slots) do
		if not me.slots[s[1]] and s[1] ~= "secondary" and s[1] ~= "secure" then
			local item = best(function(i)
				return Items.Defs[i.id].slot == s[2]
			end)
			if item then
				stash.items[item.uid] = nil
				me.slots[s[1]] = item
			end
		end
	end
	local function bring(n: number, test: (any) -> boolean)
		for _ = 1, n do
			local item = best(test)
			if not item or not Inv.stow(me, item) then
				return
			end
			stash.items[item.uid] = nil
		end
	end
	for _, slot in ipairs({ "primary", "holster" }) do
		local gun = me.slots[slot]
		if gun then
			local function fits(i: any): boolean
				local m = Items.Defs[i.id].mag
				return m ~= nil and m.fits == gun.id
			end
			-- Rellena los cargadores con munición suelta antes de llevarlos.
			local function top(mag: any)
				for _, ammo in pairs(table.clone(stash.items)) do
					if Items.Defs[ammo.id].ammo and Inv.load(mag, ammo) > 0 and ammo.count <= 0 then
						stash.items[ammo.uid] = nil
					end
				end
			end
			if gun.mag then
				top(gun.mag)
			end
			for _, i in pairs(table.clone(stash.items)) do
				if fits(i) then
					top(i)
				end
			end
			if not gun.mag then
				local m = best(function(i)
					return fits(i) and i.rounds > 0
				end)
				if m then
					stash.items[m.uid] = nil
					gun.mag = m
				end
			end
			local have = 0
			for _, g in ipairs(Inv.grids(me, "me")) do
				for _, i in pairs(g.grid.items) do
					have += if fits(i) then 1 else 0
				end
			end
			bring(math.max(0, (if slot == "primary" then 3 else 1) - have), function(i)
				return fits(i) and i.rounds > 0
			end)
		end
	end
	for _, id in ipairs({ "botiquin", "venda", "torniquete", "analgesico" }) do
		if not Inv.findId(me, id) then
			bring(1, function(i)
				return i.id == id
			end)
		end
	end
end

-- Nadie entra desarmado: si no lleva arma, recibe una pistola.
function Loadouts.emergency(holder: any): boolean
	for _, slot in ipairs({ "primary", "secondary", "holster" }) do
		if holder.slots[slot] then
			return false
		end
	end
	holder.slots.holster = Loadouts.gun("pm9", "a9_fmj")
	Inv.stow(holder, Loadouts.mag("mag_pm9", "a9_fmj"))
	Inv.stow(holder, Grid.item("venda"))
	return true
end

local function pick(list: { any }): any
	return list[math.random(#list)]
end

-- Devuelve el equipo de un enemigo y el arma que lleva en las manos.
function Loadouts.enemy(kind: string): (any, any)
	local h = Inv.holder()
	local gun, ammo, spare = nil :: any, "", 1
	local function wear(slot: string, id: string?)
		if id then
			h.slots[slot] = Loadouts.found(id)
		end
	end
	if kind == "saqueador" then
		local r = math.random()
		if r < 0.4 then
			gun, ammo = "pm9", "a9_fmj"
		elseif r < 0.75 then
			gun, ammo = "sp9", "a9_fmj"
		else
			gun, ammo = "kv7", if math.random() < 0.5 then "a762_hp" else "a762_ps"
		end
		wear("face", pick({ "pasamontanas", false, false }) or nil)
		wear("helmet", pick({ "casco_acero", false, false, false }) or nil)
		wear("armor", pick({ "chaleco_ligero", false, false }) or nil)
		wear("rig", pick({ "rig_basico", "rig_basico", false }) or nil)
		wear("backpack", pick({ "mochila_pequena", false }) or nil)
	elseif kind == "soldado" then
		gun, ammo, spare = "kv7", if math.random() < 0.3 then "a762_bp" else "a762_ps", 3
		wear("face", "pasamontanas")
		wear("helmet", pick({ "casco_tactico", "casco_tactico", "casco_pesado" }))
		wear("headset", "auriculares")
		wear("armor", "chaleco_medio")
		wear("rig", "rig_tactico")
		wear("backpack", pick({ "mochila_tactica", false, false }) or nil)
	else
		gun, ammo, spare = "kv7", "a762_bp", 4
		wear("face", "mascara_gas")
		wear("helmet", "casco_acero")
		wear("armor", "chaleco_pesado")
		wear("rig", "rig_tactico")
	end
	local weapon = Loadouts.gun(gun, ammo)
	h.slots[if gun == "pm9" then "holster" else "primary"] = weapon
	for _ = 1, spare do
		Inv.stow(h, Loadouts.mag("mag_" .. gun, ammo, math.random(4, 30)))
	end
	for _, r in ipairs(Items.roll(kind, math.random)) do
		Inv.stow(h, Loadouts.found(r.id, r.count))
	end
	return h, weapon
end

return Loadouts
