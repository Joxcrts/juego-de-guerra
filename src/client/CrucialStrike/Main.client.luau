-- MAIN (cliente): une cámara, interfaz y mensajes del servidor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Remotes = Shared:WaitForChild("Remotes")
local Client = script.Parent
local Ambience = require(Client.Ambience)
local Bodycam = require(Client.Bodycam)
local Effects = require(Client.Effects)
local Hud = require(Client.Hud)
local Inventory = require(Client.Inventory)
local Menu = require(Client.Menu)
local Minimap = require(Client.Minimap)
local TitleScreen = require(Client.TitleScreen)
local TraderUi = require(Client.TraderUi)
local Sfx = require(Client.Sfx)
local Perf = require(Client.Perf)
local MobileUi = require(Client.MobileUi)
require(Client.Walk)

local Action = Remotes.Action
for _, g in ipairs({
	Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.Health,
	Enum.CoreGuiType.PlayerList,
	Enum.CoreGuiType.EmotesMenu,
	Enum.CoreGuiType.Chat,
}) do
	StarterGui:SetCoreGuiEnabled(g, false)
end
task.spawn(function()
	for _ = 1, 20 do
		if pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end) then
			break
		end
		task.wait(0.5)
	end
end)

local function setOpen(on: boolean)
	Inventory.show(on)
	Bodycam.menuOpen = on
	if not on then
		Action:FireServer("close")
	end
end

local function menuCamera()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 60
	local spot = workspace:FindFirstChild("MenuCamera")
	if spot and spot:IsA("BasePart") then
		camera.CFrame = spot.CFrame
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
end

local on: { [string]: (any) -> () } = {}
local lastMenuData: any = nil

Menu.onTab = function(tabName: string)
	if tabName == "inv" then
		TraderUi.hide()
		Inventory.show(true)
	else
		Inventory.show(false)
		TraderUi.setMode(tabName)
	end
end

Menu.onHome = function()
	Menu.hide()
	TraderUi.hide()
	Inventory.show(false)
	TitleScreen.show(lastMenuData)
end

Menu.onMapChanged = function(mapName: string)
	TitleScreen.setSelectedMap(mapName)
end

TitleScreen.onStash = function()
	Menu.show(lastMenuData)
end

TitleScreen.onMapChanged = function(mapName: string)
	Menu.setSelectedMap(mapName)
end

function on.menu(d)
	lastMenuData = d
	Bodycam.stop()
	Hud.stopRaid()
	MobileUi.setRaid(false)
	Inventory.inRaid = false
	Inventory.show(false)
	TraderUi.hide()
	Menu.hide()
	TraderUi.updateProfile(d.money or 0, d.quests or {}, d.passes or {})
	Hud.setQuests(d.quests or {})
	local ready = TraderUi.readyCount()
	Menu.setQuestBadge(ready)
	TitleScreen.setQuestBadge(ready)
	Menu.setData(d)
	TitleScreen.show(d)
	TitleScreen.applyCamera(os.clock())
	Ambience.set(false)
	Sfx.muffle(false)
end

function on.profile(d)
	TraderUi.updateProfile(d.money or 0, d.quests or {}, d.passes)
	Hud.setQuests(d.quests or {})
	Menu.updateProfile(d)
	TitleScreen.updateProfile(d)
	local ready = TraderUi.readyCount()
	Menu.setQuestBadge(ready)
	TitleScreen.setQuestBadge(ready)
end

function on.raid(d)
	TitleScreen.hide()
	Menu.hide()
	TraderUi.hide()
	Inventory.inRaid = true
	Inventory.show(false)
	Hud.startRaid(d)
	MobileUi.setRaid(true)
	Bodycam.start(d.yaw)
	Sfx.muffle(false)
	Ambience.set(true)
	Sfx.play("r_deploy", 0.8)
end

function on.inv(d)
	Inventory.set(d)
	TraderUi.updateStash(d)
end

-- El servidor confirma que has empezado a registrar algo.
function on.open()
	if not Inventory.visible then
		Inventory.show(true)
		Bodycam.menuOpen = true
	end
end

function on.health(d)
	Inventory.health(d)
	Hud.health(d)
end

function on.hurt(d)
	Hud.hurt(d.amount)
	Bodycam.jolt(math.clamp(d.amount / 4, 1, 9))
end

function on.using(d)
	Bodycam.using = d ~= nil
	Hud.progress(if d then `{d.name}{if d.part then ": " .. d.part else ""}  (X cancela)` else nil, d and d.time)
end

function on.reload(time)
	Bodycam.reloading = time ~= nil
	if time then
		Sfx.play("reload_" .. (Bodycam.weapon or "kv7"), 0.78, math.clamp(2.4 / math.max(1, time), 0.75, 1.25))
	end
	Hud.progress(if time then "Recargando" else nil, time)
end

function on.loading(time)
	Bodycam.loading = os.clock() + time
	Hud.progress("Metiendo balas en el cargador", time)
	task.delay(time, function()
		if os.clock() >= Bodycam.loading - 0.05 then
			Hud.progress(nil)
		end
	end)
end

function on.weapon(d)
	Bodycam.equip(d)
	if d.show then
		Bodycam.reloading = false
		Hud.progress(nil)
		Hud.ammo()
	end
end

function on.extract(d)
	Hud.progress(if d then "Extrayendo: " .. d.name else nil, d and d.time)
	if d then
		Sfx.play("beep", 0.5)
	end
end

function on.notice(text)
	Hud.notice(text)
end

function on.result(d)
	if Inventory.visible then
		Inventory.show(false)
	end
	Bodycam.menuOpen = false
	MobileUi.setRaid(false)
	Hud.result(d)
	if d.result == "dead" then
		-- Aire cortado, el cuerpo contra el suelo y la cámara que se queda sin señal.
		Sfx.play("death_self", 1)
		Sfx.muffle(true)
	else
		Sfx.play(if d.result == "extract" then "r_extract" else "r_dead", 0.8)
	end
end

Inventory.onNotice = Hud.notice
MobileUi.onToggleBag = function()
	setOpen(not Inventory.visible)
end
MobileUi.onPerfChanged = function(lbl: string)
	Hud.notice("Gráficos: " .. lbl)
end
Bodycam.onEmpty = function()
	Hud.ammo()
end
Bodycam.onStance = function(stance: string)
	Hud.setStance(stance)
end

Remotes.State.OnClientEvent:Connect(function(kind: string, data: any)
	local f = on[kind]
	if f then
		f(data)
	end
end)

Remotes.Fx.OnClientEvent:Connect(function(kind: string, ...: any)
	if kind == "shot" then
		Effects.shot(...)
	elseif kind == "voice" then
		Effects.voice(...)
	elseif kind == "death" then
		Effects.death(...)
	end
end)

UserInputService.InputBegan:Connect(function(input, typed)
	if typed or not Bodycam.active then
		return
	end
	if input.KeyCode == Enum.KeyCode.Tab then
		setOpen(not Inventory.visible)
	elseif input.KeyCode == Enum.KeyCode.O then
		Hud.showExtracts()
	elseif input.KeyCode == Enum.KeyCode.J then
		Hud.showQuests()
	elseif input.KeyCode == Enum.KeyCode.M then
		Hud.notice(if Minimap.toggle() then "Minimapa activado" else "Minimapa oculto")
	elseif input.KeyCode == Enum.KeyCode.P then
		Perf.cycle()
		Hud.notice("Gráficos: " .. Perf.label())
	elseif input.KeyCode == Enum.KeyCode.H then
		Inventory.showTab("salud")
		if not Inventory.visible then
			setOpen(true)
		end
	elseif input.KeyCode == Enum.KeyCode.V and not Inventory.visible then
		Hud.ammo()
	elseif not Inventory.visible then
		Inventory.quickKey(input.KeyCode)
	end
end)

-- En el menú, fija la vista aunque Roblox intente recuperar su cámara (con paneo suave en TitleScreen).
game:GetService("RunService"):BindToRenderStep("CrucialMenu", Enum.RenderPriority.Camera.Value + 6, function()
	if not Bodycam.active then
		if TitleScreen.visible then
			TitleScreen.applyCamera(os.clock())
		else
			menuCamera()
		end
	end
end)
