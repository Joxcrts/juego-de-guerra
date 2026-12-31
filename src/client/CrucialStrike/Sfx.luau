-- SFX: audio sin cortes ni lag — libera cada sonido al instante con Ended y da prioridad a tus disparos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("CrucialStrike").Config)

local Sfx = {}
local library = Config.Library

local group = Instance.new("SoundGroup")
group.Name = "Mundo"
group.Parent = SoundService
local muffler = Instance.new("EqualizerSoundEffect")
muffler.LowGain, muffler.MidGain, muffler.HighGain = 0, 0, 0
muffler.Parent = group

-- Grupo dedicado de armas con compresor ligero estilo micrófono bodycam (pegada y claridad sin saturación fea)
local gunGroup = Instance.new("SoundGroup")
gunGroup.Name = "Armas"
gunGroup.Volume = 1.05
gunGroup.Parent = SoundService
local gunComp = Instance.new("CompressorSoundEffect")
gunComp.Threshold = -14
gunComp.Ratio = 5
gunComp.Attack = 0.004
gunComp.Release = 0.14
gunComp.GainMakeup = 3.2
gunComp.Parent = gunGroup

-- Duraciones máximas de seguridad (sin cortar colas de eco ni recargas; se libera antes con s.Ended)
local SHORT_LIFE: { [string]: number } = {
	shot = 5.2,
	shot_far = 5.8,
	concrete = 1.1,
	metal = 1.1,
	wood = 1.1,
	dirt = 1.1,
	flesh = 1.0,
	armor = 1.1,
	whiz = 0.8,
	ricochet = 1.0,
	step = 0.7,
	drip = 0.7,
	empty = 0.6,
	beep = 0.8,
	reload = 6.4,
	grunt = 1.4,
	bodyfall = 1.5,
	shell = 2.0,
	shell_conc = 2.0,
	pump_sg12 = 1.2,
}

-- Perfil acústico (EQ y saturación sutil) por arma para pegada táctico/bodycam
local GUN_EQ: { [string]: { low: number, mid: number, high: number, dist: number, vol: number } } = {
	kv7 = { low = 4.5, mid = 2.0, high = 3.5, dist = 0.10, vol = 1.15 },
	sp9 = { low = 1.5, mid = 3.0, high = 4.5, dist = 0.05, vol = 0.95 },
	pm9 = { low = 2.0, mid = 2.5, high = 4.0, dist = 0.06, vol = 0.92 },
	sg12 = { low = 7.5, mid = 2.5, high = 3.0, dist = 0.18, vol = 1.35 },
	svd = { low = 6.5, mid = 3.0, high = 5.5, dist = 0.14, vol = 1.32 },
}

local function applyGunTone(s: Sound, weaponId: string, indoor: boolean)
	local p = GUN_EQ[weaponId] or GUN_EQ.kv7
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain = p.low + (if indoor then 2.0 else 0)
	eq.MidGain = p.mid
	eq.HighGain = p.high + (if indoor then 1.5 else 0)
	eq.Parent = s
	if p.dist > 0 then
		local dist = Instance.new("DistortionSoundEffect")
		dist.Level = p.dist
		dist.Parent = s
	end
	if indoor then
		local rev = Instance.new("ReverbSoundEffect")
		rev.DecayTime = 1.15
		rev.Density = 0.72
		rev.Diffusion = 0.65
		rev.DryLevel = 0
		rev.WetLevel = -4
		rev.Parent = s
	end
end

local function filter(s: Sound, kind: string?)
	if not kind then
		return
	end
	local eq = Instance.new("EqualizerSoundEffect")
	if kind == "seco" then
		eq.LowGain, eq.MidGain, eq.HighGain = -24, 0, 6
	elseif kind == "golpe" then
		eq.LowGain, eq.MidGain, eq.HighGain = 3, 1, 8
		local d = Instance.new("DistortionSoundEffect")
		d.Level = 0.55
		d.Parent = s
	elseif kind == "terror" then
		eq.LowGain, eq.MidGain, eq.HighGain = 6, -3, -18
		local d = Instance.new("DistortionSoundEffect")
		d.Level = 0.35
		d.Parent = s
		local rev = Instance.new("ReverbSoundEffect")
		rev.DecayTime = 2.4
		rev.WetLevel = -4
		rev.DryLevel = -2
		rev.Parent = s
	else
		eq.LowGain, eq.MidGain, eq.HighGain = 2, -4, -30
	end
	eq.Parent = s
end

type Layer = { sound: Sound, delay: number }

local function build(name: string, volume: number, speed: number?): ({ Layer }, number)
	local list = Config.Regions[name]
	local region = list and list[math.random(#list)]
	local k = math.max(0.25, speed or 1)
	if Config.EffectsId ~= 0 and region then
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. Config.EffectsId
		s.PlaybackRegionsEnabled = true
		s.PlaybackRegion = NumberRange.new(region[1], region[2])
		s.PlaybackSpeed = k
		s.Volume = volume
		return { { sound = s, delay = 0 } }, (region[2] - region[1]) / k
	end
	local ids = library[name]
	if (not ids or #ids == 0) and string.sub(name, 1, 5) == "shot_" then
		ids = library.shot
	elseif (not ids or #ids == 0) and string.sub(name, 1, 7) == "reload_" then
		ids = library.reload
	end
	if ids and #ids > 0 then
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. ids[math.random(#ids)]
		s.PlaybackSpeed = k
		s.Volume = volume
		local maxSec = SHORT_LIFE[name]
			or (
				if string.sub(name, 1, 5) == "shot_"
					then 5.2
					elseif string.sub(name, 1, 7) == "reload_" then 6.4
					else 4.5
			)
		return { { sound = s, delay = 0 } }, maxSec / k
	end
	local layers = {}
	for _, f in ipairs(Config.Fallback[name] or {}) do
		local s = Instance.new("Sound")
		s.SoundId = f[1]
		s.PlaybackSpeed = f[2] * k * (0.96 + math.random() * 0.08)
		s.Volume = volume * f[3]
		filter(s, f[4])
		table.insert(layers, { sound = s, delay = f[5] or 0 })
	end
	return layers, SHORT_LIFE[name] or 2.8
end

local activeWorld = 0
local MAX_WORLD_SOUNDS = 42
local lastAtTime: { [string]: number } = {}
local RATE_LIMIT: { [string]: number } = {
	drip = 0.08,
	concrete = 0.035,
	metal = 0.035,
	wood = 0.035,
	dirt = 0.035,
	flesh = 0.035,
	armor = 0.035,
	ricochet = 0.07,
	step = 0.05,
}

local function playAndClean(layer: Layer, parent: Instance, maxLife: number, isWorld: boolean, cleanupOwner: Instance?)
	if isWorld then
		if activeWorld >= MAX_WORLD_SOUNDS then
			layer.sound:Destroy()
			if cleanupOwner then
				cleanupOwner:Destroy()
			end
			return
		end
		activeWorld += 1
	end

	local s = layer.sound
	local cleaned = false
	local function cleanup()
		if cleaned then
			return
		end
		cleaned = true
		if isWorld then
			activeWorld = math.max(0, activeWorld - 1)
		end
		if s.Parent then
			s:Destroy()
		end
		if cleanupOwner and cleanupOwner.Parent then
			cleanupOwner:Destroy()
		end
	end

	s.Ended:Once(cleanup)
	s.Parent = parent

	if layer.delay > 0 then
		task.delay(layer.delay, function()
			if not cleaned and s.Parent then
				s:Play()
			end
		end)
	else
		s:Play()
	end

	-- Límite de seguridad por si un audio remoto no dispara Ended
	task.delay(maxLife + layer.delay + 0.35, cleanup)
end

-- Sonido propio / interfaz (SIEMPRE suena, prioridad absoluta: disparos propios, recarga, clic vacío).
function Sfx.play(name: string, volume: number, speed: number?)
	local layers, length = build(name, volume, speed)
	for _, l in ipairs(layers) do
		playAndClean(l, SoundService, length, false, nil)
	end
end

-- Disparo propio por capas estilo Escape from Tarkov / Bodycam:
-- 1) Estampido principal con EQ/saturación por calibre + compresor
-- 2) Cola acústica (crack cerrado con reverb en interiores o eco de valle en exteriores)
-- 3) Casquillo metálico (o bombeo de corredera en escopeta TOZ-194M)
function Sfx.weaponShot(weaponId: string, indoor: boolean, volume: number?, speed: number?)
	local baseVol = volume or 1.0
	local profile = GUN_EQ[weaponId] or GUN_EQ.kv7
	local pitch = speed or 1.0

	-- Capa 1: estampido principal
	local primaryName = "shot_" .. weaponId
	local layers, length = build(primaryName, baseVol * profile.vol, pitch)
	for _, l in ipairs(layers) do
		l.sound.SoundGroup = gunGroup
		applyGunTone(l.sound, weaponId, indoor)
		playAndClean(l, SoundService, math.max(length, 5.2), false, nil)
	end

	-- Capa 2: acústica de entorno
	if indoor then
		local inLayers, inLen = build(
			"shot_kv7_in",
			baseVol * (if weaponId == "sg12" or weaponId == "svd" then 0.56 else 0.42),
			pitch * 0.98
		)
		for _, l in ipairs(inLayers) do
			l.sound.SoundGroup = gunGroup
			local rev = Instance.new("ReverbSoundEffect")
			rev.DecayTime = 1.0
			rev.WetLevel = -3
			rev.DryLevel = -2
			rev.Parent = l.sound
			playAndClean(l, SoundService, math.max(inLen, 3.0), false, nil)
		end
	else
		local tailLayers, tailLen = build(
			"shot_far",
			baseVol * (if weaponId == "svd" then 0.50 elseif weaponId == "sg12" then 0.46 else 0.34),
			pitch * (0.9 + math.random() * 0.14)
		)
		for _, l in ipairs(tailLayers) do
			l.sound.SoundGroup = gunGroup
			l.delay = 0.085
			local eq = Instance.new("EqualizerSoundEffect")
			eq.LowGain, eq.MidGain, eq.HighGain = 2, -2, -7
			eq.Parent = l.sound
			playAndClean(l, SoundService, math.max(tailLen, 5.6), false, nil)
		end
	end

	-- Capa 3: casquillo cayendo (o bombeo en escopeta)
	if weaponId == "sg12" then
		local pumpLayers, pumpLen = build("pump_sg12", baseVol * 0.55, 0.97 + math.random() * 0.06)
		for _, l in ipairs(pumpLayers) do
			l.sound.SoundGroup = gunGroup
			l.delay = 0.32
			playAndClean(l, SoundService, pumpLen, false, nil)
		end
	else
		local shellKey = if indoor then "shell_conc" else "shell"
		local shLayers, shLen = build(shellKey, baseVol * (if indoor then 0.24 else 0.16), 0.92 + math.random() * 0.18)
		for _, l in ipairs(shLayers) do
			l.delay = 0.42 + math.random() * 0.20
			playAndClean(l, SoundService, shLen, false, nil)
		end
	end
end

-- Sonido 3D en el mundo (recorte por distancia + antirráfaga para impactos + liberación inmediata con Ended).
function Sfx.at(name: string, where: Vector3 | BasePart, volume: number, range: number, speed: number?)
	local cam = workspace.CurrentCamera
	if cam then
		local pos = if typeof(where) == "Vector3" then where else where.Position
		if (pos - cam.CFrame.Position).Magnitude > range * 1.1 then
			return
		end
	end
	local minGap = RATE_LIMIT[name]
	if minGap then
		local now = os.clock()
		if now - (lastAtTime[name] or 0) < minGap then
			return
		end
		lastAtTime[name] = now
	end
	if activeWorld >= MAX_WORLD_SOUNDS then
		return
	end
	local layers, length = build(name, volume, speed)
	if #layers == 0 then
		return
	end

	local parent: Instance
	local ownedAttachment: Attachment? = nil
	if typeof(where) == "Vector3" then
		local a = Instance.new("Attachment")
		a.WorldPosition = where
		a.Parent = workspace.Terrain
		parent = a
		ownedAttachment = a
	else
		parent = where
	end

	local isShot = string.sub(name, 1, 4) == "shot"
	for i, l in ipairs(layers) do
		l.sound.RollOffMode = Enum.RollOffMode.InverseTapered
		l.sound.RollOffMinDistance = if isShot then math.max(18, range / 12) else range / 14
		l.sound.RollOffMaxDistance = range
		l.sound.SoundGroup = if isShot then gunGroup else group
		if isShot and name ~= "shot_far" then
			local wid = string.sub(name, 6)
			if GUN_EQ[wid] then
				applyGunTone(l.sound, wid, false)
			end
		end
		local owner = if i == #layers then ownedAttachment else nil
		playAndClean(l, parent, length, true, owner)
	end
end

-- Precarga de audios para que el primer disparo y los impactos suenen al instante.
task.spawn(function()
	local ids: { [string]: boolean } = {}
	if Config.EffectsId ~= 0 then
		ids["rbxassetid://" .. Config.EffectsId] = true
	end
	for name, list in pairs(library) do
		for _, id in ipairs(if Config.EffectsId ~= 0 and Config.Regions[name] then {} else list) do
			ids["rbxassetid://" .. id] = true
		end
	end
	if Config.EffectsId == 0 then
		for _, layers in pairs(Config.Fallback) do
			for _, f in ipairs(layers) do
				ids[f[1]] = true
			end
		end
	end
	for _, id in ipairs({ Config.AmbienceId, Config.Ambience.Wind, Config.Ambience.Indoor }) do
		if id ~= 0 then
			ids["rbxassetid://" .. id] = true
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "AudioCargado"
	folder.Parent = SoundService
	local sounds = {}
	for id in pairs(ids) do
		local s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = 0
		s.Parent = folder
		table.insert(sounds, s)
	end
	local cp = game:GetService("ContentProvider")
	task.wait(0.6)
	for i = 1, #sounds, 6 do
		local batch = {}
		for j = i, math.min(i + 5, #sounds) do
			table.insert(batch, sounds[j])
		end
		pcall(function()
			cp:PreloadAsync(batch)
		end)
		task.wait(0.25)
	end
end)

function Sfx.loop(id: number): Sound
	local s = Instance.new("Sound")
	s.Name = "Fondo"
	s.SoundId = "rbxassetid://" .. id
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = group
	s.Parent = SoundService
	s:Play()
	return s
end

function Sfx.muffle(on: boolean)
	local time = if on then 1.6 else 0.2
	TweenService:Create(group, TweenInfo.new(time), { Volume = if on then 0.35 else 1 }):Play()
	TweenService
		:Create(muffler, TweenInfo.new(time), { HighGain = if on then -50 else 0, MidGain = if on then -14 else 0 })
		:Play()
end

return Sfx
