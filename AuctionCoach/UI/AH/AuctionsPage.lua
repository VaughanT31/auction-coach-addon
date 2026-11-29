-- Auction Coach - Auction House window: Auctions.
--
-- Your listings with the same advice as the main window's Auctions tab
-- (Advice/Auctions.lua): cheapest, undercut and what to do about it, sold
-- so far and time left. Cancel is one click per auction, as Blizzard
-- requires; "Cancel next undercut" walks through the undercut ones.

local _, ns = ...
local L, Util = ns.L, ns.Util
local Kit = ns.AHKit
local C = Kit.C
local AHWindow = ns.AHWindow
local Query = AHWindow.Query

local Page = { id = "auctions", title = L.AHW_PAGE_AUCTIONS }

local SOON = 2 * 3600
local FILTERS = { "ALL", "UNDERCUT", "CHEAPEST", "SOLD", "EXPIRING" }

local state = { filter = "ALL", selected = nil, list = nil, cancelled = {} }

local function Undercut(e) return e.action == "REPOST" or e.action == "CANCEL" or e.action == "WAIT" end

local MATCH = {
    ALL = function() return true end,
    UNDERCUT = Undercut,
    CHEAPEST = function(e) return e.action == "KEEP" end,
    SOLD = function(e) return (e.sold or 0) > 0 end,
    EXPIRING = function(e) return e.left ~= nil and e.left < SOON end,
}

local function Id(e) return e.key .. "@" .. e.unit end

-- Auction IDs behind an entry (same item at the same price), not yet
-- cancelled this visit.
local function AuctionIDs(entry)
    local char = ns.db.characters[ns.charKey]
    local ids = {}
    for _, a in ipairs(char and char.auctionList or {}) do
        if a.k == entry.key and a.v == entry.unit and a.id and not state.cancelled[a.id] then
            ids[#ids + 1] = a.id
        end
    end
    return ids
end

local function Status(text, c) AHWindow:Status(Page.status, text, c) end

local function StatusText(e)
    if e.action == "KEEP" then
        if e.tied and e.tied > 0 then return L.AHW_ST_TIED, C.good end
        return L.AHW_ST_CHEAPEST, C.good
    elseif e.action == "REPOST" then
        return L.AHW_ST_REPOST:format(Kit.Money(e.unit - (e.lowest or e.unit))), C.warn
    elseif e.action == "CANCEL" then
        return L.AHW_ST_CANCEL, C.bad
    elseif e.action == "WAIT" then
        return L.AHW_ST_WAIT, C.warn
    end
    return L.AHW_ST_UNKNOWN, C.dim
end

function Page:Cancel(entry)
    if not entry then return end
    local ids = AuctionIDs(entry)
    local id = ids[1]
    if not id then return Status(L.AHW_CANCEL_NONE, C.warn) end
    if C_AuctionHouse.CanCancelAuction and not C_AuctionHouse.CanCancelAuction(id) then
        return Status(L.AHW_CANCEL_CANT, C.bad)
    end
    local cost = C_AuctionHouse.GetCancelCost and C_AuctionHouse.GetCancelCost(id) or 0
    if cost and cost > GetMoney() then return Status(L.AHW_NOT_ENOUGH_GOLD, C.bad) end
    state.cancelled[id] = true
    C_AuctionHouse.CancelAuction(id)
    local name = Util.NamedLink(entry.key) or entry.key
    Status(L.AHW_CANCELLING:format(name, (cost and cost > 0) and Kit.MoneyIcons(cost) or L.AHW_FREE))
end

local function NextUndercut()
    for _, e in ipairs(state.list and state.list.items or {}) do
        if (e.action == "REPOST" or e.action == "CANCEL") and #AuctionIDs(e) > 0 then return e end
    end
    return nil
end

function Page:CancelNext()
    local e = NextUndercut()
    if not e then return Status(L.AHW_NO_UNDERCUTS) end
    state.selected = Id(e)
    self:Cancel(e)
    self:Refresh()
end

ns.Events:On("AUCTION_CANCELED", function()
    if not AHWindow:IsShown() then return end
    if Page.status then Status(L.AHW_CANCELLED, C.good) end
    Query:Run("owned", function()
        C_AuctionHouse.QueryOwnedAuctions({ { sortOrder = Enum.AuctionHouseSortOrder.Name, reverseSort = false } })
    end)
end)

ns.Events:On("AUCTION_HOUSE_CLOSED", function() wipe(state.cancelled) end)

local function Tile(parent, label)
    local t = Kit.Panel(parent, { 0.055, 0.059, 0.078, 1 }, C.line)
    t:SetHeight(48)
    t.label = Kit.Text(t, "small", C.dim)
    t.label:SetPoint("TOPLEFT", 10, -8)
    t.label:SetText(label)
    t.value = Kit.Text(t, "big")
    t.value:SetPoint("BOTTOMLEFT", 10, 8)
    return t
end

function Page:Create(frame, foot)
    self.frame = frame
    self.filters = {}
    local prev
    for _, f in ipairs(FILTERS) do
        local b = Kit.Button(frame, L["AHW_FILTER_" .. f], 80, 26)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 6, 0) else b:SetPoint("TOPLEFT", 12, -10) end
        b:SetScript("OnClick", function()
            state.filter = f
            Page.table:ScrollToTop()
            Page:Refresh()
        end)
        self.filters[f] = b
        prev = b
    end
    self.refresh = Kit.Button(frame, L.AHW_REFRESH, 80, 26)
    self.refresh:SetPoint("TOPRIGHT", -12, -10)
    self.refresh:SetScript("OnClick", function()
        Query:Run("owned", function()
            C_AuctionHouse.QueryOwnedAuctions({ { sortOrder = Enum.AuctionHouseSortOrder.Name, reverseSort = false } })
        end)
    end)

    self.tiles = {
        Tile(frame, L.AHW_TILE_LISTED), Tile(frame, L.AHW_TILE_COUNT),
        Tile(frame, L.AHW_TILE_UNDERCUT), Tile(frame, L.AHW_TILE_EXPIRING),
    }
    frame:HookScript("OnSizeChanged", function() Page:LayoutTiles() end)

    self.table = Kit.Table(frame, {
        rowHeight = 28,
        columns = {
            { id = "name", title = L.AHW_COL_ITEM },
            { id = "yours", title = L.AHW_COL_YOUR_PRICE, width = 96, align = "RIGHT" },
            { id = "lowest", title = L.AHW_COL_LOWEST, width = 96, align = "RIGHT" },
            { id = "status", title = L.AHW_COL_STATUS, width = 170 },
            { id = "sold", title = L.AHW_COL_SOLD, width = 60, align = "RIGHT" },
            { id = "left", title = L.AHW_COL_LEFT, width = 44, align = "RIGHT" },
        },
        icon = function(e)
            local itemID = Util.ItemIDFromKey(e.key)
            return itemID and ns.Compat.GetItemIconByID(itemID) or "Interface\\Icons\\INV_Box_PetCarrier_01"
        end,
        cell = function(e, col)
            if col == "name" then
                local name = Util.NamedLink(e.key) or L.ITEM_LOADING
                if e.quantity > 1 then name = name .. Kit.Paint(" x" .. Kit.Number(e.quantity), C.dim) end
                if e.auctions > 1 then name = name .. Kit.Paint(" (" .. L.AHW_N_AUCTIONS:format(e.auctions) .. ")", C.dim) end
                return name
            end
            if col == "yours" then return Kit.Money(e.unit) end
            if col == "lowest" then return e.lowest and Kit.Money(e.lowest) or "-", C.dim end
            if col == "status" then return StatusText(e) end
            if col == "sold" then
                if e.sold and e.posted then return e.sold .. "/" .. e.posted end
                return "-", C.faint
            end
            if col == "left" then
                local text = ns.Auctions.FormatLeft(e.left) or "-"
                return text, (e.left and e.left < SOON) and C.bad or C.dim
            end
        end,
        isSelected = function(e) return state.selected == Id(e) end,
        onClick = function(e, button, rowFrame)
            state.selected = Id(e)
            if button == "RightButton" then Page:RowMenu(rowFrame, e) end
            Page:Refresh()
        end,
        onEnter = function(e, rowFrame)
            local link = ns.db.links[e.key]
            if not link then return end
            GameTooltip:SetOwner(rowFrame, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(link)
            GameTooltip:Show()
        end,
        action = {
            width = 76,
            text = function(e)
                if #AuctionIDs(e) == 0 then return nil end
                return L.AHW_CANCEL
            end,
            onClick = function(e) Page:Cancel(e) end,
        },
    })
    self.table:SetPoint("TOPLEFT", 0, -106)
    self.table:SetPoint("BOTTOMRIGHT")
    local line = Kit.HLine(frame, C.line)
    line:SetPoint("TOPLEFT", 0, -105)
    line:SetPoint("TOPRIGHT", 0, -105)
    self.empty = Kit.Text(frame, "body", C.dim, "CENTER")
    self.empty:SetPoint("CENTER", self.table, "CENTER", 0, 10)
    self.empty:SetWidth(360)

    -- Footer.
    self.status = Kit.Text(foot, "small", C.dim)
    self.status:SetPoint("LEFT", 12, 0)
    self.status:SetPoint("RIGHT", -460, 0)
    self.status:SetWordWrap(false)
    self.cancelNext = Kit.Button(foot, L.AHW_CANCEL_NEXT, 210, 28, "primary")
    self.cancelNext:SetPoint("RIGHT", -12, 0)
    self.cancelNext:SetScript("OnClick", function() Page:CancelNext() end)
    Kit.Tip(self.cancelNext, L.AHW_CANCEL_NEXT, L.AHW_CANCEL_NEXT_TIP)
    self.repost = Kit.Button(foot, L.AHW_ADD_REPOST, 150, 28)
    self.repost:SetPoint("RIGHT", self.cancelNext, "LEFT", -8, 0)
    self.repost:SetScript("OnClick", function()
        local e = Page:Selected()
        if e and ns.Repost:Add(e.key, ns.db.links[e.key]) then
            Status(L.AHW_REPOST_ADDED:format(Util.NamedLink(e.key) or e.key), C.good)
        end
        Page:Refresh()
    end)
    Kit.Tip(self.repost, L.AHW_ADD_REPOST, L.AHW_ADD_REPOST_TIP)
end

function Page:LayoutTiles()
    local w = (self.frame:GetWidth() - 24 - 3 * 10) / 4
    for i, t in ipairs(self.tiles) do
        t:ClearAllPoints()
        t:SetWidth(w)
        t:SetPoint("TOPLEFT", 12 + (i - 1) * (w + 10), -46)
    end
end

function Page:Selected()
    for _, e in ipairs(state.list and state.list.items or {}) do
        if Id(e) == state.selected then return e end
    end
    return nil
end

function Page:RowMenu(owner, e)
    local entries = {
        { text = L.AHW_CANCEL, func = function() Page:Cancel(e) end },
        { text = L.AHW_ADD_REPOST, func = function() ns.Repost:Add(e.key, ns.db.links[e.key]) end },
        { text = L.AHW_FIND_ON_BUY, func = function() AHWindow:Show("buy", { key = e.key }) end },
    }
    Kit.Menu(owner, entries)
end

function Page:Refresh()
    if not self.frame then return end
    state.list = ns.Auctions:List()
    local items = state.list.items
    local counts = {}
    for _, f in ipairs(FILTERS) do counts[f] = 0 end
    local listed, auctions, expiring = 0, 0, 0
    for _, e in ipairs(items) do
        for _, f in ipairs(FILTERS) do
            if MATCH[f](e) then counts[f] = counts[f] + 1 end
        end
        listed = listed + ns.Auctions.ListedValue(e)
        auctions = auctions + e.auctions
        if e.left and e.left < SOON then expiring = expiring + 1 end
    end
    for _, f in ipairs(FILTERS) do
        local b = self.filters[f]
        b:SetText(L["AHW_FILTER_" .. f] .. "  " .. Kit.Paint(counts[f], C.dim))
        b:FitText(70)
        b:SetActive(state.filter == f)
    end
    self:LayoutTiles()
    self.tiles[1].value:SetText(Kit.MoneyIcons(listed))
    self.tiles[2].value:SetText(Kit.Number(auctions))
    self.tiles[3].value:SetText(Kit.Number(state.list.undercut))
    self.tiles[3].value:SetTextColor(unpack(state.list.undercut > 0 and C.warn or C.text))
    self.tiles[4].value:SetText(Kit.Number(expiring))
    self.tiles[4].value:SetTextColor(unpack(expiring > 0 and C.bad or C.text))

    local shown = {}
    for _, e in ipairs(items) do
        if MATCH[state.filter](e) then shown[#shown + 1] = e end
    end
    self.table:SetData(shown)
    if not state.list.at then
        self.empty:SetText(L.AHW_AUCTIONS_LOADING)
    elseif #shown == 0 then
        self.empty:SetText(#items == 0 and L.AHW_AUCTIONS_NONE or L.AHW_AUCTIONS_NONE_HERE)
    else
        self.empty:SetText("")
    end

    local nextOne = NextUndercut()
    local left = 0
    for _, e in ipairs(items) do
        if (e.action == "REPOST" or e.action == "CANCEL") and #AuctionIDs(e) > 0 then left = left + 1 end
    end
    self.cancelNext:SetEnabled(nextOne ~= nil)
    self.cancelNext:SetText(left > 0 and L.AHW_CANCEL_NEXT_N:format(left) or L.AHW_CANCEL_NEXT)
    local sel = self:Selected()
    self.repost:SetEnabled(sel ~= nil and not ns.Repost:Has(sel.key))
    if nextOne and (self.status:GetText() or "") == "" then
        Status(L.AHW_NEXT_UNDERCUT:format(Util.NamedLink(nextOne.key) or nextOne.key, Kit.Money(nextOne.unit),
            Kit.Money(nextOne.lowest or 0)))
    end
end

function Page:OnShow(arg)
    if type(arg) == "table" and arg.key then
        for _, e in ipairs(ns.Auctions:List().items) do
            if e.key == arg.key then state.selected = Id(e) break end
        end
        state.filter = "ALL"
    end
    Query:Run("owned", function()
        C_AuctionHouse.QueryOwnedAuctions({ { sortOrder = Enum.AuctionHouseSortOrder.Name, reverseSort = false } })
    end)
end

function Page:Badge()
    return ns.Auctions:List().undercut
end

AHWindow:Register(Page)
ns.AHAuctionsPage = Page
