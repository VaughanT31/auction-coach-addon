-- Auction Coach - posting rules: how items are priced and posted.
--
-- The player's rules live in ns.db.postRules.list, account-wide, checked
-- from the top. An item picked for a rule (rule.items) always uses that
-- rule; otherwise the first rule whose conditions fit it wins. The last
-- rule is Default: it fits everything and can't be moved or deleted. Out of
-- the box Default prices exactly like Auction Coach always has: just under
-- the lowest listing, held back when that's under 80% of the usual price.
--
-- Rules:SuggestPrice (Advice/Rules.lua) asks Apply for the price, so the
-- Sell page, Today's plan, the repost list and the post helper all follow
-- the same rules.
--
-- A rule:
--   name
--   classes   { [itemClassID] = true } or nil: any category
--   quality   lowest item quality, 0 = any
--   ilvlMin, ilvlMax   gear item level bounds, 0 = none
--   items     { [itemKey] = true }: picked for this rule
--   start     "lowest" | "usual" | "market" | "historical"
--   undercut  "under" (just under) | "match" | "percent"
--   percent   for "percent"
--   floor     never below this % of the usual price, 0 = no floor
--   ceil      never above this % of the usual price, 0 = no ceiling
--   below     under the floor: "hold" | "floor" (post at the floor) | "vendor"
--   duration  1, 2 or 3 (12, 24, 48 hours), nil = the Settings default
--   keep      how many to keep in your bags
--   stack     most per auction, 0 = all

local _, ns = ...
local Util, Compat = ns.Util, ns.Compat

local PostRules = {}
ns.PostRules = PostRules

local SILVER = 100

PostRules.STARTS = { "lowest", "usual", "market", "historical" }
PostRules.UNDERCUTS = { "under", "match", "percent" }
PostRules.BELOWS = { "hold", "floor", "vendor" }

local function DownToSilver(copper)
    return math.floor(copper / SILVER) * SILVER
end

local function UpToSilver(copper)
    return math.ceil(copper / SILVER) * SILVER
end

local function DefaultRule()
    return {
        name = ns.L.RULE_DEFAULT_NAME, default = true,
        start = "lowest", undercut = "under", percent = 5,
        floor = 80, ceil = 0, below = "hold", keep = 0, stack = 0,
    }
end

function PostRules.NewRule(name)
    return {
        name = name or ns.L.RULE_NEW_NAME, items = {},
        start = "lowest", undercut = "under", percent = 5,
        floor = 70, ceil = 0, below = "hold", keep = 0, stack = 0,
        quality = 0, ilvlMin = 0, ilvlMax = 0,
    }
end

-- The rules, with Default always present and last.
function PostRules:List()
    local db = ns.db
    if not db then return { DefaultRule() } end
    db.postRules = db.postRules or {}
    local list = db.postRules.list
    if type(list) ~= "table" then
        list = {}
        db.postRules.list = list
    end
    local defaultAt
    for i, rule in ipairs(list) do
        if rule.default then defaultAt = i end
    end
    if not defaultAt then
        list[#list + 1] = DefaultRule()
    elseif defaultAt ~= #list then
        table.insert(list, table.remove(list, defaultAt))
    end
    return list
end

function PostRules:Changed()
    ns.Events:Fire("AC_RULES_CHANGED")
end

function PostRules:Add(rule, at)
    local list = self:List()
    rule = rule or PostRules.NewRule()
    table.insert(list, math.min(at or #list, #list), rule)
    self:Changed()
    return rule
end

function PostRules:Copy(rule)
    local copy = {}
    for k, v in pairs(rule) do
        if type(v) == "table" then
            local t = {}
            for k2, v2 in pairs(v) do t[k2] = v2 end
            copy[k] = t
        else
            copy[k] = v
        end
    end
    copy.default = nil
    copy.name = ns.L.RULE_COPY_NAME:format(rule.name or "")
    copy.items = copy.items or {}
    local list = self:List()
    local at = #list
    for i, r in ipairs(list) do
        if r == rule then at = i + 1 end
    end
    return self:Add(copy, at)
end

function PostRules:Remove(rule)
    if not rule or rule.default then return false end
    local list = self:List()
    for i, r in ipairs(list) do
        if r == rule then
            table.remove(list, i)
            self:Changed()
            return true
        end
    end
    return false
end

-- Moves a rule up (step -1) or down (+1). Default stays last.
function PostRules:Move(rule, step)
    if not rule or rule.default then return false end
    local list = self:List()
    for i, r in ipairs(list) do
        if r == rule then
            local j = i + step
            if j < 1 or j >= #list then return false end
            list[i], list[j] = list[j], list[i]
            self:Changed()
            return true
        end
    end
    return false
end

-- Picks an item for a rule (taking it off any other rule).
function PostRules:SetItemRule(key, rule)
    for _, r in ipairs(self:List()) do
        if r.items then r.items[key] = nil end
    end
    if rule and not rule.default then
        rule.items = rule.items or {}
        rule.items[key] = true
    end
    self:Changed()
end

-- ---------------------------------------------------------------------
-- Matching
-- ---------------------------------------------------------------------

local function ItemFacts(key, link)
    local facts = { classID = nil, quality = 0, ilvl = nil }
    if key:sub(1, 2) == "p:" then
        facts.classID = Enum.ItemClass and Enum.ItemClass.Battlepet or 17
        return facts
    end
    local itemID = Util.ItemIDFromKey(key)
    if not itemID then return facts end
    local _, _, _, _, _, classID = Compat.GetItemInfoInstant(itemID)
    facts.classID = classID
    local quality = select(3, Compat.GetItemInfo(link or itemID))
    if not quality and C_Item and C_Item.GetItemQualityByID then quality = C_Item.GetItemQualityByID(itemID) end
    facts.quality = quality or 0
    if Util.IsGear(itemID) and link then
        facts.ilvl = Compat.GetDetailedItemLevelInfo(link)
    end
    return facts
end

local function HasConditions(rule)
    return (rule.classes and next(rule.classes) ~= nil) or (rule.quality or 0) > 0
        or (rule.ilvlMin or 0) > 0 or (rule.ilvlMax or 0) > 0
end

local function Fits(rule, facts)
    if not HasConditions(rule) then return false end
    if rule.classes and next(rule.classes) ~= nil then
        if not facts.classID or not rule.classes[facts.classID] then return false end
    end
    if (rule.quality or 0) > 0 and (facts.quality or 0) < rule.quality then return false end
    local lo, hi = rule.ilvlMin or 0, rule.ilvlMax or 0
    if lo > 0 or hi > 0 then
        if not facts.ilvl then return false end
        if lo > 0 and facts.ilvl < lo then return false end
        if hi > 0 and facts.ilvl > hi then return false end
    end
    return true
end

-- The rule for an item, and its place in the list.
function PostRules:Match(key, link)
    local list = self:List()
    for i, rule in ipairs(list) do
        if rule.items and rule.items[key] then return rule, i end
    end
    local facts = ItemFacts(key, link)
    for i, rule in ipairs(list) do
        if not rule.default and Fits(rule, facts) then return rule, i end
    end
    return list[#list], #list
end

-- How many of these bag items a rule fits: { key = count } -> n.
function PostRules:CountFits(rule, keys)
    local n = 0
    for key in pairs(keys) do
        local r = self:Match(key, ns.db and ns.db.links[key])
        if r == rule then n = n + 1 end
    end
    return n
end

-- ---------------------------------------------------------------------
-- Pricing
-- ---------------------------------------------------------------------

local function StartPrice(rule, price, lowest)
    local start = rule.start or "lowest"
    if start == "usual" and price.usualMin then return price.usualMin, "usual" end
    if start == "market" and price.value then return price.value, "market" end
    if start == "historical" and (price.historical or price.value) then
        return price.historical or price.value, "historical"
    end
    return lowest, "lowest"
end

-- Fills in result.action and result.price for Rules:SuggestPrice, from the
-- item's rule. result already holds lowest, usual and vendor; price is
-- Prices:Get's result. Also sets result.rule, result.start (the price it
-- started from and which one), result.floor, result.ceil, result.duration,
-- result.keep and result.stack, for the Sell page and the explanation.
function PostRules:Apply(key, link, result, price)
    local rule = self:Match(key, link)
    result.rule = rule
    result.duration = rule.duration
    result.keep = rule.keep or 0
    result.stack = rule.stack or 0

    local start, startFrom = StartPrice(rule, price, result.lowest)
    result.start, result.startFrom = start, startFrom

    local suggest
    if rule.undercut == "match" then
        suggest = DownToSilver(start)
    elseif rule.undercut == "percent" then
        suggest = DownToSilver(start * (1 - (tonumber(rule.percent) or 0) / 100))
    else
        suggest = DownToSilver(start - 1)
    end
    if suggest < SILVER then suggest = math.max(SILVER, start) end

    local usual = result.usual
    if usual and usual > 0 and (rule.ceil or 0) > 0 then
        result.ceil = DownToSilver(usual * rule.ceil / 100)
        if result.ceil >= SILVER and suggest > result.ceil then
            suggest = result.ceil
            result.capped = true
        end
    end

    -- Below this, a vendor pays more than the AH after its cut.
    local vendor = result.vendor or 0
    local vendorFloor = vendor > 0 and UpToSilver(math.ceil(vendor / (1 - Util.AH_CUT))) or 0
    if vendor > 0 and suggest <= vendorFloor then
        result.action = "VENDOR"
        return result
    end

    if usual and usual > 0 and (rule.floor or 0) > 0 then
        result.floor = UpToSilver(usual * rule.floor / 100)
        -- The Default rule keeps the old test: the lowest listing itself
        -- against the floor, so holding back works as it always has.
        local test = rule.default and start or suggest
        if test < result.floor then
            result.belowFloor = true
            local below = rule.below or "hold"
            if below == "floor" then
                result.price = result.floor
                result.action = "POST"
                result.atFloor = true
                return result
            elseif below == "vendor" and vendor > 0 then
                result.action = "VENDOR"
                return result
            end
            result.price = suggest
            result.action = "HOLD"
            return result
        end
    end

    result.price = suggest
    result.action = "POST"
    return result
end

-- How many to post of count held, by the rule's keep and stack settings.
function PostRules.Quantity(result, count)
    local quantity = math.max(0, (count or 0) - (result.keep or 0))
    if (result.stack or 0) > 0 then quantity = math.min(quantity, result.stack) end
    return quantity
end

-- The duration to post with: the rule's, else the Settings default.
function PostRules.Duration(result)
    local d = result and result.duration
    if d == 1 or d == 2 or d == 3 then return d end
    return tonumber(ns.db and ns.db.settings.repostDuration) or 2
end

-- Plain English for how the price came out, for the Sell page and the
-- Rules page's "Try it".
function PostRules.Explain(s, money)
    local L = ns.L
    money = money or Util.FormatMoney
    if not s or s.action == "NO_DATA" then return L.RULE_EXPLAIN_NO_DATA end
    if s.junk then return L.RULE_EXPLAIN_JUNK end
    local parts = {}
    local from = L["RULE_FROM_" .. (s.startFrom or "lowest"):upper()] or L.RULE_FROM_LOWEST
    local rule = s.rule or {}
    if s.start then
        if rule.undercut == "match" then
            parts[#parts + 1] = L.RULE_EXPLAIN_MATCH:format(from, money(s.start))
        elseif rule.undercut == "percent" then
            parts[#parts + 1] = L.RULE_EXPLAIN_PERCENT:format(tonumber(rule.percent) or 0, from, money(s.start))
        else
            parts[#parts + 1] = L.RULE_EXPLAIN_UNDER:format(from, money(s.start))
        end
    end
    if s.capped and s.ceil then
        parts[#parts + 1] = L.RULE_EXPLAIN_CAPPED:format(money(s.ceil), rule.ceil or 0)
    end
    if s.action == "VENDOR" then
        parts[#parts + 1] = L.RULE_EXPLAIN_VENDOR:format(money(s.vendor or 0))
    elseif s.atFloor then
        parts[#parts + 1] = L.RULE_EXPLAIN_AT_FLOOR:format(money(s.floor), rule.floor or 0)
    elseif s.action == "HOLD" and s.floor then
        parts[#parts + 1] = L.RULE_EXPLAIN_HOLD:format(money(s.floor), rule.floor or 0)
    elseif s.floor then
        parts[#parts + 1] = L.RULE_EXPLAIN_ABOVE_FLOOR:format(money(s.floor), rule.floor or 0)
    end
    if s.price and s.action == "POST" then
        parts[#parts + 1] = L.RULE_EXPLAIN_POSTS:format(money(s.price))
    end
    return table.concat(parts, " ")
end
