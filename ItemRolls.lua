-- Adapted from Need (version 0.9.13, by PXY), MIT licence: see LICENSE-Need.txt. The layout and behaviour are
-- Need's, written again for Free Chat.
-- Free Chat - item rolls: one window per item you can roll on, opened by the game's START_LOOT_ROLL and closed after
-- CANCEL_LOOT_ROLL. Two panels, the way the game's own roll window reads:
--   top: the item (icon with a quality border, name in its quality colour), the time left, and the buttons:
--        Need (dice) and Greed (coin) on the right, Pass beside Need
--   below, once the chat shows the rolls: a header with the leader and his score, then one row per roll, best first:
--        roll type icon, score, name in class colour, Need or Greed, and the winner's row highlighted
-- The rolls come from the chat lines that name the item. Icons are the game's own textures. Nothing is copied
-- from another addon.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

local W = 300
local PAD = 8
local TOP_H = 84
local ICON = 44
local BTN = 28
local ROWS = 5
local ROW_H = 16
local HEAD_H = 22
local BAR_H = 4
local SHOW_AFTER = 8                    -- seconds a window stays after the game closed its roll
local TEX = {
    need = "Interface\\Buttons\\UI-GroupLoot-Dice-Up",
    greed = "Interface\\Buttons\\UI-GroupLoot-Coin-Up",
    pass = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
    check = "Interface\\RaidFrame\\ReadyCheck-Ready",
}
local TYPE = { pass = 0, need = 1, greed = 2 }
local frames, order = {}, {}            -- rollID -> frame ; rollIDs, oldest first

-- pure: is this chat line about the item (its link is in the text)?
function ns.ItemRollLineFor(msg, link)
    if type(msg) ~= "string" or type(link) ~= "string" or link == "" then return false end
    return msg:find(link, 1, true) ~= nil
end

-- pure: a chat line as plain text: no colour codes, no link codes (the item name stays), no texture codes
function ns.ItemRollPlain(msg)
    if type(msg) ~= "string" then return "" end
    local s = msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    s = s:gsub("|H.-|h(.-)|h", "%1")
    s = s:gsub("|T.-|t", "")
    return s
end

-- pure: "[Loot]: Greed Roll - 51 for [Item] by Name" -> "Greed", 51, "Name" (nil for any other line)
function ns.ItemRollParse(plain)
    if type(plain) ~= "string" then return nil end
    local kind, roll, name = plain:match("(%a+) Roll %- (%d+) for .- by (.-)%s*$")
    if not kind then return nil end
    if kind ~= "Need" and kind ~= "Greed" then return nil end
    return kind, tonumber(roll), name
end

-- pure: "[Loot]: Name won: [Item]" -> "Name" (nil for any other line)
function ns.ItemRollWinner(plain)
    if type(plain) ~= "string" then return nil end
    local name = plain:match(":%s*(.-) won:") or plain:match("^(.-) won:")
    if not name or name == "" then return nil end
    return name
end

local function Relayout()
    local y = 0
    for _, id in ipairs(order) do
        local f = frames[id]
        if f and f:IsShown() then
            f:ClearAllPoints()
            f:SetPoint("TOP", UIParent, "TOP", 0, -170 - y)
            y = y + f:GetHeight() + 6
        end
    end
end

local function Border(parent, col)
    local t = {}
    local function edge(point1, point2, w, h)
        local e = parent:CreateTexture(nil, "OVERLAY"); e:SetColorTexture(unpack(col))
        e:SetPoint(point1); e:SetPoint(point2); if w then e:SetWidth(w) end; if h then e:SetHeight(h) end
        t[#t + 1] = e
    end
    edge("TOPLEFT", "TOPRIGHT", nil, 2); edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2)
    edge("TOPLEFT", "BOTTOMLEFT", 2); edge("TOPRIGHT", "BOTTOMRIGHT", 2)
    return t
end

local function IconButton(parent, texture, x, y, rollType)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(BTN, BTN); b:SetPoint("TOPLEFT", x, y)
    b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetAllPoints(); b.tex:SetTexture(texture)
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.12)
    b.rollType = rollType
    return b
end

local function Make(id)
    local f = CreateFrame("Frame", "FreeChatItemRoll" .. id, UIParent)
    f:SetSize(W, TOP_H); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then f:Hide(); Relayout() end end)

    local bg = f:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.07, 0.07, 0.08, 0.95)

    -- top: item
    f.iconBox = CreateFrame("Frame", nil, f); f.iconBox:SetSize(ICON, ICON); f.iconBox:SetPoint("TOPLEFT", PAD, -PAD)
    f.icon = f.iconBox:CreateTexture(nil, "ARTWORK"); f.icon:SetAllPoints(); f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.iconBorder = Border(f.iconBox, { 0.5, 0.5, 0.5, 1 })
    f.nameBox = CreateFrame("Frame", nil, f)
    f.nameBox:SetPoint("TOPLEFT", f.iconBox, "TOPRIGHT", 6, 0); f.nameBox:SetSize(W - ICON - 3 * BTN - 40, 24)
    local nbg = f.nameBox:CreateTexture(nil, "BACKGROUND"); nbg:SetAllPoints(); nbg:SetColorTexture(0.02, 0.02, 0.03, 1)
    f.name = f.nameBox:CreateFontString(nil, "OVERLAY"); UI.SetFont(f.name, 13)
    f.name:SetPoint("LEFT", 6, 0); f.name:SetPoint("RIGHT", -6, 0); f.name:SetJustifyH("LEFT"); f.name:SetWordWrap(false)
    f.barBg = f:CreateTexture(nil, "ARTWORK"); f.barBg:SetColorTexture(0.02, 0.02, 0.03, 1)
    f.barBg:SetPoint("TOPLEFT", f.nameBox, "BOTTOMLEFT", 0, -6); f.barBg:SetSize(f.nameBox:GetWidth(), BAR_H)
    f.bar = f:CreateTexture(nil, "OVERLAY"); f.bar:SetColorTexture(unpack(C.accent))
    f.bar:SetPoint("TOPLEFT", f.barBg); f.bar:SetHeight(BAR_H)

    -- buttons: Need (dice) top right, Pass beside it, Greed (coin) under Need
    local right = W - PAD - BTN
    f.need = IconButton(f, TEX.need, right - BTN - 4, -PAD, TYPE.need)
    f.pass = IconButton(f, TEX.pass, right, -PAD, TYPE.pass)
    f.greed = IconButton(f, TEX.greed, right - BTN - 4, -PAD - BTN - 4, TYPE.greed)
    for _, b in ipairs({ f.need, f.pass, f.greed }) do
        b:SetScript("OnClick", function(self)
            if f.rollID then pcall(RollOnLoot, f.rollID, self.rollType) end
        end)
    end

    -- below: the rolls
    f.results = CreateFrame("Frame", nil, f)
    f.results:SetPoint("TOPLEFT", 0, -(TOP_H + 4)); f.results:SetPoint("TOPRIGHT", 0, -(TOP_H + 4)); f.results:SetHeight(1)
    local rbg = f.results:CreateTexture(nil, "BACKGROUND"); rbg:SetAllPoints(); rbg:SetColorTexture(0.07, 0.07, 0.08, 0.95)
    f.head = f.results:CreateFontString(nil, "OVERLAY"); UI.SetFont(f.head, 12)
    f.head:SetPoint("TOPLEFT", PAD, -6); f.head:SetPoint("RIGHT", -PAD, 0); f.head:SetJustifyH("LEFT"); f.head:SetWordWrap(false)
    f.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, f.results)
        row:SetHeight(ROW_H); row:SetPoint("TOPLEFT", 0, -(HEAD_H + (i - 1) * ROW_H)); row:SetPoint("RIGHT", 0, 0)
        row.hl = row:CreateTexture(nil, "BACKGROUND"); row.hl:SetAllPoints(); row.hl:SetColorTexture(1, 0.8, 0.2, 0.22); row.hl:Hide()
        row.icon = row:CreateTexture(nil, "ARTWORK"); row.icon:SetSize(12, 12); row.icon:SetPoint("LEFT", PAD, 0)
        row.score = row:CreateFontString(nil, "OVERLAY"); UI.SetFont(row.score, 12); row.score:SetPoint("LEFT", 30, 0); row.score:SetWidth(28); row.score:SetJustifyH("RIGHT")
        row.name = row:CreateFontString(nil, "OVERLAY"); UI.SetFont(row.name, 12); row.name:SetPoint("LEFT", 66, 0); row.name:SetPoint("RIGHT", -70, 0); row.name:SetJustifyH("LEFT"); row.name:SetWordWrap(false)
        row.status = row:CreateFontString(nil, "OVERLAY"); UI.SetFont(row.status, 11); row.status:SetPoint("RIGHT", -PAD, 0); row.status:SetJustifyH("RIGHT")
        f.rows[i] = row
    end

    f:SetScript("OnUpdate", function(self)
        if self.ends then
            local left = self.ends - GetTime()
            if left <= 0 then self.ends = nil; self.bar:SetWidth(0.01)
            else self.bar:SetWidth(math.max(0.01, f.barBg:GetWidth() * left / (self.total or 60))) end
        end
        if self.hideAt and GetTime() >= self.hideAt then self.hideAt = nil; self:Hide(); Relayout() end
    end)
    f:Hide()
    return f
end

-- redraw the rolls panel from f.rolls (sorted: best first) and f.winner
local function Draw(f)
    local list = f.rolls or {}
    -- best first: highest roll; ties keep the order they came in
    table.sort(list, function(a, b) if a.roll ~= b.roll then return a.roll > b.roll end return a.n < b.n end)
    local shown = math.min(#list, ROWS)
    if shown == 0 then
        f.results:Hide(); f:SetHeight(TOP_H)
    else
        f.results:Show()
        f:SetHeight(TOP_H + 4 + HEAD_H + shown * ROW_H + 6)
        local lead = list[1]
        if f.winner then
            local w
            for _, r in ipairs(list) do if r.name == f.winner then w = r; break end end
            f.head:SetText(f.winner .. " wins" .. (w and ("  " .. w.roll) or ""))
        else
            f.head:SetText(lead.name .. " leads  " .. lead.roll)
        end
        f.head:SetTextColor(unpack(C.text))
    end
    for i, row in ipairs(f.rows) do
        local r = list[i]
        if i <= shown and r then
            row:Show()
            row.icon:SetTexture(r.kind == "Greed" and TEX.greed or TEX.need)
            row.score:SetText(r.roll); row.score:SetTextColor(unpack(C.text))
            local cls = ns.NameInfo and ns.NameInfo(r.name)
            local col = cls and cls.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls.class]
            row.name:SetText(r.name)
            if col then row.name:SetTextColor(col.r, col.g, col.b) else row.name:SetTextColor(unpack(C.text)) end
            row.status:SetText(r.kind); row.status:SetTextColor(unpack(C.dim))
            local won = f.winner and f.winner == r.name
            row.hl:SetShown(won and true or false)
        else
            row:Hide()
        end
    end
    Relayout()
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
    f.rolls = nil; f.winner = nil; f.hideAt = nil

    local ok, icon, name, _, quality, _, canNeed, canGreed = pcall(GetLootRollItemInfo, rollID)
    local okL, link = pcall(GetLootRollItemLink, rollID)
    if not (okL and type(link) == "string") then link = nil end
    f.link = link
    f.icon:SetTexture(ok and icon or nil)
    local shown = (ok and type(name) == "string" and name) or ns.ItemRollPlain(link or "")
    if shown == "" then shown = "Item" end
    f.name:SetText(shown)
    local col = (ok and type(quality) == "number" and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]) or nil
    local r, g, b = 1, 1, 1
    if col then r, g, b = col.r, col.g, col.b end
    f.name:SetTextColor(r, g, b)
    for _, t in ipairs(f.iconBorder) do t:SetColorTexture(r, g, b, 1) end

    f.need:SetEnabled(not (ok and canNeed == false)); f.need:SetAlpha(ok and canNeed == false and 0.35 or 1)
    f.greed:SetEnabled(not (ok and canGreed == false)); f.greed:SetAlpha(ok and canGreed == false and 0.35 or 1)
    local ms = tonumber(rollTime)
    f.total = (ms and ms > 0) and ms / 1000 or 60
    f.ends = GetTime() + f.total
    f.bar:SetWidth(f.barBg:GetWidth())
    f:Show()
    Draw(f)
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
        local plain = ns.ItemRollPlain(msg)
        for _, id in ipairs(order) do
            local f = frames[id]
            if f and f:IsShown() and ns.ItemRollLineFor(msg, f.link) then
                local kind, roll, name = ns.ItemRollParse(plain)
                if kind and roll and name then
                    f.rolls = f.rolls or {}
                    f.rolls[#f.rolls + 1] = { kind = kind, roll = roll, name = name, n = #f.rolls + 1 }
                end
                local winner = ns.ItemRollWinner(plain)
                if winner then f.winner = winner end
                Draw(f)
            end
        end
    end)
end)
