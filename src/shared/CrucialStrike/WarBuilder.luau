--!strict
-- WARBUILDER: generador procedural de edificios urbanos de guerra (1-3 pisos) y contenedores marítimos (24x10x10).
local WarBuilder = {}

WarBuilder.Config = {
	UseWeldConstraints = false,
	Scale = {
		FloorHeight = 14.0,
		SlabThickness = 0.8,
		WallThickness = 1.0,
		DoorWidth = 4.5,
		DoorHeight = 8.0,
		BalconyDepth = 4.5,
		RailingHeight = 3.5,
		MaxStepHeight = 1.0,
	},
	BuildingPalettes = {
		ConcretoUrbano = {
			WallColor = Color3.fromRGB(142, 140, 132),
			WallMaterial = Enum.Material.Concrete,
			TrimColor = Color3.fromRGB(78, 80, 76),
			InteriorFloorColor = Color3.fromRGB(112, 110, 104),
			InteriorFloorMaterial = Enum.Material.Concrete,
			AccentColor = Color3.fromRGB(98, 96, 90),
		},
		LadrilloDanado = {
			WallColor = Color3.fromRGB(128, 76, 58),
			WallMaterial = Enum.Material.Brick,
			TrimColor = Color3.fromRGB(68, 56, 48),
			InteriorFloorColor = Color3.fromRGB(102, 78, 54),
			InteriorFloorMaterial = Enum.Material.WoodPlanks,
			AccentColor = Color3.fromRGB(96, 92, 86),
		},
		PuestoMilitar = {
			WallColor = Color3.fromRGB(104, 110, 96),
			WallMaterial = Enum.Material.Concrete,
			TrimColor = Color3.fromRGB(58, 62, 54),
			InteriorFloorColor = Color3.fromRGB(88, 90, 86),
			InteriorFloorMaterial = Enum.Material.Concrete,
			AccentColor = Color3.fromRGB(74, 78, 68),
		},
	},
	ContainerPalettes = {
		RojoOxido = Color3.fromRGB(122, 50, 42),
		AzulNaval = Color3.fromRGB(48, 68, 90),
		VerdeOliva = Color3.fromRGB(64, 78, 56),
		OcreViejo = Color3.fromRGB(142, 114, 54),
		GrisMilitar = Color3.fromRGB(82, 86, 84),
	},
}

local CONFIG = WarBuilder.Config
local V3 = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local RAD = math.rad

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	opts: {
		collide: boolean?,
		query: boolean?,
		shadow: boolean?,
		transparency: number?,
		shape: Enum.PartType?,
		reflectance: number?,
	}?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
	if opts then
		if opts.collide ~= nil then
			p.CanCollide = opts.collide
		end
		if opts.query ~= nil then
			p.CanQuery = opts.query
		end
		if opts.shadow ~= nil then
			p.CastShadow = opts.shadow
		end
		if opts.transparency ~= nil then
			p.Transparency = opts.transparency
		end
		if opts.shape ~= nil then
			p.Shape = opts.shape
		end
		if opts.reflectance ~= nil then
			p.Reflectance = opts.reflectance
		end
	end
	p.Parent = parent
	return p
end

local function makeWedge(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	opts: { collide: boolean?, transparency: number?, shadow: boolean? }?
): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = material
	w.Anchored = true
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.CanTouch = false
	if opts then
		if opts.collide ~= nil then
			w.CanCollide = opts.collide
		end
		if opts.transparency ~= nil then
			w.Transparency = opts.transparency
		end
		if opts.shadow ~= nil then
			w.CastShadow = opts.shadow
		end
	end
	w.Parent = parent
	return w
end

local function finalizeModel(model: Model, rootPart: BasePart)
	model.PrimaryPart = rootPart
	model.LevelOfDetail = Enum.ModelLevelOfDetail.Automatic
	if CONFIG.UseWeldConstraints then
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d ~= rootPart then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = rootPart
				weld.Part1 = d
				weld.Parent = d
			end
		end
	end
end

local function varyColor(base: Color3, rng: Random, amount: number): Color3
	local h, s, v = base:ToHSV()
	local nv = math.clamp(v + rng:NextNumber(-amount, amount), 0.08, 0.92)
	local ns = math.clamp(s + rng:NextNumber(-amount * 0.5, amount * 0.5), 0.02, 0.95)
	return Color3.fromHSV(h, ns, nv)
end

function WarBuilder.buildAmmoCrate(parent: Instance, surfaceCF: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "AmmoCrate"
	local W, H, D = 3.2, 1.5, 1.8
	local olive = Color3.fromRGB(64, 74, 52)
	local darkOlive = Color3.fromRGB(48, 56, 40)
	local metalCol = Color3.fromRGB(46, 48, 46)
	makePart(
		m,
		"Body",
		V3(W, H - 0.2, D),
		surfaceCF * CF(0, (H - 0.2) / 2, 0),
		olive,
		Enum.Material.WoodPlanks,
		{ shadow = false }
	)
	makePart(
		m,
		"Lid",
		V3(W + 0.14, 0.22, D + 0.14),
		surfaceCF * CF(0, H - 0.11, 0),
		darkOlive,
		Enum.Material.WoodPlanks,
		{ shadow = false }
	)
	for _, sx in ipairs({ -W * 0.34, W * 0.34 }) do
		makePart(
			m,
			"Strap",
			V3(0.18, H + 0.04, D + 0.18),
			surfaceCF * CF(sx, H / 2, 0),
			metalCol,
			Enum.Material.Metal,
			{ collide = false, shadow = false }
		)
	end
	for _, sx in ipairs({ -W * 0.28, W * 0.28 }) do
		makePart(
			m,
			"Latch",
			V3(0.22, 0.42, 0.08),
			surfaceCF * CF(sx, H - 0.24, D / 2 + 0.08),
			Color3.fromRGB(122, 118, 98),
			Enum.Material.Metal,
			{ collide = false, shadow = false }
		)
	end
	m.Parent = parent
	return m
end

function WarBuilder.buildMedkit(parent: Instance, surfaceCF: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "Medkit"
	local W, H, D = 1.6, 0.65, 1.25
	local caseCol = Color3.fromRGB(198, 202, 196)
	local redCol = Color3.fromRGB(184, 38, 34)
	local darkCol = Color3.fromRGB(48, 52, 50)
	makePart(
		m,
		"Case",
		V3(W, H, D),
		surfaceCF * CF(0, H / 2, 0),
		caseCol,
		Enum.Material.SmoothPlastic,
		{ shadow = false }
	)
	makePart(
		m,
		"Handle",
		V3(0.55, 0.16, 0.18),
		surfaceCF * CF(0, H * 0.5, D / 2 + 0.09),
		darkCol,
		Enum.Material.Metal,
		{ collide = false, shadow = false }
	)
	makePart(
		m,
		"CrossA",
		V3(0.62, 0.04, 0.18),
		surfaceCF * CF(0, H + 0.02, 0),
		redCol,
		Enum.Material.SmoothPlastic,
		{ collide = false, shadow = false }
	)
	makePart(
		m,
		"CrossB",
		V3(0.18, 0.04, 0.62),
		surfaceCF * CF(0, H + 0.02, 0),
		redCol,
		Enum.Material.SmoothPlastic,
		{ collide = false, shadow = false }
	)
	m.Parent = parent
	return m
end

function WarBuilder.buildTable(parent: Instance, surfaceCF: CFrame, isMetal: boolean): (Model, CFrame)
	local m = Instance.new("Model")
	m.Name = "TacticalTable"
	local W, H, D = 5.4, 2.8, 3.0
	local topT = 0.24
	local legH = H - topT
	local topCol = if isMetal then Color3.fromRGB(84, 88, 86) else Color3.fromRGB(106, 76, 48)
	local topMat = if isMetal then Enum.Material.Metal else Enum.Material.WoodPlanks
	local legCol = Color3.fromRGB(54, 56, 56)
	makePart(m, "TableTop", V3(W, topT, D), surfaceCF * CF(0, legH + topT / 2, 0), topCol, topMat, { shadow = false })
	for _, sx in ipairs({ -W / 2 + 0.25, W / 2 - 0.25 }) do
		for _, sz in ipairs({ -D / 2 + 0.25, D / 2 - 0.25 }) do
			makePart(
				m,
				"Leg",
				V3(0.24, legH, 0.24),
				surfaceCF * CF(sx, legH / 2, sz),
				legCol,
				Enum.Material.Metal,
				{ shadow = false }
			)
		end
	end
	m.Parent = parent
	return m, surfaceCF * CF(0, H, 0)
end

function WarBuilder.buildBarrel(parent: Instance, surfaceCF: CFrame, color: Color3?): Model
	local m = Instance.new("Model")
	m.Name = "MetalBarrel"
	local H = 3.6
	local DIAM = 2.2
	local col = color or Color3.fromRGB(116, 52, 42)
	local upright = ANG(0, 0, RAD(90))
	makePart(
		m,
		"Cylinder",
		V3(H, DIAM, DIAM),
		surfaceCF * CF(0, H / 2, 0) * upright,
		col,
		Enum.Material.CorrodedMetal,
		{
			shape = Enum.PartType.Cylinder,
			shadow = false,
		}
	)
	for _, ry in ipairs({ H * 0.3, H * 0.7 }) do
		makePart(
			m,
			"Rib",
			V3(0.14, DIAM + 0.08, DIAM + 0.08),
			surfaceCF * CF(0, ry, 0) * upright,
			Color3.fromRGB(48, 48, 46),
			Enum.Material.Metal,
			{
				shape = Enum.PartType.Cylinder,
				collide = false,
				shadow = false,
			}
		)
	end
	m.Parent = parent
	return m
end

function WarBuilder.buildSandbagCover(parent: Instance, surfaceCF: CFrame, bagsPerRow: number, rows: number): Model
	local m = Instance.new("Model")
	m.Name = "SandbagCover"
	local bagW, bagH, bagD = 2.1, 0.85, 1.15
	local colA = Color3.fromRGB(142, 130, 98)
	local colB = Color3.fromRGB(128, 118, 90)
	for r = 1, rows do
		local count = if r % 2 == 0 then math.max(1, bagsPerRow - 1) else bagsPerRow
		local totalW = count * (bagW + 0.06)
		local y = (r - 0.5) * bagH
		for i = 1, count do
			local x = -totalW / 2 + (i - 0.5) * (bagW + 0.06)
			local col = if (i + r) % 2 == 0 then colA else colB
			makePart(
				m,
				"Sandbag",
				V3(bagW, bagH, bagD),
				surfaceCF * CF(x, y, 0),
				col,
				Enum.Material.Fabric,
				{ shadow = false }
			)
		end
	end
	m.Parent = parent
	return m
end

function WarBuilder.buildRubbleCluster(parent: Instance, surfaceCF: CFrame, rng: Random): Model
	local m = Instance.new("Model")
	m.Name = "Rubble"
	for i = 1, 5 do
		local sx = rng:NextNumber(0.6, 1.7)
		local sy = rng:NextNumber(0.25, 0.75)
		local sz = rng:NextNumber(0.6, 1.5)
		local ox = rng:NextNumber(-2.2, 2.2)
		local oz = rng:NextNumber(-2.2, 2.2)
		local col = if i % 2 == 0 then Color3.fromRGB(118, 114, 108) else Color3.fromRGB(96, 86, 78)
		makePart(
			m,
			"Debris",
			V3(sx, sy, sz),
			surfaceCF * CF(ox, sy / 2, oz) * ANG(0, rng:NextNumber(0, math.pi * 2), 0),
			col,
			Enum.Material.Concrete,
			{
				collide = false,
				shadow = false,
			}
		)
	end
	m.Parent = parent
	return m
end

local function buildWallWithDoor(
	parent: Instance,
	wallBaseCF: CFrame,
	width: number,
	height: number,
	thickness: number,
	doorOffsetX: number,
	doorW: number,
	doorH: number,
	wallColor: Color3,
	wallMat: Enum.Material,
	trimColor: Color3
)
	local leftW = (width / 2 + doorOffsetX) - doorW / 2
	local rightW = (width / 2 - doorOffsetX) - doorW / 2
	if leftW > 0.05 then
		makePart(
			parent,
			"WallSegment",
			V3(leftW, height, thickness),
			wallBaseCF * CF(-width / 2 + leftW / 2, height / 2, 0),
			wallColor,
			wallMat
		)
	end
	if rightW > 0.05 then
		makePart(
			parent,
			"WallSegment",
			V3(rightW, height, thickness),
			wallBaseCF * CF(width / 2 - rightW / 2, height / 2, 0),
			wallColor,
			wallMat
		)
	end
	local topH = height - doorH
	if topH > 0.05 then
		makePart(
			parent,
			"DoorLintel",
			V3(doorW, topH, thickness),
			wallBaseCF * CF(doorOffsetX, doorH + topH / 2, 0),
			wallColor,
			wallMat
		)
	end
	local frameT = 0.22
	makePart(
		parent,
		"DoorFrame",
		V3(frameT, doorH, thickness + 0.16),
		wallBaseCF * CF(doorOffsetX - doorW / 2 + frameT / 2, doorH / 2, 0),
		trimColor,
		Enum.Material.Metal,
		{ shadow = false }
	)
	makePart(
		parent,
		"DoorFrame",
		V3(frameT, doorH, thickness + 0.16),
		wallBaseCF * CF(doorOffsetX + doorW / 2 - frameT / 2, doorH / 2, 0),
		trimColor,
		Enum.Material.Metal,
		{ shadow = false }
	)
	makePart(
		parent,
		"DoorFrame",
		V3(doorW, frameT, thickness + 0.16),
		wallBaseCF * CF(doorOffsetX, doorH - frameT / 2, 0),
		trimColor,
		Enum.Material.Metal,
		{ shadow = false }
	)
end

local function buildWallWithBrokenWindow(
	parent: Instance,
	wallBaseCF: CFrame,
	width: number,
	height: number,
	thickness: number,
	winW: number,
	winH: number,
	sillY: number,
	wallColor: Color3,
	wallMat: Enum.Material,
	trimColor: Color3
)
	local sideW = (width - winW) / 2
	if sideW > 0.05 then
		makePart(
			parent,
			"WallSegment",
			V3(sideW, height, thickness),
			wallBaseCF * CF(-(winW + sideW) / 2, height / 2, 0),
			wallColor,
			wallMat
		)
		makePart(
			parent,
			"WallSegment",
			V3(sideW, height, thickness),
			wallBaseCF * CF((winW + sideW) / 2, height / 2, 0),
			wallColor,
			wallMat
		)
	end
	makePart(
		parent,
		"WallUnderWindow",
		V3(winW, sillY, thickness),
		wallBaseCF * CF(0, sillY / 2, 0),
		wallColor,
		wallMat
	)
	local topH = height - (sillY + winH)
	if topH > 0.05 then
		makePart(
			parent,
			"WallOverWindow",
			V3(winW, topH, thickness),
			wallBaseCF * CF(0, sillY + winH + topH / 2, 0),
			wallColor,
			wallMat
		)
	end
	local frameT = 0.2
	makePart(
		parent,
		"WindowSill",
		V3(winW + 0.4, 0.28, thickness + 0.45),
		wallBaseCF * CF(0, sillY + 0.14, 0),
		trimColor,
		Enum.Material.Concrete,
		{ shadow = false }
	)
	makePart(
		parent,
		"WindowFrame",
		V3(winW, frameT, thickness + 0.14),
		wallBaseCF * CF(0, sillY + winH - frameT / 2, 0),
		trimColor,
		Enum.Material.Metal,
		{ shadow = false }
	)
	makePart(
		parent,
		"WindowFrame",
		V3(frameT, winH, thickness + 0.14),
		wallBaseCF * CF(-winW / 2 + frameT / 2, sillY + winH / 2, 0),
		trimColor,
		Enum.Material.Metal,
		{ shadow = false }
	)
	makePart(
		parent,
		"WindowFrame",
		V3(frameT, winH, thickness + 0.14),
		wallBaseCF * CF(winW / 2 - frameT / 2, sillY + winH / 2, 0),
		trimColor,
		Enum.Material.Metal,
		{ shadow = false }
	)
	local glassCol = Color3.fromRGB(142, 164, 170)
	local glassOpts = { collide = false, transparency = 0.58, shadow = false }
	makeWedge(
		parent,
		"BrokenGlass",
		V3(0.08, 1.4, 1.3),
		wallBaseCF * CF(-winW / 2 + 0.85, sillY + 0.95, 0) * ANG(0, RAD(90), 0),
		glassCol,
		Enum.Material.Glass,
		glassOpts
	)
	makeWedge(
		parent,
		"BrokenGlass",
		V3(0.08, 1.1, 1.5),
		wallBaseCF * CF(winW / 2 - 0.95, sillY + winH - 0.75, 0) * ANG(0, RAD(-90), RAD(180)),
		glassCol,
		Enum.Material.Glass,
		glassOpts
	)
	makeWedge(
		parent,
		"BrokenGlass",
		V3(0.08, 0.9, 1.0),
		wallBaseCF * CF(winW / 2 - 0.7, sillY + 0.7, 0) * ANG(0, RAD(-90), 0),
		glassCol,
		Enum.Material.Glass,
		glassOpts
	)
end

export type BuildingOptions = {
	Name: string?,
	CFrame: CFrame,
	Floors: number?,
	Width: number?,
	Depth: number?,
	Palette: string?,
	WithBalconies: boolean?,
	WithSupplies: boolean?,
	Seed: number?,
}

function WarBuilder.createWarBuilding(opts: BuildingOptions): Model
	local S = CONFIG.Scale
	local floors = math.clamp(opts.Floors or 2, 1, 4)
	local W = math.max(28, opts.Width or 34)
	local D = math.max(24, opts.Depth or 26)
	local FH = S.FloorHeight
	local SLAB = S.SlabThickness
	local WT = S.WallThickness
	local CLEAR_H = FH - SLAB
	local palette = CONFIG.BuildingPalettes[opts.Palette or "ConcretoUrbano"] or CONFIG.BuildingPalettes.ConcretoUrbano
	local withBalconies = if opts.WithBalconies ~= nil then opts.WithBalconies else true
	local withSupplies = if opts.WithSupplies ~= nil then opts.WithSupplies else true
	local rng = Random.new(opts.Seed or math.random(1, 999999))
	local baseCF = opts.CFrame

	local model = Instance.new("Model")
	model.Name = opts.Name or ("EdificioGuerra_" .. floors .. "P")

	local hasStairs = floors > 1
	local STAIR_W = 5.5
	local STEPS = math.ceil(FH / S.MaxStepHeight)
	local STEP_H = FH / STEPS
	local STEP_D = 1.25
	local STAIR_RUN = STEPS * STEP_D
	local stairMaxX = W / 2 - WT
	local stairMinX = stairMaxX - STAIR_W
	local stairCenterX = (stairMinX + stairMaxX) * 0.5
	local stairStartZ = STAIR_RUN * 0.5
	local stairEndZ = -STAIR_RUN * 0.5

	local groundSlab = makePart(
		model,
		"GroundSlab",
		V3(W, SLAB, D),
		baseCF * CF(0, SLAB / 2, 0),
		palette.InteriorFloorColor,
		palette.InteriorFloorMaterial,
		{ shadow = false }
	)

	for f = 1, floors do
		local floorTopY = SLAB + (f - 1) * FH
		local floorCF = baseCF * CF(0, floorTopY, 0)

		if f >= 2 then
			local slabCenterY = floorTopY - SLAB / 2
			if hasStairs then
				local cutMinX = stairMinX - 0.2
				local mainW = cutMinX - (-W / 2)
				makePart(
					model,
					"FloorSlab_Main",
					V3(mainW, SLAB, D),
					baseCF * CF(-W / 2 + mainW / 2, slabCenterY, 0),
					palette.InteriorFloorColor,
					palette.InteriorFloorMaterial,
					{ shadow = false }
				)

				local rightStripW = W / 2 - cutMinX
				local backLen = stairEndZ - (-D / 2)
				makePart(
					model,
					"FloorSlab_BackLanding",
					V3(rightStripW, SLAB, backLen),
					baseCF * CF(cutMinX + rightStripW / 2, slabCenterY, -D / 2 + backLen / 2),
					palette.InteriorFloorColor,
					palette.InteriorFloorMaterial,
					{ shadow = false }
				)

				local frontCutZ = stairStartZ + 0.4
				local frontLen = (D / 2) - frontCutZ
				if frontLen > 0.2 then
					makePart(
						model,
						"FloorSlab_FrontStrip",
						V3(rightStripW, SLAB, frontLen),
						baseCF * CF(cutMinX + rightStripW / 2, slabCenterY, frontCutZ + frontLen / 2),
						palette.InteriorFloorColor,
						palette.InteriorFloorMaterial,
						{ shadow = false }
					)
				end

				local openingLen = frontCutZ - stairEndZ
				makePart(
					model,
					"StairGuardTop",
					V3(0.22, 0.22, openingLen),
					floorCF * CF(cutMinX, S.RailingHeight, stairEndZ + openingLen / 2),
					palette.TrimColor,
					Enum.Material.Metal,
					{ shadow = false }
				)
				for _, pz in ipairs({ stairEndZ + 0.15, (stairEndZ + frontCutZ) * 0.5, frontCutZ - 0.15 }) do
					makePart(
						model,
						"StairGuardPost",
						V3(0.22, S.RailingHeight, 0.22),
						floorCF * CF(cutMinX, S.RailingHeight / 2, pz),
						palette.TrimColor,
						Enum.Material.Metal,
						{ shadow = false }
					)
				end
			else
				makePart(
					model,
					"FloorSlab",
					V3(W, SLAB, D),
					baseCF * CF(0, slabCenterY, 0),
					palette.InteriorFloorColor,
					palette.InteriorFloorMaterial,
					{ shadow = false }
				)
			end
		end

		local wallCol = varyColor(palette.WallColor, rng, 0.03)
		local balcX = -W * 0.15
		local frontZ = D / 2 - WT / 2
		local leftSectionW = W * 0.56
		local rightSectionW = W - leftSectionW

		if f == 1 or withBalconies then
			local doorLocalOffset = balcX - (-W / 2 + leftSectionW / 2)
			buildWallWithDoor(
				model,
				floorCF * CF(-W / 2 + leftSectionW / 2, 0, frontZ),
				leftSectionW,
				CLEAR_H,
				WT,
				doorLocalOffset,
				S.DoorWidth,
				S.DoorHeight,
				wallCol,
				palette.WallMaterial,
				palette.TrimColor
			)
		else
			buildWallWithBrokenWindow(
				model,
				floorCF * CF(-W / 2 + leftSectionW / 2, 0, frontZ),
				leftSectionW,
				CLEAR_H,
				WT,
				5.4,
				4.6,
				3.2,
				wallCol,
				palette.WallMaterial,
				palette.TrimColor
			)
		end
		buildWallWithBrokenWindow(
			model,
			floorCF * CF(W / 2 - rightSectionW / 2, 0, frontZ),
			rightSectionW,
			CLEAR_H,
			WT,
			5.0,
			4.6,
			3.2,
			wallCol,
			palette.WallMaterial,
			palette.TrimColor
		)

		local backZ = -D / 2 + WT / 2
		if f == 1 then
			buildWallWithDoor(
				model,
				floorCF * CF(-W / 4, 0, backZ),
				W / 2,
				CLEAR_H,
				WT,
				0,
				S.DoorWidth,
				S.DoorHeight,
				wallCol,
				palette.WallMaterial,
				palette.TrimColor
			)
			buildWallWithBrokenWindow(
				model,
				floorCF * CF(W / 4, 0, backZ),
				W / 2,
				CLEAR_H,
				WT,
				5.2,
				4.6,
				3.2,
				wallCol,
				palette.WallMaterial,
				palette.TrimColor
			)
		else
			buildWallWithBrokenWindow(
				model,
				floorCF * CF(-W / 4, 0, backZ),
				W / 2,
				CLEAR_H,
				WT,
				5.4,
				4.6,
				3.2,
				wallCol,
				palette.WallMaterial,
				palette.TrimColor
			)
			buildWallWithBrokenWindow(
				model,
				floorCF * CF(W / 4, 0, backZ),
				W / 2,
				CLEAR_H,
				WT,
				5.4,
				4.6,
				3.2,
				wallCol,
				palette.WallMaterial,
				palette.TrimColor
			)
		end

		local innerD = D - 2 * WT
		buildWallWithBrokenWindow(
			model,
			floorCF * CF(-W / 2 + WT / 2, 0, 0) * ANG(0, RAD(90), 0),
			innerD,
			CLEAR_H,
			WT,
			5.4,
			4.6,
			3.2,
			wallCol,
			palette.WallMaterial,
			palette.TrimColor
		)
		buildWallWithBrokenWindow(
			model,
			floorCF * CF(W / 2 - WT / 2, 0, 0) * ANG(0, RAD(90), 0),
			innerD,
			CLEAR_H,
			WT,
			5.0,
			4.6,
			3.2,
			wallCol,
			palette.WallMaterial,
			palette.TrimColor
		)

		if f >= 2 and withBalconies then
			local balcW = math.min(14.0, leftSectionW - 2.0)
			local balcD = S.BalconyDepth
			local railH = S.RailingHeight
			local balcCenterZ = D / 2 + balcD / 2

			makePart(
				model,
				"BalconySlab",
				V3(balcW, SLAB, balcD),
				baseCF * CF(balcX, floorTopY - SLAB / 2, balcCenterZ),
				palette.AccentColor,
				Enum.Material.Concrete
			)
			for _, bx in ipairs({ balcX - balcW * 0.38, balcX + balcW * 0.38 }) do
				makeWedge(
					model,
					"BalconyBracket",
					V3(0.6, 1.8, balcD * 0.75),
					baseCF * CF(bx, floorTopY - SLAB - 0.9, D / 2 + balcD * 0.375) * ANG(RAD(180), 0, 0),
					palette.TrimColor,
					Enum.Material.Concrete,
					{ shadow = false }
				)
			end

			local postT = 0.32
			local railT = 0.22
			local frontRailZ = D / 2 + balcD - postT / 2
			local backRailZ = D / 2 + postT / 2
			local leftRailX = balcX - balcW / 2 + postT / 2
			local rightRailX = balcX + balcW / 2 - postT / 2

			for _, px in ipairs({ leftRailX, rightRailX }) do
				makePart(
					model,
					"RailPost",
					V3(postT, railH, postT),
					floorCF * CF(px, railH / 2, frontRailZ),
					palette.TrimColor,
					Enum.Material.Metal,
					{ shadow = false }
				)
				makePart(
					model,
					"RailPost",
					V3(postT, railH, postT),
					floorCF * CF(px, railH / 2, backRailZ),
					palette.TrimColor,
					Enum.Material.Metal,
					{ shadow = false }
				)
			end
			for _, ry in ipairs({ railH - railT / 2, railH * 0.5 }) do
				makePart(
					model,
					"FrontRail",
					V3(balcW, railT, railT),
					floorCF * CF(balcX, ry, frontRailZ),
					palette.TrimColor,
					Enum.Material.Metal,
					{ shadow = false }
				)
				makePart(
					model,
					"SideRail",
					V3(railT, railT, balcD),
					floorCF * CF(leftRailX, ry, balcCenterZ),
					palette.TrimColor,
					Enum.Material.Metal,
					{ shadow = false }
				)
				makePart(
					model,
					"SideRail",
					V3(railT, railT, balcD),
					floorCF * CF(rightRailX, ry, balcCenterZ),
					palette.TrimColor,
					Enum.Material.Metal,
					{ shadow = false }
				)
			end
			local barCount = math.floor((balcW - 1.5) / 1.8)
			for b = 1, barCount do
				local t = b / (barCount + 1)
				local bx = leftRailX + (rightRailX - leftRailX) * t
				makePart(
					model,
					"Baluster",
					V3(0.14, railH - railT, 0.14),
					floorCF * CF(bx, (railH - railT) / 2, frontRailZ),
					palette.TrimColor,
					Enum.Material.Metal,
					{ collide = false, shadow = false }
				)
			end

			WarBuilder.buildSandbagCover(model, floorCF * CF(balcX + 2.4, 0, D / 2 + balcD - 1.1), 3, 2)
		end

		if f < floors and hasStairs then
			local stairModel = Instance.new("Model")
			stairModel.Name = "Stairs_F" .. f
			for i = 1, STEPS do
				local stepTopY = i * STEP_H
				local stepZ = stairStartZ - (i - 0.5) * STEP_D
				makePart(
					stairModel,
					"Step_" .. i,
					V3(STAIR_W, STEP_H, STEP_D + 0.04),
					floorCF * CF(stairCenterX, stepTopY - STEP_H / 2, stepZ),
					palette.AccentColor,
					Enum.Material.Concrete,
					{ shadow = false }
				)
			end
			local slopeLen = math.sqrt(STAIR_RUN ^ 2 + FH ^ 2)
			local slopePitch = math.atan2(FH, STAIR_RUN)
			makePart(
				stairModel,
				"Handrail",
				V3(0.22, 0.22, slopeLen),
				floorCF * CF(stairMinX + 0.15, FH * 0.5 + 3.0, 0) * ANG(slopePitch, 0, 0),
				palette.TrimColor,
				Enum.Material.Metal,
				{ shadow = false }
			)
			stairModel.Parent = model
		end

		local divX = -W * 0.18
		makePart(
			model,
			"InteriorWall",
			V3(0.7, CLEAR_H, D * 0.34),
			floorCF * CF(divX, CLEAR_H / 2, -D / 2 + WT + D * 0.17),
			varyColor(palette.InteriorFloorColor, rng, 0.04),
			Enum.Material.Concrete,
			{ shadow = false }
		)

		if withSupplies then
			local _, tableTopCF = WarBuilder.buildTable(
				model,
				floorCF * CF(-W * 0.34, 0, -D * 0.22) * ANG(0, RAD(if f % 2 == 0 then 90 else 0), 0),
				f > 1
			)
			WarBuilder.buildMedkit(model, tableTopCF * CF(0.9, 0, 0.2) * ANG(0, RAD(18), 0))
			WarBuilder.buildAmmoCrate(
				model,
				floorCF * CF(divX + 2.6, 0, -D * 0.3) * ANG(0, RAD(rng:NextNumber(-15, 15)), 0)
			)
			WarBuilder.buildBarrel(
				model,
				floorCF * CF(-W / 2 + WT + 2.2, 0, D / 2 - WT - 2.4),
				Color3.fromRGB(118, 50, 40)
			)
			if f == 1 then
				WarBuilder.buildBarrel(
					model,
					floorCF * CF(-W / 2 + WT + 4.8, 0, D / 2 - WT - 2.2),
					Color3.fromRGB(58, 72, 62)
				)
			end
			WarBuilder.buildSandbagCover(model, floorCF * CF(2.0, 0, -D / 2 + WT + 1.5), 3, 2)
			WarBuilder.buildRubbleCluster(model, floorCF * CF(-2.5, 0, 2.5), rng)
		end
	end

	local roofY = SLAB + floors * FH
	makePart(
		model,
		"RoofSlab",
		V3(W + 0.6, SLAB, D + 0.6),
		baseCF * CF(0, roofY - SLAB / 2, 0),
		palette.AccentColor,
		Enum.Material.Concrete
	)
	local parapetH = 2.6
	local pY = roofY + parapetH / 2
	makePart(
		model,
		"Parapet",
		V3(W + 0.6, parapetH, 0.8),
		baseCF * CF(0, pY, D / 2 - 0.1),
		palette.WallColor,
		palette.WallMaterial,
		{ shadow = false }
	)
	makePart(
		model,
		"Parapet",
		V3(W + 0.6, parapetH, 0.8),
		baseCF * CF(0, pY, -D / 2 + 0.1),
		palette.WallColor,
		palette.WallMaterial,
		{ shadow = false }
	)
	makePart(
		model,
		"Parapet",
		V3(0.8, parapetH, D - 1.0),
		baseCF * CF(-W / 2 + 0.1, pY, 0),
		palette.WallColor,
		palette.WallMaterial,
		{ shadow = false }
	)
	makePart(
		model,
		"Parapet",
		V3(0.8, parapetH, D - 1.0),
		baseCF * CF(W / 2 - 0.1, pY, 0),
		palette.WallColor,
		palette.WallMaterial,
		{ shadow = false }
	)
	makePart(
		model,
		"RoofHVAC",
		V3(6.2, 3.2, 4.4),
		baseCF * CF(-6, roofY + 1.6, -3),
		palette.TrimColor,
		Enum.Material.CorrodedMetal,
		{ shadow = false }
	)

	finalizeModel(model, groundSlab)
	return model
end

export type ContainerOptions = {
	Name: string?,
	CFrame: CFrame,
	Color: Color3?,
	DoorsOpen: boolean?,
	LeftDoorAngle: number?,
	RightDoorAngle: number?,
	RustIntensity: number?,
	WithInteriorLoot: boolean?,
	Seed: number?,
}

function WarBuilder.createShippingContainer(opts: ContainerOptions): Model
	local L, W, H = 24.0, 10.0, 10.0
	local T = 0.34
	local baseCF = opts.CFrame
	local baseCol = opts.Color or CONFIG.ContainerPalettes.VerdeOliva
	local rust = math.clamp(opts.RustIntensity or 0.55, 0, 1)
	local rng = Random.new(opts.Seed or math.random(1, 999999))

	local model = Instance.new("Model")
	model.Name = opts.Name or "ShippingContainer"

	local steelDark = Color3.fromRGB(46, 48, 48)
	local rustTint = Color3.fromRGB(98, 56, 40)

	local function panelStyle(isLowerOrRib: boolean): (Color3, Enum.Material)
		local roll = rng:NextNumber()
		local rusted = roll < rust * (if isLowerOrRib then 1.15 else 0.75)
		local mat = if rusted then Enum.Material.CorrodedMetal else Enum.Material.Metal
		local tintAmt = if rusted then rng:NextNumber(0.12, 0.34) else rng:NextNumber(0.0, 0.08)
		local col = varyColor(baseCol:Lerp(rustTint, tintAmt), rng, 0.04)
		return col, mat
	end

	local floorBase =
		makePart(model, "Chassis", V3(W, 0.48, L), baseCF * CF(0, 0.24, 0), steelDark, Enum.Material.CorrodedMetal)
	makePart(
		model,
		"WoodFloor",
		V3(W - 0.72, 0.08, L - 0.72),
		baseCF * CF(0, 0.52, 0),
		Color3.fromRGB(88, 70, 52),
		Enum.Material.WoodPlanks,
		{ shadow = false }
	)

	local roofCol, roofMat = panelStyle(true)
	makePart(model, "Roof", V3(W - 0.6, 0.36, L - 0.6), baseCF * CF(0, H - 0.18, 0), roofCol, roofMat)
	for rz = -L / 2 + 1.5, L / 2 - 1.5, 2.2 do
		local c, mt = panelStyle(true)
		makePart(
			model,
			"RoofRib",
			V3(W - 1.2, 0.1, 0.55),
			baseCF * CF(0, H + 0.05, rz),
			c,
			mt,
			{ collide = false, shadow = false }
		)
	end

	local postW = 0.62
	local wallH = H - 0.84
	local wallCenterY = 0.48 + wallH / 2
	for _, sx in ipairs({ -W / 2 + postW / 2, W / 2 - postW / 2 }) do
		for _, sz in ipairs({ -L / 2 + postW / 2, L / 2 - postW / 2 }) do
			makePart(
				model,
				"CornerPost",
				V3(postW, H, postW),
				baseCF * CF(sx, H / 2, sz),
				baseCol:Lerp(steelDark, 0.35),
				Enum.Material.CorrodedMetal
			)
			makePart(
				model,
				"ISOCorner",
				V3(postW + 0.06, 0.62, postW + 0.06),
				baseCF * CF(sx, 0.31, sz),
				steelDark,
				Enum.Material.Metal,
				{ collide = false, shadow = false }
			)
			makePart(
				model,
				"ISOCorner",
				V3(postW + 0.06, 0.62, postW + 0.06),
				baseCF * CF(sx, H - 0.31, sz),
				steelDark,
				Enum.Material.Metal,
				{ collide = false, shadow = false }
			)
		end
	end
	for _, sx in ipairs({ -W / 2 + 0.28, W / 2 - 0.28 }) do
		makePart(
			model,
			"TopRail",
			V3(0.56, 0.44, L - postW * 2),
			baseCF * CF(sx, H - 0.22, 0),
			baseCol:Lerp(steelDark, 0.25),
			Enum.Material.CorrodedMetal,
			{ shadow = false }
		)
	end

	local sideLen = L - postW * 2
	for _, signX in ipairs({ -1, 1 }) do
		local cSide, mSide = panelStyle(false)
		local wallX = signX * (W / 2 - T / 2)
		makePart(model, "SideWall", V3(T, wallH, sideLen), baseCF * CF(wallX, wallCenterY, 0), cSide, mSide)
		local ribX = signX * (W / 2 + 0.06)
		for rz = -sideLen / 2 + 1.0, sideLen / 2 - 1.0, 1.8 do
			local rc, rm = panelStyle(true)
			makePart(
				model,
				"SideRib",
				V3(0.12, wallH - 0.2, 0.56),
				baseCF * CF(ribX, wallCenterY, rz),
				rc,
				rm,
				{ collide = false, shadow = false }
			)
		end
	end

	local frontW = W - postW * 2
	local fc, fm = panelStyle(false)
	makePart(model, "FrontWall", V3(frontW, wallH, T), baseCF * CF(0, wallCenterY, -L / 2 + T / 2), fc, fm)
	for rx = -frontW / 2 + 0.9, frontW / 2 - 0.9, 1.6 do
		local rc, rm = panelStyle(true)
		makePart(
			model,
			"FrontRib",
			V3(0.55, wallH - 0.2, 0.12),
			baseCF * CF(rx, wallCenterY, -L / 2 - 0.06),
			rc,
			rm,
			{ collide = false, shadow = false }
		)
	end

	local doorOpenW = W - postW * 2
	local doorOpenH = wallH
	local leafGap = 0.06
	local leafW = (doorOpenW - leafGap * 3) / 2
	local leafH = doorOpenH - 0.08
	local leafT = 0.28
	local doorFaceZ = L / 2 - leafT / 2

	makePart(
		model,
		"RearHeader",
		V3(doorOpenW, 0.44, 0.56),
		baseCF * CF(0, H - 0.22, L / 2 - 0.28),
		baseCol:Lerp(steelDark, 0.25),
		Enum.Material.CorrodedMetal,
		{ shadow = false }
	)

	local isOpen = opts.DoorsOpen == true
	local leftDeg = if isOpen then math.clamp(opts.LeftDoorAngle or 115, 0, 145) else 0
	local rightDeg = if isOpen then math.clamp(opts.RightDoorAngle or 105, 0, 145) else 0

	local function buildDoorLeaf(sideSign: number, angleDeg: number, nameTag: string)
		local hingeX = sideSign * (doorOpenW / 2 - leafGap / 2)
		local hingeCF = baseCF * CF(hingeX, wallCenterY, doorFaceZ)

		for _, hy in ipairs({ -leafH * 0.36, 0, leafH * 0.36 }) do
			makePart(
				model,
				"Hinge_" .. nameTag,
				V3(0.38, 0.24, 0.24),
				hingeCF * CF(sideSign * 0.08, hy, 0.14) * ANG(0, 0, RAD(90)),
				steelDark,
				Enum.Material.Metal,
				{
					shape = Enum.PartType.Cylinder,
					collide = false,
					shadow = false,
				}
			)
		end

		local rotY = if sideSign < 0 then -RAD(angleDeg) else RAD(angleDeg)
		local pivotCF = hingeCF * ANG(0, rotY, 0)
		local leafCenterCF = pivotCF * CF(-sideSign * (leafW / 2), 0, 0)

		local dc, dm = panelStyle(true)
		makePart(model, "Door_" .. nameTag, V3(leafW, leafH, leafT), leafCenterCF, dc, dm)

		for _, ry in ipairs({ -leafH * 0.32, 0, leafH * 0.32 }) do
			makePart(
				model,
				"DoorRib_" .. nameTag,
				V3(leafW - 0.5, 0.48, 0.08),
				leafCenterCF * CF(0, ry, leafT / 2 + 0.04),
				dc:Lerp(steelDark, 0.15),
				dm,
				{ collide = false, shadow = false }
			)
		end

		local upright = ANG(0, 0, RAD(90))
		for _, bx in ipairs({ -leafW * 0.24, leafW * 0.24 }) do
			makePart(
				model,
				"LockBar_" .. nameTag,
				V3(leafH - 0.25, 0.14, 0.14),
				leafCenterCF * CF(bx, 0, leafT / 2 + 0.16) * upright,
				Color3.fromRGB(134, 136, 134),
				Enum.Material.Metal,
				{
					shape = Enum.PartType.Cylinder,
					collide = false,
					shadow = false,
				}
			)
			for _, by in ipairs({ -leafH * 0.42, leafH * 0.42 }) do
				makePart(
					model,
					"LockGuide",
					V3(0.32, 0.24, 0.22),
					leafCenterCF * CF(bx, by, leafT / 2 + 0.11),
					steelDark,
					Enum.Material.Metal,
					{ collide = false, shadow = false }
				)
			end
			makePart(
				model,
				"LockHandle",
				V3(0.75, 0.14, 0.1),
				leafCenterCF * CF(bx - sideSign * 0.32, -leafH * 0.16, leafT / 2 + 0.22),
				steelDark,
				Enum.Material.Metal,
				{ collide = false, shadow = false }
			)
		end
	end

	buildDoorLeaf(-1, leftDeg, "Left")
	buildDoorLeaf(1, rightDeg, "Right")

	if isOpen and opts.WithInteriorLoot then
		local innerFloorCF = baseCF * CF(0, 0.56, 0)
		WarBuilder.buildAmmoCrate(model, innerFloorCF * CF(-1.8, 0, -6.5) * ANG(0, RAD(12), 0))
		WarBuilder.buildBarrel(model, innerFloorCF * CF(2.4, 0, -8.2), Color3.fromRGB(64, 78, 56))
	end

	finalizeModel(model, floorBase)
	return model
end

return WarBuilder
