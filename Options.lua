-- Free Chat - options window (LibFreeUI): free-standing (/fchat) or inside Free Hub.
-- Tabs: Chat, Gains, Mentions, Windows, Profiles.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local kit = UI:New({ name = "FreeChatOptions", title = "Free Chat", sub = "Chat", addon = ADDON,
                     icon = MEDIA .. "icon", circle = MEDIA .. "circle", shadow = MEDIA .. "shadow", w = 900, h = 700 })
kit.o.tabs = { { "chat", "Chat" }, { "gains", "Gains" }, { "mentions", "Mentions" }, { "windows", "Windows" }, { "profiles", "Profiles" } }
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
