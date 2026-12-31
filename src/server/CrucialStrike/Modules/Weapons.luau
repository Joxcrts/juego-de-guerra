-- WEAPONS: el servidor decide cada disparo, su daño y la munición.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Body = require(Shared.Body)
local Combat = require(Shared.Combat)
local Inv = require(Shared.Inv)
local Items = require(Shared.Items)
local Core = require(script.Parent.Core)
local Gear = require(script.Parent.Gear)
local Health = require(script.Parent.Health)

local Weapons = {}
local shootParams = RaycastParams.new()
shootParams.FilterType = Enum.RaycastFilterType.Exclude
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Include
wallParams.FilterDescendantsInstances = { workspace:WaitForChild("Maps") }
local bagsFolder: Instance? = nil
local botsFolder: Instance? = nil

local function finite(v: any): boolean
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end

-- Lanza la bala y avisa a todos los clientes para que pinten sonido, impacto y sangre.
-- scale: parte del daño que hace (los enemigos pegan menos).
function Weapons.shoot(
	shooter: Model,
	attacker: any,
	origin: Vector3,
	dir: Vector3,
	weapon: string,
	round: string,
	scale: number
)
	local gun, ammo = Items.Defs[weapon].weapon, Items.Defs[round].ammo
	bagsFolder = bagsFolder or workspace:FindFirstChild("Bags")
	botsFolder = botsFolder or workspace:FindFirstChild("Bots")
	-- Las balas de los enemigos no dan a los suyos: sin esto se mataban entre ellos.
	local friends = if typeof(attacker) == "Instance" then nil else botsFolder
	shootParams.FilterDescendantsInstances = { shooter, bagsFolder or shooter, friends }
	local hit = workspace:Raycast(origin, dir * gun.range, shootParams)
	if not hit then
		Core.fxNear(origin, 540, "shot", shooter, origin, origin + dir * gun.range, nil, nil, weapon)
		return
	end
	local victim = Health.find(hit.Instance)
	if victim then
		local rel = hit.Instance.CFrame:PointToObjectSpace(hit.Position)
		local part = Body.fromHit(hit.Instance.Name, rel.Y)
		local face = part == "Head" and rel.Z < -0.25 and rel.Y < 0.14
		local armor = Combat.cover(victim.holder, part, face)
		local damage, through = Combat.resolve(ammo, armor, math.random)
		Core.fxNear(
			origin,
			540,
			"shot",
			shooter,
			origin,
			hit.Position,
			hit.Normal,
			if through then "flesh" else "armor",
			weapon
		)
		Health.damage(victim, part, damage * scale * (0.92 + math.random() * 0.16), attacker, through)
		if victim.player and armor then
			Core.sendInv(victim.player)
		end
	else
		Core.fxNear(origin, 540, "shot", shooter, origin, hit.Position, hit.Normal, hit.Material.Name, weapon)
	end
end

function Weapons.fire(player: Player, origin: any, dir: any)
	local s, char, root = Core.alive(player)
	if not (s and char and root) or not finite(origin) or not finite(dir) or dir.Magnitude < 0.5 then
		return
	end
	local now = os.clock()
	local e = Health.entities[char]
	local item = Gear.weapon(s)
	local mag = item and item.mag
	-- El origen debe estar junto al personaje; la cadencia, dentro de lo que da el arma.
	if
		not e
		or not mag
		or mag.rounds <= 0
		or s.reloading
		or now < (s.busy or 0)
		or now < (s.nextShot or 0) - 0.18
		or (origin - root.Position).Magnitude > 7
	then
		Gear.send(s) -- corrige el contador del cliente
		return
	end
	-- Sin una pared por medio.
	local head = root.Position + Vector3.new(0, 1.2, 0)
	if workspace:Raycast(head, origin - head, wallParams) then
		origin = head
	end
	Health.cancelUse(e)
	local gun = Items.Defs[item.id].weapon
	s.nextShot = math.max(now - 0.03, s.nextShot or 0) + gun.interval
	mag.rounds -= 1
	local round = mag.round
	if mag.rounds <= 0 then
		mag.round = nil
	end
	local ammoDef = round and Items.Defs[round] and Items.Defs[round].ammo
	local pellets = (ammoDef and ammoDef.pellets) or gun.pellets or 1
	local spreadDeg = gun.spread * ((ammoDef and ammoDef.spreadMult) or 1)
	local baseCF = CFrame.lookAt(origin, origin + dir.Unit)
	for _ = 1, pellets do
		local a, r = math.random() * math.pi * 2, math.rad(spreadDeg) * math.sqrt(math.random())
		local aim = baseCF * CFrame.Angles(math.sin(a) * r, math.cos(a) * r, 0)
		Weapons.shoot(char, player, origin, aim.LookVector, item.id, round, 1)
	end
end

function Weapons.reload(player: Player)
	local s, char = Core.alive(player)
	local item = s and Gear.weapon(s)
	if not (s and char and item) or s.reloading or os.clock() < (s.busy or 0) then
		return
	end
	local e = Health.entities[char]
	if not e or e.using then
		return
	end
	local best = Inv.bestMag(s.me, item.id)
	if not best then
		Core.notice(player, "No tienes cargadores con balas en el chaleco ni en los bolsillos")
		return
	elseif item.mag and item.mag.rounds >= best.rounds then
		Core.notice(player, "El cargador puesto es el más lleno")
		return
	end
	local token = { weapon = item }
	s.reloading = token
	local time = Items.Defs[item.id].weapon.reload
	Core.send(player, "reload", time)
	task.delay(time, function()
		if s.reloading ~= token then
			return
		end
		s.reloading = nil
		if s.state == "raid" and not e.done and Gear.weapon(s) == item then
			Inv.swapMag(s.me, item)
			Gear.refresh(s)
			Gear.send(s, true)
			Core.sendInv(player)
		end
	end)
end

-- Cambia de arma: "primary", "secondary" u "holster".
function Weapons.swap(player: Player, slot: any)
	local s, char = Core.alive(player)
	if not (s and char) or not table.find(Gear.Order, slot) or s.weapon == slot or not s.me.slots[slot] then
		return
	end
	Health.cancelUse(Health.entities[char])
	s.reloading = nil
	Core.send(player, "reload", nil)
	s.weapon = slot
	s.nextShot = os.clock() + 0.45
	Gear.refresh(s)
end

return Weapons
