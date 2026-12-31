-- RIG: esqueleto de los enemigos (nombres R15) con postura de dos manos calculada por cinemática inversa.
local Models = require(script.Parent.Models)
local Rig = {}
local V, C, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad

-- Hueso, padre, tamaño (caja de impacto), unión en el padre, unión en el hueso
Rig.Bones = {
	{ "LowerTorso", "HumanoidRootPart", V(1.2, 0.6, 0.78), C(0, -0.3, 0), C(0, 0, 0), "Root" },
	{ "UpperTorso", "LowerTorso", V(1.44, 1.3, 0.84), C(0, 0.25, 0), C(0, -0.65, 0), "Waist" },
	{ "Head", "UpperTorso", V(0.86, 1.02, 0.94), C(0, 0.78, 0), C(0, -0.5, 0), "Neck" },
	{ "LeftUpperLeg", "LowerTorso", V(0.62, 1.2, 0.66), C(-0.33, -0.15, 0), C(0, 0.6, 0), "LeftHip" },
	{ "LeftLowerLeg", "LeftUpperLeg", V(0.5, 1.1, 0.54), C(0, -0.58, 0), C(0, 0.55, 0), "LeftKnee" },
	{ "LeftFoot", "LeftLowerLeg", V(0.44, 0.3, 0.9), C(0, -0.52, 0), C(0, 0.15, 0), "LeftAnkle" },
	{ "RightUpperLeg", "LowerTorso", V(0.62, 1.2, 0.66), C(0.33, -0.15, 0), C(0, 0.6, 0), "RightHip" },
	{ "RightLowerLeg", "RightUpperLeg", V(0.5, 1.1, 0.54), C(0, -0.58, 0), C(0, 0.55, 0), "RightKnee" },
	{ "RightFoot", "RightLowerLeg", V(0.44, 0.3, 0.9), C(0, -0.52, 0), C(0, 0.15, 0), "RightAnkle" },
	{ "LeftUpperArm", "UpperTorso", V(0.46, 1.0, 0.48), C(-0.86, 0.42, 0), C(0, 0.45, 0), "LeftShoulder" },
	{ "LeftLowerArm", "LeftUpperArm", V(0.4, 0.94, 0.42), C(0, -0.45, 0), C(0, 0.43, 0), "LeftElbow" },
	{ "LeftHand", "LeftLowerArm", V(0.3, 0.36, 0.36), C(0, -0.43, 0), C(0, 0.12, 0), "LeftWrist" },
	{ "RightUpperArm", "UpperTorso", V(0.46, 1.0, 0.48), C(0.86, 0.42, 0), C(0, 0.45, 0), "RightShoulder" },
	{ "RightLowerArm", "RightUpperArm", V(0.4, 0.94, 0.42), C(0, -0.45, 0), C(0, 0.43, 0), "RightElbow" },
	{ "RightHand", "RightLowerArm", V(0.3, 0.36, 0.36), C(0, -0.43, 0), C(0, 0.12, 0), "RightWrist" },
} :: { any }
Rig.HipHeight = 2.05

-- Brazo de dos tramos: devuelve la orientación del brazo y del antebrazo para llegar al objetivo.
local function reach(from: Vector3, to: Vector3, a: number, b: number, pole: Vector3): (CFrame, CFrame)
	local diff = to - from
	local d = math.clamp(diff.Magnitude, 0.2, a + b - 0.02)
	local dir = diff.Unit
	local x = (a * a - b * b + d * d) / (2 * d)
	local h = math.sqrt(math.max(0, a * a - x * x))
	local side = (pole - dir * pole:Dot(dir)).Unit
	local elbow = from + dir * x + side * h
	local wrist = from + dir * d
	-- El eje -Y de cada tramo apunta hacia el siguiente.
	local function limb(p: Vector3, q: Vector3): CFrame
		return CFrame.lookAt(p, q, side) * A(rad(90), 0, 0)
	end
	return limb(from, elbow), limb(elbow, wrist)
end

-- Postura con arma: los C0 de brazos y cintura. gun = arma respecto al torso alto.
function Rig.pose(weapon: string?): ({ [string]: CFrame }, CFrame)
	local pistol = weapon == "pm9"
	local blade = if pistol then 0 else rad(-24) -- cuerpo de lado para acercar el hombro izquierdo
	local pose = {
		Waist = C(0, 0.25, 0) * A(0, blade, 0),
		Neck = C(0, 0.78, 0) * A(0, -blade, 0) * A(rad(-4), 0, rad(if pistol then 0 else -7)),
	}
	local gun = if pistol then C(0.04, 0.4, -1.42) else A(0, -blade, 0) * C(0.34, 0.27, -1.26)
	local grip = gun * V(0, -0.24, if pistol then 0.12 else 0.36)
	local fore = gun
		* (if pistol then V(-0.08, -0.26, 0.08) else V(-0.03, -0.12, if weapon == "sp9" then -0.6 else -0.62))
	for _, s in ipairs({ { "Left", -1, fore }, { "Right", 1, grip } }) do
		local side, sign, target = s[1] :: string, s[2] :: number, s[3] :: Vector3
		local upper, lower = reach(V(sign * 0.86, 0.42, 0), target, 0.9, 1.02, V(sign * 0.75, -1, 0.15))
		pose[side .. "Shoulder"] = upper
		pose[side .. "Elbow"] = C(0, -0.45, 0) * (upper.Rotation:Inverse() * lower.Rotation)
	end
	return pose, gun
end

local function bonesOf(model: Model): { [string]: BasePart }
	local bones = {}
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") then
			bones[p.Name] = p
		end
	end
	return bones
end

local function renew(model: Model, name: string): Model
	local old = model:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local new = Instance.new("Model")
	new.Name = name
	return new
end

-- outfit: datos de Models.Outfits
function Rig.build(outfit: any): Model
	local model = Instance.new("Model")
	local bones: { [string]: BasePart } = {}
	local function bone(name: string, size: Vector3): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Transparency = 1
		p.CanCollide = false
		p.CastShadow = false
		p.Color = outfit.skin
		p.Parent = model
		bones[name] = p
		return p
	end
	local root = bone("HumanoidRootPart", V(1.6, 2, 1))
	root.CanCollide = true
	root.CanQuery = false
	for _, b in ipairs(Rig.Bones) do
		local p = bone(b[1], b[3])
		local m = Instance.new("Motor6D")
		m.Name = b[6]
		m.Part0, m.Part1 = bones[b[2]], p
		m.C0, m.C1 = b[4], b[5]
		m.Parent = p
		p.CFrame = bones[b[2]].CFrame * b[4] * b[5]:Inverse()
	end
	local looks = Instance.new("Model")
	looks.Name = "Cuerpo"
	Models.attach(Models.body(outfit), looks, nil, nil, bones)
	looks.Parent = model
	model.PrimaryPart = root
	return model
end

-- Humanoide listo para caminar (enemigos y jugadores usan el mismo).
function Rig.humanoid(model: Model): Humanoid
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R15
	h.AutomaticScalingEnabled = false
	h.HipHeight = Rig.HipHeight
	h.BreakJointsOnDeath = false
	h.RequiresNeck = false
	h.Parent = model
	return h
end

function Rig.dress(model: Model, wear: { string })
	local clothes = renew(model, "Equipo")
	local bones = bonesOf(model)
	for _, id in ipairs(wear) do
		if Models.Defs[id] then
			Models.attach(Models.Defs[id], clothes, nil, nil, bones)
		end
	end
	clothes.Parent = model
end

-- Pone el arma en las manos y coloca los brazos. Sin arma, brazos caídos.
function Rig.arm(model: Model, weapon: string?, mag: string?)
	local bones = bonesOf(model)
	local pose, gun = {} :: { [string]: CFrame }, CFrame.new()
	if weapon then
		pose, gun = Rig.pose(weapon)
	end
	for _, b in ipairs(Rig.Bones) do
		local name = b[6]
		if name == "Waist" or name == "Neck" or name:find("Shoulder") or name:find("Elbow") then
			local m = bones[b[1]]:FindFirstChild(name) :: Motor6D
			m.C0 = pose[name] or b[4]
		end
	end
	-- Recoloca las piezas también donde no hay física (iconos del inventario).
	local at: { [BasePart]: CFrame } = {}
	for _, b in ipairs(Rig.Bones) do
		local m = bones[b[1]]:FindFirstChild(b[6]) :: Motor6D
		bones[b[1]].CFrame = bones[b[2]].CFrame * m.C0 * m.C1:Inverse()
		at[bones[b[1]]] = bones[b[1]].CFrame
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Weld") and d.Part0 and d.Part1 and at[d.Part0] then
			d.Part1.CFrame = at[d.Part0] * d.C0
		end
	end
	local held = renew(model, "Arma")
	if weapon then
		if not Models.attachWeapon(weapon, held, bones.UpperTorso, gun) then
			Models.attach(Models.Defs[weapon], held, bones.UpperTorso, gun)
			if mag then
				Models.attach(Models.Defs[mag], held, bones.UpperTorso, gun * Rig.MagPlace[weapon])
			end
		end
	end
	held.Parent = model
end

-- Dónde encaja el cargador y a qué altura quedan las miras de cada arma.
Rig.MagPlace = {
	kv7 = C(0, -0.2, -0.22),
	sp9 = C(0, -0.3, -0.24),
	pm9 = C(0, -0.24, 0.115) * A(rad(-12), 0, 0),
	sg12 = C(0, -0.1, -0.5),
	svd = C(0, -0.22, -0.1),
} :: { [string]: CFrame }
Rig.Sight = { kv7 = 0.348, sp9 = 0.336, pm9 = 0.202, sg12 = 0.280, svd = 0.238 } :: { [string]: number }
Rig.Muzzle = { kv7 = -1.74, sp9 = -1.24, pm9 = -0.54, sg12 = -1.79, svd = -2.14 } :: { [string]: number }

return Rig
