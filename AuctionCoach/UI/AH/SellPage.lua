-- Auction Coach - Auction House window: Sell.
--
-- Bag items grouped Post now / Hold / Vendor / Destroy / No price yet. The
-- picked item gets its price from its posting rule (Data/PostRules.lua)
-- with the reason in plain English, and the Auction House's current
-- listings beside it. Post all posts the next ready item at its rule's
-- price, one click per item, as Blizzard requires.

local _, ns = ...
local L, Util, Compat = ns.L, ns.Util, ns.Compat
local Kit = ns.AHKit
local C = Kit.C
local AHWindow = ns.AHWindow
local Query = AHWindow.Query

local Page = { id = "sell", title = L.AHW_PAGE_SELL }

local LIST_W, SIDE_W = 290, 210
local BIG_POST = 10000 * 10000
local GROUPS = { "POST", "HOLD", "VENDOR", "DESTROY", "NO_DATA" }

local state = {
    items = {},        -- [key] = entry
    rows = {},
    selected = nil,    -- key
    price = nil,       -- edited price for the selected item
    quantity = nil,    -- edited quantity
    duration = nil,    -- edited duration
    skipped = {},      -- [key] = true, this visit
    posted = 0,        -- posts this visit
    confirm = nil,     -- a post Blizzard asked to confirm
    armed = nil,       -- a big post waiting for its second click
    filter = "",
}

-- ---------------------------------------------------------------------
-- Items
-- ---------------------------------------------------------------------

local function Name(key, link)
    return Util.NamedLink(key) or link or L.ITEM_LOADING
end

local function Icon(key)
    local itemID = Util.ItemIDFromKey(key)
    if itemID then return Compat.GetItemIconByID(itemID) end
    return "Interface\\Icons\\INV_Box_PetCarrier_01"
end

local function Group(entry)
    local s = entry.suggestion
    local d = ns.Destroy and ns.Destroy:Value(entry.key, entry.link)
    if d and d.value and d.value > 0 then
        local sellEach = s.price and Util.AfterCut(s.price) or s.vendor or 0
        if d.value > sellEach then
            entry.destroy = d
            return "DESTROY"
        end
    end
    if s.action == "POST" or s.action == "HOLD" or s.action == "VENDOR" then return s.action end
    return "NO_DATA"
end

local function Build()
    wipe(state.items)
    local list = ns.Sell:List()
    local groups = {}
    for _, g in ipairs(GROUPS) do groups[g] = {} end
    local filter = state.filter:lower()
    for _, item in ipairs(list.items) do
        local name = Name(item.key, item.link)
        local plain = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", ""):lower()
        if filter == "" or plain:find(filter, 1, true) then
            local entry = {
                key = item.key, link = item.link, count = item.count, suggestion = item.suggestion,
                value = item.value, name = name,
            }
            entry.group = Group(entry)
            state.items[item.key] = entry
            table.insert(groups[entry.group], entry)
        end
    end
    wipe(state.rows)
    for _, g in ipairs(GROUPS) do
        local members = groups[g]
        if #members > 0 then
            state.rows[#state.rows + 1] = { header = true, group = g, n = #members }
            for _, e in ipairs(members) do state.rows[#state.rows + 1] = e end
        end
    end
    if state.selected and not state.items[state.selected] then state.selected = nil end
end

local function Location(key)
    local bag, slot = ns.Sell:FindInBags(key)
    if not bag then return nil end
    local location = ItemLocation:CreateFromBagAndSlot(bag, slot)
    if not C_Item.DoesItemExist(location) then return nil end
    return location
end

local function IsCommodity(location)
    return C_AuctionHouse.GetItemCommodityStatus(location) == Enum.ItemCommodityStatus.Commodity
end

-- The price, quantity and duration to post an entry with: the edits for
-- the picked item, else its rule's.
local function Plan(entry, useEdits)
    local s = entry.suggestion
    local price = s.price
    local quantity = ns.PostRules.Quantity(s, entry.count)
    local duration = ns.PostRules.Duration(s)
    if useEdits and entry.key == state.selected then
        price = state.price or price
        quantity = state.quantity or quantity
        duration = state.duration or duration
    end
    return price, quantity, duration
end

-- The next item Post all would post.
local function Queue()
    local queue = {}
    for _, row in ipairs(state.rows) do
        if not row.header and row.group == "POST" and not state.skipped[row.key] then
            local price, quantity = Plan(row, false)
            if price and quantity > 0 then queue[#queue + 1] = row end
        end
    end
    return queue
end

-- ---------------------------------------------------------------------
-- Posting
-- ---------------------------------------------------------------------

local function Status(text, c) AHWindow:Status(Page.status, text, c) end

local function Ready()
    return not C_AuctionHouse.IsThrottledMessageSystemReady or C_AuctionHouse.IsThrottledMessageSystemReady()
end

-- Posts an entry. Returns true when a post was sent.
local function Post(entry, price, quantity, duration)
    if not Compat.IsAuctionHouseOpen() then return false end
    if not Ready() then Status(L.AHW_BUSY, C.warn) return false end
    local location = Location(entry.key)
    if not location or not C_AuctionHouse.IsSellItemValid(location, false) then
        state.skipped[entry.key] = true
        Status(L.AHW_CANT_POST:format(entry.name), C.bad)
        return false
    end
    if not price or price <= 0 or not quantity or quantity <= 0 then return false end
    local fn, confirmFn, args
    if IsCommodity(location) then
        fn, confirmFn = C_AuctionHouse.PostCommodity, C_AuctionHouse.ConfirmPostCommodity
        args = { location, duration, quantity, price }
    else
        quantity = C_Item.GetStackCount(location) or 1
        fn, confirmFn = C_AuctionHouse.PostItem, C_AuctionHouse.ConfirmPostItem
        args = { location, duration, quantity, nil, price * quantity }
    end
    state.confirm = { fn = confirmFn, args = args, name = entry.name, quantity = quantity, price = price, key = entry.key }
    Status(L.AHW_POSTING:format(entry.name, quantity, Kit.MoneyIcons(price)))
    local needs = fn(unpack(args, 1, 5))
    if needs == true then
        state.confirm.waiting = true
        Status(L.AHW_POST_CONFIRM, C.warn)
    end
    return true
end

-- A big post, or one far under the usual price, needs a second click.
local function NeedsSecondClick(entry, price, quantity)
    if ns.db.settings.ahConfirmBig == false then return false end
    local s = entry.suggestion
    if price * quantity >= BIG_POST then return true end
    return s.usual and s.usual > 0 and price < s.usual * 0.5
end

function Page:PostSelected()
    if state.confirm and state.confirm.waiting then return self:ConfirmPost() end
    local entry = state.selected and state.items[state.selected]
    if not entry then return end
    local price, quantity, duration = Plan(entry, true)
    if not price then return end
    if NeedsSecondClick(entry, price, quantity) and state.armed ~= entry.key then
        state.armed = entry.key
        Status(L.AHW_POST_SURE:format(Kit.MoneyIcons(price * quantity)), C.warn)
        self:Refresh()
        return
    end
    state.armed = nil
    Post(entry, price, quantity, duration)
    self:Refresh()
end

function Page:PostNext()
    if state.confirm and state.confirm.waiting then return self:ConfirmPost() end
    local entry = Queue()[1]
    if not entry then return Status(L.AHW_NOTHING_TO_POST) end
    local price, quantity, duration = Plan(entry, false)
    if NeedsSecondClick(entry, price, quantity) and state.armed ~= entry.key then
        state.armed = entry.key
        Status(L.AHW_POST_SURE:format(Kit.MoneyIcons(price * quantity)), C.warn)
        return
    end
    state.armed = nil
    state.selected = entry.key
    state.price, state.quantity, state.duration = nil, nil, nil
    Post(entry, price, quantity, duration)
    self:Refresh()
end

function Page:ConfirmPost()
    local c = state.confirm
    if not c or not c.waiting then return end
    state.confirm = nil
    c.fn(unpack(c.args, 1, 5))
    state.posted = state.posted + 1
    Status(L.AHW_POSTED:format(c.name, c.quantity, Kit.MoneyIcons(c.price)), C.good)
    self:Refresh()
end

function Page:Skip()
    if state.selected then
        state.skipped[state.selected] = true
        Status(L.AHW_SKIPPED:format(Name(state.selected)))
        state.selected = nil
        self:Refresh()
    end
end

ns.Events:On("AUCTION_HOUSE_POST_WARNING", function()
    if state.confirm and AHWindow:IsShown() then
        state.confirm.waiting = true
        Status(L.AHW_POST_CONFIRM, C.warn)
        Page:Refresh()
    end
end)

ns.Events:On("AUCTION_HOUSE_AUCTION_CREATED", function()
    local c = state.confirm
    if c and not c.waiting then
        state.confirm = nil
        state.posted = state.posted + 1
        Status(L.AHW_POSTED:format(c.name, c.quantity, Kit.MoneyIcons(c.price)), C.good)
        if state.selected == c.key then
            state.price, state.quantity, state.duration = nil, nil, nil
        end
    elseif c and c.waiting == false then
        state.confirm = nil
    end
    AHWindow:RefreshSoon()
end)

ns.Events:On("AUCTION_HOUSE_POST_ERROR", function()
    if state.confirm then
        state.confirm = nil
        Status(L.AHW_POST_FAILED, C.bad)
    end
end)

ns.Events:On("AUCTION_HOUSE_CLOSED", function()
    wipe(state.skipped)
    state.confirm, state.armed, state.posted = nil, nil, 0
end)

-- ---------------------------------------------------------------------
-- Building the page
-- ---------------------------------------------------------------------

local function FormRow(parent, anchor, label, gap)
    local l = Kit.Text(parent, "gold")
    l:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -(gap or 14))
    l:SetWidth(96)
    l:SetText(label)
    return l
end

function Page:Create(frame, foot)
    self.frame = frame

    -- Bag list.
    self.filter = Kit.Input(frame, LIST_W - 24, 26, nil)
    self.filter:SetPoint("TOPLEFT", 12, -10)
    self.filter:SetHint(L.AHW_FILTER_BAGS)
    self.filter:HookScript("OnTextChanged", function(box)
        state.filter = box:GetText() or ""
        Util.Debounce("ahSellFilter", 0.2, function() Page:Refresh() end)
    end)

    self.list = Kit.Table(frame, {
        noHeader = true, rowHeight = 28,
        columns = {
            { id = "name" },
            { id = "count", width = 44, align = "RIGHT" },
            { id = "value", width = 72, align = "RIGHT" },
        },
        isHeader = function(r) return r.header end,
        icon = function(r) return Icon(r.key) end,
        cell = function(r, col)
            if r.header then
                if col == "name" then return L["AHW_GROUP_" .. r.group] end
                if col == "value" then return L["AHW_GROUP_NOTE_" .. r.group], C.dim end
                return ""
            end
            if col == "name" then return r.name end
            if col == "count" then return "x" .. Kit.Number(r.count), C.dim end
            if r.group == "DESTROY" and r.destroy then return Util.FormatMoney(r.destroy.value * r.count) end
            if r.group == "VENDOR" then return Util.FormatMoney((r.suggestion.vendor or 0) * r.count), C.dim end
            return r.value > 0 and Util.FormatMoney(r.value) or "-"
        end,
        isSelected = function(r) return r.key == state.selected end,
        onClick = function(r)
            if state.selected ~= r.key then
                state.selected = r.key
                state.price, state.quantity, state.duration, state.armed = nil, nil, nil, nil
                Page:LookUp(r)
            end
            Page:Refresh()
        end,
        onEnter = function(r, rowFrame)
            if not r.link then return end
            GameTooltip:SetOwner(rowFrame, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink(r.link)
            GameTooltip:Show()
        end,
    })
    self.list:SetPoint("TOPLEFT", 0, -44)
    self.list:SetPoint("BOTTOMLEFT")
    self.list:SetWidth(LIST_W)
    local listLine = Kit.VLine(frame, C.line)
    listLine:SetPoint("TOPLEFT", LIST_W, 0)
    listLine:SetPoint("BOTTOMLEFT", LIST_W, 0)

    -- Listings on the right.
    local side = CreateFrame("Frame", nil, frame)
    side:SetPoint("TOPRIGHT")
    side:SetPoint("BOTTOMRIGHT")
    side:SetWidth(SIDE_W)
    local sideLine = Kit.VLine(frame, C.line)
    sideLine:SetPoint("TOPRIGHT", -SIDE_W, 0)
    sideLine:SetPoint("BOTTOMRIGHT", -SIDE_W, 0)
    local sideTitle = Kit.Text(side, "gold")
    sideTitle:SetPoint("TOPLEFT", 12, -14)
    sideTitle:SetText(L.AHW_ON_AH_NOW)
    self.ladder = Kit.Table(side, {
        rowHeight = 20,
        columns = {
            { id = "price", title = L.AHW_COL_PRICE },
            { id = "q", title = L.AHW_COL_LISTED, width = 66, align = "RIGHT" },
        },
        cell = function(r, col)
            if col == "price" then return Kit.Money(r.price), r.mine and C.gold or C.text end
            return r.mine and L.AHW_YOURS or Kit.Number(r.q), r.mine and C.gold or C.dim
        end,
    })
    self.ladder:SetPoint("TOPLEFT", 4, -36)
    self.ladder:SetPoint("BOTTOMRIGHT", -4, 54)
    self.ladderNote = Kit.Text(side, "small", C.dim)
    self.ladderNote:SetPoint("BOTTOMLEFT", 12, 12)
    self.ladderNote:SetPoint("BOTTOMRIGHT", -12, 12)
    self.ladderNote:SetJustifyV("BOTTOM")
    self.ladderNote:SetText(L.AHW_LADDER_NOTE)

    -- The form in the middle.
    local form = CreateFrame("Frame", nil, frame)
    form:SetPoint("TOPLEFT", LIST_W + 1, 0)
    form:SetPoint("BOTTOMRIGHT", -SIDE_W - 1, 0)
    self.form = form

    form.icon = form:CreateTexture(nil, "ARTWORK")
    form.icon:SetSize(38, 38)
    form.icon:SetPoint("TOPLEFT", 16, -14)
    form.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    form.name = Kit.Text(form, "big")
    form.name:SetPoint("TOPLEFT", form.icon, "TOPRIGHT", 10, -1)
    form.name:SetPoint("RIGHT", -150, 0)
    form.name:SetWordWrap(false)
    form.sub = Kit.Text(form, "small", C.dim)
    form.sub:SetPoint("BOTTOMLEFT", form.icon, "BOTTOMRIGHT", 10, 1)
    form.rule = Kit.Dropdown(form, 140, function()
        local entry = state.selected and state.items[state.selected]
        local rule = entry and entry.suggestion.rule
        return rule and L.AHW_RULE_TAG:format(rule.name) or ""
    end, function() return Page:RuleMenu() end, 24)
    form.rule:SetPoint("TOPRIGHT", -16, -20)
    Kit.Tip(form.rule, L.AHW_RULE_PICK, L.AHW_RULE_PICK_TIP)

    form.box = Kit.Panel(form, { 0.063, 0.067, 0.09, 1 }, C.line)
    form.box:SetPoint("TOPLEFT", form.icon, "BOTTOMLEFT", 0, -12)
    form.box:SetPoint("RIGHT", -16, 0)
    form.box:SetHeight(64)
    form.why = Kit.Text(form.box, "small")
    form.why:SetPoint("TOPLEFT", 9, -9)
    form.why:SetPoint("BOTTOMRIGHT", -9, 9)
    form.why:SetJustifyV("TOP")
    form.why:SetSpacing(3)

    local priceL = FormRow(form, form.box, L.AHW_PRICE_EACH, 16)
    form.price = Kit.Input(form, 150, 26, function(box)
        local copper = ns.Shopping.ParsePrice(box:GetText())
        if copper and copper > 0 then state.price = math.max(100, math.floor(copper / 100) * 100) end
        Page:Refresh()
    end)
    form.price:SetPoint("LEFT", priceL, "RIGHT", 4, 0)
    form.price:HookScript("OnEditFocusLost", function(box)
        local copper = ns.Shopping.ParsePrice(box:GetText())
        if copper and copper > 0 then state.price = math.max(100, math.floor(copper / 100) * 100) end
        Page:Refresh()
    end)
    form.reset = Kit.Button(form, L.AHW_RESET_PRICE, 110, 26)
    form.reset:SetPoint("LEFT", form.price, "RIGHT", 8, 0)
    form.reset:SetScript("OnClick", function()
        state.price, state.quantity, state.duration = nil, nil, nil
        Page:Refresh()
    end)

    local qtyL = FormRow(form, priceL, L.AHW_QUANTITY)
    form.qty = Kit.Input(form, 70, 26, function(box)
        state.quantity = tonumber(box:GetText())
        Page:Refresh()
    end)
    form.qty:SetNumeric(true)
    form.qty:SetPoint("LEFT", qtyL, "RIGHT", 4, 0)
    form.qty:HookScript("OnEditFocusLost", function(box)
        state.quantity = tonumber(box:GetText())
        Page:Refresh()
    end)
    form.qtyNote = Kit.Text(form, "small", C.dim)
    form.qtyNote:SetPoint("LEFT", form.qty, "RIGHT", 10, 0)

    local durL = FormRow(form, qtyL, L.AHW_DURATION)
    form.durations = {}
    for i, label in ipairs({ L.AHW_HOURS_12, L.AHW_HOURS_24, L.AHW_HOURS_48 }) do
        local b = Kit.Button(form, label, 76, 26)
        if i == 1 then b:SetPoint("LEFT", durL, "RIGHT", 4, 0) else b:SetPoint("LEFT", form.durations[i - 1], "RIGHT", 6, 0) end
        b:SetScript("OnClick", function()
            state.duration = i
            Page:Refresh()
        end)
        form.durations[i] = b
    end

    local depL = FormRow(form, durL, L.AHW_DEPOSIT)
    form.deposit = Kit.Text(form, "body")
    form.deposit:SetPoint("LEFT", depL, "RIGHT", 4, 0)
    local getL = FormRow(form, depL, L.AHW_YOU_GET)
    form.get = Kit.Text(form, "big")
    form.get:SetPoint("LEFT", getL, "RIGHT", 4, 0)
    form.getNote = Kit.Text(form, "small", C.dim)
    form.getNote:SetPoint("LEFT", form.get, "RIGHT", 8, 0)
    form.getNote:SetText(L.AHW_AFTER_CUT)
    form.labels = { priceL, qtyL, durL, depL, getL }

    form.post = Kit.Button(form, L.AHW_POST, 120, 32, "primary")
    form.post:SetPoint("BOTTOMLEFT", 16, 14)
    form.post:SetScript("OnClick", function() Page:PostSelected() end)
    form.skip = Kit.Button(form, L.AHW_SKIP, 80, 32)
    form.skip:SetPoint("LEFT", form.post, "RIGHT", 8, 0)
    form.skip:SetScript("OnClick", function() Page:Skip() end)
    Kit.Tip(form.skip, L.AHW_SKIP, L.AHW_SKIP_TIP)

    form.placeholder = Kit.Text(form, "body", C.dim, "CENTER")
    form.placeholder:SetPoint("CENTER", 0, 20)
    form.placeholder:SetWidth(280)

    -- Footer: the Post all queue.
    local title = Kit.Text(foot, "gold")
    title:SetPoint("LEFT", 12, 0)
    title:SetText(L.AHW_POST_ALL)
    self.next = Kit.Text(foot, "small", C.dim)
    self.next:SetPoint("LEFT", title, "RIGHT", 10, 0)
    self.next:SetWidth(330)
    self.next:SetWordWrap(false)
    self.postNext = Kit.Button(foot, L.AHW_POST_NEXT, 150, 28, "primary")
    self.postNext:SetPoint("RIGHT", -12, 0)
    self.postNext:SetScript("OnClick", function() Page:PostNext() end)
    self.status = Kit.Text(foot, "small", C.dim, "RIGHT")
    self.status:SetPoint("RIGHT", self.postNext, "LEFT", -12, 0)
    self.status:SetPoint("LEFT", self.next, "RIGHT", 10, 0)
    self.status:SetWordWrap(false)
end

-- Fresh listings for the picked item: ItemCheck reads the results and
-- fires AC_LIVE_PRICE, which redraws the page.
function Page:LookUp(entry)
    local location = Location(entry.key)
    local itemKey = location and C_AuctionHouse.GetItemKeyFromItem(location)
    if not itemKey then return end
    Query:Run("sell-lookup", function()
        C_AuctionHouse.SendSearchQuery(itemKey, {
            { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false },
        }, true)
    end)
end

function Page:RuleMenu()
    local entry = state.selected and state.items[state.selected]
    if not entry then return {} end
    local entries = { { title = true, text = L.AHW_RULE_FOR_ITEM } }
    local current = entry.suggestion.rule
    for _, rule in ipairs(ns.PostRules:List()) do
        entries[#entries + 1] = {
            text = rule.default and L.AHW_RULE_AUTO or rule.name,
            radio = function()
                if rule.default then return not (current and current.items and current.items[entry.key]) end
                return rule.items and rule.items[entry.key] or false
            end,
            func = function()
                ns.PostRules:SetItemRule(entry.key, rule)
            end,
        }
    end
    entries[#entries + 1] = { text = L.AHW_RULE_EDIT, func = function() AHWindow:Show("rules", current) end }
    return entries
end

function Page:RefreshForm()
    local form = self.form
    local entry = state.selected and state.items[state.selected]
    local shown = entry ~= nil
    for _, region in ipairs({ form.icon, form.name, form.sub, form.rule, form.box, form.price, form.reset,
        form.qty, form.qtyNote, form.deposit, form.get, form.getNote, form.post, form.skip }) do
        region:SetShown(shown)
    end
    for _, b in ipairs(form.durations) do b:SetShown(shown) end
    for _, l in ipairs(form.labels) do l:SetShown(shown) end
    form.placeholder:SetShown(not shown)
    form.placeholder:SetText(#state.rows == 0 and L.AHW_SELL_EMPTY or L.AHW_SELL_PICK)
    if not entry then
        self.ladder:SetData({})
        return
    end

    local s = entry.suggestion
    form.icon:SetTexture(Icon(entry.key))
    form.name:SetText(entry.name)
    local spd = s.salesPerDay
    form.sub:SetText(spd and L.AHW_SELL_SUB:format(Kit.Number(entry.count), Kit.Number(spd))
        or L.AHW_SELL_SUB_NO_SPEED:format(Kit.Number(entry.count)))
    form.rule:Update()

    local why = ns.PostRules.Explain(s, Kit.Money)
    if entry.group == "DESTROY" and entry.destroy then
        why = L.AHW_WHY_DESTROY:format(Kit.Money(entry.destroy.value * entry.count)) .. " " .. why
    elseif entry.group == "VENDOR" then
        why = L.AHW_WHY_VENDOR:format(Kit.Money((s.vendor or 0) * entry.count))
    end
    if s.contested == "HEAVY" or s.contested == "SOME" then
        why = why .. " " .. L["AHW_CONTESTED_" .. s.contested]
    end
    form.why:SetText(why)

    local price, quantity, duration = Plan(entry, true)
    if not form.price:HasFocus() then form.price:SetText(price and Kit.Money(price) or "") end
    local location = Location(entry.key)
    local commodity = location and IsCommodity(location)
    if not form.qty:HasFocus() then form.qty:SetText(tostring(quantity or 0)) end
    form.qty:SetEnabled(commodity and true or false)
    if not commodity and location then
        quantity = C_Item.GetStackCount(location) or 1
        form.qtyNote:SetText(L.AHW_QTY_ITEM)
    elseif (s.keep or 0) > 0 then
        form.qtyNote:SetText(L.AHW_QTY_KEEP:format(s.keep))
    elseif (s.stack or 0) > 0 then
        form.qtyNote:SetText(L.AHW_QTY_STACK:format(s.stack))
    else
        form.qtyNote:SetText("")
    end
    for i, b in ipairs(form.durations) do b:SetActive(i == duration) end

    local deposit
    if location and quantity and quantity > 0 then
        if commodity then
            deposit = C_AuctionHouse.CalculateCommodityDeposit(Util.ItemIDFromKey(entry.key) or 0, duration, quantity)
        else
            deposit = C_AuctionHouse.CalculateItemDeposit(location, duration, quantity)
        end
    end
    form.deposit:SetText(deposit and Kit.MoneyIcons(deposit) or "-")
    form.get:SetText(price and quantity and quantity > 0 and Kit.MoneyIcons(Util.AfterCut(price * quantity)) or "-")

    local canPost = price ~= nil and location ~= nil and (quantity or 0) > 0
    if state.confirm and state.confirm.waiting then
        form.post:SetText(L.AHW_CONFIRM_POST)
        form.post:SetEnabled(true)
    elseif state.armed == entry.key then
        form.post:SetText(L.AHW_POST_AGAIN)
        form.post:SetEnabled(canPost)
    else
        form.post:SetText(L.AHW_POST)
        form.post:SetEnabled(canPost)
    end

    -- Listings, with the new price shown where it lands.
    local rows = {}
    local ladder = ns.SellChance:GetLadder(entry.key) or {}
    local placed = not price
    for _, r in ipairs(ladder) do
        if not placed and price <= r[1] then
            rows[#rows + 1] = { price = price, mine = true }
            placed = true
        end
        rows[#rows + 1] = { price = r[1], q = r[2] }
    end
    if not placed then rows[#rows + 1] = { price = price, mine = true } end
    self.ladder:SetData(rows)
end

function Page:Refresh()
    if not self.frame then return end
    Build()
    self.list:SetData(state.rows)
    self:RefreshForm()
    local queue = Queue()
    local first = queue[1]
    if first then
        local price, quantity = Plan(first, false)
        self.next:SetText(L.AHW_NEXT_POST:format(#queue, first.name, Kit.Number(quantity), Kit.Money(price)))
        self.postNext:SetText(L.AHW_POST_NEXT_N:format(state.posted + 1, state.posted + #queue))
        self.postNext:SetEnabled(true)
    else
        self.next:SetText(state.posted > 0 and L.AHW_ALL_POSTED:format(state.posted) or L.AHW_NOTHING_READY)
        self.postNext:SetText(L.AHW_POST_NEXT)
        self.postNext:SetEnabled(state.confirm ~= nil and state.confirm.waiting == true)
    end
    if state.confirm and state.confirm.waiting then
        self.postNext:SetText(L.AHW_CONFIRM_POST)
        self.postNext:SetEnabled(true)
    end
end

function Page:OnShow(arg)
    if type(arg) == "table" and arg.key then
        state.selected = arg.key
        state.price, state.quantity, state.duration = nil, nil, nil
        Build()
        local entry = state.items[arg.key]
        if entry then
            self:LookUp(entry)
        elseif arg.fromBag then
            Status(L.AHW_SELL_NOT_LISTED, C.warn)
        end
    end
end

function Page:Badge()
    Build()
    return #Queue()
end

AHWindow:Register(Page)
ns.AHSellPage = Page
