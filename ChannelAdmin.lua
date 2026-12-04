-- Free Chat - channel list (0.5): join a channel (with its password), leave one, and run the ones you own or moderate
-- (password, announcements, owner, moderators, invite, kick, ban) without typing /commands. Player names are passed
-- whole to the game's functions (names have a space on this server). Which window shows a channel: Channels page.
-- Nothing is stored by Free Chat: the game keeps the joined channels.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

-- the game's own channels (only "Leave" for those) (pure)
local GAME = { "^General", "^Trade", "^LocalDefense", "^WorldDefense", "^LookingForGroup", "^GuildRecruitment",
               "^Services", "^NewcomerChat", "^Community:" }
function ns.IsGameChannel(name)
    name = tostring(name or "")
    for _, p in ipairs(GAME) do if name:find(p) then return true end end
    return false
end

-- names of the windows that show a channel (pure: wins = { { index, name } }, chans(index) -> set of names)
function ns.ChannelWindowsOf(name, wins, chans)
    local out = {}
    for _, w in ipairs(wins or {}) do
        local set = chans(w.index) or {}
        if set[name] then out[#out + 1] = w.name end
    end
    return out
end

local function WindowChannels(i)
    local set = {}
    if GetChatWindowChannels then
        local t = { GetChatWindowChannels(i) }
        for k = 1, #t, 2 do if type(t[k]) == "string" then set[t[k]] = true end end
    end
    return set
end

-- a game function by name, or a message if this client does not have it
local function Call(fname, ...)
    local fn = _G[fname] or (C_ChatInfo and C_ChatInfo[fname])
    if type(fn) ~= "function" then ns.Print(fname .. " is not available on this client.") return false end
    local ok, err = pcall(fn, ...)
    if not ok then ns.Print("could not do it: " .. tostring(err)) end
    return ok
end

function ns.JoinChannel(name, password)
    name = tostring(name or ""):match("^%s*(.-)%s*$")
    if name == "" then return false end
    if name:find("%s") then ns.Print("a channel name cannot contain spaces.") return false end
    local cf = DEFAULT_CHAT_FRAME or ChatFrame1
    local id = cf and cf.GetID and cf:GetID() or 1
    local pw = (password and password ~= "") and password or nil
    if not Call("JoinPermanentChannel", name, pw, id, false) then return false end
    if cf and ns.ChatAddChannel then pcall(ns.ChatAddChannel, cf, name) end
    return true
end

-- text box popup (StaticPopup) for a name or a password
StaticPopupDialogs = StaticPopupDialogs or {}
StaticPopupDialogs["FREECHAT_CHANNEL_INPUT"] = {
    text = "%s", button1 = ACCEPT or "Accept", button2 = CANCEL or "Cancel", hasEditBox = 1, maxLetters = 64,
    timeout = 0, whileDead = 1, hideOnEscape = 1, preferredIndex = 3,
    OnAccept = function(self, data)
        local eb = self.editBox or self.EditBox or (self.GetEditBox and self:GetEditBox())
        if data and data.fn and eb then data.fn(eb:GetText() or "") end
    end,
    EditBoxOnEnterPressed = function(self, data)
        local p = self:GetParent()
        if data and data.fn then data.fn(self:GetText() or "") end
        if p then p:Hide() end
    end,
    EditBoxOnEscapePressed = function(self) local p = self:GetParent(); if p then p:Hide() end end,
}
local function Ask(text, fn)
    if StaticPopup_Show then StaticPopup_Show("FREECHAT_CHANNEL_INPUT", text, nil, { fn = fn }) end
end
local function WithName(fname, verb, ch)
    return function() Ask(verb .. " (" .. ch .. "): player name", function(who)
        who = tostring(who or ""):match("^%s*(.-)%s*$")
        if who ~= "" then Call(fname, ch, who) end
    end) end
end

-- admin actions for a channel: { label, fn }
function ns.ChannelActions(ch)
    return {
        { "Invite a player", WithName("ChannelInvite", "Invite", ch) },
        { "Set the password", function() Ask("New password for " .. ch .. " (empty = none)", function(pw) Call("SetChannelPassword", ch, pw) end) end },
        { "Announcements on / off", function() Call("ChannelToggleAnnouncements", ch) end },
        { "Who owns it", function() Call("DisplayChannelOwner", ch) end },
        { "Give ownership", WithName("SetChannelOwner", "New owner", ch) },
        { "Make moderator", WithName("ChannelModerator", "Moderator", ch) },
        { "Remove moderator", WithName("ChannelUnmoderator", "Remove moderator", ch) },
        { "Kick", WithName("ChannelKick", "Kick", ch) },
        { "Ban", WithName("ChannelBan", "Ban", ch) },
        { "Unban", WithName("ChannelUnban", "Unban", ch) },
    }
end

-- small menu under a button
local menu
local function ShowMenu(owner, items)
    if not menu then
        menu = CreateFrame("Frame", "FreeChatChannelMenu", UIParent)
        menu:SetFrameStrata("FULLSCREEN_DIALOG"); menu:SetToplevel(true); menu:EnableMouse(true)
        local bg = menu:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(unpack(C.panel))
        local top = menu:CreateTexture(nil, "BORDER"); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(2); top:SetColorTexture(unpack(C.accent))
        menu.rows = {}
        menu:SetScript("OnHide", function(s) s.owner = nil end)
    end
    if menu:IsShown() and menu.owner == owner then menu:Hide() return end
    for _, r in ipairs(menu.rows) do r:Hide() end
    for i, it in ipairs(items) do
        local r = menu.rows[i]
        if not r then
            r = CreateFrame("Button", nil, menu); r:SetHeight(20)
            r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetColorTexture(unpack(C.hover))
            r.t = r:CreateFontString(nil, "OVERLAY"); UI.SetFont(r.t, 12); r.t:SetPoint("LEFT", 8, 0); r.t:SetTextColor(unpack(C.text))
            menu.rows[i] = r
        end
        r:ClearAllPoints(); r:SetPoint("TOPLEFT", 1, -3 - (i - 1) * 20); r:SetPoint("TOPRIGHT", -1, -3 - (i - 1) * 20)
        r.t:SetText(it[1])
        r:SetScript("OnClick", function() menu:Hide(); ns.Safe("channel action", it[2]) end)
        r:Show()
    end
    menu:SetSize(180, 6 + #items * 20)
    menu:ClearAllPoints(); menu:SetPoint("TOPRIGHT", owner, "BOTTOMRIGHT", 0, -2)
    menu.owner = owner
    menu:Show()
end

function ns.BuildChannelAdminPage(kit, page)
    local LX, W = 22, kit.W - (kit.NAVW or 0) - 44
    kit:Hint(page, "Join a channel, leave one, or run the channels you own or moderate. To choose which window shows a channel, see the Channels page.", LX, -10, W)
    kit:Caption(page, "Join a channel", LX, -50)
    local nameBox = kit:InputBox(page, 200); nameBox:SetPoint("TOPLEFT", page, "TOPLEFT", LX, -70)
    local pwBox = kit:InputBox(page, 140); pwBox:SetPoint("LEFT", nameBox, "RIGHT", 8, 0)
    local nameTip = kit:Text(page, 11, C.muted); nameTip:SetPoint("TOPLEFT", nameBox, "BOTTOMLEFT", 2, -3); nameTip:SetText("Channel name")
    local pwTip = kit:Text(page, 11, C.muted); pwTip:SetPoint("TOPLEFT", pwBox, "BOTTOMLEFT", 2, -3); pwTip:SetText("Password (if any)")
    local function DoJoin()
        if ns.JoinChannel(nameBox:GetText(), pwBox:GetText()) then nameBox:SetText(""); pwBox:SetText(""); nameBox:ClearFocus(); pwBox:ClearFocus() end
        C_Timer.After(0.5, function() if kit.frame and kit.frame:IsShown() then kit:Refresh() end end)
    end
    local join = kit:Button(page, "Join", 90, true, DoJoin); join:SetPoint("LEFT", pwBox, "RIGHT", 8, 0)
    nameBox:SetScript("OnEnterPressed", DoJoin); pwBox:SetScript("OnEnterPressed", DoJoin)

    kit:Caption(page, "Joined channels", LX, -120)
    local rows = {}
    local empty = kit:Text(page, 12, C.muted); empty:SetPoint("TOPLEFT", page, "TOPLEFT", LX, -142); empty:SetText("No channel joined.")
    local function Row(i)
        local r = rows[i]
        if r then return r end
        r = CreateFrame("Frame", nil, page); r:SetSize(W, 30)
        r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints(); r.bg:SetColorTexture(unpack(C.panel))
        r.num = kit:Text(r, 12, C.muted); r.num:SetPoint("LEFT", 8, 0); r.num:SetWidth(26); r.num:SetJustifyH("LEFT")
        r.name = kit:Text(r, 13, C.text); r.name:SetPoint("LEFT", 34, 0); r.name:SetWidth(210); r.name:SetJustifyH("LEFT")
        r.wins = kit:Text(r, 11, C.dim); r.wins:SetPoint("LEFT", 250, 0); r.wins:SetWidth(W - 250 - 200); r.wins:SetJustifyH("LEFT")
        r.leave = kit:Button(r, "Leave", 80, false, function() if r.ch then Call("LeaveChannelByName", r.ch) end
            C_Timer.After(0.5, function() if kit.frame and kit.frame:IsShown() then kit:Refresh() end end) end)
        r.leave:SetHeight(24); r.leave:SetPoint("RIGHT", -6, 0)
        r.admin = kit:Button(r, "Manage", 90, false, function(self) if r.ch then ShowMenu(self, ns.ChannelActions(r.ch)) end end)
        r.admin:SetHeight(24); r.admin:SetPoint("RIGHT", r.leave, "LEFT", -6, 0)
        rows[i] = r
        return r
    end
    local function Draw()
        local list = {}
        if GetChannelList then
            local t = { GetChannelList() }
            for k = 1, #t, 3 do
                local id, name = t[k], t[k + 1]
                if type(name) == "string" and not (ns.IsSecret and ns.IsSecret(name)) then list[#list + 1] = { id = id, name = name } end
            end
        end
        local wins = ns.GridWindows and ns.GridWindows() or {}
        for _, r in ipairs(rows) do r:Hide() end
        empty:SetShown(#list == 0)
        for i, ch in ipairs(list) do
            local r = Row(i)
            r.ch = ch.name
            r:ClearAllPoints(); r:SetPoint("TOPLEFT", page, "TOPLEFT", LX, -140 - (i - 1) * 34)
            r.num:SetText(tostring(ch.id or ""))
            r.name:SetText(ch.name)
            local shown = ns.ChannelWindowsOf(ch.name, wins, WindowChannels)
            if #shown > 0 then r.wins:SetText("in " .. table.concat(shown, ", ")); r.wins:SetTextColor(unpack(C.dim))
            else r.wins:SetText("in no window (see Channels)"); r.wins:SetTextColor(unpack(C.bad)) end
            r.admin:SetShown(not ns.IsGameChannel(ch.name))
            r:Show()
        end
        if page.scroll then page:SetHeight(160 + #list * 34) end
    end
    kit:OnRefresh(function() ns.Safe("channel list", Draw) end)

    -- the list follows joins / leaves made anywhere (slash commands, the game's own window)
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "CHANNEL_UI_UPDATE", "CHAT_MSG_CHANNEL_NOTICE", "CHANNEL_LEFT" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", function()
        if kit.frame and kit.frame:IsShown() then C_Timer.After(0.2, function() kit:Refresh() end) end
    end)
end
