-- Auction Coach - the Send Mail page.
-- Covers Blizzard's Send Mail page the same way the inbox (MailPanel.lua)
-- covers its inbox; the "Blizzard send" button swaps back and the
-- "Auction Coach" tab returns.
--
--  +-- Auction Coach send ------------------------ [Blizzard send] x -+
--  |  To [Zedalt        ][v]   Subject [                            ]  |
--  |  Message [                                                    ]  |
--  |  Your bags [search ] [All items v] | To send: 14 stacks, 2 mails |
--  |  [i] Bright Linen       x400  2,400g | [i] Sunfire Silk  x60     |
--  |  [i] Sunfire Silk        x20    812g | [i] Bright Linen x200     |
--  |  [Add all shown]                     | [Clear]                   |
--  |  Gold [      ] [Send gold] [C.O.D.]         Postage 4s 20c       |
--  |  [                 Send 2 mails to Zedalt                     ]  |
--  |  Sent 1 of 2...                                                  |
--  +------------------------------------------------------------------+
--
-- Items picked here wait in our own list ("To send"), not in Blizzard's
-- attachment slots, so the list can hold more than one mail's worth: on
-- Send it's split into mails of 12 stacks, sent one after another. Bag
-- items right-clicked while this page is up land in the list too. Gold goes
-- with the first mail. C.O.D. works on a single mail only.

local _, ns = ...
local L, Util = ns.L, ns.Util

local MailSend = {}
ns.MailSend = MailSend

local ROW = 18
local MAX_SEND = ATTACHMENTS_MAX_SEND or 12
local POSTAGE = 30                -- copper per attached stack, and for a mail with none
local LEFT_WIDTH = 300
local STEP_DELAY = 0.6            -- pause after a mail is sent, before the next
local ATTACH_WAIT = 0.3           -- after attaching, before sending
local SEND_TIMEOUT = 15
local MAX_RECENT = 10
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or ((NUM_BAG_SLOTS or 4) + 1)

-- The bag filter, and the item classes in each.
local FILTERS = { "all", "materials", "gear", "consumables", "other" }
local CLASS_FILTER = {
    [7] = "materials", [5] = "materials", [3] = "materials", [8] = "materials",
    [2] = "gear", [4] = "gear",
    [0] = "consumables",
}

local frame
local basket = {}   -- stacks to send, in order: { bag, slot, key, link, count, name, icon }
local run           -- { to, subject, body, mails, index, money, cod, sent, waiting, timer, error }

local function SlotID(bag, slot) return bag * 1000 + slot end

local function Taken()
    local set = {}
    for _, s in ipairs(basket) do set[SlotID(s.bag, s.slot)] = true end
    return set
end

local function NameOf(info)
    return info.itemName or (info.hyperlink and info.hyperlink:match("%[(.-)%]")) or "?"
end

local function ClassOf(link)
    local ok, _, _, _, _, _, classID = pcall(C_Item.GetItemInfoInstant, link)
    return ok and classID or nil
end

local function UnitPrice(key)
    local price = ns.Prices and ns.Prices:Get(key)
    return price and (price.min or price.value) or nil
end

-- Bag items that can go in the mail and aren't in the list yet, one group
-- per item, worth most first: { key, link, name, icon, count, worth, filter,
-- stacks = { { bag, slot, count, link } } }.
local function ReadBags()
    local taken = Taken()
    local groups, byKey = {}, {}
    for bag = 0, LAST_BAG do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.hyperlink and not info.isBound and not info.isLocked
                and not taken[SlotID(bag, slot)] then
                local key = Util.ItemKeyFromLink(info.hyperlink)
                if key then
                    local g = byKey[key]
                    if not g then
                        g = { key = key, link = info.hyperlink, name = NameOf(info), icon = info.iconFileID,
                              count = 0, stacks = {}, filter = CLASS_FILTER[ClassOf(info.hyperlink)] or "other" }
                        byKey[key] = g
                        groups[#groups + 1] = g
                    end
                    g.count = g.count + (info.stackCount or 1)
                    g.stacks[#g.stacks + 1] = { bag = bag, slot = slot, count = info.stackCount or 1, link = info.hyperlink }
                end
            end
        end
    end
    for _, g in ipairs(groups) do
        local unit = UnitPrice(g.key)
        g.worth = unit and unit * g.count or nil
        -- Biggest stacks first, so one click sends the most.
        table.sort(g.stacks, function(a, b) return a.count > b.count end)
    end
    table.sort(groups, function(a, b)
        if (a.worth ~= nil) ~= (b.worth ~= nil) then return a.worth ~= nil end
        if a.worth and a.worth ~= b.worth then return a.worth > b.worth end
        return a.name < b.name
    end)
    return groups
end

-- The list grouped by item for showing: { key, link, name, icon, count, stacks }.
local function BasketGroups()
    local groups, byKey = {}, {}
    for _, s in ipairs(basket) do
        local g = byKey[s.key]
        if not g then
            g = { key = s.key, link = s.link, name = s.name, icon = s.icon, count = 0, stacks = 0 }
            byKey[s.key] = g
            groups[#groups + 1] = g
        end
        g.count, g.stacks = g.count + s.count, g.stacks + 1
    end
    return groups
end

-- Drops stacks that left their bag slot (sold, moved, used).
local function Validate()
    for i = #basket, 1, -1 do
        local s = basket[i]
        local info = C_Container.GetContainerItemInfo(s.bag, s.slot)
        if not info or Util.ItemKeyFromLink(info.hyperlink) ~= s.key then
            table.remove(basket, i)
        else
            s.count = info.stackCount or s.count
        end
    end
end

local function AddStack(bag, slot, link, count)
    local info = C_Container.GetContainerItemInfo(bag, slot)
    basket[#basket + 1] = { bag = bag, slot = slot, key = Util.ItemKeyFromLink(link), link = link,
                            count = count, name = info and NameOf(info) or "?", icon = info and info.iconFileID }
end

-- The list split into mails of MAX_SEND stacks.
local function Split()
    local mails = {}
    for i, s in ipairs(basket) do
        local n = math.floor((i - 1) / MAX_SEND) + 1
        mails[n] = mails[n] or {}
        table.insert(mails[n], s)
    end
    return mails
end

local function Postage(mails)
    if #mails == 0 then return POSTAGE end
    local total = 0
    for _, m in ipairs(mails) do total = total + POSTAGE * math.max(1, #m) end
    return total
end

local function Trim(text) return ((text or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

local function IsMe(name)
    local me = UnitName("player")
    name = name:lower()
    return name == me:lower() or name == (me .. "-" .. GetNormalizedRealmName()):lower()
end

-- "Name" for my own realm, "Name-Realm" otherwise.
local function MailName(charKey)
    local name, realm = charKey:match("^([^%-]+)%-(.+)$")
    if not name then return charKey end
    return realm == GetNormalizedRealmName() and name or charKey
end

local function Remember(name)
    local list = ns.db.settings.mailRecent or {}
    for i = #list, 1, -1 do
        if list[i]:lower() == name:lower() then table.remove(list, i) end
    end
    table.insert(list, 1, name)
    while #list > MAX_RECENT do table.remove(list) end
    ns.db.settings.mailRecent = list
end

local function SetStatus(text)
    if frame then frame.status:SetText(text or "") end
end

-- ---------------------------------------------------------------------
-- Right-clicked bag items: Blizzard attaches them to its own mail (still
-- open underneath); move them into our list instead.
-- ---------------------------------------------------------------------

local function FindLocked(itemID, count, taken)
    for bag = 0, LAST_BAG do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.isLocked and info.itemID == itemID and (info.stackCount or 1) == count
                and not taken[SlotID(bag, slot)] then
                return bag, slot, info.hyperlink
            end
        end
    end
end

local function Capture()
    if run or not (frame and frame:IsShown()) then return end
    local taken, found = Taken(), false
    for i = 1, MAX_SEND do
        local _, itemID, _, count = GetSendMailItem(i)
        if itemID then
            found = true
            local bag, slot, link = FindLocked(itemID, count or 1, taken)
            if bag then
                taken[SlotID(bag, slot)] = true
                AddStack(bag, slot, link, count or 1)
            end
        end
    end
    if not found then return end
    for i = MAX_SEND, 1, -1 do
        if GetSendMailItem(i) then ClickSendMailItemButton(i, true) end
    end
    MailSend:Refresh()
end

-- ---------------------------------------------------------------------
-- Sending
-- ---------------------------------------------------------------------

local Step

local function Stop(message)
    if run and run.timer then run.timer:Cancel() end
    local wasRunning = run ~= nil
    run = nil
    if wasRunning then ClearSendMail() end
    SetStatus(message)
    MailSend:Refresh()
end

local function AutoSubject(mail, money)
    local first = mail[1]
    if not first then return Util.FormatMoney(money) end
    local count = 0
    for _, s in ipairs(mail) do
        if s.key == first.key then count = count + s.count end
    end
    local subject = first.name
    if count > 1 then subject = subject .. " x" .. count end
    if #mail > 1 and count < 2 * #mail then
        -- Other items too.
        local others = false
        for _, s in ipairs(mail) do if s.key ~= first.key then others = true end end
        if others then subject = subject .. " +" end
    end
    return subject
end

local function SendCurrent()
    if not run then return end
    local mail = run.mails[run.index] or {}
    local n = #run.mails
    local subject = run.subject ~= "" and run.subject or AutoSubject(mail, run.money)
    if n > 1 then subject = subject .. " (" .. run.index .. "/" .. n .. ")" end
    SetSendMailMoney(0)
    SetSendMailCOD(0)
    if run.index == 1 and run.money > 0 then
        if run.cod then SetSendMailCOD(run.money) else SetSendMailMoney(run.money) end
    end
    run.waiting = true
    SetStatus(L.MAILS_SENDING:format(run.index, n))
    SendMail(run.to, subject, run.body)
    run.timer = C_Timer.NewTimer(SEND_TIMEOUT, function()
        if run then run.timer = nil; Stop(L.MAILS_STUCK) end
    end)
end

Step = function()
    if not run then return end
    if not (MailFrame and MailFrame:IsShown()) then return Stop() end
    local mail = run.mails[run.index]
    if not mail then
        local sent = run.sent
        Remember(run.to)
        Stop(L.MAILS_DONE:format(sent, run.to))
        if frame then frame.money:SetText("") end
        return
    end
    ClearSendMail()
    ClearCursor()
    local attached = 0
    for i, s in ipairs(mail) do
        local info = C_Container.GetContainerItemInfo(s.bag, s.slot)
        if info and Util.ItemKeyFromLink(info.hyperlink) == s.key and not info.isLocked then
            C_Container.PickupContainerItem(s.bag, s.slot)
            ClickSendMailItemButton(i)
            if CursorHasItem() then ClearCursor() else attached = attached + 1 end
        end
    end
    if #mail > 0 and attached == 0 then
        return Stop(L.MAILS_ATTACH_FAILED)
    end
    run.timer = C_Timer.NewTimer(ATTACH_WAIT, function()
        if run then run.timer = nil; SendCurrent() end
    end)
end

-- What Send would do now: nil and a reason, or the plan.
local function Plan()
    if not frame then return nil end
    local to = Trim(frame.to:GetText())
    local money = ns.Shopping.ParsePrice(Trim(frame.money:GetText())) or 0
    local mails = Split()
    local postage = Postage(mails)
    local plan = { to = to, money = money, mails = mails, postage = postage, cod = frame.cod }
    if to == "" then return nil, L.MAILS_NEED_TO, plan end
    if IsMe(to) then return nil, L.MAILS_NOT_SELF, plan end
    if #mails == 0 and money == 0 then return nil, L.MAILS_NEED_SOMETHING, plan end
    if frame.cod then
        if money == 0 then return nil, L.MAILS_COD_NEEDS_GOLD, plan end
        if #mails == 0 then return nil, L.MAILS_COD_NEEDS_ITEMS, plan end
        if #mails > 1 then return nil, L.MAILS_COD_ONE_MAIL:format(MAX_SEND), plan end
    end
    local cost = postage + (frame.cod and 0 or money)
    if cost > GetMoney() then return nil, L.MAILS_NOT_ENOUGH, plan end
    return plan, nil, plan
end

function MailSend:Send()
    if run then return end
    Validate()
    local plan, reason = Plan()
    if not plan then return SetStatus(reason) end
    if #plan.mails == 0 then plan.mails = { {} } end
    run = { to = plan.to, subject = Trim(frame.subject:GetText()), body = frame.body:GetText() or "",
            mails = plan.mails, index = 1, money = plan.money, cod = plan.cod, sent = 0 }
    frame.to:ClearFocus(); frame.subject:ClearFocus(); frame.body:ClearFocus(); frame.money:ClearFocus()
    MailSend:Refresh()
    Step()
end

ns.Events:On("MAIL_SEND_SUCCESS", function()
    if not (run and run.waiting) then return end
    run.waiting = false
    if run.timer then run.timer:Cancel(); run.timer = nil end
    -- Those stacks are gone from the bags: out of the list.
    local sentSlots = {}
    for _, s in ipairs(run.mails[run.index] or {}) do sentSlots[SlotID(s.bag, s.slot)] = true end
    for i = #basket, 1, -1 do
        if sentSlots[SlotID(basket[i].bag, basket[i].slot)] then table.remove(basket, i) end
    end
    run.sent, run.index = run.sent + 1, run.index + 1
    MailSend:Refresh()
    run.timer = C_Timer.NewTimer(STEP_DELAY, function()
        if run then run.timer = nil; Step() end
    end)
end)

ns.Events:On("MAIL_FAILED", function()
    if not run then return end
    local message = run.error and L.MAILS_FAILED_WHY:format(run.error) or L.MAILS_FAILED
    if run.sent > 0 then message = message .. " " .. L.MAILS_SENT_SOME:format(run.sent) end
    Stop(message)
end)

ns.Events:On("UI_ERROR_MESSAGE", function(_, _, message)
    if run and type(message) == "string" then run.error = message end
end)

ns.Events:On("MAIL_SEND_INFO_UPDATE", function()
    if run then return end
    -- After Blizzard's own handler has attached the item.
    C_Timer.After(0, Capture)
end)

ns.Events:On("BAG_UPDATE_DELAYED", function()
    if frame and frame:IsShown() and not run then
        Validate()
        Util.Debounce("mailSend", 0.2, function() MailSend:Refresh() end)
    end
end)

-- ---------------------------------------------------------------------
-- Lists
-- ---------------------------------------------------------------------

local function MakeList(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    scroll:SetScript("OnSizeChanged", function(_, width) content:SetWidth(width) end)
    return { scroll = scroll, content = content, rows = {} }
end

local function CreateRow(list, index, onClick, onEnter)
    local row = CreateFrame("Button", nil, list.content)
    row:SetHeight(ROW)
    row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW)
    row:SetPoint("RIGHT")
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    if index % 2 == 0 then ns.Skin.RowBand(row) end
    row:SetHighlightTexture("Interface\\Buttons\\WHITE8x8")
    row:GetHighlightTexture():SetVertexColor(1, 0.82, 0.15, 0.08)

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(14, 14)
    row.icon:SetPoint("LEFT", 4, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.right:SetPoint("RIGHT", -4, 0)
    row.right:SetWidth(78)
    row.right:SetJustifyH("RIGHT")
    row.right:SetWordWrap(false)

    row.count = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.count:SetPoint("RIGHT", row.right, "LEFT", -4, 0)
    row.count:SetWidth(52)
    row.count:SetJustifyH("RIGHT")
    row.count:SetWordWrap(false)

    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.name:SetPoint("RIGHT", row.count, "LEFT", -4, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row:SetScript("OnClick", function(self, button) if self.data then onClick(self.data, button) end end)
    row:SetScript("OnEnter", function(self)
        if not self.data then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.data.link then GameTooltip:SetHyperlink(self.data.link) else GameTooltip:SetText(self.data.name) end
        onEnter(self.data)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

local function Fill(list, items, onClick, onEnter, setRow)
    for i, data in ipairs(items) do
        local row = list.rows[i] or CreateRow(list, i, onClick, onEnter)
        list.rows[i] = row
        row.data = data
        row.icon:SetTexture(data.icon or 134400)
        row.name:SetText(data.link or data.name)
        setRow(row, data)
        row:Show()
    end
    for i = #items + 1, #list.rows do
        list.rows[i]:Hide()
        list.rows[i].data = nil
    end
    list.content:SetHeight(math.max(1, #items * ROW))
end

local shownGroups = {}

local function ShownInBags(g, text, filter)
    if filter ~= "all" and g.filter ~= filter then return false end
    return text == "" or g.name:lower():find(text, 1, true) ~= nil
end

function MailSend:AddGroup(g, all)
    if run then return end
    for _, s in ipairs(g.stacks) do
        AddStack(s.bag, s.slot, s.link, s.count)
        if not all then break end
    end
    SetStatus("")
    self:Refresh()
end

function MailSend:RemoveGroup(g, all)
    if run then return end
    for i = #basket, 1, -1 do
        if basket[i].key == g.key then
            table.remove(basket, i)
            if not all then break end
        end
    end
    SetStatus("")
    self:Refresh()
end

function MailSend:Refresh()
    if not frame or not frame:IsShown() then return end
    local filter = ns.db.settings.mailSendFilter or "all"
    frame.filter:SetText(L["MAILS_FILTER_" .. filter:upper()])
    local text = (frame.search:GetText() or ""):lower()

    wipe(shownGroups)
    for _, g in ipairs(ReadBags()) do
        if ShownInBags(g, text, filter) then shownGroups[#shownGroups + 1] = g end
    end
    Fill(frame.bags, shownGroups,
        function(g, button) MailSend:AddGroup(g, IsShiftKeyDown() or button == "RightButton") end,
        function(g)
            if g.worth then GameTooltip:AddLine(L.MAILS_WORTH:format(Util.FormatMoneyIcons(g.worth)), 1, 1, 1) end
            GameTooltip:AddLine(#g.stacks > 1 and L.MAILS_ADD_TIP_MANY:format(#g.stacks) or L.MAILS_ADD_TIP_ONE, 0.6, 0.8, 1, true)
        end,
        function(row, g)
            row.count:SetText("x" .. BreakUpLargeNumbers(g.count))
            row.right:SetText(g.worth and Util.FormatMoney(g.worth) or "")
        end)
    frame.bagsEmpty:SetShown(#shownGroups == 0)
    frame.addAll:SetEnabled(#shownGroups > 0 and not run)

    local groups = BasketGroups()
    Fill(frame.basket, groups,
        function(g, button) MailSend:RemoveGroup(g, IsShiftKeyDown() or button == "RightButton") end,
        function(g)
            GameTooltip:AddLine(g.stacks > 1 and L.MAILS_REMOVE_TIP_MANY:format(g.stacks) or L.MAILS_REMOVE_TIP_ONE, 0.6, 0.8, 1, true)
        end,
        function(row, g)
            row.count:SetText("")
            row.right:SetText("x" .. BreakUpLargeNumbers(g.count))
        end)
    frame.basketEmpty:SetShown(#groups == 0)
    frame.clear:SetEnabled(#basket > 0 and not run)

    local plan, reason, info = Plan()
    local mails = #info.mails
    if #basket == 0 then
        frame.basketHead:SetText(L.MAILS_TO_SEND)
    else
        frame.basketHead:SetText(L.MAILS_TO_SEND_COUNT:format(#basket, math.max(1, mails)))
    end
    frame.postage:SetText(L.MAILS_POSTAGE:format(Util.FormatMoneyIcons(info.postage)))

    frame.sendGold:SetActive(not frame.cod)
    frame.codButton:SetActive(frame.cod)

    if run then
        frame.send:SetText(L.MAILS_SENDING_BUTTON)
        frame.send:SetEnabled(false)
    else
        local label
        if mails > 1 then
            label = L.MAILS_SEND_MANY:format(mails)
        else
            label = L.MAILS_SEND_ONE
        end
        if info.to ~= "" then label = label .. " " .. L.MAILS_SEND_TO:format(info.to) end
        frame.send:SetText(label)
        frame.send:SetEnabled(plan ~= nil)
        frame.send.reason = reason
    end
end

-- ---------------------------------------------------------------------
-- The frame
-- ---------------------------------------------------------------------

local function Input(parent, width, hint)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(width, 20)
    box:SetAutoFocus(false)
    box:SetFontObject(ChatFontNormal)
    box:SetScript("OnEscapePressed", box.ClearFocus)
    if hint then
        box.hint = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        box.hint:SetPoint("LEFT", 2, 0)
        box.hint:SetText(hint)
        box:HookScript("OnTextChanged", function(self) self.hint:SetShown(self:GetText() == "") end)
    end
    return box
end

local function Label(parent, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetText(text)
    return fs
end

local function Toggle(parent, text, width)
    local b = ns.Skin.Button(parent, text, width, 20)
    function b:SetActive(active)
        if active then
            self.bg:SetColorTexture(0.35, 0.28, 0.05, 1)
        else
            self.bg:SetColorTexture(0.10, 0.11, 0.14, 1)
        end
    end
    return b
end

local function Tip(widget, text)
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(type(text) == "function" and text(self) or text, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function RecipientMenu(owner)
    local entries = {}
    local alts = {}
    for key, char in pairs(ns.db.characters or {}) do
        if key ~= ns.charKey and char.realmGroup == ns.realmGroup then
            alts[#alts + 1] = { key = key, seen = char.lastSeen or 0 }
        end
    end
    table.sort(alts, function(a, b) return a.seen > b.seen end)
    if #alts > 0 then
        entries[#entries + 1] = { title = true, text = L.MAILS_YOUR_CHARACTERS }
        for _, alt in ipairs(alts) do
            local name = MailName(alt.key)
            entries[#entries + 1] = { text = name, func = function() frame.to:SetText(name) end }
        end
    end
    local recent = ns.db.settings.mailRecent or {}
    if #recent > 0 then
        entries[#entries + 1] = { title = true, text = L.MAILS_RECENT }
        for _, name in ipairs(recent) do
            entries[#entries + 1] = { text = name, func = function() frame.to:SetText(name) end }
        end
    end
    if #entries == 0 then
        entries[1] = { title = true, text = L.MAILS_NO_NAMES }
    end
    ns.AHKit.Menu(owner, entries)
end

local function FilterMenu(owner)
    local entries = {}
    for _, f in ipairs(FILTERS) do
        entries[#entries + 1] = {
            text = L["MAILS_FILTER_" .. f:upper()],
            radio = function() return (ns.db.settings.mailSendFilter or "all") == f end,
            func = function() ns.db.settings.mailSendFilter = f; MailSend:Refresh() end,
        }
    end
    ns.AHKit.Menu(owner, entries)
end

local function Build()
    frame = CreateFrame("Frame", "AuctionCoachMailSend", MailFrame, "BackdropTemplate")
    frame:SetPoint("TOPLEFT", MailFrame, "TOPLEFT", 0, 0)
    frame:SetPoint("BOTTOMLEFT", MailFrame, "BOTTOMLEFT", 0, 0)
    local width = math.max(560, MailFrame:GetWidth())
    frame:SetWidth(width)
    frame:SetFrameLevel(math.min(MailFrame:GetFrameLevel() + 500, 9000))
    frame:EnableMouse(true)
    frame:Hide()
    local bg = ns.Skin.BG
    ns.Skin.Backdrop(frame, { bg[1], bg[2], bg[3], 1 })

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", 12, -10)
    frame.title:SetText(L.MAILS_TITLE)

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", -2, -2)
    frame.close:SetScript("OnClick", function() HideUIPanel(MailFrame) end)

    frame.blizzard = ns.Skin.Button(frame, L.MAILS_BLIZZARD, 110, 20)
    frame.blizzard:SetPoint("RIGHT", frame.close, "LEFT", -4, 0)
    frame.blizzard:SetScript("OnClick", function() ns.MailPanel:ShowBlizzard() end)

    -- To, the names menu, Subject.
    local toLabel = Label(frame, L.MAILS_TO)
    toLabel:SetPoint("TOPLEFT", 14, -42)
    frame.to = Input(frame, 150, L.MAILS_TO_HINT)
    frame.to:SetPoint("LEFT", toLabel, "RIGHT", 10, 0)
    frame.names = ns.Skin.Button(frame, "", 22, 20)
    frame.names:SetPoint("LEFT", frame.to, "RIGHT", 2, 0)
    local arrow = frame.names:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(10, 10)
    arrow:SetPoint("CENTER")
    arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
    arrow:SetRotation(-math.pi / 2)
    arrow:SetVertexColor(1, 0.82, 0.15)
    frame.names:SetScript("OnClick", function(self) RecipientMenu(self) end)
    Tip(frame.names, L.MAILS_NAMES_TIP)

    local subjectLabel = Label(frame, L.MAILS_SUBJECT)
    subjectLabel:SetPoint("LEFT", frame.names, "RIGHT", 14, 0)
    frame.subject = Input(frame, 100, L.MAILS_SUBJECT_HINT)
    frame.subject:SetPoint("LEFT", subjectLabel, "RIGHT", 10, 0)
    frame.subject:SetPoint("RIGHT", -16, 0)

    local bodyLabel = Label(frame, L.MAILS_MESSAGE)
    bodyLabel:SetPoint("TOPLEFT", toLabel, "BOTTOMLEFT", 0, -16)
    frame.body = Input(frame, 100, L.MAILS_MESSAGE_HINT)
    frame.body:SetPoint("LEFT", bodyLabel, "RIGHT", 10, 0)
    frame.body:SetPoint("RIGHT", -16, 0)
    frame.body:SetMaxLetters(500)

    -- Bags on the left, the list to send on the right.
    local top = -100
    local bagsHead = Label(frame, L.MAILS_BAGS)
    bagsHead:SetPoint("TOPLEFT", 12, top)
    frame.filter = ns.Skin.Button(frame, "", 96, 20)
    frame.filter:SetPoint("TOPLEFT", 12 + LEFT_WIDTH - 96, top + 4)
    frame.filter:SetScript("OnClick", function(self) FilterMenu(self) end)
    frame.search = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
    frame.search:SetHeight(20)
    frame.search:SetPoint("LEFT", bagsHead, "RIGHT", 12, 0)
    frame.search:SetPoint("RIGHT", frame.filter, "LEFT", -6, 0)
    frame.search:SetAutoFocus(false)
    if frame.search.Instructions then frame.search.Instructions:SetText(L.MAILS_SEARCH) end
    frame.search:HookScript("OnTextChanged", function() MailSend:Refresh() end)

    frame.basketHead = Label(frame, L.MAILS_TO_SEND)
    frame.basketHead:SetPoint("TOPLEFT", 12 + LEFT_WIDTH + 16, top)

    local divider = frame:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(1, 1, 1, 0.1)
    divider:SetWidth(1)
    divider:SetPoint("TOPLEFT", 12 + LEFT_WIDTH + 7, top + 2)

    -- Bottom up: status, Send, gold row, Add all / Clear.
    frame.status = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.status:SetPoint("BOTTOMLEFT", 10, 8)
    frame.status:SetPoint("RIGHT", -10, 0)
    frame.status:SetJustifyH("LEFT")
    frame.status:SetHeight(12)

    frame.send = ns.Skin.Button(frame, L.MAILS_SEND_ONE, width - 20, 26)
    frame.send:SetPoint("BOTTOMLEFT", 10, 24)
    frame.send:SetMotionScriptsWhileDisabled(true)
    frame.send:SetScript("OnClick", function() MailSend:Send() end)
    Tip(frame.send, function(self)
        if self.reason and not self:IsEnabled() then return self.reason end
        return L.MAILS_SEND_TIP:format(MAX_SEND)
    end)

    local goldLabel = Label(frame, L.MAILS_GOLD)
    goldLabel:SetPoint("BOTTOMLEFT", 14, 60)
    frame.money = Input(frame, 110, L.MAILS_GOLD_HINT)
    frame.money:SetPoint("LEFT", goldLabel, "RIGHT", 10, 0)
    frame.money:HookScript("OnTextChanged", function() MailSend:Refresh() end)
    frame.sendGold = Toggle(frame, L.MAILS_SEND_GOLD, 90)
    frame.sendGold:SetPoint("LEFT", frame.money, "RIGHT", 8, 0)
    frame.sendGold:SetScript("OnClick", function() frame.cod = false; MailSend:Refresh() end)
    Tip(frame.sendGold, L.MAILS_SEND_GOLD_TIP)
    frame.codButton = Toggle(frame, L.MAILS_COD, 70)
    frame.codButton:SetPoint("LEFT", frame.sendGold, "RIGHT", 4, 0)
    frame.codButton:SetScript("OnClick", function() frame.cod = true; MailSend:Refresh() end)
    Tip(frame.codButton, L.MAILS_COD_TIP)
    frame.postage = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.postage:SetPoint("RIGHT", frame, "BOTTOMRIGHT", -14, 70)
    frame.postage:SetJustifyH("RIGHT")

    local footLine = frame:CreateTexture(nil, "ARTWORK")
    footLine:SetColorTexture(1, 1, 1, 0.1)
    footLine:SetHeight(1)
    footLine:SetPoint("BOTTOMLEFT", 8, 86)
    footLine:SetPoint("RIGHT", -8, 0)

    frame.addAll = ns.Skin.Button(frame, L.MAILS_ADD_ALL, LEFT_WIDTH, 22)
    frame.addAll:SetPoint("BOTTOMLEFT", 12, 94)
    frame.addAll:SetScript("OnClick", function()
        for _, g in ipairs(shownGroups) do
            for _, s in ipairs(g.stacks) do AddStack(s.bag, s.slot, s.link, s.count) end
        end
        SetStatus("")
        MailSend:Refresh()
    end)
    Tip(frame.addAll, L.MAILS_ADD_ALL_TIP)

    frame.clear = ns.Skin.Button(frame, L.MAILS_CLEAR, width - LEFT_WIDTH - 40, 22)
    frame.clear:SetPoint("BOTTOMLEFT", 12 + LEFT_WIDTH + 16, 94)
    frame.clear:SetScript("OnClick", function() wipe(basket); SetStatus(""); MailSend:Refresh() end)

    divider:SetPoint("BOTTOM", frame.addAll, "TOP", 0, 2)

    frame.bags = MakeList(frame)
    frame.bags.scroll:SetPoint("TOPLEFT", 12, top - 22)
    frame.bags.scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", 12 + LEFT_WIDTH - 22, 120)
    frame.basket = MakeList(frame)
    frame.basket.scroll:SetPoint("TOPLEFT", 12 + LEFT_WIDTH + 16, top - 22)
    frame.basket.scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -30, 120)

    frame.bagsEmpty = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    frame.bagsEmpty:SetPoint("TOPLEFT", frame.bags.scroll, "TOPLEFT", 4, -8)
    frame.bagsEmpty:SetPoint("RIGHT", frame.bags.scroll, "RIGHT", 0, 0)
    frame.bagsEmpty:SetJustifyH("LEFT")
    frame.bagsEmpty:SetText(L.MAILS_BAGS_EMPTY)
    frame.basketEmpty = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    frame.basketEmpty:SetPoint("TOPLEFT", frame.basket.scroll, "TOPLEFT", 4, -8)
    frame.basketEmpty:SetPoint("RIGHT", frame.basket.scroll, "RIGHT", 0, 0)
    frame.basketEmpty:SetJustifyH("LEFT")
    frame.basketEmpty:SetText(L.MAILS_BASKET_EMPTY)

    -- Tab moves through the boxes; Enter in a box moves on, Enter in Gold sends.
    local order = { frame.to, frame.subject, frame.body, frame.money }
    for i, box in ipairs(order) do
        local nextBox = order[i % #order + 1]
        box:SetScript("OnTabPressed", function() nextBox:SetFocus() end)
        box:SetScript("OnEnterPressed", function(self)
            if self == frame.money then self:ClearFocus(); MailSend:Send() else nextBox:SetFocus() end
        end)
    end
    frame.to:HookScript("OnTextChanged", function() MailSend:Refresh() end)

    frame:SetScript("OnShow", function()
        Validate()
        MailSend:Refresh()
    end)
end

-- Shown or hidden by MailPanel, which decides which view is up.
function MailSend:SetShown(show)
    if show and not frame then Build() end
    if frame then frame:SetShown(show) end
end

function MailSend:IsShown()
    return frame ~= nil and frame:IsShown()
end

-- A fresh page each time the mailbox opens.
ns.Events:On("MAIL_SHOW", function()
    wipe(basket)
    if frame then
        frame.cod = false
        frame.to:SetText(""); frame.subject:SetText(""); frame.body:SetText(""); frame.money:SetText("")
        frame.search:SetText("")
        SetStatus("")
    end
end)

ns.Events:On("MAIL_CLOSED", function()
    if run then Stop() end
    wipe(basket)
end)
