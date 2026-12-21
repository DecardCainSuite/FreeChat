-- Free Chat - the look of the chat windows (0.4): our own background behind each window (Braise / Verre / none),
-- flat tabs with unread counts, fonts, fading, resize grips, and one shared background for separate windows on
-- the same row ("strip"). Every setting is general (P().look) and may be overridden per chat window
-- (P().windows[<window name>]).
--
-- Game rules kept (see Core.lua): our backgrounds are our own frames, parented to UIParent and anchored to the
-- window; the game's own background, tab textures and resize grip are only set to alpha 0 and held there by a
-- post-hook on SetAlpha (never hidden, re-parented, replaced or emptied). Fonts and fading are set through the
-- window's own widget methods (as the game's chat options do). Unread counts come from a post-hook on AddMessage
-- whose body only touches our own frames. Only windows 1-10.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local LFM = LibStub("LibFreeMedia-1.0", true)
local WHITE = "Interface\\Buttons\\WHITE8x8"

-- ------------------------------------------------------------ settings: general, or the window's own
local PRESET = { BRAISE = { idle = 35, hover = 85 }, VERRE = { idle = 0, hover = 50 }, NONE = { idle = 0, hover = 0 } }
ns.LOOK_PRESET = PRESET

function ns.WinName(cf)
    if not (cf and cf.GetID and GetChatWindowInfo) then return nil end
    local ok, name = pcall(GetChatWindowInfo, cf:GetID())
    if ok and type(name) == "string" and not ns.IsSecret(name) then return name end
end

-- the value of a look setting for a window: its own value, else the general one
function ns.WinGet(cf, key)
    local p = ns.P()
    local name = ns.WinName(cf)
    local own = name and p.windows and p.windows[name]
    if own and own[key] ~= nil then return own[key] end
    return p.look and p.look[key]
end
-- pure version used by the options and the tests: general table, own table, key
function ns.Resolve(general, own, key)
    if own and own[key] ~= nil then return own[key] end
    return general and general[key]
end
function ns.WinSet(name, key, value)
    local p = ns.P()
    p.windows = p.windows or {}
    p.windows[name] = p.windows[name] or {}
    p.windows[name][key] = value
end
-- background opacity wanted (0..1) for a style, a state and the settings (pure)
function ns.BgAlpha(style, idle, hover, isHover, inCombat, combatHide)
    if style == "NONE" then return 0 end
    if inCombat and combatHide then return 0 end
    local v = isHover and hover or idle
    v = tonumber(v) or 0
    return math.max(0, math.min(100, v)) / 100
end

-- ------------------------------------------------------------ holding a game widget at alpha 0
local held = setmetatable({}, { __mode = "k" })     -- widget -> wanted alpha (nil = let the game do it)
local hooked = setmetatable({}, { __mode = "k" })
local function Hold(w, alpha)
    if type(w) ~= "table" or not w.SetAlpha then return end
    held[w] = alpha
    if alpha == nil then return end
    if not hooked[w] then
        hooked[w] = true
        hooksecurefunc(w, "SetAlpha", function(self, a)
            local want = held[self]
            if want ~= nil and a ~= want then self:SetAlpha(want) end
        end)
    end
    if w:GetAlpha() ~= alpha then w:SetAlpha(alpha) end
end
ns.HoldAlpha = Hold

-- ------------------------------------------------------------ per-window state
local W = {}                     -- cf -> { bg = frame, tab = ..., unread = n, ur, ug, ub, hoverA }
ns.SkinState = W

local function TabOf(cf)
    local n = cf.GetName and cf:GetName()
    return n and _G[n .. "Tab"]
end
local function TabText(tab)
    if not tab then return nil end
    local t = tab.Text
    if type(t) ~= "table" then t = tab.GetName and tab:GetName() and _G[tab:GetName() .. "Text"] end
    return type(t) == "table" and t or nil
end

local function Selected()
    if FCFDock_GetSelectedWindow and GENERAL_CHAT_DOCK then
        local ok, cf = pcall(FCFDock_GetSelectedWindow, GENERAL_CHAT_DOCK)
        if ok then return cf end
    end
    return SELECTED_CHAT_FRAME
end
local function IsSelected(cf)
    if not cf.isDocked then return cf:IsVisible() end
    return Selected() == cf
end

local function NewBg()
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetFrameStrata("BACKGROUND")
    f:SetFrameLevel(0)
    f:EnableMouse(false)
    f.fill = f:CreateTexture(nil, "BACKGROUND"); f.fill:SetAllPoints(); f.fill:SetTexture(WHITE)
    f.fill:SetVertexColor(C.bg[1], C.bg[2], C.bg[3], 1)
    f.edge = {}
    for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        local t = f:CreateTexture(nil, "BORDER"); t:SetTexture(WHITE); t:SetVertexColor(1, 1, 1, 0.06)
        if side == "TOP" or side == "BOTTOM" then t:SetHeight(1); t:SetPoint(side .. "LEFT"); t:SetPoint(side .. "RIGHT")
        else t:SetWidth(1); t:SetPoint("TOP" .. side); t:SetPoint("BOTTOM" .. side) end
        f.edge[i] = t
    end
    -- the thin line under the tab row
    f.rule = f:CreateTexture(nil, "BORDER"); f.rule:SetTexture(WHITE); f.rule:SetVertexColor(1, 1, 1, 0.07); f.rule:SetHeight(1)
    f.seps = {}
    f.a = 0
    f:SetAlpha(0)
    return f
end

-- rectangle drawn around a window: tabs above, a little room on the sides
local TAB_ROOM, SIDE, BOTTOM = 24, 4, 4
local function Rect(cf)
    local l, r, b, t = cf:GetLeft(), cf:GetRight(), cf:GetBottom(), cf:GetTop()
    if not (l and r and b and t) then return nil end
    return l - SIDE, r + SIDE, b - BOTTOM, t + TAB_ROOM
end

local function PlaceBg(f, l, r, b, t, ruleY)
    -- chat windows and our frames are both children of UIParent at scale 1: same units
    local key = string.format("%d:%d:%d:%d", l, r, b, t)
    if f.key == key then return end
    f.key = key
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
    f:SetSize(math.max(1, r - l), math.max(1, t - b))
    f.rule:ClearAllPoints()
    f.rule:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -TAB_ROOM)
    f.rule:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -TAB_ROOM)
end

-- ------------------------------------------------------------ tabs
local function SkinTab(cf, st)
    local tab = TabOf(cf)
    if not tab or st.tabSkinned then return end
    st.tabSkinned = true
    st.tab = tab
    -- the game's tab textures (normal, active, highlight, glow) at alpha 0
    for _, rg in ipairs({ tab:GetRegions() }) do
        if rg.IsObjectType and rg:IsObjectType("Texture") then Hold(rg, 0) end
    end
    if tab.glow then Hold(tab.glow, 0) end
    -- ours: orange underline (selected), soft hover, unread count
    st.line = tab:CreateTexture(nil, "OVERLAY"); st.line:SetTexture(WHITE)
    st.line:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1); st.line:SetHeight(2)
    st.line:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 6, 1); st.line:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -6, 1)
    st.hl = tab:CreateTexture(nil, "ARTWORK"); st.hl:SetTexture(WHITE); st.hl:SetVertexColor(1, 1, 1, 0.05); st.hl:SetAllPoints(); st.hl:Hide()
    tab:HookScript("OnEnter", function() st.hl:Show() end)
    tab:HookScript("OnLeave", function() st.hl:Hide() end)
    st.badge = tab:CreateFontString(nil, "OVERLAY"); UI.SetFont(st.badge, 11)
    local fs = TabText(tab)
    if fs then
        st.badge:SetPoint("LEFT", fs, "RIGHT", 4, 0)
        UI.SetFont(fs, 13)
        -- the game recolours tab text when a tab is selected or flashes: keep our colours
        hooksecurefunc(fs, "SetTextColor", function(self)
            if st.colouring or not ns.P().look.skin then return end
            st.colouring = true
            local sel = IsSelected(cf)
            local c = sel and C.text or C.dim
            self:SetTextColor(c[1], c[2], c[3], 1)
            st.colouring = false
        end)
    else
        st.badge:SetPoint("RIGHT", tab, "RIGHT", -4, 0)
    end
end

local function TabState(cf, st)
    local tab = st.tab
    if not tab then return end
    local sel = IsSelected(cf)
    st.line:SetShown(sel)
    local fs = TabText(tab)
    if fs and not st.colouring and st.sel ~= sel then
        st.sel = sel
        st.colouring = true
        local c = sel and C.text or C.dim
        fs:SetTextColor(c[1], c[2], c[3], 1)
        st.colouring = false
    end
    if sel then st.unread = 0 end
    -- flash (look.flashTabs, off by default): a tab with unread lines pulses softly; opening it resets unread, which
    -- stops the pulse. The label alpha is put back to 1 once when it stops.
    local label = TabText(tab)
    if label and label.SetAlpha then
        if ns.WinGet(cf, "flashTabs") and not sel and (st.unread or 0) > 0 then
            local now = GetTime and GetTime() or 0
            label:SetAlpha(0.45 + 0.55 * (0.5 + 0.5 * math.sin(now * 5)))
            st.flashing = true
        elseif st.flashing then
            label:SetAlpha(1)
            st.flashing = false
        end
    end
    if ns.WinGet(cf, "badges") and (st.unread or 0) > 0 then
        st.badge:SetText(string.format("|cff%02x%02x%02x%d|r", math.floor((st.ur or 1) * 255), math.floor((st.ug or 0.54) * 255),
            math.floor((st.ub or 0.24) * 255), math.min(st.unread, 99)))
        st.badge:Show()
    else st.badge:Hide() end
    -- tab visibility: ALWAYS / HOVER (the game's own fading) / NEVER
    local mode = ns.WinGet(cf, "tabs")
    if mode == "SIDE" then
        -- side tabs are drawn by the display layer; without it, the game's tabs on mouse over
        if ns.SideTabsOn and ns.SideTabsOn(cf) then mode = "NEVER" else mode = "HOVER" end
    end
    if mode == "ALWAYS" then Hold(tab, (tab:IsShown() and 1) or nil)
    elseif mode == "NEVER" then Hold(tab, 0)
    else Hold(tab, nil) end
end

-- ------------------------------------------------------------ fonts, fading, grips
local function ApplyText(cf)
    local size = tonumber(ns.WinGet(cf, "fontSize")) or 14
    local outline = ns.WinGet(cf, "outline") or "NONE"
    local bg = ns.WinGet(cf, "bg")
    if LFM then LFM:SetFont(cf, ns.P().font or "ARIALN", size, outline)
    elseif cf.SetFont then pcall(cf.SetFont, cf, "Fonts\\ARIALN.TTF", size, "") end
    if cf.SetShadowOffset then
        if outline == "NONE" then
            -- text without a background needs a stronger shadow to stay readable on any ground
            cf:SetShadowColor(0, 0, 0, 1)
            if bg == "BRAISE" then cf:SetShadowOffset(1, -1) else cf:SetShadowOffset(1.5, -1.5) end
        else cf:SetShadowOffset(0, 0) end
    end
    local fade = tonumber(ns.WinGet(cf, "fade")) or 0
    if cf.SetFading then
        if fade > 0 then cf:SetFading(true); if cf.SetTimeVisible then cf:SetTimeVisible(fade) end
        else cf:SetFading(false) end
    end
end

local function GripOf(cf)
    local n = cf.GetName and cf:GetName()
    local g = (n and _G[n .. "ResizeButton"]) or cf.ResizeButton
    return type(g) == "table" and g or nil
end
local function GameBg(cf)
    local n = cf.GetName and cf:GetName()
    local g = (n and _G[n .. "Background"]) or cf.Background
    return type(g) == "table" and g or nil
end

-- ------------------------------------------------------------ the strip: windows side by side on one row
-- groups: list of windows (rects { l, r, b, t, cf }) -> list of groups (each a list, left to right). Pure.
function ns.StripGroups(rects)
    table.sort(rects, function(a, b) return a.l < b.l end)
    local groups = {}
    for _, r in ipairs(rects) do
        local placed
        for _, g in ipairs(groups) do
            local last = g[#g]
            if math.abs(last.b - r.b) <= 30 and math.abs(last.t - r.t) <= 80 and r.l - last.r <= 60 and r.l >= last.l then
                g[#g + 1] = r; placed = true; break
            end
        end
        if not placed then groups[#groups + 1] = { r } end
    end
    local out = {}
    for _, g in ipairs(groups) do if #g >= 2 then out[#out + 1] = g end end
    return out
end

local strips = {}                -- pool of strip backgrounds
local function StripFrame(i)
    if not strips[i] then strips[i] = NewBg() end
    return strips[i]
end

-- ------------------------------------------------------------ the main pass (every 0.1 s)
local function IsHover(cf, st)
    if cf:IsMouseOver(TAB_ROOM + 6, -6, -6, 6) then return true end
    if st.tab and st.tab:IsMouseOver() then return true end
    local eb = cf.editBox or (cf.GetName and _G[cf:GetName() .. "EditBox"])
    if eb and eb.HasFocus and eb:HasFocus() then return true end
    if ns.ButtonsHover and ns.ButtonsHover(cf) then return true end
    return false
end

local function Step(f, want, el)
    local a = f.a or 0
    if a ~= want then
        local speed = el * 4
        if a < want then a = math.min(want, a + speed) else a = math.max(want, a - speed) end
        f.a = a
        f:SetAlpha(a)
    end
end

local function Pass(el)
    local p = ns.P()
    local look = p.look
    local combat = (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player"))
    if not look.skin then
        for cf, st in pairs(W) do if st.bg then st.bg:Hide() end end
        for _, f in ipairs(strips) do f:Hide() end
        return
    end
    -- which windows belong to a strip
    local rects = {}
    for _, cf in ipairs(ns.ChatFrames()) do
        local st = W[cf]
        -- a docked window takes part when it is the one shown in the dock (window 1's place)
        if st and cf:IsVisible() and ns.WinGet(cf, "strip") and ns.WinGet(cf, "bg") ~= "NONE" then
            local l, r, b, t = Rect(cf)
            if l then rects[#rects + 1] = { l = l, r = r, b = b, t = t, cf = cf } end
        end
    end
    -- docked windows: the dock is one rectangle, take the selected one
    local inStrip = {}
    local groups = ns.StripGroups(rects)
    for i, g in ipairs(groups) do
        local f = StripFrame(i)
        local l, r, b, t = g[1].l, g[#g].r, math.huge, -math.huge
        local hover, alphaIdle, alphaHover, style = false, 0, 0, "VERRE"
        for _, x in ipairs(g) do
            inStrip[x.cf] = true
            b = math.min(b, x.b); t = math.max(t, x.t)
            hover = hover or IsHover(x.cf, W[x.cf])
            alphaIdle = math.max(alphaIdle, tonumber(ns.WinGet(x.cf, "idle")) or 0)
            alphaHover = math.max(alphaHover, tonumber(ns.WinGet(x.cf, "hover")) or 0)
            if ns.WinGet(x.cf, "bg") == "BRAISE" then style = "BRAISE" end
        end
        PlaceBg(f, l, r, b, t)
        for j = 1, #g - 1 do
            local s = f.seps[j]
            if not s then s = f:CreateTexture(nil, "BORDER"); s:SetTexture(WHITE); s:SetVertexColor(1, 1, 1, 0.08); s:SetWidth(1); f.seps[j] = s end
            local x = (g[j].r + g[j + 1].l) / 2 - l
            s:ClearAllPoints(); s:SetPoint("TOPLEFT", f, "TOPLEFT", x, -4); s:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", x, 4); s:Show()
        end
        for j = #g, #f.seps do f.seps[j]:Hide() end
        f:Show()
        Step(f, ns.BgAlpha(style, alphaIdle, alphaHover, hover, combat, look.combatHide), el)
    end
    for i = #groups + 1, #strips do strips[i]:Hide(); strips[i].a = 0 end

    for cf, st in pairs(W) do
        local shown = cf:IsVisible()
        local hover = shown and IsHover(cf, st) or false
        st.hover = hover
        if st.bg then
            if shown and not inStrip[cf] then
                local l, r, b, t = Rect(cf)
                if l then PlaceBg(st.bg, l, r, b, t) end
                st.bg:Show()
                local style = ns.WinGet(cf, "bg")
                Step(st.bg, ns.BgAlpha(style, ns.WinGet(cf, "idle"), ns.WinGet(cf, "hover"), hover, combat, look.combatHide), el)
            else
                st.bg:Hide(); st.bg.a = 0; st.bg:SetAlpha(0)
            end
        end
        TabState(cf, st)
        local grip = GripOf(cf)
        if grip then Hold(grip, (ns.WinGet(cf, "grips") == "ALWAYS" or hover) and 1 or 0) end
    end
end

-- ------------------------------------------------------------ set up / apply
local function Setup(cf)
    if W[cf] then return W[cf] end
    local st = { unread = 0 }
    W[cf] = st
    st.bg = NewBg()
    SkinTab(cf, st)
    -- unread count: lines added while the window is not the one you look at
    hooksecurefunc(cf, "AddMessage", function(self, text, r, g, b)
        local s = W[self]
        if not s or IsSelected(self) then return end
        s.unread = (s.unread or 0) + 1
        if type(r) == "number" and not ns.IsSecret(r) then s.ur, s.ug, s.ub = r, g, b end
    end)
    return st
end

function ns.ApplySkin()
    local p = ns.P()
    for _, cf in ipairs(ns.ChatFrames()) do
        if p.look.skin then
            local st = Setup(cf)
            Hold(GameBg(cf), 0)
            -- the game's window frame textures shown on mouse over (border corners, background)
            local n = cf:GetName()
            for _, t in ipairs(CHAT_FRAME_TEXTURES or {}) do
                local tex = n and _G[n .. t]
                if type(tex) == "table" then Hold(tex, 0) end
            end
            ApplyText(cf)
        else
            -- back to the game: release everything we held, at the window's own background opacity (the game's
            -- "Background" setting of the window; 1 made the backgrounds solid black, 03/12)
            local alpha = DEFAULT_CHATFRAME_ALPHA or 0.25
            if GetChatWindowInfo and cf.GetID then
                local ok, _, _, _, _, a = pcall(GetChatWindowInfo, cf:GetID())
                if ok and type(a) == "number" and not ns.IsSecret(a) then alpha = a end
            end
            Hold(GameBg(cf), nil)
            local n = cf:GetName()
            for _, t in ipairs(CHAT_FRAME_TEXTURES or {}) do
                local tex = n and _G[n .. t]
                if type(tex) == "table" and held[tex] then held[tex] = nil; tex:SetAlpha(alpha) end
            end
            local st = W[cf]
            if st and st.tab then
                for _, rg in ipairs({ st.tab:GetRegions() }) do
                    if rg.IsObjectType and rg:IsObjectType("Texture") and held[rg] then held[rg] = nil; rg:SetAlpha(1) end
                end
                held[st.tab] = nil
                st.line:Hide(); st.badge:Hide()
            end
            if GameBg(cf) then GameBg(cf):SetAlpha(alpha) end
        end
    end
    if ns.LedgerFlat then ns.LedgerFlat(p.look.skin) end
end

ns.Module("skin", function()
    ns.Safe("skin", ns.ApplySkin)
    local driver = CreateFrame("Frame")
    local acc = 0
    driver:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.05 then return end
        ns.Safe("skin pass", Pass, acc)
        acc = 0
    end)
    ns.OnSetting(function() ns.Safe("skin", ns.ApplySkin) end)
    ns.On("UPDATE_CHAT_WINDOWS", function() C_Timer.After(0.2, function() ns.Safe("skin", ns.ApplySkin) end) end)
    ns.On("UPDATE_FLOATING_CHAT_WINDOWS", function() C_Timer.After(0.2, function() ns.Safe("skin", ns.ApplySkin) end) end)
    ns.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(1, function() ns.Safe("skin", ns.ApplySkin) end) end)
end)
