-- Free Chat - the edit box (0.4): a flat box whose border and label take the colour of the channel you write in,
-- a n / 255 counter, and five places: under the window (the game's place), above the tabs, at the top inside
-- the window, anywhere (moved with /fchat unlock), or under the window you last pointed at.
--
-- Rules kept (see Core.lua and the plan): nothing is hooked on the box. We only read it (GetText, GetAttribute)
-- from our own frame and from the EventRegistry callbacks ChatFrame.OnEditBoxShow / Hide. The game's textures of
-- the box are held at alpha 0 (post-hook on SetAlpha); our border is our own frame under it. Moving the box is a
-- plain SetPoint, done out of combat lockdown of the chat; its original anchors are kept and put back.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C
local WHITE = "Interface\\Buttons\\WHITE8x8"
local TAB_ROOM = 24

-- ------------------------------------------------------------ pure helpers (tested)
-- label shown for a chat type ("SAY", "WHISPER" + target, "CHANNEL" + number)
function ns.EditLabel(chatType, target, channelName)
    if not chatType then return "" end
    if chatType == "WHISPER" or chatType == "BN_WHISPER" then
        return "To " .. (ns.Short(target) or "?")
    elseif chatType == "CHANNEL" then
        return channelName or "Channel"
    elseif chatType == "INSTANCE_CHAT" then return "Instance"
    elseif chatType == "RAID_WARNING" then return "Raid warning"
    end
    local s = chatType:lower():gsub("_", " ")
    return (s:gsub("^%l", string.upper))
end
-- pure (0.5.2): upper case, but Battle.net name codes (|K...|k) are kept as they are, or they no longer show the name
function ns.UpperKeep(s)
    if type(s) ~= "string" then return s end
    local out, i = {}, 1
    while true do
        local a, b = s:find("|K.-|k", i)
        if not a then out[#out + 1] = s:sub(i):upper(); break end
        out[#out + 1] = s:sub(i, a - 1):upper(); out[#out + 1] = s:sub(a, b); i = b + 1
    end
    return table.concat(out)
end
-- text for the counter and whether it is close to the limit
function ns.EditCounter(text)
    local n = 0
    if type(text) == "string" then n = (strlenutf8 and strlenutf8(text)) or #text end
    return n .. " / 255", n >= 230
end
-- anchors of the box for a place: list of { point, relativeTo key ("cf" | "ui"), relPoint, x, y } (pure)
function ns.EditAnchors(pos, free, reserve, height)
    reserve = reserve or 0
    if pos == "ABOVE" then
        return { { "BOTTOMLEFT", "cf", "TOPLEFT", -4, TAB_ROOM + 4 }, { "BOTTOMRIGHT", "cf", "TOPRIGHT", 4 - reserve, TAB_ROOM + 4 } }
    elseif pos == "TOP" then
        return { { "TOPLEFT", "cf", "TOPLEFT", -2, -2 }, { "TOPRIGHT", "cf", "TOPRIGHT", 2 - reserve, -2 } }
    elseif pos == "FREE" and free then
        return { { "TOPLEFT", "ui", "BOTTOMLEFT", free[1], free[2] }, { "TOPRIGHT", "ui", "BOTTOMLEFT", free[1] + (free[3] or 420), free[2] } }
    elseif pos == "BELOW" or pos == "FOLLOW" or pos == "FREE" then
        return { { "TOPLEFT", "cf", "BOTTOMLEFT", -4, -4 }, { "TOPRIGHT", "cf", "BOTTOMRIGHT", 4 - reserve, -4 } }
    end
end

-- ------------------------------------------------------------ state
local S = {}                    -- eb -> { skin = frame, label, counter, orig = { points }, moved }

local function ChatTypeColor(chatType, eb)
    local key = chatType
    if chatType == "CHANNEL" then
        local t = eb.GetAttribute and eb:GetAttribute("channelTarget")
        if ns.Str(t) or type(t) == "number" then key = "CHANNEL" .. tostring(t) end
    end
    local info = ChatTypeInfo and (ChatTypeInfo[key] or ChatTypeInfo[chatType])
    if info and type(info.r) == "number" then return info.r, info.g, info.b end
    return 1, 1, 1
end

local function ChannelName(eb)
    local t = eb.GetAttribute and eb:GetAttribute("channelTarget")
    if ns.IsSecret(t) then return nil end
    local n = tonumber(t)
    if n and GetChannelName then
        local ok, _, name = pcall(GetChannelName, n)
        if ok and ns.Str(name) then return n .. ". " .. (name:match("^([^%s%-]+)") or name) end
    end
end

local function Skin(eb)
    local st = S[eb]
    if st then return st end
    st = {}
    S[eb] = st
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetFrameStrata(eb:GetFrameStrata() or "DIALOG")
    f:SetFrameLevel(math.max(0, (eb:GetFrameLevel() or 1) - 1))
    f:EnableMouse(false)
    f.fill = f:CreateTexture(nil, "BACKGROUND"); f.fill:SetAllPoints(); f.fill:SetColorTexture(C.panel[1], C.panel[2], C.panel[3], 0.92)
    f.edges = {}
    for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        local t = f:CreateTexture(nil, "BORDER"); t:SetTexture(WHITE)
        if side == "TOP" or side == "BOTTOM" then t:SetHeight(1); t:SetPoint(side .. "LEFT"); t:SetPoint(side .. "RIGHT")
        else t:SetWidth(1); t:SetPoint("TOP" .. side); t:SetPoint("BOTTOM" .. side) end
        f.edges[i] = t
    end
    f.pill = f:CreateTexture(nil, "ARTWORK"); f.pill:SetTexture(WHITE)
    f.label = f:CreateFontString(nil, "OVERLAY"); UI.SetFont(f.label, 11, "")
    f.label:SetPoint("LEFT", f, "LEFT", 10, 0)
    f.pill:SetPoint("TOPLEFT", f.label, "TOPLEFT", -5, 3); f.pill:SetPoint("BOTTOMRIGHT", f.label, "BOTTOMRIGHT", 5, -3)
    f.counter = f:CreateFontString(nil, "OVERLAY"); UI.SetFont(f.counter, 11, "")
    f.counter:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    f:Hide()
    st.skin = f
    -- keep the game's anchors to put them back later
    st.orig = {}
    for i = 1, (eb:GetNumPoints() or 0) do st.orig[i] = { eb:GetPoint(i) } end
    return st
end

local function HoldTextures(eb, on)
    for _, rg in ipairs({ eb:GetRegions() }) do
        if rg.IsObjectType and rg:IsObjectType("Texture") then
            if on then ns.HoldAlpha(rg, 0) else ns.HoldAlpha(rg, nil); rg:SetAlpha(1) end
        end
    end
    local header = eb.header or (eb.GetName and eb:GetName() and _G[eb:GetName() .. "Header"])
    if header then
        -- the game's "Say:" is replaced by our label only when the label is on
        if on and ns.P().editbox.label then ns.HoldAlpha(header, 0) else ns.HoldAlpha(header, nil); header:SetAlpha(1) end
    end
end

local function OwnerWindow(eb)
    return eb.chatFrame or (eb.GetName and _G[(eb:GetName() or ""):gsub("EditBox$", "")]) or ChatFrame1
end

-- the window the box goes with
local function HostFor(eb)
    local cfg = ns.P().editbox
    if cfg.pos == "FOLLOW" and ns.lastWindow and ns.lastWindow:IsVisible() then return ns.lastWindow end
    local owner = OwnerWindow(eb)
    if owner and owner:IsVisible() then return owner end
    if ns.buttonsHost and ns.buttonsHost:IsVisible() then return ns.buttonsHost end
    return owner
end

local function Place(eb)
    if ns.InLockdown() then return end
    local st = S[eb]
    if not st then return end
    local p = ns.P()
    local cfg = p.editbox
    if not p.look.skin or (cfg.pos == "BELOW" and (ns.ButtonsReserve and ns.ButtonsReserve(HostFor(eb), "BOTTOM") or 0) == 0) then
        -- the game's own anchors
        if st.moved then
            eb:ClearAllPoints()
            for _, pt in ipairs(st.orig) do eb:SetPoint(unpack(pt)) end
            st.moved = false
        end
        return
    end
    local host = HostFor(eb)
    local reserve = ns.ButtonsReserve and ns.ButtonsReserve(host, "BOTTOM") or 0
    local A = ns.EditAnchors(cfg.pos, cfg.free, reserve)
    if not A then return end
    eb:ClearAllPoints()
    for _, a in ipairs(A) do eb:SetPoint(a[1], a[2] == "ui" and UIParent or host, a[3], a[4], a[5]) end
    st.moved = true
end

local function Paint(eb)
    local st = S[eb]
    if not st then return end
    local f = st.skin
    local p = ns.P()
    local cfg = p.editbox
    if not (p.look.skin and cfg.skin) then f:Hide(); return end
    f:ClearAllPoints(); f:SetPoint("TOPLEFT", eb, "TOPLEFT", 4, -3); f:SetPoint("BOTTOMRIGHT", eb, "BOTTOMRIGHT", -4, 3)
    f:SetShown(eb:IsVisible())
    local chatType = eb.GetAttribute and eb:GetAttribute("chatType")
    if ns.IsSecret(chatType) then chatType = nil end
    local r, g, b = ChatTypeColor(chatType or "SAY", eb)
    local locked = ns.InLockdown()
    if locked then r, g, b = 1, 0.35, 0.24 end
    local borderOn = cfg.color == "BOTH" or cfg.color == "BORDER" or locked
    for _, e in ipairs(f.edges) do
        if borderOn then e:SetVertexColor(r, g, b, 0.6) else e:SetVertexColor(1, 1, 1, 0.12) end
    end
    if cfg.label then
        local target = eb.GetAttribute and eb:GetAttribute("tellTarget")
        local text = locked and "LOCKED" or ns.EditLabel(chatType or "SAY", ns.Str(target), chatType == "CHANNEL" and ChannelName(eb) or nil)
        f.label:SetText(ns.UpperKeep(text))
        local lc = (cfg.color == "BOTH" or cfg.color == "LABEL" or locked)
        if lc then f.label:SetTextColor(math.min(1, r + 0.1), math.min(1, g + 0.1), math.min(1, b + 0.1), 1); f.pill:SetVertexColor(r, g, b, 0.16)
        else f.label:SetTextColor(unpack(C.dim)); f.pill:SetVertexColor(1, 1, 1, 0.08) end
        f.label:Show(); f.pill:Show()
        -- keep the typed text clear of the label: the game's hidden header still sets the left inset from its
        -- full text ("1. General - Orgrimmar"), so the text started far right of our short label (0.5.2)
        local w = f.label:GetStringWidth()
        if eb.SetTextInsets and eb.GetTextInsets and not ns.IsSecret(w) and w then
            local l, rr, t, bt = eb:GetTextInsets()
            local want = math.floor(w + 0.5) + 26
            if not ns.IsSecret(l) and l and math.abs(l - want) > 1 then eb:SetTextInsets(want, rr, t, bt) end
        end
    else f.label:Hide(); f.pill:Hide() end
    if cfg.counter then
        local text = eb:GetText()
        local s, near = ns.EditCounter(ns.Str(text))
        f.counter:SetText(s); f.counter:SetTextColor(unpack(near and C.accent or C.muted)); f.counter:Show()
    else f.counter:Hide() end
end

function ns.ApplyEditBox()
    local p = ns.P()
    for _, eb in ipairs(ns.EditBoxes()) do
        local st = Skin(eb)
        local on = p.look.skin and p.editbox.skin
        HoldTextures(eb, on)
        if not ns.InLockdown() then
            st.origH = st.origH or eb:GetHeight()
            if on and p.editbox.height then eb:SetHeight(math.max(20, math.min(40, tonumber(p.editbox.height) or 26)) + 6)
            elseif st.origH then eb:SetHeight(st.origH) end
        end
        Place(eb)
        Paint(eb)
    end
end

-- ------------------------------------------------------------ moving it (/fchat unlock)
local mover
function ns.EditMover(show)
    ns.editMoverShown = show and true or false
    if not mover then
        mover = CreateFrame("Frame", "FreeChatEditMover", UIParent)
        mover:SetFrameStrata("HIGH"); mover:SetMovable(true); mover:EnableMouse(true); mover:SetClampedToScreen(true)
        mover:RegisterForDrag("LeftButton")
        local bg = mover:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.07, 0.074, 0.085, 0.55)
        for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
            local t = mover:CreateTexture(nil, "BORDER"); t:SetColorTexture(unpack(C.accent))
            if side == "TOP" or side == "BOTTOM" then t:SetHeight(1); t:SetPoint(side .. "LEFT"); t:SetPoint(side .. "RIGHT")
            else t:SetWidth(1); t:SetPoint("TOP" .. side); t:SetPoint("BOTTOM" .. side) end
        end
        local t = mover:CreateFontString(nil, "OVERLAY"); UI.SetFont(t, 12, "OUTLINE"); t:SetPoint("CENTER"); t:SetText("Free Chat edit box"); t:SetTextColor(unpack(C.accent))
        mover:SetResizable(true)
        if mover.SetResizeBounds then mover:SetResizeBounds(160, 20, 1600, 40) end
        local grip = CreateFrame("Button", nil, mover); grip:SetSize(12, 12); grip:SetPoint("BOTTOMRIGHT")
        local gt = grip:CreateTexture(nil, "OVERLAY"); gt:SetAllPoints(); gt:SetColorTexture(unpack(C.accent))
        grip:SetScript("OnMouseDown", function() mover:StartSizing("RIGHT") end)
        grip:SetScript("OnMouseUp", function() mover:StopMovingOrSizing(); mover.save() end)
        mover.save = function()
            local cfg = ns.P().editbox
            cfg.pos = "FREE"
            cfg.free = { math.floor(mover:GetLeft() + 0.5), math.floor(mover:GetTop() + 0.5), math.floor(mover:GetWidth() + 0.5) }
            ns.Changed()
        end
        mover:SetScript("OnDragStart", mover.StartMoving)
        mover:SetScript("OnDragStop", function() mover:StopMovingOrSizing(); mover.save() end)
    end
    if show then
        local eb = ChatFrame1EditBox or ns.EditBoxes()[1]
        mover:ClearAllPoints()
        local f = ns.P().editbox.free
        if f then mover:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", f[1], f[2]); mover:SetSize(f[3] or 420, 28)
        elseif eb and eb:GetLeft() then mover:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", eb:GetLeft(), eb:GetTop()); mover:SetSize(eb:GetWidth(), 28)
        else mover:SetPoint("CENTER"); mover:SetSize(420, 28) end
        mover:Show()
    else mover:Hide() end
end

ns.Module("editbox", function()
    ns.Safe("editbox", ns.ApplyEditBox)
    -- No EventRegistry callback on the edit box (OnEditBoxShow / Hide): on this client the rest of the box's showing
    -- then ran as Free Chat and wrote its autoCompleteParams (03/12). The driver below sees it appear instead.
    local wasShown = setmetatable({}, { __mode = "k" })
    -- light refresh from our own frame: colour, label, counter
    local driver = CreateFrame("Frame")
    local acc = 0
    driver:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.1 then return end
        acc = 0
        for _, cf in ipairs(ns.ChatFrames()) do
            if cf:IsVisible() and cf:IsMouseOver(TAB_ROOM, 0, 0, 0) then ns.lastWindow = cf; break end
        end
        for _, eb in ipairs(ns.EditBoxes()) do
            local vis = eb:IsVisible()
            if vis and not wasShown[eb] then ns.Safe("editbox show", function() Skin(eb); Place(eb) end) end
            wasShown[eb] = vis
        end
        for eb in pairs(S) do
            if eb:IsVisible() then ns.Safe("editbox paint", Paint, eb) elseif S[eb].skin:IsShown() then S[eb].skin:Hide() end
        end
    end)
    ns.OnSetting(function() ns.Safe("editbox", ns.ApplyEditBox) end)
    ns.On("PLAYER_ENTERING_WORLD", function() C_Timer.After(1, function() ns.Safe("editbox", ns.ApplyEditBox) end) end)
end)

-- LibFreeLayout 3: this addon's move mode joins the global unlock (Free Hub › Unlock all, /fhub unlock)
do local LFL = LibStub and LibStub("LibFreeLayout-1.0", true)
    if LFL and LFL.RegisterUnlock then LFL:RegisterUnlock("FreeChat", function(on) ns.EditMover(on) end, function() return ns.editMoverShown end) end end
