-- GEAR: arma en la mano, aspecto del personaje y peso según lo que lleva el jugador.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Config = require(Shared.Config)
local Inv = require(Shared.Inv)
local Rig = require(Shared.Rig)
local Core = require(script.Parent.Core)

local Gear = {}
Gear.Order = { "primary", "secondary", "holster" }

function Gear.weapon(s: any): any
	return s.weapon and s.me.slots[s.weapon]
end

-- Le dice al cliente qué arma lleva y cuántas balas quedan.
function Gear.send(s: any, show: boolean?)
	local w = Gear.weapon(s)
	Core.send(s.player, "weapon", {
		id = w and w.id,
		slot = s.weapon,
		mag = w and w.mag and w.mag.id,
		rounds = if w and w.mag then w.mag.rounds else 0,
		show = show,
	})
end

-- Se llama después de cualquier cambio en el equipo.
function Gear.refresh(s: any)
	if s.state ~= "raid" then
		return
	end
	if not Gear.weapon(s) then
		s.weapon = nil
		for _, slot in ipairs(Gear.Order) do
			if s.me.slots[slot] then
				s.weapon = slot
				break
			end
		end
	end
	local w = Gear.weapon(s)
	if s.reloading and s.reloading.weapon ~= w then
		s.reloading = nil
		Core.send(s.player, "reload", nil)
	end
	local char = s.player.Character
	if not char then
		return
	end
	local mag = w and w.mag and w.mag.id
	local wear = Inv.wear(s.me)
	local look = table.concat(wear, ",")
	if look ~= s.look then
		s.look = look
		Rig.dress(char, wear)
	end
	local held = (w and w.uid or "") .. (mag or "")
	if held ~= s.held then
		s.held = held
		Rig.arm(char, w and w.id, mag)
	end
	local M = Config.Move
	char:SetAttribute("Load", math.clamp((Inv.weight(s.me) - M.LightLoad) / (M.HeavyLoad - M.LightLoad), 0, 1))
	Gear.send(s)
end

return Gear
