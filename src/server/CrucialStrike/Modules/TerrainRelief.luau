--!strict
-- TERRAINRELIEF: lomas, hondonadas y cráteres suaves en campo abierto, hechos con Terrain (con pasto 3D nativo).
-- Se ejecuta A MANO en Studio (no en el servidor). Nunca sube el suelo junto a edificios, caminos, botín o spawns:
-- la altura crece poco a poco según la distancia al obstáculo más cercano.
-- Uso (barra de comandos):  require(game.ServerScriptService.CrucialStrike.Modules.TerrainRelief).buildAll()
-- Volver atrás:             require(game.ServerScriptService.CrucialStrike.Modules.TerrainRelief).restore()
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local ServerStorage = game:GetService("ServerStorage")
local FoliageBuilder = require(script.Parent.FoliageBuilder)

local TerrainRelief = {}

TerrainRelief.Config = {
	Seed = 4182,
	MaxHeight = 9, -- altura máxima de las lomas, en studs
	Cover = 0.7, -- capa mínima de pasto en campo abierto
	Margin = 6, -- studs intactos alrededor de cada obstáculo
	Ramp = 30, -- studs que tarda en llegar a la altura completa
	Craters = 16,
	GrassLength = 0.6, -- de 0.1 a 1
}

local CELL = 4 -- tamaño de un vóxel de Terrain
local HALF = 384 -- media anchura de la zona que se modifica
local MIN_Y, MAX_Y = -16, 48
local BACKUP_NAME = "RelieveOriginal"
local LIFT_ATTR = "RelieveDY"
local N = HALF * 2 / CELL

local GROUND: { [Enum.Material]: boolean } = {
	[Enum.Material.Grass] = true,
	[Enum.Material.LeafyGrass] = true,
	[Enum.Material.Ground] = true,
	[Enum.Material.Mud] = true,
}
local COLORS: { [Enum.Material]: Color3 } = {
	[Enum.Material.Grass] = Color3.fromRGB(84, 94, 58),
	[Enum.Material.LeafyGrass] = Color3.fromRGB(76, 84, 50),
	[Enum.Material.Ground] = Color3.fromRGB(94, 82, 62),
	[Enum.Material.Mud] = Color3.fromRGB(72, 62, 48),
}
local VEGETATION = { "BosqueRealista3D", "VegetacionBaja_CS" }
local KEEPOUTS = { Spawns = 14, Extracts = 18, Loot = 8, Patrol = 8 }

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Centro en studs de la columna i (1..N)
local function center(i: number): number
	return -HALF + (i - 0.5) * CELL
end

local function vegetationFolders(): { Instance }
	local out: { Instance } = {}
	local maps = workspace:FindFirstChild("Maps")
	if maps then
		for _, name in ipairs(VEGETATION) do
			local f = maps:FindFirstChild(name, true)
			if f then
				table.insert(out, f)
			end
		end
	end
	local expansion = workspace:FindFirstChild("MapExpansion")
	local camouflage = expansion and expansion:FindFirstChild("VegetacionCamuflaje")
	if camouflage then
		table.insert(out, camouflage)
	end
	return out
end

-- Plantas sueltas de una carpeta, aunque estén agrupadas en subcarpetas.
local function plantsIn(folder: Instance): { PVInstance }
	local out: { PVInstance } = {}
	for _, item in ipairs(folder:GetChildren()) do
		if item:IsA("PVInstance") then
			table.insert(out, item)
		elseif item:IsA("Folder") then
			for _, plant in ipairs(plantsIn(item)) do
				table.insert(out, plant)
			end
		end
	end
	return out
end

local function moveY(item: Instance, dy: number)
	if item:IsA("Model") then
		item:PivotTo(item:GetPivot() + Vector3.new(0, dy, 0))
	elseif item:IsA("BasePart") then
		item.CFrame += Vector3.new(0, dy, 0)
	end
end

-- Deja el terreno y la vegetación como estaban antes de la primera ejecución.
local function restoreOriginal(): boolean
	for _, folder in ipairs(vegetationFolders()) do
		for _, item in ipairs(plantsIn(folder)) do
			local dy = item:GetAttribute(LIFT_ATTR)
			if type(dy) == "number" then
				moveY(item, -dy)
				item:SetAttribute(LIFT_ATTR, nil)
			end
		end
	end
	local backup = ServerStorage:FindFirstChild(BACKUP_NAME)
	if not (backup and backup:IsA("TerrainRegion")) then
		return false
	end
	workspace.Terrain:PasteRegion(backup, Vector3int16.new(-HALF / CELL, MIN_Y / CELL, -HALF / CELL), true)
	for material in pairs(COLORS) do
		local color = backup:GetAttribute(material.Name)
		if typeof(color) == "Color3" then
			workspace.Terrain:SetMaterialColor(material, color)
		end
	end
	return true
end

local function saveOriginal()
	local region = Region3int16.new(
		Vector3int16.new(-HALF / CELL, MIN_Y / CELL, -HALF / CELL),
		Vector3int16.new(HALF / CELL - 1, MAX_Y / CELL - 1, HALF / CELL - 1)
	)
	local backup = workspace.Terrain:CopyRegion(region)
	backup.Name = BACKUP_NAME
	for material in pairs(COLORS) do
		backup:SetAttribute(material.Name, workspace.Terrain:GetMaterialColor(material))
	end
	backup.Parent = ServerStorage
end

-- Distancia aproximada (en studs) de cada celda al obstáculo más cercano. dist: 0 = obstáculo, math.huge = libre.
function TerrainRelief.distanceField(dist: { number }, n: number)
	local straight, diagonal = CELL, CELL * math.sqrt(2)
	local function relax(i: number, j: number, di: number, dj: number, cost: number)
		local a, b = i + di, j + dj
		if a >= 1 and a <= n and b >= 1 and b <= n then
			local k = (i - 1) * n + j
			dist[k] = math.min(dist[k], dist[(a - 1) * n + b] + cost)
		end
	end
	for i = 1, n do
		for j = 1, n do
			relax(i, j, -1, 0, straight)
			relax(i, j, 0, -1, straight)
			relax(i, j, -1, -1, diagonal)
			relax(i, j, -1, 1, diagonal)
		end
	end
	for i = n, 1, -1 do
		for j = n, 1, -1 do
			relax(i, j, 1, 0, straight)
			relax(i, j, 0, 1, straight)
			relax(i, j, 1, 1, diagonal)
			relax(i, j, 1, -1, diagonal)
		end
	end
end

-- Altura extra del suelo. Junto a un obstáculo es negativa: la capa queda escondida bajo el suelo actual.
function TerrainRelief.heightAt(x: number, z: number, dist: number): number
	local C = TerrainRelief.Config
	local edge = smooth((dist - C.Margin) / 8)
	local open = smooth((dist - C.Margin) / C.Ramp)
	local hills = math.max(0, 0.42 + math.noise(x / 92, z / 92, C.Seed) * 1.25)
	local folds = math.noise(x / 36, z / 36, C.Seed + 9) * 0.32
	local bumps = math.noise(x / 14, z / 14, C.Seed + 21) * 0.09
	local h = math.max(0, hills + folds + bumps) * C.MaxHeight * open
	return -1.2 * (1 - edge) + C.Cover * edge + math.min(h, C.MaxHeight)
end

-- Cráter: borde levantado y centro que baja hasta la capa mínima.
function TerrainRelief.craterHeight(h: number, d: number, radius: number): number
	local t = d / radius
	if t >= 1.7 then
		return h
	end
	local bowl = if t < 1 then smooth(t) else 1
	local rim = math.max(0, 1 - math.abs(t - 1) / 0.7)
	return TerrainRelief.Config.Cover + (h - TerrainRelief.Config.Cover) * bowl + rim * 1.9
end

local function materialFor(x: number, z: number, scorched: boolean): Enum.Material
	if scorched then
		return Enum.Material.Mud
	end
	local n = math.noise(x / 24, z / 24, TerrainRelief.Config.Seed + 50)
	if n > 0.36 then
		return Enum.Material.Ground
	elseif n < -0.38 then
		return Enum.Material.LeafyGrass
	end
	return Enum.Material.Grass
end

local function build(): { cells: number, craters: number, lifted: number }
	local C = TerrainRelief.Config
	local terrain = workspace.Terrain
	local map = workspace:FindFirstChild("Maps") and workspace.Maps:FindFirstChild("Polígono Norte")
	assert(map, "No encuentro Workspace.Maps['Polígono Norte']")

	if not restoreOriginal() then
		saveOriginal()
	end
	task.wait()

	-- La vegetación no bloquea: después se sube junto con el suelo.
	local vegetation = vegetationFolders()
	local ignore: { Instance } = table.clone(vegetation)
	for _, name in ipairs({ "Foliage", "Bots", "Bags" }) do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(ignore, f)
		end
	end
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.FilterDescendantsInstances = ignore
	rays.RespectCanCollide = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	local ignoreParts = table.clone(ignore)
	table.insert(ignoreParts, terrain)
	overlap.FilterDescendantsInstances = ignoreParts
	overlap.RespectCanCollide = true
	overlap.MaxParts = 1

	local region = Region3.new(Vector3.new(-HALF, MIN_Y, -HALF), Vector3.new(HALF, MAX_Y, HALF))
	local materials, occupancy = terrain:ReadVoxels(region, CELL)
	local layers = (MAX_Y - MIN_Y) / CELL
	-- Construcciones hechas aparte: el relieve las rodea aunque su suelo sea de pasto.
	local built: { Instance } = {}
	for _, name in ipairs({ "TacticalStructures", "MapExpansion", "ReliefPatches" }) do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(built, f)
		end
	end
	local function isBuilt(inst: Instance): boolean
		for _, f in ipairs(built) do
			if inst:IsDescendantOf(f) then
				return true
			end
		end
		return false
	end

	-- 1) Suelo actual y obstáculos
	local ground: { number } = table.create(N * N, 0)
	local dist: { number } = table.create(N * N, 0)
	for i = 1, N do
		for j = 1, N do
			local x, z = center(i), center(j)
			local hit = workspace:Raycast(Vector3.new(x, 150, z), Vector3.new(0, -200, 0), rays)
			local free = hit ~= nil
				and GROUND[hit.Material] == true
				and hit.Normal.Y > 0.7
				and hit.Position.Y > MIN_Y + 8
				and hit.Position.Y < MAX_Y - C.MaxHeight - 8
				and not isBuilt(hit.Instance)
			if free and hit then
				local y = hit.Position.Y
				ground[(i - 1) * N + j] = y
				free = #workspace:GetPartBoundsInBox(
						CFrame.new(x, y + 3.75, z),
						Vector3.new(CELL, 5.5, CELL),
						overlap
					) == 0
			end
			if free then
				for k = 1, layers do
					if materials[i][k][j] == Enum.Material.Water then
						free = false
						break
					end
				end
			end
			dist[(i - 1) * N + j] = if free then math.huge else 0
		end
		if i % 8 == 0 then
			task.wait()
		end
	end

	local function keepout(pos: Vector3, radius: number)
		local reach = math.ceil(radius / CELL)
		local ci, cj = math.floor((pos.X + HALF) / CELL) + 1, math.floor((pos.Z + HALF) / CELL) + 1
		for i = math.max(1, ci - reach), math.min(N, ci + reach) do
			for j = math.max(1, cj - reach), math.min(N, cj + reach) do
				if (center(i) - pos.X) ^ 2 + (center(j) - pos.Z) ^ 2 <= radius * radius then
					dist[(i - 1) * N + j] = 0
				end
			end
		end
	end
	for name, radius in pairs(KEEPOUTS) do
		local folder = map:FindFirstChild(name)
		for _, item in ipairs(if folder then folder:GetChildren() else {}) do
			if item:IsA("PVInstance") then
				keepout(item:GetPivot().Position, radius)
			end
		end
	end
	local menuCamera = workspace:FindFirstChild("MenuCamera")
	if menuCamera and menuCamera:IsA("BasePart") then
		keepout(menuCamera.Position, 20)
	end
	TerrainRelief.distanceField(dist, N)

	-- 2) Cráteres en campo abierto
	local rng = Random.new(C.Seed)
	local craters: { { x: number, z: number, r: number } } = {}
	for _ = 1, 600 do
		if #craters >= C.Craters then
			break
		end
		local i, j = rng:NextInteger(1, N), rng:NextInteger(1, N)
		local r = rng:NextNumber(7, 12)
		local x, z = center(i), center(j)
		local ok = dist[(i - 1) * N + j] > C.Margin + 8 + r * 1.7
		for _, c in ipairs(craters) do
			ok = ok and (c.x - x) ^ 2 + (c.z - z) ^ 2 > 55 ^ 2
		end
		if ok then
			table.insert(craters, { x = x, z = z, r = r })
		end
	end

	-- 3) Escribir los vóxeles
	local cells = 0
	for i = 1, N do
		for j = 1, N do
			local d = dist[(i - 1) * N + j]
			if d > 0 and d < math.huge then
				local x, z = center(i), center(j)
				local h = TerrainRelief.heightAt(x, z, d)
				local scorched = false
				for _, c in ipairs(craters) do
					local cd = math.sqrt((c.x - x) ^ 2 + (c.z - z) ^ 2)
					h = TerrainRelief.craterHeight(h, cd, c.r)
					scorched = scorched or cd < c.r * 0.8
				end
				local base = ground[(i - 1) * N + j]
				local surface = base + h
				local material = materialFor(x, z, scorched)
				for k = 1, layers do
					local bottom = MIN_Y + (k - 1) * CELL
					if bottom + CELL > base - CELL and bottom < surface then
						local fill = math.clamp((surface - bottom) / CELL, 0, 1)
						if fill >= occupancy[i][k][j] then
							occupancy[i][k][j] = fill
							materials[i][k][j] = material
						end
					end
				end
				cells += 1
			end
		end
	end
	terrain:WriteVoxels(region, CELL, materials, occupancy)
	for material, color in pairs(COLORS) do
		terrain:SetMaterialColor(material, color)
	end
	pcall(function()
		(terrain :: any).Decoration = true
		(terrain :: any).GrassLength = C.GrassLength
	end)
	task.wait()

	-- 4) Subir árboles y plantas que ya estaban en el mapa
	local lifted = 0
	for _, folder in ipairs(vegetation) do
		for _, item in ipairs(plantsIn(folder)) do
			local pos = item:GetPivot().Position
			local i, j = math.floor((pos.X + HALF) / CELL) + 1, math.floor((pos.Z + HALF) / CELL) + 1
			if i >= 1 and i <= N and j >= 1 and j <= N and dist[(i - 1) * N + j] > 0 then
				local hit = workspace:Raycast(Vector3.new(pos.X, 150, pos.Z), Vector3.new(0, -200, 0), rays)
				local dy = if hit then hit.Position.Y - ground[(i - 1) * N + j] else 0
				if dy > 0.05 and dy < C.MaxHeight + 5 then
					moveY(item, dy)
					item:SetAttribute(LIFT_ATTR, dy)
					lifted += 1
				end
			end
		end
	end
	return { cells = cells, craters = #craters, lifted = lifted }
end

-- Agrupa todo en un solo paso de "Deshacer" de Studio.
local function recorded(name: string, fn: () -> ())
	local id = ChangeHistoryService:TryBeginRecording(name)
	local ok, err = pcall(fn)
	if id then
		ChangeHistoryService:FinishRecording(
			id,
			if ok then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel
		)
	end
	if not ok then
		error(err, 0)
	end
end

function TerrainRelief.buildAll()
	recorded("Relieve de Golpe Crucial", function()
		local r = build()
		local f = FoliageBuilder.buildAll()
		print(
			string.format(
				"[TerrainRelief] %d celdas, %d cráteres, %d plantas subidas. Vegetación: %d arbustos, %d piezas",
				r.cells,
				r.craters,
				r.lifted,
				f.bushes,
				f.parts
			)
		)
	end)
end

function TerrainRelief.restore()
	recorded("Quitar relieve de Golpe Crucial", function()
		if not restoreOriginal() then
			warn("[TerrainRelief] No hay copia del terreno original: no se cambió el terreno")
			return
		end
		task.wait()
		FoliageBuilder.buildAll()
		print("[TerrainRelief] Terreno original recuperado")
	end)
end

return TerrainRelief
