-- TITLESCREEN: pantalla de inicio cinematográfica estilo shooter táctico con cámara en vivo, blur sutil y ajustes.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Action = Shared:WaitForChild("Remotes").Action
local Hud = require(script.Parent.Hud)
local Perf = require(script.Parent.Perf)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local TitleScreen = {}
TitleScreen.visible = false
TitleScreen.onStash = function() end
TitleScreen.onMapChanged = function(_: string) end

local gui = Ui.screen("TitleScreen", 14)
gui.Enabled = false

-- Efecto de desenfoque sutil para dar profundidad sobre la vista en vivo del mapa
local blur = Lighting:FindFirstChild("TitleScreenBlur")
if not (blur and blur:IsA("BlurEffect")) then
	blur = Instance.new("BlurEffect")
	blur.Name = "TitleScreenBlur"
	blur.Size = 0
	blur.Enabled = false
	blur.Parent = Lighting
end
local titleBlur = blur :: BlurEffect

-- Contenedor raíz
local root = Ui.new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
}, gui)

-- Velo cinematográfico lateral (oscuro a la izquierda para contraste, abierto a la derecha para ver el mapa)
local sideScrim = Ui.new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(7, 9, 9),
	BackgroundTransparency = 0,
}, root)
Ui.new("UIGradient", {
	Rotation = 0,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.14),
		NumberSequenceKeypoint.new(0.36, 0.34),
		NumberSequenceKeypoint.new(0.68, 0.78),
		NumberSequenceKeypoint.new(1, 0.92),
	}),
}, sideScrim)

-- Viñeta superior e inferior suave
local topGrad = Ui.new("Frame", {
	Size = UDim2.fromScale(1, 0.22),
	BackgroundColor3 = Color3.fromRGB(6, 8, 8),
	BackgroundTransparency = 0,
}, root)
Ui.new("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new(0.35, 1),
}, topGrad)

local botGrad = Ui.new("Frame", {
	Position = UDim2.fromScale(0, 0.78),
	Size = UDim2.fromScale(1, 0.22),
	BackgroundColor3 = Color3.fromRGB(6, 8, 8),
	BackgroundTransparency = 0,
}, root)
Ui.new("UIGradient", {
	Rotation = 270,
	Transparency = NumberSequence.new(0.3, 1),
}, botGrad)

-- Marcas sutiles de visor táctico en las esquinas derechas
local bracketCol = Color3.fromRGB(208, 184, 114)
Ui.new("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -28, 0, 28),
	Size = UDim2.fromOffset(26, 2),
	BackgroundColor3 = bracketCol,
	BackgroundTransparency = 0.55,
}, root)
Ui.new("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -28, 0, 28),
	Size = UDim2.fromOffset(2, 26),
	BackgroundColor3 = bracketCol,
	BackgroundTransparency = 0.55,
}, root)
Ui.new("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -28, 1, -28),
	Size = UDim2.fromOffset(26, 2),
	BackgroundColor3 = bracketCol,
	BackgroundTransparency = 0.55,
}, root)
Ui.new("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -28, 1, -28),
	Size = UDim2.fromOffset(2, 26),
	BackgroundColor3 = bracketCol,
	BackgroundTransparency = 0.55,
}, root)

-- Bloque principal centrado a la izquierda (escalado limpio en cualquier pantalla)
local content = Ui.new("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 74, 0.5, 10),
	Size = UDim2.fromOffset(470, 470),
	BackgroundTransparency = 1,
}, root)
local contentScale = Ui.new("UIScale", {}, content)

-- Barra vertical ámbar de acento junto al encabezado
Ui.new("Frame", {
	Position = UDim2.fromOffset(0, 6),
	Size = UDim2.fromOffset(3, 120),
	BackgroundColor3 = Ui.Accent,
}, content)

-- Etiqueta superior de estado
local liveDot = Ui.new("Frame", {
	Position = UDim2.fromOffset(18, 10),
	Size = UDim2.fromOffset(8, 8),
	BackgroundColor3 = Ui.Green,
}, content)
Ui.corner(liveDot, 8)

local statusTag = Ui.label({
	Text = "OPERACIÓN ACTIVA · EN LÍNEA",
	Position = UDim2.fromOffset(32, 6),
	Size = UDim2.fromOffset(420, 16),
	TextSize = 11,
	Font = Enum.Font.RobotoMono,
	TextColor3 = Ui.Green,
}, content)

-- Título principal GOLPE CRUCIAL
Ui.label({
	Text = "GOLPE CRUCIAL",
	Position = UDim2.fromOffset(16, 24),
	Size = UDim2.fromOffset(454, 58),
	TextSize = 50,
	Font = Enum.Font.GothamBlack,
	TextColor3 = Ui.Text,
	TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
	TextStrokeTransparency = 0.55,
}, content)

-- Subtítulo táctico
local subtitle = Ui.label({
	Text = "MODO LOCAL · POLÍGONO NORTE",
	Position = UDim2.fromOffset(18, 84),
	Size = UDim2.fromOffset(440, 20),
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Accent,
}, content)

-- Telemetría compacta del operador
local profileLine = Ui.label({
	Text = "50.000 ₽  ·  Extr. 0  ·  Bajas 0",
	Position = UDim2.fromOffset(18, 108),
	Size = UDim2.fromOffset(440, 18),
	TextSize = 12,
	Font = Enum.Font.RobotoMono,
	TextColor3 = Ui.Dim,
}, content)

-- Separador horizontal fino
Ui.new("Frame", {
	Position = UDim2.fromOffset(0, 144),
	Size = UDim2.fromOffset(370, 1),
	BackgroundColor3 = Ui.Line,
	BackgroundTransparency = 0.25,
}, content)

-- Helpers de sonido sutil para botones
local function playHoverSfx()
	pcall(function()
		Sfx.play("empty", 0.12, 1.45)
	end)
end

local function playClickSfx()
	pcall(function()
		Sfx.play("beep", 0.22, 1.15)
	end)
end

-- Constructor de botón táctico con hover suave via TweenService
local function makeMenuButton(
	y: number,
	height: number,
	labelText: string,
	isPrimary: boolean
): (TextButton, TextLabel, TextLabel)
	local baseBg = if isPrimary then Ui.Accent else Ui.Panel
	local hoverBg = if isPrimary then Color3.fromRGB(230, 208, 138) else Ui.Surface
	local baseTrans = if isPrimary then 0 else 0.16
	local hoverTrans = if isPrimary then 0 else 0.04
	local baseStroke = if isPrimary then Color3.fromRGB(240, 222, 160) else Ui.Line
	local hoverStroke = if isPrimary then Color3.fromRGB(255, 240, 186) else Ui.Accent

	local btn = Ui.new("TextButton", {
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.fromOffset(360, height),
		Text = "",
		BackgroundColor3 = baseBg,
		BackgroundTransparency = baseTrans,
	}, content)
	Ui.corner(btn, 5)
	local stroke = Instance.new("UIStroke")
	stroke.Color = baseStroke
	stroke.Thickness = if isPrimary then 1.2 else 1
	stroke.Transparency = if isPrimary then 0.2 else 0.3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = btn

	local notch = Ui.new("Frame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(0, 4, 1, 0),
		BackgroundColor3 = if isPrimary then Color3.fromRGB(28, 24, 14) else Ui.Accent,
		BackgroundTransparency = if isPrimary then 0.25 else 0.75,
	}, btn)
	Ui.corner(notch, 2)

	local lbl = Ui.label({
		Text = labelText,
		Position = UDim2.fromOffset(18, 0),
		Size = UDim2.new(1, -110, 1, 0),
		TextSize = if isPrimary then 17 else 14,
		Font = if isPrimary then Enum.Font.GothamBlack else Enum.Font.GothamBold,
		TextColor3 = if isPrimary then Color3.fromRGB(16, 16, 12) else Ui.Text,
	}, btn)

	local rightTag = Ui.label({
		Text = "",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(120, 20),
		TextSize = 11,
		Font = Enum.Font.RobotoMono,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = if isPrimary then Color3.fromRGB(40, 34, 18) else Ui.Dim,
	}, btn)

	local tiIn = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tiOut = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	btn.MouseEnter:Connect(function()
		playHoverSfx()
		TweenService:Create(btn, tiIn, {
			Position = UDim2.fromOffset(6, y),
			BackgroundColor3 = hoverBg,
			BackgroundTransparency = hoverTrans,
		}):Play()
		TweenService:Create(stroke, tiIn, { Color = hoverStroke, Transparency = 0 }):Play()
		TweenService:Create(notch, tiIn, { BackgroundTransparency = 0 }):Play()
	end)

	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, tiOut, {
			Position = UDim2.fromOffset(0, y),
			BackgroundColor3 = baseBg,
			BackgroundTransparency = baseTrans,
		}):Play()
		TweenService:Create(stroke, tiOut, {
			Color = baseStroke,
			Transparency = if isPrimary then 0.2 else 0.3,
		}):Play()
		TweenService:Create(notch, tiOut, {
			BackgroundTransparency = if isPrimary then 0.25 else 0.75,
		}):Play()
	end)

	return btn, lbl, rightTag
end

-- Los 3 botones principales solicitados
local deployBtn, deployLbl, deployTag = makeMenuButton(168, 54, "▶  DESPLEGAR", true)
deployTag.Text = "INCURSIÓN"

local stashBtn, _, stashTag = makeMenuButton(234, 46, "ALIJO Y EQUIPO", false)
stashTag.Text = "COMERCIO · MISIONES"

local settingsBtn, _, settingsTag = makeMenuButton(292, 46, "AJUSTES", false)

-- Insignia de misiones listas sobre el botón de Alijo
local questBadge = Ui.label({
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -14, 0.5, 0),
	Size = UDim2.fromOffset(88, 20),
	Text = "0 LISTAS",
	TextSize = 10,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextColor3 = Color3.fromRGB(16, 16, 12),
	BackgroundColor3 = Ui.Accent,
	BackgroundTransparency = 0,
	Visible = false,
}, stashBtn)
Ui.corner(questBadge, 4)

-- Panel desplegable de Ajustes (gráficos / FPS y selector de mapa)
local settingsPanel = Ui.new("Frame", {
	Position = UDim2.fromOffset(0, 350),
	Size = UDim2.fromOffset(360, 114),
	BackgroundColor3 = Ui.Bg,
	BackgroundTransparency = 0.14,
	Visible = false,
}, content)
Ui.corner(settingsPanel, 6)
Ui.stroke(settingsPanel, Ui.Line, 1, 0.25)

Ui.label({
	Text = "PERFIL DE RENDIMIENTO / FPS",
	Position = UDim2.fromOffset(14, 10),
	Size = UDim2.fromOffset(330, 16),
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	TextColor3 = Ui.Dim,
}, settingsPanel)

local perfBtns: { [string]: TextButton } = {}
local perfModes: { { id: Perf.Mode, label: string } } = {
	{ id = "bajo", label = "BAJO" },
	{ id = "medio", label = "MEDIO" },
	{ id = "alto", label = "ALTO" },
}
for i, pm in ipairs(perfModes) do
	local pb = Ui.new("TextButton", {
		Position = UDim2.fromOffset(14 + (i - 1) * 112, 32),
		Size = UDim2.fromOffset(104, 34),
		Text = pm.label,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		BackgroundColor3 = Ui.Panel,
		TextColor3 = Ui.Text,
	}, settingsPanel)
	Ui.corner(pb, 4)
	Ui.stroke(pb, Ui.Line)
	pb.Activated:Connect(function()
		playClickSfx()
		Perf.set(pm.id, true)
	end)
	perfBtns[pm.id] = pb
end

local perfDesc = Ui.label({
	Text = "Equilibrado · Sombras y distancia media",
	Position = UDim2.fromOffset(14, 74),
	Size = UDim2.fromOffset(220, 30),
	TextSize = 11,
	Font = Enum.Font.RobotoMono,
	TextColor3 = Ui.Dim,
	TextWrapped = true,
}, settingsPanel)

local mapSwitchBtn = Ui.new("TextButton", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -14, 1, -12),
	Size = UDim2.fromOffset(116, 26),
	Text = "CAMBIAR MAPA",
	TextSize = 10,
	Font = Enum.Font.GothamBold,
	BackgroundColor3 = Ui.Panel,
	TextColor3 = Ui.Accent,
	Visible = false,
}, settingsPanel)
Ui.corner(mapSwitchBtn, 4)
Ui.stroke(mapSwitchBtn, Ui.Line)

-- Pie discreto de cámara en vivo
Ui.label({
	Text = "CÁMARA TÁCTICA EN VIVO  ·  [P] CAMBIAR GRÁFICOS EN PARTIDA",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 28, 1, -24),
	Size = UDim2.fromOffset(480, 16),
	TextSize = 10,
	Font = Enum.Font.RobotoMono,
	TextColor3 = Ui.Dim,
	TextTransparency = 0.25,
}, root)

-- Estado del Title Screen
local maps: { string } = { "Polígono Norte" }
local mapIndex = 1
local busy = false
local lastData: any = nil

local function syncPerfUi()
	local m = Perf.mode()
	settingsTag.Text = "FPS: " .. Perf.label()
	settingsTag.TextColor3 = if m == "bajo" then Ui.Green elseif m == "medio" then Ui.Accent else Ui.Text
	for id, pb in pairs(perfBtns) do
		local active = id == m
		pb.BackgroundColor3 = if active then Color3.fromRGB(58, 52, 32) else Ui.Panel
		pb.TextColor3 = if active then Ui.Accent else Ui.Text
	end
	if m == "bajo" then
		perfDesc.Text = "Máx. FPS · Sin sombras · Ideal móvil/PC gama baja"
	elseif m == "medio" then
		perfDesc.Text = "Equilibrado · Sombras activas y 60 FPS fluidos"
	else
		perfDesc.Text = "Calidad alta · Mayor distancia de luces y detalle"
	end
end
Perf.onChange(syncPerfUi)
syncPerfUi()

local function refreshInfo()
	local currentMap = maps[mapIndex] or "Polígono Norte"
	local modeLabel = if lastData and lastData.saved then "EN LÍNEA" else "MODO LOCAL"
	subtitle.Text = string.format("%s · %s", modeLabel, string.upper(currentMap))
	statusTag.Text = if lastData and lastData.saved
		then "OPERACIÓN ACTIVA · GUARDADO EN LA NUBE"
		else "OPERACIÓN ACTIVA · SERVIDOR LISTO"
	if lastData then
		local s = lastData.stats or { extracts = 0, kills = 0 }
		local isVip = lastData.passes
			and (lastData.passes.vip_stash or lastData.passes.omega_case or lastData.passes.gamma_case)
		profileLine.Text = string.format(
			"%s%s  ·  Extr. %d  ·  Bajas %d",
			if isVip then "★VIP · " else "",
			Hud.money(lastData.money or 0),
			s.extracts or 0,
			s.kills or 0
		)
	end
	mapSwitchBtn.Visible = #maps > 1
end

local function fitLayout()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local vp = cam.ViewportSize
	local scale = math.clamp(math.min(vp.X / 1180, vp.Y / 680), 0.56, 1.08)
	contentScale.Scale = scale
	local leftX = math.max(36, math.floor(vp.X * 0.06))
	content.Position = UDim2.new(0, leftX, 0.5, 16)
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(fitLayout)
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitLayout)
	fitLayout()
end

-- Conexiones de los 3 botones
deployBtn.Activated:Connect(function()
	local chosen = maps[mapIndex]
	if chosen and not busy then
		busy = true
		playClickSfx()
		deployLbl.Text = "DESPLEGANDO..."
		deployTag.Text = "CONECTANDO"
		Action:FireServer("deploy", chosen)
		task.delay(12, function()
			busy = false
			deployLbl.Text = "▶  DESPLEGAR"
			deployTag.Text = "INCURSIÓN"
		end)
	end
end)

stashBtn.Activated:Connect(function()
	playClickSfx()
	TitleScreen.hide()
	TitleScreen.onStash()
end)

settingsBtn.Activated:Connect(function()
	playClickSfx()
	settingsPanel.Visible = not settingsPanel.Visible
end)

mapSwitchBtn.Activated:Connect(function()
	playClickSfx()
	mapIndex = (mapIndex % #maps) + 1
	refreshInfo()
	TitleScreen.onMapChanged(maps[mapIndex])
end)

-- Cámara en vivo con paneo cinematográfico muy suave sobre MenuCamera
function TitleScreen.applyCamera(t: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 58
	local spot = workspace:FindFirstChild("MenuCamera")
	local baseCF = if spot and spot:IsA("BasePart")
		then spot.CFrame
		else CFrame.lookAt(Vector3.new(45, 22, 68), Vector3.new(-30, 8, -10))
	local swayX = math.sin(t * 0.14) * 2.6
	local swayY = math.cos(t * 0.18) * 0.45
	local panYaw = math.rad(math.sin(t * 0.11) * 4.2)
	local panPitch = math.rad(math.sin(t * 0.09) * 0.85)
	camera.CFrame = baseCF * CFrame.new(swayX, swayY, 0) * CFrame.Angles(panPitch, panYaw, 0)
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
end

function TitleScreen.setQuestBadge(readyCount: number)
	local show = readyCount > 0
	questBadge.Visible = show
	stashTag.Visible = not show
	if show then
		questBadge.Text = if readyCount == 1 then "1 MISIÓN" else tostring(readyCount) .. " MISIONES"
	end
end

function TitleScreen.setSelectedMap(mapName: string)
	for i, name in ipairs(maps) do
		if name == mapName then
			mapIndex = i
			refreshInfo()
			return
		end
	end
end

function TitleScreen.updateProfile(p: any)
	if not lastData then
		return
	end
	lastData.money = p.money
	lastData.value = p.value
	lastData.passes = p.passes or lastData.passes
	lastData.stats = p.stats or lastData.stats
	refreshInfo()
end

function TitleScreen.show(data: any?)
	if data then
		lastData = data
		if data.maps and #data.maps > 0 then
			maps = data.maps
			mapIndex = math.clamp(mapIndex, 1, #maps)
		end
	end
	busy = false
	deployLbl.Text = "▶  DESPLEGAR"
	deployTag.Text = "INCURSIÓN"
	settingsPanel.Visible = false
	TitleScreen.visible = true
	gui.Enabled = true
	fitLayout()
	syncPerfUi()
	refreshInfo()

	-- Blur suave sobre la escena del mapa
	titleBlur.Enabled = true
	TweenService:Create(titleBlur, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = 6,
	}):Play()
end

function TitleScreen.hide()
	if not TitleScreen.visible and not gui.Enabled then
		return
	end
	TitleScreen.visible = false
	gui.Enabled = false
	settingsPanel.Visible = false
	TweenService:Create(titleBlur, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = 0,
	}):Play()
	task.delay(0.26, function()
		if not TitleScreen.visible then
			titleBlur.Enabled = false
		end
	end)
end

return TitleScreen
