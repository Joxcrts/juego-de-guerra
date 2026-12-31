-- WALK: anima las piernas de enemigos y otros jugadores (salta piernas ocultas propias y bots > 130 studs).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Rig = require(ReplicatedStorage:WaitForChild("CrucialStrike").Rig)
local Sfx = require(script.Parent.Sfx)

local rad = math.rad
local base: { [string]: CFrame } = {}
for _, b in ipairs(Rig.Bones) do
	base[b[6]] = b[4]
end

type Legs = {
	root: BasePart,
	joints: { [string]: Motor6D },
	phase: number,
	blend: number,
	humanoid: Humanoid,
	scale: number,
}
local known: { [Model]: Legs } = setmetatable({}, { __mode = "k" }) :: any

local function legs(model: Model): Legs?
	local l = known[model]
	if l then
		return l
	end
	local root, humanoid = model:FindFirstChild("HumanoidRootPart"), model:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return nil
	end
	local joints = {}
	for _, b in ipairs(Rig.Bones) do
		local part = model:FindFirstChild(b[1])
		local m = part and part:FindFirstChild(b[6])
		if not m then
			return nil
		end
		joints[b[6]] = m :: Motor6D
	end
	local scale = joints.LeftHip.C0.Position.Magnitude / base.LeftHip.Position.Magnitude
	local new: Legs = {
		root = root :: BasePart,
		joints = joints,
		phase = math.random() * 6,
		blend = 0,
		humanoid = humanoid,
		scale = scale,
	}
	known[model] = new
	return new
end

local function animate(model: Model, dt: number, eye: Vector3)
	local l = legs(model)
	if not l or l.humanoid.Health <= 0 then
		return
	end
	local distance = (l.root.Position - eye).Magnitude
	if distance > 130 then
		return
	end
	local vel = l.root.AssemblyLinearVelocity
	local flat = Vector3.new(vel.X, 0, vel.Z)
	local speed = flat.Magnitude
	if speed < 0.2 and l.blend < 0.01 then
		return
	end
	l.blend += ((if speed > 1 then math.clamp(speed / 12, 0.35, 1) else 0) - l.blend) * (1 - math.exp(-10 * dt))
	local before = math.sin(l.phase)
	l.phase += dt * (3.2 + speed * 0.62) * (if speed > 1 then 1 else 0)

	local own = model == Players.LocalPlayer.Character
	if not own then
		local side = if speed > 1 then l.root.CFrame.RightVector:Dot(flat.Unit) else 0
		local ahead = if speed > 1 then l.root.CFrame.LookVector:Dot(flat.Unit) else 1
		local function set(name: string, turn: CFrame)
			local c = base[name]
			l.joints[name].C0 = CFrame.new(c.Position * l.scale) * turn
		end
		for i, leg in ipairs({ "Left", "Right" }) do
			local p = l.phase + (i - 1) * math.pi
			local swing = math.sin(p) * l.blend * (if ahead < -0.3 then -1 else 1)
			local lift = math.max(0, math.cos(p)) * l.blend
			set(
				leg .. "Hip",
				CFrame.Angles(
					rad(9 + swing * 34 + lift * 16),
					0,
					rad(side * swing * -14 + (if leg == "Left" then -5 else 5))
				)
			)
			set(leg .. "Knee", CFrame.Angles(rad(-15 - lift * 52), 0, 0))
			set(leg .. "Ankle", CFrame.Angles(rad(6 + lift * 14 - swing * 8), 0, 0))
		end
		set(
			"Root",
			CFrame.new(0, -0.03 - math.abs(math.cos(l.phase)) * 0.09 * l.blend, 0)
				* CFrame.Angles(rad(-5 * l.blend), 0, rad(math.sin(l.phase) * 2.5 * l.blend))
		)
	end

	-- Un paso cada vez que un pie llega delante.
	if speed > 3 and distance < 75 and math.abs(vel.Y) < 6 and before * math.sin(l.phase) < 0 then
		local loud = math.clamp(speed / 16, 0.3, 1)
		Sfx.at(
			"step",
			l.root.Position - Vector3.new(0, 2.8, 0),
			loud * (if own then 0.35 else 0.75),
			if own then 30 else 75,
			0.9 + math.random() * 0.2
		)
	end
end

local botsFolder = workspace:WaitForChild("Bots")
local botModels: { Model } = {}
local function syncBots()
	table.clear(botModels)
	for _, c in ipairs(botsFolder:GetChildren()) do
		if c:IsA("Model") then
			table.insert(botModels, c)
		end
	end
end
syncBots()
botsFolder.ChildAdded:Connect(syncBots)
botsFolder.ChildRemoved:Connect(syncBots)

RunService.Heartbeat:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local eye = cam.CFrame.Position
	for _, bot in ipairs(botModels) do
		if bot.Parent == botsFolder then
			animate(bot, dt, eye)
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			animate(player.Character, dt, eye)
		end
	end
end)

return {}
