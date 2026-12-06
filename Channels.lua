-- Free Chat - channel selector (0.4): every kind of message and every chat window on one grid. A click adds or
-- removes the kind in that window. A kind shown in two windows is marked "twice", a kind shown nowhere "nowhere".
--
-- The grid reads the game's own settings (GetChatWindowMessages / GetChatWindowChannels) and changes them by
-- calling the game's functions (add / remove a message group or a channel), as the game's chat settings do.
-- Out of combat only. Nothing is stored by Free Chat: the game keeps it.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

-- rows: { key, label, groups } ; a header row has no groups
-- 0.5.2: the same groups and order as the game's own chat settings (Player messages, Combat, Player vs. Player,
-- Other, Creature messages). The client's own lists are read when it has them (CHAT_CONFIG_*), so its extra kinds
-- (guild Discord chat...) appear too; the list below is used otherwise, and for the labels.
ns.CHAT_LABELS = {
    SAY = "Say", EMOTE = "Emote", YELL = "Yell", GUILD = "Guild chat", OFFICER = "Officer chat",
    GUILD_ACHIEVEMENT = "Guild announce", ACHIEVEMENT = "Achievement announce", WHISPER = "Whisper",
    BN_WHISPER = "Blizzard whispers", PARTY = "Party", PARTY_LEADER = "Party leader", RAID = "Raid",
    RAID_LEADER = "Raid leader", RAID_WARNING = "Raid warning", INSTANCE_CHAT = "Instance",
    INSTANCE_CHAT_LEADER = "Instance leader", VOICE_TEXT = "Voice chat transcription", AFK = "Away replies",
    COMBAT_XP_GAIN = "Experience", COMBAT_HONOR_GAIN = "Honor", COMBAT_FACTION_CHANGE = "Reputation",
    SKILL = "Skill-ups", LOOT = "Item loot", CURRENCY = "Currency", MONEY = "Money loot", TRADESKILLS = "Tradeskills",
    OPENING = "Opening", PET_INFO = "Pet info", COMBAT_MISC_INFO = "Misc info",
    BG_HORDE = "Battleground Horde", BG_ALLIANCE = "Battleground Alliance", BG_NEUTRAL = "Battleground Neutral",
    SYSTEM = "System messages", ERRORS = "Errors", IGNORED = "Ignored", CHANNEL = "Channel", TARGETICONS = "Target icons",
    BN_INLINE_TOAST_ALERT = "Blizzard services alerts", PING = "Ping", TRANSMOGRIFICATION = "Appearance collection",
    MONSTER_SAY = "Say", MONSTER_EMOTE = "Emote", MONSTER_YELL = "Yell", MONSTER_WHISPER = "Whisper",
    MONSTER_BOSS_EMOTE = "Boss emote", MONSTER_BOSS_WHISPER = "Boss whisper",
}
ns.CHAT_SECTIONS = {
    { "Player messages", "CHAT_CONFIG_CHAT_LEFT", { "SAY", "EMOTE", "YELL", "GUILD", "OFFICER", "GUILD_ACHIEVEMENT",
      "ACHIEVEMENT", "WHISPER", "BN_WHISPER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING",
      "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER", "VOICE_TEXT" }, { "AFK" } },
    { "Channels" },
    { "Combat", "CHAT_CONFIG_OTHER_COMBAT", { "COMBAT_XP_GAIN", "COMBAT_HONOR_GAIN", "COMBAT_FACTION_CHANGE", "SKILL",
      "LOOT", "CURRENCY", "MONEY", "TRADESKILLS", "OPENING", "PET_INFO", "COMBAT_MISC_INFO" } },
    { "Player vs. Player", "CHAT_CONFIG_OTHER_PVP", { "BG_HORDE", "BG_ALLIANCE", "BG_NEUTRAL" } },
    { "Other", "CHAT_CONFIG_OTHER_SYSTEM", { "SYSTEM", "ERRORS", "IGNORED", "CHANNEL", "TARGETICONS",
      "BN_INLINE_TOAST_ALERT", "PING", "TRANSMOGRIFICATION" } },
    { "Creature messages", "CHAT_CONFIG_CHAT_CREATURE_LEFT", { "MONSTER_SAY", "MONSTER_EMOTE", "MONSTER_YELL",
      "MONSTER_WHISPER", "MONSTER_BOSS_EMOTE", "MONSTER_BOSS_WHISPER" } },
}
-- the kinds of one section: the client's list when it has one, else ours (kinds the client does not know left out)
function ns.SectionTypes(sec)
    local out, seen = {}, {}
    local function add(t) if type(t) == "string" and not seen[t] then seen[t] = true; out[#out + 1] = t end end
    local game = sec[2] and _G[sec[2]]
    if type(game) == "table" and #game > 0 then
        for _, v in ipairs(game) do if type(v) == "table" then add(v.type) end end
    else
        for _, t in ipairs(sec[3] or {}) do
            if not ChatTypeGroup or ChatTypeGroup[t] then add(t) end
        end
    end
    for _, t in ipairs(sec[4] or {}) do add(t) end
    return out
end
local function Label(t, sec)
    if ns.CHAT_LABELS[t] then return ns.CHAT_LABELS[t] end
    local game = sec[2] and _G[sec[2]]
    if type(game) == "table" then
        for _, v in ipairs(game) do if type(v) == "table" and v.type == t and type(v.text) == "string" then return v.text end end
    end
    local g = _G[t]
    if type(g) == "string" and g ~= "" then return g end
    return (t:lower():gsub("_", " "):gsub("^%l", string.upper))
end
-- colour of a row (the game's chat colour of its kind)
local COLOR_KEY = { AFK = "AFK", BG_HORDE = "BG_SYSTEM_HORDE", BG_ALLIANCE = "BG_SYSTEM_ALLIANCE",
                    BG_NEUTRAL = "BG_SYSTEM_NEUTRAL", CHANNEL = "CHANNEL_NOTICE" }

-- the rows with the joined channels inserted (pure: channels = list of names)
function ns.ChannelRows(channels)
    local out = {}
    for _, sec in ipairs(ns.CHAT_SECTIONS) do
        out[#out + 1] = { "h", sec[1] }
        if sec[1] == "Channels" then
            for _, name in ipairs(channels or {}) do
                out[#out + 1] = { "CH:" .. name, (name:match("^Community:") and "Community" or name), nil, name }
            end
        else
            for _, t in ipairs(ns.SectionTypes(sec)) do out[#out + 1] = { t, Label(t, sec), { t } } end
        end
    end
    return out
end
-- state of each row in each window (pure). has(windowIndex, row) -> bool ; returns map[rowKey] = { windows }, warn
function ns.ChannelMap(rows, windows, has)
    local map, warn = {}, {}
    for _, r in ipairs(rows) do
        if r[1] ~= "h" then
            local list = {}
            for wi, w in ipairs(windows) do if has(w, r) then list[#list + 1] = wi end end
            map[r[1]] = list
            warn[r[1]] = (#list == 0 and "nowhere") or (#list > 1 and "twice") or nil
        end
    end
    return map, warn
end

-- ------------------------------------------------------------ reading and changing the game's settings
-- windows shown in the grid: permanent windows that exist, the combat log aside
function ns.GridWindows()
    local out = {}
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local ok, name, _, _, _, _, shown, _, docked = pcall(GetChatWindowInfo, i)
        if ok and type(name) == "string" and name ~= "" and i ~= 2 and (shown or docked or i == 1) then
            out[#out + 1] = { index = i, name = name, cf = _G["ChatFrame" .. i] }
        end
    end
    return out
end

local function Groups(i)
    local set = {}
    if GetChatWindowMessages then for _, g in ipairs({ GetChatWindowMessages(i) }) do set[g] = true end end
    return set
end
local function Channels(i)
    local set = {}
    if GetChatWindowChannels then
        local t = { GetChatWindowChannels(i) }
        for k = 1, #t, 2 do if type(t[k]) == "string" then set[t[k]] = true end end
    end
    return set
end

local cache = {}
local function Has(w, r)
    local c = cache[w.index]
    if not c then c = { g = Groups(w.index), ch = Channels(w.index) }; cache[w.index] = c end
    if r[4] then return c.ch[r[4]] or false end
    return c.g[r[3][1]] or false
end

function ns.ChannelToggle(w, r)
    if InCombatLockdown() then ns.Print("the chat channels can be changed after this fight.") return end
    local cf = w.cf
    if not cf then return end
    local on = Has(w, r)
    if r[4] then
        if on then ns.ChatRemoveChannel(cf, r[4]) else ns.ChatAddChannel(cf, r[4]) end
    else
        for _, g in ipairs(r[3]) do if on then ns.ChatRemoveGroup(cf, g) else ns.ChatAddGroup(cf, g) end end
    end
    cache = {}
end

local function RowColor(r)
    local key = r[4] and "CHANNEL" or (COLOR_KEY[r[1]] or (r[3] and r[3][1]))
    if r[4] and GetChannelName then
        local ok, id = pcall(GetChannelName, r[4])
        if ok and type(id) == "number" and id > 0 then key = "CHANNEL" .. id end
    end
    local info = ChatTypeInfo and ChatTypeInfo[key]
    if info and type(info.r) == "number" then return info.r, info.g, info.b end
    return 0.8, 0.8, 0.8
end

-- ------------------------------------------------------------ the options page
-- pure (0.5.2): a name written downwards ("Chat" -> "C\nh\na\nt"), at most max letters ("." when cut)
function ns.VerticalName(name, max)
    local out = {}
    for ch in tostring(name or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        if ch ~= " " then out[#out + 1] = ch end
    end
    max = max or 9
    if #out > max then for k = #out, max + 1, -1 do out[k] = nil end; out[max] = "." end
    return table.concat(out, "\n")
end
function ns.BuildChannelsPage(kit, page)
    -- local LX, W = kit.LX, kit.W - 2 * kit.PAD
    local LX, W = 22, kit.W - (kit.NAVW or 0) - 44   -- LibFreeUI 6: the page sits right of the side list
    local HALF = (W - 30) / 2
    local LABEL, ROWH = 128, 19
    kit:Hint(page, "Click a square to show or hide a kind of message in a window. \"twice\" = you will see it in two windows; \"nowhere\" = you will not see it. Your chat channels appear when you have joined them (join, leave and run them on the Channel list page).", LX, -10, W)
    local pool, used = {}, 0
    local function Cell(parent)
        used = used + 1
        local b = pool[used]
        if not b then
            b = CreateFrame("Button", nil, parent); b:SetSize(15, 15)
            b.edge = b:CreateTexture(nil, "BACKGROUND"); b.edge:SetAllPoints(); b.edge:SetColorTexture(0.25, 0.26, 0.29, 1)
            b.fill = b:CreateTexture(nil, "ARTWORK"); b.fill:SetPoint("TOPLEFT", 1, -1); b.fill:SetPoint("BOTTOMRIGHT", -1, 1); b.fill:SetTexture("Interface\\Buttons\\WHITE8x8")
            b:SetScript("OnClick", function(self) if self.w and self.r then ns.ChannelToggle(self.w, self.r); kit:Refresh() end end)
            b:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine((self.r and self.r[2] or "") .. " in " .. (self.w and self.w.name or ""), 1, 1, 1)
                GameTooltip:AddLine(self.on and "Shown: click to hide" or "Hidden: click to show", 0.7, 0.71, 0.75)
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
            pool[used] = b
        end
        return b
    end
    local texts, tused = {}, 0
    local function Txt(size)
        tused = tused + 1
        local t = texts[tused]
        if not t then t = kit:Text(page, size, C.dim); texts[tused] = t end
        UI.SetFont(t, size); t:Show()
        return t
    end
    local function Draw()
        cache = {}
        used, tused = 0, 0
        for _, b in ipairs(pool) do b:Hide() end
        for _, t in ipairs(texts) do t:Hide() end
        local names = {}
        for _, ch in ipairs(ns.JoinedChannels and ns.JoinedChannels() or {}) do names[#names + 1] = ch.name end
        local rows = ns.ChannelRows(names)
        local wins = ns.GridWindows()
        local nw = math.min(#wins, 6)
        local COL = math.floor((HALF - LABEL - 52) / math.max(1, nw))
        local _, warn = ns.ChannelMap(rows, wins, Has)
        -- split the rows in two halves at a header
        local half = math.ceil(#rows / 2)
        local splitAt = #rows
        for i = half, #rows do if rows[i][1] == "h" then splitAt = i; break end end
        -- 0.5.2: window names written on a slant (60 degrees, read from bottom left to top right), so the
        -- columns keep their width and every name can be read; one letter per line if the client cannot turn text
        local ANGLE = 60
        local rad = math.rad(ANGLE)
        page.fcHeads = page.fcHeads or {}
        for _, h in ipairs(page.fcHeads) do h:Hide() end
        local function Head(k)
            local h = page.fcHeads[k]
            if not h then
                h = kit:Text(page, 10, C.muted)
                if h.SetRotation then
                    h.fcTurned = pcall(h.SetRotation, h, rad)
                end
                if not h.fcTurned and h.CreateAnimationGroup then
                    local ok = pcall(function()
                        local ag = h:CreateAnimationGroup()
                        local rot = ag:CreateAnimation("Rotation")
                        rot:SetDegrees(ANGLE); rot:SetDuration(0); rot:SetEndDelay(1e9)
                        if rot.SetOrigin then rot:SetOrigin("BOTTOMLEFT", 0, 0) end
                        h.fcAnim = ag
                    end)
                    h.fcTurned = ok
                end
                page.fcHeads[k] = h
            end
            UI.SetFont(h, 10); h:SetWordWrap(false)
            return h
        end
        local maxW, used = 0, 0
        local tall = 18
        local function Column(x0, from, to)
            local y = -48
            for wi = 1, nw do
                used = used + 1
                local t = Head(used)
                t:ClearAllPoints(); t:SetTextColor(unpack(C.muted))
                if t.fcTurned then
                    t:SetJustifyH("LEFT"); t:SetText(wins[wi].name or "")
                    local w = t:GetStringWidth() or 0
                    if ns.IsSecret(w) then w = 60 end
                    t:SetWidth(math.ceil(w) + 2)
                    maxW = math.max(maxW, w)
                    tall = math.max(tall, math.ceil(math.max(maxW, 30) * math.sin(rad)) + 6)
                else
                    t:SetJustifyH("CENTER"); t:SetJustifyV("BOTTOM"); t:SetWidth(COL - 2)
                    local v = ns.VerticalName(wins[wi].name, 9)
                    t:SetText(v)
                    local _, lines = v:gsub("\n", "")
                    tall = math.max(tall, (lines + 1) * 11)
                end
                t:Show()
                if t.fcAnim then t.fcAnim:Play() end
            end
            -- place them once the tallest name is known (same band for both halves)
            for k = used - nw + 1, used do
                local t, wi = page.fcHeads[k], k - (used - nw)
                local x = x0 + LABEL + (wi - 1) * COL
                if t.fcTurned then t:SetPoint("BOTTOMLEFT", page, "TOPLEFT", x + math.floor(COL / 2) - 3, y - tall)
                else t:SetPoint("BOTTOMLEFT", page, "TOPLEFT", x, y - tall) end
            end
            y = y - tall - 6
            for i = from, to do
                local r = rows[i]
                if r[1] == "h" then
                    y = y - 6
                    local t = Txt(11); t:SetPoint("TOPLEFT", page, "TOPLEFT", x0, y); t:SetText(r[2]:upper()); t:SetTextColor(unpack(C.accent))
                    t:SetWidth(LABEL); t:SetJustifyH("LEFT")
                    y = y - 16
                else
                    local cr, cg, cb = RowColor(r)
                    local t = Txt(12); t:SetPoint("TOPLEFT", page, "TOPLEFT", x0, y - 2); t:SetWidth(LABEL - 6); t:SetJustifyH("LEFT")
                    t:SetText(r[2]); t:SetTextColor(cr, cg, cb)
                    for wi = 1, nw do
                        local w = wins[wi]
                        local b = Cell(page)
                        b.w, b.r = w, r
                        b.on = Has(w, r)
                        b:ClearAllPoints(); b:SetPoint("TOPLEFT", page, "TOPLEFT", x0 + LABEL + (wi - 1) * COL + math.floor((COL - 15) / 2), y)
                        b.fill:SetVertexColor(cr, cg, cb, b.on and 1 or 0)
                        b:Show()
                    end
                    local wt = warn[r[1]]
                    if wt then
                        local x = Txt(10); x:SetPoint("TOPLEFT", page, "TOPLEFT", x0 + LABEL + nw * COL + 4, y - 2)
                        x:SetText(wt); x:SetTextColor(unpack(wt == "nowhere" and C.bad or C.accent))
                        x:SetWidth(48); x:SetJustifyH("LEFT")
                    end
                    y = y - ROWH
                end
            end
            return y
        end
        local y1 = Column(LX, 1, splitAt - 1)
        local y2 = Column(LX + HALF + 30, splitAt, #rows)
        if page.scroll then page:SetHeight(-math.min(y1 or 0, y2 or 0) + 30) end
        if #wins > nw then
            local t = Txt(11); t:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", LX, 6); t:SetText("Only the first 6 chat windows are shown here.")
        end
    end
    kit:OnRefresh(function() ns.Safe("channels page", Draw) end)
end
