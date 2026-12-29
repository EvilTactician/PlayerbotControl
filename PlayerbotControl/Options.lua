-- Playerbot Control: the panel under Interface > AddOns.

local PBC = PlayerbotControl
local Bridge = PBC.Bridge

local Options = {}
PBC.Options = Options

local checks = {}   -- { button = CheckButton, get = function }
local count = 0

local function newName(kind)
    count = count + 1
    return "PlayerbotControlOptions" .. kind .. count
end

local function addCheck(parent, label, tip, get, set)
    local name = newName("Check")
    local check = CreateFrame("CheckButton", name, parent, "InterfaceOptionsCheckButtonTemplate")
    _G[name .. "Text"]:SetText(label)
    check.tooltipText = tip
    check:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
        PBC:Refresh()
    end)
    checks[#checks + 1] = { button = check, get = get }
    return check
end

local function addHeading(parent, text)
    local heading = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    heading:SetText(text)
    return heading
end

-- The stock Interface window gives a page 413x428, and some addons enlarge it.
-- Sizes a page's contents for the stock width, then for the width it really gets.
local PAGE_WIDTH, MARGIN = 413, 16

local function fitWidth(page, apply)
    apply(PAGE_WIDTH - 2 * MARGIN)
    page:SetScript("OnSizeChanged", function(_, width)
        if width and width > 2 * MARGIN then
            apply(width - 2 * MARGIN)
        end
    end)
end

function Options:Create()
    if self.panel then
        return
    end

    local panel = CreateFrame("Frame", "PlayerbotControlOptionsPanel", UIParent)
    panel.name = PBC.title
    panel:Hide()
    self.panel = panel

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    title:SetText(PBC.title .. " " .. PBC.version)

    local status = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    status:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    status:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
    status:SetJustifyH("LEFT")
    self.status = status

    -- The bar ----------------------------------------------------------------

    local barHeading = addHeading(panel, "The bar")
    barHeading:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -16)

    local sliderName = newName("Slider")
    local slider = CreateFrame("Slider", sliderName, panel, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", barHeading, "BOTTOMLEFT", 4, -24)
    slider:SetWidth(200)
    slider:SetMinMaxValues(0.5, 2)
    slider:SetValueStep(0.05)
    _G[sliderName .. "Low"]:SetText("50%")
    _G[sliderName .. "High"]:SetText("200%")
    local function showSize(value)
        _G[sliderName .. "Text"]:SetText("Size: " .. math.floor(value * 100 + 0.5) .. "%")
    end
    slider.showSize = showSize
    slider:SetScript("OnValueChanged", function(self, value)
        value = math.floor(value * 20 + 0.5) / 20
        showSize(value)
        if PBC.db.scale ~= value then
            PBC.db.scale = value
            PBC.Bar:ApplyPosition()
        end
    end)
    self.slider = slider

    local shown = addCheck(panel, "Show the bar",
        "The minimap button and /pbc toggle switch this too.",
        function() return PBC.db.shown end,
        function(value) PBC.db.shown = value end)
    shown:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", -4, -22)

    local lock = addCheck(panel, "Lock the bar in place",
        "Hides the grip on the left of the bar so it can't be dragged.",
        function() return PBC.db.locked end,
        function(value) PBC.db.locked = value end)
    lock:SetPoint("TOPLEFT", shown, "BOTTOMLEFT", 0, -4)

    local down = addCheck(panel, "Open groups downwards",
        "A group's buttons appear below the bar instead of above it.",
        function() return PBC.db.growDown end,
        function(value) PBC.db.growDown = value end)
    down:SetPoint("TOPLEFT", lock, "BOTTOMLEFT", 0, -4)

    local minimap = addCheck(panel, "Show the minimap button",
        "Left-click it to show or hide the bar, right-click it for these options. Drag it to move it around the minimap.",
        function() return PBC.db.minimap.show end,
        function(value) PBC.db.minimap.show = value end)
    minimap:SetPoint("TOPLEFT", down, "BOTTOMLEFT", 0, -4)

    local reset = CreateFrame("Button", newName("Button"), panel, "UIPanelButtonTemplate")
    reset:SetWidth(140)
    reset:SetHeight(22)
    reset:SetText("Reset position")
    reset:SetPoint("LEFT", slider, "RIGHT", 40, 0)
    reset:SetScript("OnClick", function()
        PBC.db.pos = nil
        PBC.Bar:ApplyPosition()
    end)

    -- Behaviour --------------------------------------------------------------

    local behaviourHeading = addHeading(panel, "Behaviour")
    behaviourHeading:SetPoint("TOPLEFT", minimap, "BOTTOMLEFT", 0, -16)

    local skull = addCheck(panel, "Attack also marks the target with Skull",
        "Bots focus the Skull marker by default, so this keeps them on your target.",
        function() return PBC.db.skull end,
        function(value) PBC.db.skull = value end)
    skull:SetPoint("TOPLEFT", behaviourHeading, "BOTTOMLEFT", 0, -6)

    local confirm = addCheck(panel, "Confirm orders in chat",
        "Prints a line when an order succeeds. Failures are always printed.",
        function() return PBC.db.confirm end,
        function(value) PBC.db.confirm = value end)
    confirm:SetPoint("TOPLEFT", skull, "BOTTOMLEFT", 0, -4)

    local tradeGoods = addCheck(panel, "Suggest selling trade goods",
        "The Suggested tab of a bot's Sell window includes its trade goods. Off: trade them to yourself from the Trade window instead.",
        function() return PBC.db.suggestTradeGoods end,
        function(value) PBC.db.suggestTradeGoods = value end)
    tradeGoods:SetPoint("TOPLEFT", confirm, "BOTTOMLEFT", 0, -4)

    local more = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    more:SetPoint("TOPLEFT", tradeGoods, "BOTTOMLEFT", 0, -16)
    fitWidth(panel, function(width)
        more:SetWidth(width)
    end)
    more:SetJustifyH("LEFT")
    more:SetText("Switching buttons on and off, and your altbot names, are on the Buttons and Altbots pages under this one. Altbots get their spots in the guild house on the Guild house page.")

    panel:SetScript("OnShow", function()
        Options:Refresh()
    end)

    InterfaceOptions_AddCategory(panel)

    self:CreateButtonsPanel()
    self:CreateAltbotsPanel()
    self:CreateGuildHousePanel()
end

-- A page listed under the main one in Interface > AddOns.
local function subPanel(name, heading, intro)
    local sub = CreateFrame("Frame", nil, UIParent)
    sub.name = name
    sub.parent = PBC.title
    sub:Hide()

    local title = sub:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", sub, "TOPLEFT", 16, -16)
    title:SetText(heading)

    local text = sub:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("TOP")
    text:SetText(intro)
    text:SetWidth(PAGE_WIDTH - 2 * MARGIN)
    sub.intro = text

    sub:SetScript("OnShow", function()
        Options:Refresh()
    end)
    return sub
end

-------------------------------------------------------------------------------
-- Buttons: switch each button on or off
-------------------------------------------------------------------------------

function Options:CreateButtonsPanel()
    local sub = subPanel("Buttons", PBC.title .. ": Buttons",
        "Untick a button to take it off the bar. A group with no buttons left disappears.")
    self.buttonsPanel = sub

    fitWidth(sub, function(width)
        sub.intro:SetWidth(width)
    end)

    -- Two columns of groups; Upkeep starts the second one.
    local COLUMN, SECOND = 190, "upkeep"
    local previous, x, y = sub.intro, 0, -14
    for _, group in ipairs(PBC.groups) do
        if group.id == SECOND then
            previous, x, y = sub.intro, COLUMN, -14
        end

        local groupLabel = addHeading(sub, group.name)
        groupLabel:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", x, y)
        previous, x, y = groupLabel, 0, 0

        for _, action in ipairs(PBC.actions) do
            if action.group == group.id then
                local id, setting = action.id, action.setting
                local check
                if setting then
                    check = addCheck(sub, action.optionLabel or action.name, action.optionTip,
                        function() return PBC.db[setting] end,
                        function(value) PBC.db[setting] = value end)
                else
                    check = addCheck(sub, action.name, nil,
                        function() return not PBC.db.hidden[id] end,
                        function(value) PBC.db.hidden[id] = (not value) or nil end)
                end
                check:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, y)
                previous, y = check, 2
            end
        end
        y = -12
    end

    InterfaceOptions_AddCategory(sub)
end

-------------------------------------------------------------------------------
-- Altbots: the two name lists
-------------------------------------------------------------------------------

-- Names typed one per line (commas and spaces work too), without repeats.
local function parseNames(text)
    local names, seen = {}, {}
    for name in string.gmatch(text or "", "[^%s,;]+") do
        local key = string.lower(name)
        if not seen[key] then
            seen[key] = true
            names[#names + 1] = name
        end
    end
    return names
end

local nameBoxes = {}

-- A heading, a short note under it, and the box, with the heading below anchor.
-- The caller sizes the box; the note and the typing area follow its width.
local function addNameBox(parent, anchor, y, label, tip, listKey)
    local heading = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    heading:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y)
    heading:SetText(label)

    local note = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    note:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -4)
    note:SetJustifyH("LEFT")
    note:SetJustifyV("TOP")
    note:SetText(tip)

    local box = CreateFrame("Frame", nil, parent)
    box:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -4)
    box:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    box:SetBackdropColor(0, 0, 0, 0.6)

    local scrollName = newName("Scroll")
    local scroll = CreateFrame("ScrollFrame", scrollName, box, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -28, 8)

    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetHeight(100)
    scroll:SetScrollChild(edit)

    local function save()
        PBC.chardb[listKey] = parseNames(edit:GetText())
    end
    edit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    edit:SetScript("OnTextChanged", function(self)
        if not self.filling then
            save()
        end
        ScrollingEdit_OnTextChanged(self, scroll)
    end)
    edit:SetScript("OnCursorChanged", ScrollingEdit_OnCursorChanged)
    edit:SetScript("OnUpdate", function(self, elapsed)
        ScrollingEdit_OnUpdate(self, elapsed, scroll)
    end)
    -- Tidies the list (one name per line) once you click away.
    edit:SetScript("OnEditFocusLost", function(self)
        save()
        Options:FillNames()
    end)

    -- Clicking anywhere in the box starts typing.
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function()
        edit:SetFocus()
    end)

    nameBoxes[#nameBoxes + 1] = { edit = edit, key = listKey }
    box.heading = heading
    function box:Resize(width)
        note:SetWidth(width)
        self:SetWidth(width)
        edit:SetWidth(width - 40)
    end
    box:Resize(180)
    return box
end

function Options:CreateAltbotsPanel()
    local sub = subPanel("Altbots", PBC.title .. ": Altbots",
        "Altbots are characters you have manually created either on your account or another, linked account. The server can't tell them apart from random bots, so list them here to use this addon to its full extent.\n\n"
            .. "Type one name per line. Commas or spaces between names work too, and capitals don't matter. "
            .. "Changes are saved as you type. A name can be on more than one list. These lists belong to the character you're playing.")
    self.altbotsPanel = sub

    -- Altbots down the left, the two quick groups (four names at most) on the right.
    local GAP, MAX_WIDTH = 20, 260
    local altbots = addNameBox(sub, sub.intro, -12, "Altbots",
        "Park altbots and Logout altbots act on these names when they're in your group.",
        "altbots")
    local quick1 = addNameBox(sub, sub.intro, -12, "Quick group 1",
        "Left-click Quick group to log these in and invite them.",
        "quickgroup")
    quick1:SetHeight(74)
    local quick2 = addNameBox(sub, quick1, -12, "Quick group 2",
        "Right-click Quick group to log these in and invite them.",
        "quickgroup2")
    quick2:SetHeight(74)

    fitWidth(sub, function(width)
        sub.intro:SetWidth(width)
        local column = math.min(MAX_WIDTH, math.floor((width - GAP) / 2))
        altbots:Resize(column)
        quick1:Resize(column)
        quick2:Resize(column)
        quick1.heading:SetPoint("TOPLEFT", sub.intro, "BOTTOMLEFT", column + GAP, -12)
        altbots:SetPoint("BOTTOMLEFT", quick2, "BOTTOMLEFT", -(column + GAP), 0)
    end)

    InterfaceOptions_AddCategory(sub)
end

-- Writes the saved lists into the boxes, except one you're typing in.
function Options:FillNames()
    for _, entry in ipairs(nameBoxes) do
        local edit = entry.edit
        if not edit:HasFocus() then
            edit.filling = true
            edit:SetText(table.concat(PBC.chardb[entry.key] or {}, "\n"))
            edit.filling = nil
        end
    end
end

-------------------------------------------------------------------------------
-- Guild house: a spot for each altbot
-------------------------------------------------------------------------------

local ROW_HEIGHT = 28
local spotRows = {}

-- The menu of one altbot: None, then every spot. A spot another altbot has is
-- greyed out, with that altbot's name.
local function fillSpotMenu(menu)
    local name = menu.botName
    if not name then
        return
    end
    local current = PBC.GuildHouse:SpotOf(name)

    local function choose(id)
        PBC.GuildHouse:Assign(name, id)
        Options:FillSpots()
    end

    local info = UIDropDownMenu_CreateInfo()
    info.text = "None"
    info.checked = not current
    info.func = function() choose(nil) end
    UIDropDownMenu_AddButton(info)

    for _, spot in ipairs(PBC.GuildHouse:Spots() or {}) do
        local id = spot.id
        local mine = current and current.id == id
        local holder = not mine and PBC.GuildHouse:HolderOf(id)
        info = UIDropDownMenu_CreateInfo()
        info.text = holder and (spot.name .. " (" .. holder .. ")") or spot.name
        info.checked = mine
        info.disabled = holder and 1 or nil
        info.func = function() choose(id) end
        UIDropDownMenu_AddButton(info)
    end
end

local function spotRow(parent, index)
    local row = spotRows[index]
    if row then
        return row
    end
    row = CreateFrame("Frame", nil, parent)
    row:SetWidth(340)
    row:SetHeight(ROW_HEIGHT)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)

    local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", row, "LEFT", 4, 0)
    label:SetWidth(120)
    label:SetJustifyH("LEFT")
    row.label = label

    local menu = CreateFrame("Frame", newName("Menu"), row, "UIDropDownMenuTemplate")
    menu:SetPoint("LEFT", row, "LEFT", 116, -2)
    UIDropDownMenu_SetWidth(menu, 140)
    row.menu = menu

    spotRows[index] = row
    return row
end

function Options:CreateGuildHousePanel()
    local sub = subPanel("Guild house", PBC.title .. ": Guild house",
        "Shift-click Park altbots to send your altbots to these spots in your guild house. Altbots set to None are left as they are. "
            .. "The names come from the Altbots page. These spots belong to the character you're playing.")
    self.guildHousePanel = sub

    -- Shown instead of the list when there is nothing to choose.
    local note = sub:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    note:SetPoint("TOPLEFT", sub.intro, "BOTTOMLEFT", 0, -16)
    note:SetJustifyH("LEFT")
    sub.note = note

    local scrollName = newName("Scroll")
    local scroll = CreateFrame("ScrollFrame", scrollName, sub, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", sub.intro, "BOTTOMLEFT", 0, -12)
    scroll:SetPoint("BOTTOMRIGHT", sub, "BOTTOMRIGHT", -36, 16)
    local list = CreateFrame("Frame", nil, scroll)
    list:SetWidth(340)
    list:SetHeight(ROW_HEIGHT)
    scroll:SetScrollChild(list)
    sub.scroll, sub.list = scroll, list

    -- The scroll bar only shows when the list is too long for the page.
    local bar = _G[scrollName .. "ScrollBar"]
    function sub:ShowBar()
        if list:GetHeight() > scroll:GetHeight() + 1 then
            bar:Show()
        else
            scroll:SetVerticalScroll(0)
            bar:Hide()
        end
    end
    scroll:HookScript("OnSizeChanged", function()
        sub:ShowBar()
    end)

    fitWidth(sub, function(width)
        sub.intro:SetWidth(width)
        note:SetWidth(width)
    end)

    -- Read the spots again each time, in case they changed on the server.
    sub:SetScript("OnShow", function()
        PBC.GuildHouse:Check()
        Options:Refresh()
    end)

    InterfaceOptions_AddCategory(sub)
end

function Options:FillSpots()
    local sub = self.guildHousePanel
    if not sub or not sub:IsShown() then
        return
    end

    local names = PBC.chardb.altbots
    local text
    if not IsInGuild() then
        text = "You're not in a guild."
    elseif not PBC.GuildHouse:Spots() then
        if PBC.GuildHouse:IsChecking() then
            text = "Asking the server for the spots..."
        elseif PBC.GuildHouse:HasAnswered() then
            text = "Not available: your guild has no guild house, or the server's guild house module can't park altbots."
        else
            text = "The server didn't answer. Open this page again to retry."
        end
    elseif #names == 0 then
        text = "Your Altbots list is empty. Add names on the Altbots page first."
    end

    if text then
        sub.note:SetText(text)
        sub.note:Show()
        sub.scroll:Hide()
        return
    end
    sub.note:Hide()
    sub.scroll:Show()

    for index, name in ipairs(names) do
        local row = spotRow(sub.list, index)
        row.label:SetText(name)
        if row.menu.botName ~= name then
            row.menu.botName = name
            UIDropDownMenu_Initialize(row.menu, fillSpotMenu)
        end
        local spot = PBC.GuildHouse:SpotOf(name)
        UIDropDownMenu_SetText(row.menu, spot and spot.name or "None")
        row:Show()
    end
    for index = #names + 1, #spotRows do
        spotRows[index]:Hide()
    end
    sub.list:SetHeight(#names * ROW_HEIGHT)
    sub:ShowBar()
end

function Options:Refresh()
    local shown = (self.panel and self.panel:IsShown())
        or (self.buttonsPanel and self.buttonsPanel:IsShown())
        or (self.altbotsPanel and self.altbotsPanel:IsShown())
        or (self.guildHousePanel and self.guildHousePanel:IsShown())
    if not shown then
        return
    end
    self.status:SetText(Bridge:StatusText())
    self.slider:SetValue(PBC.db.scale or 1)
    self.slider.showSize(PBC.db.scale or 1)
    for _, check in ipairs(checks) do
        check.button:SetChecked(check.get() and true or false)
    end
    self:FillNames()
    self:FillSpots()
end

function Options:Open()
    if not self.panel then
        return
    end
    -- Called twice on purpose: the first call on a fresh login only opens
    -- the window without selecting the panel.
    InterfaceOptionsFrame_OpenToCategory(self.panel)
    InterfaceOptionsFrame_OpenToCategory(self.panel)
end
