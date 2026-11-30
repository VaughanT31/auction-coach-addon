-- Auction Coach - the Auction House window.
--
-- +---------------------------------------------------------------------+
-- | [AC] Auction House  Auction Coach     (o Prices 12 min) [Scan] gold x |
-- +----------+----------------------------------------------------------+
-- | Today  7 |                                                          |
-- | Buy      |                     page                                 |
-- | Sell   6 |                                                          |
-- | Auctions |                                                          |
-- | Shopping |                                                          |
-- | Rules    |                                                          |
-- | Settings |                                                          |
-- | Blizzard |                                                          |
-- +----------+----------------------------------------------------------+
-- | page footer: status text and the page's action buttons              |
-- +---------------------------------------------------------------------+
--
-- Blizzard's AuctionHouseFrame has to stay open while the Auction House is
-- in use: hiding it closes the Auction House. So in our view it stays open,
-- see-through, shrunk and ignoring the mouse, and this window sits on top.
-- "Blizzard view" puts it back; Blizzard's window gets an "Auction Coach"
-- button to come back. The choice is remembered (settings.ahView) unless
-- "Remember the last view" is off. Closing this window closes the AH.

local _, ns = ...
local L, Util = ns.L, ns.Util
local Kit = ns.AHKit
local C = Kit.C

local AHWindow = {}
ns.AHWindow = AHWindow

local TOP, RAIL, FOOT = 44, 150, 46
local MIN_W, MIN_H = 940, 580

local window
local pages, order = {}, {}
local current
local blizzardHidden = false
local saved -- Blizzard frame's scale and alpha before we hid it
local sessionView -- this visit's view when "remember" is off

local function Settings()
    return ns.db and ns.db.settings or {}
end

-- ---------------------------------------------------------------------
-- Queries: the AH answers one request at a time, so searches wait their
-- turn instead of being dropped.
-- ---------------------------------------------------------------------

local Query = {}
AHWindow.Query = Query
local queue = {}
local pumping

local function Ready()
    return not C_AuctionHouse.IsThrottledMessageSystemReady or C_AuctionHouse.IsThrottledMessageSystemReady()
end

local function Pump()
    if pumping then return end
    pumping = true
    while #queue > 0 and Ready() do
        local q = table.remove(queue, 1)
        local ok, err = pcall(q.fn)
        if not ok then geterrorhandler()(err) end
        break -- one per ready signal
    end
    pumping = false
end

-- Runs fn now if the AH is free, else when it is. A newer request with the
-- same id replaces a waiting one.
function Query:Run(id, fn)
    for i = #queue, 1, -1 do
        if queue[i].id == id then table.remove(queue, i) end
    end
    if #queue == 0 and Ready() then
        fn()
    else
        queue[#queue + 1] = { id = id, fn = fn }
    end
end

function Query:Busy()
    return #queue > 0 or not Ready()
end

ns.Events:On("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", Pump)
ns.Events:On("AUCTION_HOUSE_CLOSED", function() wipe(queue) end)
C_Timer.NewTicker(0.5, function() if #queue > 0 then Pump() end end)

-- ---------------------------------------------------------------------
-- Blizzard's frame
-- ---------------------------------------------------------------------

-- Blizzard's frame has to stay shown (hiding it closes the Auction House),
-- so while ours is up it's made invisible and moved far off screen. It used
-- to be shrunk instead, but Blizzard sizes some of its own lines by the
-- screen pixel, and lines sized while shrunk came back huge.
local OFFSCREEN = -20000
local moving = false       -- our own SetPoint calls, not Blizzard's
local movePending = false
local pointHooked = false

local function MoveAway(f)
    moving = true
    f:ClearAllPoints()
    f:SetPoint("TOPRIGHT", UIParent, "TOPLEFT", OFFSCREEN, 0)
    moving = false
end

-- Where Blizzard put its frame, to put it back there (and to open ours there).
local function Capture(f)
    local points = {}
    for i = 1, f:GetNumPoints() or 0 do
        local p = { f:GetPoint(i) }
        if p[4] == OFFSCREEN then return end -- ours, not Blizzard's
        points[i] = p
    end
    if #points == 0 then return end
    saved.points = points
    saved.left, saved.top = f:GetLeft(), f:GetTop()
end

local function HideBlizzard()
    local f = AuctionHouseFrame
    if not f or blizzardHidden then return end
    saved = { alpha = f:GetAlpha(), mouse = f:IsMouseEnabled() }
    Capture(f)
    f:SetAlpha(0)
    f:EnableMouse(false)
    blizzardHidden = true
    MoveAway(f)
    if not pointHooked then
        pointHooked = true
        -- Blizzard places its panels itself (on open, or when another panel
        -- opens): note the new spot and move it away again, once all of its
        -- points are set.
        hooksecurefunc(f, "SetPoint", function(self)
            if not blizzardHidden or moving or movePending then return end
            movePending = true
            C_Timer.After(0, function()
                movePending = false
                if blizzardHidden then
                    Capture(self)
                    MoveAway(self)
                end
            end)
        end)
    end
end

local function RestoreBlizzard()
    local f = AuctionHouseFrame
    if not f or not blizzardHidden then return end
    blizzardHidden = false
    moving = true
    f:ClearAllPoints()
    local points = saved and saved.points
    if points then
        for _, p in ipairs(points) do f:SetPoint(unpack(p)) end
    else
        f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
    end
    moving = false
    f:SetAlpha(saved and saved.alpha or 1)
    f:EnableMouse(saved == nil or saved.mouse)
    Kit.Resnap()
end

local function WantCoachView()
    local s = Settings()
    if s.ahRemember == false and sessionView then return sessionView == "coach" end
    return s.ahView ~= "blizzard"
end

local function SetView(view)
    local s = Settings()
    sessionView = view
    if s.ahRemember ~= false then s.ahView = view end
end

local switchButton
local hooked = false

-- Hides Blizzard's frame the moment it shows, before it's ever drawn, when
-- our view is wanted. Its own OnShow runs before the AUCTION_HOUSE_SHOW
-- handlers here could, so waiting for those showed it for a frame.
local function HookBlizzard()
    if hooked or not AuctionHouseFrame then return end
    hooked = true
    AuctionHouseFrame:HookScript("OnShow", function()
        if ns.db and WantCoachView() then HideBlizzard() end
    end)
    -- Right-clicking a bag item at the Auction House hands it to Blizzard's
    -- (hidden) sell tab. With our window up, open it on our Sell page too.
    if AuctionHouseFrame.SetPostItem then
        hooksecurefunc(AuctionHouseFrame, "SetPostItem", function(_, itemLocation)
            if not (window and window:IsShown()) or not itemLocation then return end
            local ok, link = pcall(C_Item.GetItemLink, itemLocation)
            local key = ok and link and Util.ItemKeyFromLink(link)
            if key then AHWindow:Show("sell", { key = key, fromBag = true }) end
        end)
    end
end

-- The switch button sits in Blizzard's tab row, after the last tab (Buy,
-- Sell, Auctions, and any other addon's tabs), like the mailbox's tab. Up in
-- the title bar it ended up behind Blizzard's frame art. Placed again each
-- time, since other addons add their tabs later.
local function PlaceSwitchButton()
    local f = AuctionHouseFrame
    if not (switchButton and f) then return end
    local anchor
    for _, tab in ipairs(type(f.Tabs) == "table" and f.Tabs or {}) do
        if tab ~= switchButton and tab:IsShown() then
            local right, best = tab:GetRight(), anchor and anchor:GetRight()
            if not anchor or (right and best and right > best) then anchor = tab end
        end
    end
    switchButton:ClearAllPoints()
    if anchor then
        switchButton:SetPoint("LEFT", anchor, "RIGHT", 6, 0)
    else
        switchButton:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 280, -2)
    end
    switchButton:SetFrameStrata(f:GetFrameStrata())
    switchButton:SetFrameLevel(math.min(f:GetFrameLevel() + 100, 9000))
end

local function MakeSwitchButton()
    HookBlizzard()
    if switchButton or not AuctionHouseFrame then return end
    switchButton = Kit.Button(AuctionHouseFrame, L.AHW_SWITCH_TO_COACH, 130, 26, "primary")
    PlaceSwitchButton()
    switchButton:SetScript("OnClick", function()
        SetView("coach")
        AHWindow:Open()
    end)
    Kit.Tip(switchButton, L.AHW_SWITCH_TO_COACH, L.AHW_SWITCH_TO_COACH_TIP)
end

-- ---------------------------------------------------------------------
-- Building the window
-- ---------------------------------------------------------------------

local function SavePlace()
    local s = Settings()
    local point, _, relPoint, x, y = window:GetPoint(1)
    s.ahPlace = { point, relPoint, x, y }
    s.ahSize = { math.floor(window:GetWidth() + 0.5), math.floor(window:GetHeight() + 0.5) }
end

local function ApplyScale()
    local scale = tonumber(Settings().ahScale) or 1
    window:SetScale(math.max(0.6, math.min(1.5, scale)))
    C_Timer.After(0, Kit.Resnap)
end
AHWindow.ApplyScale = function() if window then ApplyScale() end end

local function NavButton(parent, page)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(32)
    b.bg = Kit.Fill(b, { 0, 0, 0, 0 })
    Kit.Border(b, { 0, 0, 0, 0 })
    b.bar = b:CreateTexture(nil, "ARTWORK")
    b.bar:SetPoint("TOPLEFT")
    b.bar:SetPoint("BOTTOMLEFT")
    b.bar:SetWidth(2)
    Kit.Color(b.bar, C.gold)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    Kit.Color(hl, C.hover)
    b.label = Kit.Text(b, "body")
    b.label:SetPoint("LEFT", 12, 0)
    b.label:SetText(page.title)
    b.badge = CreateFrame("Frame", nil, b)
    b.badge:SetSize(22, 16)
    b.badge:SetPoint("RIGHT", -6, 0)
    Kit.Border(b.badge, { 0.48, 0.33, 0.15, 1 })
    b.badge.text = Kit.Text(b.badge, "small", C.warn, "CENTER")
    b.badge.text:SetPoint("CENTER", 0, 0)
    b.badge:Hide()
    function b:SetActive(on)
        Kit.Color(self.bg, on and C.active or { 0, 0, 0, 0 })
        self:SetBorderColor(on and C.border or { 0, 0, 0, 0 })
        self.bar:SetShown(on)
        local c = on and C.gold or C.dim
        self.label:SetTextColor(c[1], c[2], c[3])
    end
    function b:SetBadge(n)
        if n and n > 0 then
            self.badge.text:SetText(n > 99 and "99+" or tostring(n))
            self.badge:SetWidth(math.max(22, self.badge.text:GetStringWidth() + 10))
            self.badge:Show()
        else
            self.badge:Hide()
        end
    end
    b:SetScript("OnClick", function() AHWindow:Show(page.id) end)
    b:SetActive(false)
    return b
end

local function UpdateMoney()
    if window then window.money:SetText(Kit.MoneyIcons(GetMoney())) end
end

local function UpdateAge()
    if not window then return end
    local data = ns.Prices.ActiveData()
    local realm = ns.realmGroup and ns.db and ns.db.realms[ns.realmGroup]
    local newest = math.max(data and data.generatedAt or 0, realm and realm.lastFullScan or 0)
    local dot, text
    if newest <= 0 then
        dot, text = C.bad, L.AHW_PRICES_NONE
    else
        local age = Util.Now() - newest
        dot = age < 2 * 3600 and C.good or (age < 12 * 3600 and C.warn or C.bad)
        text = L.AHW_PRICES_AGE:format(Util.FormatAge(newest))
    end
    if ns.FullScan and ns.FullScan:IsRunning() then
        dot, text = C.blue, L.AHW_SCANNING
    end
    Kit.Color(window.ageDot, dot)
    window.age:SetText(text)
    window.agePill:SetWidth(window.age:GetStringWidth() + 30)
end

local function Create()
    window = CreateFrame("Frame", "AuctionCoachAHWindow", UIParent)
    window:SetFrameStrata("HIGH")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:SetResizable(true)
    if window.SetResizeBounds then window:SetResizeBounds(MIN_W, MIN_H) end
    window:EnableMouse(true)
    local s = Settings()
    local size = s.ahSize
    window:SetSize(math.max(MIN_W, size and size[1] or 1000), math.max(MIN_H, size and size[2] or 640))
    local p = s.ahPlace
    if p then
        window:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        -- Where Blizzard's Auction House opens: its top left corner.
        local f = AuctionHouseFrame
        local left, top
        if blizzardHidden then
            left, top = saved and saved.left, saved and saved.top
        elseif f then
            left, top = f:GetLeft(), f:GetTop()
        end
        if left and top and left > -1000 then
            -- Offsets are in this window's own scale (the Size setting).
            -- Blizzard's frame sits on UIParent, so its offsets times its
            -- scale are UIParent's.
            local scale = math.max(0.6, math.min(1.5, tonumber(s.ahScale) or 1))
            local ratio = f:GetScale() / scale
            window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * ratio, top * ratio)
        else
            window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
        end
    end
    Kit.Fill(window, C.bg)
    Kit.Border(window, C.border, "OVERLAY")

    -- Top bar: drag to move.
    local top = CreateFrame("Frame", nil, window)
    top:SetPoint("TOPLEFT")
    top:SetPoint("TOPRIGHT")
    top:SetHeight(TOP)
    top:EnableMouse(true)
    top:RegisterForDrag("LeftButton")
    top:SetScript("OnDragStart", function() window:StartMoving() end)
    top:SetScript("OnDragStop", function() window:StopMovingOrSizing() SavePlace() end)
    local topLine = Kit.HLine(window, C.line)
    topLine:SetPoint("TOPLEFT", 1, -TOP)
    topLine:SetPoint("TOPRIGHT", -1, -TOP)

    local logo = CreateFrame("Frame", nil, top)
    logo:SetSize(24, 24)
    logo:SetPoint("LEFT", 14, 0)
    Kit.Border(logo, C.gold)
    local logoText = Kit.Text(logo, "goldSmall", nil, "CENTER")
    logoText:SetPoint("CENTER", 0, 0)
    logoText:SetText("AC")
    local title = Kit.Text(top, "title")
    title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
    title:SetText(L.AHW_TITLE)
    local sub = Kit.Text(top, "small", C.dim)
    sub:SetPoint("LEFT", title, "RIGHT", 10, -1)
    sub:SetText(L.ADDON_TITLE)

    window.close = CreateFrame("Button", nil, top, "UIPanelCloseButton")
    window.close:SetPoint("RIGHT", -4, 0)
    window.close:SetScript("OnClick", function() AHWindow:CloseAuctionHouse() end)

    window.money = Kit.Text(top, "body", nil, "RIGHT")
    window.money:SetPoint("RIGHT", window.close, "LEFT", -6, 0)

    window.scan = Kit.Button(top, L.AHW_SCAN, 64, 26)
    window.scan:SetPoint("RIGHT", window.money, "LEFT", -14, 0)
    window.scan:SetScript("OnClick", function() ns.FullScan:Start(true) UpdateAge() end)
    Kit.Tip(window.scan, L.AHW_SCAN, L.AHW_SCAN_TIP)

    window.agePill = CreateFrame("Frame", nil, top)
    window.agePill:SetSize(140, 22)
    window.agePill:SetPoint("RIGHT", window.scan, "LEFT", -10, 0)
    Kit.Fill(window.agePill, { 0.07, 0.075, 0.1, 1 })
    Kit.Border(window.agePill, C.line)
    window.ageDot = window.agePill:CreateTexture(nil, "ARTWORK")
    window.ageDot:SetSize(7, 7)
    window.ageDot:SetPoint("LEFT", 9, 0)
    window.age = Kit.Text(window.agePill, "small", C.dim)
    window.age:SetPoint("LEFT", window.ageDot, "RIGHT", 7, 0)

    -- Left rail.
    local rail = CreateFrame("Frame", nil, window)
    rail:SetPoint("TOPLEFT", 1, -TOP - 1)
    rail:SetPoint("BOTTOMLEFT", 1, FOOT + 1)
    rail:SetWidth(RAIL - 1)
    local railLine = Kit.VLine(window, C.line)
    railLine:SetPoint("TOPLEFT", RAIL, -TOP - 1)
    railLine:SetPoint("BOTTOMLEFT", RAIL, FOOT + 1)
    window.rail = rail

    local prev
    for _, id in ipairs(order) do
        local page = pages[id]
        page.nav = NavButton(rail, page)
        page.nav:SetPoint("LEFT", 8, 0)
        page.nav:SetPoint("RIGHT", -8, 0)
        if prev then
            page.nav:SetPoint("TOP", prev, "BOTTOM", 0, -2)
        else
            page.nav:SetPoint("TOP", 0, -10)
        end
        prev = page.nav
    end

    local blizz = Kit.Button(rail, L.AHW_BLIZZARD_VIEW, RAIL - 17, 26)
    blizz:SetPoint("BOTTOMLEFT", 8, 10)
    blizz:SetScript("OnClick", function() AHWindow:ShowBlizzard() end)
    Kit.Tip(blizz, L.AHW_BLIZZARD_VIEW, L.AHW_BLIZZARD_VIEW_TIP)
    window.style = Kit.Text(rail, "small", C.dim)
    window.style:SetPoint("BOTTOMLEFT", blizz, "TOPLEFT", 4, 8)

    -- Content and footer.
    window.content = CreateFrame("Frame", nil, window)
    window.content:SetPoint("TOPLEFT", RAIL + 1, -TOP - 1)
    window.content:SetPoint("BOTTOMRIGHT", -1, FOOT + 1)
    local footLine = Kit.HLine(window, C.line)
    footLine:SetPoint("BOTTOMLEFT", 1, FOOT)
    footLine:SetPoint("BOTTOMRIGHT", -1, FOOT)
    window.footer = CreateFrame("Frame", nil, window)
    window.footer:SetPoint("BOTTOMLEFT", 1, 1)
    window.footer:SetPoint("BOTTOMRIGHT", -1, 1)
    window.footer:SetHeight(FOOT - 1)

    -- Resize grip.
    local grip = CreateFrame("Button", nil, window)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetFrameLevel(window:GetFrameLevel() + 30)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() window:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function() window:StopMovingOrSizing() SavePlace() C_Timer.After(0, Kit.Resnap) end)

    for _, id in ipairs(order) do
        local page = pages[id]
        page.frame = CreateFrame("Frame", nil, window.content)
        page.frame:SetAllPoints()
        page.frame:Hide()
        page.foot = CreateFrame("Frame", nil, window.footer)
        page.foot:SetAllPoints()
        page.foot:Hide()
        page:Create(page.frame, page.foot)
    end

    window:SetScript("OnShow", function()
        C_Timer.After(0, Kit.Resnap)
        UpdateMoney()
        UpdateAge()
    end)
    ApplyScale()
    window:Hide()
end

-- ---------------------------------------------------------------------
-- Pages
-- ---------------------------------------------------------------------

-- page = { id, title, Create(self, frame, foot), Refresh(self), OnShow(self, arg) }
function AHWindow:Register(page)
    pages[page.id] = page
    order[#order + 1] = page.id
end

function AHWindow:Page(id)
    return pages[id]
end

function AHWindow:IsShown()
    return window ~= nil and window:IsShown()
end

function AHWindow:Current()
    return current
end

-- Shows a page; arg goes to its OnShow (an item to open, for example).
function AHWindow:Show(id, arg)
    if not window then return end
    if not pages[id] then id = order[1] end
    for _, pid in ipairs(order) do
        local page = pages[pid]
        local on = pid == id
        page.frame:SetShown(on)
        page.foot:SetShown(on)
        page.nav:SetActive(on)
    end
    current = id
    local page = pages[id]
    if page.OnShow then page:OnShow(arg) end
    if page.Refresh then page:Refresh() end
end

-- Redraws the current page soon, once, whatever asked.
-- Badges cost a bag and auction read each, so at most every few seconds.
function AHWindow:BadgesSoon()
    Util.Debounce("ahWindowBadges", 3, function()
        if AHWindow:IsShown() then AHWindow:UpdateBadges() end
    end)
end

function AHWindow:RefreshSoon()
    if not self:IsShown() then return end
    Util.Debounce("ahWindowRefresh", 0.4, function()
        if not AHWindow:IsShown() then return end
        local page = pages[current]
        if page and page.Refresh then page:Refresh() end
        UpdateAge()
    end)
    self:BadgesSoon()
end

-- Item names arriving: redraw what's on screen, nothing else.
function AHWindow:RedrawSoon()
    if not self:IsShown() then return end
    Util.Debounce("ahWindowRedraw", 0.3, function()
        if AHWindow:IsShown() then Kit.RedrawTables() end
    end)
end

function AHWindow:UpdateBadges()
    if not window then return end
    for _, id in ipairs(order) do
        local page = pages[id]
        if page.Badge then
            local ok, n = pcall(page.Badge, page)
            page.nav:SetBadge(ok and n or nil)
        end
    end
    local style = Settings().sellerStyle or "casual"
    window.style:SetText(L.AHW_SELLER_STYLE:format(L["AHW_STYLE_" .. style:upper()] or style))
end

-- A line in the footer's status area of a page.
function AHWindow:Status(fs, text, c)
    if not fs then return end
    fs:SetText(text or "")
    c = c or C.dim
    fs:SetTextColor(c[1], c[2], c[3])
end

function AHWindow:Open(id, arg)
    if not ns.Compat.IsAuctionHouseOpen() then return end
    if not window then Create() end
    HideBlizzard()
    window:Show()
    window:Raise()
    self:Show(id or current or Settings().ahStartPage or "today", arg)
    self:BadgesSoon()
end

function AHWindow:ShowBlizzard()
    SetView("blizzard")
    if window then window:Hide() end
    RestoreBlizzard()
    MakeSwitchButton()
    if switchButton then
        switchButton:Show()
        PlaceSwitchButton()
    end
end

function AHWindow:CloseAuctionHouse()
    if AuctionHouseFrame and AuctionHouseFrame:IsShown() then
        HideUIPanel(AuctionHouseFrame)
    end
    if C_AuctionHouse.CloseAuctionHouse then pcall(C_AuctionHouse.CloseAuctionHouse) end
    if window then window:Hide() end
    RestoreBlizzard()
end

ns.Events:On("AUCTION_HOUSE_SHOW", function()
    if not ns.db then return end
    MakeSwitchButton()
    -- After Blizzard (and other addons) have set up the tabs.
    C_Timer.After(0, PlaceSwitchButton)
    if WantCoachView() then
        -- After Blizzard's own OnShow has placed and filled its frame.
        C_Timer.After(0, function()
            if ns.Compat.IsAuctionHouseOpen() and WantCoachView() then AHWindow:Open() end
        end)
    end
end)

ns.Events:On("AUCTION_HOUSE_CLOSED", function()
    if window then window:Hide() end
    RestoreBlizzard()
    if Settings().ahRemember == false then sessionView = nil end
end)

ns.Events:On("PLAYER_MONEY", UpdateMoney)
for _, event in ipairs({ "AC_SCAN_COMPLETE", "AC_DATA_CHANGED", "AC_INVENTORY_CHANGED", "AC_LIVE_PRICE",
    "OWNED_AUCTIONS_UPDATED", "AC_RULES_CHANGED", "AC_SHOPPING_CHANGED", "BAG_UPDATE_DELAYED" }) do
    ns.Events:On(event, function() AHWindow:RefreshSoon() end)
end
-- These come in by the hundred while a search's names load.
for _, event in ipairs({ "ITEM_KEY_ITEM_INFO_RECEIVED", "GET_ITEM_INFO_RECEIVED" }) do
    ns.Events:On(event, function() AHWindow:RedrawSoon() end)
end

ns:RegisterCommand("ah", function()
    if ns.Compat.IsAuctionHouseOpen() then
        SetView("coach")
        AHWindow:Open()
    else
        Util.Print(L.AHW_NEED_AH)
    end
end, L.HELP_AH)
