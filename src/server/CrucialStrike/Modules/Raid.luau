-- RAID: entrar en un mapa, extraer, morir y volver al menú.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Config = require(Shared.Config)
local Inv = require(Shared.Inv)
local Models = require(Shared.Models)
local Rig = require(Shared.Rig)
local Core = require(script.Parent.Core)
local Gear = require(script.Parent.Gear)
local Health = require(script.Parent.Health)
local Loadouts = require(script.Parent.Loadouts)
local Loot = require(script.Parent.Loot)

local Raid = {}
Raid.onExtract = nil :: ((Player, string, number) -> ())?
Raid.onPlayerKill = nil :: ((Player, Player) -> ())?

-- Historial de spawns usados para evitar repetir puntos de aparición o líneas de visión entre jugadores.
local usedSpawns: { [BasePart]: number } = {}
local SPAWN_COOLDOWN = 120
local mapRayParams = RaycastParams.new()
mapRayParams.FilterType = Enum.RaycastFilterType.Include
mapRayParams.FilterDescendantsInstances = { workspace:WaitForChild("Maps") }

-- Comprueba si existe línea de visión directa sin muros/obstáculos entre dos posiciones a altura de ojos.
local function hasLineOfSight(posA: Vector3, posB: Vector3): boolean
	local eyeA = posA + Vector3.new(0, 4.5, 0)
	local eyeB = posB + Vector3.new(0, 4.5, 0)
	local diff = eyeB - eyeA
	if diff.Magnitude < 2 then
		return true
	end
	return workspace:Raycast(eyeA, diff, mapRayParams) == nil
end

-- Selecciona un spawn único, oculto (sin línea de visión hacia ningún jugador) y lo más alejado posible.
local function pickHiddenSpawn(map: Instance, selfSession: any): BasePart
	local spawns = map.Spawns:GetChildren() :: { BasePart }
	local now = os.clock()

	-- Recopilar posiciones de todos los otros jugadores vivos o desplegándose en el mismo mapa
	local otherPositions: { Vector3 } = {}
	local reservedSet: { [BasePart]: boolean } = {}
	for otherPlayer, otherS in pairs(Core.sessions) do
		if otherS ~= selfSession then
			if
				otherS.reservedSpawn and (otherS.state == "loading" or (otherS.started and now - otherS.started < 30))
			then
				reservedSet[otherS.reservedSpawn] = true
				table.insert(otherPositions, otherS.reservedSpawn.Position)
			end
			local _, _, r = Core.alive(otherPlayer)
			if r and otherS.map == map then
				table.insert(otherPositions, r.Position)
			end
		end
	end

	-- Recopilar posiciones de bots para no aparecer frente a uno
	local botPositions: { Vector3 } = {}
	local botsFolder = workspace:FindFirstChild("Bots")
	if botsFolder then
		for _, bot in ipairs(botsFolder:GetChildren()) do
			local r = bot:FindFirstChild("HumanoidRootPart")
			if r and r:IsA("BasePart") then
				table.insert(botPositions, r.Position)
			end
		end
	end

	local best: BasePart = spawns[1]
	local bestScore = -1e12

	for _, sp in ipairs(spawns) do
		local pos = sp.Position
		local isReserved = reservedSet[sp] == true
		local lastUsed = usedSpawns[sp]
		local recentlyUsed = lastUsed ~= nil and (now - lastUsed) < SPAWN_COOLDOWN

		-- Distancia mínima a otros jugadores y chequeo ESTRICTO de línea de visión (que nadie pueda verse)
		local minPlayerDist = 1000
		local visibleToAnyone = false
		for _, otherPos in ipairs(otherPositions) do
			local d = (otherPos - pos).Magnitude
			if d < minPlayerDist then
				minPlayerDist = d
			end
			if d < 550 and hasLineOfSight(pos, otherPos) then
				visibleToAnyone = true
			end
		end

		local minBotDist = 400
		for _, bPos in ipairs(botPositions) do
			local d = (bPos - pos).Magnitude
			if d < minBotDist then
				minBotDist = d
			end
		end

		-- Sistema de puntuación por niveles estrictos:
		-- 1) Nunca repetir spawn reservado (-1e9)
		-- 2) Nunca con línea de visión hacia otro jugador (-1e7)
		-- 3) Evitar spawns usados recientemente (-1e5)
		-- 4) Evitar aparecer a < 110 studs de otro jugador (-20000) o < 65 de un bot (-5000)
		local score = math.min(minPlayerDist, 500) * 10 + math.min(minBotDist, 220) * 2 + math.random() * 45
		if isReserved then
			score -= 1e9
		end
		if visibleToAnyone then
			score -= 1e7
		end
		if recentlyUsed then
			score -= 1e5 * (1 - (now - (lastUsed :: number)) / SPAWN_COOLDOWN)
		end
		if minPlayerDist < 110 then
			score -= 20000
		end
		if minBotDist < 65 then
			score -= 5000
		end

		if score > bestScore then
			bestScore = score
			best = sp
		end
	end

	usedSpawns[best] = now
	return best
end

local function toMenu(s: any)
	local player: Player = s.player
	if Core.sessions[player] ~= s then
		return
	end
	local char = player.Character
	if char and s.corpse then
		-- Roblox destruye el personaje al quitárselo al jugador: el cuerpo pasa antes a otro modelo.
		local body = Instance.new("Model")
		body.Name = char.Name
		for _, child in ipairs(char:GetChildren()) do
			child.Parent = body
		end
		body.Parent = workspace:FindFirstChild("Bags") or workspace
	end
	player.Character = nil
	if char and not s.corpse then
		char:Destroy()
	end
	s.corpse, s.look, s.held, s.weapon = nil, nil, nil, nil
	s.health = nil
	s.state = "menu"
	Core.sendMenu(player)
end

-- Saca al jugador de la incursión. result: "extract", "dead" o "lost".
local function finish(s: any, result: string, detail: string?)
	if s.state ~= "raid" then
		return
	end
	local player: Player = s.player
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	Loot.close(player)
	s.state = "leaving"
	s.reloading = nil
	local value = Inv.value(s.me)
	if s.health then
		s.vitals = { energy = s.health.energy, water = s.health.water }
	end
	if result == "extract" then
		s.stats.extracts += 1
		if Raid.onExtract then
			Raid.onExtract(player, detail or "", value)
		end
		if char then
			Health.entities[char] = nil
		end
	else
		-- Se pierde todo menos el contenedor seguro.
		local lost = s.me
		s.me = Inv.holder()
		s.me.slots.secure, lost.slots.secure = lost.slots.secure, nil
		value = Inv.value(lost)
		if result == "dead" and char and root then
			s.corpse = true
			Loot.corpse(char, "Cuerpo de " .. player.DisplayName, lost)
		end
	end
	Core.send(player, "result", { result = result, value = value, detail = detail, time = os.clock() - s.started })
	task.spawn(Core.save, s, true)
	task.delay(if result == "dead" then 6 else 4, toMenu, s)
	if result ~= "dead" and root then
		(root :: BasePart).Anchored = true
	end
end

function Raid.deploy(player: Player, mapName: any)
	local s = Core.sessions[player]
	local map = type(mapName) == "string" and workspace.Maps:FindFirstChild(mapName)
	if not s or s.state ~= "menu" or not map then
		return
	end
	s.state = "loading"
	if Loadouts.emergency(s.me) then
		Core.notice(player, "Ibas sin armas: recibes una pistola")
	end
	-- El personaje usa el mismo cuerpo que los enemigos, así se ve el equipo que lleva.
	local outfits = Models.Outfits.soldado
	local char = Rig.build(outfits[player.UserId % #outfits + 1])
	char.Name = player.Name
	Rig.humanoid(char)
	local root = char.PrimaryPart :: BasePart
	-- Punto de entrada único, oculto, sin repetir y sin línea de visión hacia otros jugadores.
	local best = pickHiddenSpawn(map, s)
	s.reservedSpawn = best
	s.spawnProtectedUntil = os.clock() + 4
	char:PivotTo(best.CFrame + Vector3.new(0, 3.1, 0))
	char.Parent = workspace
	player.Character = char
	pcall(function()
		root:SetNetworkOwner(player)
	end)
	local e = Health.register(char, player, s.me, 1, function(killer)
		if typeof(killer) == "Instance" and killer:IsA("Player") and killer ~= player then
			local ks = Core.sessions[killer]
			if ks then
				ks.stats.kills += 1
			end
			if Raid.onPlayerKill then
				Raid.onPlayerKill(killer, player)
			end
		end
		finish(
			s,
			"dead",
			if typeof(killer) == "Instance"
				then killer.Name
				elseif killer and killer.title then killer.title
				else "las heridas"
		)
	end)
	s.health = e.body
	e.body.energy = math.max(Config.Survival.MinStart, s.vitals.energy)
	e.body.water = math.max(Config.Survival.MinStart, s.vitals.water)
	s.map = map
	s.started = os.clock()
	s.ends = os.clock() + Config.Raid.Duration
	s.inZone = nil
	s.stats.raids += 1
	s.state = "raid"
	s.busy, s.nextShot, s.reloading = 0, 0, nil
	local extracts = {}
	for _, zone in ipairs(map.Extracts:GetChildren()) do
		table.insert(extracts, { name = zone.Name, position = zone.Position })
	end
	Core.send(player, "raid", {
		map = map.Name,
		time = Config.Raid.Duration,
		extracts = extracts,
		yaw = select(2, best.CFrame:ToOrientation()),
	})
	Gear.refresh(s)
	Core.sendInv(player)
	Health.publish(e)
	task.spawn(Core.save, s)
end

function Raid.start()
	task.spawn(function()
		while true do
			task.wait(0.25)
			local now = os.clock()
			for player, s in pairs(table.clone(Core.sessions)) do
				local alive, _, root = Core.alive(player)
				if alive and root then
					if now > s.ends then
						finish(s, "lost")
						continue
					end
					local inside = nil
					for _, zone in ipairs(s.map.Extracts:GetChildren()) do
						local p = zone.CFrame:PointToObjectSpace(root.Position)
						if
							math.abs(p.X) < zone.Size.X / 2
							and math.abs(p.Y) < zone.Size.Y / 2
							and math.abs(p.Z) < zone.Size.Z / 2
						then
							inside = zone
						end
					end
					if inside and not s.inZone then
						s.inZone = now
						Core.send(player, "extract", { name = inside.Name, time = Config.Raid.ExtractTime })
					elseif not inside and s.inZone then
						s.inZone = nil
						Core.send(player, "extract", nil)
					elseif inside and now - s.inZone >= Config.Raid.ExtractTime then
						finish(s, "extract", inside.Name)
					end
				elseif s.state == "raid" and not player.Character then
					finish(s, "dead", "las heridas")
				end
			end
		end
	end)
end

return Raid
