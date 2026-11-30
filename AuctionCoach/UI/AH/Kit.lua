-- Auction Coach - building blocks for the Auction House window.
--
-- Borders and dividers are plain textures sized to whole screen pixels
-- (PixelUtil), never backdrop edges. A one-unit line at a UI scale under
-- 1.0, or on a 1440p or 4K screen, can round to zero pixels and vanish, or
-- to two and look thick; snapping every line to exactly one real pixel, and
-- snapping again whenever the UI scale, the screen size or the window's own
-- size setting changes, keeps every edge the same on every screen.

local _, ns = ...
local L, Util = ns.L, ns.Util

local Kit = {}
ns.AHKit = Kit

local WHITE = "Interface\\Buttons\\WHITE8x8"

Kit.C = {
    bg = { 0.043, 0.047, 0.063, 0.98 },
    panel = { 0.055, 0.059, 0.078, 1 },
    field = { 0.027, 0.031, 0.043, 1 },
    button = { 0.10, 0.11, 0.14, 1 },
    buttonOff = { 0.07, 0.075, 0.09, 1 },
    primary = { 0.23, 0.18, 0.04, 1 },
    active = { 0.16, 0.17, 0.22, 1 },
    line = { 0.165, 0.176, 0.216, 1 },
    border = { 0.23, 0.243, 0.294, 1 },
    gold = { 1, 0.82, 0.15, 1 },
    goldDim = { 0.54, 0.48, 0.23, 1 },
    text = { 0.9, 0.9, 0.92, 1 },
    dim = { 0.62, 0.62, 0.66, 1 },
    faint = { 0.35, 0.37, 0.41, 1 },
    band = { 1, 1, 1, 0.025 },
    hover = { 1, 1, 1, 0.05 },
    sel = { 0.15, 0.157, 0.21, 1 },
    good = { 0.42, 0.85, 0.6, 1 },
    warn = { 1, 0.7, 0.36, 1 },
    bad = { 1, 0.6, 0.55, 1 },
    blue = { 0.36, 0.68, 1, 1 },
    purple = { 0.81, 0.58, 1, 1 },
}
local C = Kit.C

local function Color(tex, c)
    tex:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
end
Kit.Color = Color

-- Hex for |c codes, from a colour table.
function Kit.Hex(c)
    return string.format("ff%02x%02x%02x", math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255))
end

function Kit.Paint(text, c)
    return "|c" .. Kit.Hex(c) .. tostring(text) .. "|r"
end

-- ---------------------------------------------------------------------
-- Pixel lines
-- ---------------------------------------------------------------------

local snapped = setmetatable({}, { __mode = "k" })

local function Snap(tex)
    local size = snapped[tex]
    if not size then return end
    -- Something shrunk out of sight (Blizzard's Auction House while ours is
    -- open): one pixel there is huge, so leave it until it's back.
    local scale = tex.GetEffectiveScale and tex:GetEffectiveScale()
    if scale and scale < 0.05 then return end
    if PixelUtil and PixelUtil.SetHeight then
        if size.h then PixelUtil.SetHeight(tex, size.h, size.h) end
        if size.w then PixelUtil.SetWidth(tex, size.w, size.w) end
    else
        if size.h then tex:SetHeight(size.h) end
        if size.w then tex:SetWidth(size.w) end
    end
end

-- Snaps every line again. Called when the UI scale or screen changes, and
-- by the window after it changes its own scale.
function Kit.Resnap()
    for tex in pairs(snapped) do Snap(tex) end
end

local function Track(tex, w, h)
    snapped[tex] = { w = w, h = h }
    Snap(tex)
    return tex
end

-- A one-pixel horizontal line; anchor its left and right yourself.
function Kit.HLine(parent, c, layer)
    local tex = parent:CreateTexture(nil, layer or "BORDER")
    Color(tex, c or C.line)
    return Track(tex, nil, 1)
end

-- A one-pixel vertical line; anchor its top and bottom yourself.
function Kit.VLine(parent, c, layer)
    local tex = parent:CreateTexture(nil, layer or "BORDER")
    Color(tex, c or C.line)
    return Track(tex, 1, nil)
end

-- A one-pixel border just inside the frame's edges. Returns the four
-- lines; frame.SetBorderColor recolours them.
function Kit.Border(frame, c, layer)
    c = c or C.border
    local top = Kit.HLine(frame, c, layer)
    top:SetPoint("TOPLEFT")
    top:SetPoint("TOPRIGHT")
    local bottom = Kit.HLine(frame, c, layer)
    bottom:SetPoint("BOTTOMLEFT")
    bottom:SetPoint("BOTTOMRIGHT")
    local left = Kit.VLine(frame, c, layer)
    left:SetPoint("TOPLEFT")
    left:SetPoint("BOTTOMLEFT")
    local right = Kit.VLine(frame, c, layer)
    right:SetPoint("TOPRIGHT")
    right:SetPoint("BOTTOMRIGHT")
    local lines = { top, bottom, left, right }
    frame.SetBorderColor = function(_, nc)
        for _, line in ipairs(lines) do Color(line, nc) end
    end
    return lines
end

function Kit.Fill(frame, c, layer, sub)
    local tex = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
    tex:SetAllPoints()
    Color(tex, c or C.panel)
    return tex
end

-- A plain frame with a fill and a border.
function Kit.Panel(parent, bg, border)
    local frame = CreateFrame("Frame", nil, parent)
    frame.bg = Kit.Fill(frame, bg or C.panel)
    Kit.Border(frame, border or C.line)
    return frame
end

-- ---------------------------------------------------------------------
-- Text
-- ---------------------------------------------------------------------

-- template: "body" (12), "small" (10), "gold", "title", "big", "huge".
local TEMPLATES = {
    body = "GameFontHighlight", small = "GameFontHighlightSmall", gold = "GameFontNormal",
    title = "GameFontNormalLarge", big = "GameFontHighlightLarge", huge = "GameFontNormalHuge",
    goldSmall = "GameFontNormalSmall",
}

function Kit.Text(parent, template, c, justify, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY", TEMPLATES[template or "body"] or template)
    if c then fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

-- Money with gold and silver always shown, for prices that must be exact.
function Kit.Money(copper)
    copper = math.floor(tonumber(copper) or 0)
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local cop = copper % 100
    local parts = {}
    if gold > 0 then parts[#parts + 1] = L.MONEY_GOLD:format(BreakUpLargeNumbers(gold)) end
    if silver > 0 or (gold > 0 and cop > 0) then parts[#parts + 1] = L.MONEY_SILVER:format(silver) end
    if cop > 0 or #parts == 0 then parts[#parts + 1] = L.MONEY_COPPER:format(cop) end
    return table.concat(parts, " ")
end

-- The same with the game's coin icons.
function Kit.MoneyIcons(copper)
    if GetMoneyString then return GetMoneyString(math.floor(tonumber(copper) or 0), true) end
    return Util.FormatMoneyIcons(copper)
end

function Kit.Number(n)
    n = math.floor((tonumber(n) or 0) + 0.5)
    return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n)
end

-- The game's crafting quality icon for an item (Midnight's silver and gold
-- stars, or the older tiers) as text markup, or nil for items without one.
local qualityCache = {}

local function AtlasMarkup(atlas, size)
    if type(atlas) == "string" and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        return CreateAtlasMarkup(atlas, size, size)
    end
end

local function Try(fn, ...)
    if not fn then return nil end
    local ok, result = pcall(fn, ...)
    return ok and result or nil
end

function Kit.QualityMarkup(itemID, size)
    if not itemID or not C_TradeSkillUI then return nil end
    local cached = qualityCache[itemID]
    if cached ~= nil then return cached or nil end
    size = size or 14
    local markup
    for _, get in ipairs({ C_TradeSkillUI.GetItemReagentQualityInfo or false, C_TradeSkillUI.GetItemCraftedQualityInfo or false }) do
        local info = get and Try(get, itemID)
        if type(info) == "table" then
            markup = AtlasMarkup(info.iconSmall, size) or AtlasMarkup(info.iconChat, size)
                or AtlasMarkup(info.iconInventory, size)
            if markup then break end
        end
    end
    if not markup then
        local q = Try(C_TradeSkillUI.GetItemReagentQualityByItemInfo, itemID)
            or Try(C_TradeSkillUI.GetItemCraftedQualityByItemInfo, itemID)
        if type(q) == "number" then
            markup = AtlasMarkup("Professions-Icon-Quality-Tier" .. q .. "-Small", size)
                or AtlasMarkup("Professions-ChatIcon-Quality-Tier" .. q, size)
        end
    end
    -- Remember "none" only once the item has loaded: before that the game
    -- may not know its quality yet.
    if markup or (C_Item and C_Item.IsItemDataCachedByID and C_Item.IsItemDataCachedByID(itemID)) then
        qualityCache[itemID] = markup or false
    end
    return markup
end

-- ---------------------------------------------------------------------
-- Buttons
-- ---------------------------------------------------------------------

local function PaintButton(b)
    local enabled = b:IsEnabled()
    local bg, border, text
    if not enabled then
        bg, border, text = C.buttonOff, C.line, C.faint
    elseif b.style == "primary" then
        bg, border, text = C.primary, C.gold, C.gold
    elseif b.active then
        bg, border, text = C.active, C.gold, C.gold
    else
        bg, border, text = C.button, C.border, C.text
    end
    Color(b.bg, bg)
    b:SetBorderColor(border)
    b.label:SetTextColor(text[1], text[2], text[3])
end

-- A flat button. style "primary" is the gold one for the page's main action.
-- b:SetActive(true) shows a toggle as on.
function Kit.Button(parent, text, width, height, style)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width or 90, height or 26)
    b.style = style
    b.bg = Kit.Fill(b, C.button)
    Kit.Border(b, C.border)
    b.label = Kit.Text(b, style == "primary" and "gold" or "body", nil, "CENTER")
    b.label:SetPoint("LEFT", 6, 0)
    b.label:SetPoint("RIGHT", -6, 0)
    b.label:SetWordWrap(false)
    b:SetFontString(b.label)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", -1, 1)
    Color(hl, C.hover)
    if text then b:SetText(text) end
    function b:SetActive(on)
        self.active = on and true or false
        PaintButton(self)
    end
    function b:SetStyle(s)
        self.style = s
        PaintButton(self)
    end
    -- Width to fit the label, at least min.
    function b:FitText(min)
        self:SetWidth(math.max(min or 0, math.ceil(self.label:GetStringWidth()) + 24))
    end
    b:HookScript("OnEnable", PaintButton)
    b:HookScript("OnDisable", PaintButton)
    b:SetMotionScriptsWhileDisabled(true)
    PaintButton(b)
    return b
end

-- Tooltip text on hover for any frame.
function Kit.Tip(frame, title, text)
    frame:HookScript("OnEnter", function(self)
        local t = type(title) == "function" and title(self) or title
        if not t then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(t, 1, 1, 1, 1, true)
        local body = type(text) == "function" and text(self) or text
        if body then GameTooltip:AddLine(body, nil, nil, nil, true) end
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- ---------------------------------------------------------------------
-- Inputs
-- ---------------------------------------------------------------------

function Kit.Input(parent, width, height, onEnter)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetSize(width or 120, height or 26)
    box:SetAutoFocus(false)
    box:SetFontObject("GameFontHighlight")
    box:SetTextInsets(7, 7, 0, 0)
    box.bg = Kit.Fill(box, C.field)
    Kit.Border(box, C.border)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        if onEnter then onEnter(self) end
    end)
    box:SetScript("OnEditFocusGained", function(self) self:SetBorderColor(C.goldDim) end)
    box:SetScript("OnEditFocusLost", function(self) self:SetBorderColor(C.border) end)
    -- Grey hint text while empty.
    box.hint = Kit.Text(box, "body", C.faint)
    box.hint:SetPoint("LEFT", 7, 0)
    box:HookScript("OnTextChanged", function(self)
        self.hint:SetShown(self:GetText() == "" and not self:HasFocus())
    end)
    box:HookScript("OnEditFocusGained", function(self) self.hint:Hide() end)
    box:HookScript("OnEditFocusLost", function(self) self.hint:SetShown(self:GetText() == "") end)
    function box:SetHint(text) self.hint:SetText(text or "") end
    return box
end

-- ---------------------------------------------------------------------
-- Menus and dropdowns
-- ---------------------------------------------------------------------

-- entries: { { text, func, radio = selectedFn | checkbox = checkedFn | title = true }, ... }
function Kit.Menu(owner, entries)
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner, function(_, root)
            for _, e in ipairs(entries) do
                if e.title then
                    root:CreateTitle(e.text)
                elseif e.radio then
                    root:CreateRadio(e.text, function() return e.radio() end, function() e.func() end)
                elseif e.checkbox then
                    root:CreateCheckbox(e.text, function() return e.checkbox() end, function() e.func() end)
                else
                    root:CreateButton(e.text, function() e.func() end)
                end
            end
        end)
        return
    end
    -- No menu system: step to the next choice.
    local radios, current = {}, nil
    for _, e in ipairs(entries) do
        if e.radio then
            radios[#radios + 1] = e
            if e.radio() then current = #radios end
        end
    end
    if #radios > 0 then radios[(current or 0) % #radios + 1].func() end
end

-- A button showing the current choice that opens a menu of choices.
-- getText() -> label; entries() -> Kit.Menu entries.
function Kit.Dropdown(parent, width, getText, entries, height)
    local b = Kit.Button(parent, "", width, height or 24)
    b.label:ClearAllPoints()
    b.label:SetPoint("LEFT", 8, 0)
    b.label:SetPoint("RIGHT", -20, 0)
    b.label:SetJustifyH("LEFT")
    local arrow = b:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(10, 10)
    arrow:SetPoint("RIGHT", -7, 0)
    arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
    arrow:SetRotation(-math.pi / 2)
    arrow:SetVertexColor(C.gold[1], C.gold[2], C.gold[3])
    function b:Update() self:SetText(getText() or "") end
    b:SetScript("OnClick", function(self)
        Kit.Menu(self, entries())
    end)
    b:Update()
    return b
end

-- An on/off switch. get() -> bool, set(bool).
function Kit.Toggle(parent, get, set)
    local t = CreateFrame("Button", nil, parent)
    t:SetSize(36, 18)
    t.bg = Kit.Fill(t, C.field)
    Kit.Border(t, C.border)
    t.knob = t:CreateTexture(nil, "ARTWORK")
    t.knob:SetSize(12, 12)
    function t:Update()
        local on = get()
        self.knob:ClearAllPoints()
        self.knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
        Color(self.knob, on and C.gold or C.faint)
        self:SetBorderColor(on and C.goldDim or C.border)
    end
    t:SetScript("OnClick", function(self)
        set(not get())
        self:Update()
    end)
    t:Update()
    return t
end

-- ---------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------
--
-- Kit.Table(parent, {
--   columns = { { id, title, width (nil = share the rest), align }, ... },
--   rowHeight = 26, noHeader = false,
--   cell = function(data, colID) return text, color end,
--   icon = function(data) return texture end,      -- first column
--   isHeader = function(data) return bool end,      -- gold group rows
--   isSelected = function(data) return bool end,
--   onClick = function(data, button, row) end,
--   onEnter = function(data, row) end,              -- tooltip
--   action = { width, text = function(data) return text or nil end,
--              onClick = function(data) end, style },
-- })
-- t:SetData(list), t:Refresh(), t:ScrollToTop().

local SCROLLBAR = 6
local tables = setmetatable({}, { __mode = "k" })

-- Redraws every table on screen from the data it already has: cheap, for
-- item names arriving, where nothing needs working out again.
function Kit.RedrawTables()
    for t in pairs(tables) do
        if t:IsVisible() then t:Refresh() end
    end
end

function Kit.Table(parent, opts)
    local t = CreateFrame("Frame", nil, parent)
    tables[t] = true
    t.opts = opts
    t.data = {}
    t.offset = 0
    t.rows = {}
    local rowHeight = opts.rowHeight or 26
    local headerHeight = opts.noHeader and 0 or 26

    if not opts.noHeader then
        t.header = CreateFrame("Frame", nil, t)
        t.header:SetPoint("TOPLEFT")
        t.header:SetPoint("TOPRIGHT")
        t.header:SetHeight(headerHeight)
        t.header.cells = {}
        t.header.buttons = {}
        for i, col in ipairs(opts.columns) do
            -- Sortable columns get a clickable title.
            local holder = t.header
            if opts.sorts and opts.sorts[col.id] then
                local b = CreateFrame("Button", nil, t.header)
                b:SetHeight(headerHeight)
                local hl = b:CreateTexture(nil, "HIGHLIGHT")
                hl:SetAllPoints()
                Kit.Color(hl, C.hover)
                b:SetScript("OnClick", function() t:SortBy(col.id) end)
                t.header.buttons[i] = b
                holder = b
            end
            local fs = Kit.Text(holder, "goldSmall", nil, col.align or "LEFT")
            fs:SetText(col.title or "")
            fs:SetWordWrap(false)
            if holder ~= t.header then
                fs:SetPoint("LEFT", 0, 0)
                fs:SetPoint("RIGHT", 0, 0)
            end
            t.header.cells[i] = fs
        end
        local line = Kit.HLine(t.header, C.line)
        line:SetPoint("BOTTOMLEFT")
        line:SetPoint("BOTTOMRIGHT")
    end

    t.body = CreateFrame("Frame", nil, t)
    t.body:SetPoint("TOPLEFT", 0, -headerHeight)
    t.body:SetPoint("BOTTOMRIGHT")
    t.body:SetClipsChildren(true)

    t.track = CreateFrame("Button", nil, t)
    t.track:SetPoint("TOPRIGHT", t.body, "TOPRIGHT", 0, 0)
    t.track:SetPoint("BOTTOMRIGHT", t.body, "BOTTOMRIGHT", 0, 0)
    t.track:SetWidth(SCROLLBAR)
    t.thumb = t.track:CreateTexture(nil, "ARTWORK")
    Color(t.thumb, C.border)
    t.thumb:SetWidth(SCROLLBAR - 2)
    t.track:SetScript("OnClick", function(self)
        local _, y = GetCursorPosition()
        local scale = self:GetEffectiveScale()
        local top = self:GetTop() or 0
        local frac = math.min(1, math.max(0, (top - y / scale) / math.max(1, self:GetHeight())))
        t.offset = math.floor(frac * t:MaxOffset() + 0.5)
        t:Refresh()
    end)

    local function Widths()
        local total = t:GetWidth() - SCROLLBAR - 4
        local fixed, flex = 0, 0
        for _, col in ipairs(opts.columns) do
            if col.width then fixed = fixed + col.width else flex = flex + 1 end
        end
        if opts.action then fixed = fixed + opts.action.width + 6 end
        local share = flex > 0 and math.max(40, (total - fixed) / flex) or 0
        local x, out = 0, {}
        for i, col in ipairs(opts.columns) do
            local w = col.width or share
            out[i] = { x = x, w = w }
            x = x + w
        end
        return out, x
    end

    local function NewRow(index)
        local row = CreateFrame("Button", nil, t.body)
        row:SetHeight(rowHeight)
        row:SetPoint("TOPLEFT", 0, -(index - 1) * rowHeight)
        row:SetPoint("RIGHT", t.body, "RIGHT", -SCROLLBAR - 2, 0)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row.band = row:CreateTexture(nil, "BACKGROUND", nil, 1)
        row.band:SetAllPoints()
        row.selTex = row:CreateTexture(nil, "BACKGROUND", nil, 2)
        row.selTex:SetAllPoints()
        Color(row.selTex, C.sel)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        Color(hl, C.hover)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(rowHeight - 8, rowHeight - 8)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.cells = {}
        for i, col in ipairs(opts.columns) do
            local fs = Kit.Text(row, "body", nil, col.align or "LEFT")
            fs:SetWordWrap(false)
            row.cells[i] = fs
        end
        if opts.action then
            row.action = Kit.Button(row, "", opts.action.width, rowHeight - 6, opts.action.style)
            row.action:SetPoint("RIGHT", -4, 0)
            row.action:SetScript("OnClick", function() if row.data then opts.action.onClick(row.data, row) end end)
        end
        row:SetScript("OnClick", function(self, button)
            if self.data and opts.onClick and not (opts.isHeader and opts.isHeader(self.data)) then
                opts.onClick(self.data, button, self)
            end
        end)
        row:SetScript("OnEnter", function(self)
            if self.data and opts.onEnter then opts.onEnter(self.data, self) end
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row:EnableMouseWheel(false)
        return row
    end

    -- From the table's own size: its body's isn't worked out yet the first
    -- time a fixed-width table is laid out.
    function t:Visible()
        return math.max(1, math.floor(((self:GetHeight() or 0) - headerHeight) / rowHeight))
    end

    function t:MaxOffset()
        return math.max(0, #self.data - self:Visible())
    end

    function t:Layout()
        self.laidW, self.laidH = self:GetWidth(), self:GetHeight()
        local widths = Widths()
        if self.header then
            for i, fs in ipairs(self.header.cells) do
                local b = self.header.buttons[i]
                if b then
                    b:ClearAllPoints()
                    b:SetPoint("LEFT", widths[i].x + 6, 0)
                    b:SetWidth(math.max(1, widths[i].w - 12))
                else
                    fs:ClearAllPoints()
                    fs:SetPoint("LEFT", widths[i].x + 6, 0)
                    fs:SetWidth(math.max(1, widths[i].w - 12))
                end
            end
        end
        local need = self:Visible()
        for i = #self.rows + 1, need do self.rows[i] = NewRow(i) end
        for _, row in ipairs(self.rows) do
            for i, fs in ipairs(row.cells) do
                local x = widths[i].x + 6
                if i == 1 and opts.icon then x = x + rowHeight - 4 end
                fs:ClearAllPoints()
                fs:SetPoint("LEFT", x, 0)
                fs:SetWidth(math.max(1, widths[i].w - 12 - (x - widths[i].x - 6)))
            end
            row.icon:ClearAllPoints()
            row.icon:SetPoint("LEFT", 6, 0)
        end
        self:Refresh()
    end

    function t:Refresh()
        -- Laid out at another size (or before it had one): lay out again first.
        if not self.laying and (self:GetWidth() ~= self.laidW or self:GetHeight() ~= self.laidH) then
            self.laying = true
            self:Layout()
            self.laying = false
            return
        end
        self.offset = math.max(0, math.min(self.offset, self:MaxOffset()))
        local visible = self:Visible()
        for i, row in ipairs(self.rows) do
            local data = (i <= visible) and self.data[self.offset + i] or nil
            row.data = data
            if not data then
                row:Hide()
            else
                row:Show()
                local header = opts.isHeader and opts.isHeader(data)
                local index = self.offset + i
                if header then
                    Color(row.band, { 1, 1, 1, 0.045 })
                elseif index % 2 == 0 then
                    Color(row.band, C.band)
                else
                    Color(row.band, { 0, 0, 0, 0 })
                end
                row.selTex:SetShown(not header and opts.isSelected and opts.isSelected(data) or false)
                local tex = not header and opts.icon and opts.icon(data)
                row.icon:SetShown(tex and true or false)
                if tex then row.icon:SetTexture(tex) end
                for c, col in ipairs(opts.columns) do
                    local text, color = opts.cell(data, col.id)
                    row.cells[c]:SetText(text or "")
                    color = color or (header and C.gold) or C.text
                    row.cells[c]:SetTextColor(color[1], color[2], color[3], color[4] or 1)
                end
                if row.action then
                    local label = not header and opts.action.text(data)
                    row.action:SetShown(label and true or false)
                    if label then row.action:SetText(label) end
                end
            end
        end
        local max = self:MaxOffset()
        self.track:SetShown(max > 0)
        if max > 0 then
            local h = self.track:GetHeight()
            local thumb = math.max(20, h * visible / #self.data)
            self.thumb:SetHeight(thumb)
            self.thumb:ClearAllPoints()
            self.thumb:SetPoint("TOP", self.track, "TOP", 0, -(h - thumb) * (self.offset / max))
        end
    end

    -- Sorting: opts.sorts = { [colID] = function(data) return value end },
    -- opts.sortDesc = { [colID] = true } for columns that start high to low.
    -- Clicking a title sorts by it; clicking it again flips the order.
    -- Empty values always go last.
    local ARROW_UP = " |TInterface\\Buttons\\Arrow-Up-Up:10:10:0:-2|t"
    local ARROW_DOWN = " |TInterface\\Buttons\\Arrow-Down-Up:10:10:0:2|t"

    function t:ApplySort()
        local raw = self.raw or {}
        local key = self.sortCol and opts.sorts and opts.sorts[self.sortCol]
        if not key then
            self.data = raw
        else
            local list, values = {}, {}
            for i, d in ipairs(raw) do
                list[i] = d
                values[d] = key(d)
            end
            local index = {}
            for i, d in ipairs(raw) do index[d] = i end
            local asc = self.sortAsc
            table.sort(list, function(a, b)
                local va, vb = values[a], values[b]
                if va == nil and vb == nil then return index[a] < index[b] end
                if va == nil then return false end
                if vb == nil then return true end
                if va == vb then return index[a] < index[b] end
                if asc then return va < vb end
                return va > vb
            end)
            self.data = list
        end
        if self.header then
            for i, col in ipairs(opts.columns) do
                local title = col.title or ""
                if col.id == self.sortCol then title = title .. (self.sortAsc and ARROW_UP or ARROW_DOWN) end
                self.header.cells[i]:SetText(title)
            end
        end
    end

    function t:SortBy(colID)
        if self.sortCol == colID then
            self.sortAsc = not self.sortAsc
        else
            self.sortCol = colID
            self.sortAsc = not (opts.sortDesc and opts.sortDesc[colID])
        end
        self:ApplySort()
        self.offset = 0
        self:Refresh()
    end

    function t:SetData(list)
        self.raw = list or {}
        self:ApplySort()
        self:Refresh()
    end

    function t:ScrollToTop()
        self.offset = 0
        self:Refresh()
    end

    -- Scrolls so data item index is visible.
    function t:ShowIndex(index)
        local visible = self:Visible()
        if index <= self.offset then
            self.offset = index - 1
        elseif index > self.offset + visible then
            self.offset = index - visible
        end
        self:Refresh()
    end

    t:EnableMouseWheel(true)
    t:SetScript("OnMouseWheel", function(self, delta)
        self.offset = self.offset - delta * 3
        self:Refresh()
    end)
    t:SetScript("OnSizeChanged", function(self) self:Layout() end)
    t:SetScript("OnShow", function(self) C_Timer.After(0, function() self:Refresh() end) end)
    return t
end

-- ---------------------------------------------------------------------
-- Snap lines again whenever the pixel size changes.
-- ---------------------------------------------------------------------

for _, event in ipairs({ "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
    ns.Events:On(event, function() C_Timer.After(0, Kit.Resnap) end)
end
