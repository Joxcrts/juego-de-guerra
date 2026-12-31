-- COMBAT: qué hace una bala al dar en el blindaje. Lógica pura.
local Items = require(script.Parent.Items)
local Combat = {}

-- Pieza de protección que cubre esa parte. face = el impacto fue en la cara descubierta.
function Combat.cover(holder: any, part: string, face: boolean): any
	for _, slot in ipairs({ "helmet", "armor" }) do
		local item = holder and holder.slots[slot]
		local a = item and Items.Defs[item.id].armor
		if a and a.zones[part] and item.dur > 0 and not (part == "Head" and face and not a.face) then
			return item
		end
	end
	return nil
end

function Combat.chance(pen: number, class: number, dur: number, max: number): number
	local resist = class * 10 * (0.5 + 0.5 * dur / max)
	return math.clamp((pen - resist + 15) / 30, 0.03, 0.97)
end

-- Devuelve el daño que llega al cuerpo y si atravesó. Desgasta la protección.
function Combat.resolve(ammo: any, armor: any, rng: () -> number): (number, boolean)
	if not armor then
		return ammo.dmg, true
	end
	local a = Items.Defs[armor.id].armor
	local through = rng() < Combat.chance(ammo.pen, a.class, armor.dur, a.max)
	armor.dur = math.max(0, armor.dur - (if through then 3 else 5) * (0.5 + ammo.pen / 60))
	if through then
		return ammo.dmg * math.clamp(0.72 + (ammo.pen - a.class * 10) / 120, 0.6, 0.95), true
	end
	return ammo.dmg * 0.12, false
end

return Combat
