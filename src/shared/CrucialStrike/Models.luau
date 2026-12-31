-- MODELS: modelos propios hechos por piezas. Sirven para el mundo, los enemigos y los iconos del inventario.
-- Pieza: { forma, tamaño, posición (CFrame), color, material, hueso? }
-- formas: "b" bloque, "e" elipsoide, "c" cilindro vertical, "z" cilindro a lo largo de Z, "x" cilindro a lo largo de X, "w" cuña
local Models = {}

local V, C, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local FABRIC, METAL, PLASTIC, WOOD, LEATHER, NEON, GLASS =
	"Fabric", "Metal", "SmoothPlastic", "Wood", "Leather", "Neon", "Glass"

local STEEL, BLACK, DARK, POLY = rgb(52, 54, 57), rgb(22, 23, 24), rgb(34, 36, 37), rgb(28, 29, 30)
local BIRCH, RED, WHITE, OLIVE = rgb(122, 66, 34), rgb(150, 34, 30), rgb(206, 204, 194), rgb(74, 78, 54)
local BRASS, GREY = rgb(176, 138, 62), rgb(98, 102, 104)

local M: { [string]: { any } } = {}
Models.Defs = M

---------------------------------------------------------------- ARMAS (el cañón apunta a -Z; el origen es el cajón)
M.kv7 = {
	{ "b", V(0.17, 0.2, 1.0), C(0, 0, 0), STEEL, METAL },
	{ "z", V(0.17, 0.17, 0.86), C(0, 0.09, 0.02), STEEL, METAL },
	{ "b", V(0.03, 0.03, 0.4), C(0.095, 0.07, -0.05), BLACK, METAL },
	{ "z", V(0.05, 0.05, 0.12), C(0.13, 0.07, -0.2), GREY, METAL },
	{ "b", V(0.02, 0.05, 0.3), C(0.095, 0, 0.1), BLACK, METAL },
	{ "b", V(0.18, 0.15, 0.6), C(0, -0.01, -0.8), BIRCH, WOOD },
	{ "z", V(0.15, 0.15, 0.55), C(0, 0.11, -0.78), BIRCH, WOOD },
	{ "z", V(0.07, 0.07, 1.0), C(0, 0.02, -1.42), BLACK, METAL },
	{ "z", V(0.055, 0.055, 0.45), C(0, 0.12, -1.18), BLACK, METAL },
	{ "b", V(0.09, 0.2, 0.1), C(0, 0.07, -1.38), STEEL, METAL },
	{ "b", V(0.08, 0.13, 0.08), C(0, 0.09, -1.76), STEEL, METAL },
	{ "b", V(0.014, 0.1, 0.03), C(0, 0.19, -1.76), rgb(210, 90, 50), METAL },
	{ "z", V(0.1, 0.1, 0.16), C(0, 0.02, -1.95), DARK, METAL },
	{ "b", V(0.09, 0.06, 0.16), C(0, 0.18, -0.42), BLACK, METAL },
	{ "b", V(0.03, 0.06, 0.04), C(-0.032, 0.225, -0.36), BLACK, METAL },
	{ "b", V(0.03, 0.06, 0.04), C(0.032, 0.225, -0.36), BLACK, METAL },
	{ "b", V(0.11, 0.36, 0.17), C(0, -0.25, 0.36) * A(rad(-20), 0, 0), BIRCH, WOOD },
	{ "b", V(0.03, 0.03, 0.2), C(0, -0.2, 0.17), BLACK, METAL },
	{ "b", V(0.02, 0.1, 0.03), C(0, -0.13, 0.2), BLACK, METAL },
	{ "b", V(0.12, 0.17, 0.8), C(0, -0.05, 0.88) * A(rad(5), 0, 0), BIRCH, WOOD },
	{ "b", V(0.13, 0.34, 0.14), C(0, -0.11, 1.26), BIRCH, WOOD },
	{ "b", V(0.135, 0.36, 0.04), C(0, -0.11, 1.34), BLACK, METAL },
}
M.sp9 = {
	{ "b", V(0.16, 0.22, 0.9), C(0, 0, 0), POLY, PLASTIC },
	{ "b", V(0.12, 0.06, 0.95), C(0, 0.14, -0.02), BLACK, METAL },
	{ "b", V(0.17, 0.2, 0.5), C(0, 0, -0.66), POLY, PLASTIC },
	{ "b", V(0.18, 0.03, 0.42), C(0, 0.05, -0.66), BLACK, METAL },
	{ "b", V(0.18, 0.03, 0.42), C(0, -0.04, -0.66), BLACK, METAL },
	{ "z", V(0.07, 0.07, 0.34), C(0, 0.03, -1.04), BLACK, METAL },
	{ "z", V(0.12, 0.12, 0.16), C(0, 0.03, -1.2), DARK, METAL },
	{ "b", V(0.1, 0.34, 0.15), C(0, -0.24, 0.3) * A(rad(-16), 0, 0), POLY, PLASTIC },
	{ "b", V(0.03, 0.03, 0.2), C(0, -0.19, 0.12), BLACK, METAL },
	{ "b", V(0.09, 0.05, 0.62), C(0, 0.05, 0.74), STEEL, METAL },
	{ "b", V(0.09, 0.05, 0.6), C(0, -0.09, 0.76) * A(rad(10), 0, 0), STEEL, METAL },
	{ "b", V(0.1, 0.34, 0.06), C(0, -0.05, 1.06), BLACK, PLASTIC },
	{ "b", V(0.1, 0.1, 0.24), C(0, 0.23, -0.1), DARK, METAL },
	{ "b", V(0.02, 0.09, 0.03), C(-0.04, 0.24, -0.2), BLACK, METAL },
	{ "b", V(0.02, 0.09, 0.03), C(0.04, 0.24, -0.2), BLACK, METAL },
	{ "b", V(0.014, 0.05, 0.02), C(0, 0.215, -0.98), rgb(210, 90, 50), METAL },
}
M.pm9 = {
	{ "b", V(0.11, 0.12, 0.62), C(0, 0.06, -0.12), STEEL, METAL },
	{ "z", V(0.055, 0.055, 0.1), C(0, 0.06, -0.45), BLACK, METAL },
	{ "b", V(0.1, 0.09, 0.5), C(0, -0.03, -0.1), DARK, METAL },
	{ "b", V(0.115, 0.36, 0.19), C(0, -0.2, 0.1) * A(rad(-12), 0, 0), rgb(72, 36, 24), PLASTIC },
	{ "b", V(0.02, 0.09, 0.14), C(0.058, -0.2, 0.1) * A(rad(-12), 0, 0), BLACK, PLASTIC },
	{ "b", V(0.03, 0.03, 0.17), C(0, -0.13, -0.1), DARK, METAL },
	{ "b", V(0.03, 0.03, 0.03), C(0, 0.135, 0.14), BLACK, METAL },
	{ "b", V(0.014, 0.035, 0.03), C(0, 0.135, -0.38), rgb(210, 90, 50), METAL },
}
-- Cargadores: se ven puestos en el arma y sueltos en el inventario.
M.mag_kv7 = {
	{ "b", V(0.09, 0.22, 0.2), C(0, 0.08, 0), rgb(96, 44, 22), PLASTIC },
	{ "b", V(0.09, 0.22, 0.2), C(0, -0.1, -0.04) * A(rad(16), 0, 0), rgb(96, 44, 22), PLASTIC },
	{ "b", V(0.09, 0.2, 0.2), C(0, -0.26, -0.115) * A(rad(32), 0, 0), rgb(96, 44, 22), PLASTIC },
	{ "b", V(0.1, 0.03, 0.21), C(0, -0.35, -0.17) * A(rad(32), 0, 0), BLACK, METAL },
	{ "z", V(0.05, 0.05, 0.16), C(0, 0.2, 0), BRASS, METAL },
}
M.mag_sp9 = {
	{ "b", V(0.08, 0.56, 0.14), C(0, -0.06, 0) * A(rad(6), 0, 0), BLACK, PLASTIC },
	{ "b", V(0.09, 0.04, 0.16), C(0, -0.35, -0.03) * A(rad(6), 0, 0), DARK, PLASTIC },
	{ "z", V(0.04, 0.04, 0.1), C(0, 0.23, 0.03), BRASS, METAL },
}
M.mag_pm9 = {
	{ "b", V(0.07, 0.34, 0.14), C(0, 0, 0), STEEL, METAL },
	{ "b", V(0.09, 0.03, 0.18), C(0, -0.18, 0), BLACK, PLASTIC },
	{ "z", V(0.04, 0.04, 0.1), C(0, 0.18, 0), BRASS, METAL },
}
local function rounds(tip: Color3, k: number): { any }
	local out: { any } = { { "b", V(0.5, 0.05, 0.34), C(0, -0.2, 0), rgb(92, 74, 52), "Cardboard" } }
	for x = -1, 1 do
		for z = -1, 1, 2 do
			table.insert(out, { "c", V(0.09, 0.26 * k, 0.09), C(x * 0.14, -0.05, z * 0.07), BRASS, METAL })
			table.insert(out, { "e", V(0.07, 0.16 * k, 0.07), C(x * 0.14, 0.08 * k, z * 0.07), tip, METAL })
		end
	end
	return out
end
M.a762_ps, M.a762_hp, M.a762_bp =
	rounds(rgb(170, 96, 60), 1.15), rounds(rgb(190, 186, 170), 1.15), rounds(rgb(26, 26, 28), 1.15)
M.a9_fmj, M.a9_ap = rounds(rgb(176, 100, 62), 0.7), rounds(rgb(26, 26, 28), 0.7)
M.mag_sg12 = {
	{ "c", V(0.11, 0.34, 0.11), C(-0.07, 0, 0), RED, PLASTIC },
	{ "c", V(0.11, 0.34, 0.11), C(0.07, 0, 0), RED, PLASTIC },
	{ "c", V(0.115, 0.08, 0.115), C(-0.07, -0.14, 0), BRASS, METAL },
	{ "c", V(0.115, 0.08, 0.115), C(0.07, -0.14, 0), BRASS, METAL },
}
M.mag_svd = {
	{ "b", V(0.08, 0.38, 0.25), C(0, 0, 0), STEEL, METAL },
	{ "b", V(0.09, 0.03, 0.27), C(0, -0.2, 0), BLACK, METAL },
	{ "z", V(0.05, 0.05, 0.22), C(0, 0.2, 0), BRASS, METAL },
}
M.a12g_buck = {
	{ "b", V(0.46, 0.05, 0.32), C(0, -0.2, 0), rgb(110, 32, 28), "Cardboard" },
	{ "c", V(0.11, 0.3, 0.11), C(-0.12, -0.02, -0.06), RED, PLASTIC },
	{ "c", V(0.11, 0.3, 0.11), C(0.0, -0.02, -0.06), RED, PLASTIC },
	{ "c", V(0.11, 0.3, 0.11), C(0.12, -0.02, -0.06), RED, PLASTIC },
	{ "c", V(0.11, 0.3, 0.11), C(-0.06, -0.02, 0.07), RED, PLASTIC },
	{ "c", V(0.11, 0.3, 0.11), C(0.06, -0.02, 0.07), RED, PLASTIC },
	{ "c", V(0.115, 0.08, 0.115), C(-0.12, -0.14, -0.06), BRASS, METAL },
	{ "c", V(0.115, 0.08, 0.115), C(0.0, -0.14, -0.06), BRASS, METAL },
	{ "c", V(0.115, 0.08, 0.115), C(0.12, -0.14, -0.06), BRASS, METAL },
}
M.a12g_slug = {
	{ "b", V(0.46, 0.05, 0.32), C(0, -0.2, 0), DARK, "Cardboard" },
	{ "c", V(0.11, 0.3, 0.11), C(-0.1, -0.02, 0), BLACK, PLASTIC },
	{ "c", V(0.11, 0.3, 0.11), C(0.1, -0.02, 0), BLACK, PLASTIC },
	{ "c", V(0.115, 0.09, 0.115), C(-0.1, -0.14, 0), BRASS, METAL },
	{ "c", V(0.115, 0.09, 0.115), C(0.1, -0.14, 0), BRASS, METAL },
}
M.a762r_lps, M.a762r_sn = rounds(rgb(186, 130, 58), 1.35), rounds(rgb(30, 32, 36), 1.35)

---------------------------------------------------------------- ROPA Y EQUIPO (relativo al hueso)
-- Cabeza: centro (0,0,0), 0.86 x 1.02 x 0.94. Torso alto: 1.5 x 1.3 x 0.82, mira a -Z.
local HEAD, TORSO = "Head", "UpperTorso"
local function helmet(shell: Color3, rail: Color3): { any }
	return {
		{ "e", V(1.06, 0.92, 1.16), C(0, 0.2, 0.02), shell, PLASTIC, HEAD },
		{ "b", V(1.03, 0.14, 0.5), C(0, 0.1, 0.24), shell, PLASTIC, HEAD },
		{ "b", V(0.66, 0.07, 0.2), C(0, 0.27, -0.54) * A(rad(-14), 0, 0), shell, PLASTIC, HEAD },
		{ "b", V(0.24, 0.22, 0.08), C(0, 0.42, -0.5) * A(rad(-24), 0, 0), rail, METAL, HEAD },
		{ "b", V(0.06, 0.1, 0.5), C(-0.53, 0.14, 0.05), rail, PLASTIC, HEAD },
		{ "b", V(0.06, 0.1, 0.5), C(0.53, 0.14, 0.05), rail, PLASTIC, HEAD },
		{ "b", V(0.26, 0.12, 0.05), C(0, 0.36, 0.58), rail, FABRIC, HEAD },
		{ "b", V(0.03, 0.5, 0.05), C(-0.44, -0.2, -0.1) * A(rad(14), 0, 0), BLACK, FABRIC, HEAD },
		{ "b", V(0.03, 0.5, 0.05), C(0.44, -0.2, -0.1) * A(rad(14), 0, 0), BLACK, FABRIC, HEAD },
	}
end
M.casco_acero = {
	{ "e", V(1.12, 0.98, 1.22), C(0, 0.2, 0.02), OLIVE, METAL, HEAD },
	{ "c", V(1.18, 0.07, 1.26), C(0, 0.12, 0), rgb(62, 66, 45), METAL, HEAD },
	{ "b", V(0.03, 0.62, 0.05), C(-0.45, -0.22, -0.08) * A(rad(12), 0, 0), rgb(64, 44, 28), LEATHER, HEAD },
	{ "b", V(0.03, 0.62, 0.05), C(0.45, -0.22, -0.08) * A(rad(12), 0, 0), rgb(64, 44, 28), LEATHER, HEAD },
}
M.casco_tactico = helmet(rgb(84, 86, 66), BLACK)
M.casco_oliva = helmet(rgb(74, 86, 52), rgb(46, 52, 36))
M.casco_pesado = helmet(rgb(40, 42, 44), rgb(20, 20, 21))
for _, p in ipairs({
	{ "b", V(0.86, 0.3, 0.06), C(0, 0.03, -0.62) * A(rad(-6), 0, 0), rgb(58, 74, 80), GLASS, HEAD },
	{ "b", V(0.92, 0.07, 0.09), C(0, 0.2, -0.61), BLACK, PLASTIC, HEAD },
	{ "b", V(0.92, 0.22, 0.08), C(0, -0.2, -0.6) * A(rad(10), 0, 0), rgb(40, 42, 44), METAL, HEAD },
	{ "b", V(0.08, 0.5, 0.36), C(-0.5, -0.02, -0.44), rgb(40, 42, 44), METAL, HEAD },
	{ "b", V(0.08, 0.5, 0.36), C(0.5, -0.02, -0.44), rgb(40, 42, 44), METAL, HEAD },
}) do
	table.insert(M.casco_pesado, p)
end
M.auriculares = {
	{ "x", V(0.17, 0.42, 0.38), C(-0.5, -0.03, 0.03), rgb(58, 62, 48), PLASTIC, HEAD },
	{ "x", V(0.17, 0.42, 0.38), C(0.5, -0.03, 0.03), rgb(58, 62, 48), PLASTIC, HEAD },
	{ "x", V(0.05, 0.26, 0.24), C(-0.6, -0.03, 0.03), BLACK, PLASTIC, HEAD },
	{ "x", V(0.05, 0.26, 0.24), C(0.6, -0.03, 0.03), BLACK, PLASTIC, HEAD },
	{ "b", V(1.02, 0.06, 0.12), C(0, 0.53, 0.03), BLACK, PLASTIC, HEAD },
	{ "b", V(0.04, 0.04, 0.44), C(-0.5, -0.24, -0.3) * A(0, rad(-14), 0), BLACK, PLASTIC, HEAD },
	{ "e", V(0.09, 0.08, 0.12), C(-0.42, -0.25, -0.52), BLACK, PLASTIC, HEAD },
}
M.pasamontanas = {
	{ "e", V(0.94, 1.1, 1.02), C(0, -0.01, 0.02), rgb(26, 27, 29), FABRIC, HEAD },
	{ "b", V(0.58, 0.14, 0.1), C(0, 0.09, -0.46), rgb(198, 160, 134), PLASTIC, HEAD },
	{ "e", V(0.11, 0.08, 0.05), C(-0.15, 0.09, -0.51), rgb(228, 226, 220), PLASTIC, HEAD },
	{ "e", V(0.11, 0.08, 0.05), C(0.15, 0.09, -0.51), rgb(228, 226, 220), PLASTIC, HEAD },
	{ "e", V(0.05, 0.06, 0.04), C(-0.15, 0.09, -0.53), rgb(44, 54, 60), PLASTIC, HEAD },
	{ "e", V(0.05, 0.06, 0.04), C(0.15, 0.09, -0.53), rgb(44, 54, 60), PLASTIC, HEAD },
}
M.mascara_gas = {
	{ "e", V(0.94, 1.08, 1.0), C(0, 0, 0.02), rgb(38, 40, 36), "Rubber", HEAD },
	{ "z", V(0.34, 0.34, 0.12), C(-0.21, 0.1, -0.46) * A(0, rad(14), 0), BLACK, METAL, HEAD },
	{ "z", V(0.34, 0.34, 0.12), C(0.21, 0.1, -0.46) * A(0, rad(-14), 0), BLACK, METAL, HEAD },
	{ "z", V(0.26, 0.26, 0.14), C(-0.21, 0.1, -0.47) * A(0, rad(14), 0), rgb(150, 38, 22), GLASS, HEAD },
	{ "z", V(0.26, 0.26, 0.14), C(0.21, 0.1, -0.47) * A(0, rad(-14), 0), rgb(150, 38, 22), GLASS, HEAD },
	{ "e", V(0.36, 0.34, 0.36), C(0, -0.26, -0.44), rgb(30, 32, 29), "Rubber", HEAD },
	{ "z", V(0.32, 0.32, 0.26), C(-0.25, -0.34, -0.5) * A(rad(16), rad(40), 0), rgb(66, 72, 52), METAL, HEAD },
	{ "b", V(0.98, 0.07, 0.6), C(0, 0.14, 0.24), BLACK, FABRIC, HEAD },
}
local function pouch(x: number, y: number, z: number, w: number, h: number, color: Color3, bone: string?): { any }
	return {
		{ "b", V(w, h, 0.17), C(x, y, z), color, FABRIC, bone or TORSO },
		{ "b", V(w + 0.02, h * 0.3, 0.19), C(x, y + h * 0.36, z), color, FABRIC, bone or TORSO },
	}
end
local function join(...: { any }): { any }
	local out = {}
	for _, list in ipairs({ ... }) do
		for _, p in ipairs(list) do
			table.insert(out, p)
		end
	end
	return out
end
local function vest(c: Color3, thick: number, plates: boolean): { any }
	local list: { any } = {
		{ "b", V(1.16, 1.1, 0.16 + thick), C(0, -0.05, -0.46), c, FABRIC, TORSO },
		{ "b", V(1.16, 1.1, 0.16 + thick), C(0, -0.05, 0.48), c, FABRIC, TORSO },
		{ "b", V(0.16, 0.56, 0.86), C(-0.66, -0.3, 0), c, FABRIC, TORSO },
		{ "b", V(0.16, 0.56, 0.86), C(0.66, -0.3, 0), c, FABRIC, TORSO },
		{ "b", V(0.26, 0.12, 1.02), C(-0.45, 0.62, 0), c, FABRIC, TORSO },
		{ "b", V(0.26, 0.12, 1.02), C(0.45, 0.62, 0), c, FABRIC, TORSO },
	}
	if plates then
		for i = 0, 2 do
			table.insert(
				list,
				{ "b", V(1.1, 0.05, 0.03), C(0, 0.28 - i * 0.14, -0.55 - thick / 2), BLACK, FABRIC, TORSO }
			)
		end
		table.insert(
			list,
			{ "b", V(0.34, 0.12, 0.03), C(0.38, 0.42, -0.56 - thick / 2), rgb(120, 122, 112), FABRIC, TORSO }
		)
	end
	return list
end
M.chaleco_ligero = vest(rgb(44, 48, 56), 0, false)
M.chaleco_medio = vest(rgb(78, 82, 58), 0.05, true)
M.chaleco_pesado = join(vest(rgb(48, 50, 48), 0.1, true), {
	{ "e", V(0.62, 0.5, 0.86), C(-0.92, 0.42, 0), rgb(48, 50, 48), FABRIC, TORSO },
	{ "e", V(0.62, 0.5, 0.86), C(0.92, 0.42, 0), rgb(48, 50, 48), FABRIC, TORSO },
	{ "b", V(0.86, 0.22, 0.9), C(0, 0.66, 0.06), rgb(48, 50, 48), FABRIC, TORSO },
	{ "b", V(0.62, 0.42, 0.14), C(0, -0.86, -0.46), rgb(48, 50, 48), FABRIC, TORSO },
})
local function rig(c: Color3, n: number, z: number): { any }
	local list: { any } = {
		{ "b", V(1.4, 0.12, 0.98), C(0, -0.52, 0), c, FABRIC, TORSO },
		{ "b", V(0.13, 0.98, 0.06), C(-0.42, 0.12, z + 0.1), c, FABRIC, TORSO },
		{ "b", V(0.13, 0.98, 0.06), C(0.42, 0.12, z + 0.1), c, FABRIC, TORSO },
	}
	for i = 1, n do
		list = join(list, pouch((i - (n + 1) / 2) * 0.33, -0.36, z, 0.29, 0.5, c))
	end
	return list
end
M.rig_basico = rig(rgb(66, 62, 46), 3, -0.6)
M.rig_tactico = join(rig(rgb(70, 74, 54), 4, -0.66), pouch(-0.42, 0.12, -0.62, 0.3, 0.32, rgb(70, 74, 54)), {
	{ "b", V(0.2, 0.4, 0.16), C(0.46, 0.12, -0.62), BLACK, PLASTIC, TORSO },
	{ "c", V(0.03, 0.5, 0.03), C(0.52, 0.5, -0.62), BLACK, PLASTIC, TORSO },
})
M.mochila_pequena = {
	{ "b", V(1.0, 1.15, 0.42), C(0, -0.05, 0.72), rgb(52, 58, 66), FABRIC, TORSO },
	{ "e", V(1.0, 0.5, 0.5), C(0, 0.5, 0.7), rgb(52, 58, 66), FABRIC, TORSO },
	{ "b", V(0.8, 0.5, 0.16), C(0, -0.28, 0.98), rgb(42, 47, 54), FABRIC, TORSO },
	{ "b", V(0.72, 0.03, 0.17), C(0, -0.06, 0.98), rgb(150, 150, 150), METAL, TORSO },
	{ "b", V(0.13, 1.0, 0.07), C(-0.42, 0.1, -0.47), rgb(42, 47, 54), FABRIC, TORSO },
	{ "b", V(0.13, 1.0, 0.07), C(0.42, 0.1, -0.47), rgb(42, 47, 54), FABRIC, TORSO },
}
M.mochila_tactica = {
	{ "b", V(1.24, 1.5, 0.6), C(0, 0, 0.82), rgb(80, 82, 60), FABRIC, TORSO },
	{ "e", V(1.24, 0.5, 0.68), C(0, 0.74, 0.8), rgb(80, 82, 60), FABRIC, TORSO },
	{ "b", V(1.0, 0.66, 0.2), C(0, -0.3, 1.2), rgb(70, 72, 52), FABRIC, TORSO },
	{ "b", V(0.9, 0.36, 0.16), C(0, 0.32, 1.16), rgb(70, 72, 52), FABRIC, TORSO },
	{ "b", V(0.2, 0.7, 0.4), C(-0.7, -0.3, 0.82), rgb(70, 72, 52), FABRIC, TORSO },
	{ "b", V(0.2, 0.7, 0.4), C(0.7, -0.3, 0.82), rgb(70, 72, 52), FABRIC, TORSO },
	{ "b", V(0.05, 1.3, 0.04), C(-0.36, 0.02, 1.31), BLACK, FABRIC, TORSO },
	{ "b", V(0.05, 1.3, 0.04), C(0.36, 0.02, 1.31), BLACK, FABRIC, TORSO },
	{ "x", V(1.3, 0.34, 0.34), C(0, -0.92, 0.84), rgb(94, 90, 66), FABRIC, TORSO },
	{ "b", V(0.14, 1.0, 0.07), C(-0.42, 0.1, -0.47), rgb(70, 72, 52), FABRIC, TORSO },
	{ "b", V(0.14, 1.0, 0.07), C(0.42, 0.1, -0.47), rgb(70, 72, 52), FABRIC, TORSO },
}
M.funda = {
	{ "b", V(0.9, 0.62, 0.22), C(0, 0, 0), rgb(46, 48, 50), FABRIC },
	{ "b", V(0.92, 0.05, 0.24), C(0, 0.12, 0), BRASS, METAL },
	{ "b", V(0.18, 0.14, 0.26), C(0, 0.05, 0), DARK, METAL },
}
M.funda_gamma = {
	{ "b", V(1.05, 0.78, 0.44), C(0, 0, 0), rgb(62, 70, 50), PLASTIC },
	{ "b", V(1.08, 0.08, 0.46), C(0, 0.16, 0), BLACK, METAL },
	{ "b", V(0.16, 0.24, 0.48), C(-0.34, 0.14, 0), BRASS, METAL },
	{ "b", V(0.16, 0.24, 0.48), C(0.34, 0.14, 0), BRASS, METAL },
	{ "b", V(0.34, 0.08, 0.12), C(0, 0.44, 0), BLACK, PLASTIC },
}
M.funda_omega = {
	{ "b", V(1.18, 0.84, 0.52), C(0, 0, 0), rgb(26, 28, 30), METAL },
	{ "b", V(1.22, 0.09, 0.54), C(0, 0.18, 0), rgb(206, 174, 84), METAL },
	{ "b", V(0.18, 0.28, 0.56), C(-0.38, 0.16, 0), rgb(206, 174, 84), METAL },
	{ "b", V(0.18, 0.28, 0.56), C(0.38, 0.16, 0), rgb(206, 174, 84), METAL },
	{ "b", V(0.4, 0.09, 0.14), C(0, 0.48, 0), rgb(206, 174, 84), METAL },
}
M.ghillie = {
	{ "e", V(1.98, 1.72, 1.5), C(0, 0.06, 0.06), rgb(70, 80, 48), FABRIC, TORSO },
	{ "e", V(1.72, 1.0, 1.3), C(0, 0.62, 0.06), rgb(64, 74, 44), FABRIC, TORSO },
	{ "b", V(0.3, 1.45, 0.16), C(-0.72, -0.42, -0.36) * A(rad(18), 0, rad(10)), rgb(58, 70, 38), FABRIC, TORSO },
	{ "b", V(0.3, 1.45, 0.16), C(0.72, -0.42, -0.36) * A(rad(18), 0, rad(-10)), rgb(58, 70, 38), FABRIC, TORSO },
	{ "b", V(0.34, 1.35, 0.16), C(-0.1, -0.5, 0.78) * A(rad(-20), 0, 0), rgb(54, 66, 36), FABRIC, TORSO },
	{ "b", V(0.34, 1.35, 0.16), C(0.48, -0.5, 0.72) * A(rad(-20), 0, rad(-6)), rgb(64, 76, 42), FABRIC, TORSO },
	{ "b", V(0.34, 1.3, 0.16), C(-0.52, -0.5, 0.72) * A(rad(-20), 0, rad(8)), rgb(72, 84, 46), FABRIC, TORSO },
	{ "e", V(0.66, 1.16, 0.68), C(0, 0.02, 0.02), rgb(66, 78, 44), FABRIC, "LeftUpperArm" },
	{ "e", V(0.6, 1.0, 0.62), C(0, 0, 0.02), rgb(60, 72, 40), FABRIC, "LeftLowerArm" },
	{ "b", V(0.2, 1.2, 0.14), C(-0.3, -0.05, 0.22) * A(0, 0, rad(10)), rgb(56, 68, 38), FABRIC, "LeftUpperArm" },
	{ "e", V(0.66, 1.16, 0.68), C(0, 0.02, 0.02), rgb(66, 78, 44), FABRIC, "RightUpperArm" },
	{ "e", V(0.6, 1.0, 0.62), C(0, 0, 0.02), rgb(60, 72, 40), FABRIC, "RightLowerArm" },
	{ "b", V(0.2, 1.2, 0.14), C(0.3, -0.05, 0.22) * A(0, 0, rad(-10)), rgb(56, 68, 38), FABRIC, "RightUpperArm" },
	{ "e", V(0.78, 1.26, 0.82), C(0, -0.08, 0.02), rgb(62, 72, 44), FABRIC, "LeftUpperLeg" },
	{ "e", V(0.68, 1.16, 0.72), C(0, 0, 0.02), rgb(58, 68, 42), FABRIC, "LeftLowerLeg" },
	{ "e", V(0.78, 1.26, 0.82), C(0, -0.08, 0.02), rgb(62, 72, 44), FABRIC, "RightUpperLeg" },
	{ "e", V(0.68, 1.16, 0.72), C(0, 0, 0.02), rgb(58, 68, 42), FABRIC, "RightLowerLeg" },
	{ "e", V(1.12, 1.18, 1.26), C(0, 0.14, 0.03), rgb(70, 82, 48), FABRIC, HEAD },
	{ "b", V(0.26, 0.7, 0.14), C(-0.56, -0.2, 0.1) * A(0, 0, rad(14)), rgb(58, 70, 40), FABRIC, HEAD },
	{ "b", V(0.26, 0.7, 0.14), C(0.56, -0.2, 0.1) * A(0, 0, rad(-14)), rgb(58, 70, 40), FABRIC, HEAD },
}
M.red_camuflaje = {
	{ "e", V(1.85, 0.52, 1.42), C(0, 0.68, 0.04), rgb(74, 86, 52), FABRIC, TORSO },
	{ "b", V(1.2, 0.14, 0.2), C(0, 0.98, 0.1), rgb(58, 70, 40), FABRIC, TORSO },
	{ "b", V(0.26, 1.0, 0.16), C(-0.62, 0.24, 0.68) * A(rad(-12), 0, rad(8)), rgb(66, 78, 44), FABRIC, TORSO },
	{ "b", V(0.26, 1.0, 0.16), C(0.62, 0.24, 0.68) * A(rad(-12), 0, rad(-8)), rgb(66, 78, 44), FABRIC, TORSO },
	{ "b", V(0.26, 0.9, 0.16), C(0, 0.3, 0.76) * A(rad(-14), 0, 0), rgb(76, 88, 50), FABRIC, TORSO },
	{ "b", V(0.26, 0.9, 0.14), C(-0.7, 0.15, -0.44) * A(rad(14), 0, rad(10)), rgb(64, 76, 42), FABRIC, TORSO },
	{ "b", V(0.26, 0.9, 0.14), C(0.7, 0.15, -0.44) * A(rad(14), 0, rad(-10)), rgb(64, 76, 42), FABRIC, TORSO },
	{ "e", V(1.1, 0.22, 1.2), C(0, 0.72, 0.02), rgb(74, 86, 52), FABRIC, HEAD },
	{ "b", V(0.2, 0.3, 0.06), C(-0.5, 0.82, -0.4) * A(rad(20), rad(30), rad(15)), rgb(92, 104, 56), FABRIC, TORSO },
	{ "b", V(0.2, 0.3, 0.06), C(0.42, 0.86, -0.36) * A(rad(-16), rad(50), rad(-10)), rgb(86, 98, 52), FABRIC, TORSO },
}

---------------------------------------------------------------- OBJETOS
local function cross(z: number, s: number, c: Color3): { any }
	return { { "b", V(s, s / 3, 0.02), C(0, 0, z), c, PLASTIC }, { "b", V(s / 3, s, 0.02), C(0, 0, z), c, PLASTIC } }
end
M.venda = {
	{ "z", V(0.5, 0.5, 0.3), C(0, 0, 0), WHITE, FABRIC },
	{ "z", V(0.18, 0.18, 0.32), C(0, 0, 0), rgb(150, 146, 134), FABRIC },
	{ "b", V(0.3, 0.04, 0.3), C(0.22, -0.24, 0), WHITE, FABRIC },
}
M.torniquete = {
	{ "x", V(0.12, 0.56, 0.56), C(0, 0, 0), BLACK, FABRIC },
	{ "x", V(0.13, 0.42, 0.42), C(0, 0, 0), rgb(60, 60, 60), FABRIC },
	{ "z", V(0.07, 0.07, 0.5), C(0, 0.3, 0), rgb(190, 60, 30), PLASTIC },
	{ "b", V(0.16, 0.08, 0.16), C(0, 0.25, 0), DARK, PLASTIC },
}
M.ferula = {
	{ "b", V(0.2, 0.9, 0.05), C(-0.07, 0, 0) * A(0, 0, rad(8)), rgb(196, 108, 46), PLASTIC },
	{ "b", V(0.2, 0.9, 0.05), C(0.09, 0, 0.06) * A(0, 0, rad(-8)), rgb(80, 100, 120), PLASTIC },
	{ "b", V(0.34, 0.07, 0.14), C(0, 0.2, 0.03), WHITE, FABRIC },
	{ "b", V(0.34, 0.07, 0.14), C(0, -0.2, 0.03), WHITE, FABRIC },
}
M.botiquin = join({
	{ "b", V(0.66, 0.56, 0.24), C(0, 0, 0), rgb(196, 122, 42), PLASTIC },
	{ "b", V(0.68, 0.03, 0.26), C(0, 0.1, 0), rgb(120, 72, 24), PLASTIC },
}, cross(-0.13, 0.26, WHITE))
M.botiquin_grande = join({
	{ "b", V(1.1, 0.72, 0.36), C(0, 0, 0), rgb(76, 82, 58), FABRIC },
	{ "b", V(1.12, 0.04, 0.38), C(0, 0.16, 0), BLACK, FABRIC },
	{ "b", V(0.34, 0.06, 0.1), C(0, 0.4, 0), BLACK, FABRIC },
}, { { "b", V(0.38, 0.38, 0.02), C(0, -0.06, -0.185), WHITE, PLASTIC } }, {
	{ "b", V(0.28, 0.09, 0.03), C(0, -0.06, -0.19), RED, PLASTIC },
	{ "b", V(0.09, 0.28, 0.03), C(0, -0.06, -0.19), RED, PLASTIC },
})
M.cirugia = {
	{ "b", V(1.1, 0.6, 0.14), C(0, 0, 0), rgb(58, 88, 92), FABRIC },
	{ "b", V(0.05, 0.46, 0.05), C(-0.34, 0, -0.09), GREY, METAL },
	{ "b", V(0.05, 0.46, 0.05), C(-0.17, 0, -0.09) * A(0, 0, rad(7)), rgb(190, 194, 196), METAL },
	{ "b", V(0.04, 0.42, 0.05), C(0, 0, -0.09), rgb(190, 194, 196), METAL },
	{ "b", V(0.04, 0.42, 0.05), C(0.12, 0, -0.09) * A(0, 0, rad(-12)), rgb(190, 194, 196), METAL },
	{ "b", V(0.2, 0.3, 0.05), C(0.36, 0, -0.09), WHITE, PLASTIC },
}
M.analgesico = {
	{ "c", V(0.34, 0.5, 0.34), C(0, -0.05, 0), rgb(206, 122, 40), PLASTIC },
	{ "c", V(0.36, 0.26, 0.36), C(0, -0.06, 0), WHITE, PLASTIC },
	{ "c", V(0.38, 0.12, 0.38), C(0, 0.25, 0), WHITE, PLASTIC },
}
M.agua = {
	{ "c", V(0.3, 0.62, 0.3), C(0, -0.06, 0), rgb(110, 168, 200), GLASS },
	{ "c", V(0.31, 0.2, 0.31), C(0, -0.04, 0), rgb(40, 84, 150), PLASTIC },
	{ "c", V(0.14, 0.12, 0.14), C(0, 0.3, 0), rgb(40, 84, 150), PLASTIC },
}
M.conserva = {
	{ "c", V(0.46, 0.34, 0.46), C(0, 0, 0), rgb(150, 40, 32), METAL },
	{ "c", V(0.48, 0.04, 0.48), C(0, 0.18, 0), rgb(180, 182, 182), METAL },
	{ "c", V(0.48, 0.04, 0.48), C(0, -0.18, 0), rgb(180, 182, 182), METAL },
	{ "c", V(0.47, 0.12, 0.47), C(0, 0, 0), rgb(224, 206, 150), PLASTIC },
}
M.galletas = {
	{ "b", V(0.56, 0.4, 0.16), C(0, 0, 0), rgb(116, 104, 74), "Cardboard" },
	{ "b", V(0.4, 0.14, 0.17), C(0, 0.04, 0), BLACK, PLASTIC },
}
M.tornillos = {
	{ "b", V(0.5, 0.3, 0.36), C(0, -0.08, 0), rgb(130, 98, 62), "Cardboard" },
	{ "z", V(0.07, 0.07, 0.36), C(-0.1, 0.12, 0) * A(rad(20), rad(30), 0), GREY, METAL },
	{ "z", V(0.07, 0.07, 0.36), C(0.1, 0.13, 0) * A(rad(-14), rad(-40), 0), GREY, METAL },
	{ "z", V(0.13, 0.13, 0.05), C(-0.02, 0.2, -0.14) * A(rad(20), rad(30), 0), STEEL, METAL },
}
M.cinta = {
	{ "z", V(0.56, 0.56, 0.22), C(0, 0, 0), rgb(52, 92, 140), PLASTIC },
	{ "z", V(0.34, 0.34, 0.24), C(0, 0, 0), rgb(176, 150, 110), "Cardboard" },
	{ "z", V(0.28, 0.28, 0.25), C(0, 0, 0), BLACK, PLASTIC },
}
M.bateria = {
	{ "b", V(0.96, 0.66, 0.56), C(0, -0.06, 0), rgb(30, 34, 44), PLASTIC },
	{ "b", V(0.98, 0.12, 0.58), C(0, 0.22, 0), rgb(168, 44, 34), PLASTIC },
	{ "c", V(0.13, 0.16, 0.13), C(-0.32, 0.34, 0), rgb(170, 172, 174), METAL },
	{ "c", V(0.13, 0.16, 0.13), C(0.32, 0.34, 0), rgb(170, 172, 174), METAL },
	{ "b", V(0.6, 0.26, 0.02), C(0, -0.08, -0.29), rgb(206, 176, 50), PLASTIC },
}
M.herramientas = {
	{ "b", V(1.1, 0.42, 0.42), C(0, -0.1, 0), rgb(168, 44, 34), METAL },
	{ "b", V(1.12, 0.06, 0.44), C(0, 0.1, 0), rgb(110, 28, 22), METAL },
	{ "b", V(0.5, 0.06, 0.08), C(0, 0.28, 0), BLACK, METAL },
	{ "b", V(0.06, 0.16, 0.08), C(-0.24, 0.2, 0), BLACK, METAL },
	{ "b", V(0.06, 0.16, 0.08), C(0.24, 0.2, 0), BLACK, METAL },
}
M.disco = {
	{ "b", V(0.46, 0.62, 0.12), C(0, 0, 0), rgb(150, 154, 158), METAL },
	{ "z", V(0.36, 0.36, 0.13), C(0, 0.08, 0), rgb(196, 200, 204), METAL },
	{ "z", V(0.12, 0.12, 0.14), C(0, 0.08, 0), STEEL, METAL },
	{ "b", V(0.4, 0.1, 0.13), C(0, -0.24, 0), rgb(40, 96, 60), PLASTIC },
}
M.reloj = {
	{ "z", V(0.44, 0.44, 0.1), C(0, 0, 0), rgb(212, 168, 62), METAL },
	{ "z", V(0.34, 0.34, 0.11), C(0, 0, 0), WHITE, PLASTIC },
	{ "b", V(0.2, 0.26, 0.05), C(0, 0.32, 0), rgb(212, 168, 62), METAL },
	{ "b", V(0.2, 0.26, 0.05), C(0, -0.32, 0), rgb(212, 168, 62), METAL },
	{ "b", V(0.02, 0.14, 0.12), C(0, 0.05, 0), BLACK, PLASTIC },
	{ "b", V(0.1, 0.02, 0.12), C(0.04, 0, 0), BLACK, PLASTIC },
}
M.expediente = {
	{ "b", V(0.6, 0.86, 0.1), C(0, 0, 0), rgb(168, 140, 92), "Cardboard" },
	{ "b", V(0.54, 0.8, 0.12), C(0.03, 0.02, 0), WHITE, PLASTIC },
	{ "b", V(0.6, 0.86, 0.04), C(0, 0, -0.06), rgb(180, 150, 100), "Cardboard" },
	{ "b", V(0.4, 0.1, 0.05), C(0, 0.18, -0.065), RED, PLASTIC },
}
M.radio = {
	{ "b", V(0.96, 0.7, 0.36), C(0, -0.08, 0), OLIVE, METAL },
	{ "z", V(0.2, 0.2, 0.06), C(-0.26, 0.06, -0.2), BLACK, PLASTIC },
	{ "z", V(0.2, 0.2, 0.06), C(0, 0.06, -0.2), BLACK, PLASTIC },
	{ "b", V(0.26, 0.2, 0.03), C(0.3, 0.06, -0.19), rgb(120, 170, 110), NEON },
	{ "b", V(0.8, 0.22, 0.03), C(0, -0.24, -0.19), DARK, METAL },
	{ "c", V(0.03, 0.8, 0.03), C(0.4, 0.6, 0.1), BLACK, METAL },
}

---------------------------------------------------------------- CUERPOS DE LOS ENEMIGOS
-- Extremidades: a = largo. Cada hueso tiene su eje en Y y el centro en (0,0,0).
local function body(o: any): { any }
	local top, top2, legs, boots, skin, gloves = o.top, o.top2 or o.top, o.legs, o.boots, o.skin, o.gloves or o.skin
	local list: { any } = {
		-- Tronco
		{ "e", V(1.5, 1.2, 0.92), C(0, 0.18, 0), top, FABRIC, TORSO },
		{ "e", V(1.32, 1.5, 0.84), C(0, -0.16, 0), top, FABRIC, TORSO },
		{ "e", V(1.3, 0.46, 0.7), C(0, 0.5, 0.02), top2, FABRIC, TORSO },
		{ "c", V(0.46, 0.4, 0.46), C(0, 0.74, 0), skin, PLASTIC, TORSO },
		{ "e", V(1.26, 0.78, 0.84), C(0, 0.02, 0), top, FABRIC, "LowerTorso" },
		{ "e", V(1.32, 0.26, 0.92), C(0, -0.04, 0), rgb(34, 28, 22), LEATHER, "LowerTorso" },
		{ "b", V(0.17, 0.13, 0.05), C(0, -0.04, -0.45), rgb(150, 146, 136), METAL, "LowerTorso" },
		{ "e", V(1.18, 0.6, 0.84), C(0, -0.2, 0), legs, FABRIC, "LowerTorso" },
		-- Cabeza
		{ "e", V(0.84, 1.0, 0.92), C(0, 0.02, 0), skin, PLASTIC, HEAD },
	}
	local function add(...: { any })
		for _, p in ipairs({ ... }) do
			table.insert(list, p)
		end
	end
	if not o.covered then
		add(
			{ "e", V(0.6, 0.42, 0.56), C(0, -0.3, -0.1), skin, PLASTIC, HEAD },
			{ "w", V(0.12, 0.2, 0.13), C(0, -0.03, -0.49), skin, PLASTIC, HEAD }
		)
		for _, s in ipairs({ -1, 1 }) do
			add(
				{ "e", V(0.1, 0.22, 0.16), C(s * 0.42, 0, 0.03), skin, PLASTIC, HEAD },
				{ "e", V(0.12, 0.07, 0.05), C(s * 0.16, 0.08, -0.435), rgb(226, 224, 218), PLASTIC, HEAD },
				{ "e", V(0.055, 0.06, 0.03), C(s * 0.16, 0.08, -0.458), rgb(48, 56, 60), PLASTIC, HEAD },
				{
					"b",
					V(0.19, 0.045, 0.05),
					C(s * 0.16, 0.17, -0.45) * A(0, 0, rad(s * -7)),
					rgb(52, 38, 28),
					FABRIC,
					HEAD,
				}
			)
		end
		add({ "b", V(0.24, 0.035, 0.05), C(0, -0.27, -0.4), rgb(128, 76, 66), PLASTIC, HEAD })
		if o.beard then
			add({ "e", V(0.66, 0.44, 0.62), C(0, -0.33, -0.11), o.beard, FABRIC, HEAD })
		end
	end
	for _, side in ipairs({ "Left", "Right" }) do
		local s = if side == "Left" then -1 else 1
		add(
			{ "e", V(0.56, 0.58, 0.58), C(s * -0.02, 0.36, 0), top2, FABRIC, side .. "UpperArm" },
			{ "e", V(0.45, 1.24, 0.47), C(0, -0.02, 0), top2, FABRIC, side .. "UpperArm" },
			{ "e", V(0.4, 1.2, 0.42), C(0, 0.02, 0), top2, FABRIC, side .. "LowerArm" },
			{ "c", V(0.36, 0.12, 0.36), C(0, -0.4, 0), top, FABRIC, side .. "LowerArm" },
			{ "e", V(0.27, 0.36, 0.34), C(0, 0, 0), gloves, LEATHER, side .. "Hand" },
			{ "b", V(0.22, 0.2, 0.26), C(0, -0.14, -0.04), gloves, LEATHER, side .. "Hand" },
			{ "e", V(0.12, 0.24, 0.12), C(s * -0.14, -0.02, -0.12), gloves, LEATHER, side .. "Hand" },
			{ "e", V(0.62, 1.5, 0.68), C(0, 0.02, 0), legs, FABRIC, side .. "UpperLeg" },
			{ "e", V(0.5, 1.42, 0.54), C(0, 0.04, 0.02), legs, FABRIC, side .. "LowerLeg" },
			{
				"c",
				V(0.46, 0.5, 0.46),
				C(0, -0.34, 0.01),
				if o.sneakers then legs else boots,
				if o.sneakers then FABRIC else LEATHER,
				side .. "LowerLeg",
			},
			{ "e", V(0.46, 0.4, 0.92), C(0, 0.02, -0.16), boots, LEATHER, side .. "Foot" },
			{
				"e",
				V(0.45, 0.16, 0.96),
				C(0, -0.08, -0.16),
				if o.sneakers then WHITE else BLACK,
				"Rubber",
				side .. "Foot",
			}
		)
		if o.stripe then
			for i = -1, 1 do
				add(
					{ "b", V(0.03, 0.8, 0.035), C(s * 0.315, 0, i * 0.07), o.stripe, FABRIC, side .. "UpperLeg" },
					{ "b", V(0.03, 0.8, 0.035), C(s * 0.25, 0.1, i * 0.07), o.stripe, FABRIC, side .. "LowerLeg" },
					{ "b", V(0.03, 0.66, 0.03), C(s * 0.24, 0, i * 0.06), o.stripe, FABRIC, side .. "UpperArm" }
				)
			end
		end
		if o.pads then
			add(
				{ "e", V(0.46, 0.42, 0.24), C(0, 0.5, -0.26), BLACK, PLASTIC, side .. "LowerLeg" },
				{ "c", V(0.55, 0.08, 0.58), C(0, 0.42, 0), BLACK, FABRIC, side .. "LowerLeg" },
				{ "e", V(0.34, 0.34, 0.2), C(0, 0.42, 0.18), BLACK, PLASTIC, side .. "LowerArm" }
			)
			for _, p in ipairs(pouch(s * 0.34, 0.12, 0, 0.17, 0.44, legs, side .. "UpperLeg")) do
				add(p)
			end
		end
		if o.camo then
			for i, c in ipairs(o.camo) do
				local a = i * 1.9 + s
				add({
					"e",
					V(0.3, 0.26, 0.3),
					C(math.sin(a) * 0.18, 0.34 - i * 0.2, math.cos(a) * 0.2),
					c,
					FABRIC,
					side .. "UpperLeg",
				}, {
					"e",
					V(0.24, 0.24, 0.24),
					C(math.sin(a + 1) * 0.14, 0.3 - i * 0.16, math.cos(a + 1) * 0.16),
					c,
					FABRIC,
					side .. "LowerLeg",
				}, {
					"e",
					V(0.22, 0.22, 0.24),
					C(math.sin(a + 2) * 0.13, 0.3 - i * 0.17, math.cos(a + 2) * 0.14),
					c,
					FABRIC,
					side .. "UpperArm",
				}, {
					"e",
					V(0.2, 0.2, 0.22),
					C(math.sin(a) * 0.11, 0.3 - i * 0.16, math.cos(a) * 0.12),
					c,
					FABRIC,
					side .. "LowerArm",
				})
			end
		end
		if o.coat then
			-- Faldón de gabardina, abierto por delante
			add(
				{ "e", V(0.74, 2.3, 0.96), C(s * 0.06, -0.3, 0.1), o.coat, LEATHER, side .. "UpperLeg" },
				{ "e", V(0.12, 0.5, 0.52), C(s * 0.2, 0.34, 0), o.coat, LEATHER, side .. "UpperArm" }
			)
		end
	end
	if o.hood then
		add(
			{ "e", V(1.02, 0.6, 0.62), C(0, 0.68, 0.34), top, FABRIC, TORSO },
			{ "b", V(0.04, 0.34, 0.03), C(-0.12, 0.34, -0.48), WHITE, FABRIC, TORSO },
			{ "b", V(0.04, 0.28, 0.03), C(0.12, 0.37, -0.48), WHITE, FABRIC, TORSO },
			{ "b", V(0.7, 0.3, 0.08), C(0, -0.36, -0.42), top2, FABRIC, TORSO }
		)
	end
	if o.zip then
		add(
			{ "b", V(0.05, 1.0, 0.04), C(0, 0, -0.475), rgb(150, 150, 148), METAL, TORSO },
			{ "b", V(0.62, 0.2, 0.62), C(0, 0.7, 0), top, FABRIC, TORSO }
		)
	end
	if o.beanie then
		add(
			{ "e", V(0.94, 0.78, 1.02), C(0, 0.24, 0.02), o.beanie, FABRIC, HEAD },
			{ "c", V(0.94, 0.17, 1.0), C(0, 0.2, 0.01), o.beanie, FABRIC, HEAD }
		)
	end
	if o.cap then
		add(
			{ "e", V(0.94, 0.7, 1.02), C(0, 0.26, 0.02), o.cap, FABRIC, HEAD },
			{ "b", V(0.62, 0.05, 0.42), C(0, 0.26, -0.62) * A(rad(-8), 0, 0), o.cap, FABRIC, HEAD }
		)
	end
	if o.coat then
		add(
			{ "b", V(0.3, 1.0, 0.1), C(-0.3, 0.02, -0.46) * A(0, 0, rad(-6)), o.coat, LEATHER, TORSO },
			{ "b", V(0.3, 1.0, 0.1), C(0.3, 0.02, -0.46) * A(0, 0, rad(6)), o.coat, LEATHER, TORSO },
			{ "e", V(1.08, 0.5, 0.86), C(0, 0.66, 0.08), o.coat, LEATHER, TORSO }
		)
	end
	return list
end
local SKIN = { rgb(204, 164, 138), rgb(188, 146, 118), rgb(214, 178, 154) }
Models.Outfits = {
	saqueador = {
		{
			top = rgb(32, 40, 58),
			legs = rgb(30, 36, 50),
			boots = rgb(200, 198, 190),
			skin = SKIN[1],
			stripe = WHITE,
			sneakers = true,
			zip = true,
			beanie = rgb(28, 28, 30),
		},
		{
			top = rgb(88, 88, 86),
			legs = rgb(54, 66, 88),
			boots = rgb(66, 52, 38),
			skin = SKIN[3],
			hood = true,
			cap = rgb(40, 44, 38),
			beard = rgb(72, 52, 38),
		},
		{
			top = rgb(82, 76, 54),
			top2 = rgb(74, 70, 50),
			legs = rgb(58, 56, 46),
			boots = rgb(40, 34, 28),
			skin = SKIN[2],
			zip = true,
			beanie = rgb(70, 40, 34),
			beard = rgb(40, 32, 28),
		},
		{
			top = rgb(96, 40, 36),
			legs = rgb(44, 44, 46),
			boots = rgb(40, 34, 28),
			skin = SKIN[1],
			hood = true,
			covered = true,
		},
	},
	soldado = {
		{
			top = rgb(88, 90, 66),
			legs = rgb(84, 86, 64),
			boots = rgb(92, 76, 54),
			skin = SKIN[2],
			gloves = rgb(40, 42, 38),
			pads = true,
			covered = true,
			camo = { rgb(62, 66, 44), rgb(112, 98, 70), rgb(48, 46, 36) },
		},
		{
			top = rgb(62, 66, 68),
			legs = rgb(56, 60, 62),
			boots = rgb(34, 34, 34),
			skin = SKIN[1],
			gloves = rgb(26, 26, 27),
			pads = true,
			covered = true,
			camo = { rgb(44, 47, 50), rgb(84, 88, 90), rgb(34, 36, 38) },
		},
	},
	jefe = {
		{
			top = rgb(40, 38, 36),
			legs = rgb(44, 46, 40),
			boots = rgb(26, 24, 22),
			skin = SKIN[3],
			gloves = rgb(24, 22, 20),
			covered = true,
			coat = rgb(58, 42, 32),
		},
	},
}
Models.body = body

---------------------------------------------------------------- CONSTRUCCIÓN
local MATERIAL: { [string]: Enum.Material } = {
	Fabric = Enum.Material.Fabric,
	Metal = Enum.Material.Metal,
	SmoothPlastic = Enum.Material.SmoothPlastic,
	Wood = Enum.Material.Wood,
	Leather = Enum.Material.Leather,
	Neon = Enum.Material.Neon,
	Glass = Enum.Material.Glass,
	Rubber = Enum.Material.Rubber,
	Cardboard = Enum.Material.Cardboard,
}
local UPRIGHT = A(0, 0, rad(90)) -- el cilindro de Roblox está tumbado en X
local ALONGZ = A(0, rad(90), 0)

function Models.part(p: any, parent: Instance): Part
	local shape, size: Vector3, turn = p[1], p[2], CFrame.new()
	local part = Instance.new("Part")
	if shape == "w" then
		part.Shape = Enum.PartType.Wedge
	elseif shape ~= "b" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = if shape == "e" then Enum.MeshType.Sphere else Enum.MeshType.Cylinder
		mesh.Parent = part
		if shape == "c" then
			size, turn = V(size.Y, size.X, size.Z), UPRIGHT
		elseif shape == "z" then
			size, turn = V(size.Z, size.Y, size.X), ALONGZ
		end
	end
	part.Name = "Pieza"
	part.Size = size
	part.CFrame = (p[3] :: CFrame) * turn
	part.Color = p[4]
	part.Material = MATERIAL[p[5]]
	if p[5] == "Glass" then
		part.Reflectance = 0.15
		part.Transparency = 0.1
	end
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = shape == "e" and size.X * size.Y * size.Z > 0.2
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Pega las piezas a una base (o a los huesos de un personaje si bones existe).
function Models.attach(
	pieces: { any },
	parent: Instance,
	base: BasePart?,
	offset: CFrame?,
	bones: { [string]: BasePart }?
)
	for _, p in ipairs(pieces) do
		local to = if bones and p[6] then bones[p[6]] else base
		if to then
			local part = Models.part(p, parent)
			local place = (offset or CFrame.new()) * part.CFrame
			part.CFrame = to.CFrame * place
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = to, part, place
			w.Parent = part
		end
	end
end

local weaponModelsFolder = script.Parent:FindFirstChild("WeaponModels")

function Models.weaponTemplate(id: string): Model?
	if not weaponModelsFolder then
		weaponModelsFolder = script.Parent:FindFirstChild("WeaponModels")
	end
	local t = weaponModelsFolder and weaponModelsFolder:FindFirstChild(id)
	return if t and t:IsA("Model") then t else nil
end

function Models.partsWeapon(id: string, parent: Instance): { BasePart }?
	local tmpl = Models.weaponTemplate(id)
	if not tmpl then
		return nil
	end
	local out = {}
	for _, orig in ipairs(tmpl:GetChildren()) do
		if orig:IsA("BasePart") then
			local p = orig:Clone()
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
			p.Parent = parent
			table.insert(out, p)
		end
	end
	return if #out > 0 then out else nil
end

function Models.attachWeapon(id: string, parent: Instance, base: BasePart, offset: CFrame?): boolean
	local tmpl = Models.weaponTemplate(id)
	if not tmpl then
		return false
	end
	local off = offset or CFrame.new()
	for _, orig in ipairs(tmpl:GetChildren()) do
		if orig:IsA("BasePart") then
			local part = orig:Clone()
			part.Anchored = false
			part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
			part.Massless = true
			local place = off * orig.CFrame
			part.CFrame = base.CFrame * place
			part.Parent = parent
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = base, part, place
			w.Parent = part
		end
	end
	return true
end

return Models
