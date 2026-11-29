-- Auction Coach - Auction House window: Rules.
--
-- The posting rules (Data/PostRules.lua): the list on the left, checked
-- from the top, Default always last; the picked rule's settings on the
-- right, saved as they change; and "Try it", which explains what the
-- rules do to any item in your bags.

local _, ns = ...
local L, Util = ns.L, ns.Util
local Kit = ns.AHKit
local C = Kit.C
local AHWindow = ns.AHWindow
local PostRules = ns.PostRules

local Page = { id = "rules", title = L.AHW_PAGE_RULES }

local LIST_W = 220
local LABEL_W = 118

local state = { rule = nil, tryKey = nil }

local QUALITIES = { 0, 1, 2, 3, 4 }

local function Rule()
    local list = PostRules:List()
    for _, r in ipairs(list) do
        if r == state.rule then return r end
    end
    state.rule = list[1]
    return state.rule
end

local function Changed()
    PostRules:Changed()
end

local function ClassNames()
    local out = {}
    for name, id in pairs(Enum.ItemClass or {}) do
        local label = C_Item and C_Item.GetItemClassInfo and C_Item.GetItemClassInfo(id)
        if label and label ~= "" then out[#out + 1] = { id = id, name = label } end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

local function ClassesText(rule)
    if not rule.classes or next(rule.classes) == nil then return L.AHW_RULE_ANY end
    local names = {}
    for _, c in ipairs(ClassNames()) do
        if rule.classes[c.id] then names[#names + 1] = c.name end
    end
    return table.concat(names, ", ")
end

local function QualityText(q)
    if not q or q == 0 then return L.AHW_RULE_ANY end
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    local name = _G["ITEM_QUALITY" .. q .. "_DESC"] or tostring(q)
    local text = L.AHW_RULE_AND_BETTER:format(name)
    return color and (color.hex .. text .. "|r") or text
end

local function DurationText(d)
    if d == 1 then return L.AHW_HOURS_12 elseif d == 2 then return L.AHW_HOURS_24 elseif d == 3 then return L.AHW_HOURS_48 end
    return L.AHW_RULE_DURATION_DEFAULT
end

-- ---------------------------------------------------------------------
-- Building
-- ---------------------------------------------------------------------

local function Section(parent, title)
    local s = Kit.Panel(parent, { 0.055, 0.059, 0.078, 1 }, C.line)
    s.title = Kit.Text(s, "gold")
    s.title:SetPoint("TOPLEFT", 12, -10)
    s.title:SetText(title)
    return s
end

local function Label(parent, text, y)
    local l = Kit.Text(parent, "body", C.dim)
    l:SetPoint("TOPLEFT", 12, y)
    l:SetWidth(LABEL_W)
    l:SetText(text)
    return l
end

-- A number box bound to a rule field.
local function NumberBox(parent, field, width)
    local box = Kit.Input(parent, width or 60, 24, nil)
    box:SetNumeric(true)
    local function Save(self)
        local rule = Rule()
        local n = tonumber(self:GetText()) or 0
        if rule[field] ~= n then
            rule[field] = n
            Changed()
        end
    end
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:HookScript("OnEditFocusLost", Save)
    box.field = field
    return box
end

function Page:Create(frame, foot)
    self.frame = frame

    -- The list.
    local hint = Kit.Text(frame, "small", C.dim)
    hint:SetPoint("TOPLEFT", 12, -12)
    hint:SetWidth(LIST_W - 24)
    hint:SetText(L.AHW_RULES_HINT)
    self.list = Kit.Table(frame, {
        noHeader = true, rowHeight = 40,
        columns = { { id = "num", width = 22 }, { id = "name" } },
        cell = function(rule, col)
            local list = PostRules:List()
            if col == "num" then
                if rule.default then return "", C.faint end
                for i, r in ipairs(list) do if r == rule then return tostring(i), C.faint end end
            end
            local short = Page:Short(rule)
            local on = rule == state.rule
            return (on and Kit.Paint(rule.name, C.gold) or rule.name) .. "\n" .. Kit.Paint(short, C.dim)
        end,
        isSelected = function(rule) return rule == state.rule end,
        onClick = function(rule)
            state.rule = rule
            Page:Refresh()
        end,
    })
    self.list:SetPoint("TOPLEFT", 0, -44)
    self.list:SetPoint("BOTTOMLEFT", 0, 76)
    self.list:SetWidth(LIST_W)
    local line = Kit.VLine(frame, C.line)
    line:SetPoint("TOPLEFT", LIST_W, 0)
    line:SetPoint("BOTTOMLEFT", LIST_W, 0)

    local new = Kit.Button(frame, L.AHW_RULE_NEW, LIST_W - 24, 26)
    new:SetPoint("BOTTOMLEFT", 12, 42)
    new:SetScript("OnClick", function()
        local rule = PostRules:Add(PostRules.NewRule())
        state.rule = rule
        Page:Refresh()
    end)
    self.up = Kit.Button(frame, L.AHW_RULE_UP, (LIST_W - 30) / 2, 26)
    self.up:SetPoint("BOTTOMLEFT", 12, 10)
    self.up:SetScript("OnClick", function() PostRules:Move(Rule(), -1) Page:Refresh() end)
    self.down = Kit.Button(frame, L.AHW_RULE_DOWN, (LIST_W - 30) / 2, 26)
    self.down:SetPoint("LEFT", self.up, "RIGHT", 6, 0)
    self.down:SetScript("OnClick", function() PostRules:Move(Rule(), 1) Page:Refresh() end)

    -- The editor.
    local ed = CreateFrame("Frame", nil, frame)
    ed:SetPoint("TOPLEFT", LIST_W + 1, 0)
    ed:SetPoint("BOTTOMRIGHT")
    self.ed = ed

    self.name = Kit.Input(ed, 240, 30, nil)
    self.name:SetPoint("TOPLEFT", 14, -10)
    self.name:SetFontObject("GameFontNormalLarge")
    self.name:HookScript("OnEditFocusLost", function(box)
        local rule = Rule()
        local text = (box:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if text ~= "" and not rule.default and rule.name ~= text then
            rule.name = text
            Changed()
        end
    end)
    self.fits = Kit.Text(ed, "small", C.dim)
    self.fits:SetPoint("LEFT", self.name, "RIGHT", 12, 0)
    self.fits:SetPoint("RIGHT", -14, 0)
    self.fits:SetWordWrap(false)

    -- Applies to.
    local applies = Section(ed, L.AHW_RULE_APPLIES)
    applies:SetHeight(150)
    self.applies = applies
    Label(applies, L.AHW_RULE_CATEGORIES, -38)
    self.classes = Kit.Dropdown(applies, 170, function() return ClassesText(Rule()) end, function()
        local rule = Rule()
        local entries = {
            { text = L.AHW_RULE_ANY, radio = function() return not rule.classes or next(rule.classes) == nil end,
              func = function() rule.classes = nil Changed() end },
        }
        for _, c in ipairs(ClassNames()) do
            entries[#entries + 1] = {
                text = c.name,
                checkbox = function() return rule.classes and rule.classes[c.id] or false end,
                func = function()
                    rule.classes = rule.classes or {}
                    rule.classes[c.id] = not rule.classes[c.id] or nil
                    Changed()
                end,
            }
        end
        return entries
    end)
    self.classes:SetPoint("TOPLEFT", LABEL_W + 12, -34)
    Label(applies, L.AHW_RULE_QUALITY, -68)
    self.quality = Kit.Dropdown(applies, 170, function() return QualityText(Rule().quality) end, function()
        local rule = Rule()
        local entries = {}
        for _, q in ipairs(QUALITIES) do
            entries[#entries + 1] = {
                text = QualityText(q), radio = function() return (rule.quality or 0) == q end,
                func = function() rule.quality = q Changed() end,
            }
        end
        return entries
    end)
    self.quality:SetPoint("TOPLEFT", LABEL_W + 12, -64)
    Label(applies, L.AHW_RULE_ILVL, -98)
    self.ilvlMin = NumberBox(applies, "ilvlMin", 56)
    self.ilvlMin:SetPoint("TOPLEFT", LABEL_W + 12, -94)
    local to = Kit.Text(applies, "body", C.dim)
    to:SetPoint("LEFT", self.ilvlMin, "RIGHT", 8, 0)
    to:SetText(L.AHW_RULE_TO)
    self.ilvlMax = NumberBox(applies, "ilvlMax", 56)
    self.ilvlMax:SetPoint("LEFT", to, "RIGHT", 8, 0)
    Label(applies, L.AHW_RULE_ITEMS, -128)
    self.items = Kit.Text(applies, "body")
    self.items:SetPoint("TOPLEFT", LABEL_W + 12, -128)
    self.clearItems = Kit.Button(applies, L.AHW_RULE_CLEAR, 60, 22)
    self.clearItems:SetPoint("TOPRIGHT", -12, -124)
    self.clearItems:SetScript("OnClick", function()
        local rule = Rule()
        rule.items = {}
        Changed()
    end)
    Kit.Tip(self.items, L.AHW_RULE_ITEMS, L.AHW_RULE_ITEMS_TIP)
    self.defaultNote = Kit.Text(applies, "body", C.dim)
    self.defaultNote:SetPoint("TOPLEFT", 12, -38)
    self.defaultNote:SetPoint("RIGHT", -12, 0)
    self.defaultNote:SetText(L.AHW_RULE_DEFAULT_NOTE)

    -- Posting.
    local posting = Section(ed, L.AHW_RULE_POSTING)
    posting:SetHeight(150)
    self.posting = posting
    Label(posting, L.AHW_DURATION, -38)
    self.duration = Kit.Dropdown(posting, 150, function() return DurationText(Rule().duration) end, function()
        local rule = Rule()
        local entries = {}
        for _, d in ipairs({ 0, 1, 2, 3 }) do
            entries[#entries + 1] = {
                text = DurationText(d), radio = function() return (rule.duration or 0) == d end,
                func = function() rule.duration = d > 0 and d or nil Changed() end,
            }
        end
        return entries
    end)
    self.duration:SetPoint("TOPLEFT", LABEL_W + 12, -34)
    Label(posting, L.AHW_RULE_KEEP, -68)
    self.keep = NumberBox(posting, "keep", 70)
    self.keep:SetPoint("TOPLEFT", LABEL_W + 12, -64)
    Label(posting, L.AHW_RULE_STACK, -98)
    self.stack = NumberBox(posting, "stack", 70)
    self.stack:SetPoint("TOPLEFT", LABEL_W + 12, -94)
    local stackNote = Kit.Text(posting, "small", C.dim)
    stackNote:SetPoint("LEFT", self.stack, "RIGHT", 8, 0)
    stackNote:SetText(L.AHW_RULE_STACK_NOTE)

    -- Price.
    local price = Section(ed, L.AHW_RULE_PRICE)
    price:SetHeight(128)
    self.price = price
    Label(price, L.AHW_RULE_START, -38)
    self.start = Kit.Dropdown(price, 170, function()
        return L["AHW_RULE_START_" .. (Rule().start or "lowest"):upper()]
    end, function()
        local rule = Rule()
        local entries = {}
        for _, s in ipairs(PostRules.STARTS) do
            entries[#entries + 1] = {
                text = L["AHW_RULE_START_" .. s:upper()], radio = function() return (rule.start or "lowest") == s end,
                func = function() rule.start = s Changed() end,
            }
        end
        return entries
    end)
    self.start:SetPoint("TOPLEFT", LABEL_W + 12, -34)
    self.undercutLabel = Label(price, L.AHW_RULE_UNDERCUT, -38)
    self.undercut = Kit.Dropdown(price, 120, function()
        return L["AHW_RULE_UNDERCUT_" .. (Rule().undercut or "under"):upper()]
    end, function()
        local rule = Rule()
        local entries = {}
        for _, u in ipairs(PostRules.UNDERCUTS) do
            entries[#entries + 1] = {
                text = L["AHW_RULE_UNDERCUT_" .. u:upper()], radio = function() return (rule.undercut or "under") == u end,
                func = function() rule.undercut = u Changed() end,
            }
        end
        return entries
    end)
    self.percent = NumberBox(price, "percent", 44)
    local pct = Kit.Text(price, "body", C.dim)
    pct:SetPoint("LEFT", self.percent, "RIGHT", 4, 0)
    pct:SetText("%")
    self.pctSign = pct

    Label(price, L.AHW_RULE_FLOOR, -70)
    self.floor = NumberBox(price, "floor", 50)
    self.floor:SetPoint("TOPLEFT", LABEL_W + 12, -66)
    local floorNote = Kit.Text(price, "small", C.dim)
    floorNote:SetPoint("LEFT", self.floor, "RIGHT", 6, 0)
    floorNote:SetText(L.AHW_RULE_PCT_USUAL)
    self.ceilLabel = Label(price, L.AHW_RULE_CEIL, -70)
    self.ceil = NumberBox(price, "ceil", 50)
    local ceilNote = Kit.Text(price, "small", C.dim)
    ceilNote:SetPoint("LEFT", self.ceil, "RIGHT", 6, 0)
    ceilNote:SetText(L.AHW_RULE_PCT_USUAL_NONE)

    Label(price, L.AHW_RULE_BELOW, -96)
    self.belows = {}
    for i, b in ipairs(PostRules.BELOWS) do
        local button = Kit.Button(price, L["AHW_RULE_BELOW_" .. b:upper()], 150, 22)
        if i == 1 then button:SetPoint("TOPLEFT", LABEL_W + 12, -94) else button:SetPoint("LEFT", self.belows[i - 1], "RIGHT", 6, 0) end
        button:SetScript("OnClick", function()
            Rule().below = b
            Changed()
        end)
        button:FitText(90)
        self.belows[i] = button
    end

    -- Try it.
    local try = Kit.Panel(ed, { 0.083, 0.075, 0.043, 1 }, { 0.35, 0.29, 0.09, 1 })
    try:SetHeight(76)
    self.try = try
    local tryTitle = Kit.Text(try, "gold")
    tryTitle:SetPoint("TOPLEFT", 12, -12)
    tryTitle:SetText(L.AHW_RULE_TRY)
    self.tryPick = Kit.Dropdown(try, 230, function()
        return state.tryKey and (Util.NamedLink(state.tryKey) or state.tryKey) or L.AHW_RULE_TRY_PICK
    end, function()
        local entries = {}
        local char = ns.db.characters[ns.charKey]
        local keys = {}
        for key in pairs(char and char.inventory.bags or {}) do keys[#keys + 1] = key end
        table.sort(keys)
        for _, key in ipairs(keys) do
            local name = Util.NamedLink(key)
            if name then
                entries[#entries + 1] = {
                    text = name, radio = function() return state.tryKey == key end,
                    func = function() state.tryKey = key Page:Refresh() end,
                }
            end
        end
        if #entries == 0 then entries[1] = { title = true, text = L.AHW_RULE_TRY_NONE } end
        return entries
    end)
    self.tryPick:SetPoint("LEFT", tryTitle, "RIGHT", 10, 0)
    self.tryText = Kit.Text(try, "small")
    self.tryText:SetPoint("TOPLEFT", 12, -42)
    self.tryText:SetPoint("BOTTOMRIGHT", -12, 8)
    self.tryText:SetJustifyV("TOP")
    self.tryText:SetSpacing(2)

    ed:SetScript("OnSizeChanged", function() Page:Layout() end)

    -- Footer.
    self.status = Kit.Text(foot, "small", C.dim)
    self.status:SetPoint("LEFT", 12, 0)
    self.status:SetPoint("RIGHT", -300, 0)
    self.status:SetText(L.AHW_RULES_FOOT)
    self.status:SetWordWrap(false)
    self.delete = Kit.Button(foot, L.AHW_RULE_DELETE, 90, 28)
    self.delete:SetPoint("RIGHT", -12, 0)
    self.delete:SetScript("OnClick", function()
        local rule = Rule()
        if PostRules:Remove(rule) then state.rule = nil end
        Page:Refresh()
    end)
    self.copy = Kit.Button(foot, L.AHW_RULE_COPY, 100, 28)
    self.copy:SetPoint("RIGHT", self.delete, "LEFT", -8, 0)
    self.copy:SetScript("OnClick", function()
        state.rule = PostRules:Copy(Rule())
        Page:Refresh()
    end)
end

-- Sections side by side on wide windows.
function Page:Layout()
    local ed = self.ed
    local w = ed:GetWidth() - 28
    local half = (w - 10) / 2
    self.applies:ClearAllPoints()
    self.applies:SetPoint("TOPLEFT", 14, -50)
    self.applies:SetWidth(half)
    self.posting:ClearAllPoints()
    self.posting:SetPoint("TOPLEFT", self.applies, "TOPRIGHT", 10, 0)
    self.posting:SetWidth(half)
    self.price:ClearAllPoints()
    self.price:SetPoint("TOPLEFT", self.applies, "BOTTOMLEFT", 0, -10)
    self.price:SetWidth(w)
    self.try:ClearAllPoints()
    self.try:SetPoint("TOPLEFT", self.price, "BOTTOMLEFT", 0, -10)
    self.try:SetWidth(w)
    local right = math.floor(w / 2) + 12
    self.undercutLabel:ClearAllPoints()
    self.undercutLabel:SetPoint("TOPLEFT", right, -38)
    self.undercut:ClearAllPoints()
    self.undercut:SetPoint("TOPLEFT", right + LABEL_W, -34)
    self.percent:ClearAllPoints()
    self.percent:SetPoint("LEFT", self.undercut, "RIGHT", 6, 0)
    self.ceilLabel:ClearAllPoints()
    self.ceilLabel:SetPoint("TOPLEFT", right, -70)
    self.ceil:ClearAllPoints()
    self.ceil:SetPoint("TOPLEFT", right + LABEL_W, -66)
end

-- One line under a rule's name in the list.
function Page:Short(rule)
    local u = rule.undercut == "match" and L.AHW_RULE_SHORT_MATCH
        or (rule.undercut == "percent" and L.AHW_RULE_SHORT_PCT:format(tonumber(rule.percent) or 0))
        or L.AHW_RULE_SHORT_UNDER
    if (rule.floor or 0) > 0 then u = u .. ", " .. L.AHW_RULE_SHORT_FLOOR:format(rule.floor) end
    return u
end

local function SetBox(box, value)
    if not box:HasFocus() then box:SetText(tostring(value or 0)) end
end

function Page:Refresh()
    if not self.frame then return end
    local rule = Rule()
    self.list:SetData(PostRules:List())
    self:Layout()

    if not self.name:HasFocus() then self.name:SetText(rule.name or "") end
    self.name:SetEnabled(not rule.default)
    local char = ns.db.characters[ns.charKey]
    local bags = char and char.inventory.bags or {}
    local n = PostRules:CountFits(rule, bags)
    self.fits:SetText(rule.default and L.AHW_RULE_FITS_DEFAULT:format(n) or L.AHW_RULE_FITS:format(n))

    for _, region in ipairs({ self.classes, self.quality, self.ilvlMin, self.ilvlMax, self.items, self.clearItems }) do
        region:SetShown(not rule.default)
    end
    for _, child in ipairs({ self.applies:GetRegions() }) do
        if child ~= self.applies.title and child ~= self.defaultNote and child:GetObjectType() == "FontString" then
            child:SetShown(not rule.default)
        end
    end
    self.defaultNote:SetShown(rule.default and true or false)
    self.classes:Update()
    self.quality:Update()
    SetBox(self.ilvlMin, rule.ilvlMin)
    SetBox(self.ilvlMax, rule.ilvlMax)
    local picked = 0
    for _ in pairs(rule.items or {}) do picked = picked + 1 end
    self.items:SetText(L.AHW_RULE_N_ITEMS:format(picked))
    self.clearItems:SetEnabled(picked > 0)

    self.duration:Update()
    SetBox(self.keep, rule.keep)
    SetBox(self.stack, rule.stack)
    self.start:Update()
    self.undercut:Update()
    SetBox(self.percent, rule.percent)
    local isPct = rule.undercut == "percent"
    self.percent:SetShown(isPct)
    self.pctSign:SetShown(isPct)
    SetBox(self.floor, rule.floor)
    SetBox(self.ceil, rule.ceil)
    for i, b in ipairs(PostRules.BELOWS) do
        self.belows[i]:SetActive((rule.below or "hold") == b)
    end

    local list = PostRules:List()
    local first, last = list[1] == rule, list[#list - 1] == rule
    self.up:SetEnabled(not rule.default and not first)
    self.down:SetEnabled(not rule.default and not last)
    self.delete:SetEnabled(not rule.default)

    -- Try it.
    self.tryPick:Update()
    if state.tryKey then
        local link = ns.db.links[state.tryKey]
        local s = ns.Rules:SuggestPrice(state.tryKey, link)
        local text = ns.PostRules.Explain(s, Kit.Money)
        if s.rule and s.rule ~= rule then
            text = L.AHW_RULE_TRY_OTHER:format(s.rule.name) .. " " .. text
        end
        self.tryText:SetText(text)
    else
        self.tryText:SetText(L.AHW_RULE_TRY_HINT)
    end
end

function Page:OnShow(arg)
    if type(arg) == "table" and arg.name then state.rule = arg end
end

AHWindow:Register(Page)
ns.AHRulesPage = Page
