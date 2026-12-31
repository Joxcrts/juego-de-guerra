-- ICON: dibuja cada objeto en 3D dentro del inventario usando su propio modelo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Models = require(Shared.Models)
local Rig = require(Shared.Rig)
local Ui = require(script.Parent.Ui)

local Icon = {}
local FLAT = CFrame.Angles(0, math.rad(90), 0) -- armas de perfil
local THREE = CFrame.Angles(math.rad(14), math.rad(215), 0)
local cache: { [string]: ViewportFrame } = {}

-- Encuadra las piezas para que llenen el hueco. ratio = ancho / alto.
local function frame(view: any, parts: { BasePart }, turn: CFrame, ratio: number, zoom: number)
	local lo, hi = Vector3.one * 1e6, Vector3.one * -1e6
	local inv = turn:Inverse()
	for _, p in ipairs(parts) do
		local c = inv * p.CFrame
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				for z = -1, 1, 2 do
					local v = c * (p.Size * Vector3.new(x, y, z) * 0.5)
					lo = Vector3.new(math.min(lo.X, v.X), math.min(lo.Y, v.Y), math.min(lo.Z, v.Z))
					hi = Vector3.new(math.max(hi.X, v.X), math.max(hi.Y, v.Y), math.max(hi.Z, v.Z))
				end
			end
		end
	end
	local size, mid = hi - lo, (hi + lo) * 0.5
	local half = math.max(size.Y, size.X / ratio) / 2 * zoom
	local fov = 16
	local camera = Instance.new("Camera")
	camera.FieldOfView = fov
	camera.CFrame = turn * CFrame.new(mid + Vector3.new(0, 0, half / math.tan(math.rad(fov / 2)) + size.Z / 2))
	camera.Parent = view
	view.CurrentCamera = camera
end

local function blank(): any
	return Ui.new("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(150, 152, 156),
		LightColor = Color3.fromRGB(225, 222, 212),
		LightDirection = Vector3.new(-0.6, -1, -0.5),
	}, nil)
end

-- w, h: casillas que ocupa sin girar. mag: cargador puesto.
function Icon.item(id: string, w: number, h: number, mag: string?): ViewportFrame
	local key = `{id}/{mag or ""}/{w}/{h}`
	local made = cache[key]
	if not made then
		local view = blank()
		local parts = Models.partsWeapon(id, view)
		if parts then
			view.Ambient = Color3.fromRGB(178, 180, 184)
			view.LightColor = Color3.fromRGB(245, 240, 228)
		else
			parts = {}
			for _, p in ipairs(Models.Defs[id] or {}) do
				table.insert(parts, Models.part(p, view))
			end
			if mag and Models.Defs[mag] then
				for _, p in ipairs(Models.Defs[mag]) do
					local part = Models.part(p, view)
					part.CFrame = Rig.MagPlace[id] * part.CFrame
					table.insert(parts, part)
				end
			end
		end
		local side = Rig.MagPlace[id] ~= nil or string.sub(id, 1, 4) == "mag_"
		frame(view, parts, if side then FLAT else THREE, w / h, if side then 1.12 else 1.18)
		cache[key] = view
		made = view
	end
	return (made :: ViewportFrame):Clone()
end

-- Figura del jugador con lo que lleva puesto.
function Icon.figure(outfit: any, wear: { string }, weapon: string?, mag: string?, ratio: number): ViewportFrame
	local view = blank()
	local model = Rig.build(outfit)
	Rig.dress(model, wear)
	Rig.arm(model, weapon, mag)
	model.Parent = view
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(parts, d)
		end
	end
	frame(view, parts, CFrame.Angles(math.rad(-4), math.rad(200), 0), ratio, 1.04)
	return view
end

return Icon
