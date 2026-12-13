-- Adapted from Need (version 0.9.13, by PXY), MIT licence: see LICENSE-Need.txt. The layout (two panels: the item
-- on top with the time bar and the Need / Pass / Greed buttons; the rolls below, the winner's row highlighted) and
-- the way the rolls are read (the game's loot history, updated as the rolls come in) follow Need. The code is
-- written again for Free Chat.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

local W, PAD = 300, 8
local TOP_H, ICON, BTN = 84, 44, 28
local NAME_W = 168                       -- the item name field, between the icon and the buttons
local HEAD_H, ROW_H, BAR_H = 24, 18, 4
local VISIBLE = 5                        -- rows shown without scrolling; more rows scroll (in a raid)
local SHOW_AFTER = 8                     -- seconds a window stays after the game closed its roll
local WHITE = "Interface\\Buttons\\WHITE8X8"
local ICONS = {
    Need = "Interface\\Buttons\\UI-GroupLoot-Dice-Up",
    Greed = "Interface\\Buttons\\UI-GroupLoot-Coin-Up",
    Pass = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
}
local CLASS_TEX = "Interface\\TargetingFrame\\UI-Classes-Circles"
local frames, order = {}, {}             -- rollID -> frame ; rollIDs, oldest first

-- pure: the item number of an item link, or nil
function ns.ItemRollItemID(link)
    if type(link) ~= "string" then return nil end
    local id = link:match("item:(%d+)")
    return id and tonumber(id) or nil
end

-- pure: the order of the rows: the winner first, then Need main spec, Need off spec, Greed; then the higher roll,
-- then the name (the same order the game shows them in)
function ns.ItemRollSort(list)
    local t = {}
    for i, r in ipairs(list) do t[i] = r end
    table.sort(t, function(a, b)
        if (a.winner == true) ~= (b.winner == true) then return a.winner == true end
        local ra, rb = a.rank or 9, b.rank or 9
        if ra ~= rb then return ra < rb end
        local va, vb = a.roll or -1, b.roll or -1
        if va ~= vb then return va > vb end
        return (a.name or "") < (b.name or "")
    end)
    return t
end

-- a value the game may hide from addons: treat it as missing
local function Clean(v)
    if ns.IsSecret(v) then return nil end
    return v
end

-- the state of a roll as the game gives it: Need main spec, Need off spec, Greed (other states are not shown)
local function KindOf(state)
    local S = (Enum and Enum.EncounterLootDropRollState) or {}
    if state == (S.NeedMainSpec or 0) then return "Need", "main", 0 end
    if state == (S.NeedOffSpec or 1) then return "Need", "off", 1 end
    if state == (S.Greed or 3) then return "Greed", nil, 2 end
    return nil
end

-- the rolls of one drop, read from the game's loot history (C_LootHistory), in the order of ns.ItemRollSort
local function RollsFrom(info)
    local out = {}
    local list = Clean(info.rollInfos)
    if type(list) ~= "table" then return out end
    for _, r in ipairs(list) do
        if type(r) == "table" then
            local name = Clean(r.playerName)
            if type(name) == "string" and name ~= "" then
                name = name:match("^([^%-]+)") or name          -- drop the realm
                local kind, spec, rank = KindOf(Clean(r.state))
                if kind then
                    local class = Clean(r.playerClass)
                    local roll = Clean(r.roll)
                    out[#out + 1] = {
                        name = name, kind = kind, spec = spec, rank = rank,
                        class = type(class) == "string" and class or nil,
                        roll = type(roll) == "number" and roll or nil,
                        winner = Clean(r.isWinner) == true,
                    }
                end
            end
        end
    end
    return ns.ItemRollSort(out)
end

-- the windows that show, in order; each one sits under the one before it
local function Shown()
    local out = {}
    for _, id in ipairs(order) do
        local f = frames[id]
        if f and f:IsShown() then out[#out + 1] = f end
    end
    return out
end

-- where the stack starts: the place the player dragged it to (account settings of the profile), or the top centre
local function Relayout()
    local pos = ns.P().itemRollsPos
    local y = 0
    for _, f in ipairs(Shown()) do
        f:ClearAllPoints()
        if pos and pos.left and pos.top then
            f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pos.left, pos.top - y)
        else
            f:SetPoint("TOP", UIParent, "TOP", 0, -170 - y)
        end
        y = y + f:GetHeight() + 6
    end
end

-- the player dragged a window: its place becomes the start of the stack (the windows under it move with it)
local function SavePos(f)
    local y = 0
    for _, g in ipairs(Shown()) do
        if g == f then break end
        y = y + g:GetHeight() + 6
    end
    local left, top = f:GetLeft(), f:GetTop()
    if left and top then ns.P().itemRollsPos = { left = left, top = top + y } end
    Relayout()
end

-- the item's tooltip: the game's own, with the item you have equipped beside it when Shift is held
local function ShowTip(f)
    if not f.link then return end
    GameTooltip:SetOwner(f, "ANCHOR_LEFT")
    local ok = pcall(GameTooltip.SetHyperlink, GameTooltip, f.link)
    if not ok then GameTooltip:Hide(); return end
    if IsShiftKeyDown() and GameTooltip_ShowCompareItem then pcall(GameTooltip_ShowCompareItem, GameTooltip) end
    GameTooltip:Show()
    f.tipShift = IsShiftKeyDown() and true or false
end
local function HideTip(f)
    f.hover = false
    GameTooltip:Hide()
    if GameTooltip_HideShoppingTooltips then pcall(GameTooltip_HideShoppingTooltips, GameTooltip) end
end

-- a panel of a window: its parent is the window, so it shows and hides with it (a panel on UIParent stayed on
-- screen after its window closed, and the next window's text was drawn over it)
local function Panel(parent, name)
    local f = CreateFrame("Frame", name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        f:SetBackdropColor(0.07, 0.07, 0.08, 0.95)
        f:SetBackdropBorderColor(0, 0, 0, 1)
    end
    return f
end

local function Button(parent, tex, x, y, kind)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(BTN, BTN); b:SetPoint("TOPLEFT", x, y)
    b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetAllPoints(); b.tex:SetTexture(tex)
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.12)
    b.kind = kind
    return b
end

-- one row of the rolls list, made the first time it is needed (rows are reused, never rebuilt)
local function MakeRow(content, i)
    local row = CreateFrame("Frame", nil, content)
    row:SetHeight(ROW_H); row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H); row:SetPoint("RIGHT", 0, 0)
    row.hl = row:CreateTexture(nil, "BACKGROUND"); row.hl:SetAllPoints(); row.hl:SetColorTexture(1, 0.8, 0.2, 0.22); row.hl:Hide()
    row.kindIcon = row:CreateTexture(nil, "ARTWORK"); row.kindIcon:SetSize(14, 14); row.kindIcon:SetPoint("LEFT", PAD, 0)
    row.classIcon = row:CreateTexture(nil, "ARTWORK"); row.classIcon:SetSize(14, 14); row.classIcon:SetPoint("LEFT", 28, 0)
    row.classIcon:SetTexture(CLASS_TEX)
    row.score = row:CreateFontString(nil, "OVERLAY"); UI.SetFont(row.score, 12)
    row.score:SetPoint("LEFT", 48, 0); row.score:SetWidth(30); row.score:SetJustifyH("RIGHT")
    row.name = row:CreateFontString(nil, "OVERLAY"); UI.SetFont(row.name, 12)
    row.name:SetPoint("LEFT", 88, 0); row.name:SetPoint("RIGHT", -92, 0); row.name:SetJustifyH("LEFT"); row.name:SetWordWrap(false)
    row.spec = row:CreateFontString(nil, "OVERLAY"); UI.SetFont(row.spec, 11)
    row.spec:SetPoint("RIGHT", -PAD, 0); row.spec:SetJustifyH("RIGHT")
    return row
end

local function Make(id)
    local f = Panel(UIParent, "FreeChatItemRoll" .. id)
    f:SetSize(W, TOP_H); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true)
    f:EnableMouse(true); f:SetMovable(true); f:SetClampedToScreen(true)
    f:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then f:Hide(); Relayout() end end)

    -- top panel: the item
    f.iconBox = Panel(f)
    f.iconBox:SetSize(ICON, ICON); f.iconBox:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -PAD)
    f.icon = f.iconBox:CreateTexture(nil, "ARTWORK")
    f.icon:SetPoint("TOPLEFT", 1, -1); f.icon:SetPoint("BOTTOMRIGHT", -1, 1); f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

    f.nameBox = Panel(f)
    f.nameBox:SetSize(NAME_W, 24)
    f.nameBox:SetPoint("TOPLEFT", f.iconBox, "TOPRIGHT", 6, 0)
    -- drag from anywhere on the window except the buttons; hover the item for its tooltip
    local function Drag(frame)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", function() f:StartMoving() end)
        frame:SetScript("OnDragStop", function() f:StopMovingOrSizing(); SavePos(f) end)
        frame:SetScript("OnEnter", function() f.hover = true; ShowTip(f) end)
        frame:SetScript("OnLeave", function() HideTip(f) end)
    end
    Drag(f.iconBox); Drag(f.nameBox)
    f.name = f.nameBox:CreateFontString(nil, "OVERLAY"); UI.SetFont(f.name, 13)
    f.name:SetPoint("LEFT", 6, 0); f.name:SetPoint("RIGHT", -6, 0); f.name:SetJustifyH("LEFT"); f.name:SetWordWrap(false)

    -- the time left: a dark track under the name, the fill shrinks as the roll runs out
    f.barBg = Panel(f)
    f.barBg:SetSize(NAME_W, BAR_H)
    f.barBg:SetPoint("TOPLEFT", f.nameBox, "BOTTOMLEFT", 0, -6)
    f.bar = f.barBg:CreateTexture(nil, "ARTWORK"); f.bar:SetColorTexture(unpack(C.accent))
    f.bar:SetPoint("TOPLEFT", f.barBg, "TOPLEFT", 1, -1); f.bar:SetHeight(BAR_H - 2)

    -- buttons: Pass on the right, Need (dice) beside it, Greed (coin) under Need
    local x = W - PAD - BTN
    f.pass = Button(f, ICONS.Pass, x, -PAD, "Pass")
    f.need = Button(f, ICONS.Need, x - BTN - 4, -PAD, "Need")
    f.greed = Button(f, ICONS.Greed, x - BTN - 4, -PAD - BTN - 4, "Greed")
    for _, b in ipairs({ f.need, f.greed, f.pass }) do
        b:SetScript("OnClick", function(self)
            if f.rollID and RollOnLoot then
                local t = (self.kind == "Need" and 1) or (self.kind == "Greed" and 2) or 0
                pcall(RollOnLoot, f.rollID, t)
            end
        end)
    end

    -- the rolls panel, under the top one
    f.results = Panel(f)
    f.results:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(TOP_H + 4))
    f.results:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -(TOP_H + 4))
    f.head = f.results:CreateFontString(nil, "OVERLAY"); UI.SetFont(f.head, 12)
    f.head:SetPoint("TOPLEFT", PAD, -7); f.head:SetPoint("RIGHT", -PAD, 0); f.head:SetJustifyH("LEFT"); f.head:SetWordWrap(false)
    -- the rows sit in a scroll area under the header: it grows to VISIBLE rows, then scrolls
    f.scroll = CreateFrame("ScrollFrame", nil, f.results)
    f.scroll:SetPoint("TOPLEFT", 0, -HEAD_H); f.scroll:SetPoint("TOPRIGHT", 0, -HEAD_H)
    f.scroll:SetHeight(VISIBLE * ROW_H)
    f.content = CreateFrame("Frame", nil, f.scroll)
    f.content:SetPoint("TOPLEFT"); f.content:SetSize(W, ROW_H)
    f.scroll:SetScrollChild(f.content)
    f.scroll:EnableMouseWheel(true)
    f.scroll:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, #(f.rolls or {}) - VISIBLE) * ROW_H
        local y = self:GetVerticalScroll() - delta * ROW_H
        self:SetVerticalScroll(math.max(0, math.min(max, y)))
    end)
    f.rows = {}

    f:SetScript("OnUpdate", function(self)
        if self.hover and (IsShiftKeyDown() and true or false) ~= (self.tipShift or false) then ShowTip(self) end
        if self.ends then
            local left = self.ends - GetTime()
            if left <= 0 then self.ends = nil; self.bar:SetWidth(0.01)
            else self.bar:SetWidth(math.max(0.01, (NAME_W - 2) * left / (self.total or 60))) end
        end
        if self.hideAt and GetTime() >= self.hideAt then self.hideAt = nil; self:Hide(); Relayout() end
    end)
    f:Hide()
    return f
end

-- redraw the rolls panel from f.rolls (already in order): one row per roll, the panel grows to VISIBLE rows
local function Draw(f)
    local list = f.rolls or {}
    local n = #list
    local shown = math.min(n, VISIBLE)
    if n == 0 then
        f.results:Hide(); f:SetHeight(TOP_H)
    else
        f.results:Show()
        f.results:SetHeight(HEAD_H + shown * ROW_H + 6)
        f.scroll:SetHeight(shown * ROW_H)
        f:SetHeight(TOP_H + 4 + HEAD_H + shown * ROW_H + 6)
        f.content:SetHeight(math.max(ROW_H, n * ROW_H))
        if list[1].winner then
            f.head:SetText(list[1].name .. " wins  " .. (list[1].roll or ""))
        else
            f.head:SetText("Rolls  " .. n)
        end
        f.head:SetTextColor(unpack(C.text))
        -- keep the scroll inside the list when rolls go away (a new series)
        local max = math.max(0, n - VISIBLE) * ROW_H
        if f.scroll:GetVerticalScroll() > max then f.scroll:SetVerticalScroll(max) end
    end
    for i, r in ipairs(list) do
        local row = f.rows[i] or MakeRow(f.content, i)
        f.rows[i] = row
        row:Show()
        row.kindIcon:SetTexture(ICONS[r.kind] or ICONS.Need)
        local cls = r.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[r.class]
        if r.class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[r.class] then
            row.classIcon:SetTexCoord(unpack(CLASS_ICON_TCOORDS[r.class])); row.classIcon:Show()
        else row.classIcon:Hide() end
        row.score:SetText(r.roll or ""); row.score:SetTextColor(unpack(C.text))
        row.name:SetText(r.name)
        if cls then row.name:SetTextColor(cls.r, cls.g, cls.b) else row.name:SetTextColor(unpack(C.text)) end
        row.spec:SetText(r.kind == "Greed" and "Greed" or (r.spec == "off" and "Off spec" or "Main spec"))
        row.spec:SetTextColor(unpack(C.dim))
        row.hl:SetShown(r.winner and true or false)
    end
    for i = n + 1, #f.rows do f.rows[i]:Hide() end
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
    f.rolls = nil; f.hideAt = nil; f.enc = nil; f.key = nil

    local ok, icon, name, _, quality, _, canNeed, canGreed = pcall(GetLootRollItemInfo, rollID)
    local okL, link = pcall(GetLootRollItemLink, rollID)
    if not (okL and type(link) == "string") then link = nil end
    f.link = link
    f.itemID = ns.ItemRollItemID(link)
    f.icon:SetTexture(ok and icon or nil)
    f.name:SetText((ok and type(name) == "string" and name) or "Item")
    local col = (ok and type(quality) == "number" and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]) or nil
    local r, g, b = 1, 1, 1
    if col then r, g, b = col.r, col.g, col.b end
    f.name:SetTextColor(r, g, b)
    if f.iconBox.SetBackdropBorderColor then f.iconBox:SetBackdropBorderColor(r, g, b, 1) end

    -- a button the game refuses for this item stays grey
    f.need:SetEnabled(not (ok and canNeed == false)); f.need:SetAlpha(ok and canNeed == false and 0.35 or 1)
    f.greed:SetEnabled(not (ok and canGreed == false)); f.greed:SetAlpha(ok and canGreed == false and 0.35 or 1)

    local ms = tonumber(rollTime)
    f.total = (ms and ms > 0) and ms / 1000 or 60
    f.ends = GetTime() + f.total
    f.bar:SetWidth(NAME_W - 2)
    f:Show()
    Draw(f)
end

local function Close(rollID)
    local f = frames[rollID]
    if not f or not f:IsShown() then return end
    -- the game closes its roll; keep ours a few seconds, so the last rolls and the winner can still show
    f.ends = nil; f.bar:SetWidth(0.01)
    f.hideAt = GetTime() + SHOW_AFTER
end

-- the game's loot history for a drop changed (a roll came in, or the winner is known): read it and show it in the
-- window of the same item that is open
local function OnHistory(enc, key)
    local H = C_LootHistory
    if not (H and H.GetSortedInfoForDrop) then return end
    local ok, info = pcall(H.GetSortedInfoForDrop, enc, key)
    if not ok or type(info) ~= "table" then return end
    local id = ns.ItemRollItemID(Clean(info.itemHyperlink))
    if not id then return end
    for _, rid in ipairs(order) do
        local f = frames[rid]
        if f and f:IsShown() and f.itemID == id and (f.enc == nil or (f.enc == enc and f.key == key)) then
            f.enc, f.key = enc, key
            f.rolls = RollsFrom(info)
            Draw(f)
            return
        end
    end
end

-- The game's own roll windows (GroupLootFrame1..4, and the rolls its holder keeps). They are hidden by making them
-- transparent and unclickable, never moved, unregistered or re-parented: the game still lays them out and shows them
-- when a roll starts, so each one is checked again when it shows. Edit Mode does not do this: its "hide" only lasts
-- until the game shows the window again.
local nativeHooked = {}
local function NativeFrames()
    local list = {}
    for i = 1, 4 do
        local f = _G["GroupLootFrame" .. i]
        if type(f) == "table" then list[#list + 1] = f end
    end
    local holder = _G.GroupLootContainer
    if type(holder) == "table" and type(holder.rollFrames) == "table" then
        for _, f in pairs(holder.rollFrames) do
            if type(f) == "table" then list[#list + 1] = f end
        end
    end
    return list
end

function ns.ApplyNativeRolls()
    local p = ns.P()
    local hide = p.itemRolls and p.itemRollsHideNative
    for _, f in ipairs(NativeFrames()) do
        if hide then
            f:SetAlpha(0); f:EnableMouse(false)
            if not nativeHooked[f] and f.HookScript then
                nativeHooked[f] = true
                f:HookScript("OnShow", function(self)
                    if ns.P().itemRolls and ns.P().itemRollsHideNative then self:SetAlpha(0); self:EnableMouse(false) end
                end)
            end
        else
            f:SetAlpha(1); f:EnableMouse(true)
        end
    end
end

ns.Module("itemrolls", function()
    ns.On("START_LOOT_ROLL", function(_, rollID, rollTime)
        if not ns.P().itemRolls then return end
        rollID = tonumber(rollID)
        if rollID then Show(rollID, rollTime) end
        ns.ApplyNativeRolls()
    end)
    ns.On("CANCEL_LOOT_ROLL", function(_, rollID)
        rollID = tonumber(rollID)
        if rollID then Close(rollID) end
    end)
    ns.On("CANCEL_ALL_LOOT_ROLLS", function()
        for id in pairs(frames) do Close(id) end
    end)
    ns.On("LOOT_HISTORY_UPDATE_DROP", function(_, enc, key)
        if not ns.P().itemRolls then return end
        OnHistory(enc, key)
    end)
    -- the game lays its roll windows out again each time: hide them again then, and when the option changes
    if type(hooksecurefunc) == "function" and type(GroupLootContainer_Update) == "function" then
        hooksecurefunc("GroupLootContainer_Update", function() ns.ApplyNativeRolls() end)
    end
    ns.OnSetting(function() ns.ApplyNativeRolls() end)
    ns.ApplyNativeRolls()
end)
