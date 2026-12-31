-- HUD: visor táctico bodycam con brújula, silueta de salud, energía/agua, tarjetas de misiones y extracciones.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Config = require(Shared.Config)
local Items = require(Shared.Items)
local Quests = require(Shared.Quests)
local Bodycam = require(script.Parent.Bodycam)
local Minimap = require(script.Parent.Minimap)
local Ui = require(script.Parent.Ui)

local Hud = {}
local gui = Ui.screen("Hud", 5)
local raid = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, gui)

-- Viñeta de lente bodycam
for _, v in ipairs({
	{ UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 0), 90 },
	{ UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 0.72), 270 },
	{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0, 0), 0 },
	{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0.78, 0), 180 },
}) do
	local f = Ui.new("Frame", { Size = v[1], Position = v[2], BackgroundColor3 = Color3.new(0, 0, 0) }, raid)
	Ui.new("UIGradient", { Rotation = v[3], Transparency = NumberSequence.new(1 - Config.Bodycam.DarkVignette, 1) }, f)
end

-- Esquinas sutiles de visor táctico bodycam
local bracketCol = Color3.fromRGB(220, 224, 214)
local function cornerBracket(xScale, xOff, yScale, yOff, sx, sy)
	Ui.new("Frame", {
		Position = UDim2.new(xScale, xOff, yScale, yOff),
		Size = UDim2.fromOffset(18, 2),
		BackgroundColor3 = bracketCol,
		BackgroundTransparency = 0.62,
	}, raid)
	Ui.new("Frame", {
		Position = UDim2.new(xScale, xOff + (if sx < 0 then 16 else 0), yScale, yOff + (if sy < 0 then -16 else 0)),
		Size = UDim2.fromOffset(2, 18),
		BackgroundColor3 = bracketCol,
		BackgroundTransparency = 0.62,
	}, raid)
end
cornerBracket(0, 14, 0, 14, 1, 1)
cornerBracket(1, -32, 0, 14, -1, 1)
cornerBracket(0, 14, 1, -16, 1, -1)
cornerBracket(1, -32, 1, -16, -1, -1)

local pain = Ui.new(
	"Frame",
	{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(120, 12, 10), BackgroundTransparency = 1 },
	raid
)

---------------------------------------------------------------- BRÚJULA TÁCTICA SUPERIOR
local compassBox = Ui.new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 16),
	Size = UDim2.fromOffset(320, 38),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.35,
	ClipsDescendants = true,
}, raid)
Ui.corner(compassBox, 5)
Ui.stroke(compassBox, Ui.Line, 1, 0.35)
local compassDeg = Ui.label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 2),
	Size = UDim2.fromOffset(120, 16),
	Text = "000° N",
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Accent,
}, compassBox)
local compassStrip = Ui.label({
	Position = UDim2.fromOffset(0, 17),
	Size = UDim2.new(1, 0, 0, 18),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 12,
	TextColor3 = Ui.Text,
	TextTransparency = 0.15,
}, compassBox)
Ui.new("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 1),
	Size = UDim2.fromOffset(2, 6),
	BackgroundColor3 = Ui.Accent,
}, compassBox)

---------------------------------------------------------------- CABECERA BODYCAM (DERECHA) Y RELOJ (IZQUIERDA)
local topCard = Ui.new("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 20),
	Size = UDim2.fromOffset(252, 50),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.38,
}, raid)
Ui.corner(topCard, 5)
Ui.stroke(topCard, Ui.Line, 1, 0.45)
local rec = Ui.new("Frame", {
	Position = UDim2.fromOffset(12, 11),
	Size = UDim2.fromOffset(10, 10),
	BackgroundColor3 = Color3.fromRGB(235, 44, 36),
}, topCard)
Ui.corner(rec, 10)
local top = Ui.label({
	Position = UDim2.fromOffset(28, 6),
	Size = UDim2.new(1, -36, 0, 38),
	TextXAlignment = Enum.TextXAlignment.Right,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextSize = 13,
	TextStrokeTransparency = 0.7,
}, topCard)

local clockCard = Ui.new("Frame", {
	Position = UDim2.fromOffset(24, 20),
	Size = UDim2.fromOffset(210, 44),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.38,
}, raid)
Ui.corner(clockCard, 5)
Ui.stroke(clockCard, Ui.Line, 1, 0.45)
local mapTag = Ui.label({
	Text = "POLÍGONO NORTE",
	Position = UDim2.fromOffset(12, 4),
	Size = UDim2.new(1, -24, 0, 14),
	TextSize = 10,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Dim,
}, clockCard)
local clock = Ui.label({
	Position = UDim2.fromOffset(12, 18),
	Size = UDim2.new(1, -24, 0, 22),
	TextSize = 17,
	Font = Enum.Font.GothamBlack,
}, clockCard)

Minimap.create(raid)

-- Tarjeta de extracciones [O] (a la derecha del minimapa)
local exitCard = Ui.new("Frame", {
	Position = UDim2.fromOffset(24, 72),
	Size = UDim2.fromOffset(265, 134),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.3,
	Visible = false,
}, raid)
Ui.corner(exitCard, 5)
Ui.stroke(exitCard, Ui.Green, 1, 0.35)
local exits = Ui.label({
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(1, -20, 1, -14),
	TextYAlignment = Enum.TextYAlignment.Top,
	TextSize = 13,
	TextColor3 = Ui.Green,
}, exitCard)

-- Tarjeta de misiones activas [J] (derecha)
local questCard = Ui.new("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 78),
	Size = UDim2.fromOffset(300, 142),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.3,
	Visible = false,
}, raid)
Ui.corner(questCard, 5)
Ui.stroke(questCard, Ui.Accent, 1, 0.35)
local questLog = Ui.label({
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(1, -22, 1, -14),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextSize = 12,
	TextColor3 = Ui.Accent,
	TextWrapped = true,
}, questCard)

---------------------------------------------------------------- MINI SILUETA DE SALUD + VITALS (INFERIOR IZQUIERDA)
local healthCard = Ui.new("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 24, 1, -24),
	Size = UDim2.fromOffset(276, 114),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.32,
}, raid)
Ui.corner(healthCard, 6)
Ui.stroke(healthCard, Ui.Line, 1, 0.35)

local silBox = Ui.new(
	"Frame",
	{ Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(58, 96), BackgroundTransparency = 1 },
	healthCard
)
local miniParts: { [string]: { frame: Frame, stroke: UIStroke } } = {}
local MINI_LAYOUT: { [string]: { number } } = {
	Head = { 21, 2, 16, 16, 8 },
	Chest = { 16, 20, 26, 22, 4 },
	Stomach = { 18, 44, 22, 14, 4 },
	RightArm = { 4, 21, 10, 34, 4 },
	LeftArm = { 44, 21, 10, 34, 4 },
	RightLeg = { 16, 60, 11, 34, 4 },
	LeftLeg = { 31, 60, 11, 34, 4 },
}
for name, p in pairs(MINI_LAYOUT) do
	local f = Ui.new(
		"Frame",
		{ Position = UDim2.fromOffset(p[1], p[2]), Size = UDim2.fromOffset(p[3], p[4]), BackgroundColor3 = Ui.Green },
		silBox
	)
	Ui.corner(f, p[5])
	local st = Instance.new("UIStroke")
	st.Color = Ui.Bg
	st.Thickness = 1.5
	st.Parent = f
	miniParts[name] = { frame = f, stroke = st }
end

local hpLabel = Ui.label({
	Text = "SALUD 100%",
	Position = UDim2.fromOffset(78, 8),
	Size = UDim2.fromOffset(188, 16),
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Text,
}, healthCard)
local status = Ui.label({
	Position = UDim2.fromOffset(78, 25),
	Size = UDim2.fromOffset(190, 42),
	TextYAlignment = Enum.TextYAlignment.Top,
	TextSize = 11,
	RichText = true,
	TextWrapped = true,
}, healthCard)

-- Barras de Energía, Hidratación y Resistencia
local function miniBar(y: number, tag: string, col: Color3): Frame
	Ui.label({
		Text = tag,
		Position = UDim2.fromOffset(78, y - 2),
		Size = UDim2.fromOffset(34, 12),
		TextSize = 9,
		Font = Enum.Font.GothamBold,
		TextColor3 = Ui.Dim,
	}, healthCard)
	local back = Ui.new("Frame", {
		Position = UDim2.fromOffset(112, y),
		Size = UDim2.fromOffset(152, 6),
		BackgroundColor3 = Color3.fromRGB(16, 18, 18),
	}, healthCard)
	Ui.corner(back, 3)
	local fill = Ui.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = col }, back)
	Ui.corner(fill, 3)
	return fill
end
local energyBar = miniBar(72, "ENRG", Ui.Accent)
local waterBar = miniBar(84, "AGUA", Ui.Cyan)
local stamina = miniBar(96, "ESTM", Ui.Text)

-- Indicador discreto de postura táctica (encima de la tarjeta de salud)
local stancePill = Ui.new("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 24, 1, -144),
	Size = UDim2.fromOffset(144, 22),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.34,
}, raid)
Ui.corner(stancePill, 4)
Ui.stroke(stancePill, Ui.Line, 1, 0.4)
local stanceLabel = Ui.label({
	Text = "▮  DE PIE",
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -20, 1, 0),
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Text,
}, stancePill)

---------------------------------------------------------------- INFERIOR DERECHA: ARMA, CARGADOR Y GUÍA DE TECLAS
local weaponCard = Ui.new("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -24, 1, -24),
	Size = UDim2.fromOffset(330, 56),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.36,
}, raid)
Ui.corner(weaponCard, 6)
Ui.stroke(weaponCard, Ui.Line, 1, 0.4)
local weaponName = Ui.label({
	Text = "SIN ARMA",
	Position = UDim2.fromOffset(12, 6),
	Size = UDim2.new(1, -24, 0, 20),
	TextXAlignment = Enum.TextXAlignment.Right,
	TextSize = 15,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Text,
}, weaponCard)
local ammo = Ui.label({
	Text = "",
	Position = UDim2.fromOffset(12, 26),
	Size = UDim2.new(1, -24, 0, 18),
	TextXAlignment = Enum.TextXAlignment.Right,
	TextSize = 12,
	TextColor3 = Ui.Accent,
	TextTransparency = 0.15,
}, weaponCard)
Ui.label({
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -24, 1, -84),
	Size = UDim2.fromOffset(560, 18),
	Text = "[C] Agachar · [Z] Acostarse · [TAB] Equipo · [R] Recargar · [T] Láser · [O] Salidas · [J] Misiones · [M] Mapa · [P] FPS",
	TextXAlignment = Enum.TextXAlignment.Right,
	TextSize = 11,
	TextColor3 = Ui.Dim,
	TextStrokeTransparency = 0.7,
}, raid)

---------------------------------------------------------------- BARRA DE PROGRESO CENTRAL Y AVISOS
local progCard = Ui.new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.74),
	Size = UDim2.fromOffset(340, 48),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.2,
	Visible = false,
}, raid)
Ui.corner(progCard, 6)
Ui.stroke(progCard, Ui.Accent, 1, 0.3)
local center = Ui.label({
	Position = UDim2.fromOffset(12, 6),
	Size = UDim2.new(1, -24, 0, 22),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Text,
}, progCard)
local barBack = Ui.new("Frame", {
	Position = UDim2.fromOffset(16, 33),
	Size = UDim2.new(1, -32, 0, 6),
	BackgroundColor3 = Color3.fromRGB(16, 18, 18),
}, progCard)
Ui.corner(barBack, 3)
local bar = Ui.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.Accent }, barBack)
Ui.corner(bar, 3)

local toastGui = Ui.screen("Avisos", 30)
local toastFrame = Ui.new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 88),
	Size = UDim2.fromOffset(520, 36),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 20,
}, toastGui)
Ui.corner(toastFrame, 5)
local toastStroke = Instance.new("UIStroke")
toastStroke.Color = Ui.Accent
toastStroke.Thickness = 1
toastStroke.Transparency = 1
toastStroke.Parent = toastFrame
local toast = Ui.label({
	Size = UDim2.fromScale(1, 1),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Text,
	TextTransparency = 1,
	ZIndex = 21,
}, toastFrame)

-- Pantalla de resultado de incursión
local result = Ui.new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.25,
	Visible = false,
	ZIndex = 10,
}, gui)
local resBox = Ui.new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.48),
	Size = UDim2.fromOffset(620, 170),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.08,
	ZIndex = 11,
}, result)
Ui.corner(resBox, 8)
Ui.stroke(resBox, Ui.Accent, 1.5, 0.3)
local resultTitle = Ui.label({
	Position = UDim2.fromOffset(20, 26),
	Size = UDim2.new(1, -40, 0, 52),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 36,
	Font = Enum.Font.GothamBlack,
	ZIndex = 12,
}, resBox)
local resultText = Ui.label({
	Position = UDim2.fromOffset(20, 92),
	Size = UDim2.new(1, -40, 0, 44),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 17,
	TextColor3 = Ui.Dim,
	TextWrapped = true,
	ZIndex = 12,
}, resBox)

local ends, exitUntil, questUntil, task1, task1End, task1Time = 0, 0, 0, nil :: string?, 0, 1
local extracts: { any } = {}
local questState: { [string]: { progress: number, claimed: boolean } } = {}
local questTextCache = ""
local serial = math.random(1000, 9999)
local toastToken = 0

local function rebuildQuestText()
	local lines = { "MISIONES ACTIVAS [J]" }
	local shown = 0
	for _, q in ipairs(Quests.List) do
		local st = questState[q.id] or { progress = 0, claimed = false }
		if not st.claimed and shown < 5 then
			shown += 1
			local tag = if st.progress >= q.goal then "★ LISTA" else string.format("%d/%d", st.progress, q.goal)
			table.insert(lines, string.format("• %s  [%s]", q.title, tag))
		end
	end
	questTextCache = if shown > 0 then table.concat(lines, "\n") else ""
end

function Hud.setQuests(qs: any)
	questState = qs or {}
	rebuildQuestText()
	questUntil = os.clock() + 9
end

function Hud.showQuests()
	questUntil = os.clock() + 10
end

function Hud.money(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (out:gsub("^%.", "")) .. " ₽"
end

function Hud.notice(text: string)
	toastToken += 1
	local myToken = toastToken
	toast.Text = text
	toastFrame.Visible = true
	toastFrame.BackgroundTransparency = 0.14
	toastStroke.Transparency = 0.25
	toast.TextTransparency = 0
	task.delay(2.8, function()
		if toastToken ~= myToken then
			return
		end
		TweenService:Create(toastFrame, TweenInfo.new(0.55), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(toastStroke, TweenInfo.new(0.55), { Transparency = 1 }):Play()
		TweenService:Create(toast, TweenInfo.new(0.55), { TextTransparency = 1 }):Play()
		task.delay(0.6, function()
			if toastToken == myToken then
				toastFrame.Visible = false
			end
		end)
	end)
end

function Hud.startRaid(data: any)
	ends = os.clock() + data.time
	extracts = data.extracts
	mapTag.Text = string.upper(data.map or "POLÍGONO NORTE")
	exitUntil = os.clock() + 12
	questUntil = os.clock() + 12
	raid.Visible = true
	result.Visible = false
	Minimap.start(data.map, data.extracts)
	Hud.progress(nil)
	Hud.notice("Desplegado en " .. data.map .. "  ·  [O] Extracciones  ·  [J] Misiones")
end

function Hud.stopRaid()
	Minimap.stop()
	raid.Visible = false
	result.Visible = false
end

function Hud.showExtracts()
	exitUntil = os.clock() + 8
end

function Hud.progress(text: string?, time: number?)
	task1 = text
	task1Time = time or 1
	task1End = os.clock() + task1Time
	center.Text = text or ""
	progCard.Visible = text ~= nil
end

function Hud.setStance(stance: string)
	if stance == "crouch" then
		stanceLabel.Text = "▄  AGACHADO"
		stanceLabel.TextColor3 = Ui.Accent
	elseif stance == "prone" then
		stanceLabel.Text = "▬  ACOSTADO"
		stanceLabel.TextColor3 = Ui.Green
	else
		stanceLabel.Text = "▮  DE PIE"
		stanceLabel.TextColor3 = Ui.Text
	end
end

function Hud.ammo()
	local id = Bodycam.weapon
	local def = id and Items.Defs[id]
	local magDef = id and Items.Defs["mag_" .. id]
	if not (def and magDef) then
		weaponName.Text = "SIN ARMA"
		ammo.Text = ""
		return
	end
	weaponName.Text = string.upper(def.name)
	local n = Bodycam.mag
	local r = n / magDef.mag.cap
	ammo.Text = "Cargador: "
		.. (
			if n <= 0
				then "VACÍO"
				elseif r > 0.95 then "lleno"
				elseif r > 0.65 then "casi lleno"
				elseif r > 0.4 then "a la mitad"
				elseif r > 0.15 then "menos de la mitad"
				else "casi vacío"
		)
	ammo.TextColor3 = if n <= 0 then Ui.Red elseif r < 0.3 then Ui.Warn else Ui.Accent
end

function Hud.hurt(amount: number)
	pain.BackgroundTransparency = math.clamp(0.75 - amount / 120, 0.4, 0.8)
	TweenService:Create(pain, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
end

function Hud.health(h: any)
	local lines = {}
	local heavy, light, broken, gone = false, false, false, false
	local totalHp, totalMax = 0, 0
	for name, p in pairs(h.parts) do
		heavy = heavy or p.heavy
		light = light or p.light
		broken = broken or p.fracture
		gone = gone or (p.hp <= 0)
		totalHp += p.hp
		totalMax += p.max
		local mp = miniParts[name]
		if mp then
			local ratio = if p.max > 0 then p.hp / p.max else 0
			mp.frame.BackgroundColor3 = if p.hp <= 0
				then Color3.fromRGB(40, 40, 42)
				elseif ratio > 0.72 then Ui.Green
				elseif ratio > 0.38 then Ui.Warn
				else Ui.Red
			mp.stroke.Color = if p.heavy or p.light then Ui.Red elseif p.fracture then Ui.Warn else Ui.Bg
		end
	end
	hpLabel.Text = string.format("SALUD %d%%", math.floor(math.clamp(totalHp / math.max(1, totalMax), 0, 1) * 100))
	energyBar.Size = UDim2.fromScale(math.clamp((h.energy or 100) / 100, 0, 1), 1)
	waterBar.Size = UDim2.fromScale(math.clamp((h.water or 100) / 100, 0, 1), 1)
	if heavy then
		table.insert(lines, '<font color="#e0402f">HEMORRAGIA GRAVE</font>')
	end
	if light then
		table.insert(lines, '<font color="#d08050">Hemorragia leve</font>')
	end
	if broken then
		table.insert(lines, '<font color="#e6b060">Fractura</font>')
	end
	if gone then
		table.insert(lines, '<font color="#b0b0b0">Extremidad inutilizada</font>')
	end
	if h.painless > 0 then
		table.insert(lines, '<font color="#90c090">Analgésico activo</font>')
	end
	if h.energy <= 15 then
		table.insert(lines, if h.energy <= 0 then '<font color="#e0402f">SIN ENERGÍA</font>' else "Hambre")
	end
	if h.water <= 15 then
		table.insert(lines, if h.water <= 0 then '<font color="#e0402f">DESHIDRATADO</font>' else "Sed")
	end
	status.Text = if #lines > 0 then table.concat(lines, " · ") else '<font color="#7aa87a">Estado estable</font>'
end

function Hud.result(d: any)
	Hud.progress(nil)
	result.Visible = true
	local good = d.result == "extract"
	resultTitle.Text = if good
		then "EXTRACCIÓN COMPLETADA"
		elseif d.result == "lost" then "DESAPARECIDO EN COMBATE"
		else "HAS MUERTO"
	resultTitle.TextColor3 = if good then Ui.Green else Ui.Red
	local time = string.format("%d:%02d", d.time // 60, math.floor(d.time % 60))
	resultText.Text = if good
		then `Botín asegurado: {Hud.money(d.value)}   ·   Tiempo en zona: {time}`
		elseif d.result == "lost" then "Se acabó el tiempo de incursión. Pierdes todo excepto el contenedor seguro."
		else `Causa: {d.detail or "las heridas"}   ·   Equipo perdido: {Hud.money(d.value)}`
end

local CARDINALS = { "N", "NE", "E", "SE", "S", "SO", "O", "NO" }
local function headingLabel(deg: number): string
	local idx = (math.floor((deg + 22.5) / 45) % 8) + 1
	return CARDINALS[idx]
end

local nextTextUpdate = 0
RunService.Heartbeat:Connect(function()
	if not raid.Visible then
		return
	end
	local now = os.clock()
	stamina.Size = UDim2.fromScale(math.clamp(Bodycam.stamina / Config.Move.Stamina, 0, 1), 1)
	if task1 then
		bar.Size = UDim2.fromScale(math.clamp(1 - (task1End - now) / task1Time, 0, 1), 1)
	end
	if now < nextTextUpdate then
		return
	end
	nextTextUpdate = now + 0.2

	-- Brújula táctica
	local cam = workspace.CurrentCamera
	if cam then
		local lv = cam.CFrame.LookVector
		local deg = (math.deg(math.atan2(lv.X, -lv.Z)) % 360)
		local dir = headingLabel(deg)
		compassDeg.Text = string.format("%03d° %s", math.floor(deg), dir)
		local l1 = headingLabel((deg - 45) % 360)
		local l2 = headingLabel((deg - 22.5) % 360)
		local r1 = headingLabel((deg + 22.5) % 360)
		local r2 = headingLabel((deg + 45) % 360)
		compassStrip.Text = string.format("%s    ·    %s    ·    [%s]    ·    %s    ·    %s", l1, l2, dir, r1, r2)
	end

	-- Arma equipada
	local wid = Bodycam.weapon
	local wdef = wid and Items.Defs[wid]
	weaponName.Text = if wdef then string.upper(wdef.name) else "DESARMADO"

	-- Reloj y bodycam
	local date = os.date("*t") :: any
	top.Text = string.format(
		"REC  CS-BODYCAM X%d\n%04d-%02d-%02d  %02d:%02d:%02d",
		serial,
		date.year,
		date.month,
		date.day,
		date.hour,
		date.min,
		date.sec
	)
	rec.BackgroundTransparency = if now % 1.4 < 0.8 then 0 else 1
	local left = math.max(0, ends - now)
	clock.Text = string.format("%02d:%02d", left // 60, math.floor(left % 60))
	clock.TextColor3 = if left < 120 then Ui.Red else Ui.Text

	-- Tarjeta de extracciones
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local showEx = now < exitUntil and root ~= nil
	exitCard.Visible = showEx
	exitCard.Position = UDim2.fromOffset(24 + Minimap.width(), 72)
	if showEx and root then
		local lines = { "EXTRACCIONES [O]" }
		for _, e in ipairs(extracts) do
			table.insert(
				lines,
				string.format("▸ %s  (%d m)", e.name, ((root :: BasePart).Position - e.position).Magnitude * 0.28)
			)
		end
		exits.Text = table.concat(lines, "\n")
	end

	-- Tarjeta de misiones activas
	local showQ = now < questUntil and questTextCache ~= ""
	questCard.Visible = showQ
	if showQ then
		questLog.Text = questTextCache
	end
end)

return Hud
