-- Auction Coach - Auction House window: Today.
--
-- The steps from Today's Plan (Advice/Plan.lua) that can be done at the
-- Auction House, best first. Go opens the step on the right page with the
-- item picked; posting, buying and cancelling are still the player's click.

local _, ns = ...
local L, Util = ns.L, ns.Util
local Kit = ns.AHKit
local C = Kit.C
local AHWindow = ns.AHWindow

local Page = { id = "today", title = L.AHW_PAGE_TODAY }

local AT_AH = { POST = "sell", REPOST = "auctions", CANCEL = "auctions", BUY = "buy", SHOP = "buy", FAST = "sell" }
local TAG_COLORS = {
    POST = C.good, REPOST = C.warn, CANCEL = C.bad, BUY = C.blue, SHOP = C.blue, FAST = C.good,
}

local state = { plan = nil, steps = {}, builtAt = 0 }

local function Build(force)
    local now = GetTime()
    -- Building the plan is the heaviest thing here: once a minute at most,
    -- or when the page is opened or "Build the plan again" is clicked.
    if not force and state.plan and now - state.builtAt < 60 then return end
    local ok, plan = pcall(ns.Plan.Build, ns.Plan)
    if not ok then
        geterrorhandler()(plan)
        plan = { steps = {}, gold = 0, seconds = 0 }
    end
    state.plan = plan
    state.builtAt = now
    wipe(state.steps)
    for _, step in ipairs(plan.steps or {}) do
        if AT_AH[step.kind] and (step.key or step.kind == "SHOP") then
            state.steps[#state.steps + 1] = step
        end
    end
end

local function Go(step)
    local page = AT_AH[step.kind]
    if step.kind == "BUY" or step.kind == "SHOP" then
        if step.key then
            AHWindow:Show("buy", { key = step.key, quantity = step.count })
        else
            AHWindow:Show("shopping")
        end
    else
        AHWindow:Show(page, { key = step.key })
    end
end

function Page:Create(frame, foot)
    self.frame = frame
    local title = Kit.Text(frame, "title")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText(L.AHW_TODAY_TITLE)
    local sub = Kit.Text(frame, "small", C.dim)
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetPoint("RIGHT", -330, 0)
    sub:SetJustifyV("TOP")
    sub:SetText(L.AHW_TODAY_SUB)

    self.stats = {}
    local prev
    for i, label in ipairs({ L.AHW_TODAY_TIME, L.AHW_TODAY_GOLD, L.AHW_TODAY_DONE }) do
        local v = Kit.Text(frame, "big", nil, "RIGHT")
        if prev then v:SetPoint("RIGHT", prev, "LEFT", -28, 0) else v:SetPoint("TOPRIGHT", -16, -30) end
        local l = Kit.Text(frame, "small", C.dim, "RIGHT")
        l:SetPoint("BOTTOMRIGHT", v, "TOPRIGHT", 0, 3)
        l:SetText(label)
        self.stats[i] = v
        prev = v
    end
    local line = Kit.HLine(frame, C.line)
    line:SetPoint("TOPLEFT", 0, -60)
    line:SetPoint("TOPRIGHT", 0, -60)

    self.table = Kit.Table(frame, {
        noHeader = true, rowHeight = 30,
        columns = {
            { id = "tag", width = 74 },
            { id = "what" },
            { id = "gold", width = 100, align = "RIGHT" },
        },
        cell = function(step, col)
            local done = ns.Plan:IsDone(step.id)
            local dim = done and { 1, 1, 1, 0.4 } or nil
            if col == "tag" then return L["PLAN_TAG_" .. step.kind] or step.kind, done and C.faint or TAG_COLORS[step.kind] end
            if col == "what" then
                local name = step.key and (Util.NamedLink(step.key) or L.ITEM_LOADING) or ""
                local short = ns.Phrases.PlanShort(step, Kit.Money) or ""
                local text = (name ~= "" and (name .. "  ") or "") .. Kit.Paint(short, C.dim)
                return text, dim
            end
            if col == "gold" then
                local g = step.gold or 0
                if g == 0 then return "" end
                return (g > 0 and "+" or "-") .. Util.FormatMoney(math.abs(g)), done and C.faint or (g > 0 and C.good or C.warn)
            end
        end,
        -- Right-click ticks a step off (or back on); done steps dim.
        onClick = function(step, button)
            if button == "RightButton" then
                ns.Plan:SetDone(step.id, not ns.Plan:IsDone(step.id))
                Page:Refresh()
            end
        end,
        onEnter = function(step, rowFrame)
            local details = ns.Phrases.PlanDetails and ns.Phrases.PlanDetails(step, Kit.Money)
            GameTooltip:SetOwner(rowFrame, "ANCHOR_TOP")
            GameTooltip:SetText(L["PLAN_TAG_" .. step.kind] or step.kind, 1, 0.82, 0.15)
            if type(details) == "table" then
                for _, line2 in ipairs(details) do
                    GameTooltip:AddLine(type(line2) == "table" and line2.text or tostring(line2), 1, 1, 1, true)
                end
            elseif type(details) == "string" then
                GameTooltip:AddLine(details, 1, 1, 1, true)
            end
            GameTooltip:AddLine(L.AHW_TODAY_TICK_TIP, 0.62, 0.62, 0.66, true)
            GameTooltip:Show()
        end,
        action = {
            width = 64,
            text = function() return L.AHW_GO end,
            onClick = function(step) Go(step) end,
        },
    })
    self.table:SetPoint("TOPLEFT", 0, -61)
    self.table:SetPoint("BOTTOMRIGHT")
    self.empty = Kit.Text(frame, "body", C.dim, "CENTER")
    self.empty:SetPoint("CENTER", self.table, "CENTER", 0, 10)
    self.empty:SetWidth(420)

    self.status = Kit.Text(foot, "small", C.dim)
    self.status:SetPoint("LEFT", 12, 0)
    self.status:SetPoint("RIGHT", -360, 0)
    self.status:SetText(L.AHW_TODAY_FOOT)
    self.status:SetWordWrap(false)
    self.start = Kit.Button(foot, L.AHW_TODAY_START, 170, 28, "primary")
    self.start:SetPoint("RIGHT", -12, 0)
    self.start:SetScript("OnClick", function()
        for _, step in ipairs(state.steps) do
            if not ns.Plan:IsDone(step.id) then return Go(step) end
        end
    end)
    self.rebuild = Kit.Button(foot, L.AHW_TODAY_REBUILD, 150, 28)
    self.rebuild:SetPoint("RIGHT", self.start, "LEFT", -8, 0)
    self.rebuild:SetScript("OnClick", function()
        Build(true)
        Page:Refresh()
    end)
end

function Page:Refresh()
    if not self.frame then return end
    Build(false)
    self.table:SetData(state.steps)
    local done, gold = 0, 0
    for _, step in ipairs(state.steps) do
        if ns.Plan:IsDone(step.id) then done = done + 1 end
        gold = gold + (step.gold or 0)
    end
    local minutes = math.max(1, math.floor((state.plan and state.plan.seconds or 0) / 60 + 0.5))
    self.stats[1]:SetText(L.AHW_TODAY_MIN:format(minutes))
    self.stats[2]:SetText((gold >= 0 and "+" or "-") .. Kit.MoneyIcons(math.abs(gold)))
    self.stats[3]:SetText(L.AHW_TODAY_N_OF:format(done, #state.steps))
    self.empty:SetText(#state.steps == 0 and L.AHW_TODAY_EMPTY or "")
    self.start:SetEnabled(done < #state.steps)
end

function Page:OnShow()
    Build(true)
end

function Page:Badge()
    -- From the plan already built; never builds one just for the badge.
    if not state.plan then return nil end
    local n = 0
    for _, step in ipairs(state.steps) do
        if not ns.Plan:IsDone(step.id) then n = n + 1 end
    end
    return n
end

AHWindow:Register(Page)
ns.AHTodayPage = Page
