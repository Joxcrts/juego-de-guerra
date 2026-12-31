-- EFFECTS: fogonazo, trazadoras cortas realistas, impactos y sangre con Object Pooling y cero lag.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("CrucialStrike").Config)
local Items = require(ReplicatedStorage.CrucialStrike.Items)
local Perf = require(script.Parent.Perf)
local Sfx = require(script.Parent.Sfx)

local Effects = {}
local folder = Instance.new("Folder")
folder.Name = "EfectosLocales"
folder.Parent = workspace

local HIDDEN_CF = CFrame.new(0, -5000, 0)
local RED = Color3.fromRGB(92, 8, 8)
local LEVEL = ({
	ligera = { drops = 3, stain = 0.55, life = 16, max = 32, trail = 1.8 },
	intensa = { drops = 5, stain = 0.9, life = 30, max = 48, trail = 1.0 },
} :: { [string]: any })[Config.Blood]

local SURFACE: { [string]: string } = {
	Metal = "metal",
	CorrodedMetal = "metal",
	DiamondPlate = "metal",
	Foil = "metal",
	Wood = "wood",
	WoodPlanks = "wood",
	Fabric = "dirt",
	Grass = "dirt",
	Ground = "dirt",
	Mud = "dirt",
	Sand = "dirt",
	LeafyGrass = "dirt",
	Snow = "dirt",
	flesh = "flesh",
	armor = "metal",
}
local DUST: { [string]: Color3 } = {
	metal = Color3.fromRGB(255, 200, 110),
	wood = Color3.fromRGB(140, 108, 74),
	dirt = Color3.fromRGB(88, 74, 56),
	concrete = Color3.fromRGB(165, 162, 155),
}

local function makePoolPart(name: string, size: Vector3, shape: Enum.PartType, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Shape = shape
	p.Material = mat
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = HIDDEN_CF
	p.Parent = folder
	return p
end

local activeTotal = 0

-- === POOL 1: Fogonazos (4 ranuras reutilizables) ===
type FlashSlot = { part: Part, light: PointLight, die: number, active: boolean }
local flashPool: { FlashSlot } = {}
for _ = 1, 4 do
	local p = makePoolPart("Flash", Vector3.new(0.22, 0.22, 0.34), Enum.PartType.Ball, Enum.Material.Neon)
	p.Color = Color3.fromRGB(255, 206, 120)
	p.Transparency = 0.2
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 190, 110)
	l.Brightness = 3.8
	l.Range = 16
	l.Shadows = false
	l.Enabled = false
	l.Parent = p
	table.insert(flashPool, { part = p, light = l, die = 0, active = false })
end
local flashCursor = 1

local function flash(pos: Vector3)
	local cam = workspace.CurrentCamera
	if cam and (pos - cam.CFrame.Position).Magnitude > 140 then
		return
	end
	local slot = flashPool[flashCursor]
	flashCursor = (flashCursor % #flashPool) + 1
	if not slot.active then
		slot.active = true
		activeTotal += 1
	end
	slot.part.CFrame = CFrame.new(pos)
	slot.light.Enabled = Perf.mode() == "alto"
	slot.die = os.clock() + 0.036
end
Effects.flash = flash

-- === POOL 2: Trazadoras cortas y sutiles (empiezan lejos de la cámara, nunca dejan líneas largas) ===
type TracerSlot = {
	part: Part,
	a: Vector3,
	b: Vector3,
	dir: Vector3,
	segLen: number,
	t0: number,
	dur: number,
	active: boolean,
}
local tracerPool: { TracerSlot } = {}
for _ = 1, 14 do
	local p = makePoolPart("Tracer", Vector3.new(0.02, 0.02, 3.5), Enum.PartType.Block, Enum.Material.Neon)
	p.Color = Color3.fromRGB(255, 224, 165)
	p.Transparency = 0.55
	table.insert(tracerPool, {
		part = p,
		a = Vector3.zero,
		b = Vector3.zero,
		dir = Vector3.zAxis,
		segLen = 3.5,
		t0 = 0,
		dur = 0.05,
		active = false,
	})
end
local tracerCursor = 1

local function tracer(a: Vector3, b: Vector3, isOwn: boolean)
	local diff = b - a
	local length = diff.Magnitude
	-- En tiros cercanos no se dibuja trazadora (evita líneas raras frente a la cámara)
	local minDist = if isOwn then 24 else 14
	if length < minDist then
		return
	end
	local dir = diff / length
	-- Nace 8 studs delante del cañón y termina antes del impacto; longitud máx. 4.8 studs (nunca una línea infinita)
	local lead = if isOwn then 8 else 3
	local travel = math.min(length - lead, 260)
	if travel < 8 then
		return
	end
	local startPos = a + dir * lead
	local endPos = startPos + dir * travel
	local segLen = math.clamp(travel * 0.09, 1.4, 4.8)

	local slot = tracerPool[tracerCursor]
	tracerCursor = (tracerCursor % #tracerPool) + 1
	if not slot.active then
		slot.active = true
		activeTotal += 1
	end
	slot.a = startPos
	slot.b = endPos
	slot.dir = dir
	slot.segLen = segLen
	slot.t0 = os.clock()
	slot.dur = math.clamp(travel / 2800, 0.025, 0.085)
	slot.part.Size = Vector3.new(0.02, 0.02, segLen)
	slot.part.Transparency = 0.55
	slot.part.CFrame = CFrame.lookAt(startPos + dir * (segLen * 0.5), endPos)
end

-- === POOL 3: Nubes/chispas de impacto ===
type PuffSlot = {
	part: Part,
	pos: Vector3,
	normal: Vector3,
	t0: number,
	dur: number,
	startSize: number,
	endSize: number,
	active: boolean,
}
local puffPool: { PuffSlot } = {}
for _ = 1, 16 do
	local p = makePoolPart("Puff", Vector3.one * 0.25, Enum.PartType.Ball, Enum.Material.SmoothPlastic)
	table.insert(puffPool, {
		part = p,
		pos = Vector3.zero,
		normal = Vector3.yAxis,
		t0 = 0,
		dur = 0.2,
		startSize = 0.25,
		endSize = 1.2,
		active = false,
	})
end
local puffCursor = 1

local function spawnPuff(pos: Vector3, normal: Vector3, color: Color3, isMetal: boolean)
	local slot = puffPool[puffCursor]
	puffCursor = (puffCursor % #puffPool) + 1
	if not slot.active then
		slot.active = true
		activeTotal += 1
	end
	slot.pos = pos + normal * 0.12
	slot.normal = normal
	slot.t0 = os.clock()
	slot.dur = if isMetal then 0.07 else 0.32
	slot.startSize = if isMetal then 0.2 else 0.26
	slot.endSize = if isMetal then 0.5 else 1.2
	slot.part.Color = color
	slot.part.Material = if isMetal then Enum.Material.Neon else Enum.Material.SmoothPlastic
	slot.part.Transparency = 0.45
	slot.part.Size = Vector3.one * slot.startSize
	slot.part.CFrame = CFrame.new(slot.pos)
end

-- === POOL 4: Agujeros de bala y manchas de sangre ===
local holePool: { Part } = {}
for _ = 1, 28 do
	local p = makePoolPart("Hole", Vector3.new(0.015, 0.15, 0.15), Enum.PartType.Cylinder, Enum.Material.SmoothPlastic)
	p.Color = Color3.fromRGB(18, 17, 16)
	table.insert(holePool, p)
end
local holeCursor = 1

local stainPool: { Part } = {}
local maxStains = if LEVEL then LEVEL.max else 24
for _ = 1, maxStains do
	local p = makePoolPart("Stain", Vector3.new(0.02, 0.5, 0.5), Enum.PartType.Cylinder, Enum.Material.SmoothPlastic)
	p.Color = RED
	p.Reflectance = 0.05
	table.insert(stainPool, p)
end
local stainCursor = 1

local function stain(pos: Vector3, normal: Vector3)
	if not LEVEL or #stainPool == 0 then
		return
	end
	local p = stainPool[stainCursor]
	stainCursor = (stainCursor % #stainPool) + 1
	local size = LEVEL.stain * (0.55 + math.random() * 0.65)
	p.Size = Vector3.new(0.02, size, size * (0.8 + math.random() * 0.35))
	p.Transparency = 0
	p.CFrame = CFrame.lookAt(pos + normal * 0.014, pos + normal) * CFrame.Angles(0, math.rad(90), 0)
end

-- === POOL 5: Gotas y esquirlas (solo en MEDIO/ALTO) ===
type DropSlot = { part: Part, pos: Vector3, vel: Vector3, blood: boolean, die: number, active: boolean }
local dropPool: { DropSlot } = {}
for _ = 1, 20 do
	local p = makePoolPart("Drop", Vector3.one * 0.06, Enum.PartType.Block, Enum.Material.Slate)
	table.insert(dropPool, { part = p, pos = Vector3.zero, vel = Vector3.zero, blood = false, die = 0, active = false })
end
local dropCursor = 1

local function throw(pos: Vector3, vel: Vector3, color: Color3, size: number, blood: boolean)
	if Perf.mode() == "bajo" then
		return
	end
	local cam = workspace.CurrentCamera
	if cam and (pos - cam.CFrame.Position).Magnitude > 95 then
		return
	end
	local slot = dropPool[dropCursor]
	dropCursor = (dropCursor % #dropPool) + 1
	if not slot.active then
		slot.active = true
		activeTotal += 1
	end
	slot.pos = pos
	slot.vel = vel
	slot.blood = blood
	slot.die = os.clock() + 1.1
	slot.part.Color = color
	slot.part.Size = Vector3.new(size, size, size)
	slot.part.Material = if blood then Enum.Material.Glass else Enum.Material.Slate
	slot.part.CFrame = CFrame.new(pos)
end

local world = RaycastParams.new()
world.FilterType = Enum.RaycastFilterType.Include
world.FilterDescendantsInstances = { workspace:WaitForChild("Maps") }

-- Fast-path O(1): si no hay efectos activos, no recorre ningún bucle
RunService.Heartbeat:Connect(function(dt)
	if activeTotal <= 0 then
		return
	end
	dt = math.min(dt, 0.05)
	local now = os.clock()

	for _, slot in ipairs(flashPool) do
		if slot.active and now >= slot.die then
			slot.active = false
			activeTotal -= 1
			slot.light.Enabled = false
			slot.part.CFrame = HIDDEN_CF
		end
	end

	for _, slot in ipairs(tracerPool) do
		if slot.active then
			local alpha = (now - slot.t0) / slot.dur
			if alpha >= 1 then
				slot.active = false
				activeTotal -= 1
				slot.part.CFrame = HIDDEN_CF
			else
				local headPos = slot.a:Lerp(slot.b, alpha)
				local mid = headPos - slot.dir * (slot.segLen * 0.5)
				slot.part.Transparency = 0.55 + 0.45 * alpha
				slot.part.CFrame = CFrame.lookAt(mid, headPos + slot.dir)
			end
		end
	end

	for _, slot in ipairs(puffPool) do
		if slot.active then
			local alpha = (now - slot.t0) / slot.dur
			if alpha >= 1 then
				slot.active = false
				activeTotal -= 1
				slot.part.CFrame = HIDDEN_CF
			else
				local sz = slot.startSize + (slot.endSize - slot.startSize) * alpha
				slot.part.Size = Vector3.one * sz
				slot.part.Transparency = 0.45 + 0.55 * alpha
				slot.part.CFrame = CFrame.new(slot.pos + slot.normal * (0.5 * alpha))
			end
		end
	end

	for _, slot in ipairs(dropPool) do
		if slot.active then
			slot.vel += Vector3.new(0, -62, 0) * dt
			local step = slot.vel * dt
			local hit = workspace:Raycast(slot.pos, step * 1.15, world)
			if hit or now >= slot.die then
				if hit and slot.blood then
					stain(hit.Position, hit.Normal)
				end
				slot.active = false
				activeTotal -= 1
				slot.part.CFrame = HIDDEN_CF
			else
				slot.pos += step
				slot.part.CFrame = CFrame.new(slot.pos)
			end
		end
	end
end)

local function spray(pos: Vector3, normal: Vector3, bulletDir: Vector3)
	if not LEVEL then
		return
	end
	local mode = Perf.mode()
	if mode == "bajo" then
		spawnPuff(pos, normal, RED, false)
		return
	end
	local count = if mode == "medio" then 1 else 3
	for i = 1, count do
		local base = if i % 2 == 0 then bulletDir * 10 else normal * 6
		local vel = base + Vector3.new(math.random() - 0.5, math.random() * 0.7, math.random() - 0.5) * 7
		throw(pos, vel, RED, 0.06 + math.random() * 0.07, true)
	end
	spawnPuff(pos, normal, RED, false)
end

local function impact(pos: Vector3, normal: Vector3, kind: string)
	local cam = workspace.CurrentCamera
	if cam and (pos - cam.CFrame.Position).Magnitude > 130 then
		return
	end
	local mode = Perf.mode()
	local dustCol = DUST[kind] or DUST.concrete
	if mode == "alto" then
		local vel = normal * (6 + math.random() * 6)
			+ Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 8
		throw(pos + normal * 0.05, vel, dustCol, 0.04 + math.random() * 0.05, false)
	end
	local hole = holePool[holeCursor]
	holeCursor = (holeCursor % #holePool) + 1
	hole.CFrame = CFrame.lookAt(pos + normal * 0.008, pos + normal) * CFrame.Angles(0, math.rad(90), 0)
	spawnPuff(pos, normal, dustCol, kind == "metal")
end

local ownShotCounter = 0
-- Predicción LOCAL instantánea al disparar (0 ms de retraso, trazadora realista cada 3 balas solo a distancia)
function Effects.localShot(from: Vector3, to: Vector3, normal: Vector3?, hitPart: BasePart?, materialName: string?)
	flash(from)
	ownShotCounter += 1
	if ownShotCounter % 3 == 0 then
		tracer(from, to, true)
	end
	if not (normal and hitPart) then
		return
	end
	local model = hitPart:FindFirstAncestorOfClass("Model")
	local isChar = model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
	local kind = if isChar then "flesh" else (SURFACE[materialName or ""] or "concrete")
	Sfx.at(kind, to, if kind == "flesh" then 1.1 else 0.85, 160, 0.9 + math.random() * 0.2)
	if kind == "flesh" then
		spray(to, normal, (to - from).Unit)
	else
		impact(to, normal, kind)
	end
end

function Effects.shot(shooter: Model?, from: Vector3, to: Vector3, normal: Vector3?, material: string?, weapon: string?)
	local cam = workspace.CurrentCamera.CFrame.Position
	local mine = shooter ~= nil and shooter == Players.LocalPlayer.Character
	if mine then
		if material == "armor" and normal then
			Sfx.at("armor", to, 1.0, 180, 0.92 + math.random() * 0.16)
		end
		return
	end

	local d = (from - cam).Magnitude
	local def = weapon and Items.Defs[weapon]
	local pitch = if def then def.weapon.pitch else 1
	local shotDelay = if d > 85 then math.min(0.42, d / 950) else 0
	if shotDelay > 0 then
		task.delay(shotDelay, function()
			Sfx.at(
				if d > 165 then "shot_far" else ("shot_" .. (weapon or "kv7")),
				from,
				if d > 165 then 1.25 else 1.45,
				780,
				pitch * (0.95 + math.random() * 0.1)
			)
		end)
	else
		Sfx.at("shot_" .. (weapon or "kv7"), from, 1.45, 780, pitch * (0.95 + math.random() * 0.1))
	end
	if d < 140 then
		flash(from)
	end
	if d < 240 and math.random() < 0.5 then
		tracer(from, to, false)
	end

	local line = to - from
	local lenSq = line:Dot(line)
	if lenSq > 1 then
		local k = math.clamp((cam - from):Dot(line) / lenSq, 0, 1)
		local miss = (from + line * k - cam).Magnitude
		if k > 0 and k < 1 and miss < 7 then
			Sfx.at("whiz", from + line * k, 1.1, 40, 0.9 + math.random() * 0.3)
		end
	end

	if normal and material then
		local distTo = (to - cam).Magnitude
		if distTo < 150 then
			local kind = SURFACE[material] or "concrete"
			Sfx.at(
				if material == "armor" then "armor" else kind,
				to,
				if kind == "flesh" then 1.2 else 0.9,
				160,
				0.88 + math.random() * 0.24
			)
			if (kind == "metal" or kind == "concrete") and math.random() < 0.18 then
				Sfx.at("ricochet", to, 0.75, 120, 0.9 + math.random() * 0.25)
			end
			if kind == "flesh" then
				spray(to, normal, (to - from).Unit)
			else
				impact(to, normal, kind)
			end
		end
	end
end

function Effects.death(model: Model?, head: boolean?)
	if not model or model == Players.LocalPlayer.Character then
		return
	end
	local torso = model:FindFirstChild("UpperTorso")
	if not (torso and torso:IsA("BasePart")) then
		return
	end
	if not head then
		Sfx.at("grunt", torso.Position, 1.2, 90, 0.92 + math.random() * 0.14)
	end
	task.delay(0.5, function()
		if torso.Parent then
			Sfx.at("bodyfall", torso.Position, 1, 110, 0.92 + math.random() * 0.14)
		end
	end)
end

function Effects.voice(model: Model?, line: string)
	local head = model and model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		Sfx.at(line, head, 1.4 * Config.VoiceVolume, 130, 0.95 + math.random() * 0.08)
	end
end

task.spawn(function()
	if not LEVEL then
		return
	end
	local nextDrop: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
	local function drip(model: Instance)
		if not model:IsA("Model") then
			return
		end
		local bleed = model:GetAttribute("Bleed")
		local root = model:FindFirstChild("HumanoidRootPart")
		if type(bleed) == "number" and bleed > 0 and root and root:IsA("BasePart") then
			local now = os.clock()
			if
				now > (nextDrop[model] or 0)
				and (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 75
			then
				nextDrop[model] = now + LEVEL.trail / bleed * (0.7 + math.random() * 0.7)
				local side = Vector3.new(math.random() - 0.5, -0.4, math.random() - 0.5)
				throw(root.Position + side, root.AssemblyLinearVelocity * 0.25 + side * 2, RED, 0.06, true)
			end
		end
	end
	while true do
		task.wait(0.45)
		if Perf.mode() == "alto" then
			for _, player in ipairs(Players:GetPlayers()) do
				if player.Character then
					drip(player.Character)
				end
			end
			local bots = workspace:FindFirstChild("Bots")
			if bots then
				for _, bot in ipairs(bots:GetChildren()) do
					drip(bot)
				end
			end
		end
	end
end)

return Effects
