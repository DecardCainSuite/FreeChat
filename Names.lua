-- Free Chat - names: a cache of the players you know (guild, friends, group, people you target or hover, people who
-- talk), used to
--   * colour their names by class inside messages ("ask Megas Magisos" -> the name in mage blue) - pure filter;
--   * show a card when you hover a player's name in chat: class, level, guild rank, guild note, main (from the note),
--     and the last lines that person said (conversation preview).
-- Idea of the cache from Prat's PlayerNames (events it listens to); our own code. Names may contain a space: a
-- message is cut into words and both single words and pairs of words are looked up.

local ADDON, ns = ...

local cache = {}          -- [short name] = { class, level, rank, note, main, guild }
local firsts = {}         -- [first name] = full name of the unit seen with it, false when two players have it
local said = {}           -- [short name] = { lines (newest last) }
local saidOrder = {}

local function Put(name, class, level, extra)
    name = ns.Short(name)
    if not name or name == "" then return end
    local e = cache[name] or {}
    if class and not ns.IsSecret(class) then e.class = class end
    if level and not ns.IsSecret(level) and level > 0 then e.level = level end
    if extra then for k, v in pairs(extra) do e[k] = v end end
    cache[name] = e
end
ns.PutName = Put
function ns.NameInfo(name) return cache[ns.Short(name) or ""] end

-- "Main: Megas Magisos", "Alt of Cold", "alt de Cold", "(Decard)" -> the main's name, or nil (pure)
function ns.MainFromNote(note)
    if type(note) ~= "string" or note == "" then return nil end
    local m = note:match("^%s*[Mm]ain%s*[:=]%s*(.-)%s*$")
        or note:match("^%s*[Aa]lt%s+[od][fe]%s+(.-)%s*$")
        or note:match("^%s*[Aa]lt%s*[:=]%s*(.-)%s*$")
        or note:match("^%s*%((.-)%)%s*$")
    if m and m ~= "" then return m end
end

-- ------------------------------------------------------------ filling the cache
local function ReadGuild()
    if not (IsInGuild and IsInGuild() and GetNumGuildMembers and GetGuildRosterInfo) then return end
    local n = GetNumGuildMembers() or 0
    for i = 1, n do
        local ok, name, rank, _, level, _, _, note, _, _, _, class = pcall(GetGuildRosterInfo, i)
        if ok and ns.Str(name) then
            note = ns.Str(note)
            Put(name, class, level, { guild = true, rank = ns.Str(rank), note = note, main = ns.MainFromNote(note) })
        end
    end
end
local function ReadFriends()
    if not (C_FriendList and C_FriendList.GetNumFriends and C_FriendList.GetFriendInfoByIndex) then return end
    for i = 1, C_FriendList.GetNumFriends() or 0 do
        local ok, info = pcall(C_FriendList.GetFriendInfoByIndex, i)
        if ok and type(info) == "table" and ns.Str(info.name) then
            local class = info.className
            -- the friend list gives the localized class name; map it back to the token when possible
            if class and LOCALIZED_CLASS_NAMES_MALE then
                for token, loc in pairs(LOCALIZED_CLASS_NAMES_MALE) do if loc == class then class = token end end
            end
            Put(info.name, class, info.level, { friend = true })
        end
    end
end
local function ReadUnit(unit)
    if not (UnitExists(unit) and UnitIsPlayer(unit)) then return end
    local name = ns.UnitFull(unit)
    if not name then return end
    local first = name:match("^(%S+) ")
    if first then
        if firsts[first] == nil then firsts[first] = name elseif firsts[first] ~= name then firsts[first] = false end
    end
    local _, class = UnitClass(unit)
    Put(name, class, UnitLevel(unit))
end
local function ReadGroup()
    local n = GetNumGroupMembers and GetNumGroupMembers() or 0
    local raid = IsInRaid and IsInRaid()
    for i = 1, n do ReadUnit(raid and ("raid" .. i) or ("party" .. i)) end
end
local function FromGUID(name, guid)
    if not guid or ns.IsSecret(guid) or not GetPlayerInfoByGUID then return end
    local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
    if ok and class then Put(name, class) end
end

-- ------------------------------------------------------------ colouring names in messages (pure)
local function Coloured(name)
    local e = cache[name] or (firsts[name] and cache[firsts[name]])   -- a first name alone, when it can only be one player
    if e and e.class then return "|c" .. ns.ClassHex(e.class) .. name .. "|r" end
end

function ns.ColourNames(msg)
    if type(msg) ~= "string" or not next(cache) then return msg end
    local function plain(seg)
        -- words with their positions; a "word" is a run of letters (UTF-8 bytes included) and apostrophes
        local words = {}
        for s, w, e in seg:gmatch("()([%a\128-\255][%a\128-\255']*)()") do words[#words + 1] = { s = s, w = w, e = e - 1 } end
        local out, pos, i = {}, 1, 1
        while i <= #words do
            local a, b = words[i], words[i + 1]
            local done = false
            -- two words with a single space between them first ("Megas Magisos")
            if b and b.s == a.e + 2 and seg:sub(a.e + 1, a.e + 1) == " " then
                local c = Coloured(a.w .. " " .. b.w)
                if c then out[#out + 1] = seg:sub(pos, a.s - 1) .. c; pos = b.e + 1; i = i + 2; done = true end
            end
            if not done then
                local c = #a.w >= 3 and Coloured(a.w)
                if c then out[#out + 1] = seg:sub(pos, a.s - 1) .. c; pos = a.e + 1 end
                i = i + 1
            end
        end
        out[#out + 1] = seg:sub(pos)
        return table.concat(out)
    end
    -- leave links, colour codes, textures and atlases alone: only plain stretches are looked at
    local ENDS = { H = "|h.-|h", c = "|r", T = "|t", A = "|a", K = "|k" }
    local out, pos, from = {}, 1, 1
    while true do
        local s = msg:find("|", from, true)
        if not s then break end
        local kind = msg:sub(s + 1, s + 1)
        local close = ENDS[kind]
        local e
        if close then
            local _, ce = msg:find(close, s + 2)
            e = ce
        end
        if e then
            out[#out + 1] = plain(msg:sub(pos, s - 1))
            out[#out + 1] = msg:sub(s, e)
            pos, from = e + 1, e + 1
        else
            from = s + 2
        end
    end
    out[#out + 1] = plain(msg:sub(pos))
    return table.concat(out)
end

-- ------------------------------------------------------------ what people said (memory only)
local function Remember(name, msg, where)
    name = ns.Short(name)
    if not name or not ns.Str(msg) then return end
    local t = said[name]
    if not t then
        t = {}; said[name] = t; saidOrder[#saidOrder + 1] = name
        if #saidOrder > 300 then said[table.remove(saidOrder, 1)] = nil end
    end
    t[#t + 1] = { time = time(), where = where, msg = ns.PlainText(msg) }
    if #t > 5 then table.remove(t, 1) end
end
function ns.LastLines(name) return said[ns.Short(name) or ""] or {} end

-- ------------------------------------------------------------ hover card
local WHERE = { CHAT_MSG_GUILD = "Guild", CHAT_MSG_OFFICER = "Officer", CHAT_MSG_PARTY = "Party", CHAT_MSG_PARTY_LEADER = "Party",
    CHAT_MSG_RAID = "Raid", CHAT_MSG_RAID_LEADER = "Raid", CHAT_MSG_SAY = "Say", CHAT_MSG_YELL = "Yell", CHAT_MSG_WHISPER = "Whisper",
    CHAT_MSG_WHISPER_INFORM = "To", CHAT_MSG_CHANNEL = "Channel", CHAT_MSG_INSTANCE_CHAT = "Instance", CHAT_MSG_EMOTE = "Emote" }

local owned
local function NameCard(self, link)
    if not ns.P().nameHover then return end
    if type(link) ~= "string" or ns.IsSecret(link) then return end
    local full = link:match("^player:([^:]+)")
    if not full then return end
    local name = ns.Short(full)
    local e = cache[name]
    local lines = said[name]
    if not e and not lines then return end
    GameTooltip:SetOwner(self, "ANCHOR_CURSOR_RIGHT", 12, 4)
    local hex = e and e.class and ns.ClassHex(e.class) or "ffd9d9d9"
    GameTooltip:AddLine("|c" .. hex .. name .. "|r")
    if e then
        local info = {}
        if e.level then info[#info + 1] = "Level " .. e.level end
        if e.class and LOCALIZED_CLASS_NAMES_MALE then info[#info + 1] = LOCALIZED_CLASS_NAMES_MALE[e.class] or e.class end
        if #info > 0 then GameTooltip:AddLine(table.concat(info, " "), 0.8, 0.8, 0.8) end
        if e.guild and e.rank then GameTooltip:AddLine("Guild: " .. e.rank, 0.25, 1, 0.25) end
        if e.main and e.main ~= name then GameTooltip:AddLine("Alt of " .. e.main, 1, 0.54, 0.24) end
        if e.note and e.note ~= "" then GameTooltip:AddLine("Note: " .. e.note, 0.7, 0.71, 0.75, true) end
        if e.friend then GameTooltip:AddLine("Friend", 0.45, 0.85, 0.5) end
    end
    if lines and #lines > 0 then
        GameTooltip:AddLine(" ")
        for _, l in ipairs(lines) do
            GameTooltip:AddLine("|cff80838f" .. date("%H:%M", l.time) .. " " .. (l.where or "") .. "|r  " .. l.msg, 0.93, 0.94, 0.96, true)
        end
    end
    GameTooltip:Show()
    owned = self
end
local function Leave(self) if owned == self then owned = nil; GameTooltip:Hide() end end

ns.Module("names", function()
    ns.On("GUILD_ROSTER_UPDATE", ReadGuild)
    ns.On("FRIENDLIST_UPDATE", ReadFriends)
    ns.On("GROUP_ROSTER_UPDATE", ReadGroup)
    ns.On("PLAYER_TARGET_CHANGED", function() ReadUnit("target") end)
    ns.On("UPDATE_MOUSEOVER_UNIT", function() ReadUnit("mouseover") end)
    for e in pairs(WHERE) do
        ns.On(e, function(event, msg, author, _, _, _, _, _, _, _, _, _, guid)
            author = ns.Str(author)
            if not author then return end
            FromGUID(author, guid)
            Remember(author, msg, WHERE[event])
        end)
    end
    if C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster) elseif GuildRoster then pcall(GuildRoster) end
    ReadGroup(); ReadFriends()
    ns.AddRewriter(ns.PLAYER_EVENTS, function(ctx)
        if ns.P().classColorsInText then ctx.msg = ns.ColourNames(ctx.msg) end
    end, 35)
    for _, cf in ipairs(ns.ChatFrames()) do
        cf:HookScript("OnHyperlinkEnter", NameCard)
        cf:HookScript("OnHyperlinkLeave", Leave)
    end
    ns.hyperEnter = ns.hyperEnter or {}; ns.hyperLeave = ns.hyperLeave or {}
    table.insert(ns.hyperEnter, NameCard); table.insert(ns.hyperLeave, Leave)
end)
