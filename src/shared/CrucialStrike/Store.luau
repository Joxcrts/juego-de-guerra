-- STORE: configuración de Game Passes y Developer Products (Tienda Robux de Golpe Crucial).
-- Pega aquí los IDs reales cuando los crees en Creator Hub (o pídele al asistente que los cree vía Open Cloud).
local Store = {}

-- En Roblox Studio permite probar compras gratis cuando el ID es 0; en servidores publicados siempre usa MarketplaceService real.
Store.AllowStudioTest = true

Store.Passes = {
	{
		id = "gamma_case",
		passId = 0, -- Reemplazar por ID real de Game Pass
		title = "CONTENEDOR SEGURO GAMMA (3×3)",
		subtitle = "Amplía tu contenedor seguro de 4 a 9 casillas. Todo lo que guardes aquí se conserva aunque mueras.",
		priceRobux = 299,
		badge = "POPULAR",
		iconItem = "funda_gamma",
		secureId = "funda_gamma",
	},
	{
		id = "omega_case",
		passId = 0, -- Reemplazar por ID real de Game Pass
		title = "CONTENEDOR SEGURO OMEGA (4×3)",
		subtitle = "Máxima capacidad segura: 12 casillas para asegurar botiquines de combate, expedientes y munición perforante.",
		priceRobux = 599,
		badge = "ÉLITE",
		iconItem = "funda_omega",
		secureId = "funda_omega",
	},
	{
		id = "vip_stash",
		passId = 0, -- Reemplazar por ID real de Game Pass
		title = "ALIJO EXPANDIDO VIP (10×50)",
		subtitle = "Aumenta el tamaño de tu alijo de 300 a 500 casillas (10×50) y desbloquea la insignia VIP en el Hub.",
		priceRobux = 399,
		badge = "VIP",
		iconItem = "mochila_tactica",
		stashHeight = 50,
	},
} :: { any }

Store.Products = {
	{
		id = "rublos_50k",
		productId = 0, -- Reemplazar por ID real de Developer Product
		title = "BOLSA DE RUBLOS",
		subtitle = "+50.000 ₽ directos a tu cartera para equiparte al instante con Vólkov.",
		rublos = 50000,
		priceRobux = 75,
		badge = "INICIO",
		iconItem = "reloj",
	},
	{
		id = "rublos_250k",
		productId = 0, -- Reemplazar por ID real de Developer Product
		title = "MALETÍN DE RUBLOS",
		subtitle = "+250.000 ₽ para comprar fusiles KV-7, portaplacas Taiga y munición perforante.",
		rublos = 250000,
		priceRobux = 299,
		badge = "MÁS VENDIDO",
		iconItem = "expediente",
	},
	{
		id = "rublos_1m",
		productId = 0, -- Reemplazar por ID real de Developer Product
		title = "CAJA FUERTE DE RUBLOS",
		subtitle = "+1.000.000 ₽ para dominar el mercado del Polígono Norte sin límites.",
		rublos = 1000000,
		priceRobux = 899,
		badge = "MEJOR VALOR",
		iconItem = "radio",
	},
} :: { any }

Store.PassById = {} :: { [string]: any }
Store.PassByAsset = {} :: { [number]: any }
for _, p in ipairs(Store.Passes) do
	Store.PassById[p.id] = p
	if p.passId and p.passId > 0 then
		Store.PassByAsset[p.passId] = p
	end
end

Store.ProductById = {} :: { [string]: any }
Store.ProductByAsset = {} :: { [number]: any }
for _, pr in ipairs(Store.Products) do
	Store.ProductById[pr.id] = pr
	if pr.productId and pr.productId > 0 then
		Store.ProductByAsset[pr.productId] = pr
	end
end

return Store
