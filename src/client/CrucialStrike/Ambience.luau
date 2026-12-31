-- AMBIENCE: viento, eco, polvo, niebla baja, penumbra interior, sonidos lejanos y la radio del polígono.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Config = require(Shared.Config)
local Models = require(Shared.Models)
local Sfx = require(script.Parent.Sfx)
local Perf = require(script.Parent.Perf)

local Ambience = {}
local A = Config.Ambience
local inRaid = false
local mobile = UserInputService.TouchEnabled
local outside, inside = Lighting.Ambient, Lighting.Ambient:Lerp(Color3.new(0, 0, 0), 0.4)

local wind = Sfx.loop(if Config.AmbienceId ~= 0 then Config.AmbienceId else A.Wind)
local hum = Sfx.loop(A.Indoor)

local function emitter(size: Vector3, props: { [string]: any }): (Part, ParticleEmitter)
	local p = Instance.new("Part")
	p.Name = "Aire"
	p.Size = size
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	local e: any = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do
		e[k] = v
	end
	e.Enabled = false
	e.Parent = p
	p.Parent = workspace.CurrentCamera
	return p, e
end

local dustBox, dust = emitter(Vector3.new(44, 18, 44), {
	Texture = "rbxasset://textures/particles/smoke_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(206, 206, 198)),
	LightInfluence = 1,
	Size = NumberSequence.new(0.07, 0.11),
	Transparency = NumberSequence.new(0.45, 1),
	Lifetime = NumberRange.new(4, 7),
	Rate = A.Dust * (if mobile then 0.4 else 1),
	Speed = NumberRange.new(0.3, 1),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0.5, -0.12, 0.2),
})
local fogBox, fog = emitter(Vector3.new(150, 1, 150), {
	Texture = "rbxasset://textures/particles/smoke_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(176, 184, 190)),
	LightInfluence = 1,
	Size = NumberSequence.new(13, 21),
	Lifetime = NumberRange.new(9, 14),
	Rate = A.Fog * (if mobile then 0.4 else 1),
	-- Aparece y se va despacio, y nunca llega a tapar a nadie.
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.35, 0.93),
		NumberSequenceKeypoint.new(0.7, 0.94),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Speed = NumberRange.new(0.2, 0.8),
	SpreadAngle = Vector2.new(180, 10),
	Acceleration = Vector3.new(0.25, 0, 0.1),
	RotSpeed = NumberRange.new(-6, 6),
	Rotation = NumberRange.new(0, 360),
})

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace:WaitForChild("Maps") }

local cover = 0 -- 0 = al aire libre, 1 = bajo techo
local reverb = Enum.ReverbType.City
local nextLook, roof = 0, nil :: number?
RunService.Heartbeat:Connect(function(dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	if now > nextLook then
		nextLook = now + 0.25
		local up = workspace:Raycast(eye, Vector3.new(0, 70, 0), params)
		roof = up and up.Distance
		local want = if not inRaid or not roof
			then Enum.ReverbType.City
			elseif roof > 12 then Enum.ReverbType.Hangar
			else Enum.ReverbType.StoneRoom
		if want ~= reverb then
			reverb = want
			SoundService.AmbientReverb = want
		end
		if inRaid then
			dustBox.CFrame = CFrame.new(eye)
			local floor = workspace:Raycast(eye, Vector3.new(0, -40, 0), params)
			fogBox.CFrame = CFrame.new(eye.X, (if floor then floor.Position.Y else 0) + 1.5, eye.Z)
			fog.Enabled = A.Fog > 0 and roof == nil and Perf.ambientScale() > 0
		end
	end
	cover += ((if inRaid and roof then 1 else 0) - cover) * (1 - math.exp(-2.2 * dt))
	Lighting.Ambient = outside:Lerp(inside, cover)
	local base = if inRaid then A.WindVolume else A.WindVolume * 0.5
	wind.Volume = base * (1 - cover * 0.65) * (0.85 + 0.3 * math.noise(now * 0.13, 7))
	hum.Volume = A.IndoorVolume * cover
end)

local function applyAmbientPerf()
	local sc = Perf.ambientScale()
	dust.Rate = A.Dust * sc
	fog.Rate = A.Fog * sc
	if sc <= 0 then
		dust.Enabled = false
		fog.Enabled = false
		dust:Clear()
		fog:Clear()
	elseif inRaid then
		dust.Enabled = A.Dust > 0
		fog.Enabled = A.Fog > 0 and roof == nil
	end
end
Perf.onChange(function()
	applyAmbientPerf()
end)
applyAmbientPerf()

function Ambience.set(raid: boolean)
	inRaid = raid
	local sc = Perf.ambientScale()
	dust.Enabled = raid and A.Dust > 0 and sc > 0
	fog.Enabled = raid and A.Fog > 0 and sc > 0
	if not raid or sc <= 0 then
		dust:Clear()
		fog:Clear()
	end
end

local function around(min: number, max: number, height: number): Vector3
	local a = math.random() * math.pi * 2
	local d = min + math.random() * (max - min)
	return workspace.CurrentCamera.CFrame.Position + Vector3.new(math.cos(a) * d, height, math.sin(a) * d)
end

-- Sonidos turbios y aterradores de zona de guerra a lo lejos.
local FAR: { { any } } = {
	{
		4.5,
		function()
			Sfx.at("crow", around(50, 130, 35), 0.85, 340, 0.9 + math.random() * 0.12)
		end,
	},
	{
		2.0,
		function()
			Sfx.at("wolves", around(200, 320, 5), 0.65, 700, 0.85 + math.random() * 0.1)
		end,
	},
	{
		4.0,
		function()
			Sfx.at("metal_groan", around(45, 135, 10), 0.78, 300, 0.82 + math.random() * 0.2)
		end,
	},
	{
		3.5,
		function()
			Sfx.at("war_scream", around(110, 260, 8), 0.82, 460, 0.88 + math.random() * 0.18)
		end,
	},
	{
		3.5,
		function()
			Sfx.at("war_groan", around(70, 180, 6), 0.76, 340, 0.85 + math.random() * 0.2)
		end,
	},
	{
		2.5,
		function()
			Sfx.at("war_siren", around(260, 420, 40), 0.72, 950, 0.9 + math.random() * 0.15)
		end,
	},
	{
		3.0,
		function()
			Sfx.at("horror_whisper", around(24, 60, 8), 0.55, 180, 0.85 + math.random() * 0.2)
		end,
	},
	{
		3.0,
		function()
			-- Bombardeo lejano de artillería (2 a 3 detonaciones sordas)
			local where = around(300, 460, 5)
			for _ = 1, math.random(2, 3) do
				Sfx.at("war_boom", where, 0.9, 1050, 0.78 + math.random() * 0.14)
				task.wait(0.7 + math.random() * 1.1)
			end
		end,
	},
	{
		4.5,
		function()
			-- Un tiroteo intenso en otro sector del frente.
			local where = around(290, 480, 10)
			for _ = 1, math.random(3, 7) do
				Sfx.at("shot_far", where, 0.62, 950, 0.88 + math.random() * 0.14)
				task.wait(if math.random() < 0.72 then 0.1 else 0.4 + math.random() * 0.6)
			end
		end,
	},
}
task.spawn(function()
	while true do
		task.wait(math.max(6, A.EveryMin - 2) + math.random() * math.max(8, A.EveryMax - A.EveryMin))
		if inRaid then
			local total = 0
			for _, f in ipairs(FAR) do
				total += f[1]
			end
			local r = math.random() * total
			for _, f in ipairs(FAR) do
				r -= f[1]
				if r <= 0 then
					f[2]()
					break
				end
			end
		end
	end
end)

-- La radio: encima de un archivador de cada mapa, con voces entre interferencias.
for _, map in ipairs(workspace.Maps:GetChildren()) do
	local desk = map:WaitForChild("Loot"):FindFirstChild("oficina")
	if desk and desk:IsA("BasePart") then
		local spot = Instance.new("Part")
		spot.Name = "Radio"
		spot.Size = Vector3.one * 0.2
		spot.Transparency = 1
		spot.Anchored = true
		spot.CanCollide, spot.CanQuery, spot.CanTouch = false, false, false
		spot.CFrame = desk.CFrame * CFrame.new(0, desk.Size.Y / 2 + 0.43, 0)
		local model = Instance.new("Model")
		model.Name = "Radio"
		spot.Parent = model
		Models.attach(Models.Defs.radio, model, spot)
		model.Parent = workspace
		task.spawn(function()
			while true do
				task.wait(5 + math.random() * 9)
				if inRaid then
					Sfx.at("static", spot, 0.35, 55)
					task.wait(0.7)
					Sfx.at("r_radio", spot, 0.9, 70)
				end
			end
		end)
	end
end

return Ambience
