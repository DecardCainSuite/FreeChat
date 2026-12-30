-- Free Chat - ready-made chat windows. The first time (or /fchat setup) the player chooses:
--   ALL   : one window with five tabs: Chat, Combat, Guild, Gains, Whispers
--   SPLIT : Chat and Combat stay where they are; Guild, Whispers and Gains get their own window, placed from the
--           screen size (wide screens put Whispers next to Chat instead of above it)
--
-- Built only out of combat, by CALLING the game's own chat window functions (as UI installers do): reset to
-- the game's defaults, open new windows, set their message groups and channels, save. No FCF function is hooked.
-- Chat window 1 is left where the game's Edit Mode keeps it.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

-- message groups of each tab
ns.WINDOW_GROUPS = {
    Chat = { "SAY", "YELL", "EMOTE", "TEXT_EMOTE", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING",
             "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER", "SYSTEM", "ERRORS", "IGNORED", "CHANNEL", "MONSTER_SAY",
             "MONSTER_YELL", "MONSTER_EMOTE", "MONSTER_WHISPER", "MONSTER_BOSS_EMOTE", "MONSTER_BOSS_WHISPER",
             "BG_HORDE", "BG_ALLIANCE", "BG_NEUTRAL", "AFK", "DND", "VOICE_TEXT", "TARGETICONS", "PING" },
    Guild = { "GUILD", "OFFICER", "GUILD_ACHIEVEMENT" },
    Gains = { "LOOT", "MONEY", "CURRENCY", "COMBAT_XP_GAIN", "COMBAT_HONOR_GAIN", "COMBAT_FACTION_CHANGE", "SKILL",
              "TRADESKILLS", "ACHIEVEMENT", "COMBAT_MISC_INFO", "PET_INFO", "OPENING", "TRANSMOGRIFICATION" },
    Whispers = { "WHISPER", "WHISPER_INFORM", "BN_WHISPER", "BN_WHISPER_INFORM", "BN_INLINE_TOAST_ALERT" },
}

-- 0.5.2: the wizard's groups plus every kind the client lists in its chat settings and we did not place
-- (this client's own kinds, as its guild Discord chat): guild kinds go to Guild, the rest to Chat
function ns.WizardGroups()
    local out, placed = {}, {}
    for name, list in pairs(ns.WINDOW_GROUPS) do
        out[name] = {}
        for _, g in ipairs(list) do out[name][#out[name] + 1] = g; placed[g] = true end
    end
    for _, sec in ipairs(ns.CHAT_SECTIONS or {}) do
        if sec[2] and ns.SectionTypes then
            for _, t in ipairs(ns.SectionTypes(sec)) do
                if not placed[t] then
                    placed[t] = true
                    local into = t:find("^GUILD") and "Guild" or "Chat"
                    out[into][#out[into] + 1] = t
                end
            end
        end
    end
    return out
end

-- ------------------------------------------------------------ the game's functions, old or new names
local function Call(obj, method, globalName, utilName, ...)
    if obj and obj[method] then return pcall(obj[method], obj, ...) end
    if utilName and ChatFrameUtil and ChatFrameUtil[utilName] then return pcall(ChatFrameUtil[utilName], obj, ...) end
    if globalName and _G[globalName] then return pcall(_G[globalName], obj, ...) end
    return false, "missing " .. method
end
local function RemoveAllGroups(cf) return Call(cf, "RemoveAllMessageGroups", "ChatFrame_RemoveAllMessageGroups", "RemoveAllMessageGroups") end
local function AddGroup(cf, g) return Call(cf, "AddMessageGroup", "ChatFrame_AddMessageGroup", "AddMessageGroup", g) end
local function RemoveGroup(cf, g) return Call(cf, "RemoveMessageGroup", "ChatFrame_RemoveMessageGroup", "RemoveMessageGroup", g) end
local function AddChannel(cf, ch) return Call(cf, "AddChannel", "ChatFrame_AddChannel", "AddChannel", ch) end
local function RemoveChannel(cf, ch) return Call(cf, "RemoveChannel", "ChatFrame_RemoveChannel", "RemoveChannel", ch) end

ns.ChatAddGroup, ns.ChatRemoveGroup, ns.ChatAddChannel, ns.ChatRemoveChannel = AddGroup, RemoveGroup, AddChannel, RemoveChannel

local function Save(cf)
    if FCF_SavePositionAndDimensions then pcall(FCF_SavePositionAndDimensions, cf)
    elseif FCF_StopDragging then pcall(FCF_StopDragging, cf) end
end

-- the channels the player is in: list of { name, isCommunity }
local function JoinedChannels()
    local out = {}
    if not GetChannelList then return out end
    local t = { GetChannelList() }
    for i = 1, #t, 3 do
        local name = t[i + 1]
        if type(name) == "string" and not ns.IsSecret(name) then
            out[#out + 1] = { name = name, community = name:find("^Community:") ~= nil }
        end
    end
    return out
end

ns.JoinedChannels = JoinedChannels

local function SetGroups(cf, groups)
    RemoveAllGroups(cf)
    for _, g in ipairs(groups) do AddGroup(cf, g) end
end

-- the positions of SPLIT, from the screen size (pure: tested in the fake client)
-- chat = { left, bottom, width, height } of chat window 1; returns { Guild = {point, x, y, w, h}, ... }
function ns.SplitLayout(screenW, screenH, chat)
    local cl, cb, cw, ch = chat[1] or 20, chat[2] or 40, chat[3] or 430, chat[4] or 180
    local gap = 34                                  -- room for a tab row
    local wide = screenW >= 2200
    local L = {}
    if wide then
        -- Whispers beside Chat, Guild above Chat
        L.Whispers = { "BOTTOMLEFT", cl + cw + 16, cb, math.min(420, cw), ch }
        L.Guild = { "BOTTOMLEFT", cl, cb + ch + gap, cw, math.floor(ch * 0.8) }
    else
        L.Guild = { "BOTTOMLEFT", cl, cb + ch + gap, cw, math.floor(ch * 0.7) }
        L.Whispers = { "BOTTOMLEFT", cl, cb + ch + gap + math.floor(ch * 0.7) + gap, cw, math.floor(ch * 0.6) }
    end
    -- Gains: right side, above the bottom-right corner (bags, micro menu)
    local gw, gh = math.min(360, math.floor(screenW * 0.2)), math.floor(ch * 0.75)
    L.Gains = { "BOTTOMRIGHT", -20, math.floor(screenH * 0.14), gw, gh }
    -- keep everything on screen
    for _, v in pairs(L) do
        if v[3] + v[5] > screenH - 60 then v[3] = math.max(40, screenH - 60 - v[5]) end
    end
    return L
end

local function Place(cf, spec)
    if FCF_UnDockFrame then pcall(FCF_UnDockFrame, cf) end
    cf:ClearAllPoints()
    cf:SetPoint(spec[1], UIParent, spec[1], spec[2], spec[3])
    cf:SetSize(spec[4], spec[5])
    if FCF_SetLocked then pcall(FCF_SetLocked, cf, false) end
    Save(cf)
end

-- reset the chat to the game's defaults and open Chat (window 1), Guild, Gains and Whispers with their messages
local function CreateWindows()
    pcall(SetCVar, "whisperMode", "inline")           -- whispers go to the Whispers tab, not a new window per person
    pcall(FCF_ResetChatWindows)
    local cf1 = ChatFrame1
    FCF_SetWindowName(cf1, "Chat")
    local frames = { Chat = cf1 }
    for _, name in ipairs({ "Guild", "Gains", "Whispers" }) do
        local ok, cf = pcall(FCF_OpenNewWindow, name)
        if ok and cf then frames[name] = cf
        else
            -- older clients return nothing: find the window by its name
            for i = 1, (NUM_CHAT_WINDOWS or 10) do
                local n = GetChatWindowInfo(i)
                if n == name then frames[name] = _G["ChatFrame" .. i] end
            end
        end
    end
    local groups = ns.EffectiveGroups()
    for name, cf in pairs(frames) do SetGroups(cf, groups[name]) end
    -- channels: world channels in Chat, communities in Guild
    for _, ch in ipairs(JoinedChannels()) do
        if ch.community then
            if frames.Guild then AddChannel(frames.Guild, ch.name) end
            RemoveChannel(cf1, ch.name)
        else
            AddChannel(cf1, ch.name)
        end
    end
    return frames, cf1
end

function ns.BuildWindows(mode)
    if InCombatLockdown() then ns.Print("chat windows will be set up after this fight."); ns.pendingLayout = mode; return end
    if not (FCF_ResetChatWindows and FCF_OpenNewWindow and FCF_SetWindowName) then ns.Print("this client lacks the chat window functions.") return end
    local frames, cf1 = CreateWindows()
    if mode == "SPLIT" then
        local chat = { cf1:GetLeft() or 20, cf1:GetBottom() or 40, cf1:GetWidth() or 430, cf1:GetHeight() or 180 }
        local L = ns.SplitLayout(UIParent:GetWidth(), UIParent:GetHeight(), chat)
        for name, spec in pairs(L) do if frames[name] then Place(frames[name], spec) end end
        -- the game docks / restores new windows a moment later (they all ended up on top of each other):
        -- place them again once it is done, and save each time
        local function again()
            if InCombatLockdown() then return end
            for name, spec in pairs(L) do
                local cf = frames[name]
                if cf then
                    if cf.isDocked and FCF_UnDockFrame then pcall(FCF_UnDockFrame, cf) end
                    Place(cf, spec)
                end
            end
        end
        C_Timer.After(0.2, again)
        C_Timer.After(1, again)
    end
    for _, cf in pairs(frames) do Save(cf) end
    if FCFDock_SelectWindow and GENERAL_CHAT_DOCK then pcall(FCFDock_SelectWindow, GENERAL_CHAT_DOCK, cf1) end
    ns.P().windowLayout = mode
    ns.Print(mode == "SPLIT" and "chat set up: Chat and Combat, plus separate Guild, Whispers and Gains windows (drag their tabs to move them)."
        or "chat set up: one window with Chat, Combat, Guild, Gains and Whispers tabs.")
    ns.Print("if the chat window moves back after a reload, open Edit Mode, move it a little and save the layout there.")
end

-- ------------------------------------------------------------ Free UI layout
-- Keys CHAT:main (window 1), CHAT:guild, CHAT:whisper, CHAT:gains: { point, x, y, w, h } in UIParent units (pixel
-- perfect). A kind without a key stays a tab of window 1. The windows are rebuilt only when the arrangement changes
-- (tabs / 1, 2 or 3 windows side by side); otherwise they are only moved. Window 1 is put back after the game's
-- Edit Mode applies its layout (event only, no Edit Mode code called).
local FREEUI_KEYS = { Guild = "CHAT:guild", Whispers = "CHAT:whisper", Gains = "CHAT:gains" }

-- A chat window draws more than its own rectangle: its background and scroll bar stick out on the sides, the tabs
-- sit above it and the edit box under it. Side by side, the windows overlapped at their edges (03/12). The layout's
-- rectangle is the whole window: tabs and edit box included, background and scroll bar inside it.
local TAB_H, EDIT_H = 24, 28
-- The side button bar of the extra windows holds only the "minimize" button: hidden on the Free UI layout
-- (Thibault, 03/12). Game rule kept: alpha 0, mouse off, held at 0 by a post-hook on SetAlpha; never hidden,
-- re-parented or replaced.
local quietBar = setmetatable({}, { __mode = "k" })
local hookedBar = setmetatable({}, { __mode = "k" })
local function QuietButtons(cf)
    local name = cf.GetName and cf:GetName()
    local bf = (name and _G[name .. "ButtonFrame"]) or cf.buttonFrame
    if type(bf) ~= "table" or not bf.SetAlpha then return end
    quietBar[bf] = true
    bf:SetAlpha(0)
    if bf.EnableMouse then pcall(bf.EnableMouse, bf, false) end
    for _, c in ipairs({ bf:GetChildren() }) do if c.EnableMouse then pcall(c.EnableMouse, c, false) end end
    if not hookedBar[bf] then
        hookedBar[bf] = true
        hooksecurefunc(bf, "SetAlpha", function(self, a) if quietBar[self] and a ~= 0 then self:SetAlpha(0) end end)
    end
end

local function Outset(cf)
    -- how far the drawn parts reach past the frame: left, right, bottom, top (negative = outside on that side).
    -- Every shown child and texture of the window counts (background, scroll bar, side button bar, resize grip):
    -- naming them missed the side button bar of the extra windows (still overlapping, 03/12).
    local fl, fr, fb, ft = cf:GetLeft(), cf:GetRight(), cf:GetBottom(), cf:GetTop()
    if not (fl and fr and fb and ft) then return -2, 2, -6, 3 end
    local l, r, b, t = 0, 0, 0, 0
    local function add(part)
        if type(part) ~= "table" or not part.GetLeft or not (part.IsShown and part:IsShown()) then return end
        if quietBar[part] then return end
        if part.IsObjectType and part:IsObjectType("FontString") then return end
        local pl, pr, pb, pt = part:GetLeft(), part:GetRight(), part:GetBottom(), part:GetTop()
        if not (pl and pr and pb and pt) then return end
        -- something far away (a tab, a popup anchored elsewhere) is not part of the window's frame
        if pl - fl < -80 or pr - fr > 80 or pb - fb < -80 or pt - ft > 80 then return end
        l = math.min(l, pl - fl); r = math.max(r, pr - fr); b = math.min(b, pb - fb); t = math.max(t, pt - ft)
    end
    if cf.GetChildren then for _, c in ipairs({ cf:GetChildren() }) do
        -- the edit box and the tab have their own room (EDIT_H, TAB_H)
        local n = c.GetName and c:GetName() or ""
        if not (n:find("EditBox$") or n:find("Tab$")) then add(c) end
    end end
    if cf.GetRegions then for _, rg in ipairs({ cf:GetRegions() }) do add(rg) end end
    local name = cf.GetName and cf:GetName()
    if name then add(_G[name .. "ButtonFrame"]); add(_G[name .. "Background"]) end
    return l, r, b, t
end
ns.ChatOutset = Outset
local function Fit(cf, e, noEdit)
    local x, y, w, h = e.x, e.y, e.w, e.h
    -- the bottom-left corner of the window's own frame, inside the layout's rectangle
    if e.point ~= "BOTTOMLEFT" then
        cf:ClearAllPoints(); cf:SetPoint(e.point, UIParent, e.point, x, y); cf:SetSize(w, h)
        return
    end
    local l, r, b, t = Outset(cf)
    local L, R = x - l, x + w - r
    -- room for the edit box under the main window only: the others never show it (Thibault, 03/12)
    local B, T = y + (noEdit and 0 or EDIT_H) - b, y + h - TAB_H - t
    cf:ClearAllPoints()
    cf:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", math.floor(L + 0.5), math.floor(B + 0.5))
    cf:SetSize(math.max(100, math.floor(R - L + 0.5)), math.max(60, math.floor(T - B + 0.5)))
end
local function PlaceMain(cf, e)
    -- 0.10.3: moved or resized by the player in Edit Mode: that place wins until the layout is applied again
    local m = e.moved
    if m then
        cf:ClearAllPoints(); cf:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", m.x, m.y); cf:SetSize(m.w, m.h)
    else Fit(cf, e) end
    Save(cf)
end

local function FindWindow(name)
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        if GetChatWindowInfo(i) == name then return _G["ChatFrame" .. i] end
    end
end

function ns.ApplyFreeLayout(layout)
    if InCombatLockdown() then ns.pendingFreeLayout = layout; return end
    local main = layout["CHAT:main"]
    if not main then return end
    local sig = "FREEUI"
    for _, name in ipairs({ "Guild", "Whispers", "Gains" }) do
        if layout[FREEUI_KEYS[name]] then sig = sig .. ":" .. name end
    end
    local p = ns.P()
    local frames
    if p.windowLayout ~= sig or not (FindWindow("Guild") and FindWindow("Whispers") and FindWindow("Gains")) then
        if not (FCF_ResetChatWindows and FCF_OpenNewWindow and FCF_SetWindowName) then ns.Print("this client lacks the chat window functions.") return end
        frames = CreateWindows()
    else
        frames = { Chat = ChatFrame1 }
        for name in pairs(FREEUI_KEYS) do frames[name] = FindWindow(name) end
    end
    p.windowLayout = sig
    p.freeLayout = { point = main.point, x = main.x, y = main.y, w = main.w, h = main.h }
    local function place()
        if InCombatLockdown() then return end
        PlaceMain(ChatFrame1, p.freeLayout)
        for name, key in pairs(FREEUI_KEYS) do
            local cf, e = frames[name], layout[key]
            if cf and e then
                if FCF_UnDockFrame then pcall(FCF_UnDockFrame, cf) end
                QuietButtons(cf)
                Fit(cf, e, true)
                if FCF_SetLocked then pcall(FCF_SetLocked, cf, false) end
                Save(cf)
            end
        end
    end
    place()
    -- the game docks / restores new windows a moment later: place them again once it is done
    C_Timer.After(0.2, place)
    C_Timer.After(1, place)
    if FCFDock_SelectWindow and GENERAL_CHAT_DOCK then pcall(FCFDock_SelectWindow, GENERAL_CHAT_DOCK, ChatFrame1) end
end

-- 0.10.3: window 1 can only be moved in the game's Edit Mode, and it came back to the layout's place right after.
-- What the player saves there is kept. Only Edit Mode's own notices are listened to; none of its code is called.
local editFrom
local function MainRect()
    local cf = ChatFrame1
    local x, y = cf:GetLeft(), cf:GetBottom()
    return x and y and { x = x, y = y, w = cf:GetWidth(), h = cf:GetHeight() } or nil
end
local function OnFreeLayout(p)
    return p.freeLayout and type(p.windowLayout) == "string" and p.windowLayout:find("^FREEUI") ~= nil
end
local function EditSaved()
    local p, now = ns.P(), MainRect()
    if not (editFrom and now and OnFreeLayout(p)) then return end
    for k, v in pairs(now) do
        if math.abs(v - editFrom[k]) > 1.5 then p.freeLayout.moved = now; editFrom = now; return end
    end
end

-- window 1 back in its Free UI place after Edit Mode or a loading screen
local function MainBack()
    if editFrom then return end   -- Edit Mode is open: the player may be moving it
    local p = ns.P()
    local e = p.freeLayout
    if not e or type(p.windowLayout) ~= "string" or not p.windowLayout:find("^FREEUI") or InCombatLockdown() then return end
    C_Timer.After(0.5, function()
        if InCombatLockdown() or editFrom then return end
        PlaceMain(ChatFrame1, e)
        -- the extra windows of the layout keep their side button bar hidden
        for name in pairs(FREEUI_KEYS) do
            if p.windowLayout:find(name, 1, true) then
                local cf = FindWindow(name)
                if cf and not cf.isDocked then QuietButtons(cf) end
            end
        end
    end)
end

local LFL = LibStub("LibFreeLayout-1.0", true)
if LFL and LFL.RegisterApplier then
    LFL:RegisterApplier(ADDON, function(layout) ns.ApplyFreeLayout(layout) end)
end

-- ------------------------------------------------------------ the question
local ask
function ns.AskLayout(force)
    if not force and ns.P().windowLayout ~= "ASK" then return end
    -- the Free Hub setup wizard asks the same question: let it do so
    if not force and FreeHubSetup and FreeHubSetup.Pending and FreeHubSetup.Pending() then return end
    if not ask then
        ask = CreateFrame("Frame", "FreeChatLayoutAsk", UIParent)
        ask:SetSize(520, 250); ask:SetPoint("CENTER", 0, 120)
        ask:SetFrameStrata("DIALOG"); ask:SetToplevel(true); ask:EnableMouse(true)
        tinsert(UISpecialFrames, "FreeChatLayoutAsk")
        local bg = ask:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(unpack(C.bg))
        local top = ask:CreateTexture(nil, "BORDER"); top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetColorTexture(unpack(C.accent))
        local t = ask:CreateFontString(nil, "OVERLAY"); UI.SetFont(t, 17); t:SetPoint("TOPLEFT", 18, -16); t:SetText("Free Chat: how do you want your chat?"); t:SetTextColor(unpack(C.text))
        local h = ask:CreateFontString(nil, "OVERLAY"); UI.SetFont(h, 12); h:SetPoint("TOPLEFT", 18, -42); h:SetPoint("RIGHT", -18, 0); h:SetJustifyH("LEFT")
        h:SetTextColor(unpack(C.muted)); h:SetText("Five kinds of messages: Chat, Combat, Guild, Gains (loot, XP, reputation) and Whispers. Your current chat windows will be replaced. You can change your mind later with /fchat setup.")
        local function Choice(x, title, text, mode)
            local b = CreateFrame("Button", nil, ask); b:SetSize(234, 110); b:SetPoint("TOPLEFT", x, -86)
            local bb = b:CreateTexture(nil, "BACKGROUND"); bb:SetAllPoints(); bb:SetColorTexture(unpack(C.panel))
            local mark = b:CreateTexture(nil, "BORDER"); mark:SetHeight(2); mark:SetPoint("BOTTOMLEFT"); mark:SetPoint("BOTTOMRIGHT"); mark:SetColorTexture(unpack(C.accent)); mark:Hide()
            local tt = b:CreateFontString(nil, "OVERLAY"); UI.SetFont(tt, 14); tt:SetPoint("TOPLEFT", 12, -12); tt:SetText(title); tt:SetTextColor(unpack(C.accent))
            local tx = b:CreateFontString(nil, "OVERLAY"); UI.SetFont(tx, 12); tx:SetPoint("TOPLEFT", 12, -34); tx:SetPoint("RIGHT", -12, 0); tx:SetJustifyH("LEFT")
            tx:SetText(text); tx:SetTextColor(unpack(C.dim))
            b:SetScript("OnEnter", function() bb:SetColorTexture(unpack(C.control)); mark:Show() end)
            b:SetScript("OnLeave", function() bb:SetColorTexture(unpack(C.panel)); mark:Hide() end)
            b:SetScript("OnClick", function() ask:Hide(); ns.BuildWindows(mode) end)
        end
        Choice(18, "One window", "Everything in one place, one tab per kind. Best on small screens.", "ALL")
        Choice(268, "Separate windows", "Guild, Whispers and Gains in their own windows, placed for your screen size. Best on wide screens.", "SPLIT")
        local later = CreateFrame("Button", nil, ask); later:SetSize(120, 24); later:SetPoint("BOTTOMRIGHT", -14, 12)
        local lt = later:CreateFontString(nil, "OVERLAY"); UI.SetFont(lt, 12); lt:SetPoint("RIGHT"); lt:SetText("Keep my chat"); lt:SetTextColor(unpack(C.muted))
        later:SetScript("OnClick", function() ask:Hide(); ns.P().windowLayout = "KEEP" end)
    end
    ask:Show()
end

ns.Module("windows", function()
    ns.On("PLAYER_REGEN_ENABLED", function()
        if ns.pendingLayout then local m = ns.pendingLayout; ns.pendingLayout = nil; ns.BuildWindows(m) end
        if ns.pendingFreeLayout then local l = ns.pendingFreeLayout; ns.pendingFreeLayout = nil; ns.ApplyFreeLayout(l) end
        if ns.pendingTabGroups then
            local t = ns.pendingTabGroups; ns.pendingTabGroups = nil
            for name in pairs(t) do ns.ApplyTabGroups(name) end
        end
    end)
    ns.On("EDIT_MODE_LAYOUTS_UPDATED", MainBack)
    ns.On("PLAYER_ENTERING_WORLD", MainBack)
    if EventRegistry and EventRegistry.RegisterCallback then
        local owner = {}
        EventRegistry:RegisterCallback("EditMode.Enter", function() editFrom = MainRect() end, owner)
        EventRegistry:RegisterCallback("EditMode.SavedLayouts", EditSaved, owner)
        EventRegistry:RegisterCallback("EditMode.Exit", function() editFrom = nil; MainBack() end, owner)
    end
    C_Timer.After(6, function() if not InCombatLockdown() then ns.AskLayout(false) end end)
end)

-- ------------------------------------------------------------ tab contents (Layout > Tab contents)
-- The kinds each tab shows: the built-in set (WizardGroups) unless the profile holds a list for that tab
-- (profile.tabGroups[tab]). Nothing changes until the player edits a list. An edit is applied to the tab at once;
-- in a fight it waits for the end of the fight.
function ns.EffectiveGroups()
    local base = ns.WizardGroups()
    local own = ns.P().tabGroups
    if type(own) == "table" then
        for name, list in pairs(own) do
            if base[name] and type(list) == "table" then base[name] = ns.Copy(list) end
        end
    end
    return base
end

function ns.TabGroups(name) return ns.EffectiveGroups()[name] or {} end

-- every kind the client lists, sorted (the editor's switches)
function ns.AllGroups()
    local seen, out = {}, {}
    for _, list in pairs(ns.WizardGroups()) do
        for _, g in ipairs(list) do if not seen[g] then seen[g] = true; out[#out + 1] = g end end
    end
    table.sort(out)
    return out
end

function ns.ApplyTabGroups(name)
    if InCombatLockdown() then
        ns.pendingTabGroups = ns.pendingTabGroups or {}
        ns.pendingTabGroups[name] = true
        return
    end
    local cf = FindWindow(name)
    if not cf then ns.Print("no chat window named " .. tostring(name) .. ": set up the windows first."); return end
    SetGroups(cf, ns.TabGroups(name))
end

-- list = the kinds for the tab; nil = back to the built-in set
function ns.SetTabGroups(name, list)
    local p = ns.P()
    p.tabGroups = p.tabGroups or {}
    p.tabGroups[name] = list and ns.Copy(list) or nil
    ns.ApplyTabGroups(name)
    ns.Changed()
end

-- for the Free Hub setup wizard
FreeChatAPI = {
    BuildWindows = function(mode) ns.BuildWindows(mode) end,
    SetLayout = function(mode) ns.P().windowLayout = mode end,
}
