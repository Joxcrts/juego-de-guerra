-- MAIN: arranca los sistemas del servidor y recibe las acciones de los jugadores.
local Players = game:GetService("Players")
local Modules = script.Parent:WaitForChild("Modules")
local Core = require(Modules.Core)
local Health = require(Modules.Health)
local Loot = require(Modules.Loot)
local Weapons = require(Modules.Weapons)
local Raid = require(Modules.Raid)
local Bots = require(Modules.Bots)
local Trader = require(Modules.Trader)
local Monetization = require(Modules.Monetization)
local AtmosphereSetup = require(Modules.AtmosphereSetup)

AtmosphereSetup.apply()

Players.CharacterAutoLoads = false

local PARTS =
	{ Head = true, Chest = true, Stomach = true, LeftArm = true, RightArm = true, LeftLeg = true, RightLeg = true }

local actions: { [string]: (Player, ...any) -> () } = {
	deploy = Raid.deploy,
	fire = Weapons.fire,
	reload = Weapons.reload,
	swap = Weapons.swap,
	move = Loot.move,
	quick = Loot.quick,
	equip = Loot.equip,
	split = Loot.split,
	unload = Loot.unload,
	drop = Loot.drop,
	close = Loot.close,
	kit = Loot.kit,
	buy = Trader.buy,
	sell = Trader.sell,
	sell_junk = Trader.sellJunk,
	quest_deliver = Trader.deliver,
	quest_claim = Trader.claim,
	buy_robux = Monetization.prompt,
	use = function(player, uid, part)
		if type(uid) == "string" and (part == nil or PARTS[part]) then
			Health.use(player, uid, part)
		end
	end,
	cancel = function(player)
		local _, char = Core.alive(player)
		if char then
			Health.cancelUse(Health.entities[char])
		end
	end,
}

-- Límite de mensajes por segundo para frenar abusos.
local budget: { [Player]: { n: number, t: number } } = {}
Core.Remotes.Action.OnServerEvent:Connect(function(player: Player, kind: any, ...: any)
	local b = budget[player]
	local now = os.clock()
	if not b or now - b.t > 1 then
		b = { n = 0, t = now }
		budget[player] = b
	end
	b.n += 1
	if b.n > 45 then
		return
	end
	local action = type(kind) == "string" and actions[kind]
	if action then
		action(player, ...)
	end
end)

local function join(player: Player)
	Core.load(player)
	Monetization.checkPlayer(player)
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(player)
	local s = Core.sessions[player]
	Loot.close(player)
	budget[player] = nil
	Core.sessions[player] = nil
	if s then
		Core.save(s, s.state ~= "raid")
	end
end)

Raid.onExtract = function(player)
	Trader.recordExtract(player)
end
Bots.onKill = function(player, enemyKind)
	Trader.recordKill(player, enemyKind)
end

for _, map in ipairs(workspace:WaitForChild("Maps"):GetChildren()) do
	Loot.setupMap(map)
	task.spawn(function()
		task.wait(0.3)
		Bots.setupMap(map)
	end)
end
Health.start()
Raid.start()
Monetization.start()
for _, player in ipairs(Players:GetPlayers()) do
	if not Core.sessions[player] then
		task.spawn(join, player)
	end
end

task.spawn(function()
	while true do
		task.wait(60)
		for _, s in pairs(table.clone(Core.sessions)) do
			if s.dirty and s.state == "menu" then
				s.dirty = false
				task.spawn(Core.save, s)
			end
		end
	end
end)

game:BindToClose(Core.saveAll)
print("[CrucialStrike] Servidor listo")
