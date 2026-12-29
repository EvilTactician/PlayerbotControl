-- Playerbot Control: altbots at the guild house.
--
-- mod-guildhouse (EvilTactician's fork, 1.0.13 and later) has fixed spots in
-- the guild house for altbots. ".gh spots" lists them and ".gh park" sends
-- bots there; the server does the rest. The spots come from the server, so
-- they can be moved, renamed or added to without changing the addon.
--
-- PBC.chardb.guildHouse:
--   guild     the guild the spots were read for
--   spots     { { id = 1, name = "Forge" }, ... } or nil if not available
--   assigned  [lower-case bot name] = spot id. Kept for names taken off the
--             Altbots list, so a name that comes back has its spot again.

local PBC = PlayerbotControl

local GuildHouse = {}
PBC.GuildHouse = GuildHouse

local LIST = ".gh spots"
local PARK = ".gh park"
local CHECK_MAX = 30     -- seconds to wait for an answer; a server can be slow after a login
local MAX_LENGTH = 240   -- a chat message holds 255

local function data()
    local saved = PBC.chardb.guildHouse
    if type(saved) ~= "table" then
        saved = {}
        PBC.chardb.guildHouse = saved
    end
    if type(saved.assigned) ~= "table" then
        saved.assigned = {}
    end
    return saved
end

-------------------------------------------------------------------------------
-- Reading the spots
-------------------------------------------------------------------------------

local checking = nil     -- { started = time, spots = {} } while a check runs
local answered = false   -- the server answered the last check

local finish

-- What a server without the command answers: "Command 'gh ...' does not exist",
-- or the usage of .gh when its guild house module can't park altbots.
local function isUnknown(msg)
    return msg == LIST
        or (string.find(msg, "does not exist", 1, true) and string.find(msg, "'gh", 1, true))
        or string.find(msg, "### USAGE: .gh", 1, true) == 1
end

-- The lines that follow that usage.
local function isCommandHelp(msg)
    return string.find(msg, "|- ", 1, true) == 1 or string.find(msg, "Possible subcommands", 1, true) == 1
end

local function checkFilter(self, event, msg)
    if not checking or type(msg) ~= "string" then
        return false
    end
    local id, name = string.match(msg, "^Guild house spot (%d+): (.+)$")
    if id then
        -- Every chat window shows the line, and each runs this filter.
        id = tonumber(id)
        if not checking.seen[id] then
            checking.seen[id] = true
            table.insert(checking.spots, { id = id, name = name })
        end
        return true
    end
    if string.find(msg, "^Guild house spots: %d+$") then
        finish(#checking.spots > 0 and checking.spots or nil)
        return true
    end
    if string.find(msg, "does not own a Guild House", 1, true) or isUnknown(msg) then
        finish(nil)
        return true
    end
    return (event == "CHAT_MSG_SYSTEM" and isCommandHelp(msg)) and true or false
end

local function setFilter(on)
    local change = on and ChatFrame_AddMessageEventFilter or ChatFrame_RemoveMessageEventFilter
    change("CHAT_MSG_SYSTEM", checkFilter)
    change("CHAT_MSG_WHISPER", checkFilter)
    change("CHAT_MSG_WHISPER_INFORM", checkFilter)
end

-- The answer is in. The filter stays a moment longer for the other chat
-- windows and any lines still to come.
finish = function(spots)
    if checking.done then
        return
    end
    checking.done = true
    answered = true
    local saved = data()
    saved.guild = GetGuildInfo("player")
    saved.spots = spots
    PBC:After(1, function()
        checking = nil
        setFilter(false)
        PBC:Refresh()
    end)
end

function GuildHouse:Check()
    if checking or not IsInGuild() then
        return
    end
    checking = { started = GetTime(), spots = {}, seen = {} }
    answered = false
    local this = checking
    setFilter(true)
    PBC:Command(LIST)
    local function wait()
        if checking ~= this or this.done then
            return
        end
        if GetTime() - this.started < CHECK_MAX then
            PBC:After(1, wait)
            return
        end
        -- No answer: keep what was known; opening the options page tries again.
        checking = nil
        setFilter(false)
        PBC:Refresh()
    end
    PBC:After(1, wait)
end

-- After logging in: only when no spots are known for this guild, so a normal
-- login sends nothing. The options page reads them again each time it opens.
function GuildHouse:CheckUnknown()
    if not PBC.db.hidden.park and not self:Spots() then
        self:Check()
    end
end

function GuildHouse:IsChecking()
    return checking ~= nil
end

function GuildHouse:HasAnswered()
    return answered
end

-- The list of spots, or nil when there is no guild house to send bots to.
function GuildHouse:Spots()
    local saved = data()
    if not saved.spots or not IsInGuild() then
        return nil
    end
    -- The guild's name isn't known for the first moments after logging in.
    local guild = GetGuildInfo("player")
    if guild and saved.guild and guild ~= saved.guild then
        return nil
    end
    return saved.spots
end

-------------------------------------------------------------------------------
-- Which bot goes where
-------------------------------------------------------------------------------

function GuildHouse:SpotById(id)
    for _, spot in ipairs(self:Spots() or {}) do
        if spot.id == id then
            return spot
        end
    end
end

-- The listed altbot that has a spot, or nil.
function GuildHouse:HolderOf(id)
    local assigned = data().assigned
    for _, name in ipairs(PBC.chardb.altbots) do
        if assigned[string.lower(name)] == id then
            return name
        end
    end
end

-- A bot's spot, or nil for None.
function GuildHouse:SpotOf(name)
    local id = data().assigned[string.lower(name)]
    return id and self:SpotById(id)
end

-- id = nil for None.
function GuildHouse:Assign(name, id)
    local assigned = data().assigned
    if id then
        local holder = self:HolderOf(id)
        if holder and string.lower(holder) ~= string.lower(name) then
            return
        end
        -- Anyone else who still has it is no longer on the Altbots list.
        for other, spot in pairs(assigned) do
            if spot == id then
                assigned[other] = nil
            end
        end
    end
    assigned[string.lower(name)] = id
end

-------------------------------------------------------------------------------
-- Sending them (Shift-click on Park altbots)
-------------------------------------------------------------------------------

-- If the server no longer knows the command, the spots are forgotten.
local function watchRefusal()
    local refused = false
    local function watch(self, event, msg)
        if type(msg) ~= "string" then
            return false
        end
        local whisper = event ~= "CHAT_MSG_SYSTEM"
        if whisper and string.find(msg, PARK, 1, true) ~= 1 then
            return false
        end
        if not whisper and not isUnknown(msg) then
            return isCommandHelp(msg) and refused or false
        end
        if not refused then
            refused = true
            data().spots = nil
            PBC:After(0, function()
                PBC:Print("Park altbots: the server doesn't have the guild house command any more.")
                PBC:Refresh()
            end)
        end
        return true
    end
    local function change(fn)
        fn("CHAT_MSG_SYSTEM", watch)
        fn("CHAT_MSG_WHISPER", watch)
        fn("CHAT_MSG_WHISPER_INFORM", watch)
    end
    change(ChatFrame_AddMessageEventFilter)
    PBC:After(4, function()
        change(ChatFrame_RemoveMessageEventFilter)
    end)
end

-- The server takes them out of the group, logs in the ones that are offline
-- and says in chat how it went.
function GuildHouse:Park()
    local names, messages, text = {}, {}, PARK
    for _, name in ipairs(PBC.chardb.altbots) do
        local spot = self:SpotOf(name)
        if spot then
            names[#names + 1] = name
            local part = " " .. name .. "=" .. spot.id
            -- A second command adds to the first on the server.
            if string.len(text) + string.len(part) > MAX_LENGTH then
                messages[#messages + 1] = text
                text = PARK
            end
            text = text .. part
        end
    end
    if #names == 0 then
        PBC:Print("Park altbots: none of your altbots have a spot in the guild house. Give them one under Interface > AddOns > Playerbot Control > Guild house.")
        return false
    end
    messages[#messages + 1] = text
    watchRefusal()
    for _, message in ipairs(messages) do
        PBC:Command(message)
    end
    if PBC.db.confirm then
        PBC:Print("Park altbots: sending " .. table.concat(names, ", ") .. " to the guild house.")
    end
    return true
end

function GuildHouse:StatusText()
    local spots = self:Spots()
    return spots and (#spots .. " guild house spots") or "no guild house spots"
end
