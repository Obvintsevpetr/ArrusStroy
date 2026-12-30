-- Рейтинг мойки (звёзды 1..5): отзывы клиентов + декор, чистота территории, цены.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Data = require(script.Parent.Data)
local Plots = require(script.Parent.Plots)

local Rating = {}

local MAX_REVIEWS = 30

local function data(plot: any): any
	return plot.owner and Data.get(plot.owner)
end

function Rating.review(plot: any, stars: number, text: string)
	local d = data(plot)
	if not d then
		return
	end
	local list = d.stats.reviews
	table.insert(list, 1, { s = stars, t = text, d = workspace:GetAttribute("Day") or 1 })
	while #list > MAX_REVIEWS do
		table.remove(list)
	end
	Rating.update(plot)
	if plot.owner then
		plot.owner:SetAttribute("Reviews", HttpService:JSONEncode(list))
	end
end

-- Что влияет на рейтинг прямо сейчас (для статистики)
function Rating.factors(plot: any): { [string]: number }
	local decor = 0
	for _, it in ipairs(plot.items:GetChildren()) do
		local c = Config.Items[it:GetAttribute("Id")]
		if c and c.Rating then
			decor += c.Rating
		end
	end
	for _, w in ipairs(plot.walls:GetChildren()) do
		for _, def in ipairs(Config.Walls) do
			if def.Id == w:GetAttribute("Type") then
				decor += def.Rating
			end
		end
	end
	local litter = #plot.litter:GetChildren()
	local d = data(plot)
	local price = 0
	if d then
		local ratio = d.prices.wash / Config.Services.wash.Normal
		price = ratio > 1.15 and -math.min(1.5, (ratio - 1.15) * 1.6) or (ratio < 0.85 and 0.2 or 0)
	end
	return {
		decor = math.min(1.4, decor),
		clean = -math.min(1.6, litter * 0.18),
		price = price,
	}
end

function Rating.update(plot: any)
	local d = data(plot)
	if not d then
		return
	end
	local f = Rating.factors(plot)
	local env = 3 + f.decor + f.clean + f.price
	local list = d.stats.reviews
	local sum, n = 0, 0
	for i, r in ipairs(list) do
		local w = 1 - (i - 1) / (MAX_REVIEWS + 5) -- свежие отзывы важнее
		sum += r.s * w
		n += w
	end
	local rev = n > 0 and sum / n or 3.5
	local k = math.min(0.65, #list / 20) -- пока отзывов мало, больше значит обстановка
	local r = math.clamp(env * (1 - k) + rev * k, 1, 5)
	r = math.floor(r * 10 + 0.5) / 10
	plot.folder:SetAttribute("Rating", r)
	plot.owner:SetAttribute("Rating", r)
	Plots.setSign(plot, plot.sign.Text, r)
end

function Rating.start()
	task.spawn(function()
		while true do
			task.wait(4)
			for _, plot in ipairs(Plots.list) do
				if plot.owner then
					Rating.update(plot)
				end
			end
		end
	end)
end

return Rating
