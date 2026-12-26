-- Free Chat - the text drawn by Free Chat itself ("display", 0.6, off by default).
--
-- What the game's windows cannot do: an aligned time column you can click to copy a line, short channel names
-- ([2. Trade] -> [T]), spacing between lines, hiding the lines printed by chosen addons.
--
-- How (the EllesmereUI way, see plan-freechat-suite.md 3.1 "layer B"): the game's windows keep receiving and
-- handling every message. A post-hook on their AddMessage (body touches only our frames) copies each line, formatted,
-- into our own text frame laid over the window. The game's text is held at alpha 0 (its FontStringContainer, never
-- hidden or replaced). Links in our text are clicked through the game's SetItemRef.
--
-- Chat lockdown (raid encounters, challenge modes, PvP matches): messages may be secret and must not be read. While
-- the chat is locked our layer steps aside and the game's text shows again; when it ends, our text is rebuilt from
-- the game's window (lines that are not secret).

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local LFM = LibStub("LibFreeMedia-1.0", true)

-- ------------------------------------------------------------ pure helpers (tested)
local SHORT = {
    General = "G", Trade = "T", LocalDefense = "LD", WorldDefense = "WD", LookingForGroup = "LFG",
    GuildRecruitment = "GR", Services = "SV", Newcomers = "N",
}
local KIND_SHORT = {
    Guild = "GU", Officer = "O", Party = "P", ["Party Leader"] = "PL", Raid = "R", ["Raid Leader"] = "RL",
    ["Raid Warning"] = "RW", Instance = "I", ["Instance Leader"] = "IL",
}
-- qualifiers in brackets after a channel name: Trade (Local) -> T-L
local QUAL = { Local = "L" }
-- style: NONE | NUMBER | SHORT
-- "[3. Trade - English 2]" -> [T], "[6. Trade (Local) - Orgrimmar]" -> [T-L], "[2. General - Orgrimmar]" -> [G]
-- (the zone or language after " - " is dropped); a name not in SHORT keeps its number.
function ns.ShortChannels(text, style)
    if style == "NONE" or type(text) ~= "string" then return text end
    local function Short(num, name)
        if style == "NUMBER" then return num end
        local main = name:match("^(.-)%s+%-%s+.+$") or name      -- drop " - Zone" / " - English 2"
        local base, qual = main:match("^(.-)%s*%(([^%)]*)%)%s*$")
        base = base or main
        base = base:gsub("%s+$", "")
        local s = SHORT[(base:gsub("%s", ""))]
        if not s then return num end
        if qual and qual ~= "" then s = s .. "-" .. (QUAL[qual] or qual:sub(1, 1):upper()) end
        return s
    end
    -- numbered channels, written as channel links by the game
    text = text:gsub("(|Hchannel:[^|]*|h)%[(%d+)%. ([^%]]-)%](|h)", function(open, num, name, close)
        return open .. "[" .. Short(num, name) .. "]" .. close
    end)
    -- the same without the link (a copied or re-printed line)
    text = text:gsub("%[(%d+)%. ([^%]]-)%]", function(num, name)
        return "[" .. Short(num, name) .. "]"
    end)
    -- guild, party, raid... (the game writes them as channel links too)
    text = text:gsub("(|Hchannel:[^|]*|h)%[([%a ]+)%](|h)", function(open, kind, close)
        local s = KIND_SHORT[kind]
        if s then return open .. "[" .. s .. "]" .. close end
    end)
    return text
end

-- Say and yell lines have no [channel] in the game's text: with the short names on, they get [S] and [Y] in front.
-- Every short name is unique: S Say, Y Yell, SV Services, G General, GU Guild, P Party, PL Party leader, R Raid...
local function SayTag(tag)
    return function(ctx)
        if not ns.P().nativeShort or type(ctx.msg) ~= "string" then return end
        ctx.msg = "[" .. tag .. "] " .. ctx.msg
    end
end
ns.AddRewriter({ "CHAT_MSG_SAY" }, SayTag("S"), 90)
ns.AddRewriter({ "CHAT_MSG_YELL" }, SayTag("Y"), 90)

-- the name of the addon that printed a line, from a debug stack (Interface/AddOns/<Name>/...)
function ns.AddonFromStack(stack)
    if type(stack) ~= "string" then return nil end
    for name in stack:gmatch("[Ii]nterface[/\\][Aa]dd[Oo]ns[/\\]([^/\\]+)[/\\]") do
        if name ~= ADDON and not name:match("^Blizzard_") then return name end
    end
end
-- "Details, DBM" -> { details = true, dbm = true }
function ns.WordSet(s)
    local t = {}
    for w in (s or ""):gmatch("[^,]+") do
        w = w:gsub("^%s+", ""):gsub("%s+$", ""):lower()
        if w ~= "" then t[w] = true end
    end
    return t
end
function ns.AddonHidden(addon, set)
    if not addon then return false end
    local a = addon:lower()
    for w in pairs(set) do if a == w or a:find(w, 1, true) == 1 then return true end end
    return false
end

-- the time column: "14:02 │ " (as a link when clickable)
function ns.TimePrefix(stamp, id, fmt, clickable)
    local t = stamp and date(fmt or "%H:%M", stamp) or "--:--"
    local body = "|cff80838f" .. t .. "|r"
    if clickable and id then body = "|Haddon:FreeChat:line:" .. id .. "|h" .. body .. "|h" end
    return body .. " |cff3a3d44\226\148\130|r "
end

-- ------------------------------------------------------------ state
local D = {}                         -- cf -> { f = our frame, held = bool }
local lines, lineOrder, nextId = {}, {}, 0      -- id -> plain text, for "click the time to copy"
local active = false                 -- our text is showing (not off, not locked)

local function Keep(text)
    nextId = nextId + 1
    lines[nextId] = text
    lineOrder[#lineOrder + 1] = nextId
    if #lineOrder > 2000 then for _ = 1, 500 do lines[table.remove(lineOrder, 1)] = nil end end
    return nextId
end

local function IsCombatLog(cf)
    return cf == ChatFrame2 or (COMBATLOG and cf == COMBATLOG) or (cf.GetName and cf:GetName() == "ChatFrame2")
end

local function Container(cf)
    local c = cf.FontStringContainer
    return type(c) == "table" and c.SetAlpha and c or nil
end

function ns.DisplayFor(cf)
    local d = D[cf]
    return (active and d and d.f and d.f:IsShown()) and d.f or nil
end

-- ------------------------------------------------------------ our text frame
local function Style(cf, f)
    local p = ns.P()
    local size = tonumber(ns.WinGet and ns.WinGet(cf, "fontSize")) or 14
    local outline = (ns.WinGet and ns.WinGet(cf, "outline")) or "NONE"
    if LFM then LFM:SetFont(f, p.font or "ARIALN", size, outline) else f:SetFont("Fonts\\ARIALN.TTF", size, "") end
    if outline == "NONE" then f:SetShadowColor(0, 0, 0, 1); f:SetShadowOffset(1, -1) else f:SetShadowOffset(0, 0) end
    if f.SetSpacing then f:SetSpacing(tonumber(p.display.spacing) or 2) end
    local fade = tonumber(ns.WinGet and ns.WinGet(cf, "fade")) or 0
    f:SetFading(fade > 0)
    if fade > 0 then f:SetTimeVisible(fade) end
end

local function Build(cf)
    local f = CreateFrame("ScrollingMessageFrame", nil, UIParent)
    f:SetFrameStrata(cf:GetFrameStrata() or "LOW")
    f:SetFrameLevel((cf:GetFrameLevel() or 1) + 4)
    f:SetAllPoints(cf)
    f:SetJustifyH("LEFT")
    f:SetMaxLines(1000)
    if f.SetIndentedWordWrap then f:SetIndentedWordWrap(true) end
    -- new lines at the bottom (the default; the constant's form changed between clients)
    if SCROLLING_MESSAGE_FRAME_INSERT_MODE_BOTTOM then pcall(f.SetInsertMode, f, SCROLLING_MESSAGE_FRAME_INSERT_MODE_BOTTOM) end
    if f.SetHyperlinksEnabled then f:SetHyperlinksEnabled(true) end
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:SetScript("OnHyperlinkClick", function(self, link, text, button)
        if type(link) ~= "string" then return end
        local id = tonumber(link:match("^addon:FreeChat:line:(%d+)$") or "")
        if id then
            if lines[id] and ns.ShowCopy then ns.ShowCopy(lines[id], "Chat line") end
            return
        end
        -- the game's own handling (items, spells, players, channels, our other addon links)
        if SetItemRef then ns.Safe("display link", SetItemRef, link, text, button, cf) end
        if link:match("^player") or link:match("^BNplayer") then if ns.AfterRisky then ns.AfterRisky("name click") end end
    end)
    f:SetScript("OnHyperlinkEnter", function(self, link, text)
        for _, fn in ipairs(ns.hyperEnter or {}) do ns.Safe("display enter", fn, self, link, text) end
    end)
    f:SetScript("OnHyperlinkLeave", function(self, ...)
        for _, fn in ipairs(ns.hyperLeave or {}) do ns.Safe("display leave", fn, self, ...) end
    end)
    f:SetScript("OnMouseWheel", function(self, delta)
        if IsShiftKeyDown() then if delta > 0 then self:ScrollToTop() else self:ScrollToBottom() end return end
        local n = IsControlKeyDown() and 10 or math.max(1, math.floor(tonumber(ns.P().wheelLines) or 3))
        for _ = 1, n do if delta > 0 then self:ScrollUp() else self:ScrollDown() end end
    end)
    f:Hide()
    Style(cf, f)
    return f
end

local function Format(text, stamp)
    local p = ns.P().display
    text = ns.ShortChannels(text, p.channels)
    if p.timeColumn then
        local id = Keep(ns.PlainText and ns.PlainText(text) or text)
        text = ns.TimePrefix(stamp, id, p.timeFormat, p.clickTime) .. text
    end
    return text
end

-- refill our frame from the game's window (lines that are not secret; their time is unknown)
local function Rebuild(cf)
    local d = D[cf]
    if not d then return end
    d.f:Clear()
    if not (cf.GetNumMessages and cf.GetMessageInfo) then return end
    local n = cf:GetNumMessages() or 0
    for i = math.max(1, n - 400), n do
        local ok, text, r, g, b = pcall(cf.GetMessageInfo, cf, i)
        if ok and ns.Str(text) and not ns.IsSecret(r) then d.f:AddMessage(Format(text, nil), r or 1, g or 1, b or 1) end
    end
end

local hidden = {}
local function OnAdd(cf, text, r, g, b)
    local d = D[cf]
    if not (d and active) then return end
    if ns.IsSecret(text) or type(text) ~= "string" then return end
    if ns.IsSecret(r) or ns.IsSecret(g) or ns.IsSecret(b) then r, g, b = 1, 1, 1 end
    -- lines printed by addons you chose to hide
    if next(hidden) and debugstack then
        local addon = ns.AddonFromStack(debugstack(3, 12, 0))
        if ns.AddonHidden(addon, hidden) then return end
    end
    d.f:AddMessage(Format(text, time()), r or 1, g or 1, b or 1)
end

-- ------------------------------------------------------------ side tabs (tabs = SIDE, needs this layer)
local SIDE_W = 74
local side
local function DockFrames()
    local list = {}
    if FCFDock_GetChatFrames and GENERAL_CHAT_DOCK then
        local ok, t = pcall(FCFDock_GetChatFrames, GENERAL_CHAT_DOCK)
        if ok and type(t) == "table" then for _, cf in ipairs(t) do if ns.IsPermanent(cf) then list[#list + 1] = cf end end end
    end
    return list
end
function ns.SideTabsOn(cf)
    return active and cf and cf.isDocked and ns.WinGet and ns.WinGet(cf, "tabs") == "SIDE" or false
end
local function SideTabs()
    local host
    for _, cf in ipairs(DockFrames()) do if cf:IsVisible() then host = cf end end
    if not (host and ns.SideTabsOn(host)) then if side then side:Hide() end return end
    if not side then
        side = CreateFrame("Frame", "FreeChatSideTabs", UIParent)
        side.buttons = {}
        local line = side:CreateTexture(nil, "BORDER"); line:SetWidth(1); line:SetPoint("TOPRIGHT"); line:SetPoint("BOTTOMRIGHT")
        line:SetColorTexture(1, 1, 1, 0.07)
    end
    side:SetFrameStrata(host:GetFrameStrata() or "LOW"); side:SetFrameLevel((host:GetFrameLevel() or 1) + 5)
    side:ClearAllPoints(); side:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0); side:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 0, 0); side:SetWidth(SIDE_W - 4)
    local list = DockFrames()
    for i, cf in ipairs(list) do
        local b = side.buttons[i]
        if not b then
            b = CreateFrame("Button", nil, side); b:SetSize(SIDE_W - 6, 22)
            b.sel = b:CreateTexture(nil, "ARTWORK"); b.sel:SetWidth(2); b.sel:SetPoint("TOPLEFT"); b.sel:SetPoint("BOTTOMLEFT"); b.sel:SetColorTexture(unpack(C.accent))
            b.hl = b:CreateTexture(nil, "BACKGROUND"); b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 1, 1, 0.05); b.hl:Hide()
            b.t = b:CreateFontString(nil, "OVERLAY"); UI.SetFont(b.t, 12); b.t:SetPoint("LEFT", 8, 0); b.t:SetPoint("RIGHT", -18, 0); b.t:SetJustifyH("LEFT"); b.t:SetWordWrap(false)
            b.n = b:CreateFontString(nil, "OVERLAY"); UI.SetFont(b.n, 10); b.n:SetPoint("RIGHT", -2, 0)
            b:SetScript("OnEnter", function(self) self.hl:Show() end)
            b:SetScript("OnLeave", function(self) self.hl:Hide() end)
            b:SetScript("OnClick", function(self) if self.cf and FCFDock_SelectWindow then pcall(FCFDock_SelectWindow, GENERAL_CHAT_DOCK, self.cf) end end)
            side.buttons[i] = b
        end
        b.cf = cf
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", side, "TOPLEFT", 0, -(i - 1) * 24)
        local sel = cf == host
        b.sel:SetShown(sel)
        b.t:SetText(ns.WinName(cf) or "?"); b.t:SetTextColor(unpack(sel and C.text or C.dim))
        local st = ns.SkinState and ns.SkinState[cf]
        local un = st and st.unread or 0
        b.n:SetText(un > 0 and ("|cffff8a3d" .. math.min(un, 99) .. "|r") or "")
        b:Show()
    end
    for i = #list + 1, #side.buttons do side.buttons[i]:Hide() end
    side:Show()
end

-- ------------------------------------------------------------ turning it on and off
local savedTs
local function HoldGameText(cf, on)
    local c = Container(cf)
    if not c then return false end
    if ns.HoldAlpha then ns.HoldAlpha(c, on and 0 or nil) end
    if not on then c:SetAlpha(1) end
    return true
end

local function SetActive(on)
    if on == active then return end
    active = on
    for cf, d in pairs(D) do
        HoldGameText(cf, on)
        if on then Rebuild(cf) else d.f:Hide() end
    end
end

function ns.ApplyDisplay()
    local p = ns.P()
    local want = p.display.on and p.look.skin
    hidden = ns.WordSet(p.display.hideAddons)
    if want then
        for _, cf in ipairs(ns.ChatFrames()) do
            if not IsCombatLog(cf) and not D[cf] then
                if not Container(cf) then
                    if not ns.displayWarned then ns.displayWarned = true; ns.Print("this client's chat windows cannot be drawn by Free Chat (no text container): the game draws them.") end
                else
                    D[cf] = { f = Build(cf) }
                    hooksecurefunc(cf, "AddMessage", function(self, text, r, g, b) OnAdd(self, text, r, g, b) end)
                end
            end
        end
        for cf, d in pairs(D) do Style(cf, d.f) end
        -- the time column replaces the game's timestamps (put back when the display is switched off)
        if p.display.timeColumn and GetCVar and SetCVar then
            local ts = GetCVar("showTimestamps")
            if ts and ts ~= "none" then p.display.savedTs = ts; pcall(SetCVar, "showTimestamps", "none") end
        end
        if not ns.InLockdown() and ns.Allowed("display") then
            if active then for cf in pairs(D) do Rebuild(cf) end else SetActive(true) end
        end
    else
        SetActive(false)
        if p.display.savedTs and SetCVar then pcall(SetCVar, "showTimestamps", p.display.savedTs); p.display.savedTs = nil end
    end
end

ns.Module("display", function()
    ns.Safe("display", ns.ApplyDisplay)
    local driver = CreateFrame("Frame")
    local acc = 0
    driver:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.1 then return end
        acc = 0
        local p = ns.P()
        if not (p.display.on and p.look.skin) then if side then side:Hide() end return end
        -- chat lockdown: step aside; after it, come back with the game's lines
        local locked = ns.InLockdown() or not ns.Allowed("display")
        if locked and active then SetActive(false)
        elseif not locked and not active then SetActive(true) end
        for cf, d in pairs(D) do
            d.f:SetShown(active and cf:IsVisible() and true or false)
            -- room for the side tabs
            local inset = ns.SideTabsOn(cf) and SIDE_W or 0
            if d.inset ~= inset then
                d.inset = inset
                d.f:ClearAllPoints(); d.f:SetPoint("TOPLEFT", cf, "TOPLEFT", inset, 0); d.f:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", 0, 0)
            end
        end
        ns.Safe("side tabs", SideTabs)
    end)
    ns.OnSetting(function() ns.Safe("display", ns.ApplyDisplay) end)
end)

-- ------------------------------------------------------------ short names in the game's own windows
-- The channel prefix ("[3. Trade]") is written by the game before the line reaches AddMessage, and a message filter
-- cannot change it. So the names are shortened on screen only: each time the game has redrawn a chat window it runs
-- the callbacks given to AddOnDisplayRefreshedCallback, and ours rewrites the text of the visible lines. The game's
-- own lines are not changed. Secret lines are left alone.
--
-- NEVER replace cf.AddMessage (done until 0.9.0): the game then runs the rest of its own code as Free Chat after each
-- line. In a battleground the player names are secret, so BattlegroundChatFilters could not empty its list of
-- arrivals and printed "7 players have joined the battle." on every frame, without end.
function ns.NativeShortOn()
    local p = ns.P()
    return p.nativeShort and not p.display.on and true or false
end
local function ShortenVisible(cf)
    if not ns.NativeShortOn() or type(cf.visibleLines) ~= "table" then return end
    for _, line in ipairs(cf.visibleLines) do
        local text = line:GetText()
        if not ns.IsSecret(text) and type(text) == "string" then
            local short = ns.ShortChannels(text, "SHORT")
            if short ~= text then line:SetText(short) end
        end
    end
end
local nativeHooked = setmetatable({}, { __mode = "k" })
function ns.InstallNativeShort()
    for _, cf in ipairs(ns.ChatFrames() or {}) do
        if not nativeHooked[cf] and type(cf.AddOnDisplayRefreshedCallback) == "function" then
            nativeHooked[cf] = true
            cf:AddOnDisplayRefreshedCallback(function(self) ns.Safe("native short", ShortenVisible, self) end)
        end
        -- redraw: the lines already there follow the setting
        if cf.MarkDisplayDirty then cf:MarkDisplayDirty() end
    end
end
ns.On("PLAYER_LOGIN", function() ns.Safe("native short", ns.InstallNativeShort) end)
ns.OnSetting(function() ns.Safe("native short", ns.InstallNativeShort) end)
