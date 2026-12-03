-- Free Chat - our own chat buttons (0.4). Eleven buttons, each on or off, in the order you choose, on a bar that
-- sits left or right of the window (outside or inside), in the tab row, next to the edit box, or anywhere
-- (Shift+drag). Shown always, on hover (gone 2 s after the mouse leaves) or never.
--
-- The game's own button column (friends, channels, menu) is set to alpha 0 with its mouse off, held there by a
-- post-hook on SetAlpha; it comes back when the Free Chat look is switched off. Our buttons only CALL the game's
-- panels (friends, channels) and functions (DoEmote, FCF_SetLocked, ScrollToBottom): nothing is hooked.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local ICONS = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Buttons\\"
local SIZE, GAP = 24, 2

ns.BUTTONS = {
    friends  = { label = "Friends", tip = "Open your friends list." },
    channels = { label = "Channels", tip = "Open the chat channels (join, leave, voice)." },
    voice    = { label = "Voice", tip = "Mute or unmute your microphone in voice chat." },
    emote    = { label = "Emotes", tip = "A short list of emotes." },
    copy     = { label = "Copy", tip = "Copy the text of this window." },
    search   = { label = "Search", tip = "Search this window." },
    settings = { label = "Free Chat settings", tip = "Open the Free Chat options." },
    bottom   = { label = "Back to the bottom", tip = "Scroll down to the newest line." },
    lock     = { label = "Lock", tip = "Lock or unlock the chat windows (no dragging or resizing)." },
    rolls    = { label = "Rolls", tip = "Show the roll table." },
    mentions = { label = "Mentions", tip = "Show the list of mentions." },
}
ns.BUTTON_ORDER = { "friends", "channels", "voice", "emote", "copy", "search", "settings", "bottom", "lock", "rolls", "mentions" }

-- the ids shown, in order (pure: tested)
function ns.ButtonsShown(cfg)
    local out, seen = {}, {}
    for _, id in ipairs(cfg.order or {}) do
        if ns.BUTTONS[id] and not seen[id] then seen[id] = true; if not (cfg.off and cfg.off[id]) then out[#out + 1] = id end end
    end
    -- buttons added in a later version, missing from a saved order
    for _, id in ipairs(ns.BUTTON_ORDER) do
        if not seen[id] and not (cfg.off and cfg.off[id]) then out[#out + 1] = id end
    end
    return out
end
-- where the bar goes: anchor point of the bar, point on the window, x, y, vertical (pure: tested)
local TAB_ROOM = 24
function ns.ButtonsAnchor(pos)
    if pos == "LEFT_IN" then return "TOPLEFT", "TOPLEFT", 2, -2, true
    elseif pos == "RIGHT_OUT" then return "TOPLEFT", "TOPRIGHT", 8, TAB_ROOM, true
    elseif pos == "RIGHT_IN" then return "TOPRIGHT", "TOPRIGHT", -20, -2, true
    elseif pos == "TABS" then return "BOTTOMRIGHT", "TOPRIGHT", 0, 2, false
    elseif pos == "BOTTOM" then return "TOPRIGHT", "BOTTOMRIGHT", 4, -4, false
    elseif pos == "FREE" then return nil
    end
    return "TOPRIGHT", "TOPLEFT", -8, TAB_ROOM, true    -- LEFT_OUT
end

-- ------------------------------------------------------------ actions
local function Host() return ns.buttonsHost or ChatFrame1 end

local emoteMenu
local EMOTES = { { "WAVE", "Wave" }, { "HELLO", "Hello" }, { "BYE", "Bye" }, { "THANK", "Thank" }, { "CHEER", "Cheer" },
                 { "APPLAUD", "Applaud" }, { "LAUGH", "Laugh" }, { "BOW", "Bow" }, { "DANCE", "Dance" }, { "ROAR", "Roar" },
                 { "READY", "Ready" }, { "OOM", "Out of mana" }, { "HEALME", "Heal me" }, { "FOLLOW", "Follow" }, { "WAIT", "Wait" } }
local function ShowEmotes(anchor)
    if not emoteMenu then
        emoteMenu = CreateFrame("Frame", "FreeChatEmotes", UIParent)
        emoteMenu:SetFrameStrata("DIALOG"); emoteMenu:SetSize(130, #EMOTES * 20 + 8); emoteMenu:EnableMouse(true)
        tinsert(UISpecialFrames, "FreeChatEmotes")
        local bg = emoteMenu:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(unpack(C.bg))
        local top = emoteMenu:CreateTexture(nil, "BORDER"); top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetColorTexture(unpack(C.accent))
        for i, e in ipairs(EMOTES) do
            local b = CreateFrame("Button", nil, emoteMenu); b:SetSize(122, 20); b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 20)
            local hl = b:CreateTexture(nil, "BACKGROUND"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.06); hl:Hide()
            local t = b:CreateFontString(nil, "OVERLAY"); UI.SetFont(t, 12); t:SetPoint("LEFT", 8, 0); t:SetText(e[2]); t:SetTextColor(unpack(C.text))
            b:SetScript("OnEnter", function() hl:Show() end); b:SetScript("OnLeave", function() hl:Hide() end)
            b:SetScript("OnClick", function() emoteMenu:Hide(); if DoEmote then pcall(DoEmote, e[1]) end end)
        end
        emoteMenu:SetScript("OnUpdate", function(self)
            if not self:IsMouseOver(40, -40, -40, 40) and not (self.anchor and self.anchor:IsMouseOver()) then
                self.left = (self.left or 0) + 1
                if self.left > 60 then self:Hide() end
            else self.left = 0 end
        end)
    end
    emoteMenu.anchor = anchor; emoteMenu.left = 0
    emoteMenu:ClearAllPoints(); emoteMenu:SetPoint("BOTTOMLEFT", anchor, "TOPRIGHT", 2, 0)
    emoteMenu:SetShown(not emoteMenu:IsShown())
end

local function Locked()
    local cf = ChatFrame1
    return cf and cf.isLocked and true or false
end

local ACTION = {
    friends = function() if ToggleFriendsFrame then ToggleFriendsFrame() elseif FriendsFrame then ToggleFrame(FriendsFrame) end end,
    channels = function()
        if ToggleChannelFrame then ToggleChannelFrame()
        elseif ChannelFrame then if ChannelFrame:IsShown() then HideUIPanel(ChannelFrame) else ShowUIPanel(ChannelFrame) end
        else ns.Print("this client has no channel window.") end
    end,
    voice = function()
        local V = C_VoiceChat
        if V and V.IsMuted and V.SetMuted then V.SetMuted(not V.IsMuted())
        elseif V and V.ToggleMuted then V.ToggleMuted()
        else ns.Print("voice chat is not available.") end
    end,
    emote = function(self) ShowEmotes(self) end,
    copy = function() if ns.CopyFrame then ns.CopyFrame(Host()) end end,
    search = function() if ns.SearchFrame then ns.SearchFrame(Host()) end end,
    settings = function() if ns.Toggle then ns.Toggle() end end,
    bottom = function()
        local cf = Host()
        local view = cf and ((ns.DisplayFor and ns.DisplayFor(cf)) or cf)
        if view and view.ScrollToBottom then view:ScrollToBottom() end
        if ns.PillReset then ns.PillReset(cf) end
    end,
    lock = function()
        if InCombatLockdown() then ns.Print("not during a fight.") return end
        local lock = not Locked()
        for _, cf in ipairs(ns.ChatFrames()) do if FCF_SetLocked then pcall(FCF_SetLocked, cf, lock) end end
        ns.Print(lock and "chat windows locked." or "chat windows unlocked.")
    end,
    rolls = function() if ns.ShowRolls then ns.ShowRolls(true) end end,
    mentions = function() if ns.ShowMentions then ns.ShowMentions() end end,
}

local function FriendsOnline()
    local n = 0
    if C_FriendList and C_FriendList.GetNumOnlineFriends then
        local ok, v = pcall(C_FriendList.GetNumOnlineFriends); if ok and type(v) == "number" then n = n + v end
    end
    if BNGetNumFriends then
        local ok, _, on = pcall(BNGetNumFriends); if ok and type(on) == "number" then n = n + on end
    end
    return n
end

-- ------------------------------------------------------------ the bar
local bar
local buttons = {}

local function Paint(b, hover)
    local c = hover and C.accent or C.dim
    if b.id == "lock" and Locked() then c = C.accent end
    b.icon:SetVertexColor(c[1], c[2], c[3], 1)
    b.bg:SetVertexColor(1, 1, 1, hover and 0.08 or 0)
end

local function MakeButton(id)
    local b = CreateFrame("Button", nil, bar)
    b.id = id
    b:SetSize(SIZE, SIZE)
    b.bg = b:CreateTexture(nil, "BACKGROUND"); b.bg:SetAllPoints(); b.bg:SetTexture("Interface\\Buttons\\WHITE8x8")
    b.base = b:CreateTexture(nil, "BACKGROUND", nil, -1); b.base:SetAllPoints(); b.base:SetColorTexture(C.bg[1], C.bg[2], C.bg[3], 0.8)
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetTexture(ICONS .. id); b.icon:SetSize(SIZE - 8, SIZE - 8); b.icon:SetPoint("CENTER")
    b.count = b:CreateFontString(nil, "OVERLAY"); UI.SetFont(b.count, 10, "OUTLINE"); b.count:SetPoint("TOPRIGHT", 3, 3)
    b.count:SetTextColor(unpack(C.accent))
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnEnter", function(self)
        Paint(self, true)
        local d = ns.BUTTONS[id]
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(d.label, 1, 1, 1)
        GameTooltip:AddLine(d.tip, 0.7, 0.71, 0.75, true)
        if id == "friends" then GameTooltip:AddLine(FriendsOnline() .. " online", 1, 0.54, 0.24) end
        if ns.P().buttons.pos == "FREE" then GameTooltip:AddLine("Shift+drag: move the bar", 0.5, 0.52, 0.56) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) Paint(self, false); GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self, button)
        if button == "RightButton" then if ns.Toggle then ns.Toggle() end return end
        ns.Safe("button " .. id, ACTION[id], self)
    end)
    b:SetScript("OnDragStart", function()
        if ns.P().buttons.pos == "FREE" and IsShiftKeyDown() then bar:StartMoving() end
    end)
    b:SetScript("OnDragStop", function()
        bar:StopMovingOrSizing()
        if ns.P().buttons.pos == "FREE" then
            ns.P().buttons.free = { math.floor(bar:GetLeft() + 0.5), math.floor(bar:GetTop() + 0.5) }
        end
    end)
    Paint(b, false)
    return b
end

-- room the bar takes in the tab row or next to the edit box (used by the ledger and the edit box)
function ns.ButtonsReserve(cf, where)
    if not bar or not bar:IsShown() or ns.buttonsHost ~= cf then return 0 end
    local pos = ns.P().buttons.pos
    if where == pos then return bar:GetWidth() + 6 end
    return 0
end
function ns.ButtonsHover(cf)
    return bar and bar:IsShown() and ns.buttonsHost == cf and bar:IsMouseOver(4, -4, -4, 4) or false
end

local function Layout()
    if not bar then return end
    local p = ns.P()
    local cfg = p.buttons
    local ids = ns.ButtonsShown(cfg)
    for _, b in pairs(buttons) do b:Hide() end
    local anchorPoint, relPoint, x, y, vertical = ns.ButtonsAnchor(cfg.pos)
    if cfg.pos == "FREE" then vertical = false end
    for i, id in ipairs(ids) do
        local b = buttons[id] or MakeButton(id)
        buttons[id] = b
        b:ClearAllPoints()
        if vertical then b:SetPoint("TOP", bar, "TOP", 0, -(i - 1) * (SIZE + GAP))
        else b:SetPoint("LEFT", bar, "LEFT", (i - 1) * (SIZE + GAP), 0) end
        b:Show()
    end
    local n = math.max(1, #ids)
    if vertical then bar:SetSize(SIZE, n * (SIZE + GAP) - GAP) else bar:SetSize(n * (SIZE + GAP) - GAP, SIZE) end
    bar.count = #ids
    bar.anchorKey = nil
end
ns.ButtonsLayout = Layout

-- which window carries the bar: the shown window of the dock (window 1's place), else window 1
local function FindHost()
    local cf1 = ChatFrame1
    if cf1 and cf1:IsVisible() then return cf1 end
    if FCFDock_GetSelectedWindow and GENERAL_CHAT_DOCK then
        local ok, cf = pcall(FCFDock_GetSelectedWindow, GENERAL_CHAT_DOCK)
        if ok and cf and ns.IsPermanent(cf) then return cf end
    end
    return cf1
end

local function GameButtons(hide)
    local names = { "ChatFrame1ButtonFrame", "QuickJoinToastButton", "FriendsMicroButton", "ChatFrameChannelButton",
                    "ChatFrameMenuButton", "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton", "TextToSpeechButtonFrame" }
    for _, n in ipairs(names) do
        local w = _G[n]
        if type(w) == "table" and w.SetAlpha then
            if hide then
                ns.HoldAlpha(w, 0)
                if w.EnableMouse then pcall(w.EnableMouse, w, false) end
            elseif ns.HoldAlpha then
                ns.HoldAlpha(w, nil); w:SetAlpha(1)
                if w.EnableMouse then pcall(w.EnableMouse, w, true) end
            end
        end
    end
end

local fade = { a = 0, last = 0 }
local function Pass(el)
    local p = ns.P()
    local cfg = p.buttons
    if not p.look.skin or cfg.mode == "NEVER" or (bar.count or 0) == 0 then bar:Hide(); return end
    local host = FindHost()
    ns.buttonsHost = host
    if not host then bar:Hide(); return end
    -- placement
    local key = tostring(host) .. cfg.pos .. (cfg.free and (cfg.free[1] .. ":" .. cfg.free[2]) or "")
    if bar.anchorKey ~= key and not bar.moving then
        bar.anchorKey = key
        bar:ClearAllPoints()
        if cfg.pos == "FREE" then
            local f = cfg.free
            if f then bar:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", f[1], f[2])
            else bar:SetPoint("BOTTOMLEFT", host, "TOPLEFT", 0, TAB_ROOM + 6) end
        else
            local a, r, x, y = ns.ButtonsAnchor(cfg.pos)
            if cfg.pos == "BOTTOM" then
                -- next to the edit box: same row, at the right end of the window
                bar:SetPoint("TOPRIGHT", host, "BOTTOMRIGHT", 4, -4)
            else bar:SetPoint(a, host, r, x, y) end
        end
    end
    bar:Show()
    -- visibility
    local want = 1
    if cfg.mode == "HOVER" then
        local st = ns.SkinState and ns.SkinState[host]
        local hover = (st and st.hover) or bar:IsMouseOver(6, -6, -6, 6) or (emoteMenu and emoteMenu:IsShown())
        local now = GetTime()
        if hover then fade.last = now end
        want = (now - fade.last < 2) and 1 or 0
    end
    if fade.a ~= want then
        fade.a = want > fade.a and math.min(want, fade.a + el * 6) or math.max(want, fade.a - el * 3)
        bar:SetAlpha(fade.a)
    end
    bar:EnableMouse(false)
    for id, b in pairs(buttons) do
        if b:IsShown() then b:EnableMouse(fade.a > 0.05) end
        if id == "friends" and b:IsShown() then
            bar.tick = (bar.tick or 0) + el
            if bar.tick > 3 or not bar.counted then
                bar.tick, bar.counted = 0, true
                local n = FriendsOnline()
                b.count:SetText(n > 0 and n or "")
            end
        end
        if id == "lock" and b:IsShown() then Paint(b, b:IsMouseOver()) end
    end
end

function ns.ApplyButtons()
    if not bar then return end
    Layout()
    GameButtons(ns.P().look.skin)
end

ns.Module("buttons", function()
    bar = CreateFrame("Frame", "FreeChatButtons", UIParent)
    bar:SetFrameStrata("MEDIUM"); bar:SetFrameLevel(20)
    bar:SetMovable(true); bar:SetClampedToScreen(true)
    bar:SetAlpha(0)
    ns.ApplyButtons()
    local acc = 0
    bar:SetScript("OnUpdate", nil)
    local driver = CreateFrame("Frame")
    driver:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.05 then return end
        ns.Safe("buttons pass", Pass, acc)
        acc = 0
    end)
    ns.OnSetting(function() ns.Safe("buttons", ns.ApplyButtons) end)
    ns.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(1, function() ns.Safe("buttons", ns.ApplyButtons) end) end)
end)
