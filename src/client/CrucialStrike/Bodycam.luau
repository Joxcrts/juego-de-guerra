-- BODYCAM: cámara de pecho, arma con apuntado libre, movimiento y disparo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Models = require(Shared.Models)
local Rig = require(Shared.Rig)
local Effects = require(script.Parent.Effects)
local Sfx = require(script.Parent.Sfx)

local player = Players.LocalPlayer
local Action = Shared:WaitForChild("Remotes").Action
local C, M = Config.Bodycam, Config.Move
local W: any = nil -- datos del arma en la mano
local rad = math.rad

export type Stance = "stand" | "crouch" | "prone"

local STANCE_CFG: {
	[Stance]: { camDrop: number, hipDrop: number, speed: number, recoil: number, sway: number, tweenTime: number },
} =
	{
		stand = { camDrop = 0, hipDrop = 0, speed = 1.0, recoil = 1.0, sway = 1.0, tweenTime = 0.24 },
		crouch = { camDrop = -1.45, hipDrop = -0.65, speed = 0.62, recoil = 0.78, sway = 0.75, tweenTime = 0.24 },
		prone = { camDrop = -2.45, hipDrop = -1.15, speed = 0.34, recoil = 0.56, sway = 0.48, tweenTime = 0.34 },
	}

local Bodycam = {}
Bodycam.active = false
Bodycam.menuOpen = false -- inventario abierto: ratón libre
Bodycam.mag = 0
Bodycam.weapon = nil :: string?
Bodycam.slot = nil :: string?
Bodycam.loading = 0 -- hasta cuándo está llenando un cargador
Bodycam.using = false
Bodycam.reloading = false
Bodycam.stamina = M.Stamina
Bodycam.stance = "stand" :: Stance
Bodycam.onEmpty = function() end
Bodycam.onStance = function(_: Stance) end

local yaw, pitch = 0, 0 -- cámara, en grados
local gunYaw, gunPitch = 0, 0 -- arma respecto a la cámara
local shakePitch, shakeRoll = 0, 0
local aim, bob, kick, retract, lower = 0, 0, 0, 0, 0
local firing, aiming, sprintKey, laserOn = false, false, false, false
local nextShot = 0
local smooth = CFrame.new()
local exhausted = false
local drawn = 1 -- 0 = arma guardada, 1 = arma lista
local nextRoofCheck, isUnderRoof = 0, false
local lastCrouchTap = 0

local stanceCamVal = Instance.new("NumberValue")
stanceCamVal.Value = 0
local stanceHipVal = Instance.new("NumberValue")
stanceHipVal.Value = 0
local stanceTweenCam: Tween? = nil
local stanceTweenHip: Tween? = nil
local baseHipChar: Model? = nil
local baseHipHeight = 2.0

local function setStance(nextStance: Stance, instant: boolean?)
	if Bodycam.stance == nextStance and not instant then
		return
	end
	Bodycam.stance = nextStance
	local cfg = STANCE_CFG[nextStance]
	if stanceTweenCam then
		stanceTweenCam:Cancel()
	end
	if stanceTweenHip then
		stanceTweenHip:Cancel()
	end
	if instant then
		stanceCamVal.Value = cfg.camDrop
		stanceHipVal.Value = cfg.hipDrop
	else
		local ti = TweenInfo.new(cfg.tweenTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		stanceTweenCam = TweenService:Create(stanceCamVal, ti, { Value = cfg.camDrop })
		stanceTweenHip = TweenService:Create(stanceHipVal, ti, { Value = cfg.hipDrop })
		if stanceTweenCam then
			stanceTweenCam:Play()
		end
		if stanceTweenHip then
			stanceTweenHip:Play()
		end
	end
	Bodycam.onStance(nextStance)
end

local view: Model? = nil
local handle: BasePart? = nil
local laser: BasePart? = nil

local function buildView(id: string?, mag: string?)
	if view then
		view:Destroy()
		view, handle, laser = nil, nil, nil
	end
	if not id then
		return
	end
	local model = Instance.new("Model")
	model.Name = "VistaArma"
	local h = Instance.new("Part")
	h.Name = "Base"
	h.Size = Vector3.one * 0.1
	h.Transparency = 1
	h.Anchored = true
	h.CanCollide, h.CanQuery, h.CanTouch, h.CastShadow = false, false, false, false
	h.Parent = model
	if not Models.attachWeapon(id, model, h) then
		Models.attach(Models.Defs[id], model, h)
		if mag then
			Models.attach(Models.Defs[mag], model, h, Rig.MagPlace[id])
		end
	end
	local sleeve, glove = Color3.fromRGB(66, 70, 54), Color3.fromRGB(30, 30, 31)
	local function V(x: number, y: number, z: number): Vector3
		return Vector3.new(x, y, z)
	end
	local pistol = id == "pm9"
	local grip = if pistol then CFrame.new(0.01, -0.22, 0.12) else CFrame.new(0.01, -0.24, 0.36)
	local fore = if pistol
		then CFrame.new(-0.07, -0.25, 0.08)
		else CFrame.new(-0.03, -0.12, if id == "sp9" then -0.52 elseif id == "svd" then -0.82 else -0.70)
	Models.attach({
		-- Mano derecha en la empuñadura, izquierda en el guardamanos, y las mangas hacia el cuerpo.
		{ "e", V(0.21, 0.26, 0.28), grip, glove, "Leather" },
		{ "b", V(0.2, 0.06, 0.1), grip * CFrame.new(0, 0.05, -0.12), glove, "Leather" },
		{ "b", V(0.2, 0.06, 0.1), grip * CFrame.new(0, -0.03, -0.12), glove, "Leather" },
		{
			"e",
			V(0.3, 0.3, 1.3),
			grip * CFrame.new(0.17, -0.22, 0.55) * CFrame.Angles(rad(24), rad(16), 0),
			sleeve,
			"Fabric",
		},
		{ "e", V(0.24, 0.2, 0.32), fore, glove, "Leather" },
		{ "b", V(0.05, 0.16, 0.26), fore * CFrame.new(0.1, 0.07, 0), glove, "Leather" },
		{
			"e",
			V(0.3, 0.3, 1.5),
			fore * CFrame.new(-0.27, -0.34, 0.6) * CFrame.Angles(rad(27), rad(-24), 0),
			sleeve,
			"Fabric",
		},
	}, model, h)
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	local tmpl = Models.weaponTemplate(id)
	local mz = (tmpl and tmpl:GetAttribute("MuzzleZ")) or Rig.Muzzle[id] or -1.6
	local my = (tmpl and tmpl:GetAttribute("MuzzleY")) or 0.04
	muzzle.Position = Vector3.new(0, my, mz)
	muzzle.Parent = h
	model.Parent = workspace.CurrentCamera
	view, handle = model, h
	local dot = Instance.new("Part")
	dot.Shape = Enum.PartType.Ball
	dot.Size = Vector3.one * 0.12
	dot.Color = Color3.fromRGB(255, 40, 30)
	dot.Material = Enum.Material.Neon
	dot.Anchored = true
	dot.CanCollide, dot.CanQuery, dot.CanTouch, dot.CastShadow = false, false, false, false
	dot.Transparency = 1
	dot.Parent = model
	laser = dot
end

-- El servidor avisa de qué arma lleva, su cargador y sus balas.
local shown = ""
function Bodycam.equip(d: any)
	Bodycam.mag = d.rounds
	Bodycam.slot = d.slot
	local key = (d.id or "") .. "/" .. (d.mag or "")
	if d.id ~= Bodycam.weapon then
		drawn = 0
		firing = false
		if Bodycam.active and d.id then
			Sfx.play(if d.id == "sg12" then "equip_sg12" else "equip_kv7", 0.42, if d.id == "pm9" then 1.2 else 1.0)
		end
	end
	Bodycam.weapon = d.id
	W = d.id and Items.Defs[d.id].weapon
	if Bodycam.active and key ~= shown then
		shown = key
		buildView(d.id, d.mag)
	end
end

function Bodycam.start(startYaw: number)
	yaw, pitch, gunYaw, gunPitch = math.deg(startYaw), 0, 0, 0
	Bodycam.mag, Bodycam.weapon, Bodycam.loading = 0, nil, 0
	shown = ""
	Bodycam.using, Bodycam.reloading, Bodycam.menuOpen = false, false, false
	Bodycam.stamina, exhausted = M.Stamina, false
	firing, aiming = false, false
	nextRoofCheck, isUnderRoof = 0, false
	baseHipChar = nil
	setStance("stand", true)
	smooth = CFrame.Angles(0, startYaw, 0)
	Bodycam.active = true
end

function Bodycam.stop()
	Bodycam.active = false
	firing, aiming = false, false
	setStance("stand", true)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.CameraOffset = Vector3.zero
		if baseHipChar == char then
			hum.HipHeight = baseHipHeight
		end
	end
	baseHipChar = nil
	if view then
		view:Destroy()
		view, handle, laser = nil, nil, nil
	end
	Lighting.ExposureCompensation = 0.06
end

-- Sacudida al recibir un impacto.
function Bodycam.jolt(power: number)
	shakePitch += (math.random() - 0.3) * power
	shakeRoll += (math.random() - 0.5) * power * 2
end

local function character(): (Model?, Humanoid?, BasePart?)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return char, humanoid, root :: BasePart?
end

local cachedRayParams = RaycastParams.new()
cachedRayParams.FilterType = Enum.RaycastFilterType.Exclude
local cachedRayChar: Model? = nil
local function rayParams(char: Model): RaycastParams
	if cachedRayChar ~= char then
		cachedRayChar = char
		cachedRayParams.FilterDescendantsInstances =
			{ char, workspace.CurrentCamera, workspace:FindFirstChild("Bags") or char }
	end
	return cachedRayParams
end

local function shoot(char: Model, camCF: CFrame)
	local h = handle
	if not h then
		return
	end
	if Bodycam.mag <= 0 then
		firing = false
		Sfx.play("empty", 0.6)
		Bodycam.onEmpty()
		return
	end
	Bodycam.mag -= 1
	nextShot = os.clock() + W.interval
	local muzzle = (h:FindFirstChild("Muzzle") :: Attachment).WorldPosition
	-- La bala va a donde apuntan las miras, no al centro de la pantalla.
	local sight = camCF * CFrame.Angles(rad(gunPitch), rad(gunYaw), 0)
	local hit = workspace:Raycast(sight.Position, sight.LookVector * W.range, rayParams(char))
	local target = if hit then hit.Position else sight.Position + sight.LookVector * W.range
	local dir = target - muzzle
	if dir:Dot(sight.LookVector) < 0.8 then
		muzzle, dir = sight.Position, sight.LookVector -- pegado a una pared
	end
	Action:FireServer("fire", muzzle, dir.Unit)
	Sfx.weaponShot(Bodycam.weapon or "kv7", isUnderRoof, 1.0, (W.pitch or 1) * (0.97 + math.random() * 0.06))
	Effects.localShot(muzzle, target, hit and hit.Normal, hit and hit.Instance, hit and hit.Material.Name)
	local sway = char:GetAttribute("Sway") or 1
	local stanceRecoil = STANCE_CFG[Bodycam.stance].recoil
	local control = (if aiming then 0.75 else 1.1) * (0.8 + 0.2 * sway) * stanceRecoil
	gunPitch += W.kickUp * control
	gunYaw += (math.random() - 0.5) * 2 * W.kickSide * control
	pitch += W.kickUp * 0.35 * control
	kick = 1
	shakeRoll += (math.random() - 0.5) * 1.6 * C.Shake
	shakePitch += 0.35 * C.Shake
end

UserInputService.InputBegan:Connect(function(input, typed)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		sprintKey = true
		if Bodycam.active and not Bodycam.menuOpen and not typed and Bodycam.stance ~= "stand" then
			setStance("stand")
		end
	end
	if typed or not Bodycam.active or Bodycam.menuOpen then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		firing = true
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		aiming = true
	elseif input.KeyCode == Enum.KeyCode.C then
		local now = os.clock()
		if now - lastCrouchTap <= 0.32 then
			lastCrouchTap = 0
			setStance(if Bodycam.stance == "prone" then "crouch" else "prone")
		else
			lastCrouchTap = now
			setStance(if Bodycam.stance == "crouch" then "stand" else "crouch")
		end
	elseif input.KeyCode == Enum.KeyCode.Z then
		setStance(if Bodycam.stance == "prone" then "stand" else "prone")
	elseif input.KeyCode == Enum.KeyCode.Space and Bodycam.stance ~= "stand" then
		setStance("stand")
	elseif input.KeyCode == Enum.KeyCode.R then
		Action:FireServer("reload")
	elseif input.KeyCode == Enum.KeyCode.T then
		laserOn = not laserOn
	elseif input.KeyCode == Enum.KeyCode.One then
		Action:FireServer("swap", "primary")
	elseif input.KeyCode == Enum.KeyCode.Two then
		Action:FireServer("swap", "secondary")
	elseif input.KeyCode == Enum.KeyCode.Three then
		Action:FireServer("swap", "holster")
	elseif input.KeyCode == Enum.KeyCode.X then
		Action:FireServer("cancel")
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		firing = false
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		aiming = false
	elseif input.KeyCode == Enum.KeyCode.LeftShift then
		sprintKey = false
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	firing, aiming, sprintKey = false, false, false
end)

local function look(delta: Vector2)
	local scale = C.Sensitivity * (if aiming then 0.6 else 1)
	local limit = if aiming then C.FreeAimAds else C.FreeAim
	gunYaw -= delta.X * scale
	gunPitch -= delta.Y * scale
	-- Lo que se pasa del límite gira la cámara.
	local overYaw = gunYaw - math.clamp(gunYaw, -limit, limit)
	local overPitch = gunPitch - math.clamp(gunPitch, -limit * 0.7, limit * 0.7)
	yaw += overYaw
	pitch += overPitch
	gunYaw -= overYaw
	gunPitch -= overPitch
end

-- Caché para ocultar el propio cuerpo solo cuando cambia el personaje o se añaden piezas (no cada frame).
local hiddenChar: Model? = nil
local hiddenConn: RBXScriptConnection? = nil
local function hideBody(char: Model)
	if hiddenChar == char then
		return
	end
	if hiddenConn then
		hiddenConn:Disconnect()
		hiddenConn = nil
	end
	hiddenChar = char
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		end
	end
	hiddenConn = char.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		end
	end)
end

local nextFrontCheck, cachedPush = 0, 0

local function update(dt: number)
	if not Bodycam.active then
		return
	end
	local camera = workspace.CurrentCamera
	local char, humanoid, root = character()
	if not (char and humanoid and root) then
		return
	end
	dt = math.min(dt, 0.1)
	camera.CameraType = Enum.CameraType.Scriptable
	local free = Bodycam.menuOpen
	local touchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	if not touchOnly then
		UserInputService.MouseBehavior = if free then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = free
	end
	local dead = humanoid.Health <= 0

	if free or dead then
		firing, aiming = false, false
	else
		look(UserInputService:GetMouseDelta())
	end

	-- La cámara persigue despacio al arma.
	local k = 1 - math.exp(-C.Follow * (if aiming then 2.5 else 1) * dt)
	yaw += gunYaw * k
	local minPitch = if Bodycam.stance == "prone" then -32 else -78
	local maxPitch = if Bodycam.stance == "prone" then 62 else 78
	pitch = math.clamp(pitch + gunPitch * k, minPitch, maxPitch)
	gunYaw -= gunYaw * k
	gunPitch -= gunPitch * k

	-- Postura táctica: HipHeight y CameraOffset suaves
	if baseHipChar ~= char then
		baseHipChar = char
		baseHipHeight = humanoid.HipHeight
	end
	local stanceCfg = STANCE_CFG[Bodycam.stance]
	humanoid.HipHeight = math.max(0.25, baseHipHeight + stanceHipVal.Value)
	humanoid.CameraOffset = Vector3.new(0, stanceCamVal.Value, 0)
	humanoid.JumpPower = if Bodycam.stance == "prone" then 0 else 44

	-- Movimiento y resistencia
	local moving = humanoid.MoveDirection.Magnitude > 0.1
	local load = char:GetAttribute("Load") or 0
	local speedMult = (char:GetAttribute("Speed") or 1) * (1 - load * 0.45)
	local forward = humanoid.MoveDirection:Dot(CFrame.Angles(0, rad(yaw), 0).LookVector) > 0.3
	local sprint = sprintKey
		and Bodycam.stance == "stand"
		and moving
		and forward
		and not aiming
		and not firing
		and not exhausted
		and not Bodycam.using
		and not Bodycam.reloading
		and (char:GetAttribute("Speed") or 1) > 0.75
	if sprint then
		Bodycam.stamina = math.max(0, Bodycam.stamina - dt * (1 + load * 1.6))
		if Bodycam.stamina == 0 then
			exhausted = true
		end
	else
		Bodycam.stamina = math.min(M.Stamina, Bodycam.stamina + dt * M.Recover)
		if Bodycam.stamina > M.Stamina * 0.3 then
			exhausted = false
		end
	end
	local baseSpeed = if sprint then M.Sprint elseif aiming then M.Aim else M.Walk
	humanoid.WalkSpeed = baseSpeed * stanceCfg.speed * speedMult
	humanoid.AutoRotate = false
	local flat = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local speed = flat.Magnitude

	-- Cámara
	local base: CFrame
	if dead then
		-- Al morir, la bodycam cae con el cuerpo.
		local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
		local cf = (torso :: BasePart).CFrame
		base = cf * CFrame.new(0, 0.35, -1.15)
		smooth = smooth:Lerp(base.Rotation, 1 - math.exp(-9 * dt))
		camera.CFrame = CFrame.new(base.Position) * smooth
		buildView(nil)
		hideBody(char)
		return
	end
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, rad(yaw), 0)
	local t = os.clock()
	bob += dt * speed * 0.62
	local swayMult = (if W then W.handling else 1)
		* (char:GetAttribute("Sway") or 1)
		* stanceCfg.sway
		* (1 + load * 0.5)
		* (1 + (1 - Bodycam.stamina / M.Stamina) * 1.2)
	local step = math.clamp(speed / 17, 0, 1) * C.Shake
	shakePitch *= math.exp(-9 * dt)
	shakeRoll *= math.exp(-8 * dt)
	local noise = function(seed: number, f: number): number
		return math.noise(t * f, seed, 0) * 2
	end
	local pain = if char:GetAttribute("Pain") then 1 else 0
	local idle = (0.35 + pain * 0.5) * C.Shake
	local rot = CFrame.Angles(0, rad(yaw + noise(1, 0.5) * idle + math.sin(bob * 0.5) * step * 0.9), 0)
		* CFrame.Angles(
			rad(pitch + shakePitch + noise(2, 0.6) * idle + math.abs(math.sin(bob * 0.5)) * -step * 1.5),
			0,
			0
		)
		* CFrame.Angles(
			0,
			0,
			rad(shakeRoll + noise(3, 0.4) * idle + pain * noise(9, 7) * 0.25 + math.cos(bob * 0.5) * step * 1.5)
		)
	smooth = smooth:Lerp(rot, 1 - math.exp(-(if aiming then 34 else 24) * dt))
	local offset = C.Offset
		+ Vector3.new(0, stanceCamVal.Value, 0)
		+ Vector3.new(math.sin(bob * 0.5) * 0.07, math.abs(math.cos(bob * 0.5)) * 0.11 - 0.05, 0) * step
	local origin = root.Position + Vector3.new(0, math.max(0.15, 0.6 + stanceCamVal.Value * 0.25), 0)
	local wanted = root.Position + CFrame.Angles(0, rad(yaw), 0) * offset
	local params = rayParams(char)
	local wall = workspace:Raycast(origin, wanted - origin, params)
	local pos = if wall then wall.Position + wall.Normal * 0.15 else wanted
	-- Margen de seguridad contra el suelo para evitar que la cámara atraviese el terreno al acostarse
	local floorHit = workspace:Raycast(Vector3.new(pos.X, root.Position.Y + 1.5, pos.Z), Vector3.new(0, -8, 0), params)
	if floorHit then
		local minY = floorHit.Position.Y + 0.85
		if pos.Y < minY then
			pos = Vector3.new(pos.X, minY, pos.Z)
		end
	end
	camera.CFrame = CFrame.new(pos) * smooth
	aim += ((if aiming then 1 else 0) - aim) * (1 - math.exp(-13 * dt))
	local targetAimFov = (W and W.aimFov) or C.AimFov
	camera.FieldOfView = C.Fov + (targetAimFov - C.Fov) * aim

	-- Exposición automática: raycast de techo a 5 Hz en vez de cada frame.
	if t >= nextRoofCheck then
		nextRoofCheck = t + 0.2
		isUnderRoof = workspace:Raycast(pos, Vector3.new(0, 60, 0), params) ~= nil
	end
	local target = if isUnderRoof then 0.44 else 0.06
	Lighting.ExposureCompensation += (target - Lighting.ExposureCompensation) * (1 - math.exp(-1.1 * dt))

	-- Oculta tu propio cuerpo
	hideBody(char)

	-- Arma
	local h = handle
	local id = Bodycam.weapon
	if not (h and view and id and W) then
		return
	end
	drawn += (1 - drawn) * (1 - math.exp(-8 * dt))
	kick *= math.exp(-15 * dt)
	if t >= nextFrontCheck then
		nextFrontCheck = t + 0.065
		local front = workspace:Raycast(pos, camera.CFrame.LookVector * 2.6, params)
		cachedPush = if front then math.clamp((2.6 - front.Distance) / 1.6, 0, 1) else 0
	end
	local push = cachedPush
	retract += (push - retract) * (1 - math.exp(-12 * dt))
	local down = if sprint or Bodycam.using
		then 1
		elseif Bodycam.reloading or os.clock() < Bodycam.loading then 0.55
		else 0
	lower += (down - lower) * (1 - math.exp(-9 * dt))
	local wobble = 0.35 * swayMult
	local dirCF = camera.CFrame * CFrame.Angles(rad(gunPitch), rad(gunYaw), 0)
	local pistol = id == "pm9"
	local hip = CFrame.new(
		if pistol then 0.24 else 0.34,
		if pistol then -0.34 else -0.42,
		if pistol then -1.15 else -1.0
	) * CFrame.Angles(0, rad(1.5), 0)
	local ads = CFrame.new(0, -(Rig.Sight[id] or 0.26), if pistol then -1.12 elseif id == "svd" then -0.72 else -0.84)
	local place = hip:Lerp(ads, aim)
	h.CFrame = dirCF
		* place
		* CFrame.new(
			math.sin(bob * 0.5) * 0.03 * step * (1 - aim * 0.85),
			-math.abs(math.cos(bob * 0.5)) * 0.03 * step * (1 - aim * 0.85) - lower * 0.22 - (1 - drawn) * 0.8,
			kick * 0.09 + retract * 0.7
		)
		* CFrame.Angles(
			rad(noise(5, 0.7) * wobble * (1 - aim * 0.9) + kick * 1.2 - lower * 28 + retract * 22 - (1 - drawn) * 30),
			rad(noise(6, 0.6) * wobble * (1 - aim * 0.9) + lower * 24),
			rad(lower * 10)
		)

	if laser then
		laser.Transparency = 1
		if laserOn and lower < 0.3 then
			local hit = workspace:Raycast(dirCF.Position, dirCF.LookVector * 400, params)
			if hit then
				laser.Transparency = 0
				laser.Position = hit.Position
				laser.Size = Vector3.one * math.clamp(hit.Distance / 160, 0.07, 0.6)
			end
		end
	end

	if
		firing
		and not Bodycam.reloading
		and lower < 0.4
		and retract < 0.6
		and drawn > 0.85
		and os.clock() >= nextShot
	then
		shoot(char, camera.CFrame)
		if not W.auto then
			firing = false
		end
	end
end

RunService:BindToRenderStep("CrucialBodycam", Enum.RenderPriority.Camera.Value + 5, update)

-- API táctil para móviles y tablets (usada por MobileUi)
function Bodycam.touchLook(delta: Vector2)
	if Bodycam.active and not Bodycam.menuOpen then
		look(delta)
	end
end

function Bodycam.setFiring(on: boolean)
	firing = on and Bodycam.active and not Bodycam.menuOpen
end

function Bodycam.toggleAiming(): boolean
	if not Bodycam.active or Bodycam.menuOpen then
		aiming = false
		return false
	end
	aiming = not aiming
	return aiming
end

function Bodycam.toggleSprint(): boolean
	sprintKey = not sprintKey
	return sprintKey
end

function Bodycam.toggleLaser(): boolean
	laserOn = not laserOn
	return laserOn
end

function Bodycam.setStance(nextStance: Stance)
	if Bodycam.active and not Bodycam.menuOpen then
		setStance(nextStance)
	end
end

function Bodycam.cycleStance(): Stance
	local nxt: Stance = if Bodycam.stance == "stand"
		then "crouch"
		elseif Bodycam.stance == "crouch" then "prone"
		else "stand"
	Bodycam.setStance(nxt)
	return Bodycam.stance
end

return Bodycam
