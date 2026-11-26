-- Auction Coach - undercut popup (1.7.0).
--
-- When a listing that went up as the cheapest is seen undercut (Data/
-- Undercuts.lua, at the AH or when scan data loads), a small popup near the
-- top of the screen says which item and the new lowest price, then fades
-- away on its own after a few seconds. Several at once share one popup.
-- Never during combat or inside a dungeon, raid, arena or battleground:
-- those wait until you're out, and only the latest few are shown. Clicking
-- it closes it. Off in the options with "Undercut popup".

local _, ns = ...
local L, Util, Skin = ns.L, ns.Util, ns.Skin

local Toast = {}
ns.UndercutToast = Toast

local SHOW_FOR = 6          -- seconds fully shown
local FADE_FOR = 1.5        -- seconds fading out
local GATHER = 1            -- undercuts this close together share a popup
local MAX_LINES = 3
local WIDTH = 320

local frame
local waiting = {}          -- { { key, by, mine }, ... } not shown yet
local gatherTimer

local function Allowed()
    if InCombatLockdown() then return false end
    local inInstance, kind = IsInInstance()
    if inInstance and kind ~= "none" then return false end
    return true
end

local function Create()
    frame = CreateFrame("Button", "AuctionCoachUndercutToast", UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, 60)
    frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
    frame:SetFrameStrata("DIALOG")
    Skin.Backdrop(frame, { 0.06, 0.06, 0.08, 0.92 }, Skin.BORDER)
    frame:Hide()

    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetSize(32, 32)
    frame.icon:SetPoint("TOPLEFT", 12, -12)
    frame.icon:SetTexture("Interface\\AddOns\\AuctionCoach\\Media\\icon")

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.title:SetPoint("TOPLEFT", frame.icon, "TOPRIGHT", 10, 0)
    frame.title:SetPoint("RIGHT", -12, 0)
    frame.title:SetJustifyH("LEFT")

    frame.body = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.body:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -4)
    frame.body:SetPoint("RIGHT", -12, 0)
    frame.body:SetJustifyH("LEFT")
    frame.body:SetSpacing(2)

    frame:SetScript("OnClick", function(self) self:Hide() end)
    frame:SetScript("OnUpdate", function(self)
        local shown = GetTime() - (self.shownAt or 0)
        if shown < SHOW_FOR then
            self:SetAlpha(1)
        elseif shown < SHOW_FOR + FADE_FOR then
            self:SetAlpha(1 - (shown - SHOW_FOR) / FADE_FOR)
        else
            self:Hide()
        end
    end)
end

local function Line(entry)
    local name = Util.NamedLink(entry.key) or entry.key
    return L.UNDERCUT_LINE:format(name, Util.FormatMoney(entry.by), Util.FormatMoney(entry.mine))
end

-- Shows what's waiting, if now is a good time.
function Toast:Flush()
    if #waiting == 0 or not Allowed() then return end
    if not frame then Create() end
    local count = #waiting
    local lines = {}
    -- Newest first.
    for i = count, math.max(1, count - MAX_LINES + 1), -1 do lines[#lines + 1] = Line(waiting[i]) end
    if count > MAX_LINES then lines[#lines + 1] = L.UNDERCUT_MORE:format(count - MAX_LINES) end
    frame.title:SetText(count == 1 and L.UNDERCUT_TITLE_ONE or L.UNDERCUT_TITLE_MANY:format(count))
    frame.body:SetText(table.concat(lines, "\n"))
    frame:SetHeight(math.max(56, 32 + frame.body:GetStringHeight()))
    wipe(waiting)
    frame.shownAt = GetTime()
    frame:SetAlpha(1)
    frame:Show()
end

-- One undercut: key, the new lowest price (by) and your price (mine).
function Toast:Add(key, by, mine)
    if not (ns.db and ns.db.settings.undercutPopup) then return end
    waiting[#waiting + 1] = { key = key, by = by, mine = mine }
    -- Keep the list short while waiting out a dungeon.
    while #waiting > 20 do table.remove(waiting, 1) end
    if gatherTimer then return end
    gatherTimer = C_Timer.NewTimer(GATHER, function()
        gatherTimer = nil
        Toast:Flush()
    end)
end

ns.Events:On("AC_UNDERCUT", function(_, key, by, mine) Toast:Add(key, by, mine) end)
-- Out of combat or out of an instance: show what waited.
ns.Events:On("PLAYER_REGEN_ENABLED", function() Toast:Flush() end)
ns.Events:On("PLAYER_ENTERING_WORLD", function() C_Timer.After(3, function() Toast:Flush() end) end)
