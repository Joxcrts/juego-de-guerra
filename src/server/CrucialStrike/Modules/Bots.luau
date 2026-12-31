-- BOTS: saqueadores, contratistas y un jefe con escolta que patrullan, buscan y disparan.
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Config = require(Shared.Config)
local Inv = require(Shared.Inv)
local Models = require(Shared.Models)
local Rig = require(Shared.Rig)
local Core = require(script.Parent.Core)
local Health = require(script.Parent.Health)
local Loadouts = require(script.Parent.Loadouts)
local Loot = require(script.Parent.Loot)
local Weapons = require(script.Parent.Weapons)

local Bots = {}
Bots.onKill = nil :: ((Player, string) -> ())?
local B = Config.Bots
local folder: Folder
local bagsFolder: Instance? = nil

local function say(bot: any, lines: { string }, wait: number)
	if os.clock() > (bot.voice or 0) then
		bot.voice = os.clock() + wait + math.random() * 4
		Core.fx("voice", bot.model, lines[math.random(#lines)])
	end
end

local function visible(bot: any, char: Model, root: BasePart): boolean
	local params = bot.rayParams
	if not params then
		params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		bot.rayParams = params
	end
	bagsFolder = bagsFolder or workspace:FindFirstChild("Bags")
	params.FilterDescendantsInstances = { bot.model, char, folder, bagsFolder or folder }
	local from = bot.root.Position + Vector3.new(0, 1.5, 0)
	return workspace:Raycast(from, root.Position + Vector3.new(0, 0.8, 0) - from, params) == nil
end

-- Encuentra al objetivo visible y devuelve también la distancia al jugador vivo más cercano (para reposo IA).
local function findTarget(bot: any): (Player?, BasePart?, number)
	local best: Player?, bestRoot: BasePart?, bestDist = nil, nil, bot.type.sight
	local nearestAny = 1e6
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local s, char, root = Core.alive(player)
		if s and char and root and s.map == bot.map then
			local diff = root.Position - bot.root.Position
			local d = diff.Magnitude
			if d < nearestAny then
				nearestAny = d
			end
			-- Protección breve al aparecer para que ningún bot dispare en el instante del spawn.
			if s.spawnProtectedUntil and now < s.spawnProtectedUntil then
				continue
			end
			-- Sigilo real por equipo de camuflaje (ghillie / red / casco oliva) y postura (agachado / acostado).
			local slots = s.me and s.me.slots
			local stealth = 1.0
			if slots then
				if slots.armor and slots.armor.id == "ghillie" then
					stealth -= 0.30
				end
				if slots.backpack and slots.backpack.id == "red_camuflaje" then
					stealth -= 0.14
				end
				if slots.helmet and slots.helmet.id == "casco_oliva" then
					stealth -= 0.08
				end
			end
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				if hum.HipHeight < 1.15 then
					stealth *= 0.62
				elseif hum.HipHeight < 1.65 then
					stealth *= 0.80
				end
			end
			local maxSight = bot.type.sight * math.clamp(stealth, 0.32, 1.0)
			-- Ve de frente; por detrás solo te nota si estás muy cerca.
			local front = d > 0.01 and bot.root.CFrame.LookVector:Dot(diff.Unit) > 0.2
			if
				d < math.min(bestDist, maxSight)
				and (front or d < 14 or bot.target == player)
				and visible(bot, char, root)
			then
				best, bestRoot, bestDist = player, root, d
			end
		end
	end
	return best, bestRoot, nearestAny
end

local function walkTo(bot: any, goal: Vector3)
	bot.path = nil
	bot.pathId = (bot.pathId or 0) + 1
	local id = bot.pathId
	task.spawn(function()
		local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(function()
			path:ComputeAsync(bot.root.Position, goal)
		end)
		if bot.pathId == id then
			local points = if ok and path.Status == Enum.PathStatus.Success then path:GetWaypoints() else {}
			bot.path, bot.step, bot.stuck = points, 2, os.clock()
		end
	end)
end

local function follow(bot: any): boolean
	local points = bot.path
	if not points then
		return true -- calculando
	end
	local p = points[bot.step]
	if not p then
		return false
	end
	local flat = (p.Position - bot.root.Position) * Vector3.new(1, 0, 1)
	if flat.Magnitude < 3 then
		bot.step += 1
		bot.stuck = os.clock()
	elseif os.clock() - bot.stuck > 4 then
		return false
	else
		if p.Action == Enum.PathWaypointAction.Jump then
			bot.humanoid.Jump = true
		end
		bot.humanoid:MoveTo(p.Position)
	end
	return true
end

local function face(bot: any, at: Vector3)
	local from = bot.root.Position
	local flat = Vector3.new(at.X, from.Y, at.Z)
	if (flat - from).Magnitude > 0.5 then
		bot.root.CFrame = bot.root.CFrame:Lerp(CFrame.lookAt(from, flat), 0.6)
	end
end

local function burst(bot: any, root: BasePart)
	bot.firing = true
	task.spawn(function()
		local gun = bot.weapon
		for _ = 1, if gun.id == "pm9" then math.random(1, 3) else math.random(2, 5) do
			if bot.dead or not root.Parent or gun.mag.rounds <= 0 then
				break
			end
			local from = bot.root.Position + Vector3.new(0, 1.2, 0) + bot.root.CFrame.LookVector * 1.4
			local aim = CFrame.lookAt(from, root.Position + Vector3.new(0, 0.4, 0))
			local spread = bot.type.spread * (1 + root.AssemblyLinearVelocity.Magnitude / 22)
			local yaw = math.rad((math.random() + math.random() - 1) * spread)
			local pitch = math.rad((math.random() + math.random() - 1) * spread)
			local dir = (aim * CFrame.Angles(pitch, yaw, 0)).LookVector
			gun.mag.rounds -= 1
			Weapons.shoot(bot.model, bot, from, dir, gun.id, bot.round, bot.type.damage)
			task.wait(math.max(bot.type.interval, if gun.id == "pm9" then 0.3 else 0))
		end
		if gun.mag.rounds <= 0 and not bot.dead then
			-- Recarga: usa los cargadores que lleva; si no le quedan, saca uno de reserva.
			task.wait(2.6)
			if not bot.dead then
				if not Inv.swapMag(bot.holder, gun) then
					gun.mag.rounds = 8
				end
				gun.mag.round = gun.mag.round or bot.round
			end
		end
		task.wait(0.5 + math.random() * 1.1)
		bot.firing = false
	end)
end

-- Avisa a los suyos de dónde está el problema.
local function rally(bot: any, at: Vector3)
	for _, other in ipairs(bot.squad or {}) do
		if other ~= bot and not other.dead and not other.target then
			other.alert = at
		end
	end
end

local function think(bot: any, points: { BasePart }): number
	local target, root, nearestAny = findTarget(bot)
	-- Optimización de servidor: si no hay jugadores a menos de 280 studs, el bot entra en reposo ligero.
	if not target and not bot.alert and nearestAny > 280 then
		return 1.25
	end
	local now = os.clock()
	if target and root then
		if bot.target ~= target then
			bot.target, bot.ready = target, now + bot.type.reaction * (0.7 + math.random() * 0.6)
			say(bot, { "contact1", "contact2" }, 6)
			rally(bot, root.Position)
		end
		bot.last, bot.lastTime = root.Position, now
		bot.humanoid.AutoRotate = false
		bot.humanoid:MoveTo(bot.root.Position)
		bot.path = {}
		face(bot, root.Position)
		if now > bot.ready and not bot.firing then
			burst(bot, root)
		end
		return 0.2
	end
	bot.humanoid.AutoRotate = true
	if bot.target or bot.alert then
		-- Perdió de vista al jugador o le han disparado: va a mirar.
		bot.last = bot.alert or bot.last
		bot.target, bot.alert = nil, nil
		bot.hunting = now + 25
		bot.humanoid.WalkSpeed = bot.type.chase
		say(bot, { "search1", "search2" }, 8)
		walkTo(bot, bot.last)
		return 0.22
	end
	if follow(bot) then
		return 0.22
	end
	if bot.hunting and now < bot.hunting then
		local a = math.random() * math.pi * 2
		walkTo(bot, bot.last + Vector3.new(math.cos(a) * 22, 0, math.sin(a) * 22))
		return 0.25
	end
	bot.hunting = nil
	bot.humanoid.WalkSpeed = bot.type.walk
	local leader = bot.leader
	if leader and not leader.dead and leader.root.Parent then
		-- La escolta no se separa del jefe.
		if (leader.root.Position - bot.root.Position).Magnitude > 16 then
			local a = math.random() * math.pi * 2
			walkTo(bot, leader.root.Position + Vector3.new(math.cos(a) * 8, 0, math.sin(a) * 8))
		end
		return 0.35
	end
	if now > (bot.rest or 0) then
		bot.rest = now + 4 + math.random() * 8
		if math.random() < 0.3 then
			say(bot, { "idle1", "idle2" }, 25)
		end
		local pool = bot.zonePoints or points
		walkTo(bot, pool[math.random(#pool)].Position)
	end
	return 0.35
end

-- Filtra puntos de patrulla según zona preferida del tipo de enemigo.
local function zonePool(points: { BasePart }, kind: string): { BasePart }
	local want: { [string]: boolean }? = if kind == "jefe"
		then { militar = true }
		elseif kind == "soldado" then { militar = true, industrial = true, residencial = true }
		else nil
	if not want then
		return points
	end
	local filtered = {}
	for _, pt in ipairs(points) do
		local z = pt:GetAttribute("Zona")
		if type(z) == "string" and want[z] then
			table.insert(filtered, pt)
		end
	end
	return if #filtered > 0 then filtered else points
end

-- Punto de patrulla lejos de los jugadores.
local function quiet(points: { BasePart }): BasePart
	local spot = points[math.random(#points)]
	for _ = 1, 8 do
		local clear = true
		for player in pairs(Core.sessions) do
			local _, _, r = Core.alive(player)
			if r and (r.Position - spot.Position).Magnitude < 90 then
				clear = false
			end
		end
		if clear then
			break
		end
		spot = points[math.random(#points)]
	end
	return spot
end

local function create(map: Instance, points: { BasePart }, kind: string, spot: BasePart, onDeath: () -> ()): any
	local info = B.Types[kind]
	local holder, weapon = Loadouts.enemy(kind)
	local outfits = Models.Outfits[kind]
	local model = Rig.build(outfits[math.random(#outfits)])
	model.Name = info.name
	Rig.dress(model, Inv.wear(holder))
	Rig.arm(model, weapon.id, weapon.mag.id)
	local humanoid = Rig.humanoid(model)
	humanoid.WalkSpeed = info.walk
	if info.scale ~= 1 then
		model:ScaleTo(info.scale)
		humanoid.HipHeight = Rig.HipHeight * info.scale
	end
	local root = model.PrimaryPart :: BasePart
	model:PivotTo(CFrame.new(spot.Position + Vector3.new(math.random(-3, 3), 3.3, math.random(-3, 3))))
	model.Parent = folder
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	local bot: any = {
		model = model,
		root = root,
		humanoid = humanoid,
		map = map,
		path = {},
		step = 1,
		kind = kind,
		zonePoints = zonePool(points, kind),
		type = info,
		title = info.name,
		holder = holder,
		weapon = weapon,
		round = weapon.mag.round,
	}
	local e = Health.register(model, nil, holder, info.health, function(killer)
		bot.dead = true
		if typeof(killer) == "Instance" and killer:IsA("Player") then
			local s = Core.sessions[killer]
			if s then
				s.stats.kills += 1
			end
			if Bots.onKill then
				Bots.onKill(killer, kind)
			end
		end
		if weapon.mag.rounds <= 0 then
			weapon.mag.round = nil
		end
		Loot.corpse(model, info.name, holder)
		onDeath()
	end)
	e.onHurt = function(attacker)
		say(bot, { "hurt1", "hurt2" }, 5)
		local _, _, r = nil, nil, nil
		if typeof(attacker) == "Instance" then
			_, _, r = Core.alive(attacker)
		end
		if r and not bot.target then
			bot.alert = r.Position
			rally(bot, r.Position)
		end
	end
	task.spawn(function()
		task.wait(math.random() * 0.4)
		while not bot.dead and model.Parent do
			local ok, waitTime = pcall(think, bot, points)
			if not ok then
				warn("[CrucialStrike] Error de un enemigo:", waitTime)
				task.wait(0.5)
			else
				task.wait(if type(waitTime) == "number" then waitTime else 0.25)
			end
		end
		if not bot.dead then -- cayó al vacío
			bot.dead = true
			Health.entities[model] = nil
			onDeath()
		end
	end)
	return bot
end

local function single(map: Instance, points: { BasePart }, kind: string)
	local pool = zonePool(points, kind)
	create(map, points, kind, quiet(pool), function()
		task.delay(B.Respawn, single, map, points, kind)
	end)
end

-- El jefe aparece con su escolta; vuelve cuando han caído todos.
local function bossSquad(map: Instance, points: { BasePart })
	if math.random() > B.BossChance then
		task.delay(B.Respawn * 2, bossSquad, map, points)
		return
	end
	local spot = quiet(zonePool(points, "jefe"))
	local squad: { any } = {}
	local left = 1 + B.BossGuards
	local function fallen()
		left -= 1
		if left == 0 then
			task.delay(B.Respawn * 2, bossSquad, map, points)
		end
	end
	local boss = create(map, points, "jefe", spot, fallen)
	table.insert(squad, boss)
	for _ = 1, B.BossGuards do
		local guard = create(map, points, "soldado", spot, fallen)
		guard.leader = boss
		table.insert(squad, guard)
	end
	for _, bot in ipairs(squad) do
		bot.squad = squad
	end
end

function Bots.setupMap(map: Instance)
	folder = workspace:WaitForChild("Bots") :: Folder
	local points = map:WaitForChild("Patrol"):GetChildren() :: any
	if #points == 0 then
		return
	end
	for kind, n in pairs(B.Groups) do
		for _ = 1, n do
			single(map, points, kind)
		end
	end
	bossSquad(map, points)
end

return Bots
