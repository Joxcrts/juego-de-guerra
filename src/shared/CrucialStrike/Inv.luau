-- INV: equipo con ranuras, casillas dentro de casillas, cargadores y armas. Lógica pura.
-- Un "portador" es { slots = { ranura = objeto }, pockets = { 4 casillas sueltas } }.
-- Un "contexto" dice a qué llega un jugador: { me, body?, stash?, box?, seen? }.
local Grid = require(script.Parent.Grid)
local Items = require(script.Parent.Items)

local Inv = {}
Inv.loaded = 0 -- balas metidas en cargadores en la última acción

function Inv.holder(): any
	local pockets = {}
	for i = 1, 4 do
		pockets[i] = Grid.new(1, 1)
	end
	return { slots = {}, pockets = pockets }
end

-- Recorre un objeto y todo lo que lleva dentro.
function Inv.each(item: any, f: (any) -> ())
	f(item)
	if item.mag then
		Inv.each(item.mag, f)
	end
	for _, g in ipairs(item.grids or {}) do
		for _, inner in pairs(g.items) do
			Inv.each(inner, f)
		end
	end
end

function Inv.eachIn(holder: any, f: (any) -> ())
	for _, item in pairs(holder.slots) do
		Inv.each(item, f)
	end
	for _, g in ipairs(holder.pockets) do
		for _, item in pairs(g.items) do
			Inv.each(item, f)
		end
	end
end

-- Casillas de un portador en orden de uso. ref es el nombre con el que se pide cada una.
function Inv.grids(holder: any, side: string): { any }
	local out = {}
	local function from(slot: string)
		local item = holder.slots[slot]
		for i, g in ipairs(item and item.grids or {}) do
			table.insert(out, { ref = item.uid .. "/" .. i, grid = g, slot = slot })
		end
	end
	from("rig")
	for i, g in ipairs(holder.pockets) do
		table.insert(out, { ref = side .. "/p" .. i, grid = g, slot = "pockets" })
	end
	from("backpack")
	from("secure")
	return out
end

-- Índice de todo lo que el jugador puede tocar: objetos por uid y casillas por ref.
function Inv.index(ctx: any): any
	local items: { [string]: any } = {}
	local grids: { [string]: any } = {}
	local visitGrid: (string, any, string, any) -> ()
	local function visit(item: any, place: any)
		place.item = item
		items[item.uid] = place
		if item.mag then
			visit(item.mag, { side = place.side, host = item, parent = place })
		end
		for i, g in ipairs(item.grids or {}) do
			visitGrid(item.uid .. "/" .. i, g, place.side, place)
		end
	end
	function visitGrid(ref: string, grid: any, side: string, parent: any)
		grids[ref] = { ref = ref, grid = grid, side = side, parent = parent }
		for _, item in pairs(grid.items) do
			visit(item, { side = side, grid = grid, ref = ref, parent = parent })
		end
	end
	for _, side in ipairs({ "me", "body" }) do
		local h = ctx[side]
		if h then
			for slot, item in pairs(h.slots) do
				visit(item, { side = side, holder = h, slot = slot })
			end
			for i, g in ipairs(h.pockets) do
				visitGrid(side .. "/p" .. i, g, side, nil)
			end
		end
	end
	for _, side in ipairs({ "stash", "box" }) do
		if ctx[side] then
			visitGrid(side, ctx[side], side, nil)
		end
	end
	return { items = items, grids = grids }
end

-- ¿Lo ha registrado ya? El equipo a la vista de un cuerpo no hace falta registrarlo.
function Inv.known(ctx: any, place: any): boolean
	local seen = ctx.seen
	if not seen or place.side == "me" or place.side == "stash" or place.slot then
		return true
	end
	if seen[place.item.uid] then
		return true
	end
	return place.host ~= nil and Inv.known(ctx, place.parent)
end

local function detach(place: any)
	if place.slot then
		place.holder.slots[place.slot] = nil
	elseif place.host then
		place.host.mag = nil
	else
		place.grid.items[place.item.uid] = nil
	end
end

local function inside(parent: any, item: any): boolean
	while parent do
		if parent.item == item then
			return true
		end
		parent = parent.parent
	end
	return false
end

-- Mete munición en un cargador. Devuelve cuántas entraron.
function Inv.load(mag: any, ammo: any, limit: number?): number
	local def, a = Items.Defs[mag.id].mag, Items.Defs[ammo.id].ammo
	if not (def and a) or a.cal ~= def.cal or (mag.rounds > 0 and mag.round ~= ammo.id) then
		return 0
	end
	local n = math.min(def.cap - mag.rounds, ammo.count, limit or 1e9)
	if n > 0 then
		mag.rounds += n
		mag.round = ammo.id
		ammo.count -= n
		Inv.loaded += n
	end
	return n
end

local function locked(place: any): boolean
	return place.slot == "secure" -- el contenedor seguro no se quita ni se saquea
end

-- Lo intenta meter en un objeto: munición en cargador, cargador en arma, cosas en mochilas, montones.
local function into(target: any, place: any): (boolean, string?)
	local item, to = place.item, target.item
	local d, t = Items.Defs[item.id], Items.Defs[to.id]
	if item == to then
		return false, nil
	end
	if d.ammo and t.mag then
		if Inv.load(to, item) == 0 then
			return false,
				if to.rounds > 0 and to.round ~= item.id
					then "Ese cargador lleva otra munición"
					else "No entra en ese cargador"
		end
		if item.count <= 0 then
			detach(place)
		end
		return true, nil
	end
	if d.mag and t.weapon then
		if d.mag.fits ~= to.id then
			return false, "Ese cargador no es de esta arma"
		end
		local old = to.mag
		detach(place)
		to.mag = item
		if old then
			-- El que estaba puesto va a donde salió el nuevo.
			if place.grid and Grid.fits(place.grid, old, item.x, item.y, item.rot) then
				old.x, old.y, old.rot = item.x, item.y, item.rot
				place.grid.items[old.uid] = old
			else
				to.mag = old
				if place.grid then
					place.grid.items[item.uid] = item
				end
				return false, "No hay sitio para el otro cargador"
			end
		end
		return true, nil
	end
	if to.grids and not inside(target, item) then
		for _, g in ipairs(to.grids) do
			if g == place.grid then
				return false, nil -- ya está dentro
			end
			local free = item.count
			if Grid.add(g, item) then
				detach(place)
				return true, nil
			elseif item.count < free then
				return true, nil
			end
		end
		return false, "No cabe"
	end
	if d.stack and to.id == item.id and Grid.merge(to, item) then
		if item.count <= 0 then
			detach(place)
		end
		return true, nil
	end
	return false, nil
end

-- Mueve un objeto. target: "me/helmet" (ranura), "stash", "box", "me/p1", "i12/1" (casillas) o "@i12" (sobre otro objeto).
function Inv.move(ctx: any, uid: string, target: string, x: number?, y: number?, rot: boolean?): (boolean, string?)
	local ix = Inv.index(ctx)
	local place = ix.items[uid]
	if not place or not Inv.known(ctx, place) or locked(place) then
		return false, nil
	end
	local item = place.item
	if string.sub(target, 1, 1) == "@" then
		local t = ix.items[string.sub(target, 2)]
		if not t or not Inv.known(ctx, t) then
			return false, nil
		end
		return into(t, place)
	end
	local g = ix.grids[target]
	if g then
		if inside(g.parent, item) then
			return false, "No puedes meterlo dentro de sí mismo"
		end
		if not x or not y then
			return false, nil
		end
		if Grid.fits(g.grid, item, x, y, rot == true) then
			detach(place)
			item.x, item.y, item.rot = x, y, rot == true
			g.grid.items[item.uid] = item
			return true, nil
		end
		local _, blocker = Grid.fits(g.grid, item, x, y, rot == true)
		if blocker and ix.items[blocker.uid] and Inv.known(ctx, ix.items[blocker.uid]) then
			return into(ix.items[blocker.uid], place)
		end
		return false, nil
	end
	local side, slot = string.match(target, "^(%a+)/(%a+)$")
	local h = side and (side == "me" or side == "body") and ctx[side :: string]
	if not h or not slot or Items.SlotType[slot] == nil or Items.SlotType[slot] ~= Items.Defs[item.id].slot then
		return false, nil
	end
	local old = h.slots[slot]
	if old == item then
		return true, nil
	end
	if old then
		if slot == "secure" then
			return false, nil
		end
		-- Intercambio: lo que llevabas pasa al sitio del nuevo si cabe.
		detach(place)
		if place.slot and Items.SlotType[place.slot] == Items.Defs[old.id].slot then
			place.holder.slots[place.slot] = old
		elseif
			place.grid
			and not inside(place.parent, old)
			and Grid.fits(place.grid, old, item.x, item.y, item.rot)
		then
			old.x, old.y, old.rot = item.x, item.y, item.rot
			place.grid.items[old.uid] = old
		elseif place.grid and not inside(place.parent, old) and Grid.findSpot(place.grid, old) then
			Grid.add(place.grid, old)
		else
			if place.slot then
				place.holder.slots[place.slot] = item
			elseif place.host then
				place.host.mag = item
			else
				place.grid.items[item.uid] = item
			end
			return false, "No hay sitio para lo que llevas puesto"
		end
		h.slots[slot] = item
		return true, nil
	end
	detach(place)
	h.slots[slot] = item
	return true, nil
end

local FAST = { mag = true, ammo = true, med = true }

-- Guarda un objeto suelto en un portador, donde quepa. true si entró entero.
function Inv.stow(holder: any, item: any, skip: any?, except: any?): boolean
	local list = Inv.grids(holder, "me")
	local def = Items.Defs[item.id]
	if not FAST[def.kind] then
		-- Lo que no hace falta a mano va primero a la mochila.
		local order: { [string]: number } = { backpack = 1, rig = 2, pockets = 3, secure = 4 }
		table.sort(list, function(a, b)
			if order[a.slot] ~= order[b.slot] then
				return order[a.slot] < order[b.slot]
			end
			return a.ref < b.ref
		end)
	end
	for _, g in ipairs(list) do
		-- El contenedor seguro solo se usa a mano, y nada entra dentro de sí mismo.
		if
			g.slot ~= "secure"
			and g.grid ~= skip
			and not (except and except.grids and table.find(except.grids, g.grid))
		then
			if Grid.add(g.grid, item) then
				return true
			end
		end
	end
	return false
end

-- Primera ranura libre que acepta el objeto.
function Inv.freeSlot(holder: any, item: any): string?
	local kind = Items.Defs[item.id].slot
	for _, s in ipairs(Items.Slots) do
		if kind and s[2] == kind and not holder.slots[s[1]] then
			return s[1]
		end
	end
	return nil
end

function Inv.equip(ctx: any, uid: string): (boolean, string?)
	local place = Inv.index(ctx).items[uid]
	if not place then
		return false, nil
	end
	local kind = Items.Defs[place.item.id].slot
	if not kind then
		return false, nil
	end
	local slot = Inv.freeSlot(ctx.me, place.item)
	if not slot then
		for _, s in ipairs(Items.Slots) do
			if s[2] == kind then
				slot = s[1]
				break
			end
		end
	end
	return Inv.move(ctx, uid, "me/" .. (slot :: string))
end

-- Traslado rápido (Ctrl + clic): de lo mío a lo abierto a la derecha, o al revés.
function Inv.quick(ctx: any, uid: string): (boolean, string?)
	local place = Inv.index(ctx).items[uid]
	if not place or not Inv.known(ctx, place) or locked(place) then
		return false, nil
	end
	local item = place.item
	local before = item.count
	local ok = false
	if place.side == "me" then
		local open = ctx.stash or ctx.box
		if open then
			ok = Grid.add(open, item)
		elseif ctx.body then
			ok = Inv.stow(ctx.body, item)
		else
			ok = Inv.stow(ctx.me, item, place.grid, item)
		end
	else
		if place.slot or not place.host then
			local slot = Inv.freeSlot(ctx.me, item)
			if slot and slot ~= "secure" then
				return Inv.move(ctx, uid, "me/" .. slot)
			end
		end
		ok = Inv.stow(ctx.me, item)
	end
	if ok then
		-- Grid.add ya lo puso en su sitio nuevo: solo falta soltarlo del viejo.
		detach(place)
		return true, nil
	end
	if item.count < before then
		return true, nil
	end
	return false, "No cabe"
end

-- Parte un montón y deja la mitad en la misma zona.
function Inv.split(ctx: any, uid: string): (boolean, string?)
	local place = Inv.index(ctx).items[uid]
	if not place or not place.grid or place.item.count < 2 or not Inv.known(ctx, place) then
		return false, nil
	end
	local n = place.item.count // 2
	local half = Grid.item(place.item.id, n)
	local x, y, rot = Grid.findSpot(place.grid, half)
	local grid = place.grid
	if not x and place.side == "me" then
		for _, g in ipairs(Inv.grids(ctx.me, "me")) do
			x, y, rot = Grid.findSpot(g.grid, half)
			if x then
				grid = g.grid
				break
			end
		end
	end
	if not x then
		return false, "No hay sitio para partirlo"
	end
	place.item.count -= n
	half.x, half.y, half.rot = x, y, rot
	grid.items[half.uid] = half
	if ctx.seen then
		ctx.seen[half.uid] = true
	end
	return true, nil
end

-- Descarga: al arma le quita el cargador; al cargador, las balas.
function Inv.unload(ctx: any, uid: string): (boolean, string?)
	local place = Inv.index(ctx).items[uid]
	if not place or not Inv.known(ctx, place) then
		return false, nil
	end
	local item = place.item
	local function put(new: any): boolean
		if place.side == "stash" and ctx.stash then
			return Grid.add(ctx.stash, new)
		end
		return Inv.stow(ctx.me, new)
	end
	if item.mag then
		local mag = item.mag
		if not put(mag) then
			return false, "No cabe"
		end
		item.mag = nil
		return true, nil
	end
	if item.rounds and item.rounds > 0 then
		local stack = Items.Defs[item.round].stack
		while item.rounds > 0 do
			local n = math.min(stack, item.rounds)
			local ammo = Grid.item(item.round, n)
			local ok = put(ammo)
			item.rounds -= if ok then n else n - ammo.count
			if not ok then
				return false, "No cabe toda la munición"
			end
		end
		item.round = nil
		return true, nil
	end
	return false, nil
end

-- Saca un objeto del todo (para tirarlo).
function Inv.remove(ctx: any, uid: string): any
	local place = Inv.index(ctx).items[uid]
	if not place or place.side ~= "me" or locked(place) then
		return nil
	end
	detach(place)
	return place.item
end

-- El cargador compatible más lleno del chaleco o los bolsillos.
function Inv.bestMag(holder: any, weapon: string): (any, any)
	local best, grid = nil, nil
	for _, g in ipairs(Inv.grids(holder, "me")) do
		if g.slot == "rig" or g.slot == "pockets" then
			for _, item in pairs(g.grid.items) do
				local m = Items.Defs[item.id].mag
				if m and m.fits == weapon and item.rounds > 0 and (not best or item.rounds > best.rounds) then
					best, grid = item, g.grid
				end
			end
		end
	end
	return best, grid
end

-- Cambia el cargador del arma por otro; el viejo queda donde estaba el nuevo.
function Inv.swapMag(holder: any, weapon: any): boolean
	local new, grid = Inv.bestMag(holder, weapon.id)
	if not new then
		return false
	end
	local old = weapon.mag
	grid.items[new.uid] = nil
	weapon.mag = new
	if old then
		old.x, old.y, old.rot = new.x, new.y, new.rot
		grid.items[old.uid] = old
	end
	return true
end

-- Primer objeto con ese id a mano (chaleco, bolsillos y luego el resto).
function Inv.findId(holder: any, id: string): any
	for _, g in ipairs(Inv.grids(holder, "me")) do
		for _, item in pairs(g.grid.items) do
			if item.id == id then
				return item
			end
		end
	end
	return nil
end

function Inv.count(holder: any, id: string): number
	local n = 0
	Inv.eachIn(holder, function(item)
		if item.id == id then
			n += item.count
		end
	end)
	return n
end

local function worth(item: any): number
	local def = Items.Defs[item.id]
	local part = if def.uses then item.uses / def.uses elseif def.armor then 0.3 + 0.7 * item.dur / def.armor.max else 1
	local v = def.value * item.count * part
	if item.rounds and item.rounds > 0 then
		v += Items.Defs[item.round].value * item.rounds
	end
	return v
end

function Inv.value(what: any): number
	local v = 0
	local function add(item: any)
		v += worth(item)
	end
	if what.slots then
		Inv.eachIn(what, add)
	else
		for _, item in pairs(what.items) do
			Inv.each(item, add)
		end
	end
	return math.floor(v)
end

function Inv.weight(holder: any): number
	local kg = 0
	Inv.eachIn(holder, function(item)
		kg += Items.Defs[item.id].weight * item.count
		if item.rounds and item.rounds > 0 then
			kg += Items.Defs[item.round].weight * item.rounds
		end
	end)
	return kg
end

-- Modelos visibles que lleva puestos.
function Inv.wear(holder: any): { string }
	local out = {}
	for _, slot in ipairs({ "face", "helmet", "headset", "armor", "rig", "backpack" }) do
		local item = holder.slots[slot]
		if item then
			table.insert(out, item.id)
		end
	end
	return out
end

---------------------------------------------------------------- Guardado
function Inv.pack(item: any): any
	local d: any = {
		id = item.id,
		c = item.count,
		u = item.uses,
		d = item.dur,
		n = item.rounds,
		a = item.round,
		x = item.x,
		y = item.y,
		r = item.rot,
	}
	if item.mag then
		d.m = Inv.pack(item.mag)
	end
	if item.grids then
		d.g = {}
		for i, g in ipairs(item.grids) do
			d.g[i] = Inv.packGrid(g)
		end
	end
	return d
end

function Inv.packGrid(grid: any): { any }
	local out = {}
	for _, item in pairs(grid.items) do
		table.insert(out, Inv.pack(item))
	end
	return out
end

-- Descarta lo que ya no existe en el juego y corrige cantidades imposibles.
function Inv.unpack(d: any): any
	local def = type(d) == "table" and Items.Defs[d.id]
	if not def then
		return nil
	end
	local item = Grid.item(
		d.id,
		math.clamp(tonumber(d.c) or 1, 1, def.stack or 1),
		if def.uses then math.clamp(tonumber(d.u) or def.uses, 0, def.uses) else nil
	)
	if def.armor then
		item.dur = math.clamp(tonumber(d.d) or def.armor.max, 0, def.armor.max)
	end
	if def.mag and Items.Defs[d.a] and Items.Defs[d.a].ammo and Items.Defs[d.a].ammo.cal == def.mag.cal then
		item.rounds = math.clamp(tonumber(d.n) or 0, 0, def.mag.cap)
		item.round = d.a
	end
	if def.weapon and d.m then
		local mag = Inv.unpack(d.m)
		if mag and Items.Defs[mag.id].mag and Items.Defs[mag.id].mag.fits == item.id then
			item.mag = mag
		end
	end
	for i, g in ipairs(item.grids or {}) do
		item.grids[i] = Inv.unpackGrid(g.w, g.h, type(d.g) == "table" and d.g[i])
	end
	return item
end

function Inv.unpackGrid(w: number, h: number, data: any): any
	local grid = Grid.new(w, h)
	local loose = {}
	for _, d in ipairs(if type(data) == "table" then data else {}) do
		local item = Inv.unpack(d)
		if item then
			if type(d.x) == "number" and type(d.y) == "number" and Grid.fits(grid, item, d.x, d.y, d.r == true) then
				item.x, item.y, item.rot = d.x, d.y, d.r == true
				grid.items[item.uid] = item
			else
				table.insert(loose, item)
			end
		end
	end
	for _, item in ipairs(loose) do
		Grid.add(grid, item)
	end
	return grid
end

function Inv.packHolder(holder: any, only: string?): any
	local d: any = { s = {}, p = {} }
	for slot, item in pairs(holder.slots) do
		if not only or slot == only then
			d.s[slot] = Inv.pack(item)
		end
	end
	if not only then
		for i, g in ipairs(holder.pockets) do
			d.p[i] = Inv.packGrid(g)
		end
	end
	return d
end

function Inv.unpackHolder(data: any): any
	local h = Inv.holder()
	if type(data) == "table" then
		for slot, d in pairs(if type(data.s) == "table" then data.s else {}) do
			local item = Inv.unpack(d)
			if item and Items.SlotType[slot] == Items.Defs[item.id].slot then
				h.slots[slot] = item
			end
		end
		for i = 1, 4 do
			h.pockets[i] = Inv.unpackGrid(1, 1, type(data.p) == "table" and data.p[i])
		end
	end
	return h
end

return Inv
