-- MOBILEUI: controles táctiles limpios para teléfonos y tablets (solo aparece en pantallas táctiles).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Action = Shared:WaitForChild("Remotes").Action

local Bodycam = require(script.Parent.Bodycam)
local Perf = require(script.Parent.Perf)
local Ui = require(script.Parent.Ui)

local MobileUi = {}
MobileUi.onToggleBag = function() end
MobileUi.onPerfChanged = function(_: string) end

if not UserInputService.TouchEnabled then
	function MobileUi.setRaid(_: boolean) end
	return MobileUi
end

local gui = Ui.screen("ControlesMovil", 22)
gui.Enabled = false

local inRaid = false
local aimActive = false
local sprintActive = false

local function makeBtn(text: string, pos: UDim2, size: UDim2, accent: Color3?, radius: number?): TextButton
	local b = Ui.new("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = pos,
		Size = size,
		Text = text,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		BackgroundColor3 = Color3.fromRGB(20, 22, 24),
		BackgroundTransparency = 0.25,
		TextColor3 = accent or Ui.Text,
		AutoButtonColor = false,
	}, gui)
	Ui.corner(b, radius or 10)
	Ui.stroke(b, accent or Ui.Line)
	return b
end

-- Botón principal de DISPARO (mantener pulsado), sobre el botón de salto móvil
local fireBtn = makeBtn("DISPARAR", UDim2.new(1, -24, 1, -138), UDim2.fromOffset(82, 82), Ui.Accent, 41)
fireBtn.TextSize = 13
fireBtn.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
		Bodycam.setFiring(true)
		fireBtn.BackgroundColor3 = Color3.fromRGB(168, 128, 52)
	end
end)
fireBtn.InputEnded:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
		Bodycam.setFiring(false)
		fireBtn.BackgroundColor3 = Color3.fromRGB(20, 22, 24)
	end
end)

-- Botón de APUNTAR (alternar)
local aimBtn = makeBtn("APUNTAR", UDim2.new(1, -118, 1, -148), UDim2.fromOffset(66, 66), Ui.Text, 33)
aimBtn.MouseButton1Click:Connect(function()
	aimActive = Bodycam.toggleAiming()
	aimBtn.BackgroundColor3 = if aimActive then Color3.fromRGB(58, 72, 48) else Color3.fromRGB(20, 22, 24)
end)

-- Botón de RECARGAR
local relBtn = makeBtn("REC", UDim2.new(1, -118, 1, -224), UDim2.fromOffset(62, 46), Ui.Text, 8)
relBtn.MouseButton1Click:Connect(function()
	Action:FireServer("reload")
end)

-- Botón de CORRER (alternar)
local runBtn = makeBtn("CORRER", UDim2.new(1, -24, 1, -230), UDim2.fromOffset(74, 46), Ui.Text, 8)
runBtn.MouseButton1Click:Connect(function()
	sprintActive = Bodycam.toggleSprint()
	runBtn.BackgroundColor3 = if sprintActive then Color3.fromRGB(52, 76, 52) else Color3.fromRGB(20, 22, 24)
end)

-- Botón de MOCHILA / INVENTARIO y LÁSER (parte superior derecha compacta)
local bagBtn = makeBtn("MOCHILA", UDim2.new(1, -16, 0, 146), UDim2.fromOffset(78, 36), Ui.Accent, 6)
bagBtn.AnchorPoint = Vector2.new(1, 0)
bagBtn.MouseButton1Click:Connect(function()
	MobileUi.onToggleBag()
end)

local laserBtn = makeBtn("LÁSER", UDim2.new(1, -102, 0, 146), UDim2.fromOffset(62, 36), Ui.Text, 6)
laserBtn.AnchorPoint = Vector2.new(1, 0)
laserBtn.MouseButton1Click:Connect(function()
	local on = Bodycam.toggleLaser()
	laserBtn.BackgroundColor3 = if on then Color3.fromRGB(68, 32, 32) else Color3.fromRGB(20, 22, 24)
end)

-- Selector rápido de armas 1 / 2 / 3
local swaps = { { "1", "primary" }, { "2", "secondary" }, { "3", "holster" } }
for i, sw in ipairs(swaps) do
	local sb = makeBtn(sw[1], UDim2.new(1, -16 - (3 - i) * 44, 0, 190), UDim2.fromOffset(38, 34), Ui.Dim, 6)
	sb.AnchorPoint = Vector2.new(1, 0)
	sb.MouseButton1Click:Connect(function()
		Action:FireServer("swap", sw[2])
	end)
end

-- Botón rápido de calidad gráfica FPS
local fpsBtn = makeBtn("FPS:" .. Perf.label(), UDim2.new(1, -172, 0, 146), UDim2.fromOffset(78, 36), Ui.Green, 6)
fpsBtn.AnchorPoint = Vector2.new(1, 0)
fpsBtn.MouseButton1Click:Connect(function()
	Perf.cycle()
	fpsBtn.Text = "FPS:" .. Perf.label()
	MobileUi.onPerfChanged(Perf.label())
end)
Perf.onChange(function()
	fpsBtn.Text = "FPS:" .. Perf.label()
end)

-- Deslizamiento táctil en la mitad derecha para girar la cámara
local lookTouch: InputObject? = nil
local lastPos: Vector2? = nil

UserInputService.TouchStarted:Connect(function(input, processed)
	if processed or not inRaid or Bodycam.menuOpen then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if not lookTouch and input.Position.X >= cam.ViewportSize.X * 0.42 then
		lookTouch = input
		lastPos = Vector2.new(input.Position.X, input.Position.Y)
	end
end)

UserInputService.TouchMoved:Connect(function(input, processed)
	if input == lookTouch and inRaid and not Bodycam.menuOpen then
		local cur = Vector2.new(input.Position.X, input.Position.Y)
		if lastPos then
			local delta = (cur - lastPos) * 1.45
			Bodycam.touchLook(delta)
		end
		lastPos = cur
	end
end)

UserInputService.TouchEnded:Connect(function(input)
	if input == lookTouch then
		lookTouch = nil
		lastPos = nil
	end
end)

function MobileUi.setRaid(active: boolean)
	inRaid = active
	gui.Enabled = active
	if not active then
		Bodycam.setFiring(false)
		lookTouch = nil
		lastPos = nil
		aimActive = false
		sprintActive = false
		aimBtn.BackgroundColor3 = Color3.fromRGB(20, 22, 24)
		runBtn.BackgroundColor3 = Color3.fromRGB(20, 22, 24)
	end
end

return MobileUi
