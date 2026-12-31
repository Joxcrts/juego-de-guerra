--!strict
-- MAPEXPANSIONBUILDER: expansión modular de relieve (lomas, bermas, cráteres y bordes elevados),
-- casas/edificios altos explorables optimizados (sin ladrillos duplicados), LootSpawns aleatorios y maleza de camuflaje.
local MapExpansionBuilder = {}

local COLORS = {
	Concrete = Color3.fromRGB(122, 120, 114),
	ConcreteDark = Color3.fromRGB(84, 84, 80),
	PlasterWarm = Color3.fromRGB(148, 140, 124),
	PlasterGrey = Color3.fromRGB(126, 130, 126),
	BrickMuted = Color3.fromRGB(118, 76, 64),
	Wood = Color3.fromRGB(98, 78, 56),
	WoodDark = Color3.fromRGB(68, 54, 40),
	RoofRust = Color3.fromRGB(84, 58, 46),
	RoofSlate = Color3.fromRGB(62, 66, 68),
	Steel = Color3.fromRGB(62, 66, 64),
	Mattress = Color3.fromRGB(134, 136, 126),
	OliveCrate = Color3.fromRGB(66, 78, 50),
	CamoStash = Color3.fromRGB(62, 74, 44),
	MedWhite = Color3.fromRGB(194, 196, 192),
	OfficeGrey = Color3.fromRGB(88, 94, 96),
}

local BUSH_PALETTE = {
	Color3.fromRGB(62, 76, 42),
	Color3.fromRGB(52, 66, 36),
	Color3.fromRGB(76, 84, 46),
	Color3.fromRGB(86, 84, 50),
	Color3.fromRGB(48, 60, 34),
}

local floorRayParams = RaycastParams.new()
floorRayParams.FilterType = Enum.RaycastFilterType.Include

local function refreshFloorFilter()
	local list: { Instance } = { workspace.Terrain }
	local maps = workspace:FindFirstChild("Maps")
	if maps then
		local sb = maps:FindFirstChild("SueloBase", true)
		if sb then
			table.insert(list, sb)
		end
	end
	floorRayParams.FilterDescendantsInstances = list
end

local function groundY(x: number, z: number): number
	local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -180, 0), floorRayParams)
	return if hit then hit.Position.Y else 0
end

local function minGround4(x: number, z: number, hx: number, hz: number): number
	local gy = groundY(x, z)
	for _, off in ipairs({ { hx, hz }, { -hx, hz }, { hx, -hz }, { -hx, -hz } }) do
		local cy = groundY(x + off[1], z + off[2])
		if cy < gy then
			gy = cy
		end
	end
	return gy
end

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	collide: boolean,
	shadow: boolean
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.Anchored = true
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	p.CastShadow = shadow
	p.Parent = parent
	return p
end

local function makeEllipsoid(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	collide: boolean
): Part
	local p = makePart(parent, name, size, cf, color, mat, collide, false)
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.Sphere
	sm.Parent = p
	return p
end

-- Muro con ventana real (antepecho, dintel y dos mochetas laterales: solo 4 piezas limpias en vez de decenas de ladrillos)
local function buildWindowWall(
	parent: Instance,
	baseCF: CFrame,
	localCF: CFrame,
	width: number,
	height: number,
	thick: number,
	winW: number,
	sillH: number,
	winH: number,
	col: Color3,
	mat: Enum.Material
)
	local sideW = (width - winW) * 0.5
	local topH = height - (sillH + winH)
	local wcf = baseCF * localCF
	makePart(
		parent,
		"MuroAntepecho",
		Vector3.new(winW, sillH, thick),
		wcf * CFrame.new(0, sillH * 0.5, 0),
		col,
		mat,
		true,
		true
	)
	if topH > 0.2 then
		makePart(
			parent,
			"MuroDintel",
			Vector3.new(winW, topH, thick),
			wcf * CFrame.new(0, sillH + winH + topH * 0.5, 0),
			col,
			mat,
			true,
			false
		)
	end
	if sideW > 0.2 then
		makePart(
			parent,
			"MuroMochetaIzq",
			Vector3.new(sideW, height, thick),
			wcf * CFrame.new(-(winW * 0.5 + sideW * 0.5), height * 0.5, 0),
			col,
			mat,
			true,
			true
		)
		makePart(
			parent,
			"MuroMochetaDer",
			Vector3.new(sideW, height, thick),
			wcf * CFrame.new(winW * 0.5 + sideW * 0.5, height * 0.5, 0),
			col,
			mat,
			true,
			true
		)
	end
	-- Alféizar decorativo sin colisión
	makePart(
		parent,
		"Alfeizar",
		Vector3.new(winW + 0.5, 0.25, thick + 0.35),
		wcf * CFrame.new(0, sillH - 0.1, 0),
		COLORS.ConcreteDark,
		Enum.Material.Concrete,
		false,
		false
	)
end

-- Muro con abertura de puerta limpia (3 piezas + hoja de puerta abierta)
local function buildDoorWall(
	parent: Instance,
	baseCF: CFrame,
	localCF: CFrame,
	width: number,
	height: number,
	thick: number,
	doorW: number,
	doorH: number,
	col: Color3,
	mat: Enum.Material,
	withOpenLeaf: boolean
)
	local sideW = (width - doorW) * 0.5
	local topH = height - doorH
	local wcf = baseCF * localCF
	if sideW > 0.2 then
		makePart(
			parent,
			"MuroPuertaIzq",
			Vector3.new(sideW, height, thick),
			wcf * CFrame.new(-(doorW * 0.5 + sideW * 0.5), height * 0.5, 0),
			col,
			mat,
			true,
			true
		)
		makePart(
			parent,
			"MuroPuertaDer",
			Vector3.new(sideW, height, thick),
			wcf * CFrame.new(doorW * 0.5 + sideW * 0.5, height * 0.5, 0),
			col,
			mat,
			true,
			true
		)
	end
	if topH > 0.2 then
		makePart(
			parent,
			"MuroPuertaDintel",
			Vector3.new(doorW, topH, thick),
			wcf * CFrame.new(0, doorH + topH * 0.5, 0),
			col,
			mat,
			true,
			false
		)
	end
	if withOpenLeaf then
		-- Puerta abierta girada 105° desde la bisagra para paso fluido R15/R6
		local hinge = wcf
			* CFrame.new(-doorW * 0.5 + 0.1, doorH * 0.5, -thick * 0.5)
			* CFrame.Angles(0, math.rad(105), 0)
		makePart(
			parent,
			"PuertaAbierta",
			Vector3.new(doorW - 0.2, doorH - 0.15, 0.28),
			hinge * CFrame.new((doorW - 0.2) * 0.5, 0, 0),
			COLORS.WoodDark,
			Enum.Material.WoodPlanks,
			true,
			false
		)
	end
end

local function addLootSpawn(
	lootSpawnsFolder: Instance,
	cf: CFrame,
	kind: string,
	chance: number,
	size: Vector3,
	col: Color3,
	mat: Enum.Material
)
	local p = Instance.new("Part")
	p.Name = "LootSpawn"
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = mat
	p.Anchored = true
	p.CanCollide = true
	p.CanQuery = true
	p.CanTouch = false
	p.CastShadow = false
	p:SetAttribute("kind", kind)
	p:SetAttribute("chance", chance)
	p:SetAttribute("Tag", "MapExpansion")
	p.Parent = lootSpawnsFolder
end

-- ============================================================================
-- 1. RELIEVE DEL TERRENO: BORDES ELEVADOS, LOMAS TÁCTICAS Y CRÁTERES/ZANJAS
-- ============================================================================
local function sculptTerrainRelief(): number
	local Terrain = workspace.Terrain
	pcall(function()
		(Terrain :: any).Decoration = true
		Terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(116, 132, 86))
		Terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(110, 100, 82))
		Terrain:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(80, 68, 52))
	end)

	local RES = 4
	local zonesBuilt = 0

	local function writeEllipticHill(
		cx: number,
		cz: number,
		rx: number,
		rz: number,
		yaw: number,
		peakH: number,
		seed: number,
		isCrater: boolean,
		isTrench: boolean
	)
		local pad = math.max(rx, rz) + 6
		local reg =
			Region3.new(Vector3.new(cx - pad, -8, cz - pad), Vector3.new(cx + pad, math.ceil(peakH + 6), cz + pad))
				:ExpandToGrid(RES)
		local mats, occs = Terrain:ReadVoxels(reg, RES)
		local sz = mats.Size
		local minP = reg.CFrame.Position - reg.Size * 0.5
		local cosY, sinY = math.cos(yaw), math.sin(yaw)

		for ix = 1, sz.X do
			local wx = minP.X + (ix - 0.5) * RES
			for iz = 1, sz.Z do
				local wz = minP.Z + (iz - 0.5) * RES
				local dx, dz = wx - cx, wz - cz
				local lx = (dx * cosY + dz * sinY) / rx
				local lz = (-dx * sinY + dz * cosY) / rz
				local d = math.sqrt(lx * lx + lz * lz)
				if d < 1 then
					local n = math.noise(wx * 0.065, wz * 0.065, seed * 0.37)
					local surfH = -3.0
					local mat = Enum.Material.Grass

					if isCrater then
						-- Cráter de explosión: anillo exterior elevado (+3.2..+4.4 studs) con pozo interior de barro (0.15 studs)
						if d < 0.44 then
							local t = d / 0.44
							surfH = 0.18 + (peakH * 0.32) * (t * t)
							mat = if d < 0.28 then Enum.Material.Mud else Enum.Material.Ground
						else
							local ring = math.sin(math.pi * (d - 0.36) / 0.64)
							surfH = -2.2 + (peakH + 2.2) * math.max(0, ring) * (0.9 + n * 0.16)
							mat = if d < 0.68 then Enum.Material.Ground else Enum.Material.Grass
						end
					elseif isTrench then
						-- Zanja / trinchera natural alargada: canal central de barro flanqueado por dos bermas de tierra/pasto
						local absZ = math.abs(lz)
						local lenFade = math.cos(math.pi * 0.5 * math.clamp(math.abs(lx), 0, 1))
						if absZ < 0.28 then
							surfH = 0.16 + absZ * 1.4
							mat = Enum.Material.Mud
						else
							local berm = math.sin(math.pi * math.clamp((absZ - 0.22) / 0.78, 0, 1))
							surfH = -2.0 + (peakH + 2.0) * berm * lenFade * (0.9 + n * 0.15)
							mat = if absZ < 0.52 then Enum.Material.Ground else Enum.Material.Grass
						end
					else
						-- Colina / loma suave natural (3 a 12 studs)
						local blend = 0.5 * (1 + math.cos(math.pi * d))
						surfH = -2.4 + (peakH + 2.4) * (blend ^ 0.82) * (0.9 + n * 0.18)
						if n > 0.25 and surfH > peakH * 0.65 then
							mat = Enum.Material.Rock
						elseif n < -0.24 and surfH > 0.4 and surfH < 2.2 then
							mat = Enum.Material.Ground
						end
					end

					if surfH > -7.5 then
						for iy = 1, sz.Y do
							local wyBottom = minP.Y + (iy - 1) * RES
							if surfH > wyBottom then
								local fill = math.clamp((surfH - wyBottom) / RES, 0, 1)
								if fill > occs[ix][iy][iz] then
									occs[ix][iy][iz] = fill
									mats[ix][iy][iz] = mat
								end
							end
						end
					end
				end
			end
		end
		Terrain:WriteVoxels(reg, RES, mats, occs)
		zonesBuilt += 1
	end

	-- A) Bordes exteriores elevados (12 lomas perimetrales de 7 a 12 studs junto al muro para quitar el efecto "caja plana",
	-- dejando libres las carreteras centrales y zonas de extracción)
	local perimeterHills = {
		{ x = -360, z = -454, rx = 68, rz = 24, yaw = 0.05, h = 10.5, s = 11 },
		{ x = -195, z = -456, rx = 64, rz = 22, yaw = -0.04, h = 9.2, s = 12 },
		{ x = 195, z = -456, rx = 64, rz = 22, yaw = 0.04, h = 9.8, s = 13 },
		{ x = 360, z = -454, rx = 68, rz = 24, yaw = -0.06, h = 11.2, s = 14 },
		{ x = -360, z = 454, rx = 68, rz = 24, yaw = -0.05, h = 10.8, s = 15 },
		{ x = -185, z = 456, rx = 62, rz = 22, yaw = 0.05, h = 9.0, s = 16 },
		{ x = 195, z = 456, rx = 64, rz = 22, yaw = -0.04, h = 9.6, s = 17 },
		{ x = 365, z = 454, rx = 68, rz = 24, yaw = 0.06, h = 11.5, s = 18 },
		{ x = -456, z = -320, rx = 24, rz = 66, yaw = 0.04, h = 10.4, s = 19 },
		{ x = -456, z = 190, rx = 24, rz = 64, yaw = -0.05, h = 9.8, s = 20 },
		{ x = 456, z = -315, rx = 24, rz = 64, yaw = -0.04, h = 10.2, s = 21 },
		{ x = 456, z = 215, rx = 24, rz = 66, yaw = 0.05, h = 11.0, s = 22 },
	}
	for _, ph in ipairs(perimeterHills) do
		writeEllipticHill(ph.x, ph.z, ph.rx, ph.rz, ph.yaw, ph.h, ph.s, false, false)
	end
	task.wait()

	-- B) Colinas suaves y bermas tácticas en claros verificados (4 a 9.5 studs)
	local tacticalHills = {
		{ x = -312, z = -156, rx = 26, rz = 18, yaw = 0.45, h = 6.2, s = 31 },
		{ x = -208, z = -364, rx = 28, rz = 19, yaw = -0.35, h = 7.4, s = 32 },
		{ x = 182, z = -364, rx = 26, rz = 18, yaw = 0.52, h = 6.8, s = 33 },
		{ x = 364, z = -260, rx = 28, rz = 20, yaw = -0.40, h = 8.2, s = 34 },
		{ x = -390, z = 156, rx = 28, rz = 20, yaw = 0.30, h = 7.8, s = 35 },
		{ x = -234, z = 286, rx = 26, rz = 18, yaw = -0.55, h = 5.8, s = 36 },
		{ x = 156, z = 312, rx = 27, rz = 19, yaw = 0.38, h = 6.6, s = 37 },
		{ x = 234, z = 130, rx = 24, rz = 16, yaw = -0.48, h = 4.8, s = 38 },
	}
	for _, th in ipairs(tacticalHills) do
		writeEllipticHill(th.x, th.z, th.rx, th.rz, th.yaw, th.h, th.s, false, false)
	end
	task.wait()

	-- C) Cráteres de explosión y zanjas/trincheras naturales con fondo de Mud/Ground (7 depresiones tácticas)
	local depressions = {
		{ x = -156, z = -260, rx = 18, rz = 17, yaw = 0.2, h = 3.8, s = 51, crater = true },
		{ x = 52, z = -182, rx = 17, rz = 16, yaw = 0.7, h = 3.5, s = 52, crater = true },
		{ x = -78, z = 52, rx = 16, rz = 15, yaw = 1.1, h = 3.2, s = 53, crater = true },
		{ x = 52, z = 260, rx = 18, rz = 17, yaw = 0.4, h = 3.8, s = 54, crater = true },
		-- 3 zanjas / trincheras naturales alargadas
		{ x = -286, z = 52, rx = 24, rz = 14, yaw = 0.35, h = 3.6, s = 61, crater = false },
		{ x = 156, z = -234, rx = 24, rz = 14, yaw = -0.42, h = 3.8, s = 62, crater = false },
		{ x = -104, z = 286, rx = 24, rz = 14, yaw = 0.22, h = 3.6, s = 63, crater = false },
	}
	for _, dp in ipairs(depressions) do
		writeEllipticHill(dp.x, dp.z, dp.rx, dp.rz, dp.yaw, dp.h, dp.s, dp.crater, not dp.crater)
	end

	return zonesBuilt
end

-- ============================================================================
-- 2A. CASA RESIDENCIAL / RURAL EXPLORABLE (~34 piezas limpias, escala R15/R6)
-- ============================================================================
function MapExpansionBuilder.buildHouse(
	parent: Instance,
	lootFolder: Instance,
	name: string,
	x: number,
	z: number,
	yawDeg: number,
	wallCol: Color3,
	roofCol: Color3
): Model
	local W, D, H, T = 24, 18, 12.5, 1.0
	local gy = minGround4(x, z, W * 0.5, D * 0.5)
	local baseCF = CFrame.new(x, gy, z) * CFrame.Angles(0, math.rad(yawDeg), 0)

	local m = Instance.new("Model")
	m.Name = name

	-- Cimentación y suelo interior (apoyados hasta -1.5 bajo el mínimo de las 4 esquinas para que nunca flote)
	local found = makePart(
		m,
		"Cimentacion",
		Vector3.new(W + 1.2, 2.2, D + 1.2),
		baseCF * CFrame.new(0, -0.4, 0),
		COLORS.ConcreteDark,
		Enum.Material.Concrete,
		true,
		false
	)
	m.PrimaryPart = found
	local fY = 0.7
	makePart(
		m,
		"PisoMadera",
		Vector3.new(W - 0.4, 0.3, D - 0.4),
		baseCF * CFrame.new(0, fY + 0.15, 0),
		COLORS.Wood,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	local topFloor = fY + 0.3

	-- 4 fachadas: entrada abierta frontal (4.6 x 8.2) + 3 ventanas reales para mirar y disparar
	buildDoorWall(
		m,
		baseCF,
		CFrame.new(0, topFloor, D * 0.5 - T * 0.5),
		W,
		H,
		T,
		4.6,
		8.2,
		wallCol,
		Enum.Material.Plaster,
		true
	)
	buildWindowWall(
		m,
		baseCF,
		CFrame.new(0, topFloor, -D * 0.5 + T * 0.5),
		W,
		H,
		T,
		6.0,
		3.6,
		4.4,
		wallCol,
		Enum.Material.Plaster
	)
	buildWindowWall(
		m,
		baseCF,
		CFrame.new(-W * 0.5 + T * 0.5, topFloor, 0) * CFrame.Angles(0, math.rad(90), 0),
		D - 2 * T,
		H,
		T,
		5.4,
		3.6,
		4.4,
		wallCol,
		Enum.Material.Plaster
	)
	buildWindowWall(
		m,
		baseCF,
		CFrame.new(W * 0.5 - T * 0.5, topFloor, 0) * CFrame.Angles(0, math.rad(90), 0),
		D - 2 * T,
		H,
		T,
		5.4,
		3.6,
		4.4,
		wallCol,
		Enum.Material.Plaster
	)

	-- Tabique interior dividiendo en 2 estancias con paso amplio
	buildDoorWall(
		m,
		baseCF,
		CFrame.new(1.5, topFloor, 0) * CFrame.Angles(0, math.rad(90), 0),
		D - 2 * T,
		H,
		0.7,
		5.0,
		8.4,
		COLORS.PlasterGrey,
		Enum.Material.Plaster,
		false
	)

	-- Techo a dos aguas ligero (2 faldones inclinados)
	local pitch = math.rad(16)
	makePart(
		m,
		"TechoFrente",
		Vector3.new(W + 2.2, 0.5, D * 0.58),
		baseCF * CFrame.new(0, topFloor + H + 1.2, D * 0.25) * CFrame.Angles(pitch, 0, 0),
		roofCol,
		Enum.Material.CorrodedMetal,
		true,
		true
	)
	makePart(
		m,
		"TechoFondo",
		Vector3.new(W + 2.2, 0.5, D * 0.58),
		baseCF * CFrame.new(0, topFloor + H + 1.2, -D * 0.25) * CFrame.Angles(-pitch, 0, 0),
		roofCol,
		Enum.Material.CorrodedMetal,
		true,
		true
	)

	-- Muebles básicos de cobertura interior (mesa, cama y estantería)
	makePart(
		m,
		"Mesa",
		Vector3.new(5.2, 0.3, 3.0),
		baseCF * CFrame.new(-5.8, topFloor + 2.8, -3.5),
		COLORS.Wood,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	makePart(
		m,
		"SoporteMesa",
		Vector3.new(4.4, 2.65, 2.2),
		baseCF * CFrame.new(-5.8, topFloor + 1.325, -3.5),
		COLORS.WoodDark,
		Enum.Material.WoodPlanks,
		true,
		false
	)

	makePart(
		m,
		"CamaBase",
		Vector3.new(4.2, 1.4, 7.2),
		baseCF * CFrame.new(7.4, topFloor + 0.7, -3.6),
		COLORS.WoodDark,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	makePart(
		m,
		"Colchon",
		Vector3.new(3.9, 0.55, 6.8),
		baseCF * CFrame.new(7.4, topFloor + 1.65, -3.6),
		COLORS.Mattress,
		Enum.Material.Fabric,
		false,
		false
	)

	makePart(
		m,
		"Estante",
		Vector3.new(1.4, 6.6, 5.2),
		baseCF * CFrame.new(-9.8, topFloor + 3.3, 2.2),
		COLORS.WoodDark,
		Enum.Material.WoodPlanks,
		true,
		false
	)

	-- Escalera exterior apoyada para poder escalar al tejado (cobertura de tirador)
	makePart(
		m,
		"RampaEscaladaTecho",
		Vector3.new(2.6, 0.4, 15.2),
		baseCF * CFrame.new(-W * 0.5 - 1.6, topFloor + 6.2, -1.0) * CFrame.Angles(math.rad(-44), 0, 0),
		COLORS.WoodDark,
		Enum.Material.WoodPlanks,
		true,
		false
	)

	-- 2 puntos de LootSpawn aleatorio dentro de la casa
	addLootSpawn(
		lootFolder,
		baseCF * CFrame.new(-5.8, topFloor + 3.65, -3.5),
		"medico",
		0.58,
		Vector3.new(2.4, 1.4, 1.8),
		COLORS.MedWhite,
		Enum.Material.Metal
	)
	addLootSpawn(
		lootFolder,
		baseCF * CFrame.new(7.6, topFloor + 1.0, 4.8),
		"taquilla",
		0.72,
		Vector3.new(3.2, 2.0, 2.2),
		COLORS.Wood,
		Enum.Material.WoodPlanks
	)

	m.Parent = parent
	return m
end

-- ============================================================================
-- 2B. EDIFICIO ALTO EXPLORABLE (2 a 3 PISOS, ESCALERAS FLUIDAS, BALCONES Y TECHO)
-- ============================================================================
function MapExpansionBuilder.buildTallBuilding(
	parent: Instance,
	lootFolder: Instance,
	name: string,
	x: number,
	z: number,
	yawDeg: number,
	floors: number,
	wallCol: Color3,
	wallMat: Enum.Material
): Model
	local W, D, FH, T = 30, 24, 14.0, 1.0
	local gy = minGround4(x, z, W * 0.5 + 2, D * 0.5 + 2)
	local baseCF = CFrame.new(x, gy, z) * CFrame.Angles(0, math.rad(yawDeg), 0)

	local m = Instance.new("Model")
	m.Name = name

	local found = makePart(
		m,
		"Cimentacion",
		Vector3.new(W + 1.6, 2.4, D + 1.6),
		baseCF * CFrame.new(0, -0.4, 0),
		COLORS.ConcreteDark,
		Enum.Material.Concrete,
		true,
		false
	)
	m.PrimaryPart = found
	local groundTop = 0.8

	-- Hueco de escalera en la esquina derecha trasera: X en [6.5 .. 13.5] (7 studs ancho), Z en [-10.5 .. 5.5] (16 studs largo)
	local stairX = 10.0

	for f = 0, floors - 1 do
		local y0 = groundTop + f * FH

		-- Forjado superior de esta planta (con hueco limpio de 8 x 16.5 sobre la escalera para subir hasta el techo sin golpearse)
		local slabY = y0 + FH - 0.4
		-- Mitad izquierda completa (X de -14 a +6)
		makePart(
			m,
			"LosaPrincipal_P" .. (f + 1),
			Vector3.new(20.0, 0.8, D - 2 * T),
			baseCF * CFrame.new(-4.0, slabY, 0),
			COLORS.ConcreteDark,
			Enum.Material.Concrete,
			true,
			true
		)
		-- Relleno delantero frente a la escalera (X de +6 a +14, Z de +5.5 a +11)
		makePart(
			m,
			"LosaDescanso_P" .. (f + 1),
			Vector3.new(8.0, 0.8, 5.5),
			baseCF * CFrame.new(10.0, slabY, 8.25),
			COLORS.ConcreteDark,
			Enum.Material.Concrete,
			true,
			false
		)

		-- Rampa-escalera amplia y suave (5.6 studs de ancho, ángulo ~39°, subida fluida R15/R6 sin atascos)
		local runZ = 15.0
		local rampLen = math.sqrt(runZ * runZ + FH * FH)
		local rampPitch = math.atan2(FH, runZ)
		local rampCF = baseCF * CFrame.new(stairX, y0 + FH * 0.5 - 0.2, -2.2) * CFrame.Angles(rampPitch, 0, 0)
		makePart(
			m,
			"RampaEscalera_P" .. (f + 1),
			Vector3.new(5.8, 0.55, rampLen + 0.6),
			rampCF,
			COLORS.Concrete,
			Enum.Material.Concrete,
			true,
			false
		)

		-- Peldaños visuales sin colisión extra sobre la rampa para aspecto realista y 0 enganches
		for s = 1, 10 do
			local frac = (s - 0.5) / 10
			makePart(
				m,
				"Peldano",
				Vector3.new(5.6, 0.35, 1.25),
				baseCF * CFrame.new(stairX, y0 + frac * FH, 5.0 - frac * runZ),
				COLORS.ConcreteDark,
				Enum.Material.Concrete,
				false,
				false
			)
		end

		-- Fachadas de la planta (centradas en X=0 para esquinas herméticas)
		local wallH = FH - 0.8
		if f == 0 then
			-- Planta baja: entrada principal abierta
			buildDoorWall(
				m,
				baseCF,
				CFrame.new(0, y0, D * 0.5 - T * 0.5),
				W,
				wallH,
				T,
				5.2,
				8.6,
				wallCol,
				wallMat,
				true
			)
		else
			-- Pisos superiores: puerta abierta hacia balcón táctico de francotirador
			buildDoorWall(
				m,
				baseCF,
				CFrame.new(0, y0, D * 0.5 - T * 0.5),
				W,
				wallH,
				T,
				4.6,
				8.4,
				wallCol,
				wallMat,
				false
			)
			local balD, balW = 4.8, 13.0
			local balY = y0 - 0.4
			local balZ = D * 0.5 + balD * 0.5
			makePart(
				m,
				"LosaBalcon_P" .. f,
				Vector3.new(balW, 0.7, balD),
				baseCF * CFrame.new(0, balY, balZ),
				COLORS.ConcreteDark,
				Enum.Material.Concrete,
				true,
				true
			)
			-- Barandilla de balcón (3.5 studs de alto, ideal para asomarse de pie y cubrirse agachado)
			makePart(
				m,
				"BarandaBalconF",
				Vector3.new(balW, 3.5, 0.45),
				baseCF * CFrame.new(0, y0 + 1.75, D * 0.5 + balD - 0.22),
				COLORS.Concrete,
				Enum.Material.Concrete,
				true,
				false
			)
			makePart(
				m,
				"BarandaBalconI",
				Vector3.new(0.45, 3.5, balD),
				baseCF * CFrame.new(-balW * 0.5 + 0.22, y0 + 1.75, balZ),
				COLORS.Concrete,
				Enum.Material.Concrete,
				true,
				false
			)
			makePart(
				m,
				"BarandaBalconD",
				Vector3.new(0.45, 3.5, balD),
				baseCF * CFrame.new(balW * 0.5 - 0.22, y0 + 1.75, balZ),
				COLORS.Concrete,
				Enum.Material.Concrete,
				true,
				false
			)
		end

		-- Fachada trasera y laterales con ventanas reales de tiro
		buildWindowWall(m, baseCF, CFrame.new(0, y0, -D * 0.5 + T * 0.5), W, wallH, T, 7.2, 3.6, 4.6, wallCol, wallMat)
		buildWindowWall(
			m,
			baseCF,
			CFrame.new(-W * 0.5 + T * 0.5, y0, 0) * CFrame.Angles(0, math.rad(90), 0),
			D - 2 * T,
			wallH,
			T,
			6.4,
			3.6,
			4.6,
			wallCol,
			wallMat
		)
		buildWindowWall(
			m,
			baseCF,
			CFrame.new(W * 0.5 - T * 0.5, y0, 0) * CFrame.Angles(0, math.rad(90), 0),
			D - 2 * T,
			wallH,
			T,
			5.4,
			3.8,
			4.4,
			wallCol,
			wallMat
		)

		-- Tabique interior separando pasillo de escalera y 2 habitaciones tácticas
		buildDoorWall(
			m,
			baseCF,
			CFrame.new(5.6, y0, 0) * CFrame.Angles(0, math.rad(90), 0),
			D - 2 * T,
			wallH,
			0.7,
			4.8,
			8.4,
			COLORS.PlasterGrey,
			Enum.Material.Plaster,
			false
		)
		buildDoorWall(
			m,
			baseCF,
			CFrame.new(-4.2, y0, -0.5),
			19.2,
			wallH,
			0.7,
			4.8,
			8.4,
			COLORS.PlasterGrey,
			Enum.Material.Plaster,
			false
		)

		-- Mobiliario táctico de cobertura + LootSpawn aleatorio en cada piso
		makePart(
			m,
			"MesaP" .. f,
			Vector3.new(5.0, 2.7, 2.6),
			baseCF * CFrame.new(-9.5, y0 + 1.35, -6.5),
			COLORS.WoodDark,
			Enum.Material.WoodPlanks,
			true,
			false
		)
		makePart(
			m,
			"ArchivadorP" .. f,
			Vector3.new(2.2, 4.6, 3.6),
			baseCF * CFrame.new(-12.2, y0 + 2.3, 6.2),
			COLORS.OfficeGrey,
			Enum.Material.Metal,
			true,
			false
		)

		local kind = if f == floors - 1 then "militar" elseif f == 1 then "oficina" else "taquilla"
		local col = if kind == "militar"
			then COLORS.OliveCrate
			elseif kind == "oficina" then COLORS.OfficeGrey
			else COLORS.Wood
		addLootSpawn(
			lootFolder,
			baseCF * CFrame.new(-8.2, y0 + 1.0, 6.8),
			kind,
			0.68,
			Vector3.new(3.6, 2.0, 2.4),
			col,
			Enum.Material.Metal
		)
	end

	-- Azotea accesible de francotirador con parapetos bajos (3.6 studs) y alijo militar/camuflado
	local roofY = groundTop + floors * FH
	makePart(
		m,
		"ParapetoAzoteaF",
		Vector3.new(W, 3.6, 0.9),
		baseCF * CFrame.new(0, roofY + 1.8, D * 0.5 - 0.45),
		wallCol,
		wallMat,
		true,
		false
	)
	makePart(
		m,
		"ParapetoAzoteaB",
		Vector3.new(W, 3.6, 0.9),
		baseCF * CFrame.new(0, roofY + 1.8, -D * 0.5 + 0.45),
		wallCol,
		wallMat,
		true,
		false
	)
	makePart(
		m,
		"ParapetoAzoteaI",
		Vector3.new(0.9, 3.6, D - 1.8),
		baseCF * CFrame.new(-W * 0.5 + 0.45, roofY + 1.8, 0),
		wallCol,
		wallMat,
		true,
		false
	)
	-- Caseta de protección en salida de escalera de azotea
	makePart(
		m,
		"BarandaHuecoAzotea",
		Vector3.new(0.6, 3.4, 16.0),
		baseCF * CFrame.new(5.8, roofY + 1.7, -2.5),
		COLORS.Steel,
		Enum.Material.Metal,
		true,
		false
	)

	addLootSpawn(
		lootFolder,
		baseCF * CFrame.new(-9.0, roofY + 1.0, -6.0),
		"militar",
		0.72,
		Vector3.new(3.8, 2.0, 2.4),
		COLORS.OliveCrate,
		Enum.Material.Metal
	)

	m.Parent = parent
	return m
end

-- ============================================================================
-- 3 & 4. PASTO ALTO, ARBUSTOS DE CAMUFLAJE Y ALIJOS OCULTOS (CastShadow = false)
-- ============================================================================
local function buildCamoBushCluster(parent: Instance, x: number, z: number, rng: Random, scale: number): number
	local bw = rng:NextNumber(5.2, 7.6) * scale
	local bh = rng:NextNumber(3.0, 4.4) * scale
	local bd = rng:NextNumber(4.8, 7.0) * scale
	local gy = minGround4(x, z, bw * 0.38, bd * 0.38)

	local m = Instance.new("Model")
	m.Name = "MatorralCamuflaje"
	local yaw = rng:NextNumber(0, math.pi * 2)
	local c1 = BUSH_PALETTE[rng:NextInteger(1, #BUSH_PALETTE)]
	local main = makeEllipsoid(
		m,
		"NucleoFollaje",
		Vector3.new(bw, bh, bd),
		CFrame.new(x, gy + bh * 0.3 - 0.25, z) * CFrame.Angles(0, yaw, 0),
		c1,
		Enum.Material.Grass,
		false
	)
	m.PrimaryPart = main

	for i = 1, 2 do
		local ang = yaw + i * 2.1 + rng:NextNumber(-0.35, 0.35)
		local dist = rng:NextNumber(1.8, 3.0) * scale
		local lw = bw * rng:NextNumber(0.65, 0.85)
		local lh = bh * rng:NextNumber(0.7, 0.92)
		local lgy = groundY(x + math.cos(ang) * dist, z + math.sin(ang) * dist)
		makeEllipsoid(
			m,
			"PastoAlto_" .. i,
			Vector3.new(lw, lh, lw * 0.9),
			CFrame.new(x + math.cos(ang) * dist, lgy + lh * 0.28 - 0.2, z + math.sin(ang) * dist)
				* CFrame.Angles(0, ang, 0),
			BUSH_PALETTE[rng:NextInteger(1, #BUSH_PALETTE)],
			if i == 1 then Enum.Material.LeafyGrass else Enum.Material.Grass,
			false
		)
	end
	m.Parent = parent
	return gy
end

function MapExpansionBuilder.buildAll(): {
	reliefZones: number,
	houses: number,
	tallBuildings: number,
	lootSpawns: number,
	camoBushes: number,
	parts: number,
}
	refreshFloorFilter()
	local map = workspace:WaitForChild("Maps"):WaitForChild("Polígono Norte")

	-- Limpiar versiones previas de MapExpansion y LootSpawns
	local oldME = workspace:FindFirstChild("MapExpansion")
	if oldME then
		oldME:Destroy()
	end
	local lootSpawns = map:FindFirstChild("LootSpawns")
	if lootSpawns then
		lootSpawns:ClearAllChildren()
	else
		local f = Instance.new("Folder")
		f.Name = "LootSpawns"
		f.Parent = map
		lootSpawns = f
	end

	-- 1) Esculpir relieve del terreno (bordes elevados, lomas y cráteres/zanjas)
	local reliefZones = sculptTerrainRelief()
	refreshFloorFilter()

	local root = Instance.new("Folder")
	root.Name = "MapExpansion"
	local housesFolder = Instance.new("Folder")
	housesFolder.Name = "Casas"
	housesFolder.Parent = root
	local tallFolder = Instance.new("Folder")
	tallFolder.Name = "EdificiosAltos"
	tallFolder.Parent = root
	local vegFolder = Instance.new("Folder")
	vegFolder.Name = "VegetacionCamuflaje"
	vegFolder.Parent = root

	-- 2A) 5 Casas residenciales/rurales escalables en claros verificados (0 solapes con vías ni edificios)
	local houseSpecs = {
		{ name = "CasaRural_Noroeste", x = -338, z = -234, yaw = 18, col = COLORS.PlasterWarm, roof = COLORS.RoofRust },
		{ name = "CasaRural_Norte", x = -130, z = -338, yaw = -12, col = COLORS.PlasterGrey, roof = COLORS.RoofSlate },
		{ name = "CasaRural_Oeste", x = -338, z = 104, yaw = 82, col = COLORS.PlasterWarm, roof = COLORS.RoofRust },
		{ name = "CasaRural_Sur", x = 52, z = 390, yaw = 175, col = COLORS.BrickMuted, roof = COLORS.RoofSlate },
		{ name = "CasaRural_Este", x = 312, z = 130, yaw = -95, col = COLORS.PlasterGrey, roof = COLORS.RoofRust },
	}
	for _, hs in ipairs(houseSpecs) do
		MapExpansionBuilder.buildHouse(
			housesFolder,
			lootSpawns :: Instance,
			hs.name,
			hs.x,
			hs.z,
			hs.yaw,
			hs.col,
			hs.roof
		)
	end

	-- 2B) 3 Edificios altos tácticos (2 y 3 pisos con escaleras fluidas, balcones y acceso al techo)
	local tallSpecs = {
		{
			name = "BloqueTactico_Oeste_3P",
			x = -416,
			z = -78,
			yaw = 90,
			floors = 3,
			col = COLORS.Concrete,
			mat = Enum.Material.Concrete,
		},
		{
			name = "EdificioMirador_Sureste_3P",
			x = 208,
			z = 364,
			yaw = 180,
			floors = 3,
			col = COLORS.BrickMuted,
			mat = Enum.Material.Brick,
		},
		{
			name = "PuestoComando_Norte_2P",
			x = 130,
			z = -416,
			yaw = 0,
			floors = 2,
			col = COLORS.PlasterGrey,
			mat = Enum.Material.Concrete,
		},
	}
	for _, ts in ipairs(tallSpecs) do
		MapExpansionBuilder.buildTallBuilding(
			tallFolder,
			lootSpawns :: Instance,
			ts.name,
			ts.x,
			ts.z,
			ts.yaw,
			ts.floors,
			ts.col,
			ts.mat
		)
	end

	-- 3 & 4) Arbustos densos / pasto alto (CastShadow=false, CanCollide=false) + Alijos camuflados ("caza") ocultos en la maleza
	local rng = Random.new(20261231)
	local camoBushes = 0

	-- Setos de camuflaje junto a las casas y edificios nuevos
	for _, bSpec in ipairs({
		{ x = -338, z = -234, r = 18 },
		{ x = -130, z = -338, r = 18 },
		{ x = -338, z = 104, r = 18 },
		{ x = 52, z = 390, r = 18 },
		{ x = 312, z = 130, r = 18 },
		{ x = -416, z = -78, r = 21 },
		{ x = 208, z = 364, r = 21 },
		{ x = 130, z = -416, r = 21 },
	}) do
		for i = 1, 3 do
			local ang = (i / 3) * math.pi * 2 + rng:NextNumber(0.2, 0.7)
			local bx = bSpec.x + math.cos(ang) * (bSpec.r + rng:NextNumber(3, 6))
			local bz = bSpec.z + math.sin(ang) * (bSpec.r + rng:NextNumber(3, 6))
			buildCamoBushCluster(vegFolder, bx, bz, rng, rng:NextNumber(0.9, 1.2))
			camoBushes += 1
		end
	end

	-- Matorrales densos sobre lomas, bordes de cráteres/zanjas y 16 escondites ocultos de camuflaje ("caza")
	local bushAnchors = {
		{ x = -312, z = -156, stash = true },
		{ x = -208, z = -364, stash = true },
		{ x = 182, z = -364, stash = true },
		{ x = 364, z = -260, stash = true },
		{ x = -390, z = 156, stash = true },
		{ x = -234, z = 286, stash = true },
		{ x = 156, z = 312, stash = true },
		{ x = 234, z = 130, stash = true },
		-- Bordes de cráteres y zanjas
		{ x = -156, z = -246, stash = true },
		{ x = 52, z = -168, stash = true },
		{ x = -78, z = 66, stash = false },
		{ x = 52, z = 274, stash = true },
		{ x = -286, z = 62, stash = true },
		{ x = 156, z = -222, stash = true },
		{ x = -104, z = 296, stash = true },
		{ x = -364, z = 364, stash = true },
		{ x = 338, z = -390, stash = true },
	}
	for _, ba in ipairs(bushAnchors) do
		local gy = buildCamoBushCluster(vegFolder, ba.x, ba.z, rng, rng:NextNumber(1.05, 1.35))
		camoBushes += 1
		-- 2 matorrales satélites para crear un parche denso donde acostarse (prone)
		for _ = 1, 2 do
			local ang = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(4.5, 7.8)
			buildCamoBushCluster(
				vegFolder,
				ba.x + math.cos(ang) * d,
				ba.z + math.sin(ang) * d,
				rng,
				rng:NextNumber(0.85, 1.15)
			)
			camoBushes += 1
		end
		if ba.stash then
			addLootSpawn(
				lootSpawns :: Instance,
				CFrame.new(ba.x, gy + 0.65, ba.z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
				"caza",
				0.55,
				Vector3.new(2.8, 1.3, 2.0),
				COLORS.CamoStash,
				Enum.Material.Fabric
			)
		end
	end

	root.Parent = workspace

	-- Re-apoyar cualquier prop previo de Foliage/ReliefPatches que haya quedado sobre una loma nueva
	for _, fname in ipairs({ "Foliage", "ReliefPatches" }) do
		local f = workspace:FindFirstChild(fname)
		if f then
			for _, m in ipairs(f:GetDescendants()) do
				if m:IsA("Model") and not m:FindFirstAncestorOfClass("Model") then
					local cf, sz = m:GetBoundingBox()
					local fy =
						minGround4(cf.Position.X, cf.Position.Z, math.min(sz.X * 0.35, 3), math.min(sz.Z * 0.35, 3))
					local bot = cf.Position.Y - sz.Y * 0.5
					if math.abs(bot - (fy - 0.25)) > 0.2 then
						m:PivotTo(m:GetPivot() + Vector3.new(0, (fy - 0.25) - bot, 0))
					end
				end
			end
		end
	end

	local totalParts = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then
			totalParts += 1
		end
	end

	return {
		reliefZones = reliefZones,
		houses = #houseSpecs,
		tallBuildings = #tallSpecs,
		lootSpawns = #(lootSpawns :: Instance):GetChildren(),
		camoBushes = camoBushes,
		parts = totalParts,
	}
end

return MapExpansionBuilder
