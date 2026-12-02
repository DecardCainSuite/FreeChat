-- Free Chat - roll tracker: /roll results gathered in a small table, best first.
-- A new series starts when nobody rolled for 60 seconds (or with the Clear button). Rolls outside 1-100 are shown
-- dimmed (they do not count for the winner). Reads the game's own format (RANDOM_ROLL_RESULT), any language.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

local rolls, lastRoll = {}, 0
local pattern
local win

-- pure: parse "Megas Magisos rolls 57 (1-100)" -> name, roll, low, high
function ns.ParseRoll(msg)
    pattern = pattern or ns.Pattern(RANDOM_ROLL_RESULT)
    local r = ns.Match(pattern, msg)
    if not r then return nil end
    return r[1], ns.Num(r[2]), ns.Num(r[3]), ns.Num(r[4])
end

-- pure: sorted copy, best valid roll first; ties keep the order they came in
function ns.SortRolls(list)
    local t = {}
    for i, r in ipairs(list) do t[i] = r end
    table.sort(t, function(a, b)
        local va, vb = a.low == 1 and a.high == 100, b.low == 1 and b.high == 100
        if va ~= vb then return va end
        if a.roll ~= b.roll then return a.roll > b.roll end
        return a.n < b.n
    end)
    return t
end

local ROWS = 12
local function Render()
    if not win then return end
    local sorted = ns.SortRolls(rolls)
    for i = 1, ROWS do
        local row, r = win.rows[i], sorted[i]
        if r then
            local valid = r.low == 1 and r.high == 100
            local color = (i == 1 and valid) and C.accent or (valid and C.text or C.muted)
            row.name:SetText(ns.Short(r.name) or r.name); row.name:SetTextColor(unpack(color))
            row.roll:SetText(r.roll .. (valid and "" or ("  (" .. r.low .. "-" .. r.high .. ")"))); row.roll:SetTextColor(unpack(color))
            row:Show()
        else row:Hide() end
    end
    win.count:SetText(#rolls == 0 and "no roll yet" or (#rolls .. " roll" .. (#rolls > 1 and "s" or "")))
    win:SetHeight(64 + math.max(1, math.min(#sorted, ROWS)) * 18)
end

local function Build()
    win = CreateFrame("Frame", "FreeChatRolls", UIParent)
    win:SetSize(220, 100); win:SetPoint("RIGHT", -240, 80)
    win:SetFrameStrata("MEDIUM"); win:EnableMouse(true); win:SetMovable(true); win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton"); win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing)
    local bg = win:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(unpack(C.bg))
    local top = win:CreateTexture(nil, "BORDER"); top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetColorTexture(unpack(C.accent))
    local title = win:CreateFontString(nil, "OVERLAY"); UI.SetFont(title, 13); title:SetPoint("TOPLEFT", 10, -9); title:SetText("Rolls"); title:SetTextColor(unpack(C.text))
    win.count = win:CreateFontString(nil, "OVERLAY"); UI.SetFont(win.count, 11); win.count:SetPoint("LEFT", title, "RIGHT", 8, 0); win.count:SetTextColor(unpack(C.muted))
    local close = CreateFrame("Button", nil, win); close:SetSize(18, 18); close:SetPoint("TOPRIGHT", -4, -4)
    local x = close:CreateFontString(nil, "OVERLAY"); UI.SetFont(x, 15); x:SetPoint("CENTER"); x:SetText("×"); x:SetTextColor(unpack(C.dim))
    close:SetScript("OnClick", function() win:Hide() end)
    win.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, win); row:SetHeight(18)
        row:SetPoint("TOPLEFT", 10, -30 - (i - 1) * 18); row:SetPoint("RIGHT", -10, 0)
        row.name = row:CreateFontString(nil, "OVERLAY"); UI.SetFont(row.name, 12); row.name:SetPoint("LEFT")
        row.roll = row:CreateFontString(nil, "OVERLAY"); UI.SetFont(row.roll, 12); row.roll:SetPoint("RIGHT")
        win.rows[i] = row
    end
    local clear = CreateFrame("Button", nil, win); clear:SetSize(60, 18); clear:SetPoint("BOTTOMRIGHT", -8, 6)
    local ct = clear:CreateFontString(nil, "OVERLAY"); UI.SetFont(ct, 11); ct:SetPoint("RIGHT"); ct:SetText("Clear"); ct:SetTextColor(unpack(C.accent))
    clear:SetScript("OnClick", function() wipe(rolls); Render() end)
    win:Hide()
end

function ns.ShowRolls(force)
    if not win then Build() end
    win:Show(); Render()
end

ns.Module("rolls", function()
    ns.On("CHAT_MSG_SYSTEM", function(_, msg)
        if not ns.P().rolls or not ns.Str(msg) then return end
        local name, roll, low, high = ns.ParseRoll(msg)
        if not name or not roll then return end
        local now = GetTime()
        if now - lastRoll > 60 then wipe(rolls) end
        lastRoll = now
        rolls[#rolls + 1] = { name = name, roll = roll, low = low or 1, high = high or 100, n = #rolls + 1 }
        if (win and win:IsShown()) or (ns.P().rollsAutoShow and IsInGroup and IsInGroup()) then ns.ShowRolls() end
    end)
end)
