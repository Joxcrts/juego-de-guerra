local Players = game:GetService("Players")
-- CORE: sesiones de jugadores, mensajes al cliente y guardado.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Config = require(Shared.Config)
local Grid = require(Shared.Grid)
local Inv = require(Shared.Inv)
local Quests = require(Shared.Quests)
local Loadouts = require(script.Parent.Loadouts)

local Core = {}
Core.Remotes = Shared:WaitForChild("Remotes")
Core.sessions = {} :: { [Player]: any }

local store: any = nil
pcall(function()
	store = DataStoreService:GetDataStore("CrucialStrike_v2")
end)

local function key(player: Player): string
	return "jugador_" .. player.UserId
end

function Core.send(player: Player, kind: string, data: any)
	Core.Remotes.State:FireClient(player, kind, data)
end

function Core.fx(kind: string, ...: any)
	Core.Remotes.Fx:FireAllClients(kind, ...)
end

function Core.fxNear(origin: Vector3, maxDist: number, kind: string, ...: any)
	local maxSq = maxDist * maxDist
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local d = root.Position - origin
			if (d.X * d.X + d.Y * d.Y + d.Z * d.Z) <= maxSq then
				Core.Remotes.Fx:FireClient(p, kind, ...)
			end
		end
	end
end

function Core.notice(player: Player, text: string)
	Core.send(player, "notice", text)
end

-- Vista de un objeto para el cliente. seen: lo registrado; lo demás viaja sin decir qué es.
local viewGrid: (any, any) -> any
local function viewItem(item: any, seen: any, slot: boolean?): any
	if seen and not slot and not seen[item.uid] then
		local w, h = Grid.size(item)
		return { uid = item.uid, hidden = true, w = w, h = h, x = item.x, y = item.y }
	end
	local v: any = {
		uid = item.uid,
		id = item.id,
		count = item.count,
		uses = item.uses,
		dur = item.dur,
		rounds = item.rounds,
		round = item.round,
		x = item.x,
		y = item.y,
		rot = item.rot,
	}
	if item.mag then
		v.mag = viewItem(item.mag, nil)
	end
	if item.grids then
		v.grids = {}
		for i, g in ipairs(item.grids) do
			v.grids[i] = viewGrid(g, seen)
		end
	end
	return v
end

function viewGrid(grid: any, seen: any): any
	local items = {}
	for _, item in pairs(grid.items) do
		table.insert(items, viewItem(item, seen))
	end
	return { w = grid.w, h = grid.h, items = items }
end

local function viewHolder(holder: any, seen: any, withSecure: boolean): any
	local v = { slots = {}, pockets = {} }
	for slot, item in pairs(holder.slots) do
		if slot ~= "secure" or withSecure then
			v.slots[slot] = viewItem(item, seen, true)
		end
	end
	for i, g in ipairs(holder.pockets) do
		v.pockets[i] = viewGrid(g, seen)
	end
	return v
end

-- Todo lo que se ve en la pantalla de inventario.
function Core.sendInv(player: Player)
	local s = Core.sessions[player]
	if not s then
		return
	end
	local data: any = { me = viewHolder(s.me, nil, true), weight = Inv.weight(s.me), weapon = s.weapon }
	local c = s.open
	if s.state == "menu" then
		data.right = { kind = "stash", title = "Alijo", grid = viewGrid(s.stash, nil) }
	elseif c then
		local seen = c.seen[player]
		if c.holder then
			data.right = { kind = "body", title = c.title, holder = viewHolder(c.holder, seen, false) }
		else
			data.right = { kind = "box", title = c.title, grid = viewGrid(c.grid, seen) }
		end
		data.right.searching = s.searching
	end
	Core.send(player, "inv", data)
end

function Core.sendProfile(player: Player)
	local s = Core.sessions[player]
	if not s then
		return
	end
	Core.send(player, "profile", {
		money = s.money or 0,
		quests = s.quests or {},
		passes = s.passes or {},
		value = Inv.value(s.stash) + Inv.value(s.me),
		stats = s.stats,
	})
end

function Core.sendMenu(player: Player)
	local s = Core.sessions[player]
	if not s then
		return
	end
	local maps = {}
	for _, map in ipairs(workspace:WaitForChild("Maps"):GetChildren()) do
		table.insert(maps, map.Name)
	end
	Core.sendInv(player)
	Core.send(player, "menu", {
		maps = maps,
		stats = s.stats,
		value = Inv.value(s.stash) + Inv.value(s.me),
		money = s.money or 0,
		quests = s.quests or {},
		passes = s.passes or {},
		saved = s.canSave,
		vitals = s.vitals,
	})
end

local function secure(holder: any)
	holder.slots.secure = holder.slots.secure or Grid.item("funda")
end
Core.secure = secure

function Core.load(player: Player)
	local data: any, ok = nil, false
	if store then
		for attempt = 1, 3 do
			local success, result = pcall(function()
				return store:GetAsync(key(player))
			end)
			if success then
				ok, data = true, result
				break
			end
			if attempt < 3 then
				task.wait(1)
			end
		end
	end
	if not player.Parent then
		return
	end
	local s: any = {
		player = player,
		state = "menu",
		canSave = ok, -- si la lectura falla no se guarda, para no borrar el progreso
		money = Quests.StartMoney,
		quests = {},
		passes = {},
		receipts = {},
		stats = { raids = 0, extracts = 0, kills = 0 },
		vitals = { energy = 100, water = 100 },
	}
	if type(data) == "table" then
		local stashH = Config.Stash.h
		if type(data.passes) == "table" then
			for pid, owned in pairs(data.passes) do
				if type(pid) == "string" and owned == true then
					s.passes[pid] = true
				end
			end
			if s.passes.vip_stash then
				stashH = math.max(stashH, 50)
			end
		end
		if type(data.receipts) == "table" then
			for rid, ts in pairs(data.receipts) do
				if type(rid) == "string" then
					s.receipts[rid] = ts
				end
			end
		end
		s.stash = Inv.unpackGrid(Config.Stash.w, stashH, data.stash)
		s.me = Inv.unpackHolder(data.me)
		s.money = if type(data.money) == "number" then math.max(0, math.floor(data.money)) else Quests.StartMoney
		if type(data.quests) == "table" then
			for qid, qst in pairs(data.quests) do
				if type(qid) == "string" and type(qst) == "table" then
					s.quests[qid] =
						{ progress = math.max(0, tonumber(qst.progress) or 0), claimed = qst.claimed == true }
				end
			end
		end
		for k in pairs(s.stats) do
			s.stats[k] = tonumber(type(data.stats) == "table" and data.stats[k]) or 0
		end
		for k in pairs(s.vitals) do
			s.vitals[k] = math.clamp(tonumber(type(data.vitals) == "table" and data.vitals[k]) or 100, 0, 100)
		end
	else
		s.stash = Grid.new(Config.Stash.w, Config.Stash.h)
		s.me = Inv.holder()
		Loadouts.starter(s.stash, s.me)
	end
	secure(s.me)
	Core.sessions[player] = s
	Core.sendMenu(player)
end

-- En incursión solo se guarda el contenedor seguro: si te desconectas, pierdes el resto.
function Core.save(s: any, keepGear: boolean?)
	if not (store and s.canSave) then
		return
	end
	local all = keepGear or s.state == "menu"
	local data = {
		stash = Inv.packGrid(s.stash),
		me = Inv.packHolder(s.me, if all then nil else "secure"),
		money = s.money or 0,
		quests = s.quests or {},
		passes = s.passes or {},
		receipts = s.receipts or {},
		stats = s.stats,
		vitals = s.vitals,
	}
	local ok, err = pcall(function()
		store:UpdateAsync(key(s.player), function()
			return data
		end)
	end)
	if not ok then
		warn("[CrucialStrike] No se pudo guardar:", err)
	end
end

-- Cierre del servidor: no es culpa del jugador, así que conserva el equipo.
function Core.saveAll()
	local pending = 0
	for _, s in pairs(Core.sessions) do
		pending += 1
		task.spawn(function()
			Core.save(s, true)
			pending -= 1
		end)
	end
	local limit = os.clock() + 25
	while pending > 0 and os.clock() < limit do
		task.wait(0.1)
	end
end

-- El personaje del jugador si está vivo y en incursión.
function Core.alive(player: Player): (any, Model?, BasePart?)
	local s = Core.sessions[player]
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if s and s.state == "raid" and s.health and not s.health.dead and char and root then
		return s, char, root :: BasePart
	end
	return nil, nil, nil
end

return Core
