--!strict
-- TACTICALBUILDER: generador modular de estructuras tácticas temáticas para los 5 sectores de Polígono Norte.
-- Construye en Workspace/TacticalStructures + añade botín real y patrullas sin borrar el mapa, HUD ni armas.
local TacticalBuilder = {}

local COLORS = {
	Concrete = Color3.fromRGB(118, 116, 110),
	ConcreteDark = Color3.fromRGB(82, 82, 78),
	Brick = Color3.fromRGB(118, 74, 62),
	Rust = Color3.fromRGB(86, 62, 48),
	SteelDark = Color3.fromRGB(64, 68, 66),
	Wood = Color3.fromRGB(98, 78, 56),
	WoodDark = Color3.fromRGB(72, 58, 42),
	Sandbag = Color3.fromRGB(134, 122, 92),
	AmmoOlive = Color3.fromRGB(66, 76, 54),
	AmmoTan = Color3.fromRGB(122, 110, 82),
	Brass = Color3.fromRGB(168, 140, 74),
	BarrelRed = Color3.fromRGB(96, 46, 42),
	BarrelOlive = Color3.fromRGB(62, 72, 56),
	Mud = Color3.fromRGB(78, 66, 52),
	Gravel = Color3.fromRGB(96, 90, 80),
	Wire = Color3.fromRGB(66, 68, 70),
	TarpOlive = Color3.fromRGB(74, 84, 60),
	MedWhite = Color3.fromRGB(196, 198, 194),
	MedRed = Color3.fromRGB(148, 38, 34),
	Hay = Color3.fromRGB(142, 122, 68),
}

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function refreshRayFilter()
	local list: { Instance } = { workspace.Terrain }
	local maps = workspace:FindFirstChild("Maps")
	if maps then
		local sb = maps:FindFirstChild("SueloBase", true)
		if sb then
			table.insert(list, sb)
		else
			table.insert(list, maps)
		end
	end
	rayParams.FilterDescendantsInstances = list
end

local function groundY(x: number, z: number): number
	local hit = workspace:Raycast(Vector3.new(x, 80, z), Vector3.new(0, -120, 0), rayParams)
	return if hit then hit.Position.Y else 0
end

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	collide: boolean?,
	shadow: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.Anchored = true
	p.CanCollide = if collide == nil then true else collide
	p.CanQuery = p.CanCollide
	p.CanTouch = false
	p.CastShadow = if shadow == nil then (math.max(size.X, size.Y, size.Z) >= 10 and p.CanCollide) else shadow
	p.Parent = parent
	return p
end

local function makeSandbagStack(parent: Instance, baseCF: CFrame, cols: number, rows: number)
	local bagW, bagH, bagD = 2.1, 0.85, 1.3
	for r = 0, rows - 1 do
		local count = math.max(1, cols - (if r == rows - 1 and cols > 2 then 1 else 0))
		local xOff = -((count - 1) * bagW * 0.92) * 0.5
		for c = 0, count - 1 do
			local jitterYaw = math.rad(((r * 7 + c * 13) % 9) - 4)
			local pos = baseCF
				* CFrame.new(xOff + c * bagW * 0.92, bagH * 0.5 + r * (bagH * 0.86), ((r % 2) - 0.5) * 0.12)
				* CFrame.Angles(0, jitterYaw, 0)
			makePart(
				parent,
				"SacoArena",
				Vector3.new(bagW, bagH, bagD),
				pos,
				COLORS.Sandbag,
				Enum.Material.Fabric,
				true,
				false
			)
		end
	end
end

-- ============================================================================
-- 1. PUESTO DE CONTROL AVANZADO (caseta con techo metálico inclinado, sacos y luz cálida)
-- ============================================================================
function TacticalBuilder.buildForwardOutpost(
	parent: Instance,
	name: string,
	x: number,
	z: number,
	yawDeg: number,
	castLightShadow: boolean?
): Model
	local y = groundY(x, z)
	local m = Instance.new("Model")
	m.Name = name
	local baseCF = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local W, D, H, T = 10.5, 10.0, 9.4, 0.9

	local slab = makePart(
		m,
		"BaseConcreto",
		Vector3.new(W + 3.0, 0.6, D + 3.0),
		baseCF * CFrame.new(0, 0.3, 0),
		COLORS.ConcreteDark,
		Enum.Material.Concrete,
		true,
		false
	)
	m.PrimaryPart = slab
	local fY = 0.6

	makePart(
		m,
		"MuroTrasero",
		Vector3.new(W, H, T),
		baseCF * CFrame.new(0, fY + H / 2, -D / 2 + T / 2),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		true
	)
	makePart(
		m,
		"MuroIzqInf",
		Vector3.new(T, 3.8, D - 2 * T),
		baseCF * CFrame.new(-W / 2 + T / 2, fY + 1.9, 0),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		true
	)
	makePart(
		m,
		"MuroIzqSup",
		Vector3.new(T, 3.2, D - 2 * T),
		baseCF * CFrame.new(-W / 2 + T / 2, fY + H - 1.6, 0),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		false
	)
	makePart(
		m,
		"PilarIzqA",
		Vector3.new(T, 2.4, 2.0),
		baseCF * CFrame.new(-W / 2 + T / 2, fY + 5.0, -3.1),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		false
	)
	makePart(
		m,
		"PilarIzqB",
		Vector3.new(T, 2.4, 2.0),
		baseCF * CFrame.new(-W / 2 + T / 2, fY + 5.0, 3.1),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		false
	)
	makePart(
		m,
		"MuroDerInf",
		Vector3.new(T, 3.8, D - 2 * T),
		baseCF * CFrame.new(W / 2 - T / 2, fY + 1.9, 0),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		true
	)
	makePart(
		m,
		"MuroDerSup",
		Vector3.new(T, 3.2, D - 2 * T),
		baseCF * CFrame.new(W / 2 - T / 2, fY + H - 1.6, 0),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		false
	)
	makePart(
		m,
		"PilarDerA",
		Vector3.new(T, 2.4, 2.0),
		baseCF * CFrame.new(W / 2 - T / 2, fY + 5.0, -3.1),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		false
	)
	makePart(
		m,
		"PilarDerB",
		Vector3.new(T, 2.4, 2.0),
		baseCF * CFrame.new(W / 2 - T / 2, fY + 5.0, 3.1),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		false
	)

	makePart(
		m,
		"MuroFrenteIzq",
		Vector3.new(3.0, H, T),
		baseCF * CFrame.new(-3.75, fY + H / 2, D / 2 - T / 2),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		true
	)
	makePart(
		m,
		"MuroFrenteDer",
		Vector3.new(3.0, H, T),
		baseCF * CFrame.new(3.75, fY + H / 2, D / 2 - T / 2),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		true
	)
	makePart(
		m,
		"DintelEntrada",
		Vector3.new(4.5, H - 8.0, T),
		baseCF * CFrame.new(0, fY + 8.0 + (H - 8.0) / 2, D / 2 - T / 2),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		false
	)

	makePart(
		m,
		"TechoMetalInclinado",
		Vector3.new(W + 2.2, 0.45, D + 2.6),
		baseCF * CFrame.new(0, fY + H + 0.55, 0) * CFrame.Angles(math.rad(-7), 0, 0),
		COLORS.Rust,
		Enum.Material.CorrodedMetal,
		true,
		true
	)
	makePart(
		m,
		"MesaTactica",
		Vector3.new(4.6, 0.25, 2.2),
		baseCF * CFrame.new(0, fY + 2.8, -2.8),
		COLORS.Wood,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	makePart(
		m,
		"PataMesaIzq",
		Vector3.new(0.25, 2.8, 2.0),
		baseCF * CFrame.new(-2.0, fY + 1.4, -2.8),
		COLORS.WoodDark,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	makePart(
		m,
		"PataMesaDer",
		Vector3.new(0.25, 2.8, 2.0),
		baseCF * CFrame.new(2.0, fY + 1.4, -2.8),
		COLORS.WoodDark,
		Enum.Material.WoodPlanks,
		true,
		false
	)

	makeSandbagStack(m, baseCF * CFrame.new(-4.8, 0, D / 2 + 2.4) * CFrame.Angles(0, math.rad(16), 0), 3, 2)
	makeSandbagStack(m, baseCF * CFrame.new(4.8, 0, D / 2 + 2.4) * CFrame.Angles(0, math.rad(-16), 0), 3, 2)

	local fixture = makePart(
		m,
		"CarcasaLuzPuesto",
		Vector3.new(1.1, 0.35, 0.55),
		baseCF * CFrame.new(0, fY + 8.15, D / 2 + 0.3),
		COLORS.SteelDark,
		Enum.Material.Metal,
		false,
		false
	)
	local bulb = makePart(
		m,
		"BombillaCalidaPuesto",
		Vector3.new(0.85, 0.2, 0.35),
		fixture.CFrame * CFrame.new(0, -0.2, 0.05),
		Color3.fromRGB(255, 204, 134),
		Enum.Material.Neon,
		false,
		false
	)
	local pl = Instance.new("PointLight")
	pl.Name = "LuzCalidaPuesto"
	pl.Color = Color3.fromRGB(255, 188, 112)
	pl.Brightness = 2.0
	pl.Range = 24
	pl.Shadows = castLightShadow == true
	pl.Parent = bulb

	m.Parent = parent
	return m
end

-- ============================================================================
-- 2. MUROS DE COBERTURA EN ZIGZAG Y TRINCHERA LIGERA
-- ============================================================================
function TacticalBuilder.buildZigzagCoverGroup(
	parent: Instance,
	name: string,
	x: number,
	z: number,
	yawDeg: number,
	style: string?
): Model
	local y = groundY(x, z)
	local m = Instance.new("Model")
	m.Name = name
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yawDeg), 0)

	local wallCol = if style == "brick" then COLORS.Brick elseif style == "wood" then COLORS.Wood else COLORS.Concrete
	local wallMat = if style == "brick"
		then Enum.Material.Brick
		elseif style == "wood" then Enum.Material.WoodPlanks
		else Enum.Material.Concrete

	local w1 = makePart(
		m,
		"MuroZigzagA",
		Vector3.new(11.0, 3.8, 1.1),
		cf * CFrame.new(-4.8, 1.9, -1.2) * CFrame.Angles(0, math.rad(18), 0),
		wallCol,
		wallMat,
		true,
		false
	)
	m.PrimaryPart = w1
	makePart(
		m,
		"RemateRotoA",
		Vector3.new(5.2, 1.2, 1.1),
		cf * CFrame.new(-7.0, 4.4, -1.9) * CFrame.Angles(0, math.rad(18), 0),
		wallCol,
		wallMat,
		true,
		false
	)
	makePart(
		m,
		"MuroZigzagB",
		Vector3.new(10.5, 3.6, 1.1),
		cf * CFrame.new(5.0, 1.8, 1.0) * CFrame.Angles(0, math.rad(-20), 0),
		wallCol,
		wallMat,
		true,
		false
	)
	makePart(
		m,
		"RemateRotoB",
		Vector3.new(4.4, 1.3, 1.1),
		cf * CFrame.new(7.4, 4.2, 1.8) * CFrame.Angles(0, math.rad(-20), 0),
		wallCol,
		wallMat,
		true,
		false
	)

	makeSandbagStack(m, cf * CFrame.new(0, 0, -2.3), 3, 2)
	makeSandbagStack(m, cf * CFrame.new(-10.4, 0, -2.8) * CFrame.Angles(0, math.rad(34), 0), 2, 2)

	makePart(
		m,
		"SueloTrinchera",
		Vector3.new(18.0, 0.14, 5.4),
		cf * CFrame.new(0, 0.07, 2.8),
		COLORS.Mud,
		Enum.Material.Mud,
		false,
		false
	)
	makePart(
		m,
		"PasarelaMadera1",
		Vector3.new(7.2, 0.18, 2.2),
		cf * CFrame.new(-4.2, 0.16, 2.6) * CFrame.Angles(0, math.rad(4), 0),
		COLORS.Wood,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	makePart(
		m,
		"PasarelaMadera2",
		Vector3.new(7.2, 0.18, 2.2),
		cf * CFrame.new(4.0, 0.16, 3.1) * CFrame.Angles(0, math.rad(-5), 0),
		COLORS.Wood,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	makePart(
		m,
		"TablonApoyado",
		Vector3.new(5.6, 0.22, 1.1),
		cf * CFrame.new(-2.0, 1.7, 0.2) * CFrame.Angles(math.rad(58), math.rad(12), math.rad(8)),
		COLORS.WoodDark,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	makePart(
		m,
		"Escombro1",
		Vector3.new(1.6, 0.7, 1.2),
		cf * CFrame.new(-2.6, 0.35, -3.4) * CFrame.Angles(0, math.rad(25), 0),
		COLORS.ConcreteDark,
		Enum.Material.Concrete,
		false,
		false
	)
	makePart(
		m,
		"Escombro2",
		Vector3.new(1.3, 0.55, 1.0),
		cf * CFrame.new(3.8, 0.28, -2.5) * CFrame.Angles(0, math.rad(-40), 0),
		wallCol,
		wallMat,
		false,
		false
	)

	m.Parent = parent
	return m
end

-- ============================================================================
-- 3. ZONA DE SUMINISTROS TECHADA (cobertizo militar abierto con cajas, palets y barriles)
-- ============================================================================
function TacticalBuilder.buildSupplyDepot(
	parent: Instance,
	name: string,
	x: number,
	z: number,
	yawDeg: number,
	rural: boolean?
): Model
	local y = groundY(x, z)
	local m = Instance.new("Model")
	m.Name = name
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local W, D, H = 22.0, 14.0, 11.2

	local padMat = if rural then Enum.Material.Mud else Enum.Material.Concrete
	local padCol = if rural then COLORS.Mud else COLORS.ConcreteDark
	local pad = makePart(
		m,
		"PlataformaSuministros",
		Vector3.new(W + 1.6, 0.4, D + 1.6),
		cf * CFrame.new(0, 0.2, 0),
		padCol,
		padMat,
		true,
		false
	)
	m.PrimaryPart = pad
	local fY = 0.4

	local postMat = if rural then Enum.Material.WoodPlanks else Enum.Material.CorrodedMetal
	local postCol = if rural then COLORS.WoodDark else COLORS.SteelDark
	for _, px in ipairs({ -W / 2 + 0.6, 0, W / 2 - 0.6 }) do
		makePart(
			m,
			"PilarFrente",
			Vector3.new(0.65, H + 1.0, 0.65),
			cf * CFrame.new(px, fY + (H + 1.0) / 2, D / 2 - 0.6),
			postCol,
			postMat,
			true,
			false
		)
		makePart(
			m,
			"PilarFondo",
			Vector3.new(0.65, H - 0.9, 0.65),
			cf * CFrame.new(px, fY + (H - 0.9) / 2, -D / 2 + 0.6),
			postCol,
			postMat,
			true,
			false
		)
	end
	makePart(
		m,
		"VigaFrente",
		Vector3.new(W, 0.55, 0.55),
		cf * CFrame.new(0, fY + H + 0.8, D / 2 - 0.6),
		COLORS.WoodDark,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	makePart(
		m,
		"VigaFondo",
		Vector3.new(W, 0.55, 0.55),
		cf * CFrame.new(0, fY + H - 1.1, -D / 2 + 0.6),
		COLORS.WoodDark,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	makePart(
		m,
		"TechoLaminaMetalica",
		Vector3.new(W + 2.4, 0.35, D + 2.4),
		cf * CFrame.new(0, fY + H + 0.15, 0) * CFrame.Angles(math.rad(-8.5), 0, 0),
		COLORS.Rust,
		Enum.Material.CorrodedMetal,
		true,
		true
	)

	if rural then
		-- Pared trasera de tablones de madera + pacas de heno y cajas rurales en la Aldea
		makePart(
			m,
			"ParedTraseraMadera",
			Vector3.new(W - 0.8, H - 1.2, 0.6),
			cf * CFrame.new(0, fY + (H - 1.2) / 2, -D / 2 + 0.6),
			COLORS.Wood,
			Enum.Material.WoodPlanks,
			true,
			false
		)
		makePart(
			m,
			"PacaHeno1",
			Vector3.new(4.2, 2.4, 3.0),
			cf * CFrame.new(-6.4, fY + 1.2, -2.5) * CFrame.Angles(0, math.rad(12), 0),
			COLORS.Hay,
			Enum.Material.Grass,
			true,
			false
		)
		makePart(
			m,
			"PacaHeno2",
			Vector3.new(4.0, 2.4, 2.8),
			cf * CFrame.new(-6.2, fY + 3.6, -2.4) * CFrame.Angles(0, math.rad(-8), 0),
			COLORS.Hay,
			Enum.Material.Grass,
			true,
			false
		)
		makePart(
			m,
			"CajaMaderaRural",
			Vector3.new(3.6, 2.2, 2.6),
			cf * CFrame.new(-0.8, fY + 1.1, -2.2) * CFrame.Angles(0, math.rad(18), 0),
			COLORS.Wood,
			Enum.Material.WoodPlanks,
			true,
			false
		)
	else
		makePart(
			m,
			"PaletMadera1",
			Vector3.new(4.4, 0.45, 4.4),
			cf * CFrame.new(-6.2, fY + 0.225, -2.2) * CFrame.Angles(0, math.rad(6), 0),
			COLORS.Wood,
			Enum.Material.WoodPlanks,
			true,
			false
		)
		makePart(
			m,
			"PaletMadera2",
			Vector3.new(4.4, 0.45, 4.4),
			cf * CFrame.new(-1.0, fY + 0.225, -2.5) * CFrame.Angles(0, math.rad(-4), 0),
			COLORS.Wood,
			Enum.Material.WoodPlanks,
			true,
			false
		)
		makePart(
			m,
			"CajaMunicion1",
			Vector3.new(3.6, 1.9, 2.2),
			cf * CFrame.new(-6.2, fY + 1.4, -2.2) * CFrame.Angles(0, math.rad(12), 0),
			COLORS.AmmoOlive,
			Enum.Material.Metal,
			true,
			false
		)
		makePart(
			m,
			"CajaMunicion2",
			Vector3.new(3.1, 1.5, 1.9),
			cf * CFrame.new(-6.0, fY + 3.1, -2.1) * CFrame.Angles(0, math.rad(-5), 0),
			COLORS.AmmoTan,
			Enum.Material.Metal,
			true,
			false
		)
		makePart(
			m,
			"CajaMunicion3",
			Vector3.new(3.8, 2.0, 2.3),
			cf * CFrame.new(-1.0, fY + 1.45, -2.4) * CFrame.Angles(0, math.rad(-8), 0),
			COLORS.AmmoOlive,
			Enum.Material.Metal,
			true,
			false
		)
		makePart(
			m,
			"CajaMunicion4",
			Vector3.new(3.4, 1.9, 2.1),
			cf * CFrame.new(2.8, fY + 0.95, 1.6) * CFrame.Angles(0, math.rad(28), 0),
			COLORS.AmmoTan,
			Enum.Material.Metal,
			true,
			false
		)
	end

	local function addBarrel(localCF: CFrame, col: Color3, tipped: boolean?)
		local b = Instance.new("Part")
		b.Name = "BarrilMetalico"
		b.Shape = Enum.PartType.Cylinder
		b.Size = Vector3.new(3.6, 2.2, 2.2)
		b.CFrame = cf
			* localCF
			* (if tipped then CFrame.Angles(0, math.rad(35), 0) else CFrame.Angles(0, 0, math.rad(90)))
		b.Color = col
		b.Material = Enum.Material.CorrodedMetal
		b.Anchored = true
		b.CanCollide = true
		b.CanQuery = true
		b.CanTouch = false
		b.CastShadow = false
		b.Parent = m
	end
	addBarrel(CFrame.new(6.8, fY + 1.8, -2.8), COLORS.BarrelRed, false)
	addBarrel(CFrame.new(4.3, fY + 1.8, -3.2), COLORS.BarrelOlive, false)
	addBarrel(CFrame.new(7.4, fY + 1.8, -0.3), COLORS.Rust, false)
	addBarrel(CFrame.new(7.8, fY + 1.1, 2.8), COLORS.BarrelRed, true)

	makeSandbagStack(m, cf * CFrame.new(-7.6, fY, D / 2 - 0.6) * CFrame.Angles(0, math.rad(8), 0), 3, 2)
	m.Parent = parent
	return m
end

-- ============================================================================
-- 4. PUESTO DE TRIAJE MÉDICO DE CAMPAÑA (Oeste / Clínica)
-- ============================================================================
function TacticalBuilder.buildMedicalTriageTent(
	parent: Instance,
	name: string,
	x: number,
	z: number,
	yawDeg: number
): Model
	local y = groundY(x, z)
	local m = Instance.new("Model")
	m.Name = name
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local W, D, H = 20.0, 14.0, 10.2

	local pad = makePart(
		m,
		"BaseTriaje",
		Vector3.new(W + 2.0, 0.35, D + 2.0),
		cf * CFrame.new(0, 0.175, 0),
		COLORS.Concrete,
		Enum.Material.Concrete,
		true,
		false
	)
	m.PrimaryPart = pad
	local fY = 0.35

	-- Postes de tienda militar + techo a dos aguas de lona verde oliva desgastada
	for _, px in ipairs({ -W / 2 + 0.5, 0, W / 2 - 0.5 }) do
		makePart(
			m,
			"PosteCarpa",
			Vector3.new(0.45, H, 0.45),
			cf * CFrame.new(px, fY + H / 2, D / 2 - 0.5),
			COLORS.SteelDark,
			Enum.Material.Metal,
			true,
			false
		)
		makePart(
			m,
			"PosteCarpa",
			Vector3.new(0.45, H, 0.45),
			cf * CFrame.new(px, fY + H / 2, -D / 2 + 0.5),
			COLORS.SteelDark,
			Enum.Material.Metal,
			true,
			false
		)
	end
	makePart(
		m,
		"LonaTechoA",
		Vector3.new(W + 1.4, 0.3, D * 0.58),
		cf * CFrame.new(0, fY + H + 1.1, -D * 0.25) * CFrame.Angles(math.rad(16), 0, 0),
		COLORS.TarpOlive,
		Enum.Material.Fabric,
		true,
		true
	)
	makePart(
		m,
		"LonaTechoB",
		Vector3.new(W + 1.4, 0.3, D * 0.58),
		cf * CFrame.new(0, fY + H + 1.1, D * 0.25) * CFrame.Angles(math.rad(-16), 0, 0),
		COLORS.TarpOlive,
		Enum.Material.Fabric,
		true,
		true
	)
	-- Cortina lateral trasera de lona
	makePart(
		m,
		"LonaTrasera",
		Vector3.new(W - 0.6, H - 0.8, 0.25),
		cf * CFrame.new(0, fY + (H - 0.8) / 2, -D / 2 + 0.5),
		COLORS.TarpOlive,
		Enum.Material.Fabric,
		true,
		false
	)

	-- Letrero frontal con cruz médica desgastada
	local sign = makePart(
		m,
		"CartelMedico",
		Vector3.new(4.2, 2.2, 0.2),
		cf * CFrame.new(0, fY + H + 0.5, D / 2 - 0.2),
		COLORS.MedWhite,
		Enum.Material.Metal,
		false,
		false
	)
	makePart(
		m,
		"CruzMedV",
		Vector3.new(0.45, 1.4, 0.24),
		sign.CFrame * CFrame.new(0, 0, 0.03),
		COLORS.MedRed,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	makePart(
		m,
		"CruzMedH",
		Vector3.new(1.4, 0.45, 0.24),
		sign.CFrame * CFrame.new(0, 0, 0.03),
		COLORS.MedRed,
		Enum.Material.SmoothPlastic,
		false,
		false
	)

	-- Camillas / mesas médicas con patas + cajas de suministros médicos
	for _, cx in ipairs({ -4.8, 4.8 }) do
		makePart(
			m,
			"Camilla",
			Vector3.new(6.5, 0.3, 2.8),
			cf * CFrame.new(cx, fY + 2.6, -2.5),
			COLORS.MedWhite,
			Enum.Material.Fabric,
			true,
			false
		)
		makePart(
			m,
			"PataCamillaA",
			Vector3.new(0.25, 2.45, 2.4),
			cf * CFrame.new(cx - 2.7, fY + 1.225, -2.5),
			COLORS.SteelDark,
			Enum.Material.Metal,
			true,
			false
		)
		makePart(
			m,
			"PataCamillaB",
			Vector3.new(0.25, 2.45, 2.4),
			cf * CFrame.new(cx + 2.7, fY + 1.225, -2.5),
			COLORS.SteelDark,
			Enum.Material.Metal,
			true,
			false
		)
	end
	makePart(
		m,
		"CajaMedica1",
		Vector3.new(2.8, 1.8, 2.0),
		cf * CFrame.new(-5.5, fY + 0.9, 2.8) * CFrame.Angles(0, math.rad(14), 0),
		COLORS.MedWhite,
		Enum.Material.Metal,
		true,
		false
	)
	makePart(
		m,
		"CajaMedica2",
		Vector3.new(2.4, 1.5, 1.8),
		cf * CFrame.new(5.2, fY + 0.75, 2.6) * CFrame.Angles(0, math.rad(-20), 0),
		COLORS.AmmoOlive,
		Enum.Material.Metal,
		true,
		false
	)

	-- Sacos de arena protegiendo los costados
	makeSandbagStack(m, cf * CFrame.new(-W / 2 - 1.2, 0, 0) * CFrame.Angles(0, math.rad(90), 0), 4, 2)
	makeSandbagStack(m, cf * CFrame.new(W / 2 + 1.2, 0, 0) * CFrame.Angles(0, math.rad(90), 0), 4, 2)

	-- Luz de campaña cálida-neutra dentro de la carpa (sin sombra para 60 FPS)
	local bulb = makePart(
		m,
		"FocoTriaje",
		Vector3.new(1.4, 0.25, 0.5),
		cf * CFrame.new(0, fY + H + 0.2, 0),
		Color3.fromRGB(248, 232, 198),
		Enum.Material.Neon,
		false,
		false
	)
	local pl = Instance.new("PointLight")
	pl.Name = "LuzTriaje"
	pl.Color = Color3.fromRGB(248, 224, 182)
	pl.Brightness = 1.9
	pl.Range = 28
	pl.Shadows = false
	pl.Parent = bulb

	m.Parent = parent
	return m
end

-- ============================================================================
-- 5. CAMINO DE TIERRA/GRAVA IRREGULAR Y CERCA PERIMETRAL ROTA
-- ============================================================================
function TacticalBuilder.buildTrailAndBrokenFence(parent: Instance, name: string, waypoints: { Vector2 }): Model
	local m = Instance.new("Model")
	m.Name = name

	for i = 1, #waypoints - 1 do
		local a, b = waypoints[i], waypoints[i + 1]
		local diff = b - a
		local len = diff.Magnitude
		local mid = (a + b) * 0.5
		local gy = groundY(mid.X, mid.Y)
		local yaw = math.atan2(diff.X, diff.Y)
		local segCF = CFrame.new(mid.X, gy + 0.08, mid.Y) * CFrame.Angles(0, yaw, 0)

		local road = makePart(
			m,
			"CaminoTierra_" .. i,
			Vector3.new(9.0 + (i % 2) * 1.4, 0.16, len + 2.5),
			segCF,
			COLORS.Mud,
			Enum.Material.Mud,
			false,
			false
		)
		if not m.PrimaryPart then
			m.PrimaryPart = road
		end
		makePart(
			m,
			"GravaCamino_" .. i,
			Vector3.new(4.2, 0.18, len + 1.2),
			segCF * CFrame.new(((i % 3) - 1) * 0.4, 0.02, 0),
			COLORS.Gravel,
			Enum.Material.Ground,
			false,
			false
		)

		if i % 2 == 1 or i == #waypoints - 1 then
			local side = if i % 4 == 1 then 1 else -1
			local fStart = segCF * CFrame.new(side * 6.8, 0, -len * 0.25)
			local fallen = (i == 3 or i == #waypoints - 1)

			for pIdx = 0, 2 do
				local postCF = fStart * CFrame.new(0, 0, pIdx * 6.5)
				local pPos = postCF.Position
				local pGy = groundY(pPos.X, pPos.Z)
				local tilt = if fallen and pIdx == 1
					then math.rad(54)
					elseif fallen and pIdx == 2 then math.rad(28)
					else math.rad(((pIdx * 5 + i) % 7) - 3)
				makePart(
					m,
					"PosteCerca",
					Vector3.new(0.42, 4.4, 0.42),
					CFrame.new(pPos.X, pGy + 1.98, pPos.Z) * CFrame.Angles(0, yaw, tilt * side),
					COLORS.WoodDark,
					Enum.Material.WoodPlanks,
					true,
					false
				)
			end

			local railPos = (fStart * CFrame.new(0, 0, 6.5)).Position
			local rGy = groundY(railPos.X, railPos.Z)
			if fallen then
				makePart(
					m,
					"CercaCaida",
					Vector3.new(0.22, 0.55, 13.0),
					CFrame.new(railPos.X + side * 0.9, rGy + 0.35, railPos.Z)
						* CFrame.Angles(math.rad(6), yaw + math.rad(8), math.rad(72)),
					COLORS.Wood,
					Enum.Material.WoodPlanks,
					false,
					false
				)
				makePart(
					m,
					"AlambreCaido",
					Vector3.new(0.08, 0.08, 12.6),
					CFrame.new(railPos.X + side * 1.3, rGy + 0.5, railPos.Z) * CFrame.Angles(0, yaw + math.rad(5), 0),
					COLORS.Wire,
					Enum.Material.CorrodedMetal,
					false,
					false
				)
			else
				makePart(
					m,
					"TravesanoCerca",
					Vector3.new(0.18, 0.42, 13.2),
					CFrame.new(railPos.X, rGy + 2.4, railPos.Z) * CFrame.Angles(0, yaw, 0),
					COLORS.Wood,
					Enum.Material.WoodPlanks,
					true,
					false
				)
				makePart(
					m,
					"AlambrePuasSup",
					Vector3.new(0.08, 0.08, 13.2),
					CFrame.new(railPos.X, rGy + 3.6, railPos.Z) * CFrame.Angles(0, yaw, 0),
					COLORS.Wire,
					Enum.Material.CorrodedMetal,
					false,
					false
				)
				makePart(
					m,
					"AlambrePuasInf",
					Vector3.new(0.08, 0.08, 13.2),
					CFrame.new(railPos.X, rGy + 1.3, railPos.Z) * CFrame.Angles(0, yaw, 0),
					COLORS.Wire,
					Enum.Material.CorrodedMetal,
					false,
					false
				)
			end
		end
	end
	m.Parent = parent
	return m
end

-- ============================================================================
-- BOTÍN REAL Y PATRULLAS ACTIVAS PARA TODOS LOS SECTORES NUEVOS
-- ============================================================================
local function syncLootAndPatrols()
	local map = workspace:FindFirstChild("Maps") and workspace.Maps:FindFirstChild("Polígono Norte")
	if not map then
		return
	end
	local lootFolder = map:FindFirstChild("Loot")
	local patrolFolder = map:FindFirstChild("Patrol")

	if lootFolder then
		for _, d in ipairs(lootFolder:GetChildren()) do
			if d:GetAttribute("Tag") == "TacticalExpansion" then
				d:Destroy()
			end
		end
		local crates = {
			-- Centro-Noroeste (frente despejado del cobertizo, plataforma 0.4)
			{ kind = "militar", x = -116, z = -55.5, yaw = 12, padY = 0.4, col = COLORS.AmmoOlive },
			-- Campo central frente a Torre de Vigilancia y Casa Roja (plataforma 0.4)
			{ kind = "militar", x = -57.1, z = -121.3, yaw = 18, padY = 0.4, col = COLORS.AmmoOlive },
			-- Sur-Este (exterior junto al puesto de control)
			{ kind = "militar", x = 89, z = 141, yaw = -145, padY = 0, col = COLORS.AmmoOlive },
			-- Aldea del Sur (frente despejado del galpón + barricada)
			{ kind = "taquilla", x = -194, z = 154.6, yaw = 22, padY = 0.4, col = COLORS.Wood },
			{ kind = "militar", x = -162, z = 222, yaw = -25, padY = 0, col = COLORS.AmmoOlive },
			-- Noreste (frente despejado del depósito + junto al puesto de control)
			{ kind = "militar", x = 264.7, z = -235.3, yaw = 15, padY = 0.4, col = COLORS.AmmoOlive },
			{ kind = "militar", x = 319, z = -243, yaw = -125, padY = 0, col = COLORS.AmmoOlive },
			-- Oeste / Clínica (pasillo central del puesto de triaje, plataforma 0.35)
			{ kind = "medico", x = -250.9, z = -90.4, yaw = 35, padY = 0.35, col = COLORS.MedWhite },
			{ kind = "medico", x = -253.4, z = -94.0, yaw = 35, padY = 0.35, col = COLORS.MedWhite },
		}
		for _, cr in ipairs(crates) do
			local gy = groundY(cr.x, cr.z)
			local p = Instance.new("Part")
			p.Name = cr.kind
			p.Size = Vector3.new(3.8, 2.0, 2.4)
			p.CFrame = CFrame.new(cr.x, gy + cr.padY + 1.0, cr.z) * CFrame.Angles(0, math.rad(cr.yaw), 0)
			p.Color = cr.col
			p.Material = Enum.Material.Metal
			p.Anchored = true
			p.CanCollide = true
			p.CanTouch = false
			p.CastShadow = false
			p:SetAttribute("Tag", "TacticalExpansion")
			p.Parent = lootFolder
		end
	end

	if patrolFolder then
		for _, d in ipairs(patrolFolder:GetChildren()) do
			if d:GetAttribute("Tag") == "TacticalExpansion" then
				d:Destroy()
			end
		end
		local patrols = {
			{ kind = "soldado", x = 114, z = 162 },
			{ kind = "saqueador", x = -185, z = 178 },
			{ kind = "saqueador", x = -130, z = 218 },
			{ kind = "soldado", x = 232, z = -285 },
			{ kind = "soldado", x = 300, z = -278 },
			{ kind = "saqueador", x = -226, z = -88 },
		}
		for _, pt in ipairs(patrols) do
			local gy = groundY(pt.x, pt.z)
			local p = Instance.new("Part")
			p.Name = pt.kind
			p.Size = Vector3.new(2, 1, 2)
			p.Position = Vector3.new(pt.x, gy + 2, pt.z)
			p.Transparency = 1
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p:SetAttribute("Tag", "TacticalExpansion")
			p.Parent = patrolFolder
		end
	end
end

-- Punto de entrada principal: construye los 5 sectores tácticos en Workspace/TacticalStructures
function TacticalBuilder.buildAll(): Folder
	refreshRayFilter()
	local old = workspace:FindFirstChild("TacticalStructures")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "TacticalStructures"

	-- === SECTOR 0 (Centro-Noroeste): acceso a la casa roja ===
	local sNW = Instance.new("Folder")
	sNW.Name = "SectorNO_CampoCasaRoja"
	TacticalBuilder.buildForwardOutpost(sNW, "PuestoControlAvanzado", -52, -68, -32, true)
	TacticalBuilder.buildZigzagCoverGroup(sNW, "MurosZigzag_Sur", -84, -56, 20, "concrete")
	TacticalBuilder.buildZigzagCoverGroup(sNW, "MurosZigzag_Oeste", -148, -108, -18, "brick")
	TacticalBuilder.buildZigzagCoverGroup(sNW, "MurosZigzag_Avanzado", -144, -158, 14, "concrete")
	TacticalBuilder.buildSupplyDepot(sNW, "ZonaSuministrosTechada", -116, -58, 12, false)
	TacticalBuilder.buildTrailAndBrokenFence(sNW, "CaminoYCerca_NO", {
		Vector2.new(-32, -34),
		Vector2.new(-58, -56),
		Vector2.new(-92, -68),
		Vector2.new(-132, -82),
		Vector2.new(-152, -124),
		Vector2.new(-148, -162),
		Vector2.new(-146, -176),
	})
	sNW.Parent = root

	-- === SECTOR CENTRO-NORTE: campo abierto entre posición frontal, torre de vigilancia y casa roja ===
	local sCentro = Instance.new("Folder")
	sCentro.Name = "SectorCentro_TorreCasaRoja"
	TacticalBuilder.buildForwardOutpost(sCentro, "PuestoControl_CentroTorre", -34, -116, -25, true)
	TacticalBuilder.buildSupplyDepot(sCentro, "ZonaSuministros_Torre", -58, -124, 18, false)
	TacticalBuilder.buildZigzagCoverGroup(sCentro, "MurosZigzag_Campo1", -28, -82, -22, "concrete")
	TacticalBuilder.buildZigzagCoverGroup(sCentro, "MurosZigzag_Campo2", -30, -148, 18, "brick")
	TacticalBuilder.buildZigzagCoverGroup(sCentro, "MurosZigzag_Campo3", -116, -198, -16, "concrete")
	TacticalBuilder.buildTrailAndBrokenFence(sCentro, "CaminoYCerca_TorreCasaRoja", {
		Vector2.new(-16, -62),
		Vector2.new(-30, -86),
		Vector2.new(-44, -118),
		Vector2.new(-52, -148),
		Vector2.new(-92, -184),
		Vector2.new(-138, -202),
	})
	sCentro.Parent = root

	-- === SECTOR 1 (Sur-Este): corredor entre Gasolinera, Industrial y Edificio Sur ===
	local sSE = Instance.new("Folder")
	sSE.Name = "SectorSE_CruceIndustrial"
	TacticalBuilder.buildForwardOutpost(sSE, "PuestoControl_SE", 82, 145, -145, false)
	TacticalBuilder.buildZigzagCoverGroup(sSE, "MurosZigzag_SE1", 118, 130, -28, "concrete")
	TacticalBuilder.buildZigzagCoverGroup(sSE, "MurosZigzag_SE2", 95, 232, 18, "brick")
	TacticalBuilder.buildTrailAndBrokenFence(sSE, "CaminoTactico_SE", {
		Vector2.new(22, 126),
		Vector2.new(78, 145),
		Vector2.new(118, 178),
		Vector2.new(98, 245),
		Vector2.new(82, 295),
	})
	sSE.Parent = root

	-- === SECTOR 2 (Aldea del Sur / Sur-Oeste): temática rural (galpón, cercas y barricadas) ===
	local sSO = Instance.new("Folder")
	sSO.Name = "SectorSO_AldeaRural"
	TacticalBuilder.buildSupplyDepot(sSO, "GalponRural_Aldea", -195, 152, 22, true)
	TacticalBuilder.buildZigzagCoverGroup(sSO, "BarricadaRural_Aldea1", -160, 218, -25, "wood")
	TacticalBuilder.buildZigzagCoverGroup(sSO, "BarricadaRural_Aldea2", -228, 118, 35, "wood")
	TacticalBuilder.buildTrailAndBrokenFence(sSO, "CaminoRural_Aldea", {
		Vector2.new(-228, 118),
		Vector2.new(-195, 152),
		Vector2.new(-162, 215),
		Vector2.new(-92, 222),
		Vector2.new(-26, 210),
	})
	sSO.Parent = root

	-- === SECTOR 3 (Noreste): flanco militar entre Base Militar, Industrial y Ruinas NE ===
	local sNE = Instance.new("Folder")
	sNE.Name = "SectorNE_TrincheraMilitar"
	TacticalBuilder.buildSupplyDepot(sNE, "DepositoMunicion_NE", 264, -238, 15, false)
	TacticalBuilder.buildForwardOutpost(sNE, "PuestoControl_NE", 312, -248, -125, false)
	TacticalBuilder.buildZigzagCoverGroup(sNE, "TrincheraMilitar_NE1", 262, -286, 8, "concrete")
	TacticalBuilder.buildZigzagCoverGroup(sNE, "TrincheraMilitar_NE2", 366, -328, -32, "brick")
	TacticalBuilder.buildTrailAndBrokenFence(sNE, "CaminoConvoy_NE", {
		Vector2.new(264, -238),
		Vector2.new(262, -286),
		Vector2.new(312, -248),
		Vector2.new(356, -276),
		Vector2.new(364, -320),
	})
	sNE.Parent = root

	-- === SECTOR 4 (Oeste / Clínica): puesto de triaje médico de campaña ===
	local sO = Instance.new("Folder")
	sO.Name = "SectorO_PuestoMedicoClinica"
	TacticalBuilder.buildMedicalTriageTent(sO, "PuestoTriaje_Clinica", -252, -92, 35)
	TacticalBuilder.buildZigzagCoverGroup(sO, "MurosClinica_Este", -216, -68, -30, "concrete")
	TacticalBuilder.buildZigzagCoverGroup(sO, "MurosClinica_Norte", -256, -155, 15, "concrete")
	TacticalBuilder.buildTrailAndBrokenFence(sO, "CaminoTriaje_O", {
		Vector2.new(-192, -62),
		Vector2.new(-222, -74),
		Vector2.new(-252, -92),
		Vector2.new(-255, -148),
		Vector2.new(-252, -178),
	})
	sO.Parent = root

	root.Parent = workspace
	syncLootAndPatrols()
	return root
end

return TacticalBuilder
