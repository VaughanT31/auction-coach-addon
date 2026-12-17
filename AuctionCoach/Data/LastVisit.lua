-- Auction Coach - since you were last here (1.9). At login, one chat line:
-- how the prices of what you hold moved since your last logout, the items
-- that moved most, and what's waiting on the shopping list and sell alerts.
--
--   db.lastVisit = { t = logout time, prices = { [itemKey] = market value then } }
--
-- Only the prices move the number, not what you bought or sold: each item
-- you hold now is counted at its old and its new price. Items without both
-- are left out. Off with /ac since off.

local _, ns = ...
local L, Util = ns.L, ns.Util

local LastVisit = {}
ns.LastVisit = LastVisit

local MIN_AWAY = 3600       -- shorter breaks aren't worth a line
local MOVER_MIN_VALUE = 10000 * 50 -- a mover has to be worth at least 50g held
local MOVER_MIN_CHANGE = 0.1
local MAX_MOVERS = 3

local function Held()
    local held = {}
    if not (ns.Inventory and ns.Inventory.GetTotals) then return held end
    for key, info in pairs(ns.Inventory:GetTotals()) do
        if info.total and info.total > 0 then held[key] = info.total end
    end
    return held
end

-- What you hold, priced then and now.
function LastVisit.Compare(saved, held, priceOf)
    local before, after, movers = 0, 0, {}
    for key, count in pairs(held) do
        local old, new = saved[key], priceOf(key)
        if old and old > 0 and new and new > 0 then
            before, after = before + old * count, after + new * count
            local change = new / old - 1
            if math.abs(change) >= MOVER_MIN_CHANGE and math.max(old, new) * count >= MOVER_MIN_VALUE then
                movers[#movers + 1] = { key = key, change = change, gold = (new - old) * count }
            end
        end
    end
    table.sort(movers, function(a, b) return math.abs(a.gold) > math.abs(b.gold) end)
    while #movers > MAX_MOVERS do table.remove(movers) end
    return before, after, movers
end

local function PriceOf(key)
    local price = ns.Prices:Get(key)
    return price and price.value
end

local function Ago(seconds)
    local hours = math.floor(seconds / 3600)
    if hours < 48 then return L.SINCE_HOURS:format(math.max(1, hours)) end
    return L.SINCE_DAYS:format(math.floor(hours / 24))
end

function LastVisit:Show(force)
    local saved = ns.db and ns.db.lastVisit
    if not saved or not saved.t or not saved.prices then
        if force then Util.Print(L.SINCE_NOTHING) end
        return
    end
    local away = Util.Now() - saved.t
    if away < MIN_AWAY and not force then return end
    local before, after, movers = LastVisit.Compare(saved.prices, Held(), PriceOf)
    local parts = {}
    if before > 0 then
        local diff = after - before
        local sign = diff >= 0 and "+" or "-"
        local color = diff >= 0 and "|cff59d973" or "|cfff26d5b"
        parts[#parts + 1] = L.SINCE_WORTH:format(Util.FormatMoneyIcons(after), color .. sign .. Util.FormatMoneyIcons(math.abs(diff)) .. "|r")
    end
    if #movers > 0 then
        local list = {}
        for _, m in ipairs(movers) do
            local pct = math.floor(math.abs(m.change) * 100 + 0.5)
            list[#list + 1] = ("%s %s%d%%"):format(Util.NamedLink(m.key) or m.key, m.change >= 0 and "+" or "-", pct)
        end
        parts[#parts + 1] = L.SINCE_MOVERS:format(table.concat(list, ", "))
    end
    local toBuy = ns.Shopping and ns.Shopping:CountToBuy() or 0
    if toBuy > 0 then parts[#parts + 1] = L.SINCE_SHOPPING:format(toBuy) end
    local toSell = ns.SellAlerts and ns.SellAlerts:CountReady() or 0
    if toSell > 0 then parts[#parts + 1] = L.SINCE_SELL:format(toSell) end
    if #parts == 0 then
        if force then Util.Print(L.SINCE_QUIET:format(Ago(away))) end
        return
    end
    Util.Print(L.SINCE_HEAD:format(Ago(away)) .. " " .. table.concat(parts, " "))
end

-- Prices of what you hold, for next time.
function LastVisit:Save()
    if not ns.db or not ns.Prices then return end
    local prices = {}
    for key in pairs(Held()) do
        local value = PriceOf(key)
        if value and value > 0 then prices[key] = value end
    end
    ns.db.lastVisit = { t = Util.Now(), prices = prices }
end

ns.Events:On("AC_LOGIN", function()
    C_Timer.After(10, function()
        if ns.db and ns.db.settings.sinceLastVisit ~= false then
            LastVisit:Show(false)
        end
    end)
end)
ns.Events:On("PLAYER_LOGOUT", function() LastVisit:Save() end)

ns:RegisterCommand("since", function(args)
    args = (args or ""):lower()
    if args == "on" or args == "off" then
        ns.db.settings.sinceLastVisit = args == "on"
        Util.Print(ns.db.settings.sinceLastVisit and L.SINCE_ON or L.SINCE_OFF)
        return
    end
    LastVisit:Show(true)
end, L.HELP_SINCE)
