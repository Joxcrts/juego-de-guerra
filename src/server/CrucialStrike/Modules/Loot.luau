-- LOOT: contenedores del mapa, cuerpos, bolsas, registro objeto a objeto y traslados.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Config = require(Shared.Config)
local Grid = require(Shared.Grid)
local Inv = require(Shared.Inv)
local Items = require(Shared.Items)
local Core = require(script.Parent.Core)
local Gear = require(script.Parent.Gear)
local Loadouts = require(script.Parent.Loadouts)

local Loot = {}

local function push(c: any)
	for player in pairs(c.viewers) do
		Core.sendInv(player)
	end
end

function Loot.close(player: Player)
	local s = Core.sessions[player]
	local c = s and s.open
	if c then
		s.open, s.searching = nil, nil
		c.viewers[player] = nil
		Core.sendInv(player)
	end
end

local function near(player: Player, c: any): boolean
	local _, _, root = Core.alive(player)
	return root ~= nil
		and c.part.Parent ~= nil
		and (root.Position - c.part.Position).Magnitude <= Config.Raid.LootDistance
end

-- Siguiente objeto sin registrar, en orden de lectura.
local function unseen(c: any, seen: any): any
	local grids = {}
	if c.holder then
		for _, g in ipairs(Inv.grids(c.holder, "body")) do
			if g.slot ~= "secure" then
				table.insert(grids, g.grid)
			end
		end
	else
		grids[1] = c.grid
	end
	for _, grid in ipairs(grids) do
		local pick = nil
		for _, item in pairs(grid.items) do
			local missing = nil
			Inv.each(item, function(i)
				if not seen[i.uid] and not missing and i ~= item.mag then
					missing = i
				end
			end)
			if missing and (not pick or item.y * 100 + item.x < pick.order) then
				pick = { item = missing, order = item.y * 100 + item.x }
			end
		end
		if pick then
			return pick.item
		end
	end
	return nil
end

function Loot.open(player: Player, c: any)
	local s = Core.alive(player)
	if not s or not near(player, c) then
		return
	end
	Loot.close(player)
	s.open = c
	c.viewers[player] = true
	c.seen[player] = c.seen[player] or {}
	Core.send(player, "open")
	Core.sendInv(player)
	-- Registra los objetos uno a uno, como al rebuscar.
	task.spawn(function()
		while s.open == c do
			if not near(player, c) then
				Loot.close(player)
				return
			end
			local seen = c.seen[player]
			local pick = unseen(c, seen)
			if s.searching ~= (pick and pick.uid) then
				s.searching = pick and pick.uid
				Core.sendInv(player)
			end
			task.wait(if pick then Config.Raid.SearchTime * (0.8 + math.random() * 0.5) else 0.4)
			if pick and s.open == c then
				seen[pick.uid] = true
				if pick.mag then
					seen[pick.mag.uid] = true
				end
			end
		end
	end)
end

local function create(part: BasePart, title: string, data: any): any
	local c: any = { part = part, title = title, grid = data.grid, holder = data.holder, viewers = {}, seen = {} }
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = title
	prompt.ActionText = if data.holder then "Registrar cuerpo" else "Registrar"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		Loot.open(player, c)
	end)
	return c
end

local function expire(c: any, time: number, what: Instance)
	task.delay(time, function()
		for player in pairs(table.clone(c.viewers)) do
			Loot.close(player)
		end
		-- El cuerpo de un jugador cambia de modelo al volver al menú.
		local target = c.part:FindFirstAncestorOfClass("Model") or what
		target:Destroy()
	end)
end

local function fill(c: any, kind: string)
	c.grid.items = {}
	c.seen = {}
	for _, r in ipairs(Items.roll(kind, math.random)) do
		Grid.add(c.grid, Loadouts.found(r.id, r.count))
	end
end

-- Planificador centralizado para rellenar contenedores (un solo bucle en lugar de decenas de hilos).
local containers: { { c: any, kind: string, nextRefill: number } } = {}
local refillRunning = false
local function ensureRefillLoop()
	if refillRunning then
		return
	end
	refillRunning = true
	task.spawn(function()
		while true do
			task.wait(15)
			local now = os.clock()
			for _, entry in ipairs(containers) do
				if now >= entry.nextRefill then
					entry.nextRefill = now + Config.Raid.LootRefill
					if next(entry.c.viewers) == nil then
						fill(entry.c, entry.kind)
					end
				end
			end
		end
	end)
end

function Loot.setupMap(map: Instance)
	local now = os.clock()
	for _, part in ipairs(map:WaitForChild("Loot"):GetChildren()) do
		local def = Items.Loot[part.Name]
		if def and part:IsA("BasePart") then
			local c = create(part, def.title, { grid = Grid.new(def.w, def.h) })
			fill(c, part.Name)
			table.insert(
				containers,
				{ c = c, kind = part.Name, nextRefill = now + Config.Raid.LootRefill + math.random() * 60 }
			)
		elseif part:IsA("BasePart") then
			warn("[CrucialStrike] Tipo de loot desconocido:", part.Name)
		end
	end
	-- Puntos de saqueo aleatorios (LootSpawns): al iniciar la partida solo se activan según probabilidad;
	-- los que no salen se destruyen para no dejar cajas falsas ni saturar el mapa.
	local spawns = map:FindFirstChild("LootSpawns")
	if spawns then
		for _, part in ipairs(spawns:GetChildren()) do
			if part:IsA("BasePart") then
				local kind = part:GetAttribute("kind")
				local rawChance = part:GetAttribute("chance")
				local chance = if type(rawChance) == "number" then rawChance else 0.6
				local def = if type(kind) == "string" then Items.Loot[kind] else nil
				if def and math.random() <= chance then
					part.Name = kind :: string
					local c = create(part, def.title, { grid = Grid.new(def.w, def.h) })
					fill(c, kind :: string)
					table.insert(
						containers,
						{ c = c, kind = kind :: string, nextRefill = now + Config.Raid.LootRefill + math.random() * 60 }
					)
				else
					part:Destroy()
				end
			end
		end
	end
	ensureRefillLoop()
end

-- Un muerto se queda en el suelo con todo su equipo puesto.
function Loot.corpse(model: Model, title: string, holder: any)
	model.Parent = workspace:FindFirstChild("Bags") or workspace
	local part = (model:FindFirstChild("UpperTorso") or model.PrimaryPart) :: BasePart
	expire(create(part, title, { holder = holder }), Config.Bots.BodyLife, model)
end

local dropRayParams = RaycastParams.new()
dropRayParams.FilterType = Enum.RaycastFilterType.Include

-- Bolsa con lo que alguien tira.
local function bag(position: Vector3, item: any)
	local dropFilter: { Instance } = { workspace.Terrain, workspace:WaitForChild("Maps") }
	local me = workspace:FindFirstChild("MapExpansion")
	if me then
		table.insert(dropFilter, me)
	end
	local ts = workspace:FindFirstChild("TacticalStructures")
	if ts then
		table.insert(dropFilter, ts)
	end
	dropRayParams.FilterDescendantsInstances = dropFilter
	local hit = workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, -60, 0), dropRayParams)
	local part = Instance.new("Part")
	part.Name = "Bolsa"
	part.Size = Vector3.new(1.8, 0.8, 1.2)
	part.Color = Color3.fromRGB(58, 62, 48)
	part.Material = Enum.Material.Fabric
	part.Anchored = true
	part.CanCollide = false
	part.CFrame = CFrame.new((if hit then hit.Position else position) + Vector3.new(0, 0.4, 0))
		* CFrame.Angles(0, math.random() * 6, 0)
	part.Parent = workspace:FindFirstChild("Bags") or workspace
	local w, h = Grid.size(item)
	local grid = Grid.new(math.max(3, w), math.max(3, h))
	Grid.add(grid, item)
	expire(create(part, "Bolsa", { grid = grid }), Config.Raid.BagLife, part)
end

---------------------------------------------------------------- Acciones del jugador
local function context(player: Player, s: any): any
	local ctx: any = { me = s.me }
	if s.state == "menu" then
		ctx.stash = s.stash
	elseif s.open and near(player, s.open) then
		ctx.box, ctx.body, ctx.seen = s.open.grid, s.open.holder, s.open.seen[player]
	end
	return ctx
end

-- Muerto, cambiando de pantalla, recargando o llenando un cargador: el equipo no se toca.
local function busy(player: Player, s: any): boolean
	if s.state == "menu" then
		return false
	end
	return Core.alive(player) == nil or s.reloading ~= nil or os.clock() < (s.busy or 0)
end

-- Ejecuta una acción de inventario y reparte el resultado.
local function act(player: Player, uid: any, f: (any) -> (boolean, string?))
	local s = Core.sessions[player]
	if not s or type(uid) ~= "string" then
		return
	end
	if busy(player, s) then
		Core.sendInv(player)
		return
	end
	local ctx = context(player, s)
	local place = Inv.index(ctx).items[uid]
	if not place then
		Core.sendInv(player)
		return
	end
	Inv.loaded = 0
	local ok, why = f(ctx)
	if why then
		Core.notice(player, why)
	end
	if ok then
		if ctx.seen then
			Inv.each(place.item, function(i)
				ctx.seen[i.uid] = true
			end)
		end
		if s.state == "raid" and Inv.loaded > 1 then
			local time = Inv.loaded * Config.LoadRound
			s.busy = os.clock() + time
			Core.send(player, "loading", time)
		end
		if s.state == "menu" then
			s.dirty = true
		end
		Gear.refresh(s)
	end
	if s.open then
		push(s.open)
	else
		Core.sendInv(player)
	end
end

local function cell(v: any): boolean
	return type(v) == "number" and v % 1 == 0 and v >= 1 and v < 100
end

function Loot.move(player: Player, uid: any, target: any, x: any, y: any, rot: any)
	if type(target) ~= "string" or #target > 40 or (x ~= nil and not (cell(x) and cell(y))) then
		return
	end
	act(player, uid, function(ctx)
		return Inv.move(ctx, uid, target, x, y, rot == true)
	end)
end

function Loot.quick(player: Player, uid: any)
	act(player, uid, function(ctx)
		return Inv.quick(ctx, uid)
	end)
end

function Loot.equip(player: Player, uid: any)
	act(player, uid, function(ctx)
		return Inv.equip(ctx, uid)
	end)
end

function Loot.split(player: Player, uid: any)
	act(player, uid, function(ctx)
		return Inv.split(ctx, uid)
	end)
end

function Loot.unload(player: Player, uid: any)
	act(player, uid, function(ctx)
		return Inv.unload(ctx, uid)
	end)
end

-- Botón "Equipar rápido" del menú.
function Loot.kit(player: Player)
	local s = Core.sessions[player]
	if s and s.state == "menu" then
		Loadouts.quick(s.stash, s.me)
		s.dirty = true
		Core.sendInv(player)
	end
end

function Loot.drop(player: Player, uid: any)
	local _, _, root = Core.alive(player)
	if not root then
		return
	end
	act(player, uid, function(ctx)
		local item = Inv.remove(ctx, uid)
		if item then
			bag(root.Position + root.CFrame.LookVector * 2.5, item)
		end
		return item ~= nil, nil
	end)
end

return Loot
