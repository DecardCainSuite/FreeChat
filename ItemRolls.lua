-- Free Chat - item rolls: one window per item you can roll on (Need / Greed / Pass), opened by the game's
-- START_LOOT_ROLL and closed after CANCEL_LOOT_ROLL. Layout, top to bottom, all in fixed places so nothing overlaps:
--   header: item icon, item name (its quality colour), a close cross
--   the picks: up to three lines from the chat that name the item, cut at the window's edge (never wrapped)
--   time left: a thin bar
--   the buttons: Need, Greed, Pass, side by side, the same width
-- Its own drawing: nothing is copied from another addon.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

local W = 280
local PAD = 8
local ICON = 32
local ROWS = 3                   -- lines of picks shown
local ROW_H = 14
local BTN_H = 22
local BTN_GAP = 6
local BAR_H = 3
local HEAD_H = 40
local H = PAD + HEAD_H + 4 + ROWS * ROW_H + 6 + BAR_H + 6 + BTN_H + PAD
local SHOW_AFTER = 8             -- seconds a window stays after the game closed its roll
local frames = {}                -- rollID -> frame
local order = {}                 -- rollIDs, oldest first
local TYPE = { pass = 0, need = 1, greed = 2 }

-- pure: is this chat line about the item (its link is in the text)?
function ns.ItemRollLineFor(msg, link)
    if type(msg) ~= "string" or type(link) ~= "string" or link == "" then return false end
    return msg:find(link, 1, true) ~= nil
end

-- pure: a chat line as plain text: no colour codes, no link codes (the item name stays)
function ns.ItemRollPlain(msg)
    if type(msg) ~= "string" then return "" end
    local s = msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    s = s:gsub("|H.-|h(.-)|h", "%1")
    s = s:gsub("|T.-|t", "")
    return s
end

local function Relayout()
    local y = 0
    for _, id in ipairs(order) do
        local f = frames[id]
        if f and f:IsShown() then
            f:ClearAllPoints()
            f:SetPoint("TOP", UIParent, "TOP", 0, -170 - y)
            y = y + H + 6
        end
    end
end

local function Button(parent, label, index, rollType)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(BTN_H)
    local usable = W - 2 * PAD - 2 * BTN_GAP
    local w = usable / 3
    b:SetWidth(w)
    b:SetPoint("BOTTOMLEFT", PAD + (index - 1) * (w + BTN_GAP), PAD)
    local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(unpack(C.control))
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(unpack(C.hover))
    b.t = b:CreateFontString(nil, "OVERLAY"); UI.SetFont(b.t, 12); b.t:SetPoint("CENTER"); b.t:SetText(label); b.t:SetTextColor(unpack(C.text))
    b.rollType = rollType
    return b
end

local function Make(id)
    local f = CreateFrame("Frame", "FreeChatItemRoll" .. id, UIParent)
    f:SetSize(W, H); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true)
    local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(unpack(C.bg))
    local top = f:CreateTexture(nil, "BORDER"); top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetColorTexture(unpack(C.accent))

    -- header
    f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetSize(ICON, ICON); f.icon:SetPoint("TOPLEFT", PAD, -PAD - 2)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.name = f:CreateFontString(nil, "OVERLAY"); UI.SetFont(f.name, 13)
    f.name:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 8, -2); f.name:SetPoint("RIGHT", -24, 0)
    f.name:SetJustifyH("LEFT"); f.name:SetWordWrap(false)

    local x = CreateFrame("Button", nil, f); x:SetSize(18, 18); x:SetPoint("TOPRIGHT", -4, -4)
    local xt = x:CreateFontString(nil, "OVERLAY"); UI.SetFont(xt, 15); xt:SetPoint("CENTER"); xt:SetText("×"); xt:SetTextColor(unpack(C.dim))
    x:SetScript("OnClick", function() f:Hide(); Relayout() end)

    -- the picks: a box with its own clip, so a long line is cut at the edge and never runs under the buttons
    local box = CreateFrame("Frame", nil, f)
    box:SetPoint("TOPLEFT", PAD, -(PAD + HEAD_H + 4))
    box:SetPoint("TOPRIGHT", -PAD, -(PAD + HEAD_H + 4))
    box:SetHeight(ROWS * ROW_H)
    box:SetClipsChildren(true)
    f.rows = {}
    for i = 1, ROWS do
        local fs = box:CreateFontString(nil, "OVERLAY"); UI.SetFont(fs, 11)
        fs:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H); fs:SetPoint("RIGHT", 0, 0)
        fs:SetJustifyH("LEFT"); fs:SetWordWrap(false); fs:SetTextColor(unpack(C.dim))
        f.rows[i] = fs
    end

    -- time left
    local barY = PAD + BTN_H + 6
    f.barBg = f:CreateTexture(nil, "BORDER"); f.barBg:SetHeight(BAR_H)
    f.barBg:SetPoint("BOTTOMLEFT", PAD, barY); f.barBg:SetPoint("BOTTOMRIGHT", -PAD, barY); f.barBg:SetColorTexture(0.2, 0.2, 0.22, 1)
    f.bar = f:CreateTexture(nil, "ARTWORK"); f.bar:SetHeight(BAR_H)
    f.bar:SetPoint("BOTTOMLEFT", f.barBg); f.bar:SetColorTexture(unpack(C.accent))

    -- buttons
    f.need = Button(f, "Need", 1, TYPE.need)
    f.greed = Button(f, "Greed", 2, TYPE.greed)
    f.pass = Button(f, "Pass", 3, TYPE.pass)
    for _, b in ipairs({ f.need, f.greed, f.pass }) do
        b:SetScript("OnClick", function(self)
            if f.rollID then pcall(RollOnLoot, f.rollID, self.rollType) end
        end)
    end

    f:SetScript("OnUpdate", function(self)
        if self.ends then
            local left = self.ends - GetTime()
            if left <= 0 then self.ends = nil; self.bar:SetWidth(0.01)
            else self.bar:SetWidth(math.max(0.01, (W - 2 * PAD) * left / (self.total or 60))) end
        end
        if self.hideAt and GetTime() >= self.hideAt then self.hideAt = nil; self:Hide(); Relayout() end
    end)
    f:Hide()
    return f
end

local function Show(rollID, rollTime)
    local f = frames[rollID]
    if not f then
        f = Make(rollID)
        frames[rollID] = f
        order[#order + 1] = rollID
        -- forget the oldest windows that are closed, so the list stays short
        while #order > 12 do
            local old = table.remove(order, 1)
            if frames[old] and not frames[old]:IsShown() then frames[old] = nil else table.insert(order, 1, old); break end
        end
    end
    f.rollID = rollID
    f.list = nil
    for _, fs in ipairs(f.rows) do fs:SetText("") end
    f.hideAt = nil

    local ok, icon, name, _, quality, _, canNeed, canGreed = pcall(GetLootRollItemInfo, rollID)
    local okL, link = pcall(GetLootRollItemLink, rollID)
    if not (okL and type(link) == "string") then link = nil end
    f.link = link
    f.icon:SetTexture(ok and icon or nil)
    -- the name in the item's quality colour, plain text (the link itself is kept for matching chat lines)
    local shown = (ok and type(name) == "string" and name) or ns.ItemRollPlain(link or "") or "Item"
    if shown == "" then shown = "Item" end
    local col = (ok and type(quality) == "number" and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]) or nil
    f.name:SetText(shown)
    if col then f.name:SetTextColor(col.r, col.g, col.b) else f.name:SetTextColor(unpack(C.text)) end

    f.need:SetEnabled(not (ok and canNeed == false)); f.need:SetAlpha(ok and canNeed == false and 0.4 or 1)
    f.greed:SetEnabled(not (ok and canGreed == false)); f.greed:SetAlpha(ok and canGreed == false and 0.4 or 1)
    local ms = tonumber(rollTime)
    f.total = (ms and ms > 0) and ms / 1000 or 60
    f.ends = GetTime() + f.total
    f:Show()
    Relayout()
end

local function Close(rollID)
    local f = frames[rollID]
    if not f or not f:IsShown() then return end
    -- the game closes its roll; keep ours a few seconds, for the winner line that may come after
    f.ends = nil; f.bar:SetWidth(0.01)
    f.hideAt = GetTime() + SHOW_AFTER
end

ns.Module("itemrolls", function()
    ns.On("START_LOOT_ROLL", function(_, rollID, rollTime)
        if not ns.P().itemRolls then return end
        rollID = tonumber(rollID)
        if rollID then Show(rollID, rollTime) end
    end)
    ns.On("CANCEL_LOOT_ROLL", function(_, rollID)
        rollID = tonumber(rollID)
        if rollID then Close(rollID) end
    end)
    ns.On("CANCEL_ALL_LOOT_ROLLS", function()
        for id in pairs(frames) do Close(id) end
    end)
    ns.On("CHAT_MSG_LOOT", function(_, msg)
        if not ns.P().itemRolls or type(msg) ~= "string" then return end
        for _, id in ipairs(order) do
            local f = frames[id]
            if f and f:IsShown() and ns.ItemRollLineFor(msg, f.link) then
                -- keep the last lines about this item; the box shows the newest ROWS of them
                f.list = f.list or {}
                table.insert(f.list, ns.ItemRollPlain(msg))
                while #f.list > ROWS do table.remove(f.list, 1) end
                for i, fs in ipairs(f.rows) do fs:SetText(f.list[i] or "") end
            end
        end
    end)
end)
