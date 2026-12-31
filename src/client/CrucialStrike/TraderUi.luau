-- TRADERUI: Hub visual mejorado del Comerciante Vólkov (con vistas 3D de objetos) y Misiones de Guerra.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Inv = require(Shared.Inv)
local Items = require(Shared.Items)
local Models = require(Shared.Models)
local Quests = require(Shared.Quests)
local Store = require(Shared.Store)
local Hud = require(script.Parent.Hud)
local Icon = require(script.Parent.Icon)
local Ui = require(script.Parent.Ui)

local Action = Shared:WaitForChild("Remotes").Action
local TraderUi = {}

local gui = Ui.screen("ComercianteYMisiones", 11)
gui.Enabled = false

local root = Ui.new("Frame", {
	Position = UDim2.fromOffset(0, 72),
	Size = UDim2.new(1, 0, 1, -72),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.06,
}, gui)

local currentMode: string = "none"
local selectedCat = "Todo"
local money = 0
local questState: { [string]: { progress: number, claimed: boolean } } = {}
local ownedPasses: { [string]: boolean } = {}
local stashItems: { any } = {}

local KIND_COLOR: { [string]: Color3 } = {
	weapon = Color3.fromRGB(46, 52, 58),
	mag = Color3.fromRGB(42, 48, 48),
	ammo = Color3.fromRGB(64, 58, 36),
	gear = Color3.fromRGB(46, 52, 40),
	med = Color3.fromRGB(72, 38, 36),
	food = Color3.fromRGB(38, 56, 62),
	junk = Color3.fromRGB(54, 50, 44),
}

local function itemThumb(parent: Instance, id: string, sizePx: number, pos: UDim2)
	local def = Items.Defs[id]
	local box = Ui.new("Frame", {
		Position = pos,
		Size = UDim2.fromOffset(sizePx, sizePx),
		BackgroundColor3 = if def and def.rare
			then Color3.fromRGB(68, 48, 86)
			elseif def and KIND_COLOR[def.kind] then KIND_COLOR[def.kind]
			else Ui.Bg,
	}, parent)
	Ui.corner(box, 4)
	Ui.stroke(box, if def and def.rare then Color3.fromRGB(142, 102, 178) else Ui.Line)
	if def then
		local mag = if def.weapon then "mag_" .. id else nil
		local view = Icon.item(id, math.max(1, def.w), math.max(1, def.h), mag)
		view.Parent = box
	end
	return box
end

---------------------------------------------------------------- PANEL COMERCIANTE (VÓLKOV)
local shopPanel = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, root)

-- Cabecera con retrato 3D de Vólkov + cartera
local shopHeader = Ui.new(
	"Frame",
	{ Position = UDim2.fromOffset(22, 14), Size = UDim2.new(1, -44, 0, 74), BackgroundColor3 = Ui.Panel },
	shopPanel
)
Ui.corner(shopHeader, 6)
Ui.stroke(shopHeader)
local portraitBox = Ui.new("Frame", {
	Position = UDim2.fromOffset(10, 7),
	Size = UDim2.fromOffset(60, 60),
	BackgroundColor3 = Color3.fromRGB(16, 18, 18),
}, shopHeader)
Ui.corner(portraitBox, 6)
Ui.stroke(portraitBox, Ui.Accent)
pcall(function()
	local traderFig = Icon.figure(Models.Outfits.jefe[1], { "chaleco_medio", "auriculares" }, "kv7", "mag_kv7", 1)
	traderFig.Parent = portraitBox
end)
Ui.label({
	Text = Quests.TraderName,
	Position = UDim2.fromOffset(82, 10),
	Size = UDim2.new(1, -380, 0, 24),
	TextSize = 19,
	Font = Enum.Font.GothamBlack,
	TextColor3 = Ui.Accent,
}, shopHeader)
Ui.label({
	Text = "«Si vuelves entero del Polígono Norte, te compro todo lo que traigas. Aquí el acero y las vendas salvan vidas.»",
	Position = UDim2.fromOffset(82, 36),
	Size = UDim2.new(1, -380, 0, 26),
	TextSize = 12,
	TextColor3 = Ui.Dim,
	TextWrapped = true,
}, shopHeader)
local walletBox = Ui.new("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -14, 0.5, 0),
	Size = UDim2.fromOffset(250, 48),
	BackgroundColor3 = Color3.fromRGB(18, 26, 20),
}, shopHeader)
Ui.corner(walletBox, 5)
Ui.stroke(walletBox, Color3.fromRGB(72, 114, 78))
Ui.label({
	Text = "SALDO DISPONIBLE",
	Position = UDim2.fromOffset(12, 4),
	Size = UDim2.new(1, -24, 0, 14),
	TextSize = 10,
	TextColor3 = Ui.Dim,
}, walletBox)
local walletLabel = Ui.label({
	Text = "50.000 ₽",
	Position = UDim2.fromOffset(12, 18),
	Size = UDim2.new(1, -24, 0, 26),
	TextSize = 21,
	Font = Enum.Font.GothamBlack,
	TextColor3 = Ui.Green,
}, walletBox)

-- Filtros de categoría
local catBar = Ui.new(
	"Frame",
	{ Position = UDim2.fromOffset(22, 98), Size = UDim2.new(0.62, -28, 0, 34), BackgroundTransparency = 1 },
	shopPanel
)
local catButtons: { [string]: TextButton } = {}
local cats = { "Todo", "Armas", "Munición", "Equipo", "Medicina" }
for i, cat in ipairs(cats) do
	local b = Ui.new("TextButton", {
		Position = UDim2.fromOffset((i - 1) * 116, 0),
		Size = UDim2.fromOffset(110, 34),
		Text = string.upper(cat),
		TextSize = 12,
		Font = Enum.Font.GothamBold,
	}, catBar)
	Ui.corner(b, 5)
	Ui.stroke(b)
	catButtons[cat] = b
end

-- Catálogo de compra con tarjetas 3D
local buyScroll = Ui.new("ScrollingFrame", {
	Position = UDim2.fromOffset(22, 140),
	Size = UDim2.new(0.62, -28, 1, -158),
	BackgroundColor3 = Ui.Panel,
	BackgroundTransparency = 0.2,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = Ui.Line,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, shopPanel)
Ui.corner(buyScroll, 6)
Ui.stroke(buyScroll)
Ui.new("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, buyScroll)
Ui.new("UIPadding", {
	PaddingTop = UDim.new(0, 8),
	PaddingBottom = UDim.new(0, 8),
	PaddingLeft = UDim.new(0, 8),
	PaddingRight = UDim.new(0, 8),
}, buyScroll)

-- Panel derecho: Vender desde Alijo
local sellBox = Ui.new("Frame", {
	Position = UDim2.new(0.62, 6, 0, 98),
	Size = UDim2.new(0.38, -28, 1, -116),
	BackgroundColor3 = Ui.Panel,
	BackgroundTransparency = 0.2,
}, shopPanel)
Ui.corner(sellBox, 6)
Ui.stroke(sellBox)
Ui.label({
	Text = "VENDER DESDE TU ALIJO (65%)",
	Position = UDim2.fromOffset(14, 10),
	Size = UDim2.new(1, -28, 0, 20),
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Accent,
}, sellBox)
local sellJunkBtn = Ui.new("TextButton", {
	Position = UDim2.fromOffset(12, 36),
	Size = UDim2.new(1, -24, 0, 36),
	Text = "VENDER TODA LA CHATARRA / VALOR",
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	BackgroundColor3 = Color3.fromRGB(64, 54, 34),
	TextColor3 = Ui.Accent,
}, sellBox)
Ui.corner(sellJunkBtn, 5)
Ui.stroke(sellJunkBtn, Ui.Accent)
Ui.hover(sellJunkBtn, function()
	return Color3.fromRGB(64, 54, 34)
end, function()
	return Color3.fromRGB(82, 68, 42)
end)
sellJunkBtn.Activated:Connect(function()
	Action:FireServer("sell_junk")
end)

local sellScroll = Ui.new("ScrollingFrame", {
	Position = UDim2.fromOffset(8, 80),
	Size = UDim2.new(1, -16, 1, -88),
	BackgroundTransparency = 1,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = Ui.Line,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, sellBox)
Ui.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, sellScroll)

---------------------------------------------------------------- PANEL MISIONES
local questsPanel = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, root)
local qHeader = Ui.new(
	"Frame",
	{ Position = UDim2.fromOffset(22, 14), Size = UDim2.new(1, -44, 0, 66), BackgroundColor3 = Ui.Panel },
	questsPanel
)
Ui.corner(qHeader, 6)
Ui.stroke(qHeader)
Ui.label({
	Text = "CONTRATOS Y MISIONES DE GUERRA",
	Position = UDim2.fromOffset(18, 10),
	Size = UDim2.new(1, -280, 0, 24),
	TextSize = 19,
	Font = Enum.Font.GothamBlack,
	TextColor3 = Ui.Accent,
}, qHeader)
Ui.label({
	Text = "Cumple objetivos en Polígono Norte o entrega suministros recuperados para desbloquear rublos y equipo de élite.",
	Position = UDim2.fromOffset(18, 36),
	Size = UDim2.new(1, -280, 0, 20),
	TextSize = 12,
	TextColor3 = Ui.Dim,
}, qHeader)
local qSummary = Ui.label({
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -18, 0.5, 0),
	Size = UDim2.fromOffset(220, 32),
	TextXAlignment = Enum.TextXAlignment.Right,
	TextSize = 16,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Green,
}, qHeader)

local questsScroll = Ui.new("ScrollingFrame", {
	Position = UDim2.fromOffset(22, 90),
	Size = UDim2.new(1, -44, 1, -108),
	BackgroundColor3 = Ui.Panel,
	BackgroundTransparency = 0.2,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = Ui.Line,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, questsPanel)
Ui.corner(questsScroll, 6)
Ui.stroke(questsScroll)
Ui.new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, questsScroll)
Ui.new("UIPadding", {
	PaddingTop = UDim.new(0, 10),
	PaddingBottom = UDim.new(0, 10),
	PaddingLeft = UDim.new(0, 10),
	PaddingRight = UDim.new(0, 10),
}, questsScroll)

---------------------------------------------------------------- PANEL TIENDA ROBUX (GAME PASSES VIP + PAQUETES DE RUBLOS)
local robuxPanel = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, root)
local rHeader = Ui.new("Frame", {
	Position = UDim2.fromOffset(22, 14),
	Size = UDim2.new(1, -44, 0, 68),
	BackgroundColor3 = Color3.fromRGB(28, 26, 20),
}, robuxPanel)
Ui.corner(rHeader, 6)
Ui.stroke(rHeader, Ui.Accent, 1.5, 0.2)
Ui.label({
	Text = "★ TIENDA VIP Y SUMINISTROS ROBUX",
	Position = UDim2.fromOffset(18, 10),
	Size = UDim2.new(1, -280, 0, 24),
	TextSize = 20,
	Font = Enum.Font.GothamBlack,
	TextColor3 = Ui.Accent,
}, rHeader)
Ui.label({
	Text = "Mejoras permanentes para tu cuenta (Contenedor Seguro y Alijo VIP) y paquetes instantáneos de Rublos.",
	Position = UDim2.fromOffset(18, 36),
	Size = UDim2.new(1, -280, 0, 20),
	TextSize = 12,
	TextColor3 = Ui.Dim,
}, rHeader)
local robuxWallet = Ui.label({
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -18, 0.5, 0),
	Size = UDim2.fromOffset(240, 30),
	TextXAlignment = Enum.TextXAlignment.Right,
	TextSize = 19,
	Font = Enum.Font.GothamBlack,
	TextColor3 = Ui.Green,
}, rHeader)

local robuxScroll = Ui.new("ScrollingFrame", {
	Position = UDim2.fromOffset(22, 92),
	Size = UDim2.new(1, -44, 1, -110),
	BackgroundColor3 = Ui.Panel,
	BackgroundTransparency = 0.2,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = Ui.Line,
	CanvasSize = UDim2.fromOffset(0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, robuxPanel)
Ui.corner(robuxScroll, 6)
Ui.stroke(robuxScroll)
Ui.new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, robuxScroll)
Ui.new("UIPadding", {
	PaddingTop = UDim.new(0, 12),
	PaddingBottom = UDim.new(0, 14),
	PaddingLeft = UDim.new(0, 12),
	PaddingRight = UDim.new(0, 12),
}, robuxScroll)

local function renderRobux()
	Ui.clear(robuxScroll)
	robuxWallet.Text = Hud.money(money)
	local order = 0
	local function sectionTitle(text: string)
		order += 1
		Ui.label({
			Text = text,
			Size = UDim2.new(1, -8, 0, 26),
			TextSize = 15,
			Font = Enum.Font.GothamBlack,
			TextColor3 = Ui.Accent,
			LayoutOrder = order,
		}, robuxScroll)
	end

	sectionTitle("MEJORAS PERMANENTES VIP (GAME PASSES)")
	for _, p in ipairs(Store.Passes) do
		order += 1
		local owned = ownedPasses[p.id] == true
		local card = Ui.new("Frame", {
			Size = UDim2.new(1, -8, 0, 96),
			BackgroundColor3 = if owned then Color3.fromRGB(22, 32, 25) else Color3.fromRGB(32, 32, 28),
			LayoutOrder = order,
		}, robuxScroll)
		Ui.corner(card, 6)
		Ui.stroke(card, if owned then Ui.Green else Ui.Accent, if owned then 1 else 1.5, 0.25)

		itemThumb(card, p.iconItem, 74, UDim2.fromOffset(12, 11))

		local bTag = Ui.label({
			Position = UDim2.fromOffset(98, 12),
			Size = UDim2.fromOffset(88, 18),
			Text = p.badge or "VIP",
			TextSize = 10,
			Font = Enum.Font.GothamBlack,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = Color3.fromRGB(18, 18, 14),
			BackgroundColor3 = Ui.Accent,
			BackgroundTransparency = 0,
		}, card)
		Ui.corner(bTag, 3)

		Ui.label({
			Text = p.title,
			Position = UDim2.fromOffset(194, 9),
			Size = UDim2.new(1, -410, 0, 24),
			TextSize = 17,
			Font = Enum.Font.GothamBlack,
			TextColor3 = Ui.Text,
		}, card)
		Ui.label({
			Text = p.subtitle,
			Position = UDim2.fromOffset(98, 38),
			Size = UDim2.new(1, -310, 0, 44),
			TextSize = 12,
			TextColor3 = Ui.Dim,
			TextWrapped = true,
		}, card)

		if owned then
			local done = Ui.label({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -16, 0.5, 0),
				Size = UDim2.fromOffset(176, 42),
				Text = "✓ DESBLOQUEADO",
				TextXAlignment = Enum.TextXAlignment.Center,
				TextSize = 13,
				Font = Enum.Font.GothamBlack,
				TextColor3 = Ui.Green,
				BackgroundColor3 = Color3.fromRGB(24, 46, 30),
				BackgroundTransparency = 0,
			}, card)
			Ui.corner(done, 5)
			Ui.stroke(done, Ui.Green, 1, 0.3)
		else
			local btn = Ui.new("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -16, 0.5, 0),
				Size = UDim2.fromOffset(176, 44),
				Text = "R$ " .. tostring(p.priceRobux),
				TextSize = 17,
				Font = Enum.Font.GothamBlack,
				BackgroundColor3 = Ui.Accent,
				TextColor3 = Color3.fromRGB(18, 18, 14),
			}, card)
			Ui.corner(btn, 5)
			Ui.hover(btn, function()
				return Ui.Accent
			end, function()
				return Color3.fromRGB(232, 208, 138)
			end)
			btn.Activated:Connect(function()
				Action:FireServer("buy_robux", p.id)
			end)
		end
	end

	sectionTitle("PAQUETES INSTANTÁNEOS DE RUBLOS (REPETIBLES)")
	for _, pr in ipairs(Store.Products) do
		order += 1
		local card = Ui.new("Frame", {
			Size = UDim2.new(1, -8, 0, 86),
			BackgroundColor3 = Ui.Surface,
			LayoutOrder = order,
		}, robuxScroll)
		Ui.corner(card, 6)
		Ui.stroke(card, Ui.Green, 1, 0.45)

		itemThumb(card, pr.iconItem, 64, UDim2.fromOffset(12, 11))

		local bTag = Ui.label({
			Position = UDim2.fromOffset(88, 12),
			Size = UDim2.fromOffset(102, 18),
			Text = pr.badge or "PAQUETE",
			TextSize = 10,
			Font = Enum.Font.GothamBlack,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = Color3.fromRGB(14, 22, 16),
			BackgroundColor3 = Ui.Green,
			BackgroundTransparency = 0,
		}, card)
		Ui.corner(bTag, 3)

		Ui.label({
			Text = pr.title .. "  ·  +" .. Hud.money(pr.rublos),
			Position = UDim2.fromOffset(198, 9),
			Size = UDim2.new(1, -400, 0, 24),
			TextSize = 16,
			Font = Enum.Font.GothamBlack,
			TextColor3 = Ui.Green,
		}, card)
		Ui.label({
			Text = pr.subtitle,
			Position = UDim2.fromOffset(88, 38),
			Size = UDim2.new(1, -290, 0, 36),
			TextSize = 12,
			TextColor3 = Ui.Dim,
			TextWrapped = true,
		}, card)

		local btn = Ui.new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -16, 0.5, 0),
			Size = UDim2.fromOffset(176, 42),
			Text = "R$ " .. tostring(pr.priceRobux),
			TextSize = 17,
			Font = Enum.Font.GothamBlack,
			BackgroundColor3 = Color3.fromRGB(56, 134, 72),
			TextColor3 = Color3.fromRGB(240, 248, 240),
		}, card)
		Ui.corner(btn, 5)
		Ui.hover(btn, function()
			return Color3.fromRGB(56, 134, 72)
		end, function()
			return Color3.fromRGB(72, 160, 90)
		end)
		btn.Activated:Connect(function()
			Action:FireServer("buy_robux", pr.id)
		end)
	end
end

---------------------------------------------------------------- RENDERIZADO
local function itemSubtitle(offer: any, def: any): string
	local bits = { string.upper(offer.cat) }
	if def.weapon then
		table.insert(bits, "Cal. " .. def.weapon.cal)
		table.insert(bits, if def.weapon.auto then "Automático" else "Semiauto")
	elseif def.armor then
		table.insert(bits, "Clase " .. tostring(def.armor.class))
		table.insert(bits, "Dur. " .. tostring(def.armor.max))
	elseif def.ammo then
		table.insert(bits, string.format("Daño %d · Pen %d", def.ammo.dmg, def.ammo.pen))
	end
	table.insert(bits, string.format("%dx%d · %.1f kg", def.w, def.h, def.weight * (offer.count or 1)))
	return table.concat(bits, "  ·  ")
end

local function renderBuy()
	Ui.clear(buyScroll)
	for cat, btn in pairs(catButtons) do
		local active = cat == selectedCat
		btn.BackgroundColor3 = if active then Ui.Accent else Ui.Panel
		btn.TextColor3 = if active then Color3.fromRGB(18, 18, 14) else Ui.Text
	end
	for idx, offer in ipairs(Quests.Shop) do
		if selectedCat == "Todo" or offer.cat == selectedCat then
			local def = Items.Defs[offer.id]
			if def then
				local row = Ui.new(
					"Frame",
					{ Size = UDim2.new(1, -6, 0, 66), BackgroundColor3 = Ui.Surface, LayoutOrder = idx },
					buyScroll
				)
				Ui.corner(row, 5)
				Ui.stroke(row)
				itemThumb(row, offer.id, 52, UDim2.fromOffset(8, 7))

				local title = def.name .. (if offer.count and offer.count > 1 then "  x" .. offer.count else "")
				Ui.label({
					Text = title,
					Position = UDim2.fromOffset(72, 10),
					Size = UDim2.new(1, -300, 0, 22),
					TextSize = 15,
					Font = Enum.Font.GothamBold,
				}, row)
				Ui.label({
					Text = itemSubtitle(offer, def),
					Position = UDim2.fromOffset(72, 34),
					Size = UDim2.new(1, -300, 0, 18),
					TextSize = 11,
					TextColor3 = Ui.Dim,
					TextTruncate = Enum.TextTruncate.AtEnd,
				}, row)

				local canAfford = money >= offer.price
				Ui.label({
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -124, 0.5, 0),
					Size = UDim2.fromOffset(114, 24),
					Text = Hud.money(offer.price),
					TextXAlignment = Enum.TextXAlignment.Right,
					TextSize = 16,
					Font = Enum.Font.GothamBold,
					TextColor3 = if canAfford then Ui.Green else Ui.Red,
				}, row)
				local normalCol = if canAfford then Ui.Accent else Color3.fromRGB(46, 48, 46)
				local buyBtn = Ui.new("TextButton", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -10, 0.5, 0),
					Size = UDim2.fromOffset(104, 38),
					Text = "COMPRAR",
					TextSize = 13,
					Font = Enum.Font.GothamBold,
					BackgroundColor3 = normalCol,
					TextColor3 = if canAfford then Color3.fromRGB(18, 18, 14) else Ui.Dim,
				}, row)
				Ui.corner(buyBtn, 5)
				if canAfford then
					Ui.hover(buyBtn, function()
						return Ui.Accent
					end, function()
						return Color3.fromRGB(228, 204, 134)
					end)
				end
				buyBtn.Activated:Connect(function()
					Action:FireServer("buy", offer.id)
				end)
			end
		end
	end
end

local function renderSell()
	Ui.clear(sellScroll)
	local junkTotal, junkCount = 0, 0
	for _, it in ipairs(stashItems) do
		local d = Items.Defs[it.id]
		if d and d.kind == "junk" then
			junkCount += 1
			junkTotal += math.max(100, math.floor(Inv.value({ items = { it } }) * Quests.SellRate))
		end
	end
	sellJunkBtn.Text = if junkCount > 0
		then string.format("VENDER CHATARRA (%d)  ·  +%s", junkCount, Hud.money(junkTotal))
		else "SIN OBJETOS DE VALOR EN EL ALIJO"

	local sorted = table.clone(stashItems)
	table.sort(sorted, function(a, b)
		local da, db = Items.Defs[a.id], Items.Defs[b.id]
		local ja = if da and da.kind == "junk" then 1 else 0
		local jb = if db and db.kind == "junk" then 1 else 0
		if ja ~= jb then
			return ja > jb
		end
		return (da and da.value or 0) > (db and db.value or 0)
	end)
	if #sorted == 0 then
		Ui.label({
			Text = "Tu alijo está vacío.",
			Size = UDim2.new(1, 0, 0, 40),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = Ui.Dim,
		}, sellScroll)
		return
	end
	for idx, item in ipairs(sorted) do
		local def = Items.Defs[item.id]
		if def then
			local sellPrice = math.max(100, math.floor(Inv.value({ items = { item } }) * Quests.SellRate))
			local row = Ui.new(
				"Frame",
				{ Size = UDim2.new(1, -6, 0, 52), BackgroundColor3 = Ui.Surface, LayoutOrder = idx },
				sellScroll
			)
			Ui.corner(row, 5)
			Ui.stroke(row)
			itemThumb(row, item.id, 40, UDim2.fromOffset(6, 6))

			local label = def.name .. (if item.count and item.count > 1 then " x" .. item.count else "")
			Ui.label({
				Text = label,
				Position = UDim2.fromOffset(54, 6),
				Size = UDim2.new(1, -220, 0, 20),
				TextSize = 13,
				Font = Enum.Font.GothamBold,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, row)
			Ui.label({
				Text = if def.kind == "junk" then "VALOR / CHATARRA" else string.upper(def.kind),
				Position = UDim2.fromOffset(54, 27),
				Size = UDim2.new(1, -220, 0, 16),
				TextSize = 10,
				TextColor3 = if def.rare then Color3.fromRGB(184, 146, 224) else Ui.Dim,
			}, row)

			Ui.label({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -88, 0.5, 0),
				Size = UDim2.fromOffset(88, 20),
				Text = "+" .. Hud.money(sellPrice),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextSize = 13,
				Font = Enum.Font.GothamBold,
				TextColor3 = Ui.Green,
			}, row)
			local sBtn = Ui.new("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.fromOffset(74, 32),
				Text = "VENDER",
				TextSize = 11,
				Font = Enum.Font.GothamBold,
				BackgroundColor3 = Color3.fromRGB(64, 54, 36),
				TextColor3 = Ui.Accent,
			}, row)
			Ui.corner(sBtn, 4)
			Ui.stroke(sBtn)
			Ui.hover(sBtn, function()
				return Color3.fromRGB(64, 54, 36)
			end, function()
				return Color3.fromRGB(84, 70, 44)
			end)
			sBtn.Activated:Connect(function()
				Action:FireServer("sell", item.uid)
			end)
		end
	end
end

local KIND_TAG: { [string]: { string | Color3 } } = {
	extract = { "EXTRACCIÓN", Ui.Green },
	kill = { "COMBATE", Ui.Red },
	deliver = { "SUMINISTRO", Ui.Cyan },
}

local function renderQuests()
	Ui.clear(questsScroll)
	local doneCount = 0
	for idx, q in ipairs(Quests.List) do
		local st = questState[q.id] or { progress = 0, claimed = false }
		if st.claimed then
			doneCount += 1
		end
		local ready = not st.claimed and st.progress >= q.goal
		local tagInfo = KIND_TAG[q.kind] or { "MISIÓN", Ui.Accent }

		local card = Ui.new("Frame", {
			Size = UDim2.new(1, -8, 0, 114),
			BackgroundColor3 = if st.claimed
				then Color3.fromRGB(22, 29, 24)
				elseif ready then Color3.fromRGB(36, 34, 26)
				else Ui.Surface,
			LayoutOrder = idx,
		}, questsScroll)
		Ui.corner(card, 6)
		Ui.stroke(
			card,
			if ready then Ui.Accent elseif st.claimed then Color3.fromRGB(62, 102, 66) else Ui.Line,
			if ready then 1.5 else 1
		)

		-- Banda lateral de color según tipo de contrato
		local stripe = Ui.new("Frame", {
			Size = UDim2.new(0, 4, 1, -12),
			Position = UDim2.fromOffset(0, 6),
			BackgroundColor3 = tagInfo[2] :: Color3,
		}, card)
		Ui.corner(stripe, 2)

		-- Etiqueta de tipo + Título
		local badge = Ui.label({
			Position = UDim2.fromOffset(14, 10),
			Size = UDim2.fromOffset(92, 18),
			Text = tagInfo[1] :: string,
			TextSize = 10,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = tagInfo[2] :: Color3,
			BackgroundColor3 = Ui.Bg,
			BackgroundTransparency = 0,
		}, card)
		Ui.corner(badge, 3)
		Ui.stroke(badge, tagInfo[2] :: Color3, 1, 0.4)

		Ui.label({
			Text = q.title,
			Position = UDim2.fromOffset(114, 8),
			Size = UDim2.new(1, -480, 0, 22),
			TextSize = 17,
			Font = Enum.Font.GothamBlack,
			TextColor3 = if ready then Ui.Accent else Ui.Text,
		}, card)
		Ui.label({
			Text = q.desc,
			Position = UDim2.fromOffset(14, 34),
			Size = UDim2.new(1, -390, 0, 22),
			TextSize = 12,
			TextColor3 = Ui.Dim,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, card)

		-- Barra de progreso con texto
		local pct = math.clamp(st.progress / math.max(1, q.goal), 0, 1)
		local pBack = Ui.new(
			"Frame",
			{ Position = UDim2.fromOffset(14, 62), Size = UDim2.new(1, -390, 0, 10), BackgroundColor3 = Ui.Bg },
			card
		)
		Ui.corner(pBack, 4)
		local pFill = Ui.new("Frame", {
			Size = UDim2.fromScale(pct, 1),
			BackgroundColor3 = if st.claimed then Ui.Green elseif ready then Ui.Accent else tagInfo[2] :: Color3,
		}, pBack)
		Ui.corner(pFill, 4)
		Ui.label({
			Text = string.format(
				"PROGRESO: %d / %d  (%d%%)",
				math.min(st.progress, q.goal),
				q.goal,
				math.floor(pct * 100)
			),
			Position = UDim2.fromOffset(14, 78),
			Size = UDim2.fromOffset(260, 18),
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			TextColor3 = if ready then Ui.Accent else Ui.Dim,
		}, card)

		-- Recompensas visuales (Rublos + Miniaturas 3D de objetos)
		local rewX = -356
		local rewMoney = Ui.label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -214, 0, 14),
			Size = UDim2.fromOffset(140, 22),
			Text = "+" .. Hud.money(q.rewardMoney or 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextSize = 16,
			Font = Enum.Font.GothamBlack,
			TextColor3 = Ui.Green,
		}, card)
		local _ = rewMoney
		local _ = rewX
		for i, rw in ipairs(q.rewardItems or {}) do
			local tb = itemThumb(card, rw.id, 46, UDim2.new(1, -214 - i * 54, 0, 46))
			if rw.count and rw.count > 1 then
				Ui.label({
					AnchorPoint = Vector2.new(1, 1),
					Position = UDim2.new(1, -3, 1, -2),
					Size = UDim2.fromOffset(30, 14),
					Text = "x" .. rw.count,
					TextSize = 10,
					Font = Enum.Font.GothamBold,
					TextXAlignment = Enum.TextXAlignment.Right,
					TextColor3 = Ui.Accent,
				}, tb)
			end
		end

		-- Botón de acción derecho
		if st.claimed then
			local doneLbl = Ui.label({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -16, 0.5, 0),
				Size = UDim2.fromOffset(186, 40),
				Text = "✓ COMPLETADA",
				TextXAlignment = Enum.TextXAlignment.Center,
				TextSize = 14,
				Font = Enum.Font.GothamBlack,
				TextColor3 = Ui.Green,
				BackgroundColor3 = Color3.fromRGB(24, 42, 28),
				BackgroundTransparency = 0,
			}, card)
			Ui.corner(doneLbl, 5)
			Ui.stroke(doneLbl, Color3.fromRGB(68, 120, 74))
		elseif ready then
			local btn = Ui.new("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -16, 0.5, 0),
				Size = UDim2.fromOffset(186, 42),
				Text = "★ RECLAMAR",
				TextSize = 14,
				Font = Enum.Font.GothamBlack,
				BackgroundColor3 = Ui.Accent,
				TextColor3 = Color3.fromRGB(18, 18, 14),
			}, card)
			Ui.corner(btn, 5)
			Ui.hover(btn, function()
				return Ui.Accent
			end, function()
				return Color3.fromRGB(230, 206, 136)
			end)
			btn.Activated:Connect(function()
				Action:FireServer("quest_claim", q.id)
			end)
		elseif q.kind == "deliver" then
			local btn = Ui.new("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -16, 0.5, 0),
				Size = UDim2.fromOffset(186, 40),
				Text = "ENTREGAR DEL ALIJO",
				TextSize = 12,
				Font = Enum.Font.GothamBold,
				BackgroundColor3 = Color3.fromRGB(48, 66, 68),
				TextColor3 = Ui.Text,
			}, card)
			Ui.corner(btn, 5)
			Ui.stroke(btn, Ui.Cyan)
			Ui.hover(btn, function()
				return Color3.fromRGB(48, 66, 68)
			end, function()
				return Color3.fromRGB(62, 84, 86)
			end)
			btn.Activated:Connect(function()
				Action:FireServer("quest_deliver", q.id)
			end)
		else
			local progLbl = Ui.label({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -16, 0.5, 0),
				Size = UDim2.fromOffset(186, 38),
				Text = "EN CURSO",
				TextXAlignment = Enum.TextXAlignment.Center,
				TextSize = 13,
				Font = Enum.Font.GothamBold,
				TextColor3 = Ui.Dim,
				BackgroundColor3 = Ui.Bg,
				BackgroundTransparency = 0.2,
			}, card)
			Ui.corner(progLbl, 5)
			Ui.stroke(progLbl)
		end
	end
	qSummary.Text = string.format("COMPLETADAS: %d / %d", doneCount, #Quests.List)
end

for cat, btn in pairs(catButtons) do
	btn.Activated:Connect(function()
		selectedCat = cat
		renderBuy()
	end)
end

function TraderUi.readyCount(): number
	local n = 0
	for _, q in ipairs(Quests.List) do
		local st = questState[q.id]
		if st and not st.claimed and st.progress >= q.goal then
			n += 1
		end
	end
	return n
end

function TraderUi.updateProfile(newMoney: number, newQuests: any, newPasses: any?)
	money = newMoney or 0
	questState = newQuests or {}
	if newPasses ~= nil then
		ownedPasses = newPasses
	end
	walletLabel.Text = Hud.money(money)
	robuxWallet.Text = Hud.money(money)
	if currentMode == "shop" then
		renderBuy()
	elseif currentMode == "quests" then
		renderQuests()
	elseif currentMode == "robux" then
		renderRobux()
	end
end

function TraderUi.updateStash(invData: any)
	if invData and invData.right and invData.right.kind == "stash" and invData.right.grid then
		stashItems = invData.right.grid.items or {}
		if currentMode == "shop" then
			renderSell()
		end
	end
end

function TraderUi.setMode(mode: string)
	currentMode = mode
	local open = mode == "shop" or mode == "quests" or mode == "robux"
	gui.Enabled = open
	shopPanel.Visible = mode == "shop"
	questsPanel.Visible = mode == "quests"
	robuxPanel.Visible = mode == "robux"
	if mode == "shop" then
		walletLabel.Text = Hud.money(money)
		buyScroll.CanvasPosition = Vector2.zero
		sellScroll.CanvasPosition = Vector2.zero
		renderBuy()
		renderSell()
	elseif mode == "quests" then
		questsScroll.CanvasPosition = Vector2.zero
		renderQuests()
	elseif mode == "robux" then
		robuxScroll.CanvasPosition = Vector2.zero
		renderRobux()
	end
end

function TraderUi.hide()
	TraderUi.setMode("none")
end

return TraderUi
