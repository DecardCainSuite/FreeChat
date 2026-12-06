-- Free Chat - session ledger: a thin bar above a chat window (the one chosen in the options, else the Gains window),
-- in its tab row, so it never covers chat lines.
--   1g 20s/h · 12.4k XP/h · level in 38 min · rep +75 · 3 green+
-- Fed by normal events (once each), never by the message filters. Totals come from GetMoney / UnitXP differences,
-- reputation and loot from the game's own message formats (Patterns.lua).
-- A session starts at login (a /reload keeps it); right-click twice to reset.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

local S                     -- current session (saved per character in FreeChatDB.account.sessions)
local bar, text
local lastMoney, lastXP, lastMax

local function Now() return time and time() or 0 end
local function CharKey()
    local LFP = LibStub("LibFreeProfiles-1.0", true)
    return (LFP and LFP.CharKey and LFP.CharKey()) or (LFP and LFP.FullName and LFP.FullName()) or (UnitName("player") or "?")
end

local function NewSession()
    return { start = Now(), earned = 0, spent = 0, xp = 0, rep = {}, items = 0, quality = {}, levels = 0 }
end

function ns.LedgerReset()
    local db = ns.GetDB(); if not db then return end
    db.account.sessions = db.account.sessions or {}
    S = NewSession()
    db.account.sessions[CharKey()] = S
    lastMoney = GetMoney and GetMoney() or 0
    lastXP, lastMax = UnitXP("player"), UnitXPMax("player")
    if ns.LedgerUpdate then ns.LedgerUpdate() end
end
function ns.LedgerSession() return S end

-- ------------------------------------------------------------ formatting (pure, tested in the fake client)
function ns.FormatMoney(c)
    c = math.floor(math.abs(c or 0))
    local g, s, cu = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    if g > 0 then return string.format("|cffffd25a%dg|r |cffc7c7cf%ds|r", g, s) end
    if s > 0 then return string.format("|cffc7c7cf%ds|r |cffeda55f%dc|r", s, cu) end
    return string.format("|cffeda55f%dc|r", cu)
end
function ns.FormatBig(n)
    n = n or 0
    if n >= 1e6 then return string.format("%.1fM", n / 1e6) end
    if n >= 1e4 then return string.format("%.1fk", n / 1e3) end
    return tostring(math.floor(n + 0.5))
end
function ns.FormatDuration(sec)
    if not sec or sec ~= sec or sec == math.huge or sec < 0 then return "?" end
    sec = math.floor(sec)
    if sec < 60 then return sec .. "s" end
    local m = math.floor(sec / 60)
    if m < 60 then return m .. " min" end
    return string.format("%dh%02d", math.floor(m / 60), m % 60)
end
-- the bar's text for a session s, elapsed seconds, XP still needed
function ns.LedgerText(s, elapsed, xpToGo)
    local hours = math.max(elapsed or 0, 60) / 3600
    local parts = {}
    local net = (s.earned or 0) - (s.spent or 0)
    if (s.earned or 0) > 0 then parts[#parts + 1] = ns.FormatMoney(s.earned / hours) .. "/h" end
    if (s.xp or 0) > 0 then
        local rate = s.xp / hours
        parts[#parts + 1] = "|cffb38cff" .. ns.FormatBig(rate) .. " XP/h|r"
        if xpToGo and xpToGo > 0 and rate > 0 then parts[#parts + 1] = "level in " .. ns.FormatDuration(xpToGo / rate * 3600) end
    end
    local rep = 0
    for _, v in pairs(s.rep or {}) do rep = rep + v end
    if rep ~= 0 then parts[#parts + 1] = "|cff6fb7ffrep " .. (rep > 0 and "+" or "") .. rep .. "|r" end
    local good = 0
    for q, n in pairs(s.quality or {}) do if q >= 2 then good = good + n end end
    if good > 0 then parts[#parts + 1] = "|cff73d97f" .. good .. " green+|r" end
    if #parts == 0 then return "|cff80838fsession " .. ns.FormatDuration(elapsed) .. " · nothing yet|r", net end
    return table.concat(parts, "  ·  "), net
end

-- ------------------------------------------------------------ tracking
local function OnMoney()
    if not S then return end
    local m = GetMoney()
    if ns.IsSecret(m) then return end   -- a hidden amount: no arithmetic, keep the last known one
    if ns.IsSecret(lastMoney) then lastMoney = m; return end
    local d = m - (lastMoney or m)
    lastMoney = m
    if d > 0 then S.earned = S.earned + d elseif d < 0 then S.spent = S.spent - d end
    ns.LedgerUpdate()
end
local function OnXP()
    if not S then return end
    local cur, max = UnitXP("player"), UnitXPMax("player")
    if ns.IsSecret(cur) or ns.IsSecret(max) then return end
    local gain
    if lastXP and cur >= lastXP and max == lastMax then gain = cur - lastXP
    elseif lastXP and lastMax then gain = (lastMax - lastXP) + cur; S.levels = S.levels + 1 end
    if gain and gain > 0 then S.xp = S.xp + gain end
    lastXP, lastMax = cur, max
    ns.LedgerUpdate()
end
local function OnRep(_, msg)
    if not S or not ns.Str(msg) then return end
    local M = ns.GainMatchers
    local r = ns.MatchAny(M.repUp or {}, msg)
    if r then S.rep[r[1]] = (S.rep[r[1]] or 0) + (ns.Num(r[2]) or 0); ns.LedgerUpdate(); return end
    r = ns.MatchAny(M.repDown or {}, msg)
    if r then S.rep[r[1]] = (S.rep[r[1]] or 0) - (ns.Num(r[2]) or 0); ns.LedgerUpdate() end
end
local function OnLoot(_, msg)
    if not S or not ns.Str(msg) then return end
    local r, name = ns.MatchAny(ns.GainMatchers.lootSelf or {}, msg)
    if not r then return end
    local n = name:find("MULTIPLE") and (ns.Num(r[2]) or 1) or 1
    S.items = S.items + n
    local q
    local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if GII then q = select(4, pcall(GII, r[1])) end      -- ok, name, link, quality
    if not q then
        local hex = r[1]:match("|c(%x%x%x%x%x%x%x%x)")
        local BY_HEX = { ff9d9d9d = 0, ffffffff = 1, ff1eff00 = 2, ff0070dd = 3, ffa335ee = 4, ffff8000 = 5 }
        q = hex and BY_HEX[hex:lower()]
    end
    if type(q) == "number" then S.quality[q] = (S.quality[q] or 0) + n end
    ns.LedgerUpdate()
end

-- ------------------------------------------------------------ the bar
-- the chat window the bar sits on: the one chosen in the options (by name), else the one named "Gains",
-- else the first window 1..10 that shows loot
local function TargetFrame()
    local fallback
    local want = ns.P().ledgerWindow
    if want and want ~= "AUTO" then
        for _, cf in ipairs(ns.ChatFrames()) do
            if GetChatWindowInfo and GetChatWindowInfo(cf:GetID()) == want then return cf end
        end
    end
    for _, cf in ipairs(ns.ChatFrames()) do
        local name = GetChatWindowInfo and GetChatWindowInfo(cf:GetID())
        if name == "Gains" then return cf end
        local list = cf.messageTypeList
        if not fallback and type(list) == "table" then
            for _, g in pairs(list) do if g == "LOOT" then fallback = cf; break end end
        end
    end
    return fallback
end

-- names of the chat windows in use (for the options' list)
function ns.ChatWindowNames()
    local out = {}
    for _, cf in ipairs(ns.ChatFrames()) do
        local name, _, _, _, _, _, shown, _, docked = GetChatWindowInfo(cf:GetID())
        if name and name ~= "" and (shown or docked) then out[#out + 1] = name end
    end
    return out
end

-- where the bar goes (pure: tested in the fake client). The bar sits in the tab row, ABOVE the window, so it never
-- covers chat lines: from the right end of the window's tabs (tabsRight, nil = no tab) to the window's right edge.
-- When that room is too narrow, it goes one row higher, over the whole width.
-- returns x offset from the window's left edge, y offset above its top, width
function ns.LedgerSpot(cfLeft, cfWidth, tabsRight, minW)
    minW = minW or 160
    local from = tabsRight and (tabsRight - cfLeft + 6) or 0
    if from < 0 then from = 0 end
    if cfWidth - from >= minW then return from, 4, cfWidth - from end
    return 0, 28, cfWidth
end

-- right end of the tabs shown just above a chat window
local function TabsRight(cf)
    local top, l, r = cf:GetTop(), cf:GetLeft(), cf:GetRight()
    if not (top and l and r) then return nil end
    local best
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local tab = _G["ChatFrame" .. i .. "Tab"]
        if tab and tab:IsShown() and tab:GetRight() and tab:GetBottom() then
            if math.abs(tab:GetBottom() - top) < 40 and tab:GetLeft() < r and tab:GetRight() > l then
                best = math.max(best or 0, tab:GetRight())
            end
        end
    end
    return best
end

local function Tooltip(self)
    if not S then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    local el = Now() - S.start
    GameTooltip:AddLine("Session · " .. ns.FormatDuration(el), 1, 0.54, 0.24)
    GameTooltip:AddDoubleLine("Gold earned", ns.FormatMoney(S.earned), 0.8, 0.8, 0.8)
    GameTooltip:AddDoubleLine("Gold spent", ns.FormatMoney(S.spent), 0.8, 0.8, 0.8)
    GameTooltip:AddDoubleLine("XP", ns.FormatBig(S.xp) .. (S.levels > 0 and ("  (" .. S.levels .. " level" .. (S.levels > 1 and "s" or "") .. ")") or ""), 0.8, 0.8, 0.8)
    GameTooltip:AddDoubleLine("Items looted", tostring(S.items), 0.8, 0.8, 0.8)
    local any
    for faction, v in pairs(S.rep) do
        if not any then GameTooltip:AddLine(" "); any = true end
        GameTooltip:AddDoubleLine(faction, (v > 0 and "+" or "") .. v, 0.8, 0.8, 0.8, 0.44, 0.72, 1)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Right-click twice: start a new session", 0.5, 0.52, 0.56)
    GameTooltip:Show()
end

local function BuildBar()
    bar = CreateFrame("Button", "FreeChatLedger", UIParent)
    bar:SetHeight(16)
    bar:SetFrameStrata("MEDIUM")
    local bg = bar:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.07, 0.074, 0.085, 0.75)
    local line = bar:CreateTexture(nil, "BORDER"); line:SetHeight(1); line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT")
    line:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.5)
    bar.bg, bar.line = bg, line
    text = bar:CreateFontString(nil, "OVERLAY")
    UI.SetFont(text, 11)
    text:SetPoint("LEFT", 6, 0); text:SetPoint("RIGHT", -6, 0); text:SetJustifyH("LEFT"); text:SetWordWrap(false)
    bar:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    bar:SetScript("OnEnter", Tooltip)
    bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bar:SetScript("OnClick", function(self, button)
        if button ~= "RightButton" then return end
        local now = GetTime()
        if self.armed and now - self.armed < 4 then
            self.armed = nil; ns.LedgerReset(); ns.Print("new session started.")
        else
            self.armed = now; ns.Print("right-click the bar again to start a new session.")
        end
    end)
    local acc = 0
    bar:SetScript("OnUpdate", function(self, el)
        acc = acc + el
        if acc < 0.25 then return end
        acc = 0
        local cf = ns.P().ledger and TargetFrame()
        -- was: on top of the window, over its first chat lines
        -- if cf then self:SetPoint("TOPLEFT", cf, "TOPLEFT", 0, 0); self:SetPoint("TOPRIGHT", cf, "TOPRIGHT", 0, 0) end
        if cf and cf:GetLeft() then
            -- the Free Chat buttons may sit at the right end of the tab row
            local reserve = ns.ButtonsReserve and ns.ButtonsReserve(cf, "TABS") or 0
            local x, y, w = ns.LedgerSpot(cf:GetLeft(), cf:GetWidth() - reserve, TabsRight(cf))
            local key = string.format("%d:%d:%d", x, y, w)
            if cf ~= self.cf or key ~= self.spot then
                self.cf, self.spot = cf, key
                self:ClearAllPoints()
                self:SetPoint("BOTTOMLEFT", cf, "TOPLEFT", x, y)
                self:SetWidth(w)
            end
        elseif cf ~= self.cf then
            self.cf, self.spot = cf, nil
            self:ClearAllPoints()
        end
        self:SetAlpha((cf and cf:IsVisible()) and 1 or 0)
        self:EnableMouse(cf and cf:IsVisible() and true or false)
    end)
end

-- with the Free Chat look the bar is plain text in the tab row (no box of its own); right-aligned
function ns.LedgerFlat(flat)
    if not bar then return end
    bar.bg:SetShown(not flat); bar.line:SetShown(not flat)
    text:SetJustifyH(flat and "RIGHT" or "LEFT")
end

function ns.LedgerUpdate()
    if not (bar and S) then return end
    local cur, max = UnitXP("player"), UnitXPMax("player")
    local togo = (not ns.IsSecret(cur) and not ns.IsSecret(max) and max and cur) and (max - cur) or nil
    text:SetText((ns.LedgerText(S, Now() - S.start, togo)))
end

ns.Module("ledger", function()
    local db = ns.GetDB()
    db.account.sessions = db.account.sessions or {}
    S = db.account.sessions[CharKey()]
    if not S then   -- 05/12: saved before under the first name (LibFreeProfiles 4): take it over
        local first, realm = UnitName("player") or "?", GetRealmName and GetRealmName() or ""
        local oldKey = (realm ~= "" and (first .. " - " .. realm)) or first
        if db.account.sessions[oldKey] and oldKey ~= CharKey() then S = db.account.sessions[oldKey]; db.account.sessions[CharKey()] = S end
    end
    lastMoney = GetMoney and GetMoney() or 0
    lastXP, lastMax = UnitXP("player"), UnitXPMax("player")
    BuildBar()
    ns.On("PLAYER_ENTERING_WORLD", function(_, isLogin, isReload)
        -- a real login starts a new session; a /reload or a loading screen keeps it
        if isLogin or not S then ns.LedgerReset() end
        lastMoney = GetMoney(); lastXP, lastMax = UnitXP("player"), UnitXPMax("player")
        ns.LedgerUpdate()
    end)
    ns.On("PLAYER_MONEY", OnMoney)
    ns.On("PLAYER_XP_UPDATE", OnXP)
    ns.On("CHAT_MSG_COMBAT_FACTION_CHANGE", OnRep)
    ns.On("CHAT_MSG_LOOT", OnLoot)
    C_Timer.NewTicker(30, function() ns.LedgerUpdate() end)
end)
