-- ITEMS: objetos del juego y qué aparece en cada tipo de contenedor.
-- w/h = casillas. stack = máximo por montón. uses = usos o puntos. slot = ranura donde se equipa.
-- grids = casillas que ofrece por dentro { ancho, alto }. weight = kilos.
local Items = {}

Items.Defs = {
	-- Armas. auto = ráfaga. interval = segundos entre balas. handling = peso al apuntar (1 = normal).
	kv7 = { name = "Fusil AKM (KV-7)", short = "KV-7", kind = "weapon", slot = "long", w = 5, h = 2, weight = 3.6, value = 38000,
		weapon = { cal = "762", auto = true, interval = 60 / 600, reload = 2.7, kickUp = 1.15, kickSide = 0.5, range = 900, spread = 0.12, handling = 1, pitch = 1 } },
	sp9 = { name = "Subfusil MP5 (SP-9)", short = "SP-9", kind = "weapon", slot = "long", w = 4, h = 2, weight = 2.4, value = 24000,
		weapon = { cal = "9", auto = true, interval = 60 / 750, reload = 2.3, kickUp = 0.6, kickSide = 0.35, range = 500, spread = 0.25, handling = 0.8, pitch = 1.22 } },
	pm9 = { name = "Pistola P320 (PM-9)", short = "PM-9", kind = "weapon", slot = "holster", w = 2, h = 1, weight = 0.7, value = 7500,
		weapon = { cal = "9", auto = false, interval = 0.13, reload = 1.8, kickUp = 1.3, kickSide = 0.5, range = 350, spread = 0.35, handling = 0.7, pitch = 1.15 } },
	sg12 = { name = "Escopeta TOZ-194M", short = "TOZ-194", kind = "weapon", slot = "long", w = 5, h = 2, weight = 3.2, value = 29000,
		weapon = { cal = "12g", auto = false, interval = 0.72, reload = 2.8, kickUp = 3.1, kickSide = 1.1, range = 240, spread = 2.1, pellets = 6, handling = 0.95, pitch = 0.95 } },
	svd = { name = "Francotirador SVD Dragunov", short = "SVD", kind = "weapon", slot = "long", rare = true, w = 6, h = 2, weight = 4.3, value = 68000,
		weapon = { cal = "762r", auto = false, interval = 0.42, reload = 2.9, kickUp = 2.5, kickSide = 0.65, range = 1200, spread = 0.04, aimFov = 38, handling = 1.15, pitch = 0.88 } },
	-- Cargadores
	mag_kv7 = { name = "Cargador KV-7 (30)", short = "KV-7 30", kind = "mag", w = 1, h = 2, weight = 0.25, value = 1800, mag = { cal = "762", cap = 30, fits = "kv7" } },
	mag_sp9 = { name = "Cargador SP-9 (30)", short = "SP-9 30", kind = "mag", w = 1, h = 2, weight = 0.15, value = 1500, mag = { cal = "9", cap = 30, fits = "sp9" } },
	mag_pm9 = { name = "Cargador PM-9 (8)", short = "PM-9 8", kind = "mag", w = 1, h = 1, weight = 0.08, value = 700, mag = { cal = "9", cap = 8, fits = "pm9" } },
	mag_sg12 = { name = "Tubo TOZ-194M (6)", short = "12G x6", kind = "mag", w = 1, h = 2, weight = 0.18, value = 1600, mag = { cal = "12g", cap = 6, fits = "sg12" } },
	mag_svd = { name = "Cargador SVD (10)", short = "SVD 10", kind = "mag", w = 1, h = 2, weight = 0.24, value = 2600, mag = { cal = "762r", cap = 10, fits = "svd" } },
	-- Munición. dmg = daño a la carne. pen = penetración (el blindaje de clase N aguanta N x 10).
	a762_ps = { name = "7,62 PS", short = "PS", kind = "ammo", w = 1, h = 1, stack = 60, weight = 0.016, value = 95, ammo = { cal = "762", dmg = 54, pen = 35 } },
	a762_hp = { name = "7,62 expansiva", short = "HP", kind = "ammo", w = 1, h = 1, stack = 60, weight = 0.016, value = 80, ammo = { cal = "762", dmg = 72, pen = 14 } },
	a762_bp = { name = "7,62 perforante", short = "BP", kind = "ammo", w = 1, h = 1, stack = 60, weight = 0.016, value = 260, ammo = { cal = "762", dmg = 50, pen = 48 } },
	a9_fmj = { name = "9 mm FMJ", short = "FMJ", kind = "ammo", w = 1, h = 1, stack = 50, weight = 0.01, value = 40, ammo = { cal = "9", dmg = 42, pen = 16 } },
	a9_ap = { name = "9 mm perforante", short = "AP", kind = "ammo", w = 1, h = 1, stack = 50, weight = 0.01, value = 150, ammo = { cal = "9", dmg = 36, pen = 31 } },
	a12g_buck = { name = "12G Postas 8.5mm", short = "12G P", kind = "ammo", w = 1, h = 1, stack = 24, weight = 0.042, value = 140, ammo = { cal = "12g", dmg = 24, pen = 12, pellets = 6 } },
	a12g_slug = { name = "12G Bala AP-20", short = "AP-20", kind = "ammo", w = 1, h = 1, stack = 24, weight = 0.044, value = 290, ammo = { cal = "12g", dmg = 105, pen = 34, pellets = 1, spreadMult = 0.14 } },
	a762r_lps = { name = "7,62x54R LPS", short = "LPS", kind = "ammo", w = 1, h = 1, stack = 40, weight = 0.022, value = 190, ammo = { cal = "762r", dmg = 84, pen = 42 } },
	a762r_sn = { name = "7,62x54R SNB Perf.", short = "SNB", kind = "ammo", w = 1, h = 1, stack = 40, weight = 0.022, value = 390, ammo = { cal = "762r", dmg = 78, pen = 58 } },
	-- Protección. zones = partes que cubre.
	casco_acero = { name = "Casco de acero", short = "Acero", kind = "gear", slot = "helmet", w = 2, h = 2, weight = 1.3, value = 6000, armor = { class = 2, max = 30, zones = { Head = true } } },
	casco_tactico = { name = "Casco táctico Vega", short = "Vega", kind = "gear", slot = "helmet", w = 2, h = 2, weight = 1.4, value = 26000, armor = { class = 4, max = 36, zones = { Head = true } } },
	casco_pesado = { name = "Casco pesado Bastión", short = "Bastión", kind = "gear", slot = "helmet", w = 2, h = 2, weight = 3.2, value = 52000, armor = { class = 5, max = 50, zones = { Head = true }, face = true } },
	auriculares = { name = "Auriculares activos", short = "Auric.", kind = "gear", slot = "headset", w = 2, h = 2, weight = 0.4, value = 14000 },
	pasamontanas = { name = "Pasamontañas", short = "Pasam.", kind = "gear", slot = "face", w = 1, h = 1, weight = 0.1, value = 900 },
	mascara_gas = { name = "Máscara del Barón", short = "Máscara", kind = "gear", slot = "face", rare = true, w = 2, h = 2, weight = 0.7, value = 64000 },
	chaleco_ligero = { name = "Chaleco ligero", short = "Ligero", kind = "gear", slot = "armor", w = 3, h = 3, weight = 2.8, value = 13000, armor = { class = 2, max = 45, zones = { Chest = true, Stomach = true } } },
	chaleco_medio = { name = "Portaplacas Taiga", short = "Taiga", kind = "gear", slot = "armor", w = 3, h = 3, weight = 7.5, value = 41000, armor = { class = 4, max = 60, zones = { Chest = true, Stomach = true } } },
	chaleco_pesado = { name = "Blindaje Bastión", short = "Bastión", kind = "gear", slot = "armor", w = 3, h = 4, weight = 13, value = 98000, armor = { class = 5, max = 85, zones = { Chest = true, Stomach = true, LeftArm = true, RightArm = true } } },
	-- Carga
	rig_basico = { name = "Chaleco de carga simple", short = "Carga S", kind = "gear", slot = "rig", w = 3, h = 2, weight = 0.8, value = 6500, grids = { { 1, 2 }, { 1, 2 }, { 1, 2 }, { 2, 1 } } },
	rig_tactico = { name = "Chaleco de carga Lince", short = "Lince", kind = "gear", slot = "rig", w = 3, h = 3, weight = 1.4, value = 23000, grids = { { 1, 2 }, { 1, 2 }, { 1, 2 }, { 1, 2 }, { 2, 2 }, { 1, 1 }, { 1, 1 } } },
	mochila_pequena = { name = "Mochila urbana", short = "Urbana", kind = "gear", slot = "backpack", w = 3, h = 3, weight = 0.9, value = 9000, grids = { { 4, 4 } } },
	mochila_tactica = { name = "Mochila de asalto Oso", short = "Oso", kind = "gear", slot = "backpack", w = 4, h = 5, weight = 1.9, value = 34000, grids = { { 5, 6 } } },
	funda = { name = "Contenedor seguro", short = "Seguro", kind = "gear", slot = "secure", w = 3, h = 2, weight = 0.6, value = 0, grids = { { 2, 2 } } },
	funda_gamma = { name = "Contenedor Gamma (3x3)", short = "Gamma", kind = "gear", slot = "secure", rare = true, w = 3, h = 3, weight = 0.8, value = 0, grids = { { 3, 3 } } },
	funda_omega = { name = "Contenedor Omega (4x3)", short = "Omega", kind = "gear", slot = "secure", rare = true, w = 4, h = 3, weight = 1.0, value = 0, grids = { { 4, 3 } } },
	-- Curación. time = segundos de preparación. rate = puntos de vida por segundo.
	venda = { name = "Venda", kind = "med", w = 1, h = 1, weight = 0.05, uses = 1, time = 2.5, value = 900, fix = { light = 1 } },
	torniquete = { name = "Torniquete", kind = "med", w = 1, h = 1, weight = 0.1, uses = 1, time = 3, value = 1800, fix = { heavy = 1 } },
	ferula = { name = "Férula", kind = "med", w = 1, h = 1, weight = 0.2, uses = 1, time = 5, value = 1500, fix = { fracture = 1 } },
	botiquin = { name = "Botiquín", kind = "med", w = 1, h = 1, weight = 0.5, uses = 120, time = 2, rate = 20, value = 4200, heal = true, fix = { light = 20 } },
	botiquin_grande = { name = "Botiquín de combate", short = "Botiquín C.", kind = "med", w = 2, h = 2, weight = 1.2, uses = 350, time = 2.5, rate = 26, value = 15500, heal = true, fix = { light = 25, heavy = 80 } },
	cirugia = { name = "Kit quirúrgico", kind = "med", w = 2, h = 1, weight = 0.6, uses = 3, time = 14, value = 14000, surgery = true },
	analgesico = { name = "Analgésico", kind = "med", w = 1, h = 1, weight = 0.05, uses = 4, time = 2.5, value = 2600, painkiller = 150 },
	-- Comida y bebida. food = energía e hidratación que da entero.
	agua = { name = "Botella de agua", short = "Agua", kind = "food", w = 1, h = 2, weight = 0.6, uses = 2, time = 3, value = 2100, food = { 0, 60 } },
	conserva = { name = "Conserva de carne", short = "Conserva", kind = "food", w = 1, h = 1, weight = 0.35, uses = 1, time = 5, value = 1700, food = { 55, -5 } },
	galletas = { name = "Galletas del ejército", short = "Galletas", kind = "food", w = 1, h = 1, weight = 0.1, uses = 1, time = 4, value = 900, food = { 25, -10 } },
	-- Objetos de valor
	tornillos = { name = "Tornillos", kind = "junk", w = 1, h = 1, weight = 0.3, value = 1400 },
	cinta = { name = "Cinta aislante", short = "Cinta", kind = "junk", w = 1, h = 1, weight = 0.1, value = 1900 },
	bateria = { name = "Batería", kind = "junk", w = 2, h = 2, weight = 6, value = 14500 },
	herramientas = { name = "Caja de herramientas", short = "Herram.", kind = "junk", w = 2, h = 1, weight = 2.5, value = 7800 },
	disco = { name = "Disco duro", kind = "junk", rare = true, w = 1, h = 1, weight = 0.4, value = 19000 },
	reloj = { name = "Reloj de oro", kind = "junk", rare = true, w = 1, h = 1, weight = 0.15, value = 32000 },
	expediente = { name = "Expediente", kind = "junk", rare = true, w = 1, h = 2, weight = 0.3, value = 41000 },
	radio = { name = "Radio militar", kind = "junk", rare = true, w = 2, h = 2, weight = 4, value = 58000 },
} :: { [string]: any }

-- Ranuras del equipo y qué tipo de objeto aceptan.
Items.Slots = {
	{ "headset", "headset", "AURICULARES" }, { "helmet", "helmet", "CASCO" }, { "face", "face", "CARA" },
	{ "armor", "armor", "BLINDAJE" }, { "holster", "holster", "PISTOLERA" },
	{ "primary", "long", "ARMA PRINCIPAL" }, { "secondary", "long", "A LA ESPALDA" },
	{ "rig", "rig", "CHALECO DE CARGA" }, { "backpack", "backpack", "MOCHILA" }, { "secure", "secure", "SEGURO" },
}
Items.SlotType = {} :: { [string]: string }
for _, s in ipairs(Items.Slots) do
	Items.SlotType[s[1]] = s[2]
end

-- Tablas de loot. weight = probabilidad relativa. min/max = cantidad.
-- El nombre de la pieza en Workspace > Maps > (mapa) > Loot decide la tabla.
Items.Loot = {
	medico = {
		title = "Armario médico", w = 5, h = 5, rolls = { 2, 5 },
		{ id = "venda", weight = 30 }, { id = "torniquete", weight = 18 }, { id = "ferula", weight = 16 },
		{ id = "botiquin", weight = 18 }, { id = "analgesico", weight = 14 },
		{ id = "botiquin_grande", weight = 6 }, { id = "cirugia", weight = 4 },
	},
	militar = {
		title = "Caja militar", w = 6, h = 6, rolls = { 2, 5 },
		{ id = "a762_ps", weight = 26, min = 15, max = 50 }, { id = "a9_fmj", weight = 24, min = 15, max = 50 },
		{ id = "a762_bp", weight = 6, min = 8, max = 24 }, { id = "a9_ap", weight = 8, min = 8, max = 30 }, { id = "a762_hp", weight = 10, min = 12, max = 40 },
		{ id = "mag_kv7", weight = 12 }, { id = "mag_sp9", weight = 10 }, { id = "mag_pm9", weight = 6 },
		{ id = "kv7", weight = 3 }, { id = "sp9", weight = 5 }, { id = "pm9", weight = 5 }, { id = "sg12", weight = 4 }, { id = "svd", weight = 1.6 },
		{ id = "mag_sg12", weight = 8 }, { id = "mag_svd", weight = 5 }, { id = "a12g_buck", weight = 14, min = 6, max = 18 }, { id = "a762r_lps", weight = 9, min = 8, max = 24 },
		{ id = "casco_acero", weight = 5 }, { id = "casco_tactico", weight = 2 }, { id = "chaleco_ligero", weight = 4 }, { id = "chaleco_medio", weight = 2 },
		{ id = "rig_tactico", weight = 3 }, { id = "auriculares", weight = 3 }, { id = "botiquin", weight = 8 }, { id = "galletas", weight = 8 }, { id = "radio", weight = 1.5 },
	},
	taquilla = {
		title = "Taquilla", w = 4, h = 5, rolls = { 1, 4 },
		{ id = "tornillos", weight = 18 }, { id = "cinta", weight = 18 }, { id = "conserva", weight = 16 }, { id = "agua", weight = 14 },
		{ id = "herramientas", weight = 9 }, { id = "bateria", weight = 4 }, { id = "a9_fmj", weight = 12, min = 8, max = 30 },
		{ id = "venda", weight = 12 }, { id = "pasamontanas", weight = 6 }, { id = "rig_basico", weight = 4 }, { id = "mochila_pequena", weight = 4 },
		{ id = "pm9", weight = 3 }, { id = "reloj", weight = 1 },
	},
	oficina = {
		title = "Archivador", w = 4, h = 4, rolls = { 1, 3 },
		{ id = "cinta", weight = 18 }, { id = "galletas", weight = 14 }, { id = "agua", weight = 10 }, { id = "analgesico", weight = 10 },
		{ id = "disco", weight = 9 }, { id = "expediente", weight = 3 }, { id = "reloj", weight = 3 },
	},
	-- Lo que llevan encima los enemigos además de su equipo.
	saqueador = {
		rolls = { 1, 4 },
		{ id = "venda", weight = 22 }, { id = "torniquete", weight = 8 }, { id = "botiquin", weight = 7 }, { id = "conserva", weight = 12 },
		{ id = "galletas", weight = 14 }, { id = "agua", weight = 9 }, { id = "tornillos", weight = 10 }, { id = "cinta", weight = 10 }, { id = "reloj", weight = 1 },
	},
	soldado = {
		rolls = { 3, 6 },
		{ id = "venda", weight = 14 }, { id = "torniquete", weight = 16 }, { id = "botiquin", weight = 18 }, { id = "analgesico", weight = 14 }, { id = "ferula", weight = 10 },
		{ id = "galletas", weight = 12 }, { id = "agua", weight = 8 }, { id = "a762_ps", weight = 14, min = 10, max = 40 }, { id = "botiquin_grande", weight = 4 }, { id = "disco", weight = 3 },
	},
	jefe = {
		rolls = { 5, 7 },
		{ id = "botiquin_grande", weight = 14 }, { id = "cirugia", weight = 12 }, { id = "analgesico", weight = 12 }, { id = "a762_bp", weight = 16, min = 20, max = 50 },
		{ id = "expediente", weight = 12 }, { id = "reloj", weight = 14 }, { id = "disco", weight = 12 }, { id = "torniquete", weight = 8 },
	},
} :: { [string]: any }

-- rng: función que devuelve un número entre 0 y 1.
function Items.roll(kind: string, rng: () -> number): { { id: string, count: number } }
	local tab = Items.Loot[kind]
	local total = 0
	for _, e in ipairs(tab) do
		total += e.weight
	end
	local out = {}
	local n = tab.rolls[1] + math.floor(rng() * (tab.rolls[2] - tab.rolls[1] + 1))
	for _ = 1, n do
		local r = rng() * total
		for _, e in ipairs(tab) do
			r -= e.weight
			if r <= 0 then
				local lo, hi = e.min or 1, e.max or 1
				table.insert(out, { id = e.id, count = math.min(hi, lo + math.floor(rng() * (hi - lo + 1))) })
				break
			end
		end
	end
	return out
end

return Items
