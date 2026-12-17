-- Auction Coach - Auction House window: Settings.
--
-- Options for this window, plus the main ones that matter at the Auction
-- House. They save as they change; the main options panel shows the same
-- settings.

local _, ns = ...
local L = ns.L
local Kit = ns.AHKit
local C = Kit.C
local AHWindow = ns.AHWindow

local Page = { id = "settings", title = L.AHW_PAGE_SETTINGS }

local ROW = 40

local function S() return ns.db.settings end

local function Toggle(key, default)
    return {
        get = function()
            local v = S()[key]
            if v == nil then return default end
            return v and true or false
        end,
        set = function(v) S()[key] = v end,
    }
end

local START_PAGES = { "today", "buy", "sell", "auctions", "shopping" }
local SCALES = { 0.8, 0.9, 1, 1.1, 1.2 }

local SECTIONS = {
    {
        title = L.AHW_SET_WINDOW,
        options = {
            { label = L.AHW_SET_USE, help = L.AHW_SET_USE_HELP, toggle = {
                get = function() return S().ahView ~= "blizzard" end,
                set = function(v) S().ahView = v and "coach" or "blizzard" end,
            } },
            { label = L.AHW_SET_REMEMBER, help = L.AHW_SET_REMEMBER_HELP, toggle = Toggle("ahRemember", true) },
            { label = L.AHW_SET_START, help = L.AHW_SET_START_HELP, choice = {
                text = function()
                    local id = S().ahStartPage or "today"
                    local page = AHWindow:Page(id)
                    return page and page.title or id
                end,
                entries = function()
                    local out = {}
                    for _, id in ipairs(START_PAGES) do
                        local page = AHWindow:Page(id)
                        out[#out + 1] = {
                            text = page and page.title or id,
                            radio = function() return (S().ahStartPage or "today") == id end,
                            func = function() S().ahStartPage = id end,
                        }
                    end
                    return out
                end,
            } },
            { label = L.AHW_SET_SIZE, help = L.AHW_SET_SIZE_HELP, choice = {
                text = function() return math.floor((tonumber(S().ahScale) or 1) * 100 + 0.5) .. "%" end,
                entries = function()
                    local out = {}
                    for _, scale in ipairs(SCALES) do
                        out[#out + 1] = {
                            text = math.floor(scale * 100 + 0.5) .. "%",
                            radio = function() return math.abs((tonumber(S().ahScale) or 1) - scale) < 0.01 end,
                            func = function() S().ahScale = scale AHWindow.ApplyScale() end,
                        }
                    end
                    return out
                end,
            } },
        },
    },
    {
        title = L.AHW_SET_PRICES,
        options = {
            { label = L.AHW_SET_APP, help = L.AHW_SET_APP_HELP, toggle = {
                get = function() return not S().scanWithApp end,
                set = function(v) S().scanWithApp = not v end,
            } },
            { label = L.AHW_SET_AUTOSCAN, help = L.AHW_SET_AUTOSCAN_HELP, toggle = Toggle("autoScan", true) },
            { label = L.AHW_SET_STALE, help = L.AHW_SET_STALE_HELP, toggle = Toggle("staleWarning", true) },
        },
    },
    {
        title = L.AHW_SET_POSTING,
        options = {
            { label = L.AHW_SET_STYLE, help = L.AHW_SET_STYLE_HELP, choice = {
                text = function() return L["AHW_STYLE_" .. (S().sellerStyle or "casual"):upper()] end,
                entries = function()
                    local out = {}
                    for _, style in ipairs(ns.Styles.ORDER) do
                        out[#out + 1] = {
                            text = L["OPT_STYLE_" .. style:upper()],
                            radio = function() return (S().sellerStyle or "casual") == style end,
                            func = function() S().sellerStyle = style end,
                        }
                    end
                    return out
                end,
            } },
            { label = L.AHW_SET_CONFIRM, help = L.AHW_SET_CONFIRM_HELP, toggle = Toggle("ahConfirmBig", true) },
            { label = L.AHW_SET_DURATION, help = L.AHW_SET_DURATION_HELP, choice = {
                text = function()
                    local d = tonumber(S().repostDuration) or 2
                    return d == 1 and L.AHW_HOURS_12 or (d == 3 and L.AHW_HOURS_48 or L.AHW_HOURS_24)
                end,
                entries = function()
                    local out = {}
                    for d, label in ipairs({ L.AHW_HOURS_12, L.AHW_HOURS_24, L.AHW_HOURS_48 }) do
                        out[#out + 1] = {
                            text = label,
                            radio = function() return (tonumber(S().repostDuration) or 2) == d end,
                            func = function() S().repostDuration = tostring(d) end,
                        }
                    end
                    return out
                end,
            } },
        },
    },
    {
        title = L.AHW_SET_POPUPS,
        options = {
            { label = L.AHW_SET_UNDERCUT, help = L.AHW_SET_UNDERCUT_HELP, toggle = Toggle("undercutPopup", true) },
            { label = L.AHW_SET_SALES, help = L.AHW_SET_SALES_HELP, toggle = Toggle("saleMessages", true) },
            { label = L.AHW_SET_SHOP_ALERTS, help = L.AHW_SET_SHOP_ALERTS_HELP, toggle = Toggle("shoppingAlerts", true) },
            { label = L.AHW_SET_SELL_ALERTS, help = L.AHW_SET_SELL_ALERTS_HELP, toggle = Toggle("sellAlerts", true) },
            { label = L.AHW_SET_SINCE, help = L.AHW_SET_SINCE_HELP, toggle = Toggle("sinceLastVisit", true) },
        },
    },
    {
        title = L.AHW_SET_SHOPPING,
        options = {
            { label = L.AHW_SET_WARBAND, help = L.AHW_SET_WARBAND_HELP, toggle = Toggle("shopCountWarband", true) },
        },
    },
}

function Page:Create(frame, foot)
    self.frame = frame
    self.sections = {}
    self.controls = {}
    for _, def in ipairs(SECTIONS) do
        local s = Kit.Panel(frame, { 0.055, 0.059, 0.078, 1 }, C.line)
        s:SetHeight(40 + #def.options * ROW)
        local title = Kit.Text(s, "gold")
        title:SetPoint("TOPLEFT", 12, -12)
        title:SetText(def.title)
        for i, opt in ipairs(def.options) do
            local y = -34 - (i - 1) * ROW
            local label = Kit.Text(s, "body")
            label:SetPoint("TOPLEFT", 12, y - 2)
            label:SetPoint("RIGHT", -170, 0)
            label:SetText(opt.label)
            label:SetWordWrap(false)
            local help = Kit.Text(s, "small", C.dim)
            help:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -2)
            help:SetPoint("RIGHT", -170, 0)
            help:SetText(opt.help or "")
            help:SetWordWrap(false)
            local control
            if opt.toggle then
                control = Kit.Toggle(s, opt.toggle.get, function(v)
                    opt.toggle.set(v)
                    AHWindow:RefreshSoon()
                end)
                control:SetPoint("TOPRIGHT", -14, y - 4)
            else
                control = Kit.Dropdown(s, 150, opt.choice.text, function()
                    local entries = opt.choice.entries()
                    for _, e in ipairs(entries) do
                        local fn = e.func
                        e.func = function()
                            fn()
                            Page:Refresh()
                            AHWindow:RefreshSoon()
                        end
                    end
                    return entries
                end)
                control:SetPoint("TOPRIGHT", -14, y)
            end
            -- The full help text on hover, for when it's cut short.
            local hover = CreateFrame("Frame", nil, s)
            hover:SetPoint("TOPLEFT", label, "TOPLEFT")
            hover:SetPoint("BOTTOMRIGHT", help, "BOTTOMRIGHT")
            hover:EnableMouse(true)
            Kit.Tip(hover, opt.label, opt.help)
            if i > 1 then
                local line = Kit.HLine(s, { 1, 1, 1, 0.04 })
                line:SetPoint("TOPLEFT", 12, y + 4)
                line:SetPoint("TOPRIGHT", -12, y + 4)
            end
            self.controls[#self.controls + 1] = control
        end
        self.sections[#self.sections + 1] = s
    end
    frame:HookScript("OnSizeChanged", function() Page:Layout() end)

    local note = Kit.Text(foot, "small", C.dim)
    note:SetPoint("LEFT", 12, 0)
    note:SetText(L.AHW_SET_FOOT)
    local more = Kit.Button(foot, L.AHW_SET_ALL, 160, 28)
    more:SetPoint("RIGHT", -12, 0)
    more:SetScript("OnClick", function() if ns.Options then ns.Options:Open() end end)
end

function Page:Layout()
    local w = (self.frame:GetWidth() - 24 - 12) / 2
    local colY = { -12, -12 }
    for i, s in ipairs(self.sections) do
        local col = (i - 1) % 2 + 1
        s:ClearAllPoints()
        s:SetWidth(w)
        s:SetPoint("TOPLEFT", 12 + (col - 1) * (w + 12), colY[col])
        colY[col] = colY[col] - s:GetHeight() - 12
    end
end

function Page:Refresh()
    if not self.frame then return end
    self:Layout()
    for _, c in ipairs(self.controls) do c:Update() end
end

AHWindow:Register(Page)
ns.AHSettingsPage = Page
