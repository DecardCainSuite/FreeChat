-- Free Chat - reply bar: the last people who whispered you, as buttons above the typing box.
-- Click a button = start a whisper to that person (names with a space work: the name is never typed as text).
-- Each button shows the class colour and how many whispers are unread; sending them a whisper clears it.
--
-- Taint note: opening a whisper from an addon click goes through the game's SendTell, which sets the box's chat type
-- from addon code. Outside chat lockdown this is what Free LFG's "Custom" button already does. During lockdown
-- (encounters, challenge modes, PvP) the bar does nothing and says to use R (the game's own reply). [check in game]

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

local people = {}      -- newest first: { name, class, unread, last }
local bar, buttons = nil, {}
local box              -- the edit box currently shown

-- pure: add a whisper to the list (newest first, one entry per person, at most n)
function ns.ReplyAdd(list, name, class, incoming, n)
    for i, p in ipairs(list) do
        if p.name == name then
            table.remove(list, i)
            p.class = class or p.class
            if incoming then p.unread = (p.unread or 0) + 1 else p.unread = 0 end
            table.insert(list, 1, p)
            return list
        end
    end
    table.insert(list, 1, { name = name, class = class, unread = incoming and 1 or 0 })
    while #list > (n or 3) do table.remove(list) end
    return list
end

local function Open(name)
    if ns.InLockdown() then ns.Print("chat is locked during this fight: press R to answer (the game's reply).") return end
    if not ns.Allowed("reply") then
        -- safe: the game's own reply (R) is the only way that never taints the edit box
        local first = people[1] and people[1].name == name
        if first then ns.Print("safe mode: press R to answer " .. ns.Short(name) .. ".")
        elseif ns.ShowCopy then ns.ShowCopy(name, "Name (safe mode: R answers the last whisper)") end
        return
    end
    local send = (ChatFrameUtil and ChatFrameUtil.SendTell) or ChatFrame_SendTell
    if send then pcall(send, name) end
    if ns.AfterRisky then ns.AfterRisky("reply bar") end
end

local function Layout()
    if not bar then return end
    local P = ns.P()
    local shown = P.replyBar and box and box:IsVisible() and #people > 0
    if not shown then bar:Hide() return end
    bar:ClearAllPoints()
    -- below the typing box, so the buttons never lie over the last chat lines (they did above it, 0.6.0);
    -- above it only when the box sits at the very bottom of the screen and there is no room under it
    local bottom = box:GetBottom()
    if bottom and bottom < 26 then bar:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 4, 2)
    else bar:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 4, -2) end
    local x = 0
    for i = 1, 5 do
        local b, p = buttons[i], people[i]
        if p and i <= (tonumber(P.replyChips) or 3) then
            b.p = p
            local short = ns.Short(p.name) or p.name
            b.t:SetText("|c" .. ns.ClassHex(p.class) .. short .. "|r" .. ((p.unread or 0) > 0 and ("  |cffff8a3d" .. p.unread .. "|r") or ""))
            b:SetWidth(b.t:GetStringWidth() + 16)
            b:ClearAllPoints(); b:SetPoint("LEFT", bar, "LEFT", x, 0)
            x = x + b:GetWidth() + 4
            b:Show()
        else b:Hide() end
    end
    bar:SetWidth(math.max(1, x)); bar:Show()
end
ns.ReplyLayout = Layout
-- key binding: answer the last person on the reply bar
function ns.ReplyFirst()
    local p = people[1]
    if p then Open(p.name) end
end

local function Build()
    bar = CreateFrame("Frame", "FreeChatReplyBar", UIParent)
    bar:SetHeight(20); bar:SetFrameStrata("DIALOG")
    for i = 1, 5 do
        local b = CreateFrame("Button", nil, bar)
        b:SetHeight(20)
        local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.07, 0.074, 0.085, 0.9)
        local line = b:CreateTexture(nil, "BORDER"); line:SetHeight(1); line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT")
        line:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.6)
        b.t = b:CreateFontString(nil, "OVERLAY"); UI.SetFont(b.t, 12); b.t:SetPoint("CENTER")
        b:SetScript("OnClick", function(self) if self.p then Open(self.p.name) end end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("Whisper " .. (self.p and self.p.name or ""), 1, 1, 1)
            if self.p and (self.p.unread or 0) > 0 then GameTooltip:AddLine(self.p.unread .. " unread", 1, 0.54, 0.24) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        buttons[i] = b
    end
    bar:Hide()
end

local function ClassOf(guid)
    if not guid or ns.IsSecret(guid) or not GetPlayerInfoByGUID then return nil end
    local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
    if ok then return class end
end

-- pure: the person after (or before, back = Shift+Tab) `name` in the list; wraps around; an unknown name starts
-- at the newest (Tab) or the oldest (Shift+Tab)
function ns.ReplyNext(list, name, back)
    local n = #list
    if n == 0 then return nil end
    local idx
    for i, p in ipairs(list) do if p.name == name then idx = i end end
    if not idx then return back and list[n].name or list[1].name end
    idx = back and idx - 1 or idx + 1
    if idx < 1 then idx = n elseif idx > n then idx = 1 end
    return list[idx].name
end

-- ------------------------------------------------------------ Tab / Shift+Tab in a whisper box: rotate the people
-- The game's own Tab runs first and always jumps to the last whisper. Our hook runs after it and moves on from
-- the person the box showed BEFORE the press: `seen[eb]` is read every 0.05 s by the watch below, so it holds
-- the target from before the key (the press itself runs in one go and the watch cannot run in between).
local seen = setmetatable({}, { __mode = "k" })     -- edit box -> whisper target it shows (nil = not a whisper)
local tabHooked = setmetatable({}, { __mode = "k" })

local function WhisperTarget(eb)
    if not (eb and eb.GetAttribute) then return nil end
    local ct = eb:GetAttribute("chatType")
    if ns.IsSecret(ct) or ct ~= "WHISPER" then return nil end
    return ns.Str(eb:GetAttribute("tellTarget"))
end

local function OnTab(eb)
    if ns.InLockdown() or not ns.Allowed("reply") then return end
    local before = seen[eb]
    if not before or #people < 2 then return end       -- not a whisper box: the game's Tab stays as it is
    if WhisperTarget(eb) == nil then return end       -- the game left the whisper mode: leave it alone
    local name = ns.ReplyNext(people, before, IsShiftKeyDown())
    if not name then return end
    eb:SetAttribute("chatType", "WHISPER")
    eb:SetAttribute("tellTarget", name)
    seen[eb] = name
    if ChatEdit_UpdateHeader then pcall(ChatEdit_UpdateHeader, eb) end
end

local function HookTabs()
    for _, eb in ipairs(ns.EditBoxes()) do
        if not tabHooked[eb] then
            tabHooked[eb] = true
            eb:HookScript("OnTabPressed", function(self) ns.Safe("reply tab", OnTab, self) end)
        end
    end
end

ns.Module("reply", function()
    Build()
    HookTabs()
    ns.On("CHAT_MSG_WHISPER", function(_, msg, author, _, _, _, flags, _, _, _, _, _, guid)
        author = ns.Str(author)
        if not author or (ns.Str(flags) == "GM") then return end
        ns.ReplyAdd(people, author, ClassOf(guid), true, 5)
        Layout()
    end)
    ns.On("CHAT_MSG_WHISPER_INFORM", function(_, msg, target, _, _, _, _, _, _, _, _, _, guid)
        target = ns.Str(target)
        if not target then return end
        ns.ReplyAdd(people, target, ClassOf(guid), false, 5)
        Layout()
    end)
    -- the edit box showing / hiding, seen from our own frame (no EventRegistry callback on the edit box: see EditBox.lua)
    local watch, shownBox = CreateFrame("Frame"), nil
    local acc = 0
    watch:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.05 then return end
        acc = 0
        local now
        for _, eb in ipairs(ns.EditBoxes()) do
            if eb:IsVisible() then now = now or eb end
            seen[eb] = WhisperTarget(eb)     -- what each box shows now: the Tab hook starts from it
        end
        if now ~= shownBox then
            shownBox = now
            if now then box = now end
            ns.Safe("reply layout", Layout)
        end
    end)
    ns.OnSetting(Layout)
end)

-- ------------------------------------------------------------ /tt and /tf: whisper your target or focus
local function WhisperUnit(unit, text)
    if not ns.Allowed("tell") then ns.HeldBack("/tt and /tf") return end
    if not (UnitExists(unit) and UnitIsPlayer(unit)) then ns.Print("no player " .. unit .. ".") return end
    local name, realm = UnitName(unit)
    if ns.IsSecret(name) or not name then return end
    if realm and realm ~= "" and not ns.IsSecret(realm) then name = name .. "-" .. realm end
    Open(name)
    text = text and text:gsub("^%s+", "")
    if text and text ~= "" then
        local eb = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() or box
        if eb and eb.Insert then eb:Insert(text) end
    end
end
SLASH_FREECHATTT1 = "/tt"
SlashCmdList.FREECHATTT = function(msg) WhisperUnit("target", msg) end
SLASH_FREECHATTF1 = "/tf"
SlashCmdList.FREECHATTF = function(msg) WhisperUnit("focus", msg) end
