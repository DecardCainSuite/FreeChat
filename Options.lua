-- Free Chat - options window (LibFreeUI): free-standing (/fchat) or inside Free Hub.
-- Tabs: Chat, Look, Buttons, Edit box, Windows, Channels, Extras, Gains, Mentions, Profiles.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local kit = UI:New({ name = "FreeChatOptions", title = "Free Chat", sub = "Chat", addon = ADDON,
                     icon = MEDIA .. "icon", circle = MEDIA .. "circle", shadow = MEDIA .. "shadow", w = 960, h = 720 })
kit.o.tabs = { { "chat", "Chat" }, { "look", "Look" }, { "buttons", "Buttons" }, { "editbox", "Edit box" }, { "windows", "Windows" },
               { "channels", "Channels" }, { "extras", "Extras" }, { "gains", "Gains" }, { "mentions", "Mentions" }, { "profiles", "Profiles" } }
ns.kit = kit

local function P() return ns.P() end
local function Set(key) return function(v) P()[key] = v; ns.Changed(); kit:Refresh() end end
local function Get(key) return function() return P()[key] end end

local function Build()
    local pages = kit:Build()
    local frame = kit.frame
    local LX, RX, COLW = kit.LX, kit.RX, kit.COLW

    -- ======================================================= chat
    local p = pages.chat
    kit:Caption(p, "Links", LX, 0)
    kit:SwitchRow(p, "Clickable web addresses", LX, kit:Y(1), COLW, Get("urls"), Set("urls"))
    kit:SwitchRow(p, "Show link tooltips on hover", LX, kit:Y(2), COLW, Get("hoverTips"), Set("hoverTips"))
    kit:SwitchRow(p, "Alt-click a name to invite, Ctrl-click to copy it", LX, kit:Y(3), COLW, Get("nameClicks"), Set("nameClicks"))
    kit:Hint(p, "A web address opens a box to copy it (the game cannot open a browser). Every chat window has a small \"C\" button in its corner to copy its text.", LX, kit:Y(4) + 4, COLW)
    kit:Caption(p, "Cleaning", LX, kit:Y(6))
    kit:SwitchRow(p, "Drop empty system lines", LX, kit:Y(7), COLW, Get("dropEmptySystem"), Set("dropEmptySystem"))
    kit:SwitchRow(p, "Show repeated messages once", LX, kit:Y(8), COLW, Get("spamThrottle"), Set("spamThrottle"))
    kit:SliderRow(p, "Repeat window (seconds)", LX, kit:Y(9), COLW, Get("spamWindow"), function(v) P().spamWindow = math.floor(v) end,
        { lo = 5, hi = 120, step = 5, min = 5, max = 600 })

    kit:Caption(p, "Typing", RX, 0)
    kit:SwitchRow(p, "Up / Down bring back what you sent", RX, kit:Y(1), COLW, Get("history"), Set("history"))
    kit:SliderRow(p, "Lines kept", RX, kit:Y(2), COLW, Get("historySize"), function(v) P().historySize = math.floor(v) end,
        { lo = 20, hi = 500, step = 10, min = 10, max = 1000 })
    kit:SwitchRow(p, "Reply bar above the typing box", RX, kit:Y(3), COLW, Get("replyBar"), Set("replyBar"))
    kit:SliderRow(p, "People on the reply bar", RX, kit:Y(4), COLW, Get("replyChips"), function(v) P().replyChips = math.floor(v); ns.Changed() end,
        { lo = 1, hi = 5, step = 1, min = 1, max = 5 })
    kit:Hint(p, "The reply bar shows the last people who whispered you; click one to answer, even when the name has a space. Alt+Up / Alt+Down keep the game's own recall.", RX, kit:Y(5) + 4, COLW)
    kit:Caption(p, "Rolls", RX, kit:Y(7))
    kit:SwitchRow(p, "Track /roll results", RX, kit:Y(8), COLW, Get("rolls"), Set("rolls"))
    kit:SwitchRow(p, "Open the roll table in a group", RX, kit:Y(9), COLW, Get("rollsAutoShow"), Set("rollsAutoShow"))
    kit:SwitchRow(p, "Sum up whispers missed in a fight", RX, kit:Y(10), COLW, Get("inbox"), Set("inbox"))
    kit:SwitchRow(p, "[Whisper] link on group-search posts", RX, kit:Y(11), COLW, Get("lfgLinks"), Set("lfgLinks"))

    kit:Caption(p, "Names", LX, kit:Y(10))
    kit:SwitchRow(p, "Names in class colour inside messages", LX, kit:Y(11), COLW, Get("classColorsInText"), Set("classColorsInText"))
    kit:SwitchRow(p, "Card on hover: rank, note, main, last lines", LX, kit:Y(12), COLW, Get("nameHover"), Set("nameHover"))

    -- ======================================================= gains
    local g = pages.gains
    local function GG(key) return function() return P().gains[key] end end
    local function GS(key) return function(v) P().gains[key] = v; kit:Refresh() end end
    kit:Caption(g, "Short lines", LX, 0)
    kit:SwitchRow(g, "Your loot  (+ [Item] x3)", LX, kit:Y(1), COLW, GG("loot"), GS("loot"))
    kit:SwitchRow(g, "Others' loot (dimmed)", LX, kit:Y(2), COLW, GG("lootOthers"), GS("lootOthers"))
    kit:SwitchRow(g, "Money", LX, kit:Y(3), COLW, GG("money"), GS("money"))
    kit:SwitchRow(g, "Currencies", LX, kit:Y(4), COLW, GG("currency"), GS("currency"))
    kit:SwitchRow(g, "Experience", LX, kit:Y(5), COLW, GG("xp"), GS("xp"))
    kit:SwitchRow(g, "Reputation", LX, kit:Y(6), COLW, GG("rep"), GS("rep"))
    kit:SwitchRow(g, "Skills", LX, kit:Y(7), COLW, GG("skill"), GS("skill"))
    kit:SwitchRow(g, "Quest rewards", LX, kit:Y(8), COLW, GG("quest"), GS("quest"))
    kit:Caption(g, "Session ledger", RX, 0)
    kit:SwitchRow(g, "Session bar above a chat window", RX, kit:Y(1), COLW, Get("ledger"), Set("ledger"))
    kit:Dropdown(g, "Window", RX, kit:Y(2), COLW, function()
        local items = { { key = "AUTO", label = "Automatic (Gains, else the loot window)" } }
        for _, n in ipairs(ns.ChatWindowNames and ns.ChatWindowNames() or {}) do items[#items + 1] = { key = n, label = n } end
        return items
    end, function() return P().ledgerWindow or "AUTO" end, function(v) P().ledgerWindow = v; ns.Changed(); kit:Refresh() end)
    kit:Hint(g, "Gold and XP per hour, time to the next level, reputation and good items of this session, in the tab row of the window you choose. Hover it for details; right-click it twice to start a new session. A session starts when you log in (a /reload keeps it).", RX, kit:Y(3) + 4, COLW)
    local preview = kit:Text(g, 12, C.text); preview:SetPoint("TOPLEFT", RX, kit:Y(6)); preview:SetWidth(COLW); preview:SetJustifyH("LEFT")
    kit:OnRefresh(function()
        local s = ns.LedgerSession and ns.LedgerSession()
        preview:SetText(s and ("Now:  " .. ns.LedgerText(s, time() - s.start, nil)) or "")
    end)

    -- ======================================================= mentions
    local m = pages.mentions
    kit:Caption(m, "Mentions", LX, 0)
    kit:SwitchRow(m, "Highlight your name and words", LX, kit:Y(1), COLW, Get("mentions"), Set("mentions"))
    kit:SwitchRow(m, "Sound", LX, kit:Y(2), COLW, Get("mentionSound"), Set("mentionSound"))
    kit:SwitchRow(m, "Small message at the top of the screen", LX, kit:Y(3), COLW, Get("mentionToast"), Set("mentionToast"))
    kit:Label(m, "Your words", LX, kit:Y(4) - 5)
    local words = kit:InputBox(m, COLW - 120)
    words:SetPoint("TOPLEFT", LX + 120, kit:Y(4)); kit:Flow(words, "TOPLEFT", LX + 120, kit:Y(4), COLW - 120)
    words:SetScript("OnEnterPressed", function(self) P().mentionWords = self:GetText() or ""; self:ClearFocus(); ns.Changed() end)
    words:SetScript("OnEditFocusLost", function(self) P().mentionWords = self:GetText() or ""; ns.Changed() end)
    kit:OnRefresh(function() if not words:HasFocus() then words:SetText(P().mentionWords or "") end end)
    kit:Hint(m, "Separated by commas, e.g.  Cain, tank, Onyxia. Your name and the names of your other characters are always watched. Whispers are not counted as mentions.", LX, kit:Y(5) + 4, COLW)
    local bList = kit:Button(m, "Show mentions", 150, true, function() ns.ShowMentions() end)
    bList:SetPoint("TOPLEFT", RX, kit:Y(1)); kit:Flow(bList, "TOPLEFT", RX, kit:Y(1))
    local watched = kit:Text(m, 12, C.dim); watched:SetPoint("TOPLEFT", RX, kit:Y(2)); watched:SetWidth(COLW); watched:SetJustifyH("LEFT")
    kit:OnRefresh(function()
        local t = {}
        for _, w in ipairs(ns.MentionWords()) do t[#t + 1] = w.w end
        watched:SetText("Watched now: " .. (#t > 0 and table.concat(t, ", ") or "nothing"))
    end)

    -- ======================================================= look
    local L = pages.look
    local function LG(key) return function() return P().look[key] end end
    local function LS(key) return function(v) P().look[key] = v; ns.Changed(); kit:Refresh() end end
    kit:Caption(L, "Look", LX, 0)
    kit:SwitchRow(L, "Free Chat look (off = the game's own)", LX, kit:Y(1), COLW, LG("skin"), LS("skin"))
    kit:Label(L, "Background", LX, kit:Y(2) - 5)
    kit:Segmented(L, { { "BRAISE", "Braise" }, { "VERRE", "Glass" }, { "NONE", "None" } }, LX + 120, kit:Y(2), COLW - 120, LG("bg"), function(v)
        local look = P().look
        look.bg = v
        local pr = ns.LOOK_PRESET and ns.LOOK_PRESET[v]
        if pr then look.idle, look.hover = pr.idle, pr.hover end
        ns.Changed(); kit:Refresh()
    end)
    kit:SliderRow(L, "At rest (%)", LX, kit:Y(3), COLW, LG("idle"), function(v) P().look.idle = math.floor(v); ns.Changed() end, { lo = 0, hi = 100, step = 5, min = 0, max = 100 })
    kit:SliderRow(L, "Mouse over / typing (%)", LX, kit:Y(4), COLW, LG("hover"), function(v) P().look.hover = math.floor(v); ns.Changed() end, { lo = 0, hi = 100, step = 5, min = 0, max = 100 })
    kit:SwitchRow(L, "Text only during a fight", LX, kit:Y(5), COLW, LG("combatHide"), LS("combatHide"))
    kit:Label(L, "Tabs", LX, kit:Y(6) - 5)
    kit:Segmented(L, { { "ALWAYS", "Always" }, { "HOVER", "Hover" }, { "NEVER", "Never" }, { "SIDE", "Side" } }, LX + 120, kit:Y(6), COLW - 120, LG("tabs"), LS("tabs"))
    kit:SwitchRow(L, "Unread count on tabs", LX, kit:Y(7), COLW, LG("badges"), LS("badges"))
    kit:SwitchRow(L, "One background for windows side by side", LX, kit:Y(8), COLW, LG("strip"), LS("strip"))
    kit:Label(L, "Resize grips", LX, kit:Y(9) - 5)
    kit:Segmented(L, { { "HOVER", "Mouse over" }, { "ALWAYS", "Always" } }, LX + 120, kit:Y(9), COLW - 120, LG("grips"), LS("grips"))
    kit:Hint(L, "Braise: a graphite background that fades out at rest. Glass: text only, a light glass background when the mouse is over the window or you type. Each chat window can have its own settings (Windows tab).", LX, kit:Y(10) + 4, COLW)
    kit:Caption(L, "Text", RX, 0)
    kit:FontDropdown(L, "Font", RX, kit:Y(1), COLW, Get("font"), Set("font"))
    kit:SliderRow(L, "Size", RX, kit:Y(2), COLW, LG("fontSize"), function(v) P().look.fontSize = math.floor(v); ns.Changed() end, { lo = 10, hi = 22, step = 1, min = 8, max = 30 })
    kit:OutlineDropdown(L, "Outline", RX, kit:Y(3), COLW, LG("outline"), LS("outline"))
    kit:Dropdown(L, "Old lines fade", RX, kit:Y(4), COLW, { { key = 0, label = "Never" }, { key = 30, label = "After 30 s" }, { key = 60, label = "After 1 min" },
        { key = 120, label = "After 2 min" }, { key = 300, label = "After 5 min" } }, LG("fade"), LS("fade"))
    local function DG(key) return function() return P().display[key] end end
    local function DS(key) return function(v) P().display[key] = v; ns.Changed(); kit:Refresh() end end
    kit:Caption(L, "Text drawn by Free Chat (beta)", RX, kit:Y(6))
    kit:SwitchRow(L, "Free Chat draws the chat text", RX, kit:Y(7), COLW, DG("on"), DS("on"))
    kit:SwitchRow(L, "Time column", RX, kit:Y(8), COLW, DG("timeColumn"), DS("timeColumn"))
    kit:SwitchRow(L, "Click the time to copy the line", RX, kit:Y(9), COLW, DG("clickTime"), DS("clickTime"))
    kit:Dropdown(L, "Channel names", RX, kit:Y(10), COLW, { { key = "NONE", label = "[2. Trade]" }, { key = "NUMBER", label = "[2]" },
        { key = "SHORT", label = "[T], [G], [P]" } }, DG("channels"), DS("channels"))
    kit:SliderRow(L, "Space between lines", RX, kit:Y(11), COLW, DG("spacing"), function(v) P().display.spacing = math.floor(v); ns.Changed() end, { lo = 0, hi = 10, step = 1, min = 0, max = 20 })
    kit:Label(L, "Hide addons", RX, kit:Y(12) - 5)
    local ha = kit:InputBox(L, COLW - 120)
    ha:SetPoint("TOPLEFT", RX + 120, kit:Y(12)); kit:Flow(ha, "TOPLEFT", RX + 120, kit:Y(12), COLW - 120)
    ha:SetScript("OnEnterPressed", function(self) P().display.hideAddons = self:GetText() or ""; self:ClearFocus(); ns.Changed() end)
    ha:SetScript("OnEditFocusLost", function(self) P().display.hideAddons = self:GetText() or ""; ns.Changed() end)
    kit:OnRefresh(function() if not ha:HasFocus() then ha:SetText(P().display.hideAddons or "") end end)
    kit:Hint(L, "Free Chat copies every line into its own text, laid over the game's window: aligned times, short channel names, spacing, side tabs (Tabs: Side), and lines from the addons you name hidden (e.g. Details, DBM). During raid encounters and other chat lockdowns the game's own text comes back.", RX, kit:Y(13) + 4, COLW)

    -- ======================================================= buttons
    local B = pages.buttons
    local function BC() return P().buttons end
    local function Order()
        local o = {}
        for _, id in ipairs(ns.ButtonsShown({ order = BC().order })) do o[#o + 1] = id end
        return o
    end
    kit:Caption(B, "Buttons (on / off, ^ = move up)", LX, 0)
    local ROWS = #ns.BUTTON_ORDER
    for i = 1, ROWS do
        local y = -22 - (i - 1) * 32
        local row = kit:SwitchRow(B, "", LX + 30, y, COLW - 30, function()
            local id = Order()[i]; return id and not (BC().off and BC().off[id])
        end, function(v)
            local id = Order()[i]; if not id then return end
            BC().off = BC().off or {}
            BC().off[id] = not v          -- false, never nil: the defaults would switch it back
            ns.Changed(); kit:Refresh()
        end)
        local up = kit:Button(B, "^", 24, false, function()
            local o = Order()
            if i > 1 then o[i], o[i - 1] = o[i - 1], o[i]; BC().order = o; ns.Changed(); kit:Refresh() end
        end)
        up:SetPoint("TOPLEFT", LX, y + 2); kit:Flow(up, "TOPLEFT", LX, y + 2)
        kit:OnRefresh(function()
            local id = Order()[i]
            row.labelFS:SetText(id and ns.BUTTONS[id].label or "")
            up:SetShown(i > 1)
        end)
    end
    kit:Caption(B, "Place", RX, 0)
    kit:Dropdown(B, "Bar", RX, kit:Y(1), COLW, { { key = "LEFT_OUT", label = "Left of the window" }, { key = "LEFT_IN", label = "Left, inside" },
        { key = "RIGHT_OUT", label = "Right of the window" }, { key = "RIGHT_IN", label = "Right, inside" }, { key = "TABS", label = "In the tab row" },
        { key = "BOTTOM", label = "Next to the edit box" }, { key = "FREE", label = "Anywhere (Shift+drag)" } },
        function() return BC().pos end, function(v) BC().pos = v; ns.Changed(); kit:Refresh() end)
    kit:Label(B, "Shown", RX, kit:Y(2) - 5)
    kit:Segmented(B, { { "ALWAYS", "Always" }, { "HOVER", "Mouse over" }, { "NEVER", "Never" } }, RX + 120, kit:Y(2), COLW - 120,
        function() return BC().mode end, function(v) BC().mode = v; ns.Changed(); kit:Refresh() end)
    kit:Hint(B, "Mouse over: the bar shows when the mouse is over the chat and fades 2 s after it leaves. Anywhere: hold Shift and drag a button to move the bar. Right-click any button to open these options. The game's own chat buttons are hidden while the Free Chat look is on.", RX, kit:Y(3) + 4, COLW)

    -- ======================================================= edit box
    local E = pages.editbox
    local function EG(key) return function() return P().editbox[key] end end
    local function ES(key) return function(v) P().editbox[key] = v; ns.Changed(); kit:Refresh() end end
    kit:Caption(E, "Edit box", LX, 0)
    kit:SwitchRow(E, "Free Chat edit box", LX, kit:Y(1), COLW, EG("skin"), ES("skin"))
    kit:Dropdown(E, "Place", LX, kit:Y(2), COLW, { { key = "BELOW", label = "Under the window" }, { key = "ABOVE", label = "Above the tabs" },
        { key = "TOP", label = "Top, inside the window" }, { key = "FREE", label = "Anywhere" }, { key = "FOLLOW", label = "Under the window you point at" } },
        EG("pos"), ES("pos"))
    local bMove = kit:Button(E, "Move it", 120, false, function() ns.EditMover(true); P().editbox.pos = "FREE"; ns.Changed(); kit:Refresh() end)
    bMove:SetPoint("TOPLEFT", LX + 120, kit:Y(3)); kit:Flow(bMove, "TOPLEFT", LX + 120, kit:Y(3))
    local bDone = kit:Button(E, "Done", 80, true, function() ns.EditMover(false) end)
    bDone:SetPoint("LEFT", bMove, "RIGHT", 8, 0)
    kit:SliderRow(E, "Height", LX, kit:Y(4), COLW, EG("height"), function(v) P().editbox.height = math.floor(v); ns.Changed() end, { lo = 20, hi = 36, step = 1, min = 18, max = 40 })
    kit:Hint(E, "Move it: drag the orange box where you want the edit box, drag its right edge to set the width, then Done (or /fchat unlock). The box keeps its place even during a fight; it is moved only when no raid encounter locks the chat.", LX, kit:Y(5) + 4, COLW)
    kit:Caption(E, "Shows", RX, 0)
    kit:SwitchRow(E, "Channel name at the left", RX, kit:Y(1), COLW, EG("label"), ES("label"))
    kit:SwitchRow(E, "Letter counter (n / 255)", RX, kit:Y(2), COLW, EG("counter"), ES("counter"))
    kit:Dropdown(E, "Channel colour", RX, kit:Y(3), COLW, { { key = "BOTH", label = "Border and name" }, { key = "BORDER", label = "Border" },
        { key = "LABEL", label = "Name" }, { key = "NONE", label = "None" } }, EG("color"), ES("color"))

    -- ======================================================= channels
    ns.BuildChannelsPage(kit, pages.channels)

    -- ======================================================= extras
    local X = pages.extras
    kit:Caption(X, "Reading", LX, 0)
    kit:SwitchRow(X, "\"12 new\" when you scrolled up", LX, kit:Y(1), COLW, Get("newPill"), Set("newPill"))
    kit:SliderRow(X, "Lines per wheel step", LX, kit:Y(2), COLW, Get("wheelLines"), function(v) P().wheelLines = math.floor(v) end, { lo = 1, hi = 10, step = 1, min = 1, max = 20 })
    kit:SwitchRow(X, "Ctrl+wheel = one page", LX, kit:Y(3), COLW, Get("wheelJumps"), Set("wheelJumps"))
    kit:SwitchRow(X, "Item icons before item links", LX, kit:Y(4), COLW, Get("itemIcons"), Set("itemIcons"))
    kit:SwitchRow(X, "Raid icons ({skull}) in every channel", LX, kit:Y(5), COLW, Get("raidIcons"), Set("raidIcons"))
    kit:SwitchRow(X, "One tab per person who whispers you", LX, kit:Y(6), COLW, Get("whisperTabs"), Set("whisperTabs"))
    kit:Hint(X, "Key bindings (Options > Key Bindings > AddOns > Free Chat): next / previous tab, copy, search, back to the bottom, answer the last whisper.", LX, kit:Y(7) + 4, COLW)
    kit:Caption(X, "Invites", RX, 0)
    kit:SwitchRow(X, "[Invite] after a whisper asking for one", RX, kit:Y(1), COLW, Get("inviteLinks"), Set("inviteLinks"))
    kit:Label(X, "Words", RX, kit:Y(2) - 5)
    local iw = kit:InputBox(X, COLW - 120)
    iw:SetPoint("TOPLEFT", RX + 120, kit:Y(2)); kit:Flow(iw, "TOPLEFT", RX + 120, kit:Y(2), COLW - 120)
    iw:SetScript("OnEnterPressed", function(self) P().inviteWords = self:GetText() or ""; self:ClearFocus() end)
    iw:SetScript("OnEditFocusLost", function(self) P().inviteWords = self:GetText() or "" end)
    kit:OnRefresh(function() if not iw:HasFocus() then iw:SetText(P().inviteWords or "") end end)
    kit:SliderRow(X, "Chat bubble text (0 = game)", LX, kit:Y(9), COLW, Get("bubbleSize"), function(v) P().bubbleSize = math.floor(v); ns.Changed() end, { lo = 0, hi = 24, step = 1, min = 0, max = 32 })
    kit:Label(X, "Aliases", LX, kit:Y(10) - 5)
    local al = kit:InputBox(X, COLW - 120)
    al:SetPoint("TOPLEFT", LX + 120, kit:Y(10)); kit:Flow(al, "TOPLEFT", LX + 120, kit:Y(10), COLW - 120)
    al:SetScript("OnEnterPressed", function(self) P().aliases = self:GetText() or ""; self:ClearFocus(); ns.Changed() end)
    al:SetScript("OnEditFocusLost", function(self) P().aliases = self:GetText() or ""; ns.Changed() end)
    kit:OnRefresh(function() if not al:HasFocus() then al:SetText(P().aliases or "") end end)
    kit:Hint(X, "Aliases: short slash commands, e.g.  fc = fchat, rl = reload, fcs = fchat search. Secure commands (/cast, /target) only work in macros.", LX, kit:Y(11) + 4, COLW)
    kit:Caption(X, "Sounds", RX, kit:Y(4))
    local function SG(k) return function() return P().sounds[k] end end
    local function SS(k) return function(v) P().sounds[k] = v; kit:Refresh() end end
    kit:SwitchRow(X, "Guild", RX, kit:Y(5), COLW, SG("guild"), SS("guild"))
    kit:SwitchRow(X, "Officers", RX, kit:Y(6), COLW, SG("officer"), SS("officer"))
    kit:SwitchRow(X, "Party", RX, kit:Y(7), COLW, SG("party"), SS("party"))
    kit:SwitchRow(X, "Raid", RX, kit:Y(8), COLW, SG("raid"), SS("raid"))
    kit:SwitchRow(X, "Instance", RX, kit:Y(9), COLW, SG("instance"), SS("instance"))
    kit:SwitchRow(X, "Whispers (on top of the game's)", RX, kit:Y(10), COLW, SG("whisper"), SS("whisper"))
    kit:Caption(X, "Safety", RX, kit:Y(11))
    kit:Segmented(X, { { "SAFE", "Safe" }, { "AUTO", "Auto" }, { "FULL", "Full" } }, RX, kit:Y(12), COLW,
        Get("safety"), function(v) P().safety = v; ns.Changed(); kit:Refresh() end)
    local bTaint = kit:Button(X, "Check now", 110, false, function() ns.TaintCheck(); kit:Refresh() end)
    bTaint:SetPoint("TOPLEFT", RX, kit:Y(13)); kit:Flow(bTaint, "TOPLEFT", RX, kit:Y(13))
    local tres = kit:Text(X, 11, C.dim); tres:SetPoint("LEFT", bTaint, "RIGHT", 10, 0); tres:SetWidth(COLW - 120); tres:SetJustifyH("LEFT")
    kit:OnRefresh(function()
        local t = P().lastTaint
        if not t then tres:SetText("Auto: everything outside instances; inside, the reply bar asks you to press R and the game draws the text.")
        elseif (t.box or 0) == 0 and #(t.globals or {}) == 0 then tres:SetText("|cff73d982Last check OK|r: messages go out in dungeons too.")
        else tres:SetText("|cffff6b61Last check|r: " .. (t.box or 0) .. " on the edit boxes" .. (t.after and (" after " .. t.after) or "") .. ". Use Safe or Auto.") end
    end)

    -- ======================================================= windows
    local w = pages.windows
    kit:Caption(w, "Chat windows", LX, 0)
    kit:Hint(w, "Five kinds of messages: Chat, Combat, Guild, Gains (loot, XP, reputation) and Whispers. Setting them up replaces your current chat windows.", LX, kit:Y(1) + 8, COLW)
    local bAll = kit:Button(w, "One window with tabs", 200, false, function() ns.BuildWindows("ALL"); kit:Refresh() end)
    bAll:SetPoint("TOPLEFT", LX, kit:Y(3)); kit:Flow(bAll, "TOPLEFT", LX, kit:Y(3))
    local bSplit = kit:Button(w, "Separate windows", 200, false, function() ns.BuildWindows("SPLIT"); kit:Refresh() end)
    bSplit:SetPoint("LEFT", bAll, "RIGHT", 8, 0)
    local state = kit:Text(w, 12, C.dim); state:SetPoint("TOPLEFT", LX, kit:Y(4) - 4)
    kit:OnRefresh(function()
        local l = P().windowLayout
        state:SetText("Current: " .. ((l == "ALL" and "one window") or (l == "SPLIT" and "separate windows")
            or (type(l) == "string" and l:find("^FREEUI") and "Free UI layout") or "your own windows"))
    end)
    kit:Hint(w, "Separate windows are placed from your screen size: on wide screens Whispers sits next to Chat. Drag a tab to move its window. If the chat moves back after a reload, move it once in the game's Edit Mode and save the layout there.", LX, kit:Y(5), COLW)

    -- each window: its own settings or the general ones (Look tab)
    local sel
    local function Wins()
        local out = {}
        for _, x in ipairs(ns.GridWindows and ns.GridWindows() or {}) do out[#out + 1] = { key = x.name, label = x.name } end
        return out
    end
    local function Cur()
        if not sel then local l = Wins(); sel = l[1] and l[1].key end
        return sel
    end
    local function WG(key) return function()
        local own = Cur() and P().windows[Cur()]
        local v = own and own[key]
        if v == nil then return "GENERAL" end
        return v
    end end
    local function WS(key) return function(v)
        if not Cur() then return end
        if v == "GENERAL" then v = nil end
        if key == "bg" and v and ns.LOOK_PRESET[v] then
            ns.WinSet(Cur(), "idle", ns.LOOK_PRESET[v].idle); ns.WinSet(Cur(), "hover", ns.LOOK_PRESET[v].hover)
        end
        ns.WinSet(Cur(), key, v); ns.Changed(); kit:Refresh()
    end end
    local GEN = { key = "GENERAL", label = "As the Look tab" }
    local function Opts(list) local out = { GEN } for _, x in ipairs(list) do out[#out + 1] = { key = x[1], label = x[2] } end return out end
    local PCT = {}
    for _, v in ipairs({ 0, 20, 35, 50, 70, 85, 100 }) do PCT[#PCT + 1] = { v, v .. " %" } end
    kit:Caption(w, "This window", RX, 0)
    kit:Dropdown(w, "Window", RX, kit:Y(1), COLW, Wins, Cur, function(v) sel = v; kit:Refresh() end)
    kit:Dropdown(w, "Background", RX, kit:Y(2), COLW, Opts({ { "BRAISE", "Braise" }, { "VERRE", "Glass" }, { "NONE", "None" } }), WG("bg"), WS("bg"))
    kit:Dropdown(w, "At rest", RX, kit:Y(3), COLW, Opts(PCT), WG("idle"), WS("idle"))
    kit:Dropdown(w, "Mouse over", RX, kit:Y(4), COLW, Opts(PCT), WG("hover"), WS("hover"))
    kit:Dropdown(w, "Old lines fade", RX, kit:Y(5), COLW, Opts({ { 0, "Never" }, { 30, "After 30 s" }, { 60, "After 1 min" }, { 120, "After 2 min" } }), WG("fade"), WS("fade"))
    kit:Dropdown(w, "Tabs", RX, kit:Y(6), COLW, Opts({ { "ALWAYS", "Always" }, { "HOVER", "Mouse over" }, { "NEVER", "Never" }, { "SIDE", "Side (drawn text)" } }), WG("tabs"), WS("tabs"))
    kit:Dropdown(w, "Text size", RX, kit:Y(7), COLW, Opts({ { 12, "12" }, { 13, "13" }, { 14, "14" }, { 15, "15" }, { 16, "16" }, { 18, "18" } }), WG("fontSize"), WS("fontSize"))
    kit:Dropdown(w, "Shared background", RX, kit:Y(8), COLW, Opts({ { true, "Yes" }, { false, "No" } }), WG("strip"), WS("strip"))
    kit:Dropdown(w, "Unread count", RX, kit:Y(9), COLW, Opts({ { true, "Yes" }, { false, "No" } }), WG("badges"), WS("badges"))
    local bGen = kit:Button(w, "All as the Look tab", 170, false, function()
        if Cur() then P().windows[Cur()] = nil; ns.Changed(); kit:Refresh() end
    end)
    bGen:SetPoint("TOPLEFT", RX, kit:Y(10)); kit:Flow(bGen, "TOPLEFT", RX, kit:Y(10))
    local bAllW = kit:Button(w, "Copy to every window", 170, false, function()
        local own = Cur() and P().windows[Cur()]
        if not own then return end
        for _, x in ipairs(Wins()) do if x.key ~= Cur() then P().windows[x.key] = ns.Copy(own) end end
        ns.Changed(); kit:Refresh()
    end)
    bAllW:SetPoint("LEFT", bGen, "RIGHT", 8, 0)

    -- ======================================================= profiles
    local pp = pages.profiles
    local PM = function() return ns.profiles end
    local function items(exceptCurrent)
        local out, mgr = {}, PM()
        if not mgr then return out end
        for _, name in ipairs(mgr:List()) do
            if not (exceptCurrent and name == mgr:Current()) then
                local n = mgr:Users(name)
                out[#out + 1] = { key = name, label = name .. (n > 0 and ("  (" .. n .. " char.)") or "") }
            end
        end
        return out
    end
    local function Switched() ns.Changed(); kit:Refresh() end
    kit:Caption(pp, "Profile", LX, 0)
    kit:Dropdown(pp, "This character", LX, kit:Y(1), COLW, function() return items(false) end,
        function() return PM() and PM():Current() end, function(v) if PM() then PM():Set(v); Switched() end end)
    kit:Dropdown(pp, "Copy settings", LX, kit:Y(2), COLW, function() return items(true) end,
        function() return "from another profile..." end, function(v) if PM() then PM():CopyFrom(v); Switched() end end)
    kit:Dropdown(pp, "Delete", LX, kit:Y(3), COLW, function() return items(true) end,
        function() return "choose a profile..." end, function(v) if PM() then PM():Delete(v); kit:Refresh() end end)
    local bReset
    bReset = kit:Button(pp, "Reset to defaults", 150, false, function()
        local now = GetTime()
        if bReset.armed and now - bReset.armed < 4 then
            bReset.armed = nil; bReset.label:SetText("Reset to defaults")
            if PM() then PM():Reset(); Switched() end
        else bReset.armed = now; bReset.label:SetText("Click again") end
    end)
    bReset:SetPoint("TOPLEFT", LX, kit:Y(4)); kit:Flow(bReset, "TOPLEFT", LX, kit:Y(4))
    local LFP = LibStub("LibFreeProfiles-1.0", true)
    kit:Caption(pp, "Share", RX, 0)
    local bExp = kit:Button(pp, "Export profile", 150, false, function()
        if LFP and PM() then LFP:ShowExport("Export Free Chat profile: " .. PM():Current(), PM():Export()) end
    end)
    bExp:SetPoint("TOPLEFT", RX, kit:Y(1)); kit:Flow(bExp, "TOPLEFT", RX, kit:Y(1))
    local bImp = kit:Button(pp, "Import profile", 150, false, function()
        if LFP and PM() then
            LFP:ShowImport("Import a Free Chat profile", "Imported", function(text, name)
                local ok, res = PM():Import(text, name)
                if ok then Switched() end
                return ok, res
            end)
        end
    end)
    bImp:SetPoint("LEFT", bExp, "RIGHT", 8, 0)
    kit:Hint(pp, "Sent history, mentions and the session ledger belong to the account, not to a profile.", RX, kit:Y(2), COLW)
end

local function DoBuild() if not kit.frame then Build() end end
kit:RegisterHub("FreeChat", DoBuild, function(show) if ns.ApplyMinimapVisibility then ns.ApplyMinimapVisibility(show) end end)

function ns.Toggle()
    if not ns.GetDB() then return end
    kit:Toggle("FreeChat", DoBuild)
    kit:Refresh()
end
ns.OnSetting(function() if kit.frame then kit:Refresh() end end)
