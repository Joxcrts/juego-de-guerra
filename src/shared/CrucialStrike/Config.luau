-- CONFIG: todos los números que querrás ajustar están aquí.
local Config = {}

Config.Raid = {
	Duration = 40 * 60, -- lo que dura una incursión: minutos x 60
	ExtractTime = 7, -- segundos dentro de la zona para extraer
	LootRefill = 18 * 60, -- cada cuánto se rellenan los contenedores
	SearchTime = 0.7, -- segundos en registrar cada objeto
	LootDistance = 12, -- distancia máxima para saquear
	BagLife = 15 * 60, -- vida de las bolsas de los muertos
}

Config.Stash = { w = 10, h = 30 } -- alijo del menú

Config.Move = {
	Walk = 10,
	Sprint = 17,
	Aim = 6,
	Stamina = 9,
	Recover = 1.4,
	LightLoad = 18, -- kilos que llevas sin notarlo
	HeavyLoad = 50, -- con este peso vas a la mitad de velocidad y casi sin resistencia
}

Config.Survival = {
	Energy = 2.4, -- energía que gastas por minuto
	Water = 3.2, -- hidratación que gastas por minuto
	Starve = 0.7, -- vida por segundo que pierdes con una de las dos a cero
	MinStart = 60, -- con cuánto empiezas como mínimo cada incursión
}

Config.LoadRound = 0.09 -- segundos por bala al llenar un cargador en la incursión

Config.Bodycam = {
	Fov = 88,
	AimFov = 66,
	Offset = Vector3.new(0.15, 1.25, -0.35), -- cámara montada en el pecho/hombro
	Sensitivity = 0.22, -- grados por píxel
	FreeAim = 9, -- grados que el arma se mueve sin mover la cámara
	FreeAimAds = 0.45,
	Follow = 2.2, -- rapidez con la que la cámara persigue al arma
	Shake = 1, -- 0 = sin balanceo, 1 = normal. Bájalo si marea.
	DarkVignette = 0.55, -- 0 a 1
}

-- Enemigos. spread = grados de error. damage = parte del daño de la bala que hacen. health = vida respecto a un jugador.
Config.Bots = {
	Respawn = 4 * 60, -- segundos hasta que llega otro en su lugar
	BodyLife = 10 * 60, -- cuánto duran los cuerpos en el suelo
	Groups = { saqueador = 8, soldado = 5 }, -- cuántos hay por mapa, sin contar al jefe
	BossChance = 1, -- 1 = el jefe sale siempre, 0.3 = tres de cada diez veces
	BossGuards = 2,
	Types = {
		saqueador = {
			name = "Saqueador",
			sight = 135,
			damage = 0.42,
			interval = 0.17,
			spread = 3.6,
			reaction = 0.85,
			walk = 7,
			chase = 12,
			health = 0.85,
			scale = 1,
		},
		soldado = {
			name = "Contratista",
			sight = 180,
			damage = 0.45,
			interval = 0.12,
			spread = 2.5,
			reaction = 0.5,
			walk = 8,
			chase = 14,
			health = 1,
			scale = 1,
		},
		jefe = {
			name = "El Barón",
			sight = 195,
			damage = 0.5,
			interval = 0.11,
			spread = 2.1,
			reaction = 0.4,
			walk = 6,
			chase = 13,
			health = 2.4,
			scale = 1.07,
		},
	} :: { [string]: any },
}

-- Sangre: "ligera" (recomendada), "intensa" o "no".
-- "ligera" busca encajar en la clasificación Moderate de Roblox; "intensa" apunta a Restricted (solo 18+).
Config.Blood = "ligera"

-- SONIDO: importa efectos.ogg y ambiente.ogg en Studio y pega aquí los dos números.
-- Mientras EffectsId sea 0 suenan los de Config.Library y Config.Fallback. Sin importar los archivos no hay voces rusas.
Config.EffectsId = 0
Config.AmbienceId = 0
Config.VoiceVolume = 1

-- Ambiente. Los bucles son de la biblioteca de Roblox; si importas ambiente.ogg, sustituye al viento.
Config.Ambience = {
	Wind = 9125515918,
	Indoor = 9125446278,
	WindVolume = 0.35,
	IndoorVolume = 0.25,
	EveryMin = 9,
	EveryMax = 24, -- segundos entre sonidos lejanos
	Dust = 16, -- motas de polvo por segundo cerca de la cámara (0 = ninguna)
	Fog = 5, -- bancos de niebla baja por segundo (0 = ninguno)
}

-- Segundo inicial y final de cada toma dentro de efectos.ogg.
Config.Regions = {
	shot = { { 0.1, 1.6 }, { 1.85, 3.35 }, { 3.6, 5.1 }, { 5.35, 6.85 } },
	shot_far = { { 7.1, 9.5 }, { 9.75, 12.15 }, { 12.4, 14.8 } },
	concrete = { { 15.05, 15.8 }, { 19.7, 20.45 }, { 24.35, 25.1 } },
	metal = { { 16.05, 16.85 }, { 20.7, 21.5 }, { 25.35, 26.15 } },
	wood = { { 17.1, 17.7 }, { 21.75, 22.35 }, { 26.4, 27 } },
	dirt = { { 17.95, 18.65 }, { 22.6, 23.3 }, { 27.25, 27.95 } },
	flesh = { { 18.9, 19.45 }, { 23.55, 24.1 }, { 28.2, 28.75 } },
	whiz = { { 29, 29.45 }, { 29.7, 30.15 }, { 30.4, 30.85 } },
	ricochet = { { 31.1, 31.7 }, { 31.95, 32.55 }, { 32.8, 33.4 } },
	reload = { { 33.65, 35.95 } },
	empty = { { 36.2, 36.3 } },
	drip = { { 36.55, 37.15 } },
	beep = { { 37.4, 37.9 } },
	contact1 = { { 38.15, 39.885 } },
	contact2 = { { 40.135, 41.931 } },
	search1 = { { 42.181, 44.266 } },
	search2 = { { 44.516, 47.116 } },
	idle1 = { { 47.366, 49.823 } },
	idle2 = { { 50.073, 52.353 } },
	hurt1 = { { 52.603, 53.91 } },
	hurt2 = { { 54.16, 55.404 } },
	r_deploy = { { 55.654, 58.676 } },
	r_extract = { { 58.926, 61.51 } },
	r_radio = { { 61.76, 65.032 }, { 65.282, 69.084 }, { 69.334, 72.56 } },
	r_dead = { { 72.81, 74.052 } },
	bodyfall = { { 74.302, 75.302 }, { 75.552, 76.552 }, { 76.802, 77.802 } },
	death_self = { { 78.052, 84.052 } },
	grunt = { { 84.302, 85.052 }, { 85.302, 86.052 }, { 86.302, 87.052 } },
	step = { { 87.302, 87.602 }, { 87.852, 88.152 }, { 88.402, 88.702 }, { 88.952, 89.252 } },
} :: { [string]: { { number } } }

-- Mientras EffectsId sea 0 suenan estos, de la biblioteca de Roblox (Pro Sound Effects, comprobados en Studio).
Config.Library = {
	shot = { 128799811976358, 113710391241229, 9118174271 },
	-- Disparos lejanos reales (eco de guerra en valle abierto)
	shot_far = { 88883241859623, 100562081147925, 114840719971997, 133011339067622, 130108908845542 },
	-- Sonidos realistas por arma (ArcCW, Call of Pripyat, ProSoundEffects — verificados en Studio)
	shot_kv7 = { 128799811976358, 113710391241229, 5910000043 },
	shot_kv7_in = { 107457358196366 },
	shot_sp9 = { 110566678057336, 801170812 },
	shot_pm9 = { 127604219525464, 127422793660923 },
	shot_sg12 = { 132711300701696, 127720368177687, 113543931016554 },
	shot_svd = { 98063753863205, 130570662564570, 5700090398 },
	-- Casquillos, bombeo de escopeta y desenfunde
	shell = { 9113633777, 9113633908 },
	shell_conc = { 103073385815737 },
	pump_sg12 = { 113837896417526 },
	equip_kv7 = { 93254619475991 },
	equip_sg12 = { 135021341713034 },
	-- Recargas reales
	reload_kv7 = { 6414222958, 132828889771041 },
	reload_sp9 = { 107027907490465, 98964578638239 },
	reload_pm9 = { 111755785288574, 80918864370950 },
	reload_sg12 = { 114545815394137 },
	reload_svd = { 137782748730401, 108652148544303 },
	concrete = { 9125869495, 9125869138 },
	metal = { 9125672726, 9116673678 },
	wood = { 9120962381, 9120962232 },
	dirt = { 9118598279, 9118597103 },
	flesh = { 9113513536, 9113513395 },
	whiz = { 9118168585, 9118168291 },
	ricochet = { 9114114690, 9114114604 },
	armor = { 9119072899, 9119072631 },
	grunt = { 9116451739, 9116451917, 9114030316, 9114030290 },
	bodyfall = { 9113480915, 9113470178, 9113470969 },
	step = { 9118688006, 9118687058, 9114523345, 9114523629 },
	static = { 9118027586, 9118026930 },
	-- Ambiente
	crow = { 9118066001, 9118067222, 9118066963 },
	wolves = { 9120051478, 9120051623 },
	creak = { 9116549551, 9116638731 },
	gust = { 9120698636 },
	artillery = { 9113169432 },
} :: { [string]: { number } }

-- Sonidos de reserva: vienen con Roblox y se superponen en capas { archivo, velocidad, volumen, filtro, retraso }.
-- El filtro "seco" quita graves (impactos) y "golpe" satura y quita cola (disparos).
local BOOM, SNAP, HIT, CLICK =
	"rbxasset://sounds/impact_explosion_03.mp3",
	"rbxasset://sounds/snap.mp3",
	"rbxasset://sounds/collide.wav",
	"rbxasset://sounds/switch.wav"
Config.Fallback = {
	shot = {
		{ BOOM, 2.7, 0.9, "golpe" },
		{ SNAP, 0.75, 1, "golpe" },
		{ SNAP, 1.9, 0.5, "seco" },
		{ CLICK, 1.6, 0.15, "seco", 0.05 },
	},
	shot_far = { { BOOM, 1.5, 0.7, "lejos" }, { SNAP, 0.45, 0.4, "lejos" } },
	concrete = { { SNAP, 1.15, 1, "seco" }, { HIT, 2.2, 0.5, "seco" }, { SNAP, 2.6, 0.25, "seco", 0.06 } },
	metal = { { SNAP, 1.9, 0.8, "seco" }, { "rbxasset://sounds/unsheath.wav", 1.7, 0.5, "seco" } },
	wood = { { SNAP, 0.8, 0.9, "seco" }, { HIT, 1.5, 0.7, "seco" } },
	dirt = { { HIT, 1.1, 0.8 }, { SNAP, 0.6, 0.4, "seco" } },
	flesh = { { "rbxasset://sounds/splat.wav", 1.5, 0.7, "seco" }, { HIT, 1.25, 0.8 } },
	whiz = { { "rbxasset://sounds/swordslash.wav", 2.4, 0.6, "seco" }, { SNAP, 2.4, 0.8, "seco" } },
	ricochet = { { "rbxasset://sounds/unsheath.wav", 2.3, 0.5, "seco" } },
	reload = { { CLICK, 0.7, 1 }, { CLICK, 0.9, 1, nil, 1.1 }, { CLICK, 1.2, 1, nil, 1.8 } },
	empty = { { CLICK, 1.5, 1 } },
	beep = { { "rbxasset://sounds/electronicpingshort.wav", 1, 1 } },
	step = { { HIT, 1.9, 0.35, "lejos" }, { SNAP, 0.9, 0.12, "seco" } },
	bodyfall = { { HIT, 0.55, 1, "lejos" }, { HIT, 0.8, 0.6, "lejos", 0.18 }, { CLICK, 0.6, 0.15, "seco", 0.22 } },
	grunt = { { HIT, 0.7, 0.4, "lejos" } },
	-- Sonidos turbios y aterradores de zona de guerra (distorsión, eco y tono sombrío)
	war_scream = {
		{ "rbxassetid://9114030316", 0.68, 0.85, "terror" },
		{ "rbxassetid://9120051623", 0.58, 0.45, "lejos", 0.08 },
	},
	war_groan = {
		{ "rbxassetid://9116451739", 0.64, 0.8, "terror" },
		{ "rbxassetid://9116549551", 0.6, 0.45, "lejos", 0.1 },
	},
	war_siren = {
		{ "rbxassetid://9120698636", 0.42, 0.75, "terror" },
		{ "rbxassetid://9118027586", 0.36, 0.4, "lejos", 0.15 },
	},
	war_boom = {
		{ "rbxassetid://9113169432", 0.72, 1.0, "lejos" },
		{ BOOM, 0.45, 0.85, "lejos", 0.12 },
	},
	horror_whisper = {
		{ "rbxassetid://9120698636", 0.58, 0.45, "terror" },
		{ "rbxassetid://9118027586", 0.4, 0.25, "lejos", 0.1 },
	},
	metal_groan = {
		{ "rbxassetid://9116549551", 0.52, 0.85, "terror" },
		{ "rbxassetid://9116638731", 0.58, 0.65, "lejos", 0.18 },
	},
	death_self = {
		{ "rbxassetid://9125572450", 1, 0.8 }, -- aire que se corta
		{ "rbxassetid://9113470178", 0.9, 1, nil, 0.6 }, -- el cuerpo contra el suelo
		{ CLICK, 0.5, 0.2, "seco", 0.85 },
		{ "rbxassetid://9118026930", 0.9, 0.35, nil, 1.5 }, -- la cámara pierde la señal
		{ "rbxassetid://9118027586", 0.8, 0.2, nil, 2.9 },
	},
} :: { [string]: { { any } } }

return Config
