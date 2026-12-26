-- Free Chat - options window (LibFreeUI 6): free-standing (/fchat) or inside Free Hub.
-- Side navigation: Chat (links and names, typing, cleaning, rolls), Look (window, text, drawn text),
-- Layout (windows, buttons, edit box, channels), More (reading, invites, sounds and safety, gains, mentions), Profiles.
-- 03/12: one column per page, every control in the same column (was two columns with labels under the sliders).

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local kit = UI:New({ name = "FreeChatOptions", title = "Free Chat", sub = "Chat", addon = ADDON,
                     icon = MEDIA .. "icon", circle = MEDIA .. "circle", shadow = MEDIA .. "shadow", w = 820, h = 720,
                     nav = {
                         { "Chat", { { "links", "Links and names" }, { "typing", "Typing" }, { "cleaning", "Cleaning" }, { "rolls", "Rolls and whispers" } } },
                         { "Look", { { "look", "Window" }, { "text", "Text" }, { "drawn", "Drawn text (beta)" } } },
                         { "Layout", { { "windows", "Windows" }, { "tabcontent", "Tab contents" }, { "buttons", "Buttons" },{ "editbox", "Edit box" }, { "channels", "Channels" }, { "chanlist", "Channel list" } } },
                         { "More", { { "reading", "Reading" }, { "invites", "Invites and aliases" }, { "sounds", "Sounds and safety" },
                                     { "gains", "Gains" }, { "mentions", "Mentions" } } },
                         { false, { { "profiles", "Profiles" } } },
                     } })
ns.kit = kit

local function P() return ns.P() end
local function Set(key) return function(v) P()[key] = v; ns.Changed(); kit:Refresh() end end
local function Get(key) return function() return P()[key] end end
local function Int(key, changed) return function(v) P()[key] = math.floor(v); if changed then ns.Changed() end end end

local function Build()
    local pages = kit:Build()

    -- ======================================================= chat
    local c = kit:Column(pages.links)
    c:Section("Links")
    c:Switch("Clickable web addresses", Get("urls"), Set("urls"))
    c:Switch("Show link tooltips on hover", Get("hoverTips"), Set("hoverTips"))
    c:Switch("Alt-click a name to invite, Ctrl-click to copy it", Get("nameClicks"), Set("nameClicks"))
    c:Hint("A web address opens a box to copy it (the game cannot open a browser). Every chat window has a small \"C\" button in its corner to copy its text.", true)
    c:Section("Names")
    c:Switch("Names in class colour inside messages", Get("classColorsInText"), Set("classColorsInText"))
    c:Switch("Card on hover: rank, note, main, last lines", Get("nameHover"), Set("nameHover"))

    c = kit:Column(pages.typing)
    c:Section("Sent lines")
    c:Switch("Up / Down bring back what you sent", Get("history"), Set("history"))
    c:Slider("Lines kept", Get("historySize"), Int("historySize"), { lo = 20, hi = 500, step = 10, min = 10, max = 1000 })
    c:Section("Reply bar")
    c:Switch("Reply bar above the typing box", Get("replyBar"), Set("replyBar"))
    c:Slider("People on the bar", Get("replyChips"), Int("replyChips", true), { lo = 1, hi = 5, step = 1, min = 1, max = 5 })
    c:Hint("The reply bar shows the last people who whispered you; click one to answer, even when the name has a space. Alt+Up / Alt+Down keep the game's own recall.")

    c = kit:Column(pages.cleaning)
    c:Section("Cleaning")
    c:Switch("Drop empty system lines", Get("dropEmptySystem"), Set("dropEmptySystem"))
    c:Switch("Show repeated messages once", Get("spamThrottle"), Set("spamThrottle"))
    c:Slider("Repeat window (s)", Get("spamWindow"), Int("spamWindow"), { lo = 5, hi = 120, step = 5, min = 5, max = 600 })
    local function TY(key) return function() return P().spamTypes[key] end end
    local function TS(key) return function(v) P().spamTypes[key] = v; ns.Changed(); kit:Refresh() end end
    c:Switch("Show repeated drunk messages once", TY("drunk"), TS("drunk"))
    c:Switch("Show repeated duel requests once", TY("duel"), TS("duel"))
    c:Switch("Show a repeated spell link from the same player once", TY("spell"), TS("spell"))
    c:Hint("The repeat window above applies. Drunk and duel lines are matched on the game's own wording. Duel requests are shown in chat only when the game prints them there.")

    c = kit:Column(pages.rolls)
    c:Section("Rolls")
    c:Switch("Track /roll results", Get("rolls"), Set("rolls"))
    c:Switch("Open the roll table in a group", Get("rollsAutoShow"), Set("rollsAutoShow"))
    c:Switch("A window per item to roll on (Need / Greed / Pass)", Get("itemRolls"), Set("itemRolls"))
    c:Switch("Hide the game's own roll windows", Get("itemRollsHideNative"), Set("itemRollsHideNative"))
    c:Switch("Fold the rolls into one line", Get("itemRollsFolded"), Set("itemRollsFolded"))
    c:Section("Whispers")
    c:Switch("Sum up whispers missed in a fight", Get("inbox"), Set("inbox"))
    c:Switch("[Whisper] link on group-search posts", Get("lfgLinks"), Set("lfgLinks"))

    -- ======================================================= look
    local function LG(key) return function() return P().look[key] end end
    local function LS(key) return function(v) P().look[key] = v; ns.Changed(); kit:Refresh() end end
    c = kit:Column(pages.look)
    c:Section("Look")
    c:Switch("Free Chat look (off = the game's own)", LG("skin"), LS("skin"))
    c:Switch("Flash a tab with unread lines until it is opened", LG("flashTabs"), LS("flashTabs"))
    c:Section("Background")
    c:Choice("Background", { { "BRAISE", "Braise" }, { "VERRE", "Glass" }, { "NONE", "None" } }, LG("bg"), function(v)
        local look = P().look
        look.bg = v
        local pr = ns.LOOK_PRESET and ns.LOOK_PRESET[v]
        if pr then look.idle, look.hover = pr.idle, pr.hover end
        ns.Changed(); kit:Refresh()
    end)
    c:Slider("At rest (%)", LG("idle"), function(v) P().look.idle = math.floor(v); ns.Changed() end, { lo = 0, hi = 100, step = 5, min = 0, max = 100 })
    c:Slider("Mouse over / typing (%)", LG("hover"), function(v) P().look.hover = math.floor(v); ns.Changed() end, { lo = 0, hi = 100, step = 5, min = 0, max = 100 })
    c:Switch("One background for windows side by side", LG("strip"), LS("strip"))
    c:Switch("Text only during a fight", LG("combatHide"), LS("combatHide"))
    c:Hint("Braise: a graphite background that fades out at rest. Glass: text only, a light glass background when the mouse is over the window or you type. Each chat window can have its own settings (Layout > Windows).")
    c:Section("Tabs and edges")
    c:Choice("Tabs", { { "ALWAYS", "Always" }, { "HOVER", "Hover" }, { "NEVER", "Never" }, { "SIDE", "Side" } }, LG("tabs"), LS("tabs"))
    c:Switch("Unread count on tabs", LG("badges"), LS("badges"))
    c:Choice("Resize grips", { { "HOVER", "Mouse over" }, { "ALWAYS", "Always" } }, LG("grips"), LS("grips"))

    c = kit:Column(pages.text)
    c:Section("Text")
    c:Font("Font", Get("font"), Set("font"))
    c:Slider("Size", LG("fontSize"), function(v) P().look.fontSize = math.floor(v); ns.Changed() end, { lo = 10, hi = 22, step = 1, min = 8, max = 30 })
    c:Outline("Outline", LG("outline"), LS("outline"))
    c:Dropdown("Old lines fade", { { key = 0, label = "Never" }, { key = 30, label = "After 30 s" }, { key = 60, label = "After 1 min" },
        { key = 120, label = "After 2 min" }, { key = 300, label = "After 5 min" } }, LG("fade"), LS("fade"))

    local function DG(key) return function() return P().display[key] end end
    local function DS(key) return function(v) P().display[key] = v; ns.Changed(); kit:Refresh() end end
    c = kit:Column(pages.drawn)
    c:Section("Text drawn by Free Chat (beta)")
    c:Switch("Free Chat draws the chat text", DG("on"), DS("on"))
    c:Hint("Free Chat copies every line into its own text, laid over the game's window: aligned times, short channel names, spacing, side tabs (Tabs: Side), and lines from the addons you name hidden. During raid encounters and other chat lockdowns the game's own text comes back.", true)
    c:Section("Lines")
    c:Switch("Time column", DG("timeColumn"), DS("timeColumn"))
    c:Switch("Click the time to copy the line", DG("clickTime"), DS("clickTime"))
    c:Dropdown("Channel names", { { key = "NONE", label = "[2. Trade]" }, { key = "NUMBER", label = "[2]" },
        { key = "SHORT", label = "[T], [G], [P]" } }, DG("channels"), DS("channels"))
    c:Slider("Space between lines", DG("spacing"), function(v) P().display.spacing = math.floor(v); ns.Changed() end, { lo = 0, hi = 10, step = 1, min = 0, max = 20 })
    c:Input("Hide addons", DG("hideAddons"), function(v) P().display.hideAddons = v or ""; ns.Changed() end)
    c:Hint("Addon names separated by commas, e.g. Details, DBM.")

    -- ======================================================= windows
    c = kit:Column(pages.windows)
    c:Section("Chat windows")
    c:Hint("Five kinds of messages: Chat, Combat, Guild, Gains (loot, XP, reputation) and Whispers. Setting them up replaces your current chat windows.", true)
    c:ButtonRow("Set up", { { "One window with tabs", function() ns.BuildWindows("ALL"); kit:Refresh() end, false, 170 },
                            { "Separate windows", function() ns.BuildWindows("SPLIT"); kit:Refresh() end, false, 150 } })
    c:Status("Now", function()
        local l = P().windowLayout
        return (l == "ALL" and "one window") or (l == "SPLIT" and "separate windows")
            or (type(l) == "string" and l:find("^FREEUI") and "Free UI layout") or "your own windows"
    end)
    c:Hint("Separate windows are placed from your screen size: on wide screens Whispers sits next to Chat. Drag a tab to move its window. If the chat moves back after a reload, move it once in the game's Edit Mode and save the layout there.")

    -- tab contents: which kinds of messages each tab shows (Windows.lua: the built-in set until a switch is changed)
    c = kit:Column(pages.tabcontent)
    c:Section("Tab contents")
    c:Hint("Choose which kinds of messages a tab shows. Nothing changes until you change a switch. Changes apply at once; in a fight they wait for its end. Reset puts the tab back to the built-in set.", true)
    local tabSel = "Chat"
    local TABS = { { key = "Chat", label = "Chat" }, { key = "Guild", label = "Guild" }, { key = "Gains", label = "Gains" }, { key = "Whispers", label = "Whispers" } }
    local function HasGroup(list, g)
        for _, x in ipairs(list) do if x == g then return true end end
        return false
    end
    c:Dropdown("Tab", TABS, function() return tabSel end, function(v) tabSel = v; kit:Refresh() end)
    c:ButtonRow("This tab", { { "Reset to built-in", function() ns.SetTabGroups(tabSel, nil); kit:Refresh() end, false, 170 } })
    c:Section("Kinds of messages")
    for _, g in ipairs(ns.AllGroups()) do
        local label = g:lower():gsub("_", " "):gsub("^%l", string.upper)
        c:Switch(label, function() return HasGroup(ns.TabGroups(tabSel), g) end, function(v)
            local list = {}
            for _, x in ipairs(ns.TabGroups(tabSel)) do if x ~= g then list[#list + 1] = x end end
            if v then list[#list + 1] = g end
            ns.SetTabGroups(tabSel, list); kit:Refresh()
        end)
    end

    -- each window: its own settings or the general ones (Look)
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
    local GEN = { key = "GENERAL", label = "As Look" }
    local function Opts(list) local out = { GEN } for _, x in ipairs(list) do out[#out + 1] = { key = x[1], label = x[2] } end return out end
    local PCT = {}
    for _, v in ipairs({ 0, 20, 35, 50, 70, 85, 100 }) do PCT[#PCT + 1] = { v, v .. " %" } end
    c:Section("One window")
    c:Dropdown("Window", Wins, Cur, function(v) sel = v; kit:Refresh() end)
    c:Dropdown("Background", Opts({ { "BRAISE", "Braise" }, { "VERRE", "Glass" }, { "NONE", "None" } }), WG("bg"), WS("bg"))
    c:Dropdown("At rest", Opts(PCT), WG("idle"), WS("idle"))
    c:Dropdown("Mouse over", Opts(PCT), WG("hover"), WS("hover"))
    c:Dropdown("Old lines fade", Opts({ { 0, "Never" }, { 30, "After 30 s" }, { 60, "After 1 min" }, { 120, "After 2 min" } }), WG("fade"), WS("fade"))
    c:Dropdown("Tabs", Opts({ { "ALWAYS", "Always" }, { "HOVER", "Mouse over" }, { "NEVER", "Never" }, { "SIDE", "Side (drawn text)" } }), WG("tabs"), WS("tabs"))
    c:Dropdown("Text size", Opts({ { 12, "12" }, { 13, "13" }, { 14, "14" }, { 15, "15" }, { 16, "16" }, { 18, "18" } }), WG("fontSize"), WS("fontSize"))
    c:Dropdown("Shared background", Opts({ { true, "Yes" }, { false, "No" } }), WG("strip"), WS("strip"))
    c:Dropdown("Unread count", Opts({ { true, "Yes" }, { false, "No" } }), WG("badges"), WS("badges"))
    c:ButtonRow("This window", {
        { "All as Look", function() if Cur() then P().windows[Cur()] = nil; ns.Changed(); kit:Refresh() end end, false, 130 },
        { "Copy to every window", function()
            local own = Cur() and P().windows[Cur()]
            if not own then return end
            for _, x in ipairs(Wins()) do if x.key ~= Cur() then P().windows[x.key] = ns.Copy(own) end end
            ns.Changed(); kit:Refresh()
        end, false, 170 } })
    c:Hint("\"As Look\": the window follows the Look pages.")

    -- ======================================================= buttons
    local function BC() return P().buttons end
    local function Order()
        local o = {}
        for _, id in ipairs(ns.ButtonsShown({ order = BC().order })) do o[#o + 1] = id end
        return o
    end
    c = kit:Column(pages.buttons)
    c:Section("Place")
    c:Dropdown("Bar", { { key = "LEFT_OUT", label = "Left of the window" }, { key = "LEFT_IN", label = "Left, inside" },
        { key = "RIGHT_OUT", label = "Right of the window" }, { key = "RIGHT_IN", label = "Right, inside" }, { key = "TABS", label = "In the tab row" },
        { key = "BOTTOM", label = "Next to the edit box" }, { key = "FREE", label = "Anywhere (Shift+drag)" } },
        function() return BC().pos end, function(v) BC().pos = v; ns.Changed(); kit:Refresh() end)
    c:Choice("Shown", { { "ALWAYS", "Always" }, { "HOVER", "Mouse over" }, { "NEVER", "Never" } },
        function() return BC().mode end, function(v) BC().mode = v; ns.Changed(); kit:Refresh() end)
    c:Hint("Mouse over: the bar shows when the mouse is over the chat and fades 2 s after it leaves. Anywhere: hold Shift and drag a button to move the bar. Right-click any button to open these options. The game's own chat buttons are hidden while the Free Chat look is on.")
    c:Section("Buttons (on / off, ^ = move up)")
    for i = 1, #ns.BUTTON_ORDER do
        local up
        local row = c:Switch("", function()
            local id = Order()[i]; return id and not (BC().off and BC().off[id])
        end, function(v)
            local id = Order()[i]; if not id then return end
            BC().off = BC().off or {}
            BC().off[id] = not v          -- false, never nil: the defaults would switch it back
            ns.Changed(); kit:Refresh()
        end)
        up = kit:Button(pages.buttons, "^", 24, false, function()
            local o = Order()
            if i > 1 then o[i], o[i - 1] = o[i - 1], o[i]; BC().order = o; ns.Changed(); kit:Refresh() end
        end)
        up:SetHeight(22)
        up:SetPoint("TOPLEFT", pages.buttons, "TOPLEFT", 22, c.y + 32 - 5)
        row.labelFS:ClearAllPoints()
        row.labelFS:SetPoint("LEFT", up, "RIGHT", 10, 0); row.labelFS:SetPoint("RIGHT", row, "LEFT", -10, 0)
        kit:OnRefresh(function()
            local id = Order()[i]
            row.labelFS:SetText(id and ns.BUTTONS[id].label or "")
            up:SetShown(i > 1)
        end)
    end

    -- ======================================================= edit box
    local function EG(key) return function() return P().editbox[key] end end
    local function ES(key) return function(v) P().editbox[key] = v; ns.Changed(); kit:Refresh() end end
    c = kit:Column(pages.editbox)
    c:Section("Edit box")
    c:Switch("Free Chat edit box", EG("skin"), ES("skin"))
    c:Dropdown("Place", { { key = "BELOW", label = "Under the window" }, { key = "ABOVE", label = "Above the tabs" },
        { key = "TOP", label = "Top, inside the window" }, { key = "FREE", label = "Anywhere" }, { key = "FOLLOW", label = "Under the window you point at" } },
        EG("pos"), ES("pos"))
    c:ButtonRow("Free place", { { "Move it", function() ns.EditMover(true); P().editbox.pos = "FREE"; ns.Changed(); kit:Refresh() end, false, 120 },
                                { "Done", function() ns.EditMover(false) end, true, 80 } })
    c:Slider("Height", EG("height"), function(v) P().editbox.height = math.floor(v); ns.Changed() end, { lo = 20, hi = 36, step = 1, min = 18, max = 40 })
    c:Hint("Move it: drag the orange box where you want the edit box, drag its right edge to set the width, then Done (or /fchat unlock). The box keeps its place even during a fight; it is moved only when no raid encounter locks the chat.")
    c:Section("Shows")
    c:Switch("Channel name at the left", EG("label"), ES("label"))
    c:Switch("Letter counter (n / 255)", EG("counter"), ES("counter"))
    c:Dropdown("Channel colour", { { key = "BOTH", label = "Border and name" }, { key = "BORDER", label = "Border" },
        { key = "LABEL", label = "Name" }, { key = "NONE", label = "None" } }, EG("color"), ES("color"))

    -- ======================================================= channels
    ns.BuildChannelsPage(kit, pages.channels)
    ns.BuildChannelAdminPage(kit, pages.chanlist)

    -- ======================================================= more
    c = kit:Column(pages.reading)
    c:Section("Reading")
    c:Switch("\"12 new\" when you scrolled up", Get("newPill"), Set("newPill"))
    c:Slider("Lines per wheel step", Get("wheelLines"), Int("wheelLines"), { lo = 1, hi = 10, step = 1, min = 1, max = 20 })
    c:Switch("Ctrl+wheel = one page", Get("wheelJumps"), Set("wheelJumps"))
    c:Switch("Item icons before item links", Get("itemIcons"), Set("itemIcons"))
    c:Switch("Raid icons ({skull}) in every channel", Get("raidIcons"), Set("raidIcons"))
    c:Switch("Short channel names in the game's chat: [T] [G] [S] [Y]", Get("nativeShort"), Set("nativeShort"))
    c:Switch("One tab per person who whispers you", Get("whisperTabs"), Set("whisperTabs"))
    c:Slider("Chat bubble text (0 = game)", Get("bubbleSize"), Int("bubbleSize", true), { lo = 0, hi = 24, step = 1, min = 0, max = 32 })
    c:Hint("Key bindings (Options > Key Bindings > AddOns > Free Chat): next / previous tab, copy, search, back to the bottom, answer the last whisper.", true)

    c = kit:Column(pages.invites)
    c:Section("Invites")
    c:Switch("[Invite] after a whisper asking for one", Get("inviteLinks"), Set("inviteLinks"))
    c:Input("Words", Get("inviteWords"), function(v) P().inviteWords = v or "" end)
    c:Section("Aliases")
    c:Input("Aliases", Get("aliases"), function(v) P().aliases = v or ""; ns.Changed() end)
    c:Hint("Short slash commands, e.g.  fc = fchat, rl = reload, fcs = fchat search. Secure commands (/cast, /target) only work in macros.")

    local function SG(k) return function() return P().sounds[k] end end
    local function SS(k) return function(v) P().sounds[k] = v; kit:Refresh() end end
    c = kit:Column(pages.sounds)
    c:Section("Sounds")
    c:Switch("Guild", SG("guild"), SS("guild"))
    c:Switch("Officers", SG("officer"), SS("officer"))
    c:Switch("Party", SG("party"), SS("party"))
    c:Switch("Raid", SG("raid"), SS("raid"))
    c:Switch("Instance", SG("instance"), SS("instance"))
    c:Switch("Whispers (on top of the game's)", SG("whisper"), SS("whisper"))
    c:Section("Safety")
    c:Choice("Mode", { { "SAFE", "Safe" }, { "AUTO", "Auto" }, { "FULL", "Full" } }, Get("safety"), function(v) P().safety = v; ns.Changed(); kit:Refresh() end)
    c:ButtonRow("Taint check", { { "Check now", function() ns.TaintCheck(); kit:Refresh() end, false, 110 } })
    c:Status(nil, function()
        local t = P().lastTaint
        if not t then return "Auto: everything outside instances; inside, the reply bar asks you to press R and the game draws the text." end
        if (t.box or 0) == 0 and #(t.globals or {}) == 0 then return "|cff73d982Last check OK|r: messages go out in dungeons too." end
        return "|cffff6b61Last check|r: " .. (t.box or 0) .. " on the edit boxes" .. (t.after and (" after " .. t.after) or "") .. ". Use Safe or Auto."
    end)

    local function GG(key) return function() return P().gains[key] end end
    local function GS(key) return function(v) P().gains[key] = v; kit:Refresh() end end
    c = kit:Column(pages.gains)
    c:Section("Short lines")
    c:Switch("Your loot  (+ [Item] x3)", GG("loot"), GS("loot"))
    c:Switch("Others' loot (dimmed)", GG("lootOthers"), GS("lootOthers"))
    c:Switch("Money", GG("money"), GS("money"))
    c:Switch("Currencies", GG("currency"), GS("currency"))
    c:Switch("Experience", GG("xp"), GS("xp"))
    c:Switch("Reputation", GG("rep"), GS("rep"))
    c:Switch("Skills", GG("skill"), GS("skill"))
    c:Switch("Quest rewards", GG("quest"), GS("quest"))
    c:Section("Session ledger")
    c:Switch("Session bar above a chat window", Get("ledger"), Set("ledger"))
    c:Dropdown("Window", function()
        local items = { { key = "AUTO", label = "Automatic (Gains, else the loot window)" } }
        for _, n in ipairs(ns.ChatWindowNames and ns.ChatWindowNames() or {}) do items[#items + 1] = { key = n, label = n } end
        return items
    end, function() return P().ledgerWindow or "AUTO" end, function(v) P().ledgerWindow = v; ns.Changed(); kit:Refresh() end)
    c:Status("Now", function()
        local s = ns.LedgerSession and ns.LedgerSession()
        return s and ns.LedgerText(s, time() - s.start, nil) or ""
    end)
    c:Hint("Gold and XP per hour, time to the next level, reputation and good items of this session, in the tab row of the window you choose. Hover it for details; right-click it twice to start a new session. A session starts when you log in (a /reload keeps it).")

    c = kit:Column(pages.mentions)
    c:Section("Mentions")
    c:Switch("Highlight your name and words", Get("mentions"), Set("mentions"))
    c:Switch("Sound", Get("mentionSound"), Set("mentionSound"))
    c:Switch("Small message at the top of the screen", Get("mentionToast"), Set("mentionToast"))
    c:Input("Your words", Get("mentionWords"), function(v) P().mentionWords = v or ""; ns.Changed() end)
    c:Hint("Separated by commas, e.g.  Cain, tank, Onyxia. Your name and the names of your other characters are always watched. Whispers are not counted as mentions.")
    c:Status("Watched now", function()
        local t = {}
        for _, w in ipairs(ns.MentionWords()) do t[#t + 1] = w.w end
        return #t > 0 and table.concat(t, ", ") or "nothing"
    end)
    c:ButtonRow("List", { { "Show mentions", function() ns.ShowMentions() end, true, 150 } })

    -- ======================================================= profiles
    kit:ProfilesPage(pages.profiles, { mgr = function() return ns.profiles end, title = "Free Chat",
        switched = function() ns.Changed() end,
        hint = "Sent history, mentions and the session ledger belong to the account, not to a profile." })
end

local function DoBuild() if not kit.frame then Build() end end
kit:RegisterHub("FreeChat", DoBuild, function(show) if ns.ApplyMinimapVisibility then ns.ApplyMinimapVisibility(show) end end)

function ns.Toggle()
    if not ns.GetDB() then return end
    kit:Toggle("FreeChat", DoBuild)
    kit:Refresh()
end
ns.OnSetting(function() if kit.frame then kit:Refresh() end end)
