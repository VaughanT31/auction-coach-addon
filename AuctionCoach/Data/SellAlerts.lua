-- Auction Coach - sell alerts (1.9): the other side of the shopping list.
-- Pick an item and the price you'd like to sell at. When the cheapest
-- listing on this realm's AH (full scan, live search or desktop app prices)
-- is at or above it, you can post at your price and still be the cheapest,
-- so a chat line and a sound say so (once per item per ALERT_EVERY).
--
--   db.sellAlerts[itemKey] = { min = copper each, added = unix time }
--
-- The desktop app (0.11 and up) reads the same list, so with it running the
-- alert also comes as a Windows notification or a Discord message while the
-- game is closed. Posting is always left to the player.

local _, ns = ...
local L, Util = ns.L, ns.Util

local SellAlerts = {}
ns.SellAlerts = SellAlerts

-- A lowest price older than this may not be the lowest any more.
local MAX_AGE = 3 * 3600
local ALERT_EVERY = 30 * 60

local alertedAt = {}

local function List()
    ns.db.sellAlerts = ns.db.sellAlerts or {}
    return ns.db.sellAlerts
end

function SellAlerts:Add(key, minPrice, link)
    if not key or not minPrice or minPrice <= 0 then return false end
    List()[key] = { min = math.floor(minPrice), added = Util.Now() }
    if link and not Util.LinkHasName(ns.db.links[key]) then ns.db.links[key] = link end
    alertedAt[key] = nil
    ns.Events:Fire("AC_SELL_ALERTS_CHANGED")
    return true
end

function SellAlerts:Remove(key)
    if not key or not List()[key] then return false end
    List()[key] = nil
    alertedAt[key] = nil
    ns.Events:Fire("AC_SELL_ALERTS_CHANGED")
    return true
end

function SellAlerts:Get(key)
    return key and ns.db and ns.db.sellAlerts and ns.db.sellAlerts[key]
end

-- "SELL"     the cheapest listing is at or above your price, seen recently
-- "WAIT"     listed under your price
-- "OLD"      at or above, but not seen for a while
-- "UNKNOWN"  no price on this realm yet
function SellAlerts.Evaluate(entry, price, now)
    if not price or not price.min or price.min <= 0 then return "UNKNOWN" end
    if price.min < entry.min then return "WAIT" end
    if now - (price.minAt or price.t or 0) > MAX_AGE then return "OLD" end
    return "SELL"
end

-- { { key, min, lowest, status }, ... }, ready to sell first.
function SellAlerts:Items()
    local items = {}
    if not ns.db then return items end
    local now = Util.Now()
    for key, entry in pairs(List()) do
        local price = ns.Prices:Get(key)
        items[#items + 1] = {
            key = key, min = entry.min, lowest = price and price.min,
            status = SellAlerts.Evaluate(entry, price, now),
        }
    end
    local ORDER = { SELL = 1, OLD = 2, WAIT = 3, UNKNOWN = 4 }
    table.sort(items, function(a, b)
        if a.status ~= b.status then return ORDER[a.status] < ORDER[b.status] end
        return a.key < b.key
    end)
    return items
end

function SellAlerts:CountReady()
    local n = 0
    for _, item in ipairs(self:Items()) do
        if item.status == "SELL" then n = n + 1 end
    end
    return n
end

local function Alert()
    if not ns.db or not ns.realmGroup or ns.db.settings.sellAlerts == false then return end
    local now, any = Util.Now(), false
    for _, item in ipairs(SellAlerts:Items()) do
        if item.status == "SELL" and now - (alertedAt[item.key] or 0) > ALERT_EVERY then
            alertedAt[item.key] = now
            any = true
            local link = Util.NamedLink(item.key) or item.key
            Util.Print(L.SELL_ALERT:format(link, Util.FormatMoneyIcons(item.lowest), Util.FormatMoneyIcons(item.min)))
        end
    end
    if any and SOUNDKIT and SOUNDKIT.TELL_MESSAGE then
        PlaySound(SOUNDKIT.TELL_MESSAGE)
    end
end

for _, event in ipairs({ "AC_SCAN_COMPLETE", "AC_LIVE_PRICE", "AC_DATA_CHANGED", "AUCTION_HOUSE_SHOW", "AC_LOGIN" }) do
    ns.Events:On(event, function()
        Util.Debounce("sellAlert", event == "AC_LOGIN" and 8 or 1, Alert)
    end)
end

-- A small box asking for the price, from the Buy page's right-click menu.
local function Accept(popup, data)
    local box = popup and (popup.editBox or popup.EditBox)
    local price = ns.Shopping.ParsePrice(box and box:GetText())
    if data and price and price > 0 then
        SellAlerts:Add(data.key, price, data.link)
        Util.Print(L.SELL_ALERT_ADDED:format(data.link or data.key, Util.FormatMoneyIcons(price)))
    end
end

function SellAlerts:Ask(key, link)
    if not key then return end
    StaticPopupDialogs.AUCTIONCOACH_SELL_ALERT = StaticPopupDialogs.AUCTIONCOACH_SELL_ALERT or {
        text = L.SELL_ALERT_ASK,
        button1 = ACCEPT,
        button2 = CANCEL,
        hasEditBox = true,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        OnAccept = function(popup, data) Accept(popup, data) end,
        EditBoxOnEnterPressed = function(box, data)
            local popup = box:GetParent()
            Accept(popup, data or popup.data)
            popup:Hide()
        end,
        EditBoxOnEscapePressed = function(box) box:GetParent():Hide() end,
    }
    local existing = self:Get(key)
    local popup = StaticPopup_Show("AUCTIONCOACH_SELL_ALERT", link or key, nil, { key = key, link = link })
    local box = popup and (popup.editBox or popup.EditBox)
    if box then
        local price = ns.Prices:Get(key)
        local start = existing and existing.min or (price and (price.usualMin or price.value))
        box:SetText(start and tostring(math.floor(start / 100 + 0.5) / 100) or "")
        box:HighlightText()
    end
end

-- /ac alert [item] 25  |  /ac alert remove [item]  |  /ac alert
ns:RegisterCommand("alert", function(args)
    local action, rest = (args or ""):match("^(%S*)%s*(.-)$")
    if (action or ""):lower() == "remove" then
        local key = Util.ItemKeyFromLink(rest)
        Util.Print(SellAlerts:Remove(key) and L.SELL_ALERT_REMOVED:format(rest) or L.SELL_ALERT_USAGE)
        return
    end
    args = args or ""
    local s, e = args:find("|c.-|h|r")
    if not s then s, e = args:find("|H.-|h.-|h") end
    if s then
        local link = args:sub(s, e)
        local key = Util.ItemKeyFromLink(link)
        local price = ns.Shopping.ParsePrice(args:sub(e + 1))
        if not key or not price then
            Util.Print(L.SELL_ALERT_USAGE)
            return
        end
        SellAlerts:Add(key, price, link)
        Util.Print(L.SELL_ALERT_ADDED:format(link, Util.FormatMoneyIcons(price)))
        return
    end
    if args:lower() == "off" or args:lower() == "on" then
        ns.db.settings.sellAlerts = args:lower() == "on"
        Util.Print(ns.db.settings.sellAlerts and L.SELL_ALERTS_ON or L.SELL_ALERTS_OFF)
        return
    end
    local items = SellAlerts:Items()
    if #items == 0 then
        Util.Print(L.SELL_ALERT_NONE)
        return
    end
    Util.Print(L.SELL_ALERT_LIST)
    for _, item in ipairs(items) do
        local link = Util.NamedLink(item.key) or item.key
        print(("  %s  %s  |cff8c8c94%s|r"):format(link, Util.FormatMoneyIcons(item.min),
            L["SELL_ALERT_STATUS_" .. item.status]:format(item.lowest and Util.FormatMoneyIcons(item.lowest) or "-")))
    end
end, L.HELP_ALERT)
