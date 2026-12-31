--!strict
-- MINIMAP: minimapa redondo que gira con la cámara. Muestra edificios, caminos y extracciones.
-- A propósito NO muestra enemigos ni otros jugadores (estilo Tarkov).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Ui = require(script.Parent.Ui)

local Minimap = {}

local RANGE = 120 -- studs desde el centro hasta el borde
local MAX_SHAPES = 420
local TOP = 72 -- debajo del reloj
local BUILDING, WALL = Color3.fromRGB(132, 134, 124), Color3.fromRGB(176, 174, 160)
local ROAD, TRAIL = Color3.fromRGB(62, 66, 66), Color3.fromRGB(94, 80, 60)
local SKIP = {
	BosqueRealista3D = true,
	VegetacionBaja_CS = true,
	VegetacionCamuflaje = true,
	Loot = true,
	Spawns = true,
	Extracts = true,
	Patrol = true,
}

type Shape = { frame: Frame, x: number, z: number, reach: number }

local holder: Frame
local rotor: Frame
local world: Frame
local north: TextLabel
local markers: { { gui: Frame, pos: Vector3 } } = {}
local shapes: { Shape } = {}
local size = 160
local wanted = true
local active = false
local scanToken = 0

-- Desplazamiento en el mundo -> posición en el minimapa (-1..1), con la vista siempre hacia arriba.
function Minimap.project(dx: number, dz: number, heading: number): (number, number)
	local c, s = math.cos(heading), math.sin(heading)
	return (dx * c + dz * s) / RANGE, (dz * c - dx * s) / RANGE
end

-- Decide si una pieza se dibuja: devuelve color, orden y forma, o nada.
local function classify(p: BasePart): (Color3?, number)
	local s = p.Size
	local wide, narrow = math.max(s.X, s.Z), math.min(s.X, s.Z)
	if p.Transparency > 0.9 or p.CFrame.UpVector.Y < 0.95 or wide > 1000 or narrow > 300 then
		return nil, 0
	end
	local name = string.lower(p.Name)
	if
		p.Material == Enum.Material.Asphalt
		or string.find(name, "carretera", 1, true)
		or string.find(name, "road", 1, true)
	then
		return if narrow >= 6 then ROAD else nil, 1
	elseif string.find(name, "camino", 1, true) or p.Material == Enum.Material.Mud then
		return if narrow >= 3 and wide >= 8 then TRAIL else nil, 2
	elseif p.Material == Enum.Material.Grass or p.Material == Enum.Material.LeafyGrass then
		return nil, 0
	elseif s.Y <= 3 and narrow >= 9 and narrow <= 120 and wide <= 160 then
		return BUILDING, 3
	elseif s.Y >= 5 and wide >= 8 and narrow <= 4 then
		return WALL, 4
	end
	return nil, 0
end

local function addShape(p: BasePart, color: Color3, order: number)
	local right = p.CFrame.RightVector
	local pos = p.Position
	local w, d = math.max(p.Size.X, 2.5), math.max(p.Size.Z, 2.5)
	local frame = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(pos.X / (RANGE * 2), pos.Z / (RANGE * 2)),
		Size = UDim2.fromScale(w / (RANGE * 2), d / (RANGE * 2)),
		Rotation = math.deg(math.atan2(right.Z, right.X)),
		BackgroundColor3 = color,
		ZIndex = order,
		Visible = false,
	}, world)
	table.insert(shapes, { frame = frame, x = pos.X, z = pos.Z, reach = math.sqrt(w * w + d * d) / 2 })
end

-- Devuelve su turno si terminó, o nil si otra lectura la reemplazó.
local function scan(mapName: string): number?
	scanToken += 1
	local token = scanToken
	for _, s in ipairs(shapes) do
		s.frame:Destroy()
	end
	table.clear(shapes)
	local found: { { part: BasePart, color: Color3, order: number, area: number } } = {}
	local seen: { [string]: boolean } = {}
	local visited = 0
	local function visit(inst: Instance)
		for _, child in ipairs(inst:GetChildren()) do
			visited += 1
			if visited % 600 == 0 then
				task.wait()
				if token ~= scanToken then
					return
				end
			end
			if not SKIP[child.Name] then
				if child:IsA("BasePart") then
					local color, order = classify(child)
					if color then
						-- Los pisos repetidos de un mismo edificio se dibujan una sola vez.
						local p, s = child.Position, child.Size
						local key = string.format("%d,%d,%d,%d,%d", p.X // 4, p.Z // 4, s.X // 4, s.Z // 4, order)
						if not seen[key] then
							seen[key] = true
							table.insert(found, { part = child, color = color, order = order, area = s.X * s.Z })
						end
					end
				end
				visit(child)
			end
		end
	end
	local maps = workspace:FindFirstChild("Maps")
	local map = maps and maps:FindFirstChild(mapName)
	if map then
		visit(map)
	end
	for _, name in ipairs({ "TacticalStructures", "MapExpansion" }) do
		local built = workspace:FindFirstChild(name)
		if built then
			visit(built)
		end
	end
	if token ~= scanToken then
		return nil
	end
	table.sort(found, function(a, b)
		return a.area > b.area
	end)
	for i = 1, math.min(#found, MAX_SHAPES) do
		addShape(found[i].part, found[i].color, found[i].order)
	end
	return token
end

local function resize()
	local camera = workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else 1080
	size = math.floor(math.clamp(height * 0.2, 96, 190))
	holder.Size = UDim2.fromOffset(size, size)
end

function Minimap.create(parent: Instance)
	holder = Ui.new("Frame", {
		Name = "Minimapa",
		Position = UDim2.fromOffset(24, TOP),
		BackgroundColor3 = Ui.Bg,
		BackgroundTransparency = 0.25,
	}, parent)
	Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, holder)
	Ui.stroke(holder, Ui.Accent, 2, 0.35)
	-- CanvasGroup recorta en círculo; ClipsDescendants solo recorta en rectángulo.
	local disc = Ui.new("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(38, 44, 34),
		GroupTransparency = 0.12,
	}, holder)
	Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
	rotor = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, disc)
	world = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, rotor)
	-- Anillo a media distancia, para calcular a ojo lo lejos que está algo.
	local ring = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
	}, disc)
	Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	Ui.stroke(ring, Ui.Text, 1, 0.82)
	-- El jugador: siempre en el centro y mirando hacia arriba.
	Ui.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(18, 18),
		Text = "▲",
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Ui.Accent,
		TextStrokeTransparency = 0.3,
		ZIndex = 5,
	}, holder)
	north = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(16, 16),
		Text = "N",
		TextSize = 13,
		Font = Enum.Font.GothamBlack,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0.2,
		ZIndex = 6,
	}, holder)
	resize()
end

function Minimap.start(mapName: string, extracts: { any })
	for _, m in ipairs(markers) do
		m.gui:Destroy()
	end
	table.clear(markers)
	for _, e in ipairs(extracts) do
		local dot = Ui.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(9, 9),
			Rotation = 45,
			BackgroundColor3 = Ui.Green,
			ZIndex = 5,
		}, holder)
		Ui.stroke(dot, Ui.Bg, 1.5)
		table.insert(markers, { gui = dot, pos = e.position })
	end
	active = true
	task.spawn(function()
		local token = scan(mapName)
		-- Con StreamingEnabled el mapa llega por partes: se vuelve a leer de vez en cuando.
		while token and workspace.StreamingEnabled do
			task.wait(20)
			if not active or token ~= scanToken then
				return
			end
			token = scan(mapName)
		end
	end)
end

function Minimap.stop()
	active = false
	scanToken += 1
end

function Minimap.toggle(): boolean
	wanted = not wanted
	holder.Visible = wanted
	return wanted
end

-- Espacio que ocupa a la izquierda, para que otras tarjetas no queden encima.
function Minimap.width(): number
	return if wanted then size + 12 else 0
end

local nextDraw, nextCull = 0, 0
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if not active or not wanted or now < nextDraw then
		return
	end
	nextDraw = now + 1 / 20
	local camera = workspace.CurrentCamera
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not camera or not (root and root:IsA("BasePart")) then
		return
	end
	local pos = root.Position
	if now >= nextCull then
		nextCull = now + 0.4
		resize()
		for _, s in ipairs(shapes) do
			local dx, dz = s.x - pos.X, s.z - pos.Z
			local reach = RANGE + s.reach + 12
			s.frame.Visible = dx * dx + dz * dz < reach * reach
		end
	end
	local look = camera.CFrame.LookVector
	local heading = math.atan2(look.X, -look.Z)
	rotor.Rotation = -math.deg(heading)
	world.Position = UDim2.fromScale(0.5 - pos.X / (RANGE * 2), 0.5 - pos.Z / (RANGE * 2))
	local nx, ny = Minimap.project(0, -RANGE, heading)
	north.Position = UDim2.fromScale(0.5 + nx * 0.5, 0.5 + ny * 0.5)
	for _, m in ipairs(markers) do
		local x, y = Minimap.project(m.pos.X - pos.X, m.pos.Z - pos.Z, heading)
		-- Las extracciones lejanas se quedan pegadas al borde, señalando la dirección.
		local far = math.max(1, math.sqrt(x * x + y * y) / 0.9)
		m.gui.Position = UDim2.fromScale(0.5 + x / far * 0.5, 0.5 + y / far * 0.5)
	end
end)

return Minimap
