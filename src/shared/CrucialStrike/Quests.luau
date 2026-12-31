-- QUESTS: catálogo del comerciante Vólkov y misiones del Polígono Norte.
local Quests = {}

Quests.TraderName = "VÓLKOV — COMERCIANTE DEL FRENTE"
Quests.SellRate = 0.65
Quests.StartMoney = 50000

-- Catálogo de compra: { id, cat, price, count? }
Quests.Shop = {
	-- Armas (se entregan con cargador lleno)
	{ id = "pm9", cat = "Armas", price = 9500 },
	{ id = "sp9", cat = "Armas", price = 29000 },
	{ id = "sg12", cat = "Armas", price = 34000 },
	{ id = "kv7", cat = "Armas", price = 46000 },
	{ id = "svd", cat = "Armas", price = 78000 },
	-- Cargadores y Munición
	{ id = "mag_pm9", cat = "Munición", price = 1100 },
	{ id = "mag_sp9", cat = "Munición", price = 2200 },
	{ id = "mag_kv7", cat = "Munición", price = 2800 },
	{ id = "mag_sg12", cat = "Munición", price = 2100 },
	{ id = "mag_svd", cat = "Munición", price = 3600 },
	{ id = "a9_fmj", cat = "Munición", price = 2400, count = 50 },
	{ id = "a9_ap", cat = "Munición", price = 5200, count = 30 },
	{ id = "a762_ps", cat = "Munición", price = 6800, count = 60 },
	{ id = "a762_hp", cat = "Munición", price = 5600, count = 60 },
	{ id = "a762_bp", cat = "Munición", price = 9500, count = 30 },
	{ id = "a12g_buck", cat = "Munición", price = 3800, count = 24 },
	{ id = "a12g_slug", cat = "Munición", price = 6400, count = 20 },
	{ id = "a762r_lps", cat = "Munición", price = 8200, count = 40 },
	{ id = "a762r_sn", cat = "Munición", price = 11500, count = 20 },
	-- Protección y Carga
	{ id = "casco_acero", cat = "Equipo", price = 7800 },
	{ id = "casco_tactico", cat = "Equipo", price = 32000 },
	{ id = "casco_pesado", cat = "Equipo", price = 64000 },
	{ id = "chaleco_ligero", cat = "Equipo", price = 16000 },
	{ id = "chaleco_medio", cat = "Equipo", price = 49000 },
	{ id = "chaleco_pesado", cat = "Equipo", price = 118000 },
	{ id = "rig_basico", cat = "Equipo", price = 8200 },
	{ id = "rig_tactico", cat = "Equipo", price = 28000 },
	{ id = "mochila_pequena", cat = "Equipo", price = 11000 },
	{ id = "mochila_tactica", cat = "Equipo", price = 42000 },
	{ id = "auriculares", cat = "Equipo", price = 17500 },
	{ id = "pasamontanas", cat = "Equipo", price = 1200 },
	{ id = "casco_oliva", cat = "Equipo", price = 25000 },
	{ id = "red_camuflaje", cat = "Equipo", price = 14500 },
	{ id = "ghillie", cat = "Equipo", price = 56000 },
	-- Medicina y Provisiones
	{ id = "venda", cat = "Medicina", price = 1200 },
	{ id = "torniquete", cat = "Medicina", price = 2300 },
	{ id = "ferula", cat = "Medicina", price = 2000 },
	{ id = "botiquin", cat = "Medicina", price = 5400 },
	{ id = "botiquin_grande", cat = "Medicina", price = 19500 },
	{ id = "cirugia", cat = "Medicina", price = 17500 },
	{ id = "analgesico", cat = "Medicina", price = 3400 },
	{ id = "agua", cat = "Medicina", price = 2600 },
	{ id = "conserva", cat = "Medicina", price = 2200 },
	{ id = "galletas", cat = "Medicina", price = 1200 },
} :: { { id: string, cat: string, price: number, count: number? } }

Quests.ShopById = {} :: { [string]: any }
for _, entry in ipairs(Quests.Shop) do
	Quests.ShopById[entry.id] = entry
end

-- Misiones del frente. kind: "extract" | "kill" | "deliver"
Quests.List = {
	{
		id = "primer_paso",
		title = "Bautismo de Fuego",
		desc = "Sobrevive a la zona de guerra y logra extraer con vida de Polígono Norte.",
		kind = "extract",
		goal = 1,
		rewardMoney = 25000,
		rewardItems = { { id = "botiquin_grande", count = 1 } },
	},
	{
		id = "limpieza_saq",
		title = "Limpieza del Sector",
		desc = "Elimina 4 Saqueadores que merodean las ruinas y la aldea.",
		kind = "kill",
		target = "saqueador",
		goal = 4,
		rewardMoney = 35000,
		rewardItems = { { id = "mag_kv7", count = 1 }, { id = "a762_ps", count = 60 } },
	},
	{
		id = "suministros_med",
		title = "Suministros de Campaña",
		desc = "Entrega 2 Botiquines desde tu Alijo para el puesto médico de Vólkov.",
		kind = "deliver",
		itemId = "botiquin",
		goal = 2,
		rewardMoney = 32000,
		rewardItems = { { id = "mochila_tactica", count = 1 } },
	},
	{
		id = "chatarra_guerra",
		title = "Piezas de Reparación",
		desc = "Entrega 3 cajas de Tornillos desde tu Alijo para reparar los generadores.",
		kind = "deliver",
		itemId = "tornillos",
		goal = 3,
		rewardMoney = 28000,
		rewardItems = { { id = "sp9", count = 1 }, { id = "mag_sp9", count = 1 } },
	},
	{
		id = "inteligencia",
		title = "Inteligencia Clasificada",
		desc = "Recupera y entrega 1 Expediente desde tu Alijo (oficinas, clínica o búnker).",
		kind = "deliver",
		itemId = "expediente",
		goal = 1,
		rewardMoney = 60000,
		rewardItems = { { id = "casco_tactico", count = 1 } },
	},
	{
		id = "fuerza_hostil",
		title = "Contratistas Hostiles",
		desc = "Abate 3 Contratistas armados en la Base Militar o el Complejo Industrial.",
		kind = "kill",
		target = "soldado",
		goal = 3,
		rewardMoney = 65000,
		rewardItems = { { id = "a762_bp", count = 60 }, { id = "chaleco_medio", count = 1 } },
	},
	{
		id = "caida_baron",
		title = "La Caída del Barón",
		desc = "Neutraliza al comandante enemigo El Barón en el Polígono Norte.",
		kind = "kill",
		target = "jefe",
		goal = 1,
		rewardMoney = 140000,
		rewardItems = { { id = "chaleco_pesado", count = 1 }, { id = "casco_pesado", count = 1 } },
	},
	{
		id = "veterano",
		title = "Veterano del Polígono",
		desc = "Completa 3 extracciones exitosas en el Polígono Norte.",
		kind = "extract",
		goal = 3,
		rewardMoney = 90000,
		rewardItems = { { id = "kv7", count = 1 }, { id = "cirugia", count = 1 } },
	},
} :: { any }

Quests.ById = {} :: { [string]: any }
for _, q in ipairs(Quests.List) do
	Quests.ById[q.id] = q
end

return Quests
