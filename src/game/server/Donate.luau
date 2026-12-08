-- Донат: Game Pass (навсегда) и Developer Products (разовые покупки).
-- Владение пропусками отмечается атрибутами игрока (PassX2, PassBag, PassSpeed, PassVip),
-- поэтому формулы в Config сразу учитывают бонусы и на сервере, и у игрока.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local Donate = {}

-- задаёт сервер игры: что делать после выдачи (сохранить ячейку, выдать лопату, обновить таблицу)
Donate.onGranted = nil :: ((Player, string) -> ())?

local notifyEvent = Remotes.event("Notify")
local VIP_SHOVEL = #Config.Shovels

local receipts: DataStore? = nil
pcall(function()
	receipts = DataStoreService:GetDataStore("NewYearSnow_Receipts_v1")
end)
local granted: { [string]: boolean } = {}

local function passByKey(key: string)
	for _, p in ipairs(Config.Passes) do
		if p.Key == key then
			return p
		end
	end
	return nil
end

-- Применить бонусы пропусков (лопата VIP, скорость — через атрибуты).
function Donate.apply(player: Player)
	if player:GetAttribute("PassVip") then
		if (player:GetAttribute("Shovel") or 1) < VIP_SHOVEL then
			player:SetAttribute("Shovel", VIP_SHOVEL)
		end
	elseif (player:GetAttribute("Shovel") or 1) >= VIP_SHOVEL then
		player:SetAttribute("Shovel", VIP_SHOVEL - 1)
	end
end

local function setPass(player: Player, key: string)
	if player:GetAttribute(key) then
		return
	end
	player:SetAttribute(key, true)
	Donate.apply(player)
	if Donate.onGranted then
		Donate.onGranted(player, key)
	end
end

local function isOwner(player: Player): boolean
	return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId
end

local function checkPasses(player: Player)
	if isOwner(player) and not Config.OWNER_GETS_PASSES then
		setPass(player, "PassSleigh") -- разработчику сани сразу: проверять полёты и пассажиров
		return -- владельцу Roblox отдаёт пропуска даром — не засчитываем, чтобы видеть игру как игрок
	end
	for _, p in ipairs(Config.Passes) do
		if p.Id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, p.Id)
			end)
			if ok and owns and player.Parent then
				setPass(player, p.Key)
			end
		end
	end
end

local function grantProduct(player: Player, key: string)
	local product
	for _, p in ipairs(Config.Products) do
		if p.Key == key then
			product = p
		end
	end
	if product and product.Coins then
		player:SetAttribute("Coins", (player:GetAttribute("Coins") or 0) + product.Coins)
		notifyEvent:FireClient(player, ("%s +%s монет! Спасибо за поддержку ❤"):format(product.Icon, (product.Name:gsub(" монет", ""))))
	elseif key == "AutoSell" then
		local now = workspace:GetServerTimeNow()
		local untilT = math.max(player:GetAttribute("AutoSellUntil") or 0, now) + 600
		player:SetAttribute("AutoSellUntil", untilT)
		notifyEvent:FireClient(player, "🚀 Авто-продажа включена на 10 минут!")
	else
		return false
	end
	if Donate.onGranted then
		Donate.onGranted(player, key)
	end
	return true
end

function Donate.start()
	local function onPlayer(player: Player)
		task.spawn(checkPasses, player)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do
		onPlayer(p)
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for _, p in ipairs(Config.Passes) do
			if p.Id == passId then
				setPass(player, p.Key)
				notifyEvent:FireClient(player, ("%s %s — куплено навсегда! Спасибо ❤"):format(p.Icon, p.Name))
			end
		end
	end)

	-- Разовые покупки: Roblox повторяет вызов, пока мы не ответим PurchaseGranted.
	MarketplaceService.ProcessReceipt = function(info)
		local id = tostring(info.PurchaseId)
		if granted[id] then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local player = Players:GetPlayerByUserId(info.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local product
		for _, p in ipairs(Config.Products) do
			if p.Id == info.ProductId then
				product = p
			end
		end
		if not product then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		-- защита от двойной выдачи между серверами
		if receipts then
			local ok, already = pcall(function()
				return (receipts :: DataStore):GetAsync(id)
			end)
			if ok and already then
				granted[id] = true
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		if not grantProduct(player, product.Key) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		granted[id] = true
		if receipts then
			pcall(function()
				(receipts :: DataStore):SetAsync(id, true)
			end)
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

local _ = passByKey
return Donate
