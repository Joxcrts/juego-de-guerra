-- MENU: Hub táctico superior con pestañas (Alijo, Comerciante, Misiones), cartera, mapa y despliegue.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Hud = require(script.Parent.Hud)
local Ui = require(script.Parent.Ui)
local Perf = require(script.Parent.Perf)
local Action = Shared:WaitForChild("Remotes").Action

local Menu = {}
Menu.onTab = function(_: string) end

local gui = Ui.screen("Menu", 12)
gui.Enabled = false

-- Barra superior táctica (72px) con acento dorado superior y diseño adaptable
local bar =
	Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 72), BackgroundColor3 = Ui.Bg, BackgroundTransparency = 0.04 }, gui)
Ui.new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Ui.Accent, BackgroundTransparency = 0.35 }, bar)
Ui.new("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Ui.Line }, bar)

-- Identidad del juego (izquierda)
local brandBox = Ui.new(
	"Frame",
	{ Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(220, 52), BackgroundTransparency = 1 },
	bar
)
Ui.label({
	Text = "GOLPE CRUCIAL",
	Position = UDim2.fromOffset(0, 2),
	Size = UDim2.fromOffset(220, 26),
	TextSize = 23,
	Font = Enum.Font.GothamBlack,
	TextColor3 = Ui.Text,
}, brandBox)
local liveDot = Ui.new(
	"Frame",
	{ Position = UDim2.fromOffset(2, 34), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = Ui.Green },
	brandBox
)
Ui.corner(liveDot, 8)
local subInfo = Ui.label({
	Text = "ZONA DE GUERRA · EN LÍNEA",
	Position = UDim2.fromOffset(16, 30),
	Size = UDim2.fromOffset(204, 16),
	TextSize = 11,
	TextColor3 = Ui.Dim,
}, brandBox)

-- Pestañas de navegación del Hub (Alijo / Comerciante / Misiones / Tienda R$)
local navFrame = Ui.new(
	"Frame",
	{ Position = UDim2.fromOffset(236, 14), Size = UDim2.fromOffset(490, 44), BackgroundTransparency = 1 },
	bar
)
local tabBtns: { [string]: TextButton } = {}
local tabLines: { [string]: Frame } = {}
local tabDefs = {
	{ "inv", "ALIJO", 0, 92 },
	{ "shop", "COMERCIANTE", 98, 128 },
	{ "quests", "MISIONES", 232, 114 },
	{ "robux", "★ TIENDA R$", 352, 126 },
}
local activeTab = "inv"

for _, td in ipairs(tabDefs) do
	local key = td[1] :: string
	local isRobux = key == "robux"
	local baseCol = if isRobux then Color3.fromRGB(48, 42, 24) else Ui.Panel
	local b = Ui.new("TextButton", {
		Position = UDim2.fromOffset(td[3], 0),
		Size = UDim2.fromOffset(td[4], 44),
		Text = td[2],
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		BackgroundColor3 = baseCol,
		TextColor3 = if isRobux then Ui.Accent else Ui.Text,
	}, navFrame)
	Ui.corner(b, 5)
	Ui.stroke(b, if isRobux then Ui.Accent else Ui.Line)
	local underline = Ui.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(0.82, 0, 0, 3),
		BackgroundColor3 = Ui.Accent,
		Visible = false,
	}, b)
	Ui.corner(underline, 2)
	tabBtns[key] = b
	tabLines[key] = underline
	Ui.hover(b, function()
		return if activeTab == key
			then Color3.fromRGB(58, 52, 32)
			elseif isRobux then Color3.fromRGB(48, 42, 24)
			else Ui.Panel
	end, function()
		return if activeTab == key
			then Color3.fromRGB(68, 60, 38)
			elseif isRobux then Color3.fromRGB(64, 56, 32)
			else Ui.Surface
	end)
end

-- Insignia de misiones listas para reclamar
local questBadge = Ui.label({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -5, 0, 4),
	Size = UDim2.fromOffset(20, 18),
	Text = "0",
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = Color3.fromRGB(18, 18, 14),
	BackgroundColor3 = Ui.Accent,
	BackgroundTransparency = 0,
	Visible = false,
}, tabBtns.quests)
Ui.corner(questBadge, 9)

-- Bloque derecho: Cartera + Mapa + Equipar + Desplegar
local rightBox = Ui.new("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -14, 0.5, 0),
	Size = UDim2.fromOffset(748, 48),
	BackgroundTransparency = 1,
}, bar)

-- Cápsula de saldo (Rublos y estadísticas)
local perfBtn = Ui.new("TextButton", {
	Position = UDim2.fromOffset(0, 2),
	Size = UDim2.fromOffset(90, 44),
	Text = "FPS\n" .. Perf.label(),
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	BackgroundColor3 = Ui.Panel,
	TextColor3 = Ui.Green,
}, rightBox)
Ui.corner(perfBtn, 5)
Ui.stroke(perfBtn, Ui.Line)
Ui.hover(perfBtn, function()
	return Ui.Panel
end, function()
	return Ui.Surface
end)
local function syncPerfBtn()
	local m = Perf.mode()
	perfBtn.Text = "FPS\n" .. Perf.label()
	perfBtn.TextColor3 = if m == "bajo" then Ui.Green elseif m == "medio" then Ui.Accent else Ui.Text
end
perfBtn.Activated:Connect(function()
	Perf.cycle()
end)
Perf.onChange(syncPerfBtn)
syncPerfBtn()

local walletPill = Ui.new("Frame", {
	Position = UDim2.fromOffset(98, 2),
	Size = UDim2.fromOffset(172, 44),
	BackgroundColor3 = Color3.fromRGB(18, 24, 20),
}, rightBox)
Ui.corner(walletPill, 5)
Ui.stroke(walletPill, Color3.fromRGB(64, 96, 68))
local moneyText = Ui.label({
	Text = "50.000 ₽",
	Position = UDim2.fromOffset(10, 4),
	Size = UDim2.new(1, -16, 0, 20),
	TextSize = 16,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Green,
}, walletPill)
local statsText = Ui.label({
	Text = "Extr. 0  ·  Bajas 0",
	Position = UDim2.fromOffset(10, 24),
	Size = UDim2.new(1, -16, 0, 16),
	TextSize = 11,
	TextColor3 = Ui.Dim,
}, walletPill)

local place = Ui.new("TextButton", {
	Position = UDim2.fromOffset(278, 2),
	Size = UDim2.fromOffset(162, 44),
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	TextWrapped = true,
	BackgroundColor3 = Ui.Panel,
}, rightBox)
Ui.corner(place, 5)
Ui.stroke(place)
Ui.hover(place, function()
	return Ui.Panel
end, function()
	return Ui.Surface
end)

local kit = Ui.new("TextButton", {
	Position = UDim2.fromOffset(448, 2),
	Size = UDim2.fromOffset(132, 44),
	Text = "EQUIPAR RÁPIDO",
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	BackgroundColor3 = Ui.Panel,
}, rightBox)
Ui.corner(kit, 5)
Ui.stroke(kit)
Ui.hover(kit, function()
	return Ui.Panel
end, function()
	return Ui.Surface
end)

local go = Ui.new("TextButton", {
	Position = UDim2.fromOffset(588, 2),
	Size = UDim2.fromOffset(160, 44),
	Text = "▶ DESPLEGAR",
	TextSize = 16,
	Font = Enum.Font.GothamBlack,
	BackgroundColor3 = Ui.Accent,
	TextColor3 = Color3.fromRGB(18, 18, 14),
}, rightBox)
Ui.corner(go, 5)
Ui.hover(go, function()
	return Ui.Accent
end, function()
	return Color3.fromRGB(228, 204, 134)
end)

-- Escalado automático de la barra superior para pantallas pequeñas o móviles
local barScale = Ui.new("UIScale", {}, bar)
local function fitBar()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local w = cam.ViewportSize.X
	barScale.Scale = if w < 1510 then math.clamp(w / 1510, 0.52, 1) else 1
	bar.Size = UDim2.new(1 / barScale.Scale, 0, 0, 72)
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(fitBar)
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitBar)
	fitBar()
end

local maps: { string } = {}
local index = 1
local busy = false
local lastData: any = nil

local function styleTabs()
	for name, btn in pairs(tabBtns) do
		local on = name == activeTab
		local isRobux = name == "robux"
		btn.BackgroundColor3 = if on
			then Color3.fromRGB(58, 52, 32)
			elseif isRobux then Color3.fromRGB(48, 42, 24)
			else Ui.Panel
		btn.TextColor3 = if on or isRobux then Ui.Accent else Ui.Text
		tabLines[name].Visible = on
	end
end

local function selectTab(name: string)
	activeTab = name
	styleTabs()
	Menu.onTab(name)
end
for name, btn in pairs(tabBtns) do
	btn.Activated:Connect(function()
		selectTab(name)
	end)
end

go.Activated:Connect(function()
	if maps[index] and not busy then
		busy = true
		go.Text = "CARGANDO..."
		Action:FireServer("deploy", maps[index])
		task.delay(12, function()
			busy = false
			go.Text = "▶ DESPLEGAR"
		end)
	end
end)
kit.Activated:Connect(function()
	Action:FireServer("kit")
end)
place.Activated:Connect(function()
	index = index % #maps + 1
	place.Text = "MAPA\n" .. maps[index]
end)

local function refreshInfo()
	if not lastData then
		return
	end
	local s = lastData.stats
	local isVip = lastData.passes
		and (lastData.passes.vip_stash or lastData.passes.omega_case or lastData.passes.gamma_case)
	moneyText.Text = Hud.money(lastData.money or 0)
	statsText.Text = string.format("%sExtr. %d · Bajas %d", if isVip then "★VIP · " else "", s.extracts, s.kills)
	subInfo.Text = if lastData.saved then "ZONA DE GUERRA · GUARDADO ACTIVO" else "ZONA DE GUERRA · MODO LOCAL"
end

function Menu.setQuestBadge(readyCount: number)
	questBadge.Visible = readyCount > 0
	questBadge.Text = tostring(readyCount)
end

function Menu.updateProfile(p: any)
	if not lastData then
		return
	end
	lastData.money = p.money
	lastData.value = p.value
	lastData.passes = p.passes or lastData.passes
	lastData.stats = p.stats or lastData.stats
	refreshInfo()
end

function Menu.show(data: any)
	lastData = data
	gui.Enabled = true
	fitBar()
	busy = false
	go.Text = "▶ DESPLEGAR"
	refreshInfo()
	maps = data.maps
	index = math.clamp(index, 1, #maps)
	place.Text = "MAPA\n" .. maps[index]
	selectTab("inv")
end

function Menu.hide()
	gui.Enabled = false
end

return Menu
