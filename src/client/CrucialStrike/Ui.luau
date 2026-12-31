-- UI: utilidades de interfaz y estilo táctico común.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Ui = {}

Ui.Bg = Color3.fromRGB(12, 14, 14)
Ui.Panel = Color3.fromRGB(22, 25, 24)
Ui.Surface = Color3.fromRGB(29, 33, 31)
Ui.Line = Color3.fromRGB(58, 63, 58)
Ui.Text = Color3.fromRGB(224, 222, 212)
Ui.Dim = Color3.fromRGB(146, 149, 140)
Ui.Accent = Color3.fromRGB(208, 184, 114)
Ui.Green = Color3.fromRGB(122, 194, 126)
Ui.Warn = Color3.fromRGB(218, 154, 72)
Ui.Red = Color3.fromRGB(204, 64, 52)
Ui.Cyan = Color3.fromRGB(110, 178, 184)
Ui.Font = Enum.Font.RobotoMono

function Ui.new(class: string, props: { [string]: any }, parent: Instance?): any
	local i: any = Instance.new(class :: any)
	if i:IsA("GuiObject") then
		i.BorderSizePixel = 0
		i.BackgroundColor3 = Ui.Panel
	end
	if i:IsA("TextLabel") or i:IsA("TextButton") then
		i.Font = Ui.Font
		i.TextColor3 = Ui.Text
		i.TextSize = 15
	end
	if i:IsA("TextButton") then
		i.AutoButtonColor = false
	end
	for k, v in pairs(props) do
		i[k] = v
	end
	i.Parent = parent
	return i
end

function Ui.label(props: { [string]: any }, parent: Instance): TextLabel
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return Ui.new("TextLabel", props, parent)
end

function Ui.corner(parent: Instance, radius: number?)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, radius or 5) }, parent)
end

function Ui.stroke(parent: Instance, color: Color3?, thickness: number?, transp: number?)
	Ui.new("UIStroke", {
		Color = color or Ui.Line,
		Thickness = thickness or 1,
		Transparency = transp or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

function Ui.hover(btn: TextButton, getNormal: () -> Color3, getHover: () -> Color3)
	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = getHover() }):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.14), { BackgroundColor3 = getNormal() }):Play()
	end)
end

function Ui.screen(name: string, order: number): ScreenGui
	return Ui.new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = order,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
end

function Ui.clear(parent: Instance)
	for _, c in ipairs(parent:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

return Ui
