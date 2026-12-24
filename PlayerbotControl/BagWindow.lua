-- Playerbot Control: a bot's bags, for picking what it sells or trades.
--
-- Opened from Sell (right-click) and Trade with one of your bots targeted.
--   sell   click an item and the bot sells it to the vendor it is next to;
--          the bot's buyback list sits underneath
--   trade  a trade opens with the bot; click an item and the bot puts it in
--          the trade window, then accept as usual
-- The bags are fetched once when the window opens; Refresh fetches again.
--
-- Tabs split the bags by kind of item, and the search box filters by name.
-- In the Sell window:
--   Sell shown     sells what the tab and search show, protected items aside
--   Suggested      what the bot most likely doesn't need: grey items,
--                  consumables 10 or more levels below it (not weapon
--                  stones, oils or poisons, which bots use) and (an option)
--                  trade goods. Clean up sells them all.
--   Quest          Destroy shown destroys quest items, which often can't be sold
-- In the Trade window:
--   soulbound weapons and armour go in the trade's bottom "will not be
--   traded" slot, where you can enchant them; the bot keeps them
--   Worn           the bot's equipped gear: click a piece and the bot takes it
--                  off and puts it in that slot; it puts it back on when the
--                  trade window closes
-- Protected, so never suggested or done in bulk: rare or better, soulbound
-- gear, the Hearthstone and your keep list (Alt-click an item).
-- An item that can't be sold offers to be destroyed when clicked.

local PBC = PlayerbotControl
local Bridge = PBC.Bridge

local BagWindow = {}
PBC.BagWindow = BagWindow

local SIZE = 32
local GAP = 4
local COLUMNS = 11
local BUYBACK_SLOTS = 12
local TRADE_WAIT = 5      -- seconds a bot gets to answer a trade
local HEARTHSTONE = 6948
local CONSUMABLE_GAP = 10 -- levels below the bot before a consumable is suggested
local BULK_GAP = 0.3      -- seconds between bulk sells/destroys (the bridge allows 8 per 2 s)
local LIST_TOP = 140      -- where the items start, below tabs and search

local TABS = {
    { id = "all",       name = "All" },
    { id = "gear",      name = "Gear" },
    { id = "consume",   name = "Consumables" },
    { id = "trade",     name = "Trade goods" },
    { id = "quest",     name = "Quest" },
    { id = "junk",      name = "Junk" },
    { id = "other",     name = "Other" },
    { id = "suggested", name = "Suggested", sellOnly = true },
    { id = "worn",      name = "Worn",      tradeOnly = true },
}

-- The trade slot for items that aren't handed over (enchanting, lockboxes).
local ENCHANT_SLOT = 6

-- Equipment slots as the game numbers them for a unit (1-19); the bridge
-- counts from 0. Shown in this order in the Worn tab.
local WORN_SLOTS = { 1, 2, 3, 15, 5, 4, 19, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
-- Headings in the All tab, in this order.
local GROUPS = { "gear", "consume", "trade", "quest", "junk", "other" }
local GROUP_NAMES = {}
for _, tab in ipairs(TABS) do
    GROUP_NAMES[tab.id] = tab.name
end

local REASONS = {
    VENDOR_NOT_FOUND = "isn't standing next to a vendor",
    QUEST_ITEM       = "can't sell quest items",
    KEY_ITEM         = "can't sell keys",
    HEARTHSTONE      = "won't sell its hearthstone",
    NO_SELL_PRICE    = "can't sell that: it has no sell price",
    NONEMPTY_BAG     = "can't sell a bag with items in it",
    SOURCE_STALE     = "doesn't have that item there any more. Refresh the bags",
    NO_TRADE         = "isn't in a trade with you",
    WRONG_TRADER     = "is trading with someone else",
    TRADE_FULL       = "has no room left in the trade window",
    NOT_TRADABLE     = "can't trade that item",
    WRONG_BINDING    = "can't trade soulbound items",
    BOT_DEAD         = "is dead",
    RATE_LIMIT       = "was asked too quickly, try again in a moment",
    TIMEOUT          = "didn't answer",
    NOT_ENOUGH_MONEY = "doesn't have the money to buy it back",
    TRADE_ACTIVE     = "is in a trade, so it can't sell right now",
    MONEY_LIMIT      = "can't carry any more gold",
    SALE_UNVERIFIED  = "couldn't confirm the sale went through. Refresh the bags",
}

-- Refusals that mean the item can only be destroyed.
local UNSELLABLE = { QUEST_ITEM = true, NO_SELL_PRICE = true }

local function reasonText(reason)
    return REASONS[reason] or ("refused (" .. tostring(reason) .. ")")
end

-------------------------------------------------------------------------------
-- Items: what kind, and whether they're protected or suggested
-------------------------------------------------------------------------------

-- The item classes by their (localised) names, from the auction house list:
-- Weapon, Armor, Container, Consumable, Glyph, Trade Goods, Projectile,
-- Quiver, Recipe, Gem, Miscellaneous, Quest.
local classIds
local function classOf(itemType)
    if not classIds then
        classIds = {}
        for index, name in ipairs({ GetAuctionItemClasses() }) do
            classIds[name] = index
        end
    end
    return classIds[itemType]
end

-- Sharpening stones, weightstones, oils and poisons: bots use these, so
-- they're never suggested. The client doesn't file them all under one
-- subclass, so their (English) names are checked too.
local ENHANCEMENT = "Item Enhancement"
local ENHANCEMENT_NAMES = { "Sharpening Stone$", "Weightstone$", " Oil$", "Poison" }

local function isEnhancement(name, itemSubType)
    if itemSubType == ENHANCEMENT then
        return true
    end
    for _, pattern in ipairs(ENHANCEMENT_NAMES) do
        if string.find(name, pattern) then
            return true
        end
    end
    return false
end

local CLASS_GROUP = { [1] = "gear", [2] = "gear", [4] = "consume", [6] = "trade", [10] = "trade", [12] = "quest" }

-- Fills in what the client knows about an item. False while it isn't cached.
local function describe(entry)
    if entry.name then
        return true
    end
    local name, itemLink, quality, itemLevel, minLevel, itemType, itemSubType, _, _, _, sellPrice = GetItemInfo(entry.itemId)
    if not name then
        return false
    end
    entry.name, entry.link, entry.quality = name, itemLink, quality or 1
    entry.level = (minLevel and minLevel > 0) and minLevel or (itemLevel or 0)
    entry.sellPrice = sellPrice or 0
    entry.enhancement = isEnhancement(name, itemSubType)
    if entry.quality == 0 then
        entry.group = "junk"
    else
        entry.group = CLASS_GROUP[classOf(itemType) or 0] or "other"
    end
    return true
end

-- Weapons and armour: what can go in the trade's bottom slot for enchanting.
local function isEnchantable(entry)
    local _, _, _, _, _, itemType = GetItemInfo(entry.itemId)
    local class = itemType and classOf(itemType)
    return class == 1 or class == 2
end

local function isProtected(entry)
    return entry.itemId == HEARTHSTONE
        or PBC.db.keep[entry.itemId]
        or (entry.quality or 0) >= 3
        or (entry.soulbound and IsEquippableItem(entry.itemId))
end

local function isSuggested(entry, botLevel)
    if not entry.name or isProtected(entry) or entry.sellPrice <= 0 then
        return false
    end
    if entry.group == "junk" then
        return true
    end
    if entry.group == "consume" then
        return not entry.enhancement and botLevel and entry.level > 0 and botLevel - entry.level >= CONSUMABLE_GAP
    end
    if entry.group == "trade" then
        return PBC.db.suggestTradeGoods
    end
    return false
end

-- Asking the server about items the client hasn't seen yet.
local scanner
local function requestInfo(itemId)
    if not scanner then
        scanner = CreateFrame("GameTooltip", "PlayerbotControlBagScanner", UIParent, "GameTooltipTemplate")
        scanner:SetOwner(UIParent, "ANCHOR_NONE")
    end
    scanner:SetHyperlink("item:" .. itemId)
end

local function link(entry)
    return entry.link or ("item " .. entry.itemId)
end

local function countText(entry)
    return (entry.count or 1) > 1 and (" x" .. entry.count) or ""
end

-------------------------------------------------------------------------------
-- Frame
-------------------------------------------------------------------------------

local function itemButton(parent)
    local button = CreateFrame("Button", nil, parent)
    button:SetWidth(SIZE)
    button:SetHeight(SIZE)
    button:RegisterForClicks("LeftButtonUp")

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(button)
    button.icon = icon

    local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
    button.count = count

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    border:SetBlendMode("ADD")
    border:SetWidth(SIZE * 1.8)
    border:SetHeight(SIZE * 1.8)
    border:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.border = border

    local lock = button:CreateTexture(nil, "OVERLAY")
    lock:SetTexture("Interface\\Buttons\\LockButton-Locked-Up")
    lock:SetWidth(20)
    lock:SetHeight(20)
    lock:SetPoint("TOPLEFT", button, "TOPLEFT", -4, 4)
    button.lock = lock

    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    button:SetScript("OnEnter", function(self)
        if not self.entry then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:" .. self.entry.itemId)
        if self.hint then
            GameTooltip:AddLine(self.hint, 0.2, 1, 0.2, true)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    return button
end

local function showItem(button, entry)
    button.entry = entry
    button.icon:SetTexture(GetItemIcon(entry.itemId) or "Interface\\Icons\\INV_Misc_QuestionMark")
    button.count:SetText((entry.count or 1) > 1 and entry.count or "")
    local _, _, quality = GetItemInfo(entry.itemId)
    if quality and quality > 1 then
        local r, g, b = GetItemQualityColor(quality)
        button.border:SetVertexColor(r, g, b)
        button.border:Show()
    else
        button.border:Hide()
    end
    if PBC.db.keep[entry.itemId] then
        button.lock:Show()
    else
        button.lock:Hide()
    end
    button:SetAlpha(entry.done and 0.35 or 1)
    button:Show()
end

local function smallButton(parent, width, text)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetWidth(width)
    button:SetHeight(20)
    button:SetText(text)
    button:SetNormalFontObject("GameFontNormalSmall")
    button:SetHighlightFontObject("GameFontHighlightSmall")
    button:SetDisabledFontObject("GameFontDisableSmall")
    return button
end

function BagWindow:Create()
    if self.frame then
        return
    end
    local frame = CreateFrame("Frame", "PlayerbotControlBagWindow", UIParent)
    frame:SetWidth(COLUMNS * (SIZE + GAP) + 28)
    frame:SetHeight(200)
    frame:SetPoint("CENTER", UIParent, "CENTER", 250, 0)
    -- Below DIALOG, so confirmation pop-ups always show on top of it. Bag
    -- addons often share HIGH; top-level lifts the whole window (items too)
    -- above them when it opens or is clicked, instead of interleaving.
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    frame:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()
    tinsert(UISpecialFrames, "PlayerbotControlBagWindow")
    self.frame = frame

    local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOP", frame, "TOP", 0, -16)
    self.title = title

    local status = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    status:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -34)
    status:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
    status:SetJustifyH("LEFT")
    status:SetHeight(26)
    status:SetJustifyV("TOP")
    self.status = status

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    -- Tabs: two rows of four.
    local inner = COLUMNS * (SIZE + GAP) - GAP
    local tabWidth = math.floor((inner - 3 * 4) / 4)
    self.tabs = {}
    for index, tab in ipairs(TABS) do
        local button = smallButton(frame, tabWidth, tab.name)
        local column = (index - 1) % 4
        local row = math.floor((index - 1) / 4)
        button:SetPoint("TOPLEFT", frame, "TOPLEFT", 16 + column * (tabWidth + 4), -62 - row * 22)
        button.id = tab.id
        button.label = tab.name
        button.sellOnly = tab.sellOnly
        button:SetScript("OnClick", function(b)
            BagWindow:SelectTab(b.id)
        end)
        self.tabs[#self.tabs + 1] = button
    end

    -- Search box, and the button for the shown items next to it.
    local search = CreateFrame("EditBox", "PlayerbotControlBagSearch", frame, "InputBoxTemplate")
    search:SetWidth(150)
    search:SetHeight(20)
    search:SetPoint("TOPLEFT", frame, "TOPLEFT", 22, -110)
    search:SetAutoFocus(false)
    search:SetScript("OnTextChanged", function()
        BagWindow:Layout()
    end)
    search:SetScript("OnEscapePressed", function(box)
        box:SetText("")
        box:ClearFocus()
    end)
    search:SetScript("OnEnterPressed", function(box)
        box:ClearFocus()
    end)
    search:SetScript("OnEditFocusGained", function()
        BagWindow.placeholder:Hide()
    end)
    search:SetScript("OnEditFocusLost", function(box)
        if box:GetText() == "" then
            BagWindow.placeholder:Show()
        end
    end)
    self.search = search

    local placeholder = search:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    placeholder:SetPoint("LEFT", search, "LEFT", 2, 0)
    placeholder:SetText("Search")
    self.placeholder = placeholder

    local bulk = smallButton(frame, 110, "Sell shown")
    bulk:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -16, -110)
    bulk:SetScript("OnClick", function()
        BagWindow:Bulk()
    end)
    self.bulkButton = bulk

    local refresh = smallButton(frame, 70, "Refresh")
    refresh:SetPoint("RIGHT", bulk, "LEFT", -4, 0)
    refresh:SetScript("OnClick", function()
        BagWindow:Load()
    end)
    self.refresh = refresh

    local empty = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    empty:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -LIST_TOP)
    self.empty = empty

    local buybackLabel = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    buybackLabel:SetText("Buy back")
    self.buybackLabel = buybackLabel

    self.items = {}
    self.headings = {}
    self.buyback = {}
    for i = 1, BUYBACK_SLOTS do
        local button = itemButton(frame)
        button:SetScript("OnClick", function(b)
            BagWindow:BuyBack(b.entry)
        end)
        self.buyback[i] = button
    end

    frame:SetScript("OnHide", function()
        if BagWindow.mode == "trade" and TradeFrame and TradeFrame:IsShown() then
            CloseTrade()
        end
        BagWindow.bot = nil
        BagWindow.bulkRunning = nil
    end)

    -- Trade mode follows the trade window.
    local events = CreateFrame("Frame")
    events:RegisterEvent("TRADE_SHOW")
    events:RegisterEvent("TRADE_CLOSED")
    events:SetScript("OnEvent", function(_, event)
        -- Any trade window opening or closing ends the wait for an answer.
        BagWindow.attempt = nil
        if event == "TRADE_CLOSED" then
            BagWindow.enchantSlot = nil
            BagWindow:PutBackOn()
        end
        if BagWindow.mode ~= "trade" or not frame:IsShown() then
            return
        end
        if event == "TRADE_SHOW" then
            BagWindow.trading = true
            BagWindow:SetStatus("Click an item and " .. BagWindow.bot .. " puts it in the trade window. Accept when you're done.")
        elseif event == "TRADE_CLOSED" then
            BagWindow.trading = false
            frame:Hide()
        end
    end)
end

function BagWindow:SetStatus(text)
    self.status:SetText(text)
end

-------------------------------------------------------------------------------
-- Opening
-------------------------------------------------------------------------------

-- mode: "sell" or "trade". Uses your current target.
function BagWindow:OpenFor(mode)
    local label = (mode == "trade") and "Trade" or "Sell"
    local target = UnitExists("target") and UnitIsPlayer("target") and UnitName("target")
    local inGroup = false
    if target then
        if PBC:InRaid() then
            inGroup = UnitInRaid("target") and true or false
        else
            inGroup = UnitInParty("target") and true or false
        end
    end
    if not target or target == UnitName("player") or not inGroup then
        PBC:Print(label .. ": target one of your bots in your group first.")
        return
    end
    if not Bridge:IsReady() then
        PBC:Print(label .. ": " .. Bridge:StatusText())
        Bridge:Hello()
        return
    end
    if mode == "trade" and not CheckInteractDistance("target", 2) then
        PBC:Print("Trade: " .. target .. " is too far away to trade with.")
        return
    end
    local level = UnitLevel("target")

    -- A passive bot can't answer a trade, which would leave you stuck
    -- "already trading" until you log out, so check before asking.
    if mode == "trade" then
        Bridge:BotStrategies(target, function(combat, nonCombat)
            if nonCombat and nonCombat.passive then
                PBC:Print("Trade: " .. target .. " is on Passive, and a passive bot can't answer a trade. Set your bots Active first.")
                return
            end
            if UnitName("target") ~= target or not CheckInteractDistance("target", 2) then
                PBC:Print("Trade: keep " .. target .. " targeted and within trading range.")
                return
            end
            self:Show(mode, target, label, level)
        end)
        return
    end
    self:Show(mode, target, label, level)
end

function BagWindow:Show(mode, target, label, level)
    self:Create()
    self.mode = mode
    self.bot = target
    self.botLevel = (level and level > 0) and level or nil
    self.trading = false
    self.list = {}
    self.worn = {}
    self.wornNote = nil
    self.enchantSlot = nil
    self.bulkRunning = nil
    self.title:SetText(target .. ": " .. label)
    self.search:SetText("")
    self.tab = PBC.db.bagTab[mode] or "all"
    if (mode ~= "sell" and self.tab == "suggested") or (mode ~= "trade" and self.tab == "worn") then
        self.tab = "all"
    end
    if mode == "trade" then
        self:SetStatus("Opening a trade with " .. target .. "...")
        InitiateTrade("target")
        -- A bot that doesn't answer (for example someone else's bot on
        -- Passive) leaves you "already trading" with nobody until you log
        -- out, so a request still unanswered after a while is cancelled.
        local attempt = {}
        self.attempt = attempt
        PBC:After(TRADE_WAIT, function()
            if self.attempt == attempt and not self.trading and not TradeFrame:IsShown() then
                CancelTrade()
                PBC:Print("Trade: " .. target .. " didn't answer the trade, so it was cancelled. It may be on Passive.")
                if self.mode == "trade" and self.frame:IsShown() then
                    self.frame:Hide()
                end
            end
        end)
    else
        self:SetStatus("Click an item and " .. target .. " sells it to the vendor it's standing next to. Alt-click: keep list.")
    end
    self.frame:Show()
    self.frame:Raise()
    self:Layout()
    self:Load()
end

function BagWindow:SelectTab(id)
    self.tab = id
    PBC.db.bagTab[self.mode] = id
    self:Layout()
end

-------------------------------------------------------------------------------
-- What's shown
-------------------------------------------------------------------------------

local function sortItems(a, b)
    if (a.quality or 1) ~= (b.quality or 1) then
        return (a.quality or 1) > (b.quality or 1)
    end
    local an, bn = a.name or "", b.name or ""
    if an ~= bn then
        return an < bn
    end
    if a.bag ~= b.bag then
        return a.bag < b.bag
    end
    return a.slot < b.slot
end

-- The items for a tab (search applied), sorted.
function BagWindow:Filter(tab)
    local text = string.lower(self.search and self.search:GetText() or "")
    local shown = {}
    if tab == "worn" then
        for _, entry in ipairs(self.worn or {}) do
            if text == "" or (entry.name and string.find(string.lower(entry.name), text, 1, true)) then
                shown[#shown + 1] = entry
            end
        end
        return shown -- already in slot order
    end
    for _, entry in ipairs(self.list or {}) do
        local matches
        if tab == "all" then
            matches = true
        elseif tab == "suggested" then
            matches = isSuggested(entry, self.botLevel)
        else
            matches = (entry.group or "other") == tab
        end
        if matches and text ~= "" then
            matches = entry.name and string.find(string.lower(entry.name), text, 1, true)
        end
        if matches then
            shown[#shown + 1] = entry
        end
    end
    table.sort(shown, sortItems)
    return shown
end

function BagWindow:UpdateTabs()
    local sell = self.mode == "sell"
    local index = 0
    local inner = COLUMNS * (SIZE + GAP) - GAP
    local tabWidth = math.floor((inner - 3 * 4) / 4)
    for _, button in ipairs(self.tabs) do
        if (button.sellOnly and not sell) or (button.tradeOnly and sell) then
            button:Hide()
        else
            local column = index % 4
            local row = math.floor(index / 4)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 16 + column * (tabWidth + 4), -62 - row * 22)
            index = index + 1
            local count = #self:Filter(button.id)
            button:SetText(button.label .. " |cffffffff" .. count .. "|r")
            if button.id == self.tab then
                button:LockHighlight()
            else
                button:UnlockHighlight()
            end
            button:Show()
        end
    end
end

function BagWindow:UpdateBulk()
    local button = self.bulkButton
    if self.mode ~= "sell" then
        button:Hide()
        return
    end
    if self.tab == "suggested" then
        button:SetText("Clean up")
    elseif self.tab == "quest" then
        button:SetText("Destroy shown")
    else
        button:SetText("Sell shown")
    end
    if self.bulkRunning then
        button:Disable()
    else
        button:Enable()
    end
    button:Show()
end

function BagWindow:Layout()
    local frame = self.frame
    if not frame or not frame:IsShown() then
        return
    end
    if self.search:GetText() == "" and not self.search:HasFocus() then
        self.placeholder:Show()
    else
        self.placeholder:Hide()
    end
    self:UpdateTabs()
    self:UpdateBulk()

    for _, button in ipairs(self.items) do
        button:Hide()
    end
    for _, heading in ipairs(self.headings) do
        heading:Hide()
    end

    -- Sections: in All, one per kind of item with a heading; otherwise one.
    local shown = self:Filter(self.tab)
    local sections = {}
    if self.tab == "all" then
        local byGroup = {}
        for _, entry in ipairs(shown) do
            local group = entry.group or "other"
            byGroup[group] = byGroup[group] or {}
            table.insert(byGroup[group], entry)
        end
        for _, group in ipairs(GROUPS) do
            if byGroup[group] then
                sections[#sections + 1] = { name = GROUP_NAMES[group], items = byGroup[group] }
            end
        end
    else
        sections[1] = { items = shown }
    end

    local y = LIST_TOP
    local buttonIndex, headingIndex = 0, 0
    for _, section in ipairs(sections) do
        if section.name then
            headingIndex = headingIndex + 1
            local heading = self.headings[headingIndex]
            if not heading then
                heading = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
                self.headings[headingIndex] = heading
            end
            heading:ClearAllPoints()
            heading:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -y)
            heading:SetText(section.name)
            heading:Show()
            y = y + 16
        end
        for index, entry in ipairs(section.items) do
            buttonIndex = buttonIndex + 1
            local button = self.items[buttonIndex]
            if not button then
                button = itemButton(frame)
                button:SetScript("OnClick", function(b)
                    BagWindow:Use(b)
                end)
                self.items[buttonIndex] = button
            end
            local column = (index - 1) % COLUMNS
            local row = math.floor((index - 1) / COLUMNS)
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", frame, "TOPLEFT", 16 + column * (SIZE + GAP), -y - row * (SIZE + GAP))
            button.hint = self:Hint(entry)
            showItem(button, entry)
        end
        y = y + math.ceil(#section.items / COLUMNS) * (SIZE + GAP) + 4
    end

    if #shown == 0 then
        local loaded = self.list and #self.list > 0
        if self.tab == "worn" then
            self.empty:SetText(self.wornNote or "Nothing here.")
        else
            self.empty:SetText(loaded and "Nothing here." or "")
        end
        self.empty:Show()
        y = y + 20
    else
        self.empty:Hide()
    end
    local height = y + 12

    for _, button in ipairs(self.buyback) do
        button:Hide()
    end
    if self.mode == "sell" then
        self.buybackLabel:ClearAllPoints()
        self.buybackLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -height)
        self.buybackLabel:Show()
        for index, entry in ipairs(self.buybackList or {}) do
            local button = self.buyback[index]
            if button then
                local column = (index - 1) % COLUMNS
                local row = math.floor((index - 1) / COLUMNS)
                button:ClearAllPoints()
                button:SetPoint("TOPLEFT", frame, "TOPLEFT", 16 + column * (SIZE + GAP), -height - 16 - row * (SIZE + GAP))
                button.hint = "Click to buy back for " .. GetCoinTextureString(entry.price or 0)
                showItem(button, entry)
            end
        end
        height = height + 16 + 2 * (SIZE + GAP)
    else
        self.buybackLabel:Hide()
    end
    frame:SetHeight(height + 16)
end

function BagWindow:Hint(entry)
    local lines = {}
    if PBC.db.keep[entry.itemId] then
        lines[#lines + 1] = "On your keep list: never suggested or sold in bulk. Alt-click to take it off."
    else
        lines[#lines + 1] = "Alt-click: add to your keep list."
    end
    if self.mode == "sell" then
        if entry.soulbound then
            lines[#lines + 1] = "Soulbound"
        end
        if entry.name and entry.sellPrice <= 0 and entry.itemId ~= HEARTHSTONE then
            lines[#lines + 1] = "Can't be sold. Click to destroy it."
        end
    elseif entry.worn then
        if entry.done then
            lines[#lines + 1] = "In the bottom trade slot. " .. self.bot .. " puts it back on when the trade closes."
        elseif entry.enchantable then
            lines[#lines + 1] = "Click: " .. self.bot .. " takes it off and puts it in the bottom trade slot, so you can enchant it. It stays with " .. self.bot .. " and goes back on when the trade closes."
        else
            lines[#lines + 1] = "Only weapons and armour can go in the trade for enchanting."
        end
    elseif entry.soulbound and isEnchantable(entry) then
        lines[#lines + 1] = "Soulbound: goes in the bottom trade slot so you can enchant it. It stays with " .. self.bot .. "."
    end
    return table.concat(lines, "\n")
end

-------------------------------------------------------------------------------
-- Bags and buyback
-------------------------------------------------------------------------------

function BagWindow:Load()
    local bot = self.bot
    if not bot then
        return
    end
    Bridge:Bags(bot, function(items, reason)
        if self.bot ~= bot then
            return
        end
        if not items then
            self:SetStatus("Couldn't read " .. bot .. "'s bags: " .. reasonText(reason) .. ".")
            return
        end
        self.list = items
        if #items == 0 then
            self:SetStatus(bot .. "'s bags are empty.")
        end
        self:Describe(bot, 0)
    end)
    if self.mode == "trade" then
        self:LoadWorn()
    end
    if self.mode == "sell" then
        self:LoadBuyback()
    end
end

-- Items the client hasn't seen yet have no name or type, so they are asked
-- for and the window is laid out again once they've arrived (a few tries).
function BagWindow:Describe(bot, tries)
    local missing = false
    for _, entry in ipairs(self.list or {}) do
        if not describe(entry) then
            missing = true
            if tries == 0 then
                requestInfo(entry.itemId)
            end
        end
    end
    self:Layout()
    if missing and tries < 4 then
        PBC:After(0.5, function()
            if self.bot == bot then
                self:Describe(bot, tries + 1)
            end
        end)
    end
end

function BagWindow:LoadBuyback()
    local bot = self.bot
    Bridge:BuybackList(bot, function(entries)
        if self.bot ~= bot or self.mode ~= "sell" then
            return
        end
        self.buybackList = entries or {}
        self:Layout()
    end)
end

-- Once the clicking stops, read the bags and buyback list again.
function BagWindow:ReloadSoon()
    local bot = self.bot
    self.reloadDue = (self.reloadDue or 0) + 1
    local due = self.reloadDue
    PBC:After(1, function()
        if due == self.reloadDue and self.bot == bot and self.frame:IsShown() then
            self:Load()
        end
    end)
end

-------------------------------------------------------------------------------
-- Clicking
-------------------------------------------------------------------------------

function BagWindow:Use(button)
    local entry, bot = button.entry, self.bot
    if not entry or not bot then
        return
    end

    if IsAltKeyDown() then
        PBC.db.keep[entry.itemId] = (not PBC.db.keep[entry.itemId]) or nil
        self:Layout()
        return
    end
    if entry.done or self.bulkRunning then
        return
    end

    local function destroy()
        PBC:Confirm("Destroy " .. link(entry) .. countText(entry) .. " from " .. bot .. "?\n\nIt can't be sold, and this can't be undone.",
            "Destroy",
            function()
                Bridge:DestroyItem(bot, entry, function(ok, reason)
                    if ok then
                        entry.done = true
                        showItem(button, entry)
                        self:ReloadSoon()
                    else
                        PBC:Print(bot .. " " .. reasonText(reason) .. ".")
                    end
                end)
            end)
    end

    local function result(ok, reason)
        if ok then
            entry.done = true
            showItem(button, entry)
            if self.mode == "sell" then
                self:ReloadSoon()
            end
        elseif self.mode == "sell" and UNSELLABLE[reason] then
            destroy()
        else
            PBC:Print(bot .. " " .. reasonText(reason) .. ".")
        end
    end

    if self.mode == "trade" then
        if not self.trading then
            PBC:Print("Trade: the trade window with " .. bot .. " isn't open yet.")
            return
        end
        if entry.worn then
            self:LendWorn(button, entry)
            return
        end
        local forEnchanting = entry.soulbound and isEnchantable(entry)
        if forEnchanting and self.enchantSlot then
            PBC:Print("Trade: the bottom slot for enchanting already holds " .. self.enchantSlot .. ". Finish or cancel this trade first.")
            return
        end
        Bridge:TradeItem(bot, entry, function(ok, reason, tradeSlot)
            if ok and tradeSlot == ENCHANT_SLOT then
                -- Not handed over: the bot keeps it, so it isn't greyed out.
                self.enchantSlot = link(entry)
                PBC:Print("Trade: " .. link(entry) .. " is in the bottom slot, so you can enchant it. It stays with " .. bot .. ".")
                return
            end
            result(ok, reason)
        end)
        return
    end

    -- Items without a price can only be destroyed.
    if entry.name and entry.sellPrice <= 0 and entry.itemId ~= HEARTHSTONE then
        destroy()
        return
    end

    -- Selling: ask first for anything rare or better, or soulbound gear.
    if (entry.quality or 1) >= 3 or (entry.soulbound and IsEquippableItem(entry.itemId)) then
        PBC:Confirm("Sell " .. link(entry) .. countText(entry) .. " from " .. bot .. "?\n\nYou can buy it back from the list underneath until the bot logs out.",
            "Sell",
            function()
                Bridge:SellItem(bot, entry, result)
            end)
        return
    end
    Bridge:SellItem(bot, entry, result)
end

function BagWindow:BuyBack(entry)
    local bot = self.bot
    if not entry or not bot then
        return
    end
    Bridge:BuyBack(bot, entry, function(ok, reason)
        if not ok then
            PBC:Print(bot .. " " .. reasonText(reason) .. ".")
            return
        end
        if self.bot == bot then
            self:Load()
        end
    end)
end

-------------------------------------------------------------------------------
-- Worn gear (Trade window)
-------------------------------------------------------------------------------

local function unitFor(name)
    if UnitInRaid("player") then
        for i = 1, GetNumRaidMembers() do
            if UnitName("raid" .. i) == name then
                return "raid" .. i
            end
        end
    else
        for i = 1, GetNumPartyMembers() do
            if UnitName("party" .. i) == name then
                return "party" .. i
            end
        end
    end
end

-- What the bot wears, read by inspecting it (the bridge has no full list).
function BagWindow:LoadWorn()
    local bot = self.bot
    local unit = bot and unitFor(bot)
    if not unit or not CanInspect(unit) then
        self.worn = {}
        self.wornNote = "Can't see what " .. tostring(bot) .. " is wearing. Stand closer and Refresh."
        return
    end
    NotifyInspect(unit)
    local function read()
        if self.bot ~= bot or UnitName(unit) ~= bot then
            return
        end
        local worn = {}
        for _, invSlot in ipairs(WORN_SLOTS) do
            local itemLink = GetInventoryItemLink(unit, invSlot)
            local itemId = itemLink and tonumber(string.match(itemLink, "item:(%d+)"))
            if itemId then
                local entry = { worn = true, invSlot = invSlot, itemId = itemId, count = 1, link = itemLink }
                local name, _, quality = GetItemInfo(itemLink)
                entry.name, entry.quality = name, quality
                entry.enchantable = isEnchantable(entry)
                entry.done = self.lent and self.lent.bot == bot and self.lent.itemId == itemId
                    and self.lent.invSlot == invSlot or nil
                worn[#worn + 1] = entry
            end
        end
        self.worn = worn
        self.wornNote = (#worn == 0) and ("Can't see what " .. bot .. " is wearing. Stand closer and Refresh.") or nil
        self:Layout()
    end
    -- The inspect answer usually arrives within a moment.
    PBC:After(0.6, read)
    PBC:After(1.5, read)
end

-- Finds an item in the bot's bags: by its own number when the bridge gives
-- one, else the first stack of that item that wasn't there before.
local function findInBags(items, itemId, guid, before)
    for _, item in ipairs(items or {}) do
        if item.itemId == itemId then
            if guid and item.guid == guid then
                return item
            end
            if not guid and not (before and before[item.bag .. ":" .. item.slot]) then
                return item
            end
        end
    end
end

-- Click on worn gear: off, into the bottom trade slot; back on when the
-- trade window closes (PutBackOn).
function BagWindow:LendWorn(button, entry)
    local bot = self.bot
    if entry.done then
        return
    end
    if not entry.enchantable then
        PBC:Print("Trade: only weapons and armour can go in the trade for enchanting.")
        return
    end
    if self.enchantSlot or self.lent then
        PBC:Print("Trade: the bottom slot for enchanting already holds " .. (self.enchantSlot or link(self.lent)) .. ". Finish or cancel this trade first.")
        return
    end

    -- Where things are now, to spot the item once it lands in the bags.
    local before = {}
    for _, item in ipairs(self.list or {}) do
        before[item.bag .. ":" .. item.slot] = true
    end
    self.lent = { bot = bot, invSlot = entry.invSlot, itemId = entry.itemId, link = entry.link }
    entry.done = true
    showItem(button, entry)

    Bridge:Unequip(bot, entry.invSlot - 1, entry.itemId, function(ok, reason)
        if not ok then
            self.lent = nil
            entry.done = nil
            self:Layout()
            PBC:Print("Trade: " .. bot .. " couldn't take off " .. link(entry) .. ": "
                .. (reason == "NO_STORAGE" and "its bags are full" or reasonText(reason)) .. ".")
            return
        end
        Bridge:Bags(bot, function(items)
            local item = items and findInBags(items, entry.itemId, nil, before)
            if not item then
                PBC:Print("Trade: couldn't find " .. link(entry) .. " in " .. bot .. "'s bags. It will be put back on when the trade closes.")
                return
            end
            self.lent.guid = item.guid
            self.list = items
            Bridge:TradeItem(bot, item, function(traded, why, tradeSlot)
                if traded and tradeSlot == ENCHANT_SLOT then
                    self.enchantSlot = link(entry)
                    PBC:Print("Trade: " .. link(entry) .. " is in the bottom slot, so you can enchant it. " .. bot .. " puts it back on when the trade closes.")
                else
                    PBC:Print("Trade: " .. bot .. " couldn't put " .. link(entry) .. " in the trade: " .. reasonText(why) .. ". Putting it back on.")
                    self:PutBackOn()
                end
            end)
        end)
    end)
end

-- Puts lent gear back on. Runs when the trade window closes, accepted or
-- not, and also if the item couldn't go in the trade.
function BagWindow:PutBackOn()
    local lent = self.lent
    if not lent then
        return
    end
    self.lent = nil
    Bridge:Bags(lent.bot, function(items)
        local item = items and findInBags(items, lent.itemId, lent.guid)
        if not item and not lent.guid then
            item = items and findInBags(items, lent.itemId, nil, nil)
        end
        if not item then
            PBC:Print("Trade: couldn't find " .. (lent.link or "the item") .. " in " .. lent.bot .. "'s bags to put it back on.")
            return
        end
        Bridge:Equip(lent.bot, item, function(ok, reason)
            if not ok then
                PBC:Print("Trade: " .. lent.bot .. " couldn't put " .. (lent.link or "the item") .. " back on: "
                    .. reasonText(reason) .. ". Maintenance or Autogear will sort it out.")
            end
        end)
    end)
end

-------------------------------------------------------------------------------
-- Selling or destroying what's shown
-------------------------------------------------------------------------------

-- A list of names for a confirmation: the first few, then how many more.
local function listText(entries)
    local lines = {}
    for index, entry in ipairs(entries) do
        if index > 8 then
            lines[#lines + 1] = "and " .. (#entries - 8) .. " more"
            break
        end
        lines[#lines + 1] = link(entry) .. countText(entry)
    end
    return table.concat(lines, "\n")
end

function BagWindow:Bulk()
    local bot = self.bot
    if not bot or self.mode ~= "sell" or self.bulkRunning then
        return
    end
    local destroy = self.tab == "quest"
    local picked, skipped, total = {}, 0, 0
    for _, entry in ipairs(self:Filter(self.tab)) do
        if not entry.done then
            if not entry.name or isProtected(entry) then
                skipped = skipped + 1
            elseif destroy then
                if entry.group == "quest" then
                    picked[#picked + 1] = entry
                end
            elseif entry.sellPrice > 0 and entry.group ~= "quest" then
                picked[#picked + 1] = entry
                total = total + entry.sellPrice * (entry.count or 1)
            else
                skipped = skipped + 1
            end
        end
    end
    if #picked == 0 then
        PBC:Print(bot .. ": nothing here to " .. (destroy and "destroy" or "sell") .. (skipped > 0 and " (protected items are skipped)." or "."))
        return
    end

    local text
    if destroy then
        text = "Destroy " .. #picked .. " quest item" .. (#picked > 1 and "s" or "") .. " from " .. bot .. "?\n\n" .. listText(picked)
            .. "\n\nThis can't be undone."
    else
        text = "Sell " .. #picked .. " item" .. (#picked > 1 and "s" or "") .. " from " .. bot .. " for "
            .. GetCoinTextureString(total) .. "?\n\n" .. listText(picked)
            .. "\n\nYou can buy back the last 12 from the list underneath."
    end
    if skipped > 0 then
        text = text .. "\n\n" .. skipped .. " protected item" .. (skipped > 1 and "s are" or " is") .. " skipped."
    end
    PBC:Confirm(text, destroy and "Destroy" or "Sell", function()
        self:RunBulk(bot, picked, destroy)
    end)
end

-- One at a time, paced within the bridge's limit, then one line in chat.
function BagWindow:RunBulk(bot, picked, destroy)
    local run = {}
    self.bulkRunning = run
    self:UpdateBulk()
    local done, failed, firstReason, answered = 0, 0, nil, 0

    local function finish()
        if self.bulkRunning == run then
            self.bulkRunning = nil
        end
        local verb = destroy and "destroyed" or "sold"
        local line = bot .. " " .. verb .. " " .. done .. " item" .. (done == 1 and "" or "s")
        if failed > 0 then
            line = line .. "; " .. failed .. " failed (" .. reasonText(firstReason) .. ")"
        end
        PBC:Print(line .. ".")
        if self.bot == bot and self.frame:IsShown() then
            self:Load()
        end
    end

    for index, entry in ipairs(picked) do
        PBC:After((index - 1) * BULK_GAP, function()
            if self.bulkRunning ~= run or self.bot ~= bot then
                return
            end
            local send = destroy and Bridge.DestroyItem or Bridge.SellItem
            send(Bridge, bot, entry, function(ok, reason)
                answered = answered + 1
                if ok then
                    done = done + 1
                    entry.done = true
                else
                    failed = failed + 1
                    firstReason = firstReason or reason
                end
                if answered == #picked then
                    finish()
                end
            end)
        end)
    end
end
