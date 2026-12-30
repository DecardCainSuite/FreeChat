-- Free Chat - mentions: your name, your characters' names and your own words are highlighted in chat; a sound and
-- a small toast tell you, and every mention is kept in a list (/fchat mentions).
-- Highlight = pure message filter. Sound, toast and list = normal event handlers (once per message).

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

local HL = "|cffff8a3d"
local words = {}          -- lower-case words to find

-- the magic characters must be escaped before the letters become [Aa] classes
local function WordPattern(w)
    local esc = w:gsub("[%^%$%(%)%.%[%]%*%+%-%?%%]", "%%%0")
    return (esc:gsub("%a", function(c) return "[" .. c:upper() .. c:lower() .. "]" end))
end

function ns.BuildMentionWords()
    wipe(words)
    local seen = {}
    local function add(w)
        w = w and w:gsub("^%s+", ""):gsub("%s+$", "")
        if w and #w >= 3 and not seen[w:lower()] then seen[w:lower()] = true; words[#words + 1] = { w = w, pat = WordPattern(w) } end
    end
    add(ns.MyFirstName())
    local db = ns.GetDB()
    for _, n in ipairs(db and db.account.myNames or {}) do add(n) end
    for w in (ns.P().mentionWords or ""):gmatch("[^,]+") do add(w) end
end
function ns.MentionWords() return words end

-- does text mention one of the words? (whole words only: "Cold" is not found in "Colder")
local function Find(text, pat, init)
    local s, e = init or 1, nil
    while true do
        s, e = text:find(pat, s)
        if not s then return nil end
        local before = s > 1 and text:sub(s - 1, s - 1) or " "
        local after = text:sub(e + 1, e + 1)
        if not before:match("%w") and not after:match("%w") then return s, e end
        s = e + 1
    end
end

-- text with the mentions coloured; existing links are left alone (pure). Returns text, found
function ns.HighlightMentions(msg)
    if type(msg) ~= "string" or #words == 0 then return msg, false end
    local found = false
    local function plain(seg)
        for _, w in ipairs(words) do
            local res, p = {}, 1
            while true do
                local s, e = Find(seg, w.pat, p)
                if not s then break end
                res[#res + 1] = seg:sub(p, s - 1) .. HL .. seg:sub(s, e) .. "|r"
                p = e + 1
                found = true
            end
            if #res > 0 then res[#res + 1] = seg:sub(p); seg = table.concat(res) end
        end
        return seg
    end
    local out, pos = {}, 1
    while true do
        local s, e = msg:find("|H.-|h.-|h", pos)
        if not s then break end
        out[#out + 1] = plain(msg:sub(pos, s - 1))
        out[#out + 1] = msg:sub(s, e)
        pos = e + 1
    end
    out[#out + 1] = plain(msg:sub(pos))
    return table.concat(out), found
end

-- ------------------------------------------------------------ list, sound, toast
local toast
local function Toast(author, text)
    if not toast then
        toast = CreateFrame("Button", "FreeChatToast", UIParent)
        toast:SetSize(360, 46); toast:SetPoint("TOP", 0, -140); toast:SetFrameStrata("HIGH")
        local bg = toast:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(unpack(C.bg))
        local top = toast:CreateTexture(nil, "BORDER"); top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetColorTexture(unpack(C.accent))
        toast.a = toast:CreateFontString(nil, "OVERLAY"); UI.SetFont(toast.a, 12); toast.a:SetPoint("TOPLEFT", 10, -8); toast.a:SetTextColor(unpack(C.accent))
        toast.t = toast:CreateFontString(nil, "OVERLAY"); UI.SetFont(toast.t, 12); toast.t:SetPoint("TOPLEFT", 10, -25); toast.t:SetPoint("RIGHT", -10, 0)
        toast.t:SetWordWrap(false); toast.t:SetTextColor(unpack(C.text))
        toast:SetScript("OnClick", function() toast:Hide(); if ns.ShowMentions then ns.ShowMentions() end end)
    end
    toast.a:SetText((author or "?") .. " mentioned you")
    toast.t:SetText(ns.PlainText(text))
    toast:SetAlpha(1); toast:Show()
    toast.hideAt = GetTime() + 6
    toast:SetScript("OnUpdate", function(self)
        local left = self.hideAt - GetTime()
        if left <= 0 then self:Hide(); self:SetScript("OnUpdate", nil) elseif left < 1 then self:SetAlpha(left) end
    end)
end

local EVENT_LABEL = {
    CHAT_MSG_GUILD = "Guild", CHAT_MSG_OFFICER = "Officer", CHAT_MSG_PARTY = "Party", CHAT_MSG_PARTY_LEADER = "Party",
    CHAT_MSG_RAID = "Raid", CHAT_MSG_RAID_LEADER = "Raid", CHAT_MSG_RAID_WARNING = "Raid", CHAT_MSG_SAY = "Say",
    CHAT_MSG_YELL = "Yell", CHAT_MSG_INSTANCE_CHAT = "Instance", CHAT_MSG_INSTANCE_CHAT_LEADER = "Instance",
    CHAT_MSG_CHANNEL = "Channel", CHAT_MSG_COMMUNITIES_CHANNEL = "Community", CHAT_MSG_EMOTE = "Emote",
}

local function OnChat(event, msg, author, _, channelName)
    local P = ns.P()
    if not P.mentions then return end
    msg, author = ns.Str(msg), ns.Str(author)
    if not (msg and author) then return end
    if ns.Short(author) == ns.MyName() then return end
    local _, found = ns.HighlightMentions(msg)
    if not found then return end
    local db = ns.GetDB()
    local list = db.account.mentions or {}
    db.account.mentions = list
    local where = EVENT_LABEL[event] or "Chat"
    if event == "CHAT_MSG_CHANNEL" and ns.Str(channelName) then where = channelName end
    table.insert(list, 1, { t = time(), who = author, where = where, msg = ns.PlainText(msg) })
    while #list > 100 do table.remove(list) end
    if P.mentionSound and PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.TELL_MESSAGE or 3081, "Master") end
    if P.mentionToast then Toast(ns.Short(author), msg) end
    if ns.mentionsWin and ns.mentionsWin:IsShown() then ns.ShowMentions() end
end

-- ------------------------------------------------------------ list window
function ns.ShowMentions()
    local list = (ns.GetDB().account.mentions) or {}
    local lines = {}
    for i = 1, math.min(#list, 100) do
        local m = list[i]
        lines[#lines + 1] = string.format("%s  [%s] %s: %s", date("%d/%m %H:%M", m.t), m.where or "?", ns.Short(m.who) or "?", m.msg or "")
    end
    if #lines == 0 then lines[1] = "No mention yet. Your name and the words set in Free Chat's options are watched." end
    if not ns.ShowTextWindow then return end
    ns.mentionsWin = ns.ShowTextWindow("Mentions  (newest first)", table.concat(lines, "\n"))
end

-- a reusable read-only text window (also used by other modules)
function ns.ShowTextWindow(title, text)
    -- reuse the copy window: same look, same controls
    if not FreeChatCopy then ns.CopyFrame(nil) end
    local win = FreeChatCopy
    win.title:SetText(title)
    win.eb.value = text
    win.eb:SetText(text)
    win:Show()
    C_Timer.After(0, function() win.sf:SetVerticalScroll(0) end)
    return win
end

ns.Module("mentions", function()
    -- remember this character's name for the mentions of the other characters of the account
    local db = ns.GetDB()
    db.account.myNames = db.account.myNames or {}
    local me, found = ns.MyFirstName(), false
    for _, n in ipairs(db.account.myNames) do if n == me then found = true end end
    if not found and me ~= "" then table.insert(db.account.myNames, me) end
    ns.BuildMentionWords()
    ns.OnSetting(ns.BuildMentionWords)
    ns.AddRewriter(ns.PLAYER_EVENTS, function(ctx)
        if not ns.P().mentions then return end
        local author = ns.Str(ctx.args[1])
        if author and ns.Short(author) == ns.MyName() then return end
        ctx.msg = (ns.HighlightMentions(ctx.msg))
    end, 40)
    for _, e in ipairs(ns.PLAYER_EVENTS) do
        if e ~= "CHAT_MSG_WHISPER_INFORM" and e ~= "CHAT_MSG_BN_WHISPER_INFORM" and e ~= "CHAT_MSG_WHISPER" and e ~= "CHAT_MSG_BN_WHISPER" then
            ns.On(e, function(event, msg, author, _, _, _, _, _, _, channelName) OnChat(event, msg, author, nil, channelName) end)
        end
    end
end)
