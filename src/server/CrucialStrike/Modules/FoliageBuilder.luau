--!strict
-- FOLIAGEBUILDER: generador modular de vegetación táctica densa y ruptura de terreno plano en Workspace/Foliage.
-- Evita estrictamente edificios, interiores, carreteras, estructuras tácticas y zonas de spawn mediante Raycast + OverlapParams.
local FoliageBuilder = {}

local BUSH_COLORS = {
	Color3.fromRGB(64, 78, 44),
	Color3.fromRGB(54, 68, 38),
	Color3.fromRGB(78, 84, 48),
	Color3.fromRGB(88, 86, 52),
	Color3.fromRGB(48, 62, 36),
}

local BUSHES = 145 -- cantidad de arbustos; bájala si el juego va lento en celulares

local ROCK_COLORS = {
	Color3.fromRGB(98, 98, 92),
	Color3.fromRGB(84, 86, 80),
	Color3.fromRGB(112, 108, 98),
}

local LOG_COLORS = {
	Color3.fromRGB(82, 66, 48),
	Color3.fromRGB(70, 56, 42),
	Color3.fromRGB(92, 74, 54),
}

local ALLOWED_GROUND: { [Enum.Material]: boolean } = {
	[Enum.Material.Grass] = true,
	[Enum.Material.LeafyGrass] = true,
	[Enum.Material.Ground] = true,
}

local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	shape: Enum.PartType,
	collide: boolean
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.Anchored = true
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function findTreeTemplates(): { Model }
	local out: { Model } = {}
	local maps = workspace:FindFirstChild("Maps")
	if not maps then
		return out
	end
	local forest = maps:FindFirstChild("BosqueRealista3D", true)
	if not forest then
		return out
	end
	local seen: { [string]: boolean } = {}
	for _, child in ipairs(forest:GetChildren()) do
		if child:IsA("Model") and not seen[child.Name] and #child:GetDescendants() <= 10 then
			seen[child.Name] = true
			table.insert(out, child)
		end
	end
	return out
end

local function collectKeepoutPoints(): { { x: number, z: number, r: number } }
	local pts: { { x: number, z: number, r: number } } = {}
	local map = workspace:FindFirstChild("Maps") and workspace.Maps:FindFirstChild("Polígono Norte")
	if not map then
		return pts
	end
	local function addFolder(folderName: string, radius: number)
		local folder = map:FindFirstChild(folderName)
		if not folder then
			return
		end
		for _, item in ipairs(folder:GetChildren()) do
			local pos = if item:IsA("BasePart")
				then item.Position
				elseif item:IsA("Model") then item:GetPivot().Position
				else nil
			if pos then
				table.insert(pts, { x = pos.X, z = pos.Z, r = radius })
			end
		end
	end
	addFolder("Spawns", 16)
	addFolder("Extracts", 18)
	addFolder("Loot", 8)
	return pts
end

-- Comprueba por Raycast + caja de solape que el punto sea pasto abierto libre de edificios, carreteras y spawns
local function probeOpenGrass(
	x: number,
	z: number,
	clearance: number,
	rayParams: RaycastParams,
	overlapParams: OverlapParams,
	keepouts: { { x: number, z: number, r: number } },
	placed: { { x: number, z: number, r: number } }
): number?
	-- Evitar carreteras principales (eje X y eje Z cercanos a 0)
	if math.abs(x) < 19 or math.abs(z) < 19 then
		return nil
	end
	for _, k in ipairs(keepouts) do
		local dx, dz = x - k.x, z - k.z
		if dx * dx + dz * dz < (k.r + clearance) * (k.r + clearance) then
			return nil
		end
	end
	for _, p in ipairs(placed) do
		local dx, dz = x - p.x, z - p.z
		if dx * dx + dz * dz < (p.r + clearance) * (p.r + clearance) then
			return nil
		end
	end

	local hit = workspace:Raycast(Vector3.new(x, 90, z), Vector3.new(0, -130, 0), rayParams)
	if not hit then
		return nil
	end
	if not ALLOWED_GROUND[hit.Material] then
		return nil
	end
	if hit.Normal.Y < 0.78 or hit.Position.Y > 22 or hit.Position.Y < -2 then
		return nil
	end
	local hitName = string.lower(hit.Instance.Name)
	if
		string.find(hitName, "techo", 1, true)
		or string.find(hitName, "roof", 1, true)
		or string.find(hitName, "road", 1, true)
		or string.find(hitName, "carretera", 1, true)
		or string.find(hitName, "piso", 1, true)
	then
		return nil
	end

	-- Comprobar que no haya paredes, vehículos ni estructuras tácticas sobre el punto
	local boxCF = CFrame.new(x, hit.Position.Y + 6.5, z)
	local boxSz = Vector3.new(clearance * 2, 11.5, clearance * 2)
	local hits = workspace:GetPartBoundsInBox(boxCF, boxSz, overlapParams)
	for _, h in ipairs(hits) do
		if not h:IsA("Terrain") and h.Name ~= "SueloBase" and h.Name ~= "Baseplate" and h.Size.Y > 0.45 then
			return nil
		end
	end
	return hit.Position.Y
end

-- Plantas 3D opcionales: si existe ServerStorage/PlantasModelo, sus modelos reemplazan a los arbustos hechos con piezas.
local function findBushTemplates(): { Model }
	local out: { Model } = {}
	local folder = game:GetService("ServerStorage"):FindFirstChild("PlantasModelo")
	for _, child in ipairs(if folder then folder:GetChildren() else {}) do
		if child:IsA("Model") and child:FindFirstChildWhichIsA("BasePart", true) then
			table.insert(out, child)
		end
	end
	return out
end

local function buildModelBush(parent: Instance, x: number, y: number, z: number, rng: Random, template: Model): Model
	local m = template:Clone()
	m.Name = "ArbustoTactico"
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then
			d:Destroy() -- los modelos gratis pueden traer scripts maliciosos
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
	m:ScaleTo(m:GetScale() * rng:NextNumber(3, 4.6) / math.max(0.1, m:GetExtentsSize().Y))
	local box, size = m:GetBoundingBox()
	local feet = m:GetPivot().Position.Y - (box.Position.Y - size.Y / 2)
	m:PivotTo(CFrame.new(x, y + feet - 0.15, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	m.Parent = parent
	return m
end

-- Arbusto táctico denso (CanCollide = false para esconderse agachado o acostado): masas de follaje, ramas con hojas y pasto alto.
local function buildTacticalBush(
	parent: Instance,
	x: number,
	y: number,
	z: number,
	rng: Random,
	templates: { Model }
): Model
	if #templates > 0 then
		return buildModelBush(parent, x, y, z, rng, templates[rng:NextInteger(1, #templates)])
	end
	local m = Instance.new("Model")
	m.Name = "ArbustoTactico"
	local base = BUSH_COLORS[rng:NextInteger(1, #BUSH_COLORS)]
	local yaw = rng:NextNumber(0, math.pi * 2)
	local scale = rng:NextNumber(0.85, 1.38)
	local function tone(): Color3
		return base:Lerp(BUSH_COLORS[rng:NextInteger(1, #BUSH_COLORS)], rng:NextNumber(0.1, 0.7))
	end

	-- Masa central y 3 lóbulos. Una pieza Ball siempre es una esfera, así que cada una usa un solo diámetro.
	for i = 0, 3 do
		local diameter = (if i == 0 then rng:NextNumber(3.4, 4.2) else rng:NextNumber(2.2, 3.2)) * scale
		local ang = yaw + i * 2.1 + rng:NextNumber(-0.4, 0.4)
		local out = if i == 0 then 0 else rng:NextNumber(1.4, 2.3) * scale
		local ball = makePart(
			m,
			if i == 0 then "FollajeCentro" else "FollajeLobo_" .. i,
			Vector3.one * diameter,
			CFrame.new(x + math.cos(ang) * out, y + diameter * 0.3, z + math.sin(ang) * out)
				* CFrame.Angles(rng:NextNumber(-3, 3), ang, 0),
			tone(),
			if i % 2 == 0 then Enum.Material.LeafyGrass else Enum.Material.Grass,
			Enum.PartType.Ball,
			false
		)
		if i == 0 then
			m.PrimaryPart = ball
		end
	end

	-- Hojas anchas que salen del centro y rompen la silueta redonda
	for i = 1, 7 do
		local ang = yaw + i * (math.pi * 2 / 7) + rng:NextNumber(-0.3, 0.3)
		local length = rng:NextNumber(2.2, 3.6) * scale
		makePart(
			m,
			"Hojas",
			Vector3.new(rng:NextNumber(0.9, 1.5) * scale, length, 0.12),
			CFrame.new(x, y + rng:NextNumber(0.6, 1.3) * scale, z)
				* CFrame.Angles(0, -ang, -rng:NextNumber(0.35, 1.05))
				* CFrame.new(0, length * 0.62, 0)
				* CFrame.Angles(0, rng:NextNumber(-0.9, 0.9), 0),
			tone(),
			Enum.Material.LeafyGrass,
			Enum.PartType.Block,
			false
		)
	end

	-- Pasto alto alrededor de la base
	for _ = 1, 5 do
		local ang = rng:NextNumber(0, math.pi * 2)
		local out = rng:NextNumber(2.2, 3.6) * scale
		local height = rng:NextNumber(1.4, 2.7)
		makePart(
			m,
			"PastoAlto",
			Vector3.new(0.3, height, 0.08),
			CFrame.new(x + math.cos(ang) * out, y + height * 0.42, z + math.sin(ang) * out)
				* CFrame.Angles(rng:NextNumber(-0.3, 0.3), ang, rng:NextNumber(-0.3, 0.3)),
			tone(),
			Enum.Material.Grass,
			Enum.PartType.Block,
			false
		)
	end

	m.Parent = parent
	return m
end

-- Tronco caído desgastado (cobertura baja para postura acostada/agachada)
local function buildFallenLog(parent: Instance, x: number, y: number, z: number, rng: Random): Model
	local m = Instance.new("Model")
	m.Name = "TroncoCaido"
	local len = rng:NextNumber(8.5, 14.5)
	local diam = rng:NextNumber(1.7, 2.35)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local col = LOG_COLORS[rng:NextInteger(1, #LOG_COLORS)]
	local cf = CFrame.new(x, y + diam * 0.36, z) * CFrame.Angles(0, yaw, rng:NextNumber(-0.04, 0.04))

	local trunk =
		makePart(m, "Tronco", Vector3.new(len, diam, diam), cf, col, Enum.Material.Wood, Enum.PartType.Cylinder, true)
	m.PrimaryPart = trunk

	-- Parche de musgo/maleza apoyado en un extremo del tronco
	makePart(
		m,
		"MalezaTronco",
		Vector3.new(3.2, 2.0, 2.8),
		cf * CFrame.new(len * 0.32, 0.25, diam * 0.45),
		BUSH_COLORS[rng:NextInteger(1, #BUSH_COLORS)],
		Enum.Material.Grass,
		Enum.PartType.Ball,
		false
	)

	m.Parent = parent
	return m
end

-- Grupo de rocas medias (cobertura sólida natural en campo abierto)
local function buildRockCluster(parent: Instance, x: number, y: number, z: number, rng: Random): Model
	local m = Instance.new("Model")
	m.Name = "RocaMedia"
	local col = ROCK_COLORS[rng:NextInteger(1, #ROCK_COLORS)]
	local yaw = rng:NextNumber(0, math.pi * 2)
	local w = rng:NextNumber(4.4, 6.8)
	local h = rng:NextNumber(2.8, 4.2)
	local d = rng:NextNumber(3.8, 5.8)

	local main = makePart(
		m,
		"RocaPrincipal",
		Vector3.new(w, h, d),
		CFrame.new(x, y + h * 0.34, z) * CFrame.Angles(rng:NextNumber(-0.18, 0.18), yaw, rng:NextNumber(-0.18, 0.18)),
		col,
		Enum.Material.Rock,
		Enum.PartType.Ball,
		true
	)
	m.PrimaryPart = main

	local sw = w * rng:NextNumber(0.5, 0.7)
	local sh = h * rng:NextNumber(0.55, 0.75)
	makePart(
		m,
		"RocaSecundaria",
		Vector3.new(sw, sh, sw * 0.9),
		CFrame.new(x + math.cos(yaw) * (w * 0.38), y + sh * 0.32, z + math.sin(yaw) * (w * 0.38))
			* CFrame.Angles(rng:NextNumber(-0.22, 0.22), yaw + 1.1, rng:NextNumber(-0.2, 0.2)),
		ROCK_COLORS[rng:NextInteger(1, #ROCK_COLORS)],
		Enum.Material.Slate,
		Enum.PartType.Ball,
		true
	)

	m.Parent = parent
	return m
end

-- Árbol perimetral (clona plantilla 3D ligera de BosqueRealista3D si existe, o genera conífera ligera)
local function buildPerimeterTree(
	parent: Instance,
	x: number,
	y: number,
	z: number,
	rng: Random,
	templates: { Model }
): Model
	if #templates > 0 then
		local tmpl = templates[rng:NextInteger(1, #templates)]
		local clone = tmpl:Clone()
		clone.Name = "ArbolPerimetro"
		local scale = rng:NextNumber(0.82, 1.16)
		pcall(function()
			clone:ScaleTo(scale)
		end)
		local yaw = rng:NextNumber(0, math.pi * 2)
		local cf, sz = clone:GetBoundingBox()
		local pivotOffsetY = clone:GetPivot().Position.Y - (cf.Position.Y - sz.Y * 0.5)
		clone:PivotTo(CFrame.new(x, y + pivotOffsetY - 0.3, z) * CFrame.Angles(0, yaw, 0))
		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CastShadow = false
				d.CanTouch = false
				if d.Size.X > 3 or d.Size.Z > 3 then
					d.CanCollide = false
					d.CanQuery = false
				end
			end
		end
		clone.Parent = parent
		return clone
	end

	-- Fallback ligero de 3 piezas si no hubiera plantilla
	local m = Instance.new("Model")
	m.Name = "ArbolPerimetro"
	local h = rng:NextNumber(16, 23)
	local trunk = makePart(
		m,
		"Tronco",
		Vector3.new(h * 0.6, 1.6, 1.6),
		CFrame.new(x, y + h * 0.3, z) * CFrame.Angles(0, 0, math.rad(90)),
		LOG_COLORS[1],
		Enum.Material.Wood,
		Enum.PartType.Cylinder,
		true
	)
	m.PrimaryPart = trunk
	makePart(
		m,
		"CopaInf",
		Vector3.new(10, 10, 10),
		CFrame.new(x, y + h * 0.55, z),
		BUSH_COLORS[2],
		Enum.Material.Grass,
		Enum.PartType.Ball,
		false
	)
	makePart(
		m,
		"CopaSup",
		Vector3.new(7, 8, 7),
		CFrame.new(x, y + h * 0.82, z),
		BUSH_COLORS[1],
		Enum.Material.LeafyGrass,
		Enum.PartType.Ball,
		false
	)
	m.Parent = parent
	return m
end

-- Punto de entrada principal: configura Terrain.Decoration y puebla Workspace/Foliage
function FoliageBuilder.buildAll(): { bushes: number, trees: number, logs: number, rocks: number, parts: number }
	-- 1) Activar pasto 3D nativo en Terrain y suavizar oleaje de agua
	pcall(function()
		(workspace.Terrain :: any).Decoration = true
		workspace.Terrain.WaterWaveSize = 0.12
	end)

	local old = workspace:FindFirstChild("Foliage")
	if old then
		old:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "Foliage"
	local bushFolder = Instance.new("Folder")
	bushFolder.Name = "ArbustosTacticos"
	bushFolder.Parent = root
	local treeFolder = Instance.new("Folder")
	treeFolder.Name = "ArbolesPerimetro"
	treeFolder.Parent = root
	local propFolder = Instance.new("Folder")
	propFolder.Name = "TroncosYRocas"
	propFolder.Parent = root

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Include
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Include
	local filterList: { Instance } = { workspace.Terrain }
	local maps = workspace:FindFirstChild("Maps")
	if maps then
		table.insert(filterList, maps)
	end
	for _, name in ipairs({ "TacticalStructures", "MapExpansion", "ReliefPatches" }) do
		local built = workspace:FindFirstChild(name)
		if built then
			table.insert(filterList, built)
		end
	end
	rayParams.FilterDescendantsInstances = filterList
	overlapParams.FilterDescendantsInstances = filterList

	local keepouts = collectKeepoutPoints()
	local placed: { { x: number, z: number, r: number } } = {}
	local templates = findTreeTemplates()
	local bushTemplates = findBushTemplates()
	local rng = Random.new(20260418)

	local stats = { bushes = 0, trees = 0, logs = 0, rocks = 0, parts = 0 }

	-- 2) Parches orgánicos de arbustos tácticos en zonas abiertas de pasto (agrupados de 2-3 para cobertura real)
	local bushAttempts = 0
	while stats.bushes < BUSHES and bushAttempts < 1200 do
		bushAttempts += 1
		local cx = rng:NextNumber(-365, 365)
		local cz = rng:NextNumber(-365, 365)
		local gy = probeOpenGrass(cx, cz, 5.2, rayParams, overlapParams, keepouts, placed)
		if gy then
			buildTacticalBush(bushFolder, cx, gy, cz, rng, bushTemplates)
			table.insert(placed, { x = cx, z = cz, r = 4.6 })
			stats.bushes += 1

			-- 1 o 2 arbustos satélites cercanos formando un seto natural para esconderse agachado/acostado
			local clusterExtra = rng:NextInteger(1, 2)
			for _ = 1, clusterExtra do
				if stats.bushes >= BUSHES then
					break
				end
				local ang = rng:NextNumber(0, math.pi * 2)
				local dist = rng:NextNumber(5.2, 8.8)
				local sx, sz = cx + math.cos(ang) * dist, cz + math.sin(ang) * dist
				local sgy = probeOpenGrass(sx, sz, 3.8, rayParams, overlapParams, keepouts, placed)
				if sgy then
					buildTacticalBush(bushFolder, sx, sgy, sz, rng, bushTemplates)
					table.insert(placed, { x = sx, z = sz, r = 3.8 })
					stats.bushes += 1
				end
			end
		end
	end

	-- 3) Grupos de árboles adicionales cerca del perímetro y esquinas abiertas
	local treeAttempts = 0
	while stats.trees < 28 and treeAttempts < 500 do
		treeAttempts += 1
		local tx = rng:NextNumber(-385, 385)
		local tz = rng:NextNumber(-385, 385)
		-- Priorizar franja perimetral y esquinas abiertas (> 220 studs del centro)
		if math.max(math.abs(tx), math.abs(tz)) >= 215 then
			local gy = probeOpenGrass(tx, tz, 9.5, rayParams, overlapParams, keepouts, placed)
			if gy then
				buildPerimeterTree(treeFolder, tx, gy, tz, rng, templates)
				table.insert(placed, { x = tx, z = tz, r = 9.0 })
				stats.trees += 1
			end
		end
	end

	-- 4) Troncos caídos y rocas medias repartidos en praderas abiertas y bordes
	local propAttempts = 0
	while (stats.logs < 18 or stats.rocks < 20) and propAttempts < 700 do
		propAttempts += 1
		local px = rng:NextNumber(-360, 360)
		local pz = rng:NextNumber(-360, 360)
		local gy = probeOpenGrass(px, pz, 7.2, rayParams, overlapParams, keepouts, placed)
		if gy then
			if stats.logs < 18 and (stats.rocks >= 20 or rng:NextNumber() < 0.48) then
				buildFallenLog(propFolder, px, gy, pz, rng)
				table.insert(placed, { x = px, z = pz, r = 7.0 })
				stats.logs += 1
			elseif stats.rocks < 20 then
				buildRockCluster(propFolder, px, gy, pz, rng)
				table.insert(placed, { x = px, z = pz, r = 6.5 })
				stats.rocks += 1
			end
		end
	end

	root.Parent = workspace
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then
			stats.parts += 1
		end
	end
	return stats
end

return FoliageBuilder
