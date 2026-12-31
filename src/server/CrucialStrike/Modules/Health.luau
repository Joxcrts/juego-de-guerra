-- HEALTH: aplica el sistema de Body a personajes (jugadores y enemigos).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Body = require(Shared.Body)
local Config = require(Shared.Config)
local Inv = require(Shared.Inv)
local Items = require(Shared.Items)
local Core = require(script.Parent.Core)

local Health = {}
Health.entities = {} :: { [Model]: any }

local function publish(e: any)
	local total, max = Body.total(e.body)
	if not e.body.dead then
		e.humanoid.Health = math.max(1, total / max * e.humanoid.MaxHealth)
	end
	local bleed = 0
	for _, p in pairs(e.body.parts) do
		bleed = math.max(bleed, if p.heavy then 2 elseif p.light then 1 else 0)
	end
	local speed, sway = Body.effects(e.body, os.clock())
	if e.using then
		speed *= 0.5
	end
	e.model:SetAttribute("Bleed", bleed)
	e.model:SetAttribute("Speed", speed)
	e.model:SetAttribute("Sway", sway)
	e.model:SetAttribute("Pain", Body.pain(e.body, os.clock()))
	if e.player then
		Core.send(e.player, "health", {
			parts = e.body.parts,
			painless = math.max(0, e.body.painless - os.clock()),
			energy = e.body.energy,
			water = e.body.water,
		})
	end
end
Health.publish = publish

-- Convierte el cuerpo en un muñeco de trapo.
local function ragdoll(e: any)
	for _, j in ipairs(e.model:GetDescendants()) do
		if j:IsA("Motor6D") and j.Part0 and j.Part1 and j.Part0.Name ~= "HumanoidRootPart" then
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.CFrame, b.CFrame = j.C0, j.C1
			a.Parent, b.Parent = j.Part0, j.Part1
			local socket = Instance.new("BallSocketConstraint")
			socket.Attachment0, socket.Attachment1 = a, b
			socket.LimitsEnabled = true
			socket.UpperAngle = 55
			socket.Parent = j.Part0
			j.Part1.CanCollide = true
			j.Enabled = false
		elseif j:IsA("AnimationConstraint") then
			j.Enabled = false
		end
	end
	local root = e.model:FindFirstChild("HumanoidRootPart")
	if root then
		root.CanCollide = false
	end
	local hips = e.model:FindFirstChild("LowerTorso")
	if hips then
		hips.CanCollide = true -- sostiene la raíz para que no se cuele bajo el mapa
	end
end

local function die(e: any, killer: any)
	if e.done then
		return
	end
	e.done = true
	e.body.dead = true
	Health.entities[e.model] = nil
	e.model:SetAttribute("Bleed", 0)
	e.humanoid.Health = 0
	e.humanoid.PlatformStand = true
	ragdoll(e)
	Core.fx("death", e.model, e.lastPart == "Head")
	e.onDeath(killer)
end

-- holder: equipo que lleva (para el blindaje). scale: vida respecto a la normal.
function Health.register(model: Model, player: Player?, holder: any, scale: number, onDeath: (any) -> ()): any
	local humanoid = model:WaitForChild("Humanoid") :: Humanoid
	humanoid.BreakJointsOnDeath = false
	humanoid.MaxHealth = 100
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local e = {
		model = model,
		humanoid = humanoid,
		player = player,
		holder = holder,
		body = Body.new(scale),
		onDeath = onDeath,
	}
	Health.entities[model] = e
	humanoid.Died:Connect(function()
		die(e, e.lastAttacker)
	end)
	publish(e)
	return e
end

function Health.find(part: Instance): any
	local node: Instance? = part
	while node and node ~= workspace do
		local e = Health.entities[node :: any]
		if e then
			return e
		end
		node = node.Parent
	end
	return nil
end

-- wound = false si el blindaje paró la bala: duele, pero no abre heridas.
function Health.damage(e: any, part: string, amount: number, attacker: any, wound: boolean?)
	if e.done then
		return
	end
	e.lastAttacker = attacker or e.lastAttacker
	e.lastPart = part
	Body.damage(
		e.body,
		part,
		amount,
		if wound == false
			then function()
				return 1
			end
			else math.random
	)
	if e.player then
		Core.send(e.player, "hurt", { part = part, amount = amount })
	end
	if e.onHurt then
		e.onHurt(attacker)
	end
	if e.body.dead then
		die(e, attacker)
	else
		publish(e)
	end
end

function Health.cancelUse(e: any)
	if e and e.using then
		e.using = nil
		if e.player then
			Core.send(e.player, "using", nil)
		end
		publish(e)
	end
end

-- Un jugador usa un objeto de curación, comida o bebida que lleva encima.
function Health.use(player: Player, uid: string, part: string?)
	local s, char = Core.alive(player)
	local e = char and Health.entities[char]
	local place = s and Inv.index({ me = s.me }).items[uid]
	if not (e and place) or e.using or s.reloading or os.clock() < (s.busy or 0) then
		return
	end
	local item = place.item
	local def = Items.Defs[item.id]
	if def.kind ~= "med" and def.kind ~= "food" then
		return
	end
	local target = part or Body.bestPart(e.body, item)
	if target and part and not Body.canTreat(e.body, part, item) then
		target = nil
	end
	if not target then
		Core.notice(player, if def.food then "No te hace falta ahora" else "Ahora mismo no te sirve: " .. def.name)
		return
	end
	local token = {}
	e.using = token
	publish(e)
	local function show(time: number, healing: boolean?)
		Core.send(player, "using", {
			name = def.name,
			part = if def.food or def.painkiller then nil else Body.Names[target],
			time = time,
			healing = healing,
		})
	end
	-- Sigue siendo suyo y nadie ha cancelado.
	local function valid(): boolean
		return e.using == token and not e.done and s.state == "raid" and Inv.index({ me = s.me }).items[uid] ~= nil
	end
	show(def.time)
	task.spawn(function()
		task.wait(def.time)
		if valid() then
			Body.treat(e.body, target, item, os.clock())
			publish(e)
			-- El botiquín sigue curando hasta que se gasta, terminas o cancelas con X.
			while def.heal and item.uses > 0 do
				local p = e.body.parts[target]
				if p.hp > 0 and p.hp < p.max then
					show(math.min(p.max - p.hp, item.uses) / def.rate, true)
					local more = true
					while more do
						task.wait(0.25)
						if not valid() then
							break
						end
						more = Body.mend(e.body, target, item, 0.25)
						publish(e)
					end
				end
				if not valid() or part then
					break
				end
				local following = Body.bestPart(e.body, item)
				if not following then
					break
				end
				target = following
				Body.treat(e.body, target, item, os.clock())
				if e.body.parts[target].hp >= e.body.parts[target].max then
					task.wait(0.4)
					if not valid() then
						break
					end
				end
			end
		end
		if item.uses <= 0 then
			local left = Inv.index({ me = s.me }).items[uid]
			if left and left.grid then
				left.grid.items[uid] = nil
			end
		end
		if e.using == token then
			e.using = nil
			Core.send(player, "using", nil)
			if not e.done then
				publish(e)
			end
		end
		if s.state == "raid" then
			Core.sendInv(player)
		end
	end)
end

-- Hemorragias y caídas.
function Health.start()
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, e in pairs(table.clone(Health.entities)) do
				if not e.done then
					local calm = os.clock() < e.body.painless
					local hungry = false
					if e.player then
						local root = e.model:FindFirstChild("HumanoidRootPart")
						local fast = root ~= nil and root.AssemblyLinearVelocity.Magnitude > 12
						hungry = Body.metabolism(e.body, 0.5, if fast then 1.8 else 1, Config.Survival)
						e.beat = (e.beat or 0) + 1
						hungry = hungry or e.beat % 12 == 0 -- refresca energía e hidratación cada 6 s
					end
					if Body.tick(e.body, 0.5) or hungry or calm ~= e.calm then
						e.calm = calm
						if e.body.dead then
							die(e, e.lastAttacker)
						else
							publish(e)
						end
					end
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.05)
			for _, player in ipairs(Players:GetPlayers()) do
				local _, char, root = Core.alive(player)
				local e = char and Health.entities[char]
				if e and root then
					local vy = root.AssemblyLinearVelocity.Y
					local last = e.fall or 0
					e.fall = if vy > -8 then 0 else math.min(last, vy) -- la mayor velocidad de la caída: el frenazo puede llegar en dos lecturas
					if last < -62 and vy > -8 then
						local dmg = (-last - 62) * 1.3 + 8
						for _, leg in ipairs({ "LeftLeg", "RightLeg" }) do
							if not e.done then
								e.body.parts[leg].fracture = e.body.parts[leg].fracture or dmg > 22
								Health.damage(e, leg, dmg, nil)
							end
						end
					end
				end
			end
		end
	end)
end

return Health
