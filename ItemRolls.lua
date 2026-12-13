-- Free Chat - item rolls: one window per item you can roll on (Need / Greed / Pass), opened by the game's
-- START_LOOT_ROLL and closed after CANCEL_LOOT_ROLL. The window lists the chat lines that name the item (who
-- picked what, the rolls, the winner). Its own drawing: nothing is copied from another addon.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

local W, H = 300, 92
local SHOW_AFTER = 8             -- seconds a window stays after the game closed its roll
local frames = {}                -- rollID -> frame
local order = {}                 -- rollIDs, oldest first
local TYPE = { pass = 0, need = 1, greed = 2 }

-- pure: is this chat line about the item (its link is in the text)?
function ns.ItemRollLineFor(msg, link)
    if type(msg) ~= "string" or type(link) ~= "string" or link == "" then return false end
    return msg:find(link, 1, true) ~= nil
end

-- pure: the text of a line without its colour and link codes
local function Plain(msg)
    if ns.PlainText then return ns.PlainText(msg) end
    return (msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"))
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

local function RollButton(parent, label, x, rollType)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(84, 22); b:SetPoint("BOTTOMLEFT", x, 8)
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
    f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetSize(32, 32); f.icon:SetPoint("TOPLEFT", 8, -10); f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.name = f:CreateFontString(nil, "OVERLAY"); UI.SetFont(f.name, 13); f.name:SetPoint("TOPLEFT", 48, -9); f.name:SetPoint("RIGHT", -24, 0); f.name:SetJustifyH("LEFT")
    f.lines = f:CreateFontString(nil, "OVERLAY"); UI.SetFont(f.lines, 11); f.lines:SetPoint("TOPLEFT", 48, -26); f.lines:SetPoint("RIGHT", -8, 0); f.lines:SetJustifyH("LEFT"); f.lines:SetTextColor(unpack(C.dim))
    -- time left: a thin bar under the item
    f.barBg = f:CreateTexture(nil, "BORDER"); f.barBg:SetHeight(3); f.barBg:SetPoint("BOTTOMLEFT", 8, 34); f.barBg:SetPoint("BOTTOMRIGHT", -8, 34); f.barBg:SetColorTexture(0.2, 0.2, 0.22, 1)
    f.bar = f:CreateTexture(nil, "ARTWORK"); f.bar:SetHeight(3); f.bar:SetPoint("BOTTOMLEFT", f.barBg); f.bar:SetColorTexture(unpack(C.accent))
    f.need = RollButton(f, "Need", 8, TYPE.need)
    f.greed = RollButton(f, "Greed", 98, TYPE.greed)
    f.pass = RollButton(f, "Pass", 188, TYPE.pass)
    for _, b in ipairs({ f.need, f.greed, f.pass }) do
        b:SetScript("OnClick", function(self)
            if f.rollID then pcall(RollOnLoot, f.rollID, self.rollType) end
        end)
    end
    local x = CreateFrame("Button", nil, f); x:SetSize(18, 18); x:SetPoint("TOPRIGHT", -4, -4)
    local xt = x:CreateFontString(nil, "OVERLAY"); UI.SetFont(xt, 15); xt:SetPoint("CENTER"); xt:SetText("×"); xt:SetTextColor(unpack(C.dim))
    x:SetScript("OnClick", function() f:Hide(); Relayout() end)
    f:SetScript("OnUpdate", function(self)
        if self.ends then
            local left = self.ends - GetTime()
            if left <= 0 then self.ends = nil; self.bar:SetWidth(0.01)
            else self.bar:SetWidth(math.max(0.01, (W - 16) * left / (self.total or 60))) end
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
    f.lines:SetText("")
    f.hideAt = nil
    local ok, icon, name, _, quality, _, canNeed, canGreed = pcall(GetLootRollItemInfo, rollID)
    local link = nil
    local okL, l = pcall(GetLootRollItemLink, rollID)
    if okL and type(l) == "string" then link = l end
    f.link = link
    f.icon:SetTexture(ok and icon or nil)
    local shown = (type(link) == "string" and link) or (ok and type(name) == "string" and name) or "Item"
    f.name:SetText(shown)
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
                -- keep the last four lines about this item
                f.list = f.list or {}
                table.insert(f.list, Plain(msg))
                while #f.list > 4 do table.remove(f.list, 1) end
                f.lines:SetText(table.concat(f.list, "\n"))
            end
        end
    end)
end)
