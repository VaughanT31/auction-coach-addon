-- Auction Coach - shopping list: items the player wants, each with the
-- most they'll pay. When one is listed at or below that on this realm's
-- AH (full scan, live search or desktop app prices), the Deals tab's
-- Shopping view shows it, its tooltip says so, and a chat line points it
-- out (once per item per ALERT_EVERY).
--
--   db.shopping[itemKey] = { max = copper each, added = unix time,
--                            need = how many (optional), note = who added
--                            it, such as "Patron Planner" (optional) }
--
-- Buying is always left to the player.

local _, ns = ...
local L, Util = ns.L, ns.Util

local Shopping = {}
ns.Shopping = Shopping

-- A lowest price older than this has probably been bought already.
local MAX_AGE = 3 * 3600
local ALERT_EVERY = 30 * 60

local alertedAt = {}

local function List()
    ns.db.shopping = ns.db.shopping or {}
    return ns.db.shopping
end

function Shopping:Add(key, maxPrice, link, need, note)
    if not key or not maxPrice or maxPrice <= 0 then return false end
    List()[key] = {
        max = math.floor(maxPrice), added = Util.Now(),
        need = tonumber(need) and need > 0 and math.floor(need) or nil,
        note = type(note) == "string" and note ~= "" and note or nil,
    }
    if link and not Util.LinkHasName(ns.db.links[key]) then ns.db.links[key] = link end
    alertedAt[key] = nil
    ns.Events:Fire("AC_SHOPPING_CHANGED")
    return true
end

-- Adds count more of an item, for crafts: an item already on the list
-- keeps its max and who added it, and its count goes up.
function Shopping:AddMore(key, count, maxPrice, link, note)
    local entry = key and List()[key]
    count = math.floor(tonumber(count) or 0)
    if not entry then return self:Add(key, maxPrice, link, count > 0 and count or nil, note) end
    if count > 0 then entry.need = (entry.need or 0) + count end
    alertedAt[key] = nil
    ns.Events:Fire("AC_SHOPPING_CHANGED")
    return true
end

-- Changes an item's count (nil or 0 for no count) and max.
function Shopping:Update(key, need, maxPrice)
    local entry = key and List()[key]
    if not entry or not maxPrice or maxPrice <= 0 then return false end
    need = math.floor(tonumber(need) or 0)
    entry.need = need > 0 and need or nil
    entry.max = math.floor(maxPrice)
    alertedAt[key] = nil
    ns.Events:Fire("AC_SHOPPING_CHANGED")
    return true
end

function Shopping:Remove(key)
    if not key or not List()[key] then return false end
    List()[key] = nil
    ns.Events:Fire("AC_SHOPPING_CHANGED")
    return true
end

-- Takes off everything one source added (note, or nil for items added by
-- hand). Returns how many.
function Shopping:RemoveGroup(note)
    local removed = 0
    for key, entry in pairs(List()) do
        if entry.note == note then
            List()[key] = nil
            removed = removed + 1
        end
    end
    if removed > 0 then ns.Events:Fire("AC_SHOPPING_CHANGED") end
    return removed
end

-- A max to suggest when adding an item: a little over its usual price, or
-- over the lowest listing when there's no usual price. nil when unknown.
local SUGGEST_OVER = 1.10
function Shopping.SuggestedMax(key)
    local price = ns.Prices and ns.Prices:Get(key)
    local base = price and (price.value or price.min)
    if not base or base <= 0 then return nil end
    return math.floor(base * SUGGEST_OVER)
end

-- Items (from Items) grouped by who added them: { { note, items }, ... },
-- items added by hand first, then by source name. Items keep their order.
function Shopping.Groups(items)
    local byNote, groups = {}, {}
    for _, item in ipairs(items) do
        local id = item.note or ""
        local group = byNote[id]
        if not group then
            group = { note = item.note, items = {} }
            byNote[id] = group
            groups[#groups + 1] = group
        end
        group.items[#group.items + 1] = item
    end
    table.sort(groups, function(a, b)
        if (a.note == nil) ~= (b.note == nil) then return a.note == nil end
        return (a.note or "") < (b.note or "")
    end)
    return groups
end

function Shopping:Get(key)
    return key and ns.db and ns.db.shopping and ns.db.shopping[key]
end

-- Whether the warband bank counts as yours when working out what to buy
-- (setting, on by default). Crafting orders don't always take materials
-- from it, so some players turn it off.
function Shopping.CountsWarband()
    return not (ns.db and ns.db.settings and ns.db.settings.shopCountWarband == false)
end

-- How many you have across characters, plus the warband bank when it counts.
function Shopping.Have(key)
    local entry = ns.Inventory:GetTotals()[key]
    if not entry then return 0 end
    local n = entry.total
    if not Shopping.CountsWarband() then
        local wb = entry.where.warband
        n = n - (wb and wb.bank or 0)
    end
    return math.max(0, n)
end

-- An item's count is how many are still to buy: whoever added it already
-- took off what you had (Patron Planner, the recipe button), and buying
-- takes the bought ones off here.
-- Bought at the AH: what was bought comes off the count, and the item
-- comes off the list once it's all bought (or when it had no count).
function Shopping:Bought(key, quantity)
    local entry = self:Get(key)
    if not entry then return end
    quantity = math.max(1, quantity or 1)
    local link = Util.NamedLink(key) or key
    if entry.need and quantity < entry.need then
        entry.need = entry.need - quantity
        ns.Events:Fire("AC_SHOPPING_CHANGED")
        Util.Print(L.SHOP_BOUGHT_SOME:format(quantity, link, entry.need))
    else
        self:Remove(key)
        Util.Print(L.SHOP_BOUGHT_ALL:format(link))
    end
end

-- What you paid (1.0.7): every Auction House purchase, on the list or not,
-- so the tooltip can say what the ones you still have cost and how their
-- price has moved since (handy for a slow flip). Account-wide, the last 20
-- buys of each item, kept a year.
--   db.purchases[itemKey] = { { t = time, q = quantity, c = copper each }, ... } newest last
local MAX_BUYS = 20
local KEEP_BUYS = 365 * 86400

function Shopping:RecordPurchase(key, quantity, each, now)
    if not key or not each or each <= 0 then return end
    ns.db.purchases = ns.db.purchases or {}
    local list = ns.db.purchases[key] or {}
    ns.db.purchases[key] = list
    list[#list + 1] = { t = now or Util.Now(), q = math.max(1, quantity or 1), c = math.floor(each + 0.5) }
    while #list > MAX_BUYS do table.remove(list, 1) end
end

function Shopping:Purchases(key)
    return ns.db and ns.db.purchases and ns.db.purchases[key]
end

-- What the ones you have cost: the newest buys first, as many units as you
-- have (sold ones are taken to be the older ones). { each = average,
-- count = units it covers, at = newest buy } or nil.
function Shopping.PaidFor(list, have)
    if not list or not have or have <= 0 then return nil end
    local left, units, cost, at = have, 0, 0, nil
    for i = #list, 1, -1 do
        local buy = list[i]
        local take = math.min(buy.q, left)
        units, cost, left = units + take, cost + take * buy.c, left - take
        at = at or buy.t
        if left <= 0 then break end
    end
    if units == 0 then return nil end
    return { each = math.floor(cost / units + 0.5), count = units, at = at }
end

ns.Events:On("AC_LOGIN", function()
    local cutoff = Util.Now() - KEEP_BUYS
    for key, list in pairs(ns.db.purchases or {}) do
        while list[1] and list[1].t < cutoff do table.remove(list, 1) end
        if not list[1] then ns.db.purchases[key] = nil end
    end
end)

-- Purchases, seen through Blizzard's own calls. Commodities: the confirm
-- names the item and how many, then COMMODITY_PURCHASE_SUCCEEDED says it
-- went through. Other items: a bid at the buyout price is a purchase, and
-- AUCTION_HOUSE_PURCHASE_COMPLETED names the auction.
local commodity
local buyouts = {}

local function RememberCommodity(itemID, quantity)
    if not (itemID and quantity) then return end
    -- The confirm repeats the start: keep the price already quoted for it.
    local total = commodity and commodity.itemID == itemID and commodity.quantity == quantity and commodity.total or nil
    commodity = { itemID = itemID, quantity = quantity, total = total }
end
hooksecurefunc(C_AuctionHouse, "StartCommoditiesPurchase", RememberCommodity)
hooksecurefunc(C_AuctionHouse, "ConfirmCommoditiesPurchase", RememberCommodity)

-- The price Blizzard quotes after StartCommoditiesPurchase, for the whole lot.
ns.Events:On("COMMODITY_PRICE_UPDATED", function(_, _, totalPrice)
    if commodity and totalPrice and totalPrice > 0 then commodity.total = totalPrice end
end)

ns.Events:On("COMMODITY_PURCHASE_SUCCEEDED", function()
    local c = commodity
    commodity = nil
    if not (c and ns.db) then return end
    local key = Util.SimpleItemKey(c.itemID)
    if c.total then Shopping:RecordPurchase(key, c.quantity, c.total / c.quantity) end
    Shopping:Bought(key, c.quantity)
end)
ns.Events:On("COMMODITY_PURCHASE_FAILED", function() commodity = nil end)

hooksecurefunc(C_AuctionHouse, "PlaceBid", function(auctionID, bidAmount)
    local ok, info = pcall(C_AuctionHouse.GetAuctionInfoByID, auctionID)
    if ok and info and info.itemLink and info.buyoutAmount and bidAmount and bidAmount >= info.buyoutAmount then
        buyouts[auctionID] = { link = info.itemLink, quantity = info.quantity, paid = bidAmount }
    end
end)

ns.Events:On("AUCTION_HOUSE_PURCHASE_COMPLETED", function(_, auctionID)
    local b = auctionID and buyouts[auctionID]
    if not b then return end
    buyouts[auctionID] = nil
    if not ns.db then return end
    local key = Util.ItemKeyFromLink(b.link)
    local quantity = math.max(1, b.quantity or 1)
    Shopping:RecordPurchase(key, quantity, b.paid / quantity)
    Shopping:Bought(key, quantity)
end)
ns.Events:On("AUCTION_HOUSE_CLOSED", function()
    commodity = nil
    wipe(buyouts)
end)

-- One entry's state on this realm. Pure apart from the price passed in:
-- price is Prices:Get's result or nil.
--   status "BUY"      listed at or below the max, seen recently
--          "WAIT"     listed, but above the max
--          "OLD"      at or below the max, but not seen for a while
--          "UNKNOWN"  no price on this realm yet
function Shopping.Evaluate(entry, price, now)
    if not price or not price.min or price.min <= 0 then return "UNKNOWN" end
    if price.min > entry.max then return "WAIT" end
    if now - (price.minAt or price.t or 0) > MAX_AGE then return "OLD" end
    return "BUY"
end

-- Every item on the list: { { key, max, lowest, lowestAt, status }, ... },
-- items to buy now first, then cheapest compared with the max.
function Shopping:Items()
    local items = {}
    if not ns.db then return items end
    local now = Util.Now()
    for key, entry in pairs(List()) do
        local price = ns.Prices:Get(key)
        items[#items + 1] = {
            key = key, max = entry.max, need = entry.need, note = entry.note,
            lowest = price and price.min, lowestAt = price and (price.minAt or price.t),
            status = Shopping.Evaluate(entry, price, now),
        }
    end
    local ORDER = { BUY = 1, OLD = 2, WAIT = 3, UNKNOWN = 4 }
    table.sort(items, function(a, b)
        if a.status ~= b.status then return ORDER[a.status] < ORDER[b.status] end
        local ra = a.lowest and a.lowest / a.max or math.huge
        local rb = b.lowest and b.lowest / b.max or math.huge
        if ra ~= rb then return ra < rb end
        return a.key < b.key
    end)
    return items
end

function Shopping:CountToBuy()
    local n = 0
    for _, item in ipairs(self:Items()) do
        if item.status == "BUY" then n = n + 1 end
    end
    return n
end

-- Chat line for items that just became buyable. Not while the shopping
-- panel is open beside the AH: it already shows them.
local function Alert()
    if not ns.db or not ns.realmGroup or ns.db.settings.shoppingAlerts == false then return end
    if ns.ShoppingPanel and ns.ShoppingPanel:IsShown() then return end
    local now = Util.Now()
    for _, item in ipairs(Shopping:Items()) do
        if item.status == "BUY" and now - (alertedAt[item.key] or 0) > ALERT_EVERY then
            alertedAt[item.key] = now
            local link = Util.NamedLink(item.key) or item.key
            Util.Print(L.SHOP_ALERT:format(link, Util.FormatMoneyIcons(item.lowest), Util.FormatMoneyIcons(item.max)))
        end
    end
end

for _, event in ipairs({ "AC_SCAN_COMPLETE", "AC_LIVE_PRICE", "AC_DATA_CHANGED", "AUCTION_HOUSE_SHOW" }) do
    ns.Events:On(event, function()
        -- After the shopping panel has had its chance to open.
        Util.Debounce("shoppingAlert", 1, Alert)
    end)
end

-- ---------------------------------------------------------------------
-- /ac shop
-- ---------------------------------------------------------------------

-- "12", "12.5", "12g 50s", "12g", "50s" -> copper, or nil.
function Shopping.ParsePrice(text)
    if not text then return nil end
    text = text:lower():gsub(",", "")
    local gold = tonumber(text:match("^%s*([%d%.]+)%s*$"))
    if gold then return math.floor(gold * 10000 + 0.5) end
    local g = tonumber(text:match("([%d%.]+)%s*g"))
    local s = tonumber(text:match("(%d+)%s*s"))
    if not g and not s then return nil end
    return math.floor((g or 0) * 10000 + (s or 0) * 100 + 0.5)
end

ns:RegisterCommand("shop", function(args)
    local action, rest = (args or ""):match("^(%S*)%s*(.-)$")
    action = (action or ""):lower()
    if action == "add" then
        -- A shift-clicked link (coloured or bare), then the price.
        local s, e = rest:find("|c.-|h|r")
        if not s then s, e = rest:find("|H.-|h.-|h") end
        local link = s and rest:sub(s, e)
        local priceText = e and rest:sub(e + 1)
        local key = link and Util.ItemKeyFromLink(link)
        local price = Shopping.ParsePrice(priceText)
        if not key or not price then
            Util.Print(L.SHOP_USAGE)
            return
        end
        Shopping:Add(key, price, link)
        Util.Print(L.SHOP_ADDED:format(link, Util.FormatMoneyIcons(price)))
    elseif action == "remove" then
        local key = Util.ItemKeyFromLink(rest)
        if Shopping:Remove(key) then
            Util.Print(L.SHOP_REMOVED:format(rest))
        else
            Util.Print(L.SHOP_USAGE)
        end
    elseif action == "alerts" then
        ns.db.settings.shoppingAlerts = ns.db.settings.shoppingAlerts == false
        Util.Print(ns.db.settings.shoppingAlerts and L.SHOP_ALERTS_ON or L.SHOP_ALERTS_OFF)
    elseif ns.ShoppingPanel and ns.Compat.IsAuctionHouseOpen() and ns.ShoppingPanel:Open() then
        -- At the AH: the panel beside it.
    elseif ns.DealsTab then
        ns.DealsTab:ShowMode("shopping")
    end
end, L.HELP_SHOP)
