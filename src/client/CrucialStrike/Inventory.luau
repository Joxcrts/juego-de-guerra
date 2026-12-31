-- INVENTORY: equipo por ranuras, casillas, silueta de salud y botín, con arrastrar y soltar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Body = require(Shared.Body)
local Items = require(Shared.Items)
local Models = require(Shared.Models)
local Icon = require(script.Parent.Icon)
local Ui = require(script.Parent.Ui)

local Action = Shared:WaitForChild("Remotes").Action
local Inventory = {}
Inventory.visible = false
Inventory.inRaid = false
Inventory.onNotice = function(_: string) end

local CELL = 42
local W, H = 1300, 700 -- tamaño de diseño; se escala a la ventana
local rgb = Color3.fromRGB
local BACK: { [string]: Color3 } = {
	weapon = rgb(38, 42, 46),
	mag = rgb(40, 44, 44),
	ammo = rgb(58, 54, 34),
	gear = rgb(44, 48, 38),
	med = rgb(66, 36, 34),
	food = rgb(38, 54, 58),
	junk = rgb(48, 46, 42),
}
local RARE = rgb(74, 52, 92)
local DARK, GRID = rgb(17, 18, 18), rgb(40, 42, 41)
local GOOD, BAD = rgb(110, 160, 90), rgb(190, 58, 46)
local TIER = { "I", "II", "III", "IV", "V", "VI" }

-- Teclas rápidas: tecla => id del objeto. Se cambian pasando el ratón por encima y pulsando 4-9.
Inventory.keys = { "botiquin", "torniquete", "venda", "analgesico", "ferula", "agua" } :: { string }
local KEYS = {
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
	Enum.KeyCode.Seven,
	Enum.KeyCode.Eight,
	Enum.KeyCode.Nine,
}

local data: any = nil
local vitals: any = nil
local tab = "equipo"

---------------------------------------------------------------- Estructura fija
local gui = Ui.screen("Inventario", 10)
gui.Enabled = false
local shade =
	Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.Bg, BackgroundTransparency = 0.12 }, gui)
local holder = Ui.new("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -30),
	Size = UDim2.fromOffset(W, H),
	BackgroundTransparency = 1,
}, gui)
local scale = Ui.new("UIScale", {}, holder)
local hint = Ui.label({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -5),
	Size = UDim2.new(1, 0, 0, 20),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 13,
	TextColor3 = Ui.Dim,
}, gui)

local left = Ui.new(
	"Frame",
	{ Size = UDim2.fromOffset(396, H), BackgroundColor3 = Ui.Bg, BackgroundTransparency = 0.25 },
	holder
)
local function column(x: number, w: number): any
	return Ui.new("ScrollingFrame", {
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(w, H),
		BackgroundColor3 = Ui.Bg,
		BackgroundTransparency = 0.25,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Ui.Line,
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, holder)
end
local middle = column(406, 424)
local right = column(840, 460)
local tabs: { [string]: TextButton } = {}
for i, name in ipairs({ "equipo", "salud" }) do
	local b = Ui.new("TextButton", {
		Position = UDim2.fromOffset(10 + (i - 1) * 190, 8),
		Size = UDim2.fromOffset(186, 28),
		Text = string.upper(name),
		TextSize = 15,
	}, left)
	tabs[name] = b
end
local gearPage = Ui.new(
	"Frame",
	{ Position = UDim2.fromOffset(10, 44), Size = UDim2.fromOffset(376, H - 50), BackgroundTransparency = 1 },
	left
)
local bodyPage = Ui.new(
	"Frame",
	{ Position = UDim2.fromOffset(10, 44), Size = UDim2.fromOffset(376, H - 50), BackgroundTransparency = 1 },
	left
)

---------------------------------------------------------------- Salud
local PART: { [string]: { any } } = { -- posición y tamaño de cada parte en la silueta, vista de frente
	Head = { 158, 6, 60, 66 },
	Chest = { 134, 78, 108, 92 },
	Stomach = { 140, 174, 96, 66 },
	RightArm = { 88, 82, 40, 160 },
	LeftArm = { 248, 82, 40, 160 },
	RightLeg = { 136, 246, 50, 190 },
	LeftLeg = { 190, 246, 50, 190 },
}
local TAG: { [string]: { any } } = { -- dónde va el recuadro con los datos
	Head = { 250, 6 },
	Chest = { 0, 6 },
	Stomach = { 0, 252 },
	RightArm = { 0, 130 },
	LeftArm = { 294, 130 },
	RightLeg = { 0, 340 },
	LeftLeg = { 262, 300 },
}
local bodyParts: { [string]: any } = {}
for _, name in ipairs(Body.Order) do
	local p, t = PART[name], TAG[name]
	local shape = Ui.new(
		"Frame",
		{ Position = UDim2.fromOffset(p[1], p[2]), Size = UDim2.fromOffset(p[3], p[4]), BackgroundColor3 = GOOD },
		bodyPage
	)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, if name == "Head" then 26 else 14) }, shape)
	local edge = Ui.new("UIStroke", { Color = Ui.Bg, Thickness = 2 }, shape)
	local width = if name == "LeftArm" then 82 elseif name == "LeftLeg" or name == "Head" then 114 else 84
	local tag = Ui.new(
		"Frame",
		{ Position = UDim2.fromOffset(t[1], t[2]), Size = UDim2.fromOffset(width, 66), BackgroundTransparency = 1 },
		bodyPage
	)
	Ui.label({ Text = Body.Names[name], Size = UDim2.new(1, 0, 0, 14), TextSize = 12, TextColor3 = Ui.Dim }, tag)
	local value = Ui.label({ Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 18), TextSize = 16 }, tag)
	local state = Ui.label({
		Position = UDim2.fromOffset(0, 32),
		Size = UDim2.new(1, 0, 0, 34),
		TextSize = 11,
		TextColor3 = rgb(228, 120, 86),
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
	}, tag)
	bodyParts[name] = { shape = shape, edge = edge, value = value, state = state }
end
local function meter(y: number, name: string, color: Color3): (Frame, TextLabel)
	Ui.label({
		Text = name,
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(376, 18),
		TextSize = 13,
		TextColor3 = Ui.Dim,
	}, bodyPage)
	local value = Ui.label({
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(376, 18),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, bodyPage)
	local back = Ui.new(
		"Frame",
		{ Position = UDim2.fromOffset(0, y + 21), Size = UDim2.fromOffset(376, 7), BackgroundColor3 = DARK },
		bodyPage
	)
	return Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color }, back), value
end
local lifeBar, lifeText = meter(452, "VIDA TOTAL", GOOD)
local energyBar, energyText = meter(488, "ENERGÍA", rgb(204, 156, 72))
local waterBar, waterText = meter(524, "HIDRATACIÓN", rgb(84, 142, 186))
local mood = Ui.label({
	Position = UDim2.fromOffset(0, 562),
	Size = UDim2.fromOffset(376, 40),
	TextSize = 13,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextColor3 = Ui.Dim,
}, bodyPage)

local function drawVitals()
	local h = vitals
	if not h then
		return
	end
	local total, full = 0, 0
	for name, p in pairs(h.parts) do
		local r = bodyParts[name]
		local k = math.clamp(p.hp / p.full, 0, 1)
		total += p.hp
		full += p.full
		r.value.Text = `{math.ceil(p.hp)}/{p.max}`
		r.shape.BackgroundColor3 = if p.hp <= 0 then rgb(20, 20, 20) else BAD:Lerp(GOOD, k)
		r.edge.Color = if p.heavy then rgb(255, 60, 44) elseif p.light then rgb(214, 120, 70) else Ui.Bg
		local s = {}
		if p.hp <= 0 then
			table.insert(s, "Inutilizado")
		end
		if p.heavy then
			table.insert(s, "Hem. grave")
		end
		if p.light then
			table.insert(s, "Hem. leve")
		end
		if p.fracture then
			table.insert(s, "Fractura")
		end
		r.state.Text = table.concat(s, "\n")
	end
	lifeBar.Size = UDim2.fromScale(total / full, 1)
	lifeText.Text = `{math.ceil(total)}/{full}`
	energyBar.Size = UDim2.fromScale(h.energy / 100, 1)
	energyText.Text = `{math.ceil(h.energy)}/100`
	waterBar.Size = UDim2.fromScale(h.water / 100, 1)
	waterText.Text = `{math.ceil(h.water)}/100`
	mood.Text = if h.painless > 0
		then "Sin dolor: puedes correr con una pierna rota."
		elseif h.energy <= 0 or h.water <= 0 then "Pierdes vida: come o bebe algo ya."
		else "Arrastra una curación sobre la parte herida."
end

function Inventory.health(h: any)
	vitals = h
	drawVitals()
end

---------------------------------------------------------------- Zonas donde se puede soltar
type Zone = {
	frame: GuiObject,
	clip: GuiObject?,
	kind: string,
	ref: string,
	w: number?,
	h: number?,
	items: { any }?,
	item: any,
}
local zones: { Zone } = {}
local spots: { Zone } = {} -- objetos dibujados
local hover: Zone? = nil
local drag: any = nil
local menu: any = nil

local function inside(frame: GuiObject, p: Vector2): boolean
	local a, s = frame.AbsolutePosition, frame.AbsoluteSize
	return p.X >= a.X and p.Y >= a.Y and p.X < a.X + s.X and p.Y < a.Y + s.Y
end

local function at(list: { Zone }, p: Vector2): Zone?
	-- El último dibujado queda encima.
	for i = #list, 1, -1 do
		local z = list[i]
		if inside(z.frame, p) and (not z.clip or inside(z.clip, p)) then
			return z
		end
	end
	return nil
end

local function size(item: any, rot: boolean?): (number, number)
	if item.hidden then
		return item.w, item.h
	end
	local d = Items.Defs[item.id]
	if if rot == nil then item.rot else rot then
		return d.h, d.w
	end
	return d.w, d.h
end

local function amount(item: any): string
	local d = Items.Defs[item.id]
	if d.stack then
		return tostring(item.count)
	elseif d.mag then
		return `{item.rounds}/{d.mag.cap}`
	elseif d.weapon then
		return if item.mag then `{item.mag.rounds}/{Items.Defs[item.mag.id].mag.cap}` else "sin carg."
	elseif d.armor then
		return `{math.floor(item.dur)}/{d.armor.max}`
	elseif d.uses and d.uses > 1 then
		return `{math.floor(item.uses)}/{d.uses}`
	end
	return ""
end

local function describe(item: any): string
	local d = Items.Defs[item.id]
	local out = { d.name }
	local function add(t: string)
		table.insert(out, t)
	end
	if d.weapon then
		add(
			`Calibre {if d.weapon.cal == "762" then "7,62" else "9 mm"} · {math.floor(60 / d.weapon.interval + 0.5)} disparos/min`
		)
		add(
			if item.mag
				then `Cargador: {item.mag.rounds} balas{if item.mag.round
					then " " .. Items.Defs[item.mag.round].short
					else ""}`
				else "Sin cargador"
		)
	elseif d.ammo then
		add(`Daño {d.ammo.dmg} · Penetración {d.ammo.pen}`)
	elseif d.mag then
		add(if item.rounds > 0 then `Lleva {Items.Defs[item.round].name}` else "Vacío: arrastra munición encima")
	elseif d.armor then
		add(`Blindaje clase {d.armor.class} · Estado {math.floor(item.dur)}/{d.armor.max}`)
	elseif d.food then
		add(`Energía {d.food[1]} · Hidratación {d.food[2]}`)
	elseif d.surgery then
		add("Recupera una extremidad inutilizada")
	elseif d.painkiller then
		add(`Quita el dolor {d.painkiller} s`)
	elseif d.fix then
		local t = {}
		if d.heal then
			table.insert(t, "vida")
		end
		if d.fix.light then
			table.insert(t, "hemorragia leve")
		end
		if d.fix.heavy then
			table.insert(t, "hemorragia grave")
		end
		if d.fix.fracture then
			table.insert(t, "fractura")
		end
		add("Cura: " .. table.concat(t, ", "))
	end
	if d.grids then
		local n = 0
		for _, g in ipairs(d.grids) do
			n += g[1] * g[2]
		end
		add(`{n} casillas`)
	end
	add(string.format("%.2f kg · %d ₽", d.weight * item.count, d.value * item.count))
	return table.concat(out, "\n")
end

---------------------------------------------------------------- Dibujo
local function tile(
	item: any,
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	clip: GuiObject?,
	slot: string?
)
	local d = item.id and Items.Defs[item.id]
	local b = Ui.new("Frame", {
		Position = UDim2.fromOffset(x + 1, y + 1),
		Size = UDim2.fromOffset(w - 2, h - 2),
		BackgroundColor3 = if not d then rgb(9, 9, 9) elseif d.rare then RARE else BACK[d.kind],
		ZIndex = 2,
	}, parent)
	Ui.stroke(b, rgb(74, 78, 72))
	if not d then
		local busy = data.right and data.right.searching == item.uid
		Ui.label({
			Text = if busy then "Buscando" else "?",
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextSize = if busy then 9 else 18,
			TextColor3 = if busy then Ui.Accent else rgb(70, 72, 68),
			ZIndex = 3,
		}, b)
		return
	end
	local dw, dh = d.w, d.h
	local icon: any = Icon.item(item.id, if slot then w else dw, if slot then h else dh, item.mag and item.mag.id)
	icon.ZIndex = 3
	if item.rot and not slot then
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromOffset(dw * CELL - 4, dh * CELL - 4)
		icon.Rotation = 90
	end
	icon.Parent = b
	Ui.label({
		Text = if w >= 100 then d.name else (d.short or d.name),
		Size = UDim2.new(1, -4, 0, 12),
		Position = UDim2.fromOffset(3, 1),
		TextSize = 10,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextStrokeTransparency = 0.5,
		ZIndex = 4,
	}, b)
	Ui.label({
		Text = amount(item),
		Size = UDim2.new(1, -4, 0, 12),
		Position = UDim2.new(0, 1, 1, -13),
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = Ui.Accent,
		TextStrokeTransparency = 0.4,
		ZIndex = 4,
	}, b)
	if d.armor then
		Ui.label({
			Text = TIER[d.armor.class],
			Size = UDim2.fromOffset(20, 12),
			Position = UDim2.new(0, 3, 1, -13),
			TextSize = 11,
			TextStrokeTransparency = 0.4,
			ZIndex = 4,
		}, b)
	end
	local n = table.find(Inventory.keys, item.id)
	if n and not slot then
		Ui.label({
			Text = tostring(n + 3),
			Size = UDim2.fromOffset(12, 12),
			Position = UDim2.new(0, 3, 1, -13),
			TextSize = 11,
			TextColor3 = Ui.Dim,
			TextStrokeTransparency = 0.4,
			ZIndex = 4,
		}, b)
	end
	if drag and drag.item.uid == item.uid then
		b.BackgroundTransparency = 0.6
	end
	table.insert(spots, { frame = b, clip = clip, kind = "item", ref = "@" .. item.uid, item = item })
end

local function drawGrid(g: any, ref: string, parent: Instance, x: number, y: number, clip: GuiObject?): (number, number)
	local w, h = g.w * CELL, g.h * CELL
	local f = Ui.new(
		"Frame",
		{ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = DARK },
		parent
	)
	Ui.stroke(f)
	for i = 1, g.w - 1 do
		Ui.new(
			"Frame",
			{ Position = UDim2.fromOffset(i * CELL, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = GRID },
			f
		)
	end
	for i = 1, g.h - 1 do
		Ui.new(
			"Frame",
			{ Position = UDim2.fromOffset(0, i * CELL), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = GRID },
			f
		)
	end
	table.insert(zones, { frame = f, clip = clip, kind = "grid", ref = ref, w = g.w, h = g.h, items = g.items })
	for _, item in ipairs(g.items) do
		local iw, ih = size(item)
		tile(item, f, (item.x - 1) * CELL, (item.y - 1) * CELL, iw * CELL, ih * CELL, clip)
	end
	return w, h
end

local function drawSlot(
	side: string,
	slot: string,
	title: string,
	item: any,
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	clip: GuiObject?
)
	local f = Ui.new(
		"Frame",
		{ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = DARK },
		parent
	)
	Ui.stroke(f, if side == "me" and data.weapon == slot and Inventory.inRaid then Ui.Accent else nil)
	table.insert(zones, { frame = f, clip = clip, kind = "slot", ref = side .. "/" .. slot, item = item })
	if item then
		tile(item, f, 0, 0, w, h, clip, slot)
	else
		Ui.label({
			Text = title,
			Size = UDim2.new(1, -8, 1, 0),
			Position = UDim2.fromOffset(4, 0),
			TextSize = 11,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = rgb(84, 86, 80),
		}, f)
	end
end

local function header(text: string, parent: Instance, y: number, note: string?)
	Ui.label({
		Text = text,
		Position = UDim2.fromOffset(10, y),
		Size = UDim2.new(1, -24, 0, 18),
		TextSize = 13,
		TextColor3 = Ui.Accent,
	}, parent)
	if note then
		Ui.label({
			Text = note,
			Position = UDim2.fromOffset(10, y),
			Size = UDim2.new(1, -30, 0, 18),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = Ui.Dim,
		}, parent)
	end
end

-- Ranura con las casillas que ofrece a su lado. Devuelve la siguiente altura libre.
local function drawContainer(h: any, side: string, slot: string, title: string, parent: any, y: number): number
	local item = h.slots[slot]
	header(title, parent, y, if item then Items.Defs[item.id].name else nil)
	y += 20
	drawSlot(side, slot, title, item, parent, 10, y, 88, 88, parent)
	local x, line, bottom = 106, 0, y + 88
	local limit = parent.Size.X.Offset - 10
	for i, g in ipairs(item and item.grids or {}) do
		local w = g.w * CELL
		if x + w > limit then
			x = 106
			y += line + 6
			line = 0
		end
		local _, gh = drawGrid(g, item.uid .. "/" .. i, parent, x, y, parent)
		x += w + 6
		line = math.max(line, gh)
		bottom = math.max(bottom, y + gh)
	end
	return bottom + 10
end

local function drawPockets(h: any, side: string, parent: any, y: number): number
	header("BOLSILLOS", parent, y)
	for i, g in ipairs(h.pockets) do
		drawGrid(g, side .. "/p" .. i, parent, 106 + (i - 1) * (CELL + 6), y + 20, parent)
	end
	return y + 20 + CELL + 10
end

local figureKey, figure = "", nil :: any
local function drawGear()
	local s = data.me.slots
	local wear, key = {}, ""
	for _, slot in ipairs({ "face", "helmet", "headset", "armor", "rig", "backpack" }) do
		if s[slot] then
			table.insert(wear, s[slot].id)
			key ..= s[slot].id .. ","
		end
	end
	local gun = s[data.weapon or ""] or s.primary or s.secondary or s.holster
	key ..= if gun then gun.id .. (if gun.mag then gun.mag.id else "") else ""
	if key ~= figureKey or not figure then
		if figure then
			figure:Destroy()
		end
		figureKey = key
		local list = Models.Outfits.soldado
		figure = Icon.figure(
			list[Players.LocalPlayer.UserId % #list + 1],
			wear,
			gun and gun.id,
			gun and gun.mag and gun.mag.id,
			156 / 330
		)
		figure.Position = UDim2.fromOffset(110, 86)
		figure.Size = UDim2.fromOffset(156, 330)
	end
	figure.Parent = gearPage
	drawSlot("me", "headset", "AURICULARES", s.headset, gearPage, 0, 0, 104, 88)
	drawSlot("me", "helmet", "CASCO", s.helmet, gearPage, 136, 0, 104, 88)
	drawSlot("me", "face", "CARA", s.face, gearPage, 272, 0, 104, 88)
	drawSlot("me", "armor", "BLINDAJE", s.armor, gearPage, 0, 124, 104, 126)
	drawSlot("me", "holster", "PISTOLERA", s.holster, gearPage, 272, 124, 104, 88)
	drawSlot("me", "primary", "ARMA PRINCIPAL  (1)", s.primary, gearPage, 0, 424, 376, 92)
	drawSlot("me", "secondary", "A LA ESPALDA  (2)", s.secondary, gearPage, 0, 524, 376, 82)
	local kg = data.weight
	Ui.label({
		Text = string.format("PESO  %.1f kg", kg),
		Position = UDim2.fromOffset(0, 616),
		Size = UDim2.fromOffset(376, 18),
		TextSize = 14,
		TextColor3 = if kg > 38 then BAD elseif kg > 18 then Ui.Accent else Ui.Text,
	}, gearPage)
end

local TITLES: { [string]: string } = {}
for _, s in ipairs(Items.Slots) do
	TITLES[s[1]] = s[3]
end

local tip = Ui.new("TextLabel", {
	Visible = false,
	BackgroundColor3 = rgb(12, 13, 13),
	BackgroundTransparency = 0.05,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	AutomaticSize = Enum.AutomaticSize.XY,
	ZIndex = 60,
}, gui)
Ui.stroke(tip)
Ui.new("UIPadding", {
	PaddingLeft = UDim.new(0, 8),
	PaddingRight = UDim.new(0, 8),
	PaddingTop = UDim.new(0, 6),
	PaddingBottom = UDim.new(0, 6),
}, tip)
local mark = Ui.new("Frame", { Visible = false, BackgroundTransparency = 0.6, ZIndex = 5 }, gui)

local function closeMenu()
	if menu then
		menu:Destroy()
		menu = nil
	end
end

local function render()
	table.clear(zones)
	table.clear(spots)
	hover = nil
	tip.Visible = false
	for name, b in pairs(tabs) do
		b.BackgroundColor3 = if name == tab then rgb(70, 66, 48) else Ui.Panel
	end
	gearPage.Visible, bodyPage.Visible = tab == "equipo", tab == "salud"
	if figure then
		figure.Parent = nil
	end
	Ui.clear(gearPage)
	Ui.clear(middle)
	Ui.clear(right)
	if not data then
		return
	end
	if tab == "equipo" then
		drawGear()
	end
	local me = data.me
	local y = drawContainer(me, "me", "rig", TITLES.rig, middle, 8)
	y = drawPockets(me, "me", middle, y)
	y = drawContainer(me, "me", "backpack", TITLES.backpack, middle, y)
	y = drawContainer(me, "me", "secure", "CONTENEDOR SEGURO", middle, y)
	middle.CanvasSize = UDim2.fromOffset(0, y)

	local r = data.right
	right.Visible = r ~= nil
	if not r then
		return
	end
	header(string.upper(r.title), right, 8, if r.searching then "Registrando..." else nil)
	if r.grid then
		local _, h = drawGrid(r.grid, r.kind, right, 12, 30, right)
		right.CanvasSize = UDim2.fromOffset(0, h + 40)
	else
		-- Cuerpo: primero lo que lleva puesto, luego lo que guarda.
		local h = r.holder
		local x, top = 10, 30
		for _, slot in ipairs({ "headset", "helmet", "face", "armor", "holster" }) do
			drawSlot("body", slot, TITLES[slot], h.slots[slot], right, x, top, 84, 84, right)
			x += 88
		end
		drawSlot("body", "primary", TITLES.primary, h.slots.primary, right, 10, top + 90, 216, 84, right)
		drawSlot("body", "secondary", TITLES.secondary, h.slots.secondary, right, 230, top + 90, 216, 84, right)
		local yy = drawContainer(h, "body", "rig", TITLES.rig, right, top + 184)
		yy = drawPockets(h, "body", right, yy)
		yy = drawContainer(h, "body", "backpack", TITLES.backpack, right, yy)
		right.CanvasSize = UDim2.fromOffset(0, yy)
	end
end

for name, b in pairs(tabs) do
	b.Activated:Connect(function()
		tab = name
		render()
	end)
end

---------------------------------------------------------------- Arrastre
local mouse = Vector2.new(0, 0)

local function cellAt(z: Zone, p: Vector2): (number, number)
	-- Centra el objeto en el ratón según su tamaño.
	local cell = z.frame.AbsoluteSize.X / (z.w :: number)
	local w, h = size(drag.item, drag.rot)
	local x = math.floor((p.X - z.frame.AbsolutePosition.X) / cell - (w - 1) / 2) + 1
	local y = math.floor((p.Y - z.frame.AbsolutePosition.Y) / cell - (h - 1) / 2) + 1
	return math.clamp(x, 1, math.max(1, (z.w :: number) - w + 1)),
		math.clamp(y, 1, math.max(1, (z.h :: number) - h + 1))
end

local function fits(z: Zone, x: number, y: number): boolean
	local w, h = size(drag.item, drag.rot)
	if x + w - 1 > (z.w :: number) or y + h - 1 > (z.h :: number) then
		return false
	end
	for _, o in ipairs(z.items or {}) do
		if o.uid ~= drag.item.uid then
			local ow, oh = size(o)
			if x < o.x + ow and o.x < x + w and y < o.y + oh and o.y < y + h then
				return false
			end
		end
	end
	return true
end

-- ¿Soltarlo encima de ese objeto hace algo? (cargar, montar, guardar, juntar)
local function combines(over: any): boolean
	if not over or over.hidden or over.uid == drag.item.uid then
		return false
	end
	local a, b = Items.Defs[drag.item.id], Items.Defs[over.id]
	return (a.ammo ~= nil and b.mag ~= nil and a.ammo.cal == b.mag.cal)
		or (a.mag ~= nil and b.weapon ~= nil and a.mag.fits == over.id)
		or (b.grids ~= nil)
		or (a.stack ~= nil and drag.item.id == over.id)
end

local function place(frame: any, x: number, y: number, w: number, h: number, color: Color3)
	local o = gui.AbsolutePosition
	frame.Position = UDim2.fromOffset(x - o.X, y - o.Y)
	frame.Size = UDim2.fromOffset(w, h)
	frame.BackgroundColor3 = color
	frame.Visible = true
end

local function preview(p: Vector2)
	local w, h = size(drag.item, drag.rot)
	local cell = CELL * scale.Scale
	drag.ghost.Size = UDim2.fromOffset(w * cell, h * cell)
	drag.ghost.Position =
		UDim2.fromOffset(p.X - gui.AbsolutePosition.X - w * cell / 2, p.Y - gui.AbsolutePosition.Y - h * cell / 2)
	mark.Visible = false
	local over = at(spots, p)
	if over and combines(over.item) then
		local a, s = over.frame.AbsolutePosition, over.frame.AbsoluteSize
		place(mark, a.X, a.Y, s.X, s.Y, Ui.Accent)
		return
	end
	local z = at(zones, p)
	if z and z.kind == "grid" then
		local x, y = cellAt(z, p)
		local a = z.frame.AbsolutePosition
		local c = z.frame.AbsoluteSize.X / (z.w :: number)
		place(mark, a.X + (x - 1) * c, a.Y + (y - 1) * c, w * c, h * c, if fits(z, x, y) then GOOD else BAD)
	elseif z then
		local a, s = z.frame.AbsolutePosition, z.frame.AbsoluteSize
		local slot = string.match(z.ref, "/(%a+)$") :: string
		place(mark, a.X, a.Y, s.X, s.Y, if Items.SlotType[slot] == Items.Defs[drag.item.id].slot then GOOD else BAD)
	end
end

local function cancelDrag()
	if drag then
		drag.ghost:Destroy()
		drag = nil
		mark.Visible = false
	end
end

local function begin(z: Zone, _: Vector2)
	local item = z.item
	local ghost: any = Ui.new(
		"Frame",
		{ BackgroundColor3 = BACK[Items.Defs[item.id].kind], BackgroundTransparency = 0.45, ZIndex = 50 },
		gui
	)
	Ui.stroke(ghost, Ui.Accent)
	local d = Items.Defs[item.id]
	local icon: any = Icon.item(item.id, d.w, d.h, item.mag and item.mag.id)
	icon.ZIndex = 51
	icon.Parent = ghost
	drag = { item = item, rot = item.rot == true, ghost = ghost, icon = icon, from = z }
	tip.Visible = false
end

local function turn()
	local d = Items.Defs[drag.item.id]
	local cell = CELL * scale.Scale
	drag.icon.AnchorPoint = Vector2.new(0.5, 0.5)
	drag.icon.Position = UDim2.fromScale(0.5, 0.5)
	drag.icon.Size = UDim2.fromOffset(d.w * cell, d.h * cell)
	drag.icon.Rotation = if drag.rot then 90 else 0
end

local function drop(p: Vector2)
	local d = drag
	local uid = d.item.uid
	local def = Items.Defs[d.item.id]
	local over, z = at(spots, p), at(zones, p)
	-- Curación o comida sobre la silueta
	if tab == "salud" and inside(bodyPage, p) then
		if Inventory.inRaid and (def.kind == "med" or def.kind == "food") then
			for name, r in pairs(bodyParts) do
				if inside(r.shape, p) then
					Action:FireServer("use", uid, name)
				end
			end
		end
		return
	end
	if over and combines(over.item) then
		Action:FireServer("move", uid, over.ref)
	elseif z and z.kind == "grid" then
		local x, y = cellAt(z, p)
		Action:FireServer("move", uid, z.ref, x, y, d.rot)
	elseif z then
		Action:FireServer("move", uid, z.ref)
	elseif Inventory.inRaid and not inside(holder, p) then
		Action:FireServer("drop", uid)
	end
end

---------------------------------------------------------------- Menú de clic derecho
local function mine(uid: string): boolean
	local found = false
	local function look(item: any)
		if item.uid == uid then
			found = true
		end
		for _, g in ipairs(item.grids or {}) do
			for _, i in ipairs(g.items) do
				look(i)
			end
		end
	end
	for _, item in pairs(data.me.slots) do
		look(item)
	end
	for _, g in ipairs(data.me.pockets) do
		for _, i in ipairs(g.items) do
			look(i)
		end
	end
	return found
end

local function openMenu(z: Zone, p: Vector2)
	closeMenu()
	local item = z.item
	local d = Items.Defs[item.id]
	local own = mine(item.uid)
	local list: { { any } } = {}
	local function add(text: string, ...: any)
		table.insert(list, { text, table.pack(...) })
	end
	if own and Inventory.inRaid and (d.kind == "med" or d.kind == "food") then
		add(if d.food then "Consumir" else "Usar", "use", item.uid)
	end
	if d.slot and z.frame.Parent and not string.find(z.ref, "secure") and d.slot ~= "secure" then
		add("Equipar", "equip", item.uid)
	end
	if data.right then
		add(if own then "Trasladar" else "Coger", "quick", item.uid)
	end
	if (d.weapon and item.mag) or (d.mag and item.rounds > 0) then
		add(if d.weapon then "Quitar cargador" else "Descargar", "unload", item.uid)
	end
	if d.stack and item.count > 1 then
		add("Dividir", "split", item.uid)
	end
	if own and Inventory.inRaid and d.slot ~= "secure" then
		add("Tirar", "drop", item.uid)
	end
	if #list == 0 then
		return
	end
	menu = Ui.new("Frame", {
		Position = UDim2.fromOffset(p.X - gui.AbsolutePosition.X, p.Y - gui.AbsolutePosition.Y),
		Size = UDim2.fromOffset(150, #list * 28),
		BackgroundColor3 = rgb(12, 13, 13),
		ZIndex = 70,
	}, gui)
	Ui.stroke(menu, Ui.Accent)
	for i, o in ipairs(list) do
		local b = Ui.new("TextButton", {
			Position = UDim2.fromOffset(0, (i - 1) * 28),
			Size = UDim2.new(1, 0, 0, 28),
			Text = "  " .. o[1],
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundColor3 = rgb(24, 26, 25),
			ZIndex = 71,
		}, menu)
		b.Activated:Connect(function()
			Action:FireServer(table.unpack(o[2], 1, o[2].n))
			closeMenu()
		end)
	end
	tip.Visible = false
end

---------------------------------------------------------------- Entrada
local press: any = nil -- botón pulsado sobre un objeto, aún sin arrastrar

local function point(input: InputObject): Vector2
	return Vector2.new(input.Position.X, input.Position.Y)
end

UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseMovement or not Inventory.visible then
		return
	end
	mouse = point(input)
	if press and not drag and (mouse - press.at).Magnitude > 5 then
		begin(press.zone, mouse)
		press = nil
	end
	if drag then
		preview(mouse)
		-- Al pasar por la pestaña SALUD con una curación en la mano, se abre sola.
		if tab ~= "salud" and inside(tabs.salud, mouse) then
			tab = "salud"
			render()
		end
		return
	end
	local z = at(spots, mouse)
	if z ~= hover then
		hover = z
		tip.Visible = z ~= nil and menu == nil
		if z then
			tip.Text = describe(z.item)
		end
	end
	if tip.Visible then
		local o = gui.AbsolutePosition
		local flip = mouse.X > gui.AbsoluteSize.X * 0.75
		tip.AnchorPoint = Vector2.new(if flip then 1 else 0, 0)
		tip.Position = UDim2.fromOffset(mouse.X - o.X + (if flip then -14 else 16), mouse.Y - o.Y + 16)
	end
end)

UserInputService.InputBegan:Connect(function(input)
	if not Inventory.visible then
		return
	end
	local kind = input.UserInputType
	if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2 then
		mouse = point(input)
		if menu then
			if inside(menu, mouse) then
				return
			end
			closeMenu()
		end
		local z = at(spots, mouse)
		if not z or drag then
			return
		end
		local ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		local alt = UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)
		if kind == Enum.UserInputType.MouseButton2 then
			openMenu(z, mouse)
		elseif ctrl then
			Action:FireServer("quick", z.item.uid)
		elseif alt then
			Action:FireServer("equip", z.item.uid)
		elseif not (z.item.id and Items.Defs[z.item.id].slot == "secure") then
			press = { zone = z, at = mouse }
		end
		return
	end
	if input.KeyCode == Enum.KeyCode.R and drag then
		drag.rot = not drag.rot
		turn()
		preview(mouse)
	end
	local key = table.find(KEYS, input.KeyCode)
	if key and hover then
		local d = Items.Defs[hover.item.id]
		if d.kind == "med" or d.kind == "food" then
			local old = table.find(Inventory.keys, hover.item.id)
			if old then
				Inventory.keys[old] = Inventory.keys[key]
			end
			Inventory.keys[key] = hover.item.id
			Inventory.onNotice(`{d.name}: tecla {key + 3}`)
			render()
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return
	end
	press = nil
	if drag then
		drop(point(input))
		cancelDrag()
	end
end)

-- Usa la curación de una tecla rápida sin abrir el inventario.
function Inventory.quickKey(code: Enum.KeyCode): boolean
	local n = table.find(KEYS, code)
	if not n or not data then
		return false
	end
	local id = Inventory.keys[n]
	local function search(grids: { any }): string?
		for _, g in ipairs(grids) do
			for _, item in ipairs(g.items) do
				if item.id == id then
					return item.uid
				end
			end
		end
		return nil
	end
	local s = data.me.slots
	local uid = (s.rig and search(s.rig.grids)) or search(data.me.pockets)
	if uid then
		Action:FireServer("use", uid)
	else
		Inventory.onNotice(`{Items.Defs[id].name}: no llevas en el chaleco ni en los bolsillos`)
	end
	return true
end

local function fit()
	local v = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min((v.X - 16) / W, (v.Y - (if Inventory.inRaid then 40 else 108)) / H), 0.35, 1.6)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

function Inventory.set(d: any)
	data = d
	closeMenu()
	-- Si lo que arrastras ya no está, se suelta.
	if Inventory.visible then
		render()
		if drag then
			local still = false
			for _, z in ipairs(spots) do
				still = still or (z.item and z.item.uid == drag.item.uid)
			end
			if not still then
				cancelDrag()
			end
		end
	end
end

function Inventory.show(on: boolean)
	Inventory.visible = on
	gui.Enabled = on
	fit()
	shade.Visible = true
	hint.Text = "Arrastra para mover  ·  R gira  ·  Ctrl + clic traslada  ·  Alt + clic equipa  ·  Clic derecho: más opciones  ·  4-9 sobre una curación le da tecla"
		.. (if Inventory.inRaid then "  ·  Tab cierra" else "")
	if on then
		if not Inventory.inRaid then
			tab = "equipo"
		end
		tabs.salud.Visible = Inventory.inRaid
		render()
		drawVitals()
	else
		press = nil
		closeMenu()
		cancelDrag()
		tip.Visible = false
	end
end

function Inventory.showTab(name: string)
	tab = name
	if Inventory.visible then
		render()
	end
end

return Inventory
