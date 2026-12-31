-- PERF: optimización adaptativa con auto-FPS en vivo + culling por distancia (luces, partículas, árboles y ruinas pesadas).
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Perf = {}

export type Mode = "bajo" | "medio" | "alto"

local PRESETS: {
	[Mode]: {
		label: string,
		shadows: boolean,
		clouds: boolean,
		cloudDensity: number,
		cloudCover: number,
		bloom: boolean,
		atmDensity: number,
		lightDist: number,
		particleDist: number,
		treeDist: number,
		ruinDist: number,
		ambientScale: number,
	},
} =
	{
		bajo = {
			label = "BAJO",
			shadows = false,
			clouds = false,
			cloudDensity = 0.3,
			cloudCover = 0.25,
			bloom = false,
			atmDensity = 0.33,
			lightDist = 85,
			particleDist = 60,
			treeDist = 175,
			ruinDist = 240,
			ambientScale = 0,
		},
		medio = {
			label = "MEDIO",
			shadows = true,
			clouds = false,
			cloudDensity = 0.3,
			cloudCover = 0.25,
			bloom = false,
			atmDensity = 0.35,
			lightDist = 145,
			particleDist = 115,
			treeDist = 285,
			ruinDist = 390,
			ambientScale = 0.4,
		},
		alto = {
			label = "ALTO",
			shadows = true,
			clouds = false,
			cloudDensity = 0.3,
			cloudCover = 0.25,
			bloom = true,
			atmDensity = 0.37,
			lightDist = 240,
			particleDist = 210,
			treeDist = 2000,
			ruinDist = 2000,
			ambientScale = 1.0,
		},
	}

local ORDER: { Mode } = { "bajo", "medio", "alto" }
local listeners: { (Mode) -> () } = {}
local userLocked = false

local function detectInitial(): Mode
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "bajo"
	end
	local ok, lvl = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	if ok and type(lvl) == "number" then
		if lvl >= 1 and lvl <= 4 then
			return "bajo"
		elseif lvl >= 8 then
			return "alto"
		end
	end
	return "medio"
end

local current: Mode = detectInitial()

type CullGroup = { pos: Vector3, parts: { BasePart }, hidden: boolean }
local lights: { { obj: Light, host: BasePart } } = {}
local emitters: { { obj: ParticleEmitter, host: BasePart, baseRate: number } } = {}
local trees: { CullGroup } = {}
local ruins: { CullGroup } = {}
local indexed = false

local function findHost(inst: Instance): BasePart?
	local cur = inst.Parent
	while cur and cur ~= workspace do
		if cur:IsA("BasePart") then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end

local function collectGroup(container: Instance, out: { CullGroup }, minParts: number)
	for _, m in ipairs(container:GetChildren()) do
		local parts = {}
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				table.insert(parts, p)
			end
		end
		if #parts >= minParts then
			local pos = if m:IsA("Model") then m:GetPivot().Position else parts[1].Position
			table.insert(out, { pos = pos, parts = parts, hidden = false })
		end
	end
end

local function indexMap()
	if indexed then
		return
	end
	indexed = true
	local maps = workspace:FindFirstChild("Maps")
	if not maps then
		return
	end
	local desc = maps:GetDescendants()
	for i, d in ipairs(desc) do
		if i % 400 == 0 then
			task.wait()
		end
		if d:IsA("Light") then
			local host = findHost(d)
			if host then
				table.insert(lights, { obj = d, host = host })
			end
		elseif d:IsA("ParticleEmitter") then
			local host = findHost(d)
			if host then
				table.insert(emitters, { obj = d, host = host, baseRate = d.Rate })
			end
		elseif d.Name == "BosqueRealista3D" or d.Name == "VegetacionBaja_CS" then
			collectGroup(d, trees, 1)
		elseif d.Name == "RuinasYVehiculosGuerra" or d.Name == "PuestosChechnya_Fortificados" then
			collectGroup(d, ruins, 25)
		end
	end
	local tactical = workspace:FindFirstChild("TacticalStructures")
	if tactical then
		for _, d in ipairs(tactical:GetDescendants()) do
			if d:IsA("Light") then
				local host = findHost(d)
				if host then
					table.insert(lights, { obj = d, host = host })
				end
			end
		end
	end
	local foliage = workspace:FindFirstChild("Foliage")
	if foliage then
		for _, sub in ipairs(foliage:GetChildren()) do
			if sub.Name == "ArbustosTacticos" or sub.Name == "ArbolesPerimetro" then
				collectGroup(sub, trees, 1)
			end
		end
	end
	local mapExp = workspace:FindFirstChild("MapExpansion")
	if mapExp then
		local vegExp = mapExp:FindFirstChild("VegetacionCamuflaje")
		if vegExp then
			collectGroup(vegExp, trees, 1)
		end
	end
end

local function applyLighting(mode: Mode)
	local p = PRESETS[mode]
	Lighting.GlobalShadows = p.shadows

	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		clouds.Enabled = p.clouds
		if p.clouds then
			clouds.Density = p.cloudDensity
			clouds.Cover = p.cloudCover
		end
	end

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		bloom.Enabled = p.bloom
	end

	local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if dof then
		dof.Enabled = false
	end

	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm then
		atm.Density = p.atmDensity
	end
end

local function cullList(list: { CullGroup }, camPos: Vector3, maxSq: number)
	for _, g in ipairs(list) do
		local d = g.pos - camPos
		local hide = (d.X * d.X + d.Z * d.Z) > maxSq
		if hide ~= g.hidden then
			g.hidden = hide
			local mod = if hide then 1 else 0
			for _, bp in ipairs(g.parts) do
				bp.LocalTransparencyModifier = mod
			end
		end
	end
end

local function cullOnce()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local p = PRESETS[current]
	local lSq = p.lightDist * p.lightDist
	local eSq = p.particleDist * p.particleDist

	for _, item in ipairs(lights) do
		if item.obj.Parent and item.host.Parent then
			local d = item.host.Position - camPos
			local want = (d.X * d.X + d.Y * d.Y + d.Z * d.Z) <= lSq
			if item.obj.Enabled ~= want then
				item.obj.Enabled = want
			end
		end
	end

	for _, item in ipairs(emitters) do
		if item.obj.Parent and item.host.Parent then
			local d = item.host.Position - camPos
			local want = (d.X * d.X + d.Y * d.Y + d.Z * d.Z) <= eSq
			if item.obj.Enabled ~= want then
				item.obj.Enabled = want
			end
			if want then
				local targetRate = if current == "bajo"
					then math.max(3, math.floor(item.baseRate * 0.5))
					elseif current == "medio" then math.max(4, math.floor(item.baseRate * 0.75))
					else item.baseRate
				if item.obj.Rate ~= targetRate then
					item.obj.Rate = targetRate
				end
			end
		end
	end

	cullList(trees, camPos, p.treeDist * p.treeDist)
	cullList(ruins, camPos, p.ruinDist * p.ruinDist)
end

function Perf.mode(): Mode
	return current
end

function Perf.label(): string
	return PRESETS[current].label
end

function Perf.ambientScale(): number
	return PRESETS[current].ambientScale
end

function Perf.onChange(fn: (Mode) -> ())
	table.insert(listeners, fn)
end

function Perf.set(mode: Mode, manual: boolean?)
	if not PRESETS[mode] then
		return
	end
	if manual then
		userLocked = true
	end
	current = mode
	applyLighting(mode)
	cullOnce()
	for _, fn in ipairs(listeners) do
		fn(mode)
	end
end

function Perf.cycle(): Mode
	local idx = table.find(ORDER, current) or 2
	local nxt = ORDER[(idx % #ORDER) + 1]
	Perf.set(nxt, true)
	return nxt
end

-- Monitor automático de FPS: si baja de 36 FPS sostenidos en ALTO o MEDIO, ajusta solo a un perfil más fluido
local frames, accum = 0, 0
RunService.Heartbeat:Connect(function(dt)
	if userLocked or current == "bajo" then
		return
	end
	frames += 1
	accum += math.min(dt, 0.25)
	if accum >= 1.8 then
		local avgFps = frames / accum
		frames, accum = 0, 0
		if avgFps < 42 then
			if current == "alto" then
				Perf.set("medio", false)
			elseif current == "medio" then
				Perf.set("bajo", false)
			end
		end
	end
end)

task.spawn(function()
	task.wait(0.2)
	indexMap()
	applyLighting(current)
	cullOnce()
	while true do
		task.wait(0.45)
		cullOnce()
	end
end)

return Perf
