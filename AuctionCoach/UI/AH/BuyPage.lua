-- Auction Coach - Auction House window: Buy.
--
-- Search (with recent searches and favourites), categories down the left,
-- results with the coach's verdict, and a panel on the right with the
-- item's listings and a Buy button. Buying works as on Blizzard's window:
-- commodities are quoted first (Buy, then Confirm), other items are bought
-- one auction per click.

local _, ns = ...
local L, Util = ns.L, ns.Util
local Kit = ns.AHKit
local C = Kit.C
local AHWindow = ns.AHWindow
local Query = AHWindow.Query

local Page = { id = "buy", title = L.AHW_PAGE_BUY }

local CATS_W, SIDE_W = 150, 240
local HIST_BARS, HIST_BAR_W, HIST_GAP, HIST_H = 14, 13, 2, 28
local RECENT_MAX = 6

local SORTS = {
    { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false },
    { sortOrder = Enum.AuctionHouseSortOrder.Name, reverseSort = false },
}

local state = {
    text = "",
    cat = nil,          -- selected category row
    expanded = nil,     -- top category index shown open
    results = {},
    selected = nil,     -- a results row
    commodity = {},     -- listing rows for the selected commodity
    items = {},         -- listing rows for the selected item
    pickedAuction = nil,
    quantity = 1,
    buy = nil,          -- { stage = "quote" | "confirm" | "buying", itemID, quantity, total, unit }
    searching = false,
}

-- ---------------------------------------------------------------------
-- Item facts
-- ---------------------------------------------------------------------

local function SameItemKey(a, b)
    return a and b and a.itemID == b.itemID and (a.itemLevel or 0) == (b.itemLevel or 0)
        and (a.itemSuffix or 0) == (b.itemSuffix or 0) and (a.battlePetSpeciesID or 0) == (b.battlePetSpeciesID or 0)
end

-- Auction Coach's own key for an AH item key, when it has one. Gear needs
-- its bonus IDs, which browse results don't give.
local function CoachKey(itemKey, info)
    if (itemKey.battlePetSpeciesID or 0) > 0 then
        return "p:" .. itemKey.battlePetSpeciesID .. ":" .. (itemKey.itemLevel or 1)
    end
    if info and info.isEquipment then return nil end
    return Util.SimpleItemKey(itemKey.itemID)
end

-- Deal / Fair / Pricey / Pushed for a price against the usual price.
local function Verdict(key, minPrice)
    local price = key and ns.Prices:Get(key)
    if not price or not minPrice or minPrice <= 0 then return nil end
    local usual = price.usualMin or price.historical or price.value
    if not usual or usual <= 0 then return nil end
    local probe = {}
    for k, v in pairs(price) do probe[k] = v end
    probe.min, probe.minAt = minPrice, Util.Now()
    local vs = minPrice / usual - 1
    local verdict
    if ns.Rules.Pushed(probe) then
        verdict = "PUSHED"
    elseif vs <= -0.1 then
        verdict = "DEAL"
    elseif vs >= 0.2 then
        verdict = "PRICEY"
    else
        verdict = "FAIR"
    end
    return { verdict = verdict, vs = vs, usual = usual, price = price }
end
Page.Verdict = Verdict

local VERDICT_COLORS = { DEAL = C.good, FAIR = C.text, PRICEY = C.warn, PUSHED = C.bad }
local VERDICT_ORDER = { DEAL = 1, FAIR = 2, PRICEY = 3, PUSHED = 4 }

local function Row(itemKey, minPrice, total, own)
    local info = C_AuctionHouse.GetItemKeyInfo(itemKey)
    local key = CoachKey(itemKey, info)
    local row = {
        itemKey = itemKey, minPrice = minPrice, total = total, own = own, info = info, key = key,
    }
    row.v = Verdict(key, minPrice)
    return row
end

local function Name(row)
    local info = row.info or C_AuctionHouse.GetItemKeyInfo(row.itemKey)
    row.info = info
    if not info then return L.ITEM_LOADING, C.dim end
    local name = info.itemName or ""
    if (row.itemKey.itemLevel or 0) > 0 and info.isEquipment then
        name = name .. " (" .. row.itemKey.itemLevel .. ")"
    end
    local star = not info.isPet and Kit.QualityMarkup(row.itemKey.itemID)
    if star then name = name .. " " .. star end
    local q = info.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[info.quality]
    return name, q and { q.r, q.g, q.b, 1 } or C.text
end

local function ItemLink(row)
    local info = row.info
    if info and info.battlePetLink then return info.battlePetLink end
    local _, link = ns.Compat.GetItemInfo(row.itemKey.itemID)
    return link
end

-- ---------------------------------------------------------------------
-- Searching
-- ---------------------------------------------------------------------

local function Recent()
    local s = ns.db.settings
    s.ahRecent = s.ahRecent or {}
    return s.ahRecent
end

local function Remember(text)
    if not text or text == "" then return end
    local list = Recent()
    for i = #list, 1, -1 do
        if list[i]:lower() == text:lower() then table.remove(list, i) end
    end
    table.insert(list, 1, text)
    for i = #list, RECENT_MAX + 1, -1 do list[i] = nil end
end

-- ---------------------------------------------------------------------
-- Filters: rarity (sent with the search, so hidden ones never load, and
-- also hidden from favourites), usable only and current expansion only.
-- ---------------------------------------------------------------------

local QUALITIES = {
    { q = 0, f = "PoorQuality" }, { q = 1, f = "CommonQuality" }, { q = 2, f = "UncommonQuality" },
    { q = 3, f = "RareQuality" }, { q = 4, f = "EpicQuality" }, { q = 5, f = "LegendaryQuality" },
    { q = 6, f = "ArtifactQuality" },
}

local function Filters()
    local s = ns.db.settings
    s.ahBuyFilters = s.ahBuyFilters or {}
    s.ahBuyFilters.hidden = s.ahBuyFilters.hidden or {}
    return s.ahBuyFilters
end

local function QueryFilters()
    local F = Enum.AuctionHouseFilter
    if not F then return {} end
    local f = Filters()
    local out, anyHidden = {}, false
    for _, quality in ipairs(QUALITIES) do
        if f.hidden[quality.q] then
            anyHidden = true
        elseif F[quality.f] then
            out[#out + 1] = F[quality.f]
        end
    end
    if not anyHidden then out = {} end
    if f.usable and F.UsableOnly then out[#out + 1] = F.UsableOnly end
    if f.current and F.CurrentExpansionOnly then out[#out + 1] = F.CurrentExpansionOnly end
    return out
end

local function ActiveFilters()
    local f, n = Filters(), 0
    for _, quality in ipairs(QUALITIES) do
        if f.hidden[quality.q] then n = n + 1 end
    end
    if f.usable then n = n + 1 end
    if f.current then n = n + 1 end
    return n
end

-- Results without the hidden rarities.
local function Shown()
    local hidden = Filters().hidden
    if next(hidden) == nil then return state.results end
    local out = {}
    for _, row in ipairs(state.results) do
        local info = row.info or C_AuctionHouse.GetItemKeyInfo(row.itemKey)
        row.info = info
        if not (info and info.quality and hidden[info.quality]) then out[#out + 1] = row end
    end
    return out
end

local function QualityName(q)
    local name = _G["ITEM_QUALITY" .. q .. "_DESC"] or tostring(q)
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    return color and color.hex and (color.hex .. name .. "|r") or name
end

local function ClearDetail()
    if state.buy and state.buy.stage ~= "buying" then pcall(C_AuctionHouse.CancelCommoditiesPurchase) end
    state.selected, state.buy, state.pickedAuction = nil, nil, nil
    wipe(state.commodity)
    wipe(state.items)
end

-- The WoW Token is bought on Blizzard's own token screen, which addons
-- can't drive: show its price, and a button to buy it there.
function Page:ShowToken(cat)
    ClearDetail()
    wipe(state.results)
    state.cat, state.token, state.searching = cat, true, false
    if C_WowTokenPublic and C_WowTokenPublic.UpdateMarketPrice then pcall(C_WowTokenPublic.UpdateMarketPrice) end
    AHWindow:Status(self.status, "")
    self:Refresh()
end

function Page:BuyTokenInBlizzard()
    AHWindow:ShowBlizzard()
    local modes = AuctionHouseFrameDisplayMode
    local mode = modes and (modes.WoWTokenBuy or modes.WowTokenBuy)
    if mode and AuctionHouseFrame and AuctionHouseFrame.SetDisplayMode then
        pcall(AuctionHouseFrame.SetDisplayMode, AuctionHouseFrame, mode)
    end
end

ns.Events:On("TOKEN_MARKET_PRICE_UPDATED", function()
    if state.token and Page.frame and Page.frame:IsVisible() then Page:RefreshSide() end
end)

function Page:Search(text, cat)
    state.text = text or ""
    state.cat = cat
    state.token = nil
    ClearDetail()
    wipe(state.results)
    state.searching = true
    Remember(state.text)
    local classFilters = cat and cat.filters or {}
    local filters = QueryFilters()
    state.searched = true
    Query:Run("browse", function()
        C_AuctionHouse.SendBrowseQuery({
            searchString = state.text, sorts = SORTS, filters = filters, itemClassFilters = classFilters,
        })
    end)
    AHWindow:Status(self.status, L.AHW_SEARCHING)
    self:Refresh()
end

function Page:Favourites()
    ClearDetail()
    wipe(state.results)
    state.searching, state.token = true, nil
    Query:Run("browse", function() C_AuctionHouse.SearchForFavorites(SORTS) end)
    AHWindow:Status(self.status, L.AHW_SEARCHING)
    self:Refresh()
end

local function SearchListings(row)
    local itemKey = row.itemKey
    Query:Run("listings", function()
        C_AuctionHouse.SendSearchQuery(itemKey, SORTS, true)
    end)
end

function Page:Select(row)
    if state.selected ~= row then
        ClearDetail()
        state.selected = row
        state.quantity = row.wantQuantity or 1
        state.qtyShown = nil
        state.returnTo = nil
    end
    SearchListings(row)
    self:Refresh()
end

-- Opens one item straight away, from another page: arg = { key, quantity,
-- from }. With from, buying it goes back to that page once enough is bought.
function Page:OpenItem(key, quantity, from)
    local itemKey
    local species, level = key:match("^p:(%d+):(%d+)")
    if species then
        itemKey = C_AuctionHouse.MakeItemKey(Util.PET_CAGE_ITEM_ID, tonumber(level), 0, tonumber(species))
    else
        local itemID = Util.ItemIDFromKey(key)
        if not itemID then return end
        local level2 = 0
        local link = ns.db.links[key]
        if link and key:find(":b") then level2 = ns.Compat.GetDetailedItemLevelInfo(link) or 0 end
        itemKey = C_AuctionHouse.MakeItemKey(itemID, level2)
    end
    wipe(state.results)
    state.token = nil
    local price = ns.Prices:Get(key)
    local row = Row(itemKey, price and price.min or 0, 0, false)
    row.key = row.key or key
    row.v = Verdict(row.key, row.minPrice)
    row.wantQuantity = quantity
    state.results[1] = row
    state.searching = false
    ClearDetail()
    self:Select(row)
    state.returnTo = from
end

local function OnBrowse(added)
    local list = added or C_AuctionHouse.GetBrowseResults() or {}
    if not added then wipe(state.results) end
    for _, r in ipairs(list) do
        state.results[#state.results + 1] = Row(r.itemKey, r.minPrice, r.totalQuantity, r.containsOwnerItem)
    end
    state.searching = false
    if Page.frame and Page.frame:IsVisible() then
        AHWindow:Status(Page.status, #state.results == 0 and L.AHW_NO_RESULTS
            or L.AHW_RESULTS:format(#state.results))
        Page:Refresh()
    end
end

ns.Events:On("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", function() OnBrowse(nil) end)
ns.Events:On("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", function(_, added) OnBrowse(added) end)
ns.Events:On("AUCTION_HOUSE_BROWSE_FAILURE", function()
    state.searching = false
    if Page.status then AHWindow:Status(Page.status, L.AHW_SEARCH_FAILED, C.bad) end
end)

ns.Events:On("COMMODITY_SEARCH_RESULTS_UPDATED", function(_, itemID)
    local row = state.selected
    if not row or row.itemKey.itemID ~= itemID then return end
    wipe(state.commodity)
    local n = C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0
    for i = 1, n do
        local info = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
        if info and info.unitPrice then
            state.commodity[#state.commodity + 1] = {
                price = info.unitPrice, quantity = info.quantity or 0,
                own = info.containsOwnerItem and (info.numOwnerItems or 0) or 0,
            }
        end
    end
    row.isCommodity = true
    if state.commodity[1] then
        row.minPrice = state.commodity[1].price
        row.v = Verdict(row.key, row.minPrice)
    end
    if Page.frame and Page.frame:IsVisible() then Page:Refresh() end
end)

ns.Events:On("ITEM_SEARCH_RESULTS_UPDATED", function(_, itemKey)
    local row = state.selected
    if not row or not SameItemKey(row.itemKey, itemKey) then return end
    wipe(state.items)
    local n = C_AuctionHouse.GetNumItemSearchResults(itemKey) or 0
    for i = 1, n do
        local info = C_AuctionHouse.GetItemSearchResultInfo(itemKey, i)
        if info and info.auctionID then
            local ilvl = info.itemLink and ns.Compat.GetDetailedItemLevelInfo(info.itemLink)
            state.items[#state.items + 1] = {
                auctionID = info.auctionID, price = info.buyoutAmount, bid = info.bidAmount or info.minBid,
                quantity = info.quantity or 1, link = info.itemLink, ilvl = ilvl,
                own = info.containsOwnerItem,
            }
        end
    end
    row.isCommodity = false
    local cheapest
    for _, item in ipairs(state.items) do
        if item.price and not item.own and (not cheapest or item.price < cheapest.price) then cheapest = item end
    end
    if not state.pickedAuction or not tContains(state.items, state.pickedAuction) then
        state.pickedAuction = cheapest
    end
    if cheapest then
        row.minPrice = cheapest.price
        row.v = Verdict(row.key, row.minPrice)
    end
    if Page.frame and Page.frame:IsVisible() then Page:Refresh() end
end)

-- ---------------------------------------------------------------------
-- Buying
-- ---------------------------------------------------------------------

-- What quantity units cost from the cheapest commodity listings, and the
-- most that can be bought.
local function CommodityTotal(quantity)
    local left, total, available = quantity, 0, 0
    for _, r in ipairs(state.commodity) do
        local others = r.quantity - r.own
        available = available + others
        if left > 0 and others > 0 then
            local take = math.min(left, others)
            total = total + take * r.price
            left = left - take
        end
    end
    return total, available, left > 0
end

function Page:Buy()
    local row = state.selected
    if not row then return end
    if row.isCommodity then
        local b = state.buy
        if b and b.stage == "confirm" then
            b.stage = "buying"
            C_AuctionHouse.ConfirmCommoditiesPurchase(b.itemID, b.quantity)
            AHWindow:Status(self.status, L.AHW_BUYING)
        elseif not b then
            local quantity = math.max(1, tonumber(state.quantity) or 1)
            local expected = CommodityTotal(quantity)
            state.buy = { stage = "quote", itemID = row.itemKey.itemID, quantity = quantity, expected = expected,
                          key = row.key }
            C_AuctionHouse.StartCommoditiesPurchase(row.itemKey.itemID, quantity)
            AHWindow:Status(self.status, L.AHW_QUOTING)
        end
    else
        local a = state.pickedAuction
        if not a or not a.price or a.own then return end
        if GetMoney() < a.price then
            return AHWindow:Status(self.status, L.AHW_NOT_ENOUGH_GOLD, C.bad)
        end
        state.buy = { stage = "buying", auctionID = a.auctionID, key = row.key, quantity = a.quantity or 1 }
        C_AuctionHouse.PlaceBid(a.auctionID, a.price)
        AHWindow:Status(self.status, L.AHW_BUYING)
    end
    self:Refresh()
end

function Page:CancelBuy()
    if state.buy and state.buy.stage ~= "buying" then pcall(C_AuctionHouse.CancelCommoditiesPurchase) end
    state.buy = nil
    AHWindow:Status(self.status, "")
    self:Refresh()
end

ns.Events:On("COMMODITY_PRICE_UPDATED", function(_, unit, total)
    local b = state.buy
    if not b or b.stage ~= "quote" then return end
    b.stage, b.unit, b.total = "confirm", unit, total
    if Page.status then
        if b.expected and b.expected > 0 and total > b.expected * 1.1 then
            AHWindow:Status(Page.status, L.AHW_QUOTE_HIGHER:format(Kit.MoneyIcons(total), Kit.MoneyIcons(b.expected)), C.warn)
        else
            AHWindow:Status(Page.status, L.AHW_QUOTE:format(Kit.MoneyIcons(total)), C.gold)
        end
    end
    Page:Refresh()
end)

ns.Events:On("COMMODITY_PRICE_UNAVAILABLE", function()
    if not state.buy then return end
    state.buy = nil
    if Page.status then AHWindow:Status(Page.status, L.AHW_PRICE_GONE, C.bad) end
    Page:Refresh()
end)

-- After a purchase: count it as in the mailbox, and when the item was
-- opened from another page (Shopping), go back there once enough is bought.
local function AfterPurchase(b, message)
    if not b then return end
    if ns.Inventory and ns.Inventory.AddBought then ns.Inventory:AddBought(b.key, b.quantity or 1) end
    local back, row = state.returnTo, state.selected
    if not back then return end
    if row and row.isCommodity == false and row.wantQuantity then
        -- Gear and pets: one listing per click, back when all are bought.
        row.wantQuantity = row.wantQuantity - (b.quantity or 1)
        if row.wantQuantity > 0 then return end
    end
    state.returnTo = nil
    C_Timer.After(0.5, function()
        if AHWindow:IsShown() and AHWindow:Current() == "buy" then
            AHWindow:Show(back, { message = message })
        end
    end)
end

local function BoughtText(n)
    local row = state.selected
    local name = row and Name(row) or ""
    return L.AHW_BOUGHT_ITEM:format(n or 1, name)
end

ns.Events:On("COMMODITY_PURCHASE_SUCCEEDED", function()
    local b = state.buy
    state.buy = nil
    if Page.status and b then AHWindow:Status(Page.status, L.AHW_BOUGHT:format(b.quantity or 0), C.good) end
    if state.selected then SearchListings(state.selected) end
    AfterPurchase(b, b and BoughtText(b.quantity))
    Page:Refresh()
end)

ns.Events:On("COMMODITY_PURCHASE_FAILED", function()
    state.buy = nil
    if Page.status then AHWindow:Status(Page.status, L.AHW_BUY_FAILED, C.bad) end
    Page:Refresh()
end)

ns.Events:On("AUCTION_HOUSE_PURCHASE_COMPLETED", function(_, auctionID)
    local b = state.buy
    if not b or b.auctionID ~= auctionID then return end
    state.buy = nil
    if Page.status then AHWindow:Status(Page.status, L.AHW_BOUGHT_ONE, C.good) end
    if state.selected then SearchListings(state.selected) end
    AfterPurchase(b, BoughtText(b.quantity))
    Page:Refresh()
end)

ns.Events:On("AUCTION_HOUSE_CLOSED", function()
    ClearDetail()
    wipe(state.results)
end)

-- ---------------------------------------------------------------------
-- Categories
-- ---------------------------------------------------------------------

local categories

local function BuildCategories()
    categories = {}
    if type(AuctionCategories) == "table" then
        for i, cat in ipairs(AuctionCategories) do
            if cat.name then
                -- The WoW Token has no item filters: Blizzard shows its own
                -- token screen for it.
                local token = (cat.flags and cat.flags.WOW_TOKEN_FLAG) or (TOKEN_FILTER_LABEL and cat.name == TOKEN_FILTER_LABEL)
                categories[#categories + 1] = {
                    name = cat.name, filters = cat.filters or {}, top = i,
                    subs = (not token) and cat.subCategories or nil, token = token and true or nil,
                }
            end
        end
    end
    if #categories == 0 then
        for _, id in pairs(Enum.ItemClass or {}) do
            local name = C_Item and C_Item.GetItemClassInfo and C_Item.GetItemClassInfo(id)
            if name and name ~= "" then
                categories[#categories + 1] = { name = name, filters = { { classID = id } }, top = id }
            end
        end
        table.sort(categories, function(a, b) return a.name < b.name end)
    end
end

local function CategoryRows()
    if not categories then BuildCategories() end
    local rows = {}
    for i, cat in ipairs(categories) do
        cat.index = i
        rows[#rows + 1] = cat
        if state.expanded == i and cat.subs then
            for _, sub in ipairs(cat.subs) do
                rows[#rows + 1] = { name = sub.name, filters = sub.filters or cat.filters, parent = i, sub = true }
            end
        end
    end
    return rows
end

-- ---------------------------------------------------------------------
-- Building the page
-- ---------------------------------------------------------------------

local function StatLine(parent, anchor, label)
    local l = Kit.Text(parent, "small", C.dim)
    l:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -6)
    l:SetText(label)
    local v = Kit.Text(parent, "small", C.text, "RIGHT")
    v:SetPoint("RIGHT", parent, "RIGHT", -12, 0)
    v:SetPoint("TOP", l, "TOP", 0, 0)
    return l, v
end

function Page:Create(frame, foot)
    self.frame = frame

    -- Search row.
    local star = Kit.Button(frame, "", 30, 28)
    star:SetPoint("TOPLEFT", 12, -10)
    local starTex = star:CreateTexture(nil, "OVERLAY")
    starTex:SetSize(16, 16)
    starTex:SetPoint("CENTER")
    starTex:SetAtlas("auctionhouse-icon-favorite")
    star:SetScript("OnClick", function() Page:Favourites() end)
    Kit.Tip(star, L.AHW_FAVOURITES, L.AHW_FAVOURITES_TIP)

    local search = Kit.Button(frame, L.AHW_SEARCH, 90, 28, "primary")
    search:SetPoint("TOPRIGHT", -12, -10)
    self.filterButton = Kit.Button(frame, L.AHW_FILTERS, 96, 28)
    self.filterButton:SetPoint("RIGHT", search, "LEFT", -8, 0)
    self.filterButton:SetScript("OnClick", function(b) Page:FilterMenu(b) end)
    Kit.Tip(self.filterButton, L.AHW_FILTERS, L.AHW_FILTERS_TIP)
    self.box = Kit.Input(frame, 200, 28, function(box) Page:Search(box:GetText(), state.cat) end)
    self.box:SetPoint("LEFT", star, "RIGHT", 8, 0)
    self.box:SetPoint("RIGHT", self.filterButton, "LEFT", -8, 0)
    self.box:SetHint(L.AHW_SEARCH_HINT)
    search:SetScript("OnClick", function() Page:Search(Page.box:GetText(), state.cat) end)

    -- Recent searches.
    local recentLabel = Kit.Text(frame, "small", C.dim)
    recentLabel:SetPoint("TOPLEFT", star, "BOTTOMLEFT", 0, -10)
    recentLabel:SetText(L.AHW_RECENT)
    self.chips = {}
    for i = 1, RECENT_MAX do
        local chip = Kit.Button(frame, "", 60, 20)
        chip.label:SetFontObject("GameFontHighlightSmall")
        chip:SetScript("OnClick", function(b)
            Page.box:SetText(b.query)
            Page:Search(b.query, state.cat)
        end)
        chip:Hide()
        self.chips[i] = chip
    end
    self.recentLabel = recentLabel

    local line = Kit.HLine(frame, C.line)
    line:SetPoint("TOPLEFT", 0, -72)
    line:SetPoint("TOPRIGHT", 0, -72)

    -- Categories.
    self.cats = Kit.Table(frame, {
        noHeader = true, rowHeight = 24,
        columns = { { id = "name" }, { id = "mark", width = 26, align = "RIGHT" } },
        cell = function(cat, col)
            if col == "mark" then
                if cat.sub or not cat.subs then return "" end
                return state.expanded == cat.index and "-" or "+", C.faint
            end
            local on = state.cat == cat
            if cat.sub then return "   " .. cat.name, on and C.gold or C.dim end
            return cat.name, on and C.gold or C.text
        end,
        isSelected = function(cat) return state.cat == cat end,
        onClick = function(cat)
            if not cat.sub then
                -- Clicking the open category closes it.
                if state.expanded == cat.index then
                    state.expanded = nil
                else
                    state.expanded = cat.index
                end
            end
            if cat.token then return Page:ShowToken(cat) end
            Page:Search(Page.box:GetText(), cat)
        end,
    })
    self.cats:SetPoint("TOPLEFT", 0, -73)
    self.cats:SetPoint("BOTTOMLEFT", 0, 0)
    self.cats:SetWidth(CATS_W)
    local catLine = Kit.VLine(frame, C.line)
    catLine:SetPoint("TOPLEFT", CATS_W, -73)
    catLine:SetPoint("BOTTOMLEFT", CATS_W, 0)

    -- Side panel.
    local side = CreateFrame("Frame", nil, frame)
    side:SetPoint("TOPRIGHT", 0, -73)
    side:SetPoint("BOTTOMRIGHT")
    side:SetWidth(SIDE_W)
    self.side = side
    local sideLine = Kit.VLine(frame, C.line)
    sideLine:SetPoint("TOPRIGHT", -SIDE_W, -73)
    sideLine:SetPoint("BOTTOMRIGHT", -SIDE_W, 0)

    -- Results.
    self.results = Kit.Table(frame, {
        rowHeight = 26,
        columns = {
            { id = "name", title = L.AHW_COL_ITEM },
            { id = "price", title = L.AHW_COL_LOWEST, width = 84, align = "RIGHT" },
            { id = "vs", title = L.AHW_COL_VS, width = 66, align = "RIGHT" },
            { id = "listed", title = L.AHW_COL_LISTED, width = 62, align = "RIGHT" },
            { id = "sales", title = L.AHW_COL_PER_DAY, width = 58, align = "RIGHT" },
            { id = "verdict", title = L.AHW_COL_COACH, width = 62 },
        },
        -- Click a title to sort by it, again to flip the order.
        sorts = {
            name = function(row) local n = Name(row) return n and n:lower() end,
            price = function(row) return row.minPrice and row.minPrice > 0 and row.minPrice or nil end,
            vs = function(row) return row.v and row.v.vs end,
            listed = function(row) return row.total and row.total > 0 and row.total or nil end,
            sales = function(row) return row.v and row.v.price.salesPerDay end,
            verdict = function(row) return row.v and VERDICT_ORDER[row.v.verdict] end,
        },
        sortDesc = { listed = true, sales = true },
        icon = function(row) return row.info and row.info.iconFileID end,
        cell = function(row, col)
            if col == "name" then return Name(row) end
            if col == "price" then return row.minPrice and row.minPrice > 0 and Kit.Money(row.minPrice) or "-" end
            if col == "listed" then return row.total and row.total > 0 and Kit.Number(row.total) or "-" end
            local v = row.v
            if col == "vs" then
                if not v then return "-", C.faint end
                local pct = math.floor(v.vs * 100 + (v.vs >= 0 and 0.5 or -0.5))
                return (pct > 0 and "+" or "") .. pct .. "%", VERDICT_COLORS[v.verdict]
            end
            if col == "sales" then
                local spd = v and v.price.salesPerDay
                return spd and Kit.Number(spd) or "-", spd and C.text or C.faint
            end
            if col == "verdict" then
                if not v then return "", nil end
                return L["AHW_VERDICT_" .. v.verdict], VERDICT_COLORS[v.verdict]
            end
        end,
        isSelected = function(row) return state.selected == row end,
        onClick = function(row, button, rowFrame)
            if button == "RightButton" then return Page:RowMenu(rowFrame, row) end
            Page:Select(row)
        end,
        onEnter = function(row, rowFrame)
            local link = ItemLink(row)
            if not link then return end
            GameTooltip:SetOwner(rowFrame, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(link)
            GameTooltip:Show()
        end,
    })
    self.results:SetPoint("TOPLEFT", CATS_W + 1, -73)
    self.results:SetPoint("BOTTOMRIGHT", -SIDE_W - 1, 0)
    self.empty = Kit.Text(frame, "body", C.dim, "CENTER")
    self.empty:SetPoint("CENTER", self.results, "CENTER", 0, 20)
    self.empty:SetWidth(320)

    -- Side panel contents.
    side.icon = side:CreateTexture(nil, "ARTWORK")
    side.icon:SetSize(34, 34)
    side.icon:SetPoint("TOPLEFT", 12, -12)
    side.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    side.name = Kit.Text(side, "body")
    side.name:SetPoint("TOPLEFT", side.icon, "TOPRIGHT", 8, 0)
    side.name:SetPoint("RIGHT", -12, 0)
    side.name:SetWordWrap(true)
    side.kind = Kit.Text(side, "small", C.dim)
    side.kind:SetPoint("BOTTOMLEFT", side.icon, "BOTTOMRIGHT", 8, 0)

    side.box = Kit.Panel(side, { 0.063, 0.067, 0.09, 1 }, C.line)
    side.box:SetPoint("TOPLEFT", side.icon, "BOTTOMLEFT", 0, -10)
    side.box:SetPoint("RIGHT", -12, 0)
    side.box:SetHeight(58)
    side.why = Kit.Text(side.box, "small")
    side.why:SetPoint("TOPLEFT", 8, -8)
    side.why:SetPoint("BOTTOMRIGHT", -8, 8)
    side.why:SetJustifyV("TOP")
    side.why:SetSpacing(2)

    local anchor = CreateFrame("Frame", nil, side)
    anchor:SetSize(1, 1)
    anchor:SetPoint("TOPLEFT", side.box, "BOTTOMLEFT", 0, -4)
    side.l1, side.v1 = StatLine(side, anchor, L.AHW_STAT_USUAL)
    side.l2, side.v2 = StatLine(side, side.l1, L.AHW_STAT_AVERAGE)
    side.l3, side.v3 = StatLine(side, side.l2, L.AHW_STAT_SALES)
    side.l4, side.v4 = StatLine(side, side.l3, L.AHW_STAT_AHEAD)

    -- The last 14 days of market values (1.9), one bar a day.
    local hist = CreateFrame("Frame", nil, side)
    hist:SetPoint("TOPLEFT", side.l4, "BOTTOMLEFT", 0, -10)
    hist:SetSize(HIST_BARS * HIST_BAR_W + (HIST_BARS - 1) * HIST_GAP, 14 + HIST_H)
    hist.label = Kit.Text(hist, "small", C.dim)
    hist.label:SetPoint("TOPLEFT")
    hist.label:SetText(L.AHW_HISTORY)
    hist.range = Kit.Text(hist, "small", C.text, "RIGHT")
    hist.range:SetPoint("TOPRIGHT")
    hist.bars = {}
    for i = 1, HIST_BARS do
        local bar = hist:CreateTexture(nil, "ARTWORK")
        bar:SetWidth(HIST_BAR_W)
        bar:SetPoint("BOTTOMLEFT", (i - 1) * (HIST_BAR_W + HIST_GAP), 0)
        hist.bars[i] = bar
    end
    hist:EnableMouse(true)
    hist:SetScript("OnEnter", function(f)
        GameTooltip:SetOwner(f, "ANCHOR_LEFT")
        GameTooltip:SetText(L.AHW_HISTORY)
        if f.history then
            for _, d in ipairs(f.history.days) do
                GameTooltip:AddDoubleLine(date("!%a %d %b", d.day), d.value and Util.FormatMoneyIcons(d.value) or "-",
                    0.62, 0.62, 0.66, 1, 1, 1)
            end
        end
        GameTooltip:AddLine(L.AHW_HISTORY_TIP, 0.62, 0.62, 0.66, true)
        GameTooltip:Show()
    end)
    hist:SetScript("OnLeave", function() GameTooltip:Hide() end)
    side.hist = hist

    side.listings = Kit.Table(side, {
        rowHeight = 20,
        columns = {
            { id = "price", title = L.AHW_COL_PRICE },
            { id = "extra", title = L.AHW_COL_AVAILABLE, width = 72, align = "RIGHT" },
        },
        cell = function(r, col)
            if col == "price" then
                local text = r.price and Kit.Money(r.price) or L.AHW_BID_ONLY
                local own = (r.own == true) or (type(r.own) == "number" and r.own > 0)
                return text, own and C.gold or C.text
            end
            if r.auctionID then return r.ilvl and tostring(r.ilvl) or Kit.Number(r.quantity), C.dim end
            return Kit.Number(r.quantity), C.dim
        end,
        isSelected = function(r) return r == state.pickedAuction end,
        onClick = function(r)
            if r.auctionID then
                state.pickedAuction = r
                Page:Refresh()
            end
        end,
        onEnter = function(r, rowFrame)
            if not r.link then return end
            GameTooltip:SetOwner(rowFrame, "ANCHOR_LEFT")
            GameTooltip:SetHyperlink(r.link)
            GameTooltip:Show()
        end,
    })
    side.listings:SetPoint("TOPLEFT", side.hist, "BOTTOMLEFT", 0, -10)
    side.listings:SetPoint("RIGHT", -8, 0)
    side.listings:SetPoint("BOTTOM", 0, 106)

    side.buy = Kit.Button(side, L.AHW_BUY, SIDE_W - 24, 32, "primary")
    side.buy:SetPoint("BOTTOMLEFT", 12, 12)
    side.buy:SetScript("OnClick", function() Page:Buy() end)
    side.cancel = Kit.Button(side, L.AHW_CANCEL, 70, 32)
    side.cancel:SetPoint("BOTTOMRIGHT", -12, 12)
    side.cancel:SetScript("OnClick", function() Page:CancelBuy() end)

    side.totalLabel = Kit.Text(side, "small", C.dim)
    side.totalLabel:SetPoint("BOTTOMLEFT", side.buy, "TOPLEFT", 0, 10)
    side.totalLabel:SetText(L.AHW_TOTAL)
    side.total = Kit.Text(side, "body", nil, "RIGHT")
    side.total:SetPoint("BOTTOMRIGHT", side.buy, "TOPRIGHT", 0, 8)

    side.qtyLabel = Kit.Text(side, "gold")
    side.qtyLabel:SetPoint("BOTTOMLEFT", side.totalLabel, "TOPLEFT", 0, 14)
    side.qtyLabel:SetText(L.AHW_QUANTITY)
    side.qty = Kit.Input(side, 70, 24, nil)
    side.qty:SetNumeric(true)
    side.qty:SetPoint("LEFT", side.qtyLabel, "RIGHT", 8, 0)
    side.qty:SetScript("OnTextChanged", function(box, user)
        if not user then return end
        state.quantity = tonumber(box:GetText()) or 0
        state.qtyShown = state.quantity
        if state.buy and state.buy.stage ~= "buying" then Page:CancelBuy() end
        Page:RefreshSide()
    end)
    side.max = Kit.Button(side, L.AHW_MAX, 44, 24)
    side.max:SetPoint("LEFT", side.qty, "RIGHT", 6, 0)
    side.max:SetScript("OnClick", function()
        local _, available = CommodityTotal(0)
        local money = GetMoney()
        local n, spent = 0, 0
        for _, r in ipairs(state.commodity) do
            local others = r.quantity - r.own
            if others > 0 then
                local afford = math.floor((money - spent) / r.price)
                local take = math.min(others, afford)
                n, spent = n + take, spent + take * r.price
                if take < others then break end
            end
        end
        state.quantity = math.min(n, available)
        side.qty:SetText(tostring(state.quantity))
        Page:RefreshSide()
    end)
    Kit.Tip(side.max, L.AHW_MAX, L.AHW_MAX_TIP)

    side.placeholder = Kit.Text(side, "body", C.dim, "CENTER")
    side.placeholder:SetPoint("CENTER", 0, 20)
    side.placeholder:SetWidth(SIDE_W - 40)
    side.placeholder:SetText(L.AHW_PICK_ITEM)
    side.token = Kit.Button(side, L.AHW_TOKEN_BUY, SIDE_W - 40, 30, "primary")
    side.token:SetPoint("TOP", side.placeholder, "BOTTOM", 0, -16)
    side.token:SetScript("OnClick", function() Page:BuyTokenInBlizzard() end)
    side.token:Hide()

    -- Footer.
    self.status = Kit.Text(foot, "small", C.dim)
    self.status:SetPoint("LEFT", 12, 0)
    self.status:SetPoint("RIGHT", -200, 0)
    self.status:SetWordWrap(false)
    self.more = Kit.Button(foot, L.AHW_LOAD_MORE, 110, 26)
    self.more:SetPoint("RIGHT", -12, 0)
    self.more:SetScript("OnClick", function()
        Query:Run("browse-more", function() C_AuctionHouse.RequestMoreBrowseResults() end)
    end)
end

-- The Filters menu. A change searches again, so the server leaves hidden
-- rarities out.
function Page:FilterMenu(owner)
    local f = Filters()
    local function Changed()
        if state.searched and not state.token then
            Page:Search(Page.box:GetText(), state.cat)
        else
            Page:Refresh()
        end
    end
    local entries = { { title = true, text = L.AHW_FILTER_RARITY } }
    for _, quality in ipairs(QUALITIES) do
        entries[#entries + 1] = {
            text = QualityName(quality.q),
            checkbox = function() return not f.hidden[quality.q] end,
            func = function()
                f.hidden[quality.q] = not f.hidden[quality.q] or nil
                Changed()
            end,
        }
    end
    entries[#entries + 1] = { title = true, text = L.AHW_FILTER_SHOW }
    entries[#entries + 1] = {
        text = L.AHW_FILTER_USABLE, checkbox = function() return f.usable == true end,
        func = function() f.usable = not f.usable or nil Changed() end,
    }
    entries[#entries + 1] = {
        text = L.AHW_FILTER_CURRENT, checkbox = function() return f.current == true end,
        func = function() f.current = not f.current or nil Changed() end,
    }
    entries[#entries + 1] = {
        text = L.AHW_FILTER_RESET,
        func = function()
            wipe(f.hidden)
            f.usable, f.current = nil, nil
            Changed()
        end,
    }
    Kit.Menu(owner, entries)
end

function Page:RowMenu(owner, row)
    local link = ItemLink(row)
    local entries = {}
    if C_AuctionHouse.SetFavoriteItem then
        local fav = C_AuctionHouse.IsFavoriteItem(row.itemKey)
        entries[#entries + 1] = {
            text = fav and L.AHW_UNFAVOURITE or L.AHW_FAVOURITE,
            func = function() C_AuctionHouse.SetFavoriteItem(row.itemKey, not fav) end,
        }
    end
    if link and ns.ShoppingEditor then
        entries[#entries + 1] = { text = L.AHW_ADD_TO_SHOPPING, func = function() ns.ShoppingEditor:AddItem(link) end }
    end
    local key = row.key or (link and Util.ItemKeyFromLink(link))
    if key and ns.SellAlerts then
        entries[#entries + 1] = { text = L.AHW_SELL_ALERT, func = function() ns.SellAlerts:Ask(key, link) end }
    end
    if #entries > 0 then Kit.Menu(owner, entries) end
end

function Page:RefreshSide()
    local side = self.side
    local row = state.selected
    local shown = row ~= nil
    for _, region in ipairs({ side.icon, side.name, side.kind, side.box, side.l1, side.v1, side.l2, side.v2,
        side.l3, side.v3, side.l4, side.v4, side.hist, side.listings, side.buy, side.totalLabel, side.total }) do
        region:SetShown(shown)
    end
    side.placeholder:SetShown(not shown)
    side.cancel:Hide()
    -- Hiding an edit box drops its focus, and this runs on every keystroke in
    -- it: only hide the quantity box when it really goes away (1.8.3 lost the
    -- focus after each digit).
    if not (row and row.isCommodity) then side.qty:Hide() end
    side.qtyLabel:Hide()
    side.max:Hide()
    side.token:SetShown(state.token and true or false)
    if state.token then
        local price = C_WowTokenPublic and C_WowTokenPublic.GetCurrentMarketPrice and C_WowTokenPublic.GetCurrentMarketPrice()
        side.placeholder:SetText(price and price > 0 and L.AHW_TOKEN_PRICE:format(Kit.MoneyIcons(price)) or L.AHW_TOKEN_LOADING)
    else
        side.placeholder:SetText(L.AHW_PICK_ITEM)
    end
    if not row then return end

    local info = row.info or C_AuctionHouse.GetItemKeyInfo(row.itemKey)
    row.info = info
    side.icon:SetTexture(info and info.iconFileID or 134400)
    local name, color = Name(row)
    side.name:SetText(name)
    side.name:SetTextColor(color[1], color[2], color[3])
    side.kind:SetText(row.isCommodity == nil and L.AHW_LOOKING or (row.isCommodity and L.AHW_KIND_COMMODITY or L.AHW_KIND_ITEM))

    local v = row.v
    local price = v and v.price or (row.key and ns.Prices:Get(row.key))
    if v then
        local pct = math.abs(math.floor(v.vs * 100 + 0.5))
        side.why:SetText(Kit.Paint(L["AHW_VERDICT_" .. v.verdict], VERDICT_COLORS[v.verdict]) .. "  "
            .. L["AHW_WHY_" .. v.verdict]:format(pct, Kit.Money(v.usual)))
    elseif row.key then
        side.why:SetText(L.AHW_WHY_NO_PRICE)
    else
        side.why:SetText(L.AHW_WHY_GEAR)
    end
    side.v1:SetText(price and price.usualMin and Kit.Money(price.usualMin) or "-")
    side.v2:SetText(price and price.historical and Kit.Money(price.historical) or "-")
    side.v3:SetText(price and price.salesPerDay and Kit.Number(price.salesPerDay) or "-")
    side.v4:SetText(price and price.listed and Kit.Number(price.listed) or "-")
    Page:DrawHistory(price)

    local b = state.buy
    if row.isCommodity then
        side.listings:SetData(state.commodity)
        side.qtyLabel:Show()
        side.qty:Show()
        side.max:Show()
        -- Typing keeps what's typed; a quantity set by the page (another
        -- item, Max, Shopping's Buy) always replaces the box, focused or not.
        if state.qtyShown ~= state.quantity then
            side.qty:SetText(tostring(state.quantity or 1))
            state.qtyShown = state.quantity
        end
        local quantity = math.max(0, tonumber(state.quantity) or 0)
        local total, available, short = CommodityTotal(quantity)
        if b and b.total then total = b.total end
        side.total:SetText(quantity > 0 and Kit.MoneyIcons(total) or "-")
        side.buy:SetWidth(SIDE_W - 24)
        if b and b.stage == "confirm" then
            side.buy:SetText(L.AHW_CONFIRM_BUY)
            side.buy:SetWidth(SIDE_W - 24 - 76)
            side.cancel:Show()
            side.buy:SetEnabled(true)
        elseif b then
            side.buy:SetText(b.stage == "quote" and L.AHW_QUOTING_SHORT or L.AHW_BUYING_SHORT)
            side.buy:SetEnabled(false)
        else
            side.buy:SetText(L.AHW_BUY_N:format(Kit.Number(quantity)))
            side.buy:SetEnabled(quantity > 0 and not short and available > 0 and total <= GetMoney())
        end
    elseif row.isCommodity == false then
        side.listings:SetData(state.items)
        local a = state.pickedAuction
        side.total:SetText(a and a.price and Kit.MoneyIcons(a.price) or "-")
        side.buy:SetWidth(SIDE_W - 24)
        if b then
            side.buy:SetText(L.AHW_BUYING_SHORT)
            side.buy:SetEnabled(false)
        else
            side.buy:SetText(L.AHW_BUY)
            side.buy:SetEnabled(a ~= nil and a.price ~= nil and not a.own and a.price <= GetMoney())
        end
    else
        side.listings:SetData({})
        side.total:SetText("-")
        side.buy:SetText(L.AHW_BUY)
        side.buy:SetEnabled(false)
    end
end

-- The 14-day bars: scaled from just under the lowest day to the highest,
-- today's bar in gold.
function Page:DrawHistory(price)
    local hist = self.side.hist
    local history = ns.Prices.History(price)
    hist.history = history
    if not history then
        hist.range:SetText(L.AHW_HISTORY_NONE)
        hist.range:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        for _, bar in ipairs(hist.bars) do bar:Hide() end
        return
    end
    hist.range:SetText(L.AHW_HISTORY_RANGE:format(Kit.Money(history.low), Kit.Money(history.high)))
    hist.range:SetTextColor(C.text[1], C.text[2], C.text[3])
    local floor = history.low * 0.85
    local span = math.max(1, history.high - floor)
    for i, bar in ipairs(hist.bars) do
        local d = history.days[i]
        if d and d.value then
            bar:SetHeight(math.max(2, math.floor(HIST_H * (d.value - floor) / span + 0.5)))
            local c = (i == HIST_BARS) and C.gold or C.blue
            bar:SetColorTexture(c[1], c[2], c[3], i == HIST_BARS and 1 or 0.7)
            bar:Show()
        else
            bar:Hide()
        end
    end
end

function Page:Refresh()
    if not self.frame then return end
    self.cats:SetData(CategoryRows())
    self.results:SetData(Shown())
    local active = ActiveFilters()
    self.filterButton:SetText(active > 0 and L.AHW_FILTERS_N:format(active) or L.AHW_FILTERS)
    self.filterButton:SetActive(active > 0)
    if state.token then
        self.empty:SetText(L.AHW_TOKEN_HERE)
    elseif state.searching then
        self.empty:SetText(L.AHW_SEARCHING)
    elseif #state.results == 0 then
        self.empty:SetText(L.AHW_BUY_EMPTY)
    else
        self.empty:SetText("")
    end
    -- Recent search chips, as many as fit.
    local recent = Recent()
    local x = self.recentLabel:GetStringWidth() + 8
    local room = self.frame:GetWidth() - 24
    for i, chip in ipairs(self.chips) do
        local q = recent[i]
        if q then
            chip.query = q
            chip:SetText(q)
            chip:FitText(40)
            if x + chip:GetWidth() > room then
                chip:Hide()
            else
                chip:ClearAllPoints()
                chip:SetPoint("LEFT", self.recentLabel, "LEFT", x, 0)
                chip:Show()
                x = x + chip:GetWidth() + 6
            end
        else
            chip:Hide()
        end
    end
    self.recentLabel:SetShown(recent[1] ~= nil)
    self.more:SetShown(#state.results > 0 and C_AuctionHouse.HasFullBrowseResults and not C_AuctionHouse.HasFullBrowseResults())
    self:RefreshSide()
end

function Page:OnShow(arg)
    if type(arg) == "table" and arg.key then
        self:OpenItem(arg.key, arg.quantity, arg.from)
    end
end

-- Shift-click an item (bags, chat, a tooltip link) while the Buy page is up
-- to search for it, like Blizzard's Buy tab. Not while typing in chat or
-- another box: then the link goes there as usual.
local function LinkName(link)
    local itemID = tonumber(link:match("|Hitem:(%d+)"))
    local name = itemID and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    if not name then
        name = link:match("|h%[(.-)%]|h")
        name = name and name:gsub("|A.-|a", ""):gsub("|T.-|t", "")
    end
    return name and strtrim(name) ~= "" and strtrim(name) or nil
end

if HandleModifiedItemClick then
    hooksecurefunc("HandleModifiedItemClick", function(link)
        if type(link) ~= "string" or not (link:find("|Hitem:") or link:find("|Hbattlepet:")) then return end
        if not IsShiftKeyDown() or IsAltKeyDown() or IsControlKeyDown() then return end
        if not (AHWindow:IsShown() and AHWindow:Current() == "buy" and Page.box) then return end
        local focus = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
        if focus and focus ~= Page.box then return end
        if ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then return end
        local name = LinkName(link)
        if not name then return end
        Page.box:SetText(name)
        Page.box:ClearFocus()
        Page:Search(name, nil)
        -- Shift on a stack in the bags also opens Blizzard's split box: close it.
        C_Timer.After(0, function()
            if StackSplitFrame and StackSplitFrame:IsShown() then StackSplitFrame:Hide() end
        end)
    end)
end

AHWindow:Register(Page)
ns.AHBuyPage = Page
