-- BODY: salud por partes del cuerpo, hemorragias, fracturas y curación. Lógica pura.
local Items = require(script.Parent.Items)

local Body = {}

Body.Order = { "Head", "Chest", "Stomach", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }
Body.Names = {
	Head = "Cabeza",
	Chest = "Pecho",
	Stomach = "Abdomen",
	LeftArm = "Brazo izq.",
	RightArm = "Brazo der.",
	LeftLeg = "Pierna izq.",
	RightLeg = "Pierna der.",
} :: { [string]: string }
Body.Max =
	{ Head = 40, Chest = 90, Stomach = 75, LeftArm = 55, RightArm = 55, LeftLeg = 65, RightLeg = 65 } :: { [string]: number }

local VITAL = { Head = true, Chest = true } :: { [string]: boolean }
local LIMB = { LeftArm = true, RightArm = true, LeftLeg = true, RightLeg = true } :: { [string]: boolean }

-- Nombre de la pieza golpeada (R6 y R15) => parte del cuerpo.
local MAP = {
	Head = "Head",
	Torso = "Chest",
	UpperTorso = "Chest",
	LowerTorso = "Stomach",
	HumanoidRootPart = "Chest",
	["Left Arm"] = "LeftArm",
	LeftUpperArm = "LeftArm",
	LeftLowerArm = "LeftArm",
	LeftHand = "LeftArm",
	["Right Arm"] = "RightArm",
	RightUpperArm = "RightArm",
	RightLowerArm = "RightArm",
	RightHand = "RightArm",
	["Left Leg"] = "LeftLeg",
	LeftUpperLeg = "LeftLeg",
	LeftLowerLeg = "LeftLeg",
	LeftFoot = "LeftLeg",
	["Right Leg"] = "RightLeg",
	RightUpperLeg = "RightLeg",
	RightLowerLeg = "RightLeg",
	RightFoot = "RightLeg",
} :: { [string]: string }

-- relY: altura del impacto respecto al centro del torso (el torso R6 es una sola pieza).
function Body.fromHit(name: string, relY: number?): string
	if (name == "Torso" or name == "HumanoidRootPart") and relY and relY < -0.25 then
		return "Stomach"
	end
	return MAP[name] or "Chest"
end

-- scale: vida respecto a la normal (el jefe aguanta más).
function Body.new(scale: number?): any
	local parts = {}
	for name, base in pairs(Body.Max) do
		local max = math.floor(base * (scale or 1))
		parts[name] = { hp = max, max = max, full = max, light = false, heavy = false, fracture = false }
	end
	return { parts = parts, painless = 0, dead = false, energy = 100, water = 100 }
end

function Body.total(s: any): (number, number)
	local hp, max = 0, 0
	for _, p in pairs(s.parts) do
		hp += p.hp
		max += p.full
	end
	return hp, max
end

local function hurt(s: any, name: string, amount: number)
	local p = s.parts[name]
	local absorbed = math.min(p.hp, amount)
	p.hp -= absorbed
	if VITAL[name] and p.hp <= 0 then
		s.dead = true
		return
	end
	-- Una parte inutilizada reparte el daño sobrante entre las demás.
	local rest = (amount - absorbed) * 0.7
	if rest > 0.01 then
		local alive = {}
		for other, q in pairs(s.parts) do
			if q.hp > 0 then
				table.insert(alive, other)
			end
		end
		for _, other in ipairs(alive) do
			local q = s.parts[other]
			q.hp = math.max(0, q.hp - rest / #alive)
			if VITAL[other] and q.hp <= 0 then
				s.dead = true
			end
		end
	end
end

function Body.damage(s: any, name: string, amount: number, rng: () -> number)
	if s.dead then
		return
	end
	hurt(s, name, amount)
	local p = s.parts[name]
	local r = rng()
	if r < 0.12 then
		p.heavy = true
	elseif r < 0.45 then
		p.light = true
	end
	if LIMB[name] and rng() < 0.18 then
		p.fracture = true
	end
end

-- Hemorragias. Devuelve true si algo cambió.
function Body.tick(s: any, dt: number): boolean
	local changed = false
	for _, name in ipairs(Body.Order) do
		local p = s.parts[name]
		local rate = (if p.light then 0.6 else 0) + (if p.heavy then 1.8 else 0)
		if rate > 0 and not s.dead then
			hurt(s, name, rate * dt)
			changed = true
		end
	end
	return changed
end

-- Hambre y sed. rate = cuánto se gasta respecto a lo normal (correr gasta más).
function Body.metabolism(s: any, dt: number, rate: number, cfg: any): boolean
	s.energy = math.max(0, s.energy - cfg.Energy / 60 * dt * rate)
	s.water = math.max(0, s.water - cfg.Water / 60 * dt * rate)
	if (s.energy <= 0 or s.water <= 0) and not s.dead then
		hurt(s, "Stomach", cfg.Starve * dt)
		return true
	end
	return false
end

-- ¿Sirve este objeto en esta parte?
function Body.canTreat(s: any, name: string, item: any): boolean
	local def = Items.Defs[item.id]
	local p = s.parts[name]
	if not p or not item.uses or item.uses <= 0 then
		return false
	end
	if def.food then
		return (def.food[1] > 0 and s.energy < 99) or (def.food[2] > 0 and s.water < 99)
	end
	if def.kind ~= "med" then
		return false
	end
	if def.painkiller then
		return true
	end
	if def.surgery then
		return p.hp <= 0 and not VITAL[name]
	end
	for wound, cost in pairs(def.fix or {}) do
		if p[wound] and item.uses >= cost then
			return true
		end
	end
	return def.heal ~= nil and p.hp > 0 and p.hp < p.max
end

-- Elige la parte más urgente para este objeto.
function Body.bestPart(s: any, item: any): string?
	local best, score = nil, -1
	for _, name in ipairs(Body.Order) do
		if Body.canTreat(s, name, item) then
			local p = s.parts[name]
			local sc = 1 - p.hp / p.max + (if VITAL[name] then 0.3 else 0)
			local fix = Items.Defs[item.id].fix or {}
			if p.heavy and fix.heavy then
				sc += 4
			elseif p.light and fix.light then
				sc += 2
			end
			if sc > score then
				best, score = name, sc
			end
		end
	end
	return best
end

-- Aplica el objeto una vez y gasta usos. Los botiquines solo cierran heridas aquí; la vida sube con Body.mend.
function Body.treat(s: any, name: string, item: any, now: number): boolean
	if s.dead or not Body.canTreat(s, name, item) then
		return false
	end
	local def = Items.Defs[item.id]
	local p = s.parts[name]
	if def.food then
		s.energy = math.clamp(s.energy + def.food[1] / def.uses, 0, 100)
		s.water = math.clamp(s.water + def.food[2] / def.uses, 0, 100)
		item.uses -= 1
		return true
	end
	if def.painkiller then
		s.painless = now + def.painkiller
		s.water = math.max(0, s.water - 4) -- da sed
		item.uses -= 1
		return true
	end
	if def.surgery then
		p.max = math.max(10, math.floor(p.max * 0.75)) -- la cirugía deja secuelas durante la incursión
		p.hp = 1
		p.light, p.heavy = false, false
		item.uses -= 1
		return true
	end
	for _, wound in ipairs({ "heavy", "light", "fracture" }) do
		local cost = def.fix and def.fix[wound]
		if cost and p[wound] and item.uses >= cost then
			p[wound] = false
			item.uses -= cost
		end
	end
	return true
end

-- Botiquines: cura poco a poco. Devuelve true mientras quede algo que curar en esa parte.
function Body.mend(s: any, name: string, item: any, dt: number): boolean
	local def = Items.Defs[item.id]
	local p = s.parts[name]
	if s.dead or not def.heal or p.hp <= 0 then
		return false
	end
	local n = math.min(def.rate * dt, item.uses, p.max - p.hp)
	if n <= 0 then
		return false
	end
	p.hp += n
	item.uses = math.max(0, item.uses - n)
	if item.uses < 1 then
		item.uses = 0
	end
	return item.uses > 0 and p.hp < p.max
end

-- Velocidad al caminar y temblor al apuntar según las heridas.
function Body.effects(s: any, now: number): (number, number)
	local calm = now < s.painless
	local speed, sway = 1, 1
	for _, leg in ipairs({ "LeftLeg", "RightLeg" }) do
		if s.parts[leg].fracture or s.parts[leg].hp <= 0 then
			speed *= if calm then 0.88 else 0.65
		end
	end
	for _, arm in ipairs({ "LeftArm", "RightArm" }) do
		if s.parts[arm].fracture or s.parts[arm].hp <= 0 then
			sway += if calm then 0.5 else 1.5
		end
	end
	if (s.energy <= 0 or s.water <= 0) and not calm then
		sway += 0.6
	end
	return speed, sway
end

-- Dolor: tiembla la imagen hasta tomar un analgésico o arreglar la herida.
function Body.pain(s: any, now: number): boolean
	if now < s.painless then
		return false
	end
	for _, p in pairs(s.parts) do
		if p.fracture or p.hp <= 0 then
			return true
		end
	end
	return false
end

return Body
