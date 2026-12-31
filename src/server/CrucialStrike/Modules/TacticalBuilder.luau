--!strict
-- TACTICALBUILDER: generador modular de estructuras tácticas de guerra apoyadas al terreno con Raycast.
-- Crea Workspace/TacticalStructures sin borrar el mapa, el HUD ni las armas existentes.
local TacticalBuilder = {}

-- Paleta táctica realista y desgastada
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
}

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function refreshRayFilter()
	local list: { Instance } = { workspace.Terrain }
	local maps = workspace:FindFirstChild("Maps")
	if maps then
		table.insert(list, maps)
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
	p.CastShadow = if shadow == nil then (math.max(size.X, size.Y, size.Z) >= 9 and p.CanCollide) else shadow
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
			local pos = baseCF * CFrame.new(xOff + c * bagW * 0.92, bagH * 0.5 + r * (bagH * 0.86), ((r % 2) - 0.5) * 0.12)
				* CFrame.Angles(0, jitterYaw, 0)
			local b = makePart(parent, "SacoArena", Vector3.new(bagW, bagH, bagD), pos, COLORS.Sandbag, Enum.Material.Fabric, true, false)
			b.Shape = Enum.PartType.Block
		end
	end
end

-- ============================================================================
-- 1. PUESTO DE CONTROL AVANZADO (caseta con techo metálico inclinado, sacos y luz cálida)
-- ============================================================================
function TacticalBuilder.buildForwardOutpost(parent: Instance, x: number, z: number, yawDeg: number): Model
	local y = groundY(x, z)
	local m = Instance.new("Model")
	m.Name = "PuestoControlAvanzado"
	local baseCF = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yawDeg), 0)

	local W, D, H = 10.5, 10.0, 9.4
	local T = 0.9

	-- Base de concreto anclada al terreno
	local slab = makePart(m, "BaseConcreto", Vector3.new(W + 3.0, 0.6, D + 3.0), baseCF * CFrame.new(0, 0.3, 0), COLORS.ConcreteDark, Enum.Material.Concrete, true, false)
	m.PrimaryPart = slab
	local fY = 0.6

	-- Muro trasero (-Z) completo
	makePart(m, "MuroTrasero", Vector3.new(W, H, T), baseCF * CFrame.new(0, fY + H / 2, -D / 2 + T / 2), COLORS.Concrete, Enum.Material.Concrete, true, true)
	-- Muro izquierdo (-X) con tronera de observación
	makePart(m, "MuroIzqInf", Vector3.new(T, 3.8, D - 2 * T), baseCF * CFrame.new(-W / 2 + T / 2, fY + 1.9, 0), COLORS.Concrete, Enum.Material.Concrete, true, true)
	makePart(m, "MuroIzqSup", Vector3.new(T, 3.2, D - 2 * T), baseCF * CFrame.new(-W / 2 + T / 2, fY + H - 1.6, 0), COLORS.Concrete, Enum.Material.Concrete, true, false)
	makePart(m, "PilarIzqA", Vector3.new(T, 2.4, 2.0), baseCF * CFrame.new(-W / 2 + T / 2, fY + 5.0, -3.1), COLORS.Concrete, Enum.Material.Concrete, true, false)
	makePart(m, "PilarIzqB", Vector3.new(T, 2.4, 2.0), baseCF * CFrame.new(-W / 2 + T / 2, fY + 5.0, 3.1), COLORS.Concrete, Enum.Material.Concrete, true, false)
	-- Muro derecho (+X) con tronera de observación
	makePart(m, "MuroDerInf", Vector3.new(T, 3.8, D - 2 * T), baseCF * CFrame.new(W / 2 - T / 2, fY + 1.9, 0), COLORS.Concrete, Enum.Material.Concrete, true, true)
	makePart(m, "MuroDerSup", Vector3.new(T, 3.2, D - 2 * T), baseCF * CFrame.new(W / 2 - T / 2, fY + H - 1.6, 0), COLORS.Concrete, Enum.Material.Concrete, true, false)
	makePart(m, "PilarDerA", Vector3.new(T, 2.4, 2.0), baseCF * CFrame.new(W / 2 - T / 2, fY + 5.0, -3.1), COLORS.Concrete, Enum.Material.Concrete, true, false)
	makePart(m, "PilarDerB", Vector3.new(T, 2.4, 2.0), baseCF * CFrame.new(W / 2 - T / 2, fY + 5.0, 3.1), COLORS.Concrete, Enum.Material.Concrete, true, false)

	-- Muro frontal (+Z) con puerta de 4.5 x 8 studs
	makePart(m, "MuroFrenteIzq", Vector3.new(3.0, H, T), baseCF * CFrame.new(-3.75, fY + H / 2, D / 2 - T / 2), COLORS.Concrete, Enum.Material.Concrete, true, true)
	makePart(m, "MuroFrenteDer", Vector3.new(3.0, H, T), baseCF * CFrame.new(3.75, fY + H / 2, D / 2 - T / 2), COLORS.Concrete, Enum.Material.Concrete, true, true)
	makePart(m, "DintelEntrada", Vector3.new(4.5, H - 8.0, T), baseCF * CFrame.new(0, fY + 8.0 + (H - 8.0) / 2, D / 2 - T / 2), COLORS.Concrete, Enum.Material.Concrete, true, false)

	-- Techo inclinado de metal oxidado con alero frontal y trasero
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

	-- Mesa táctica interior de madera
	makePart(m, "MesaTactica", Vector3.new(4.6, 0.25, 2.2), baseCF * CFrame.new(0, fY + 2.8, -2.8), COLORS.Wood, Enum.Material.WoodPlanks, true, false)
	makePart(m, "PataMesaIzq", Vector3.new(0.25, 2.8, 2.0), baseCF * CFrame.new(-2.0, fY + 1.4, -2.8), COLORS.WoodDark, Enum.Material.WoodPlanks, true, false)
	makePart(m, "PataMesaDer", Vector3.new(0.25, 2.8, 2.0), baseCF * CFrame.new(2.0, fY + 1.4, -2.8), COLORS.WoodDark, Enum.Material.WoodPlanks, true, false)

	-- Sacos de arena flanqueando la entrada (cobertura real de pecho)
	makeSandbagStack(m, baseCF * CFrame.new(-4.8, 0, D / 2 + 2.4) * CFrame.Angles(0, math.rad(16), 0), 3, 3)
	makeSandbagStack(m, baseCF * CFrame.new(4.8, 0, D / 2 + 2.4) * CFrame.Angles(0, math.rad(-16), 0), 3, 3)

	-- Luz cálida tenue con sombras y rango corto en la entrada del puesto
	local fixture = makePart(m, "CarcasaLuzPuesto", Vector3.new(1.1, 0.35, 0.55), baseCF * CFrame.new(0, fY + 8.15, D / 2 + 0.3), COLORS.SteelDark, Enum.Material.Metal, false, false)
	local bulb = makePart(m, "BombillaCalidaPuesto", Vector3.new(0.85, 0.2, 0.35), fixture.CFrame * CFrame.new(0, -0.2, 0.05), Color3.fromRGB(255, 204, 134), Enum.Material.Neon, false, false)
	local pl = Instance.new("PointLight")
	pl.Name = "LuzCalidaPuesto"
	pl.Color = Color3.fromRGB(255, 188, 112)
	pl.Brightness = 2.1
	pl.Range = 24
	pl.Shadows = true
	pl.Parent = bulb

	m.Parent = parent
	return m
end

-- ============================================================================
-- 2. MUROS DE COBERTURA EN ZIGZAG Y TRINCHERA LIGERA
-- ============================================================================
function TacticalBuilder.buildZigzagCoverGroup(parent: Instance, name: string, x: number, z: number, yawDeg: number, useBrick: boolean): Model
	local y = groundY(x, z)
	local m = Instance.new("Model")
	m.Name = name
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yawDeg), 0)

	local wallCol = if useBrick then COLORS.Brick else COLORS.Concrete
	local wallMat = if useBrick then Enum.Material.Brick else Enum.Material.Concrete

	-- Tramo central en zigzag (dos paredes en ángulo obtuso, rotas escalonadamente)
	local w1 = makePart(m, "MuroZigzagA", Vector3.new(11.0, 3.8, 1.1), cf * CFrame.new(-4.8, 1.9, -1.2) * CFrame.Angles(0, math.rad(18), 0), wallCol, wallMat, true, false)
	m.PrimaryPart = w1
	makePart(m, "RemateRotoA", Vector3.new(5.2, 1.2, 1.1), cf * CFrame.new(-7.0, 4.4, -1.9) * CFrame.Angles(0, math.rad(18), 0), wallCol, wallMat, true, false)

	makePart(m, "MuroZigzagB", Vector3.new(10.5, 3.6, 1.1), cf * CFrame.new(5.0, 1.8, 1.0) * CFrame.Angles(0, math.rad(-20), 0), wallCol, wallMat, true, false)
	makePart(m, "RemateRotoB", Vector3.new(4.4, 1.3, 1.1), cf * CFrame.new(7.4, 4.2, 1.8) * CFrame.Angles(0, math.rad(-20), 0), wallCol, wallMat, true, false)

	-- Sacos de arena cubriendo el hueco central y los extremos
	makeSandbagStack(m, cf * CFrame.new(0, 0, -2.3), 3, 3)
	makeSandbagStack(m, cf * CFrame.new(-10.4, 0, -2.8) * CFrame.Angles(0, math.rad(34), 0), 2, 3)

	-- Trinchera ligera trasera: suelo embarrado + pasarelas de tablones de madera (duckboards) y tablones apoyados
	makePart(m, "SueloTrinchera", Vector3.new(18.0, 0.14, 5.4), cf * CFrame.new(0, 0.07, 2.8), COLORS.Mud, Enum.Material.Mud, false, false)
	makePart(m, "PasarelaMadera1", Vector3.new(7.2, 0.18, 2.2), cf * CFrame.new(-4.2, 0.16, 2.6) * CFrame.Angles(0, math.rad(4), 0), COLORS.Wood, Enum.Material.WoodPlanks, true, false)
	makePart(m, "PasarelaMadera2", Vector3.new(7.2, 0.18, 2.2), cf * CFrame.new(4.0, 0.16, 3.1) * CFrame.Angles(0, math.rad(-5), 0), COLORS.Wood, Enum.Material.WoodPlanks, true, false)
	makePart(m, "TablonApoyado", Vector3.new(5.6, 0.22, 1.1), cf * CFrame.new(-2.0, 1.7, 0.2) * CFrame.Angles(math.rad(58), math.rad(12), math.rad(8)), COLORS.WoodDark, Enum.Material.WoodPlanks, true, false)

	-- Pequeños escombros junto a la rotura del muro
	makePart(m, "Escombro1", Vector3.new(1.6, 0.7, 1.2), cf * CFrame.new(-2.6, 0.35, -3.4) * CFrame.Angles(0, math.rad(25), 0), COLORS.ConcreteDark, Enum.Material.Concrete, false, false)
	makePart(m, "Escombro2", Vector3.new(1.3, 0.55, 1.0), cf * CFrame.new(3.8, 0.28, -2.5) * CFrame.Angles(0, math.rad(-40), 0), wallCol, wallMat, false, false)

	m.Parent = parent
	return m
end

-- ============================================================================
-- 3. ZONA DE SUMINISTROS TECHADA (cobertizo militar abierto con cajas, palets y barriles)
-- ============================================================================
function TacticalBuilder.buildSupplyDepot(parent: Instance, x: number, z: number, yawDeg: number): Model
	local y = groundY(x, z)
	local m = Instance.new("Model")
	m.Name = "ZonaSuministrosTechada"
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yawDeg), 0)

	local W, D, H = 22.0, 14.0, 11.2

	-- Plataforma de concreto desgastado
	local pad = makePart(m, "PlataformaSuministros", Vector3.new(W + 1.6, 0.4, D + 1.6), cf * CFrame.new(0, 0.2, 0), COLORS.ConcreteDark, Enum.Material.Concrete, true, false)
	m.PrimaryPart = pad
	local fY = 0.4

	-- 6 pilares de acero oxidado (3 frontales ligeramente más altos que los 3 traseros para dar pendiente al techo)
	local postXs = { -W / 2 + 0.6, 0, W / 2 - 0.6 }
	for _, px in ipairs(postXs) do
		makePart(m, "PilarFrente", Vector3.new(0.65, H + 1.0, 0.65), cf * CFrame.new(px, fY + (H + 1.0) / 2, D / 2 - 0.6), COLORS.SteelDark, Enum.Material.CorrodedMetal, true, false)
		makePart(m, "PilarFondo", Vector3.new(0.65, H - 0.9, 0.65), cf * CFrame.new(px, fY + (H - 0.9) / 2, -D / 2 + 0.6), COLORS.SteelDark, Enum.Material.CorrodedMetal, true, false)
	end
	-- Vigas horizontales de amarre
	makePart(m, "VigaFrente", Vector3.new(W, 0.55, 0.55), cf * CFrame.new(0, fY + H + 0.8, D / 2 - 0.6), COLORS.WoodDark, Enum.Material.WoodPlanks, true, false)
	makePart(m, "VigaFondo", Vector3.new(W, 0.55, 0.55), cf * CFrame.new(0, fY + H - 1.1, -D / 2 + 0.6), COLORS.WoodDark, Enum.Material.WoodPlanks, true, false)

	-- Techo inclinado de lámina metálica oxidada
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

	-- Palets de madera (2 bases + 1 apilado)
	local function addPallet(localCF: CFrame)
		makePart(m, "PaletMadera", Vector3.new(4.4, 0.45, 4.4), cf * localCF, COLORS.Wood, Enum.Material.WoodPlanks, true, false)
	end
	addPallet(CFrame.new(-6.2, fY + 0.225, -2.2) * CFrame.Angles(0, math.rad(6), 0))
	addPallet(CFrame.new(-1.0, fY + 0.225, -2.5) * CFrame.Angles(0, math.rad(-4), 0))
	addPallet(CFrame.new(-6.2, fY + 0.675, -2.2) * CFrame.Angles(0, math.rad(10), 0))

	-- Cajas de munición militares sobre los palets y en el suelo
	local function addAmmoCrate(localCF: CFrame, size: Vector3, col: Color3)
		local c = makePart(m, "CajaMunicion", size, cf * localCF, col, Enum.Material.Metal, true, false)
		makePart(m, "CierreCaja", Vector3.new(size.X * 0.16, size.Y * 0.22, 0.14), c.CFrame * CFrame.new(0, size.Y * 0.2, size.Z / 2 + 0.05), COLORS.Brass, Enum.Material.Metal, false, false)
	end
	addAmmoCrate(CFrame.new(-6.2, fY + 0.9 + 0.95, -2.2) * CFrame.Angles(0, math.rad(12), 0), Vector3.new(3.6, 1.9, 2.2), COLORS.AmmoOlive)
	addAmmoCrate(CFrame.new(-6.0, fY + 0.9 + 1.9 + 0.75, -2.1) * CFrame.Angles(0, math.rad(-5), 0), Vector3.new(3.1, 1.5, 1.9), COLORS.AmmoTan)
	addAmmoCrate(CFrame.new(-1.0, fY + 0.45 + 1.0, -2.4) * CFrame.Angles(0, math.rad(-8), 0), Vector3.new(3.8, 2.0, 2.3), COLORS.AmmoOlive)
	addAmmoCrate(CFrame.new(2.8, fY + 0.95, 1.6) * CFrame.Angles(0, math.rad(28), 0), Vector3.new(3.4, 1.9, 2.1), COLORS.AmmoTan)

	-- Barriles metálicos (4 de pie + 1 volcado)
	local function addBarrel(localCF: CFrame, col: Color3, tipped: boolean?)
		local b = Instance.new("Part")
		b.Name = "BarrilMetalico"
		b.Shape = Enum.PartType.Cylinder
		b.Size = Vector3.new(3.6, 2.2, 2.2)
		b.CFrame = cf * localCF * (if tipped then CFrame.Angles(0, math.rad(35), 0) else CFrame.Angles(0, 0, math.rad(90)))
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
	addBarrel(CFrame.new(7.4, fY + 1.8, -0.3), COLORS.BarrelOlive, false)
	addBarrel(CFrame.new(5.2, fY + 1.8, -0.8), COLORS.Rust, false)
	addBarrel(CFrame.new(7.8, fY + 1.1, 2.8), COLORS.BarrelRed, true)

	-- Cobertura frontal baja de sacos de arena en una esquina del cobertizo
	makeSandbagStack(m, cf * CFrame.new(-7.6, fY, D / 2 - 0.6) * CFrame.Angles(0, math.rad(8), 0), 3, 2)

	m.Parent = parent
	return m
end

-- ============================================================================
-- 4. CAMINO DE TIERRA/GRAVA IRREGULAR Y CERCA PERIMETRAL ROTA
-- ============================================================================
function TacticalBuilder.buildTrailAndBrokenFence(parent: Instance, waypoints: { Vector2 }): Model
	local m = Instance.new("Model")
	m.Name = "CaminoYCercaPerimetral"

	for i = 1, #waypoints - 1 do
		local a, b = waypoints[i], waypoints[i + 1]
		local diff = b - a
		local len = diff.Magnitude
		local mid = (a + b) * 0.5
		local gy = groundY(mid.X, mid.Y)
		local yaw = math.atan2(diff.X, diff.Y)
		local segCF = CFrame.new(mid.X, gy + 0.08, mid.Y) * CFrame.Angles(0, yaw, 0)

		-- Base irregular de barro/tierra + franja central de grava desgastada
		local road = makePart(m, "CaminoTierra_" .. i, Vector3.new(9.2 + (i % 2) * 1.4, 0.16, len + 2.5), segCF, COLORS.Mud, Enum.Material.Mud, false, false)
		if not m.PrimaryPart then
			m.PrimaryPart = road
		end
		makePart(m, "GravaCamino_" .. i, Vector3.new(4.4, 0.18, len + 1.2), segCF * CFrame.new(((i % 3) - 1) * 0.4, 0.02, 0), COLORS.Gravel, Enum.Material.Ground, false, false)

		-- Tramos cortos de cerca de madera/alambre en los laterales (alternando lados y algunos caídos)
		if i % 2 == 1 or i == #waypoints - 1 then
			local side = if i % 4 == 1 then 1 else -1
			local fStart = segCF * CFrame.new(side * 6.8, 0, -len * 0.25)
			local fallen = (i == 3 or i == #waypoints - 1)

			for pIdx = 0, 2 do
				local postCF = fStart * CFrame.new(0, 0, pIdx * 6.5)
				local pPos = postCF.Position
				local pGy = groundY(pPos.X, pPos.Z)
				local tilt = if fallen and pIdx == 1 then math.rad(54) elseif fallen and pIdx == 2 then math.rad(28) else math.rad(((pIdx * 5 + i) % 7) - 3)
				local pH = 4.4
				makePart(
					m,
					"PosteCerca",
					Vector3.new(0.42, pH, 0.42),
					CFrame.new(pPos.X, pGy + pH * 0.45, pPos.Z) * CFrame.Angles(0, yaw, tilt * side),
					COLORS.WoodDark,
					Enum.Material.WoodPlanks,
					true,
					false
				)
			end

			-- Listón de madera y hebras de alambre entre los postes
			local railPos = (fStart * CFrame.new(0, 0, 6.5)).Position
			local rGy = groundY(railPos.X, railPos.Z)
			if fallen then
				-- Tramo parcialmente caído al suelo
				makePart(
					m,
					"CercaCaida",
					Vector3.new(0.22, 0.55, 13.0),
					CFrame.new(railPos.X + side * 0.9, rGy + 0.35, railPos.Z) * CFrame.Angles(math.rad(6), yaw + math.rad(8), math.rad(72)),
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

-- Punto de entrada principal: construye las 4 estructuras en Workspace/TacticalStructures
function TacticalBuilder.buildAll(): Folder
	refreshRayFilter()
	local old = workspace:FindFirstChild("TacticalStructures")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "TacticalStructures"

	-- 1. Puesto de control avanzado en el campo abierto (X=-52, Z=-68)
	TacticalBuilder.buildForwardOutpost(root, -52, -68, -32)

	-- 2. Tres grupos de muros en zigzag + trinchera ligera rompiendo líneas de visión hacia la casa roja
	TacticalBuilder.buildZigzagCoverGroup(root, "MurosZigzag_Sur", -84, -56, 20, false)
	TacticalBuilder.buildZigzagCoverGroup(root, "MurosZigzag_Oeste", -148, -108, -18, true)
	TacticalBuilder.buildZigzagCoverGroup(root, "MurosZigzag_Avanzado", -144, -158, 14, false)

	-- 3. Zona de suministros techada (X=-116, Z=-58)
	TacticalBuilder.buildSupplyDepot(root, -116, -58, 12)

	-- 4. Camino de tierra/grava irregular + cerca perimetral parcialmente caída conectando hacia la casa roja
	TacticalBuilder.buildTrailAndBrokenFence(root, {
		Vector2.new(-32, -34),
		Vector2.new(-58, -56),
		Vector2.new(-92, -68),
		Vector2.new(-132, -82),
		Vector2.new(-152, -124),
		Vector2.new(-150, -168),
		Vector2.new(-155, -186),
	})

	root.Parent = workspace
	return root
end

return TacticalBuilder
