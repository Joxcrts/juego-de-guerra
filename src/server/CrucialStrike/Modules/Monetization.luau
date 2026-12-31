-- MONETIZATION: MarketplaceService (Game Passes VIP + Developer Products de Rublos con ProcessReceipt seguro).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("CrucialStrike")
local Config = require(Shared.Config)
local Grid = require(Shared.Grid)
local Store = require(Shared.Store)
local Core = require(script.Parent.Core)

local Monetization = {}

local SECURE_RANK = { funda = 1, funda_gamma = 2, funda_omega = 3 }

-- Mejora el contenedor seguro transfiriendo TODOS los objetos existentes sin perder nada.
local function upgradeSecureCase(s: any, targetId: string)
	local cur = s.me.slots.secure
	local curRank = if cur then (SECURE_RANK[cur.id] or 0) else 0
	local targetRank = SECURE_RANK[targetId] or 1
	if cur and curRank >= targetRank then
		return
	end
	local fresh = Grid.item(targetId)
	if cur and cur.grids and cur.grids[1] and fresh.grids and fresh.grids[1] then
		local dst = fresh.grids[1]
		for _, item in pairs(cur.grids[1].items) do
			Grid.add(dst, item)
		end
	end
	s.me.slots.secure = fresh
end

-- Aplica todas las ventajas de los Game Passes poseídos por el jugador (alijo 10x50 y contenedor 3x3 / 4x3).
function Monetization.applyPerks(s: any)
	s.passes = s.passes or {}
	local wantHeight = Config.Stash.h
	if s.passes.vip_stash then
		wantHeight = math.max(wantHeight, 50)
	end
	if s.stash and s.stash.h < wantHeight then
		s.stash.h = wantHeight
	end
	if s.passes.omega_case then
		upgradeSecureCase(s, "funda_omega")
	elseif s.passes.gamma_case then
		upgradeSecureCase(s, "funda_gamma")
	end
end

-- Verifica Game Passes reales en Roblox al conectar el jugador.
function Monetization.checkPlayer(player: Player)
	local s = Core.sessions[player]
	if not s then
		return
	end
	s.passes = s.passes or {}
	local changed = false
	for _, p in ipairs(Store.Passes) do
		if p.passId and p.passId > 0 and not s.passes[p.id] then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, p.passId)
			end)
			if ok and owns then
				s.passes[p.id] = true
				changed = true
			end
		end
	end
	Monetization.applyPerks(s)
	if changed then
		s.dirty = true
		Core.sendInv(player)
		Core.sendProfile(player)
	end
end

-- Procesa una compra desde la pestaña Tienda Robux del cliente.
function Monetization.prompt(player: Player, offerId: any)
	local s = Core.sessions[player]
	if not s or type(offerId) ~= "string" then
		return
	end

	-- 1) ¿Es un Game Pass?
	local pass = Store.PassById[offerId]
	if pass then
		if s.passes and s.passes[pass.id] then
			Core.notice(player, "Ya tienes desbloqueado: " .. pass.title)
			return
		end
		if pass.passId and pass.passId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, pass.passId)
		elseif RunService:IsStudio() and Store.AllowStudioTest then
			s.passes = s.passes or {}
			s.passes[pass.id] = true
			Monetization.applyPerks(s)
			s.dirty = true
			Core.sendInv(player)
			Core.sendProfile(player)
			Core.notice(player, "[PRUEBA STUDIO] Activado: " .. pass.title)
		else
			Core.notice(player, "Pase pendiente de configurar su ID en ReplicatedStorage > CrucialStrike > Store")
		end
		return
	end

	-- 2) ¿Es un Developer Product (Paquete de Rublos)?
	local prod = Store.ProductById[offerId]
	if prod then
		if prod.productId and prod.productId > 0 then
			MarketplaceService:PromptProductPurchase(player, prod.productId)
		elseif RunService:IsStudio() and Store.AllowStudioTest then
			s.money = (s.money or 0) + prod.rublos
			s.dirty = true
			Core.sendProfile(player)
			Core.notice(player, string.format("[PRUEBA STUDIO] +%d ₽ acreditados", prod.rublos))
		else
			Core.notice(player, "Producto pendiente de configurar su ID en ReplicatedStorage > CrucialStrike > Store")
		end
	end
end

-- Arranca listeners globales de MarketplaceService (GamePassFinished + ProcessReceipt idempotente).
function Monetization.start()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passAssetId: number, purchased: boolean)
			if not purchased then
				return
			end
			local pass = Store.PassByAsset[passAssetId]
			local s = Core.sessions[player]
			if pass and s then
				s.passes = s.passes or {}
				s.passes[pass.id] = true
				Monetization.applyPerks(s)
				s.dirty = true
				Core.sendInv(player)
				Core.sendProfile(player)
				Core.notice(player, "¡Mejora VIP activada: " .. pass.title .. "!")
				task.spawn(Core.save, s, true)
			end
		end
	)

	MarketplaceService.ProcessReceipt = function(receiptInfo: any)
		local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		local s = player and Core.sessions[player]
		if not (player and s) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local prod = Store.ProductByAsset[receiptInfo.ProductId]
		if not prod then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		s.receipts = s.receipts or {}
		if s.receipts[receiptInfo.PurchaseId] then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		s.receipts[receiptInfo.PurchaseId] = os.time()
		s.money = (s.money or 0) + prod.rublos
		s.dirty = true
		Core.sendProfile(player)
		Core.notice(player, string.format("¡Compra confirmada! +%d ₽ acreditados a tu cuenta", prod.rublos))
		Core.save(s, true)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return Monetization
