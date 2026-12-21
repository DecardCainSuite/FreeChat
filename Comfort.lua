-- Free Chat - comfort (0.5): what Prat and Chattynator offer that Free Chat lacked.
--   * "12 new" pill when you scrolled up, one click back down
--   * mouse wheel: several lines per step (the game scrolls one)
--   * small item icons before item links; raid icons ({star}, {skull}, {rt1}...) in public channels too
--   * [Invite] after a whisper that asks for one ("inv")
--   * a sound per channel (guild, officer, party, raid, instance; whispers already have the game's sound)
--   * one tab per person who whispers you (the game's own "new tab" whisper mode)
--   * key bindings: next / previous tab, copy, search, back to the bottom, answer the last whisper
--
-- Rules kept: text changes only in pure message filters; post-hooks (AddMessage, OnMouseWheel) only touch our own
-- frames or call the window's own scroll methods; sounds live in normal event handlers.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

-- ------------------------------------------------------------ pure helpers (tested)
local RAID = { star = 1, circle = 2, coin = 2, diamond = 3, triangle = 4, moon = 5, square = 6, cross = 7, x = 7, skull = 8 }
function ns.RaidIcons(msg)
    return (msg:gsub("{([%w]+)}", function(word)
        local w = word:lower()
        local n = RAID[w] or tonumber(w:match("^rt(%d)$") or "")
        if n and n >= 1 and n <= 8 then return "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. n .. ":0|t" end
    end))
end

function ns.ItemIcons(msg, iconOf)
    return (msg:gsub("(|Hitem:(%d+))", function(link, id)
        local icon = iconOf(tonumber(id))
        if icon then return "|T" .. icon .. ":0|t" .. link end
    end))
end

-- does a whisper ask for an invite? words = "inv, invite, 1" ; a word must be the whole message or a whole word
function ns.AsksInvite(msg, words)
    if type(msg) ~= "string" then return false end
    local m = " " .. msg:lower():gsub("[%p]", " ") .. " "
    for w in (words or ""):gmatch("[^,]+") do
        w = w:lower():gsub("^%s+", ""):gsub("%s+$", "")
        if w ~= "" then
            if w:match("^%d+$") then
                if msg:match("^%s*" .. w .. "%s*$") then return true end
            elseif m:find(" " .. w .. " ", 1, true) then return true end
        end
    end
    return false
end

local iconCache = {}
local function ItemIcon(id)
    if not id then return nil end
    local v = iconCache[id]
    if v == nil then
        local f = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
        local ok, icon = false, nil
        if f then ok, icon = pcall(f, id) end
        v = (ok and icon) or false
        if v then iconCache[id] = v end
    end
    return v or nil
end

-- ------------------------------------------------------------ "N new" pill
local pend = {}
local pill
local function PillFor(cf)
    if not pill then
        pill = CreateFrame("Button", "FreeChatNewPill", UIParent)
        pill:SetSize(90, 18); pill:SetFrameStrata("MEDIUM"); pill:SetFrameLevel(30)
        local bg = pill:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(C.control[1], C.control[2], C.control[3], 0.95)
        local line = pill:CreateTexture(nil, "BORDER"); line:SetHeight(1); line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT"); line:SetColorTexture(unpack(C.accent))
        pill.t = pill:CreateFontString(nil, "OVERLAY"); UI.SetFont(pill.t, 11); pill.t:SetPoint("CENTER"); pill.t:SetTextColor(unpack(C.accent))
        pill:SetScript("OnClick", function(self)
            local view = self.cf and ((ns.DisplayFor and ns.DisplayFor(self.cf)) or self.cf)
            if view and view.ScrollToBottom then view:ScrollToBottom() end
            ns.PillReset(self.cf)
        end)
        pill:Hide()
    end
    return pill
end
function ns.PillReset(cf) if cf then pend[cf] = 0 end; if pill then pill:Hide() end end
-- text of the pill (pure)
function ns.PillText(n) return (n >= 100 and "99+" or tostring(n)) .. " new  " .. "\226\150\190" end

-- ------------------------------------------------------------ sounds
local SOUND_EVENTS = {
    CHAT_MSG_GUILD = "guild", CHAT_MSG_OFFICER = "officer", CHAT_MSG_PARTY = "party", CHAT_MSG_PARTY_LEADER = "party",
    CHAT_MSG_RAID = "raid", CHAT_MSG_RAID_LEADER = "raid", CHAT_MSG_RAID_WARNING = "raid",
    CHAT_MSG_INSTANCE_CHAT = "instance", CHAT_MSG_INSTANCE_CHAT_LEADER = "instance", CHAT_MSG_WHISPER = "whisper",
}
local SOUND_KIT = { guild = 3175, officer = 3175, party = 3175, raid = 8959, instance = 3175, whisper = 3081 }
local lastSound = {}

-- ------------------------------------------------------------ key bindings
BINDING_HEADER_FREECHAT = "Free Chat"
BINDING_NAME_FREECHAT_NEXTTAB = "Next chat tab"
BINDING_NAME_FREECHAT_PREVTAB = "Previous chat tab"
BINDING_NAME_FREECHAT_COPY = "Copy the chat window"
BINDING_NAME_FREECHAT_SEARCH = "Search the chat window"
BINDING_NAME_FREECHAT_BOTTOM = "Chat: back to the bottom"
BINDING_NAME_FREECHAT_REPLY = "Answer the last whisper"

local function Docked()
    local list = {}
    if FCFDock_GetChatFrames and GENERAL_CHAT_DOCK then
        local ok, t = pcall(FCFDock_GetChatFrames, GENERAL_CHAT_DOCK)
        if ok and type(t) == "table" then for _, cf in ipairs(t) do if ns.IsPermanent(cf) then list[#list + 1] = cf end end end
    end
    return list
end
local function Current()
    if FCFDock_GetSelectedWindow and GENERAL_CHAT_DOCK then
        local ok, cf = pcall(FCFDock_GetSelectedWindow, GENERAL_CHAT_DOCK)
        if ok and cf then return cf end
    end
    return SELECTED_CHAT_FRAME or ChatFrame1
end
function FreeChat_Binding(what)
    if what == "NEXT" or what == "PREV" then
        local list, cur = Docked(), Current()
        if #list < 2 then return end
        local idx = 1
        for i, cf in ipairs(list) do if cf == cur then idx = i end end
        idx = idx + (what == "NEXT" and 1 or -1)
        if idx > #list then idx = 1 elseif idx < 1 then idx = #list end
        if FCFDock_SelectWindow then pcall(FCFDock_SelectWindow, GENERAL_CHAT_DOCK, list[idx]) end
    elseif what == "COPY" then if ns.CopyFrame then ns.CopyFrame(ns.lastWindow or Current()) end
    elseif what == "SEARCH" then if ns.SearchFrame then ns.SearchFrame(ns.lastWindow or Current()) end
    elseif what == "BOTTOM" then
        local cf = ns.lastWindow or Current()
        local view = cf and ((ns.DisplayFor and ns.DisplayFor(cf)) or cf)
        if view and view.ScrollToBottom then view:ScrollToBottom() end
        ns.PillReset(cf)
    elseif what == "REPLY" then if ns.ReplyFirst then ns.ReplyFirst() end
    end
end

-- ------------------------------------------------------------ aliases: "/fc = /fchat", "/rl = /reload"
-- An alias runs another slash command of the game or of an addon, with what you type after it. Secure commands
-- (/cast, /target...) can only run from a macro or the edit box: they are refused here.
-- "fc = fchat copy, rl = reload" -> { { "fc", "/fchat copy" }, { "rl", "/reload" } } (pure: tested)
function ns.ParseAliases(s)
    local out = {}
    for part in (s or ""):gmatch("[^,]+") do
        local a, b = part:match("^%s*/?([%w_]+)%s*=%s*/?(.-)%s*$")
        if a and b and b ~= "" then out[#out + 1] = { a:lower(), "/" .. b } end
    end
    return out
end
local function FindSlash(cmd)
    cmd = cmd:lower()
    for key, fn in pairs(SlashCmdList) do
        for i = 1, 9 do
            local v = _G["SLASH_" .. key .. i]
            if not v then break end
            if type(v) == "string" and v:lower() == cmd then return fn end
        end
    end
end
local aliasCount = 0
function ns.ApplyAliases()
    for i, a in ipairs(ns.ParseAliases(ns.P().aliases)) do
        local key = "FREECHATALIAS" .. i
        _G["SLASH_" .. key .. "1"] = "/" .. a[1]
        SlashCmdList[key] = function(msg)
            local line = a[2] .. ((msg and msg ~= "") and (" " .. msg) or "")
            local cmd, rest = line:match("^(/%S+)%s*(.-)$")
            if IsSecureCmd and IsSecureCmd(cmd) then ns.Print(cmd .. " can only run from a macro.") return end
            -- ReloadUI is protected here: an alias cannot reload (type /reload, or use a "Reload" macro)
            if cmd == "/reload" or cmd == "/rl" then ns.Print("/reload cannot run from an alias on this client: type /reload.") return end
            local fn = FindSlash(cmd)
            if fn then fn(rest or "") else ns.Print("unknown command " .. cmd .. ".") end
        end
        aliasCount = math.max(aliasCount, i)
    end
    -- Never touch the game's cache of slash commands (hash_SlashCmdList): emptying it from addon code tainted every
    -- slash command typed afterwards, and /reload (ReloadUI is protected on this client) stopped working, even from
    -- Free UI's and Free Hub's secure "reload" buttons (03/12). The game looks a command up in SlashCmdList itself
    -- when its cache does not know it, so a new alias is found anyway.
    -- if hash_SlashCmdList then for k in pairs(hash_SlashCmdList) do hash_SlashCmdList[k] = nil end end
end

-- ------------------------------------------------------------ setup
ns.Module("comfort", function()
    -- chat bubbles: text size of the game's bubble font (0 = the game's)
    -- the game's own size is read once per session (kept in memory only, never saved) and put back when the
    -- setting returns to 0
    local origPath, origSize, origFlags
    local function Bubbles()
        local size = tonumber(ns.P().bubbleSize) or 0
        if not (ChatBubbleFont and ChatBubbleFont.SetFont and ChatBubbleFont.GetFont) then return end
        if not origSize then
            local ok, path, h, flags = pcall(ChatBubbleFont.GetFont, ChatBubbleFont)
            if ok and path and tonumber(h) then origPath, origSize, origFlags = path, tonumber(h), flags or "" end
        end
        if not origPath then return end
        if size > 0 then pcall(ChatBubbleFont.SetFont, ChatBubbleFont, origPath, size, origFlags)
        else pcall(ChatBubbleFont.SetFont, ChatBubbleFont, origPath, origSize, origFlags) end
    end
    Bubbles()
    ns.OnSetting(Bubbles)
    ns.Safe("aliases", ns.ApplyAliases)
    ns.OnSetting(function() ns.Safe("aliases", ns.ApplyAliases) end)

    -- text: item icons in every player message and in loot lines; raid icons in public channels
    local itemEvents = {}
    for _, e in ipairs(ns.PLAYER_EVENTS) do itemEvents[#itemEvents + 1] = e end
    itemEvents[#itemEvents + 1] = "CHAT_MSG_LOOT"
    ns.AddRewriter(itemEvents, function(ctx)
        if ns.P().itemIcons and ctx.msg:find("|Hitem:", 1, true) then ctx.msg = ns.ItemIcons(ctx.msg, ItemIcon) end
    end, 80)
    ns.AddRewriter({ "CHAT_MSG_CHANNEL", "CHAT_MSG_COMMUNITIES_CHANNEL" }, function(ctx)
        if ns.P().raidIcons and ctx.msg:find("{", 1, true) then ctx.msg = ns.RaidIcons(ctx.msg) end
    end, 81)
    -- [Invite] after a whisper asking for one
    ns.AddRewriter({ "CHAT_MSG_WHISPER" }, function(ctx)
        local p = ns.P()
        if not p.inviteLinks then return end
        local author = ns.Str(ctx.args[1])
        if not author or not ns.AsksInvite(ctx.msg, p.inviteWords) then return end
        ctx.msg = ctx.msg .. "  |cffff8a3d|Haddon:FreeChat:invite:" .. author .. "|h[Invite]|h|r"
    end, 82)

    -- sounds (event handlers, not filters)
    for event, kind in pairs(SOUND_EVENTS) do
        ns.On(event, function(_, msg, author)
            local p = ns.P()
            if not (p.sounds and p.sounds[kind]) then return end
            local a = ns.Str(author)
            if a and ns.Short(a) == ns.MyName() then return end
            local now = GetTime()
            if lastSound[kind] and now - lastSound[kind] < 1 then return end
            lastSound[kind] = now
            if PlaySound then pcall(PlaySound, SOUND_KIT[kind], "Master") end
        end)
    end

    -- pill and wheel on the permanent windows
    for _, cf in ipairs(ns.ChatFrames()) do
        hooksecurefunc(cf, "AddMessage", function(self)
            local view = (ns.DisplayFor and ns.DisplayFor(self)) or self
            if not ns.P().newPill or not view.AtBottom then return end
            local ok, bottom = pcall(view.AtBottom, view)
            if ok and not bottom then pend[self] = (pend[self] or 0) + 1 end
        end)
        cf:HookScript("OnMouseWheel", function(self, delta)
            local p = ns.P()
            local n = math.floor(tonumber(p.wheelLines) or 1)
            if IsShiftKeyDown() or IsControlKeyDown() then
                if p.wheelJumps and IsControlKeyDown() then
                    -- a page (the game already jumps to the top / bottom with Shift)
                    if delta > 0 and self.PageUp then self:PageUp() elseif delta < 0 and self.PageDown then self:PageDown() end
                end
                return
            end
            for _ = 2, n do
                if delta > 0 and self.ScrollUp then self:ScrollUp() elseif delta < 0 and self.ScrollDown then self:ScrollDown() end
            end
        end)
    end
    local driver = CreateFrame("Frame")
    local acc = 0
    driver:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.2 then return end
        acc = 0
        if not ns.P().newPill then if pill then pill:Hide() end return end
        local show
        for _, cf in ipairs(ns.ChatFrames()) do
            local n = pend[cf] or 0
            if n > 0 then
                local view = (ns.DisplayFor and ns.DisplayFor(cf)) or cf
                local ok, bottom = pcall(view.AtBottom, view)
                if ok and bottom then pend[cf] = 0
                elseif cf:IsVisible() then show = cf end
            end
        end
        if show then
            local p = PillFor(show)
            if p.cf ~= show then p.cf = show; p:ClearAllPoints(); p:SetPoint("BOTTOM", show, "BOTTOM", 0, 6) end
            p.t:SetText(ns.PillText(pend[show])); p:SetWidth(p.t:GetStringWidth() + 20)
            p:Show()
        elseif pill then pill:Hide() end
    end)

    -- one tab per person who whispers you (the game's own setting)
    local function WhisperMode()
        if not SetCVar then return end
        pcall(SetCVar, "whisperMode", ns.P().whisperTabs and "popout_and_inline" or "inline")
    end
    ns.OnSetting(function()
        local p = ns.P()
        if p.whisperTabs ~= ns.lastWhisperTabs then ns.lastWhisperTabs = p.whisperTabs; WhisperMode() end
    end)
    ns.lastWhisperTabs = ns.P().whisperTabs
end)
