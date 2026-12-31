-- GRID: inventario por casillas. Lógica pura; el servidor es el único que la modifica.
local Items = require(script.Parent.Items)

local Grid = {}
local nextUid = 0

function Grid.new(w: number, h: number)
	return { w = w, h = h, items = {} :: { [string]: any } }
end

function Grid.item(id: string, count: number?, uses: number?): any
	local def = assert(Items.Defs[id], "Objeto desconocido: " .. tostring(id))
	nextUid += 1
	local item: any =
		{ uid = "i" .. nextUid, id = id, count = count or 1, uses = uses or def.uses, x = 1, y = 1, rot = false }
	if def.armor then
		item.dur = def.armor.max
	elseif def.mag then
		item.rounds = 0
	end
	if def.grids then
		item.grids = {}
		for _, g in ipairs(def.grids) do
			table.insert(item.grids, Grid.new(g[1], g[2]))
		end
	end
	return item
end

function Grid.size(item: any, rot: boolean?): (number, number)
	local def = Items.Defs[item.id]
	local r = if rot == nil then item.rot else rot
	if r then
		return def.h, def.w
	end
	return def.w, def.h
end

-- Devuelve si cabe y, si no, el objeto que estorba.
function Grid.fits(grid: any, item: any, x: number, y: number, rot: boolean): (boolean, any)
	local w, h = Grid.size(item, rot)
	if x < 1 or y < 1 or x + w - 1 > grid.w or y + h - 1 > grid.h then
		return false, nil
	end
	for uid, other in pairs(grid.items) do
		if uid ~= item.uid then
			local ow, oh = Grid.size(other)
			if x < other.x + ow and other.x < x + w and y < other.y + oh and other.y < y + h then
				return false, other
			end
		end
	end
	return true, nil
end

function Grid.findSpot(grid: any, item: any): (number?, number?, boolean?)
	for _, rot in ipairs({ false, true }) do
		for y = 1, grid.h do
			for x = 1, grid.w do
				if Grid.fits(grid, item, x, y, rot) then
					return x, y, rot
				end
			end
		end
	end
	return nil, nil, nil
end

function Grid.merge(into: any, item: any): boolean
	local max = Items.Defs[item.id].stack
	if not max or into.id ~= item.id then
		return false
	end
	local n = math.min(max - into.count, item.count)
	if n <= 0 then
		return false
	end
	into.count += n
	item.count -= n
	return true
end

-- Mete el objeto donde quepa. true si entró entero; si no, item.count es lo que sobró.
function Grid.add(grid: any, item: any): boolean
	for _, other in pairs(grid.items) do
		if item.count > 0 then
			Grid.merge(other, item)
		end
	end
	if item.count <= 0 then
		return true
	end
	local x, y, rot = Grid.findSpot(grid, item)
	if not x then
		return false
	end
	item.x, item.y, item.rot = x, y, rot
	grid.items[item.uid] = item
	return true
end

-- Mueve un objeto a una casilla concreta (o lo junta con un montón igual).
function Grid.move(from: any, to: any, uid: string, x: number, y: number, rot: boolean): boolean
	local item = from.items[uid]
	if not item then
		return false
	end
	local ok, blocker = Grid.fits(to, item, x, y, rot)
	if ok then
		from.items[uid] = nil
		item.x, item.y, item.rot = x, y, rot
		to.items[uid] = item
		return true
	end
	if blocker and Grid.merge(blocker, item) then
		if item.count <= 0 then
			from.items[uid] = nil
		end
		return true
	end
	return false
end

return Grid
