-- Auction Coach - Auction House window: Shopping.
--
-- The shopping list (Data/Shopping.lua) by group, with what you need, what
-- you have across characters, your max price and the lowest price now.
-- Buy opens the item on the Buy page with the quantity filled in.

local _, ns = ...
local L, Util = ns.L, ns.Util
local Kit = ns.AHKit
local C = Kit.C
local AHWindow = ns.AHWindow

local Page = { id = "shopping", title = L.AHW_PAGE_SHOPPING }

local LISTS_W = 210
local ALL = {}

local state = { group = ALL, selected = nil, groups = {}, items = {} }

local STATUS = {
    BUY = { L.AHW_SHOP_BUY, C.good },
    OLD = { L.AHW_SHOP_OLD, C.dim },
    WAIT = { L.AHW_SHOP_WAIT, C.warn },
    UNKNOWN = { L.AHW_SHOP_UNKNOWN, C.faint },
}

local function GroupName(note)
    if ns.ShoppingEditor and ns.ShoppingEditor.GroupName then return ns.ShoppingEditor.GroupName(note) end
    return note or L.AHW_SHOP_UNGROUPED
end

local function Need(item)
    local need = item.need
    if not need then return nil end
    local have = ns.Inventory:GetCount(item.key)
    return math.max(0, need - have), have
end

function Page:Create(frame, foot)
    self.frame = frame
    local title = Kit.Text(frame, "gold")
    title:SetPoint("TOPLEFT", 12, -14)
    title:SetText(L.AHW_SHOP_LISTS)
    self.lists = Kit.Table(frame, {
        noHeader = true, rowHeight = 36,
        columns = { { id = "name" }, { id = "n", width = 40, align = "RIGHT" } },
        cell = function(g, col)
            local on = state.group == g
            if col == "n" then return g.buy > 0 and tostring(g.buy) or "", C.good end
            return g.name, on and C.gold or C.text
        end,
        isSelected = function(g) return state.group == g end,
        onClick = function(g)
            state.group = g
            state.selected = nil
            Page:Refresh()
        end,
    })
    self.lists:SetPoint("TOPLEFT", 0, -36)
    self.lists:SetPoint("BOTTOMLEFT", 0, 76)
    self.lists:SetWidth(LISTS_W)
    local line = Kit.VLine(frame, C.line)
    line:SetPoint("TOPLEFT", LISTS_W, 0)
    line:SetPoint("BOTTOMLEFT", LISTS_W, 0)
    local new = Kit.Button(frame, L.AHW_SHOP_NEW, LISTS_W - 24, 26)
    new:SetPoint("BOTTOMLEFT", 12, 42)
    new:SetScript("OnClick", function() if ns.ShoppingEditor then ns.ShoppingEditor:AddNew() end end)
    Kit.Tip(new, L.AHW_SHOP_NEW, L.AHW_SHOP_NEW_TIP)
    local edit = Kit.Button(frame, L.AHW_SHOP_EDIT, LISTS_W - 24, 26)
    edit:SetPoint("BOTTOMLEFT", 12, 10)
    edit:SetScript("OnClick", function()
        if not ns.ShoppingEditor then return end
        if state.selected then ns.ShoppingEditor:Edit(state.selected) else ns.ShoppingEditor:AddNew() end
    end)

    self.heading = Kit.Text(frame, "title")
    self.heading:SetPoint("TOPLEFT", LISTS_W + 14, -14)
    self.sub = Kit.Text(frame, "small", C.dim)
    self.sub:SetPoint("LEFT", self.heading, "RIGHT", 10, -1)

    self.table = Kit.Table(frame, {
        rowHeight = 28,
        columns = {
            { id = "name", title = L.AHW_COL_ITEM },
            { id = "need", title = L.AHW_COL_NEED, width = 60, align = "RIGHT" },
            { id = "have", title = L.AHW_COL_HAVE, width = 60, align = "RIGHT" },
            { id = "max", title = L.AHW_COL_MAX, width = 90, align = "RIGHT" },
            { id = "lowest", title = L.AHW_COL_LOWEST, width = 90, align = "RIGHT" },
            { id = "status", title = L.AHW_COL_STATUS, width = 150 },
        },
        icon = function(item)
            local itemID = Util.ItemIDFromKey(item.key)
            return itemID and ns.Compat.GetItemIconByID(itemID) or "Interface\\Icons\\INV_Box_PetCarrier_01"
        end,
        cell = function(item, col)
            if col == "name" then
                local name = Util.NamedLink(item.key)
                if not name then return L.ITEM_LOADING end
                local star = Kit.QualityMarkup(Util.ItemIDFromKey(item.key))
                return star and (name .. " " .. star) or name
            end
            local left, have = Need(item)
            if col == "need" then return item.need and Kit.Number(item.need) or "-", item.need and C.text or C.faint end
            if col == "have" then return have and Kit.Number(have) or Kit.Number(ns.Inventory:GetCount(item.key)), C.dim end
            if col == "max" then return Kit.Money(item.max) end
            if col == "lowest" then return item.lowest and Kit.Money(item.lowest) or "-", C.dim end
            if col == "status" then
                if left == 0 then return L.AHW_SHOP_ENOUGH, C.dim end
                local s = STATUS[item.status] or STATUS.UNKNOWN
                if item.status == "WAIT" and item.lowest and item.max > 0 then
                    return L.AHW_SHOP_WAIT_PCT:format(math.floor((item.lowest / item.max - 1) * 100 + 0.5)), s[2]
                end
                return s[1], s[2]
            end
        end,
        isSelected = function(item) return state.selected == item.key end,
        onClick = function(item, button, rowFrame)
            state.selected = item.key
            if button == "RightButton" and ns.ShoppingEditor and ns.ShoppingEditor.RowMenu then
                ns.ShoppingEditor:RowMenu(rowFrame, item)
            end
            Page:Refresh()
        end,
        onEnter = function(item, rowFrame)
            local link = ns.db.links[item.key]
            if not link then return end
            GameTooltip:SetOwner(rowFrame, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(link)
            GameTooltip:Show()
        end,
        action = {
            width = 60,
            text = function(item)
                local left = Need(item)
                if left == 0 then return nil end
                return L.AHW_BUY
            end,
            onClick = function(item) Page:Open(item) end,
        },
    })
    self.table:SetPoint("TOPLEFT", LISTS_W + 1, -40)
    self.table:SetPoint("BOTTOMRIGHT")
    self.empty = Kit.Text(frame, "body", C.dim, "CENTER")
    self.empty:SetPoint("CENTER", self.table, "CENTER", 0, 10)
    self.empty:SetWidth(380)

    self.status = Kit.Text(foot, "small", C.dim)
    self.status:SetPoint("LEFT", 12, 0)
    self.status:SetPoint("RIGHT", -470, 0)
    self.status:SetText(L.AHW_SHOP_HAVE_NOTE)
    self.status:SetWordWrap(false)
    self.buyNext = Kit.Button(foot, L.AHW_SHOP_BUY_NEXT, 210, 28, "primary")
    self.buyNext:SetPoint("RIGHT", -12, 0)
    self.buyNext:SetScript("OnClick", function()
        for _, item in ipairs(state.items) do
            local left = Need(item)
            if item.status == "BUY" and left ~= 0 then return Page:Open(item) end
        end
    end)
    self.total = Kit.Text(foot, "small", C.dim, "RIGHT")
    self.total:SetPoint("RIGHT", self.buyNext, "LEFT", -12, 0)
end

function Page:Open(item)
    local left = Need(item)
    AHWindow:Show("buy", { key = item.key, quantity = left or 1, from = "shopping" })
end

-- Back from the Buy page after a purchase: say what was bought.
function Page:OnShow(arg)
    if not self.status then return end
    if type(arg) == "table" and arg.message then
        AHWindow:Status(self.status, arg.message, C.good)
    else
        AHWindow:Status(self.status, L.AHW_SHOP_HAVE_NOTE)
    end
end

function Page:Refresh()
    if not self.frame then return end
    local all = ns.Shopping:Items()
    local groups = ns.Shopping.Groups(all)
    wipe(state.groups)
    ALL.name, ALL.items, ALL.buy = L.AHW_SHOP_ALL, all, 0
    state.groups[1] = ALL
    local found = state.group == ALL
    for _, g in ipairs(groups) do
        g.name = GroupName(g.note)
        g.buy = 0
        for _, item in ipairs(g.items) do
            if item.status == "BUY" and Need(item) ~= 0 then g.buy = g.buy + 1 end
        end
        ALL.buy = ALL.buy + g.buy
        state.groups[#state.groups + 1] = g
        if state.group ~= ALL and state.group.note == g.note then
            state.group = g
            found = true
        end
    end
    if not found then state.group = ALL end
    self.lists:SetData(state.groups)

    state.items = state.group.items or {}
    self.table:SetData(state.items)
    self.heading:SetText(state.group.name)
    self.sub:SetText(L.AHW_SHOP_SUB:format(#state.items, state.group.buy))
    self.empty:SetText(#all == 0 and L.AHW_SHOP_EMPTY or "")

    local cost, n = 0, 0
    for _, item in ipairs(state.items) do
        local left = Need(item)
        if item.status == "BUY" and left ~= 0 and item.lowest then
            cost = cost + item.lowest * (left or 1)
            n = n + 1
        end
    end
    self.total:SetText(n > 0 and L.AHW_SHOP_TOTAL:format(Kit.MoneyIcons(cost)) or "")
    self.buyNext:SetEnabled(n > 0)
    self.buyNext:SetText(n > 0 and L.AHW_SHOP_BUY_NEXT_N:format(n) or L.AHW_SHOP_BUY_NEXT)
end

function Page:Badge()
    local n = 0
    for _, item in ipairs(ns.Shopping:Items()) do
        if item.status == "BUY" and Need(item) ~= 0 then n = n + 1 end
    end
    return n
end

AHWindow:Register(Page)
ns.AHShoppingPage = Page
