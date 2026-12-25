-- Free Chat - copy the text of a chat window: a small button in the corner of the window under the mouse
-- (or /fchat copy) opens a big text box with the window's lines, ready to select and copy.
-- Lines are read from the game's own window (GetNumMessages / GetMessageInfo); secret lines are skipped.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

-- link and texture codes -> plain text (keeps what the player saw)
function ns.PlainText(s, keepColors)
    if type(s) ~= "string" then return "" end
    s = s:gsub("|H.-|h(.-)|h", "%1")
    s = s:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|K.-|k", "?")
    if not keepColors then s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
    s = s:gsub("|n", "\n")
    return s
end

local function Selected()
    local cf = SELECTED_CHAT_FRAME
    if not cf and FCFDock_GetSelectedWindow and GENERAL_CHAT_DOCK then cf = FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK) end
    return cf or DEFAULT_CHAT_FRAME
end

function ns.ReadLines(cf)
    local out = {}
    if not (cf and cf.GetNumMessages and cf.GetMessageInfo) then return out end
    local n = cf:GetNumMessages() or 0
    for i = 1, n do
        local ok, text = pcall(cf.GetMessageInfo, cf, i)
        if ok and ns.Str(text) then
            -- as shown on screen (the game's window keeps the full channel names)
            if ns.NativeShortOn and ns.NativeShortOn() then text = ns.ShortChannels(text, "SHORT") end
            out[#out + 1] = ns.PlainText(text)
        end
    end
    return out
end

local win
local function BuildWindow()
    win = CreateFrame("Frame", "FreeChatCopy", UIParent)
    win:SetSize(720, 460); win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG"); win:SetToplevel(true); win:EnableMouse(true)
    win:SetMovable(true); win:SetResizable(true)
    if win.SetResizeBounds then win:SetResizeBounds(360, 200, 1600, 1200) end
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing)
    tinsert(UISpecialFrames, "FreeChatCopy")
    local bg = win:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(unpack(C.bg))
    local top = win:CreateTexture(nil, "BORDER"); top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetColorTexture(unpack(C.accent))
    win.title = win:CreateFontString(nil, "OVERLAY"); UI.SetFont(win.title, 14)
    win.title:SetPoint("TOPLEFT", 14, -12); win.title:SetTextColor(unpack(C.text))
    local hint = win:CreateFontString(nil, "OVERLAY"); UI.SetFont(hint, 11)
    hint:SetPoint("TOPRIGHT", -40, -14); hint:SetTextColor(unpack(C.muted)); hint:SetText("Ctrl+A then Ctrl+C · Esc to close")
    local close = CreateFrame("Button", nil, win); close:SetSize(22, 22); close:SetPoint("TOPRIGHT", -8, -8)
    local x = close:CreateFontString(nil, "OVERLAY"); UI.SetFont(x, 16); x:SetPoint("CENTER"); x:SetText("×"); x:SetTextColor(unpack(C.dim))
    close:SetScript("OnClick", function() win:Hide() end)

    -- search (0.5): only the lines that contain the words, the words in orange
    local q = CreateFrame("EditBox", nil, win)
    q:SetSize(240, 22); q:SetPoint("TOPLEFT", 14, -36); q:SetAutoFocus(false)
    UI.SetFont(q, 12); q:SetTextColor(unpack(C.text)); q:SetTextInsets(22, 6, 0, 0)
    local qbg = q:CreateTexture(nil, "BACKGROUND"); qbg:SetAllPoints(); qbg:SetColorTexture(unpack(C.control))
    local qline = q:CreateTexture(nil, "BORDER"); qline:SetHeight(1); qline:SetPoint("BOTTOMLEFT"); qline:SetPoint("BOTTOMRIGHT"); qline:SetColorTexture(unpack(C.accent))
    local qi = q:CreateTexture(nil, "ARTWORK"); qi:SetSize(12, 12); qi:SetPoint("LEFT", 6, 0)
    qi:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\Buttons\\search"); qi:SetVertexColor(unpack(C.dim))
    local qh = q:CreateFontString(nil, "OVERLAY"); UI.SetFont(qh, 12); qh:SetPoint("LEFT", 22, 0); qh:SetTextColor(unpack(C.muted)); qh:SetText("Search")
    q:SetScript("OnEscapePressed", function(self) if self:GetText() ~= "" then self:SetText("") else win:Hide() end end)
    q:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    q:SetScript("OnTextChanged", function(self)
        qh:SetShown(self:GetText() == "")
        if win.Render then win.Render() end
    end)
    win.q = q
    win.count = win:CreateFontString(nil, "OVERLAY"); UI.SetFont(win.count, 11)
    win.count:SetPoint("LEFT", q, "RIGHT", 10, 0); win.count:SetTextColor(unpack(C.muted))

    local sf = CreateFrame("ScrollFrame", nil, win)
    sf:SetPoint("TOPLEFT", 12, -66); sf:SetPoint("BOTTOMRIGHT", -16, 14)
    local sbg = win:CreateTexture(nil, "BACKGROUND", nil, 1); sbg:SetPoint("TOPLEFT", sf, -4, 4); sbg:SetPoint("BOTTOMRIGHT", sf, 4, -4)
    sbg:SetColorTexture(unpack(C.panel))
    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetMaxLetters(0)
    UI.SetFont(eb, 13); eb:SetTextColor(unpack(C.text))
    eb:SetWidth(680)
    win:HookScript("OnHide", function() eb:ClearFocus(); q:ClearFocus() end)   -- the keyboard does not stay in a hidden box
    eb:SetScript("OnEscapePressed", function() win:Hide() end)
    eb:SetScript("OnTextChanged", function(self, user) if user and self.value then self:SetText(self.value) end end)
    sf:SetScrollChild(eb)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, d)
        local max = math.max(0, eb:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - d * 40)))
    end)
    sf:SetScript("OnSizeChanged", function(self, w) eb:SetWidth(math.max(100, w - 4)) end)
    win.eb, win.sf = eb, sf

    local grip = CreateFrame("Button", nil, win); grip:SetSize(14, 14); grip:SetPoint("BOTTOMRIGHT", -2, 2)
    local gt = grip:CreateTexture(nil, "OVERLAY"); gt:SetSize(9, 2); gt:SetPoint("BOTTOMRIGHT", -2, 3); gt:SetColorTexture(unpack(C.dim)); gt:SetRotation(math.rad(45))
    grip:SetScript("OnMouseDown", function() win:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function() win:StopMovingOrSizing() end)
end

-- lines that contain every word of the query, with the words in orange (pure: tested)
function ns.SearchLines(lines, query)
    if type(query) ~= "string" or query:match("^%s*$") then return lines, #lines end
    local words = {}
    for w in query:lower():gmatch("%S+") do words[#words + 1] = w end
    local out = {}
    for _, line in ipairs(lines) do
        local low = line:lower()
        local all = true
        for _, w in ipairs(words) do if not low:find(w, 1, true) then all = false; break end end
        if all then
            local hl = line
            for _, w in ipairs(words) do
                local pat = w:gsub("%p", "%%%0")
                -- case-insensitive: build a pattern of [aA] classes
                pat = pat:gsub("%a", function(c) return "[" .. c:lower() .. c:upper() .. "]" end)
                hl = hl:gsub("(" .. pat .. ")", "|cffff8a3d%1|r")
            end
            out[#out + 1] = hl
        end
    end
    return out, #out
end

function ns.CopyFrame(cf, search)
    if not win then BuildWindow() end
    local lines = ns.ReadLines(cf)
    local name = cf and GetChatWindowInfo and GetChatWindowInfo(cf:GetID()) or "Chat"
    win.title:SetText((search and "Search · " or "Copy · ") .. tostring(name) .. "  (" .. #lines .. " lines)")
    win.lines = lines
    win.Render = function()
        local q = win.q:GetText()
        local shown, n = ns.SearchLines(win.lines or {}, q)
        local text = table.concat(shown, "\n")
        win.eb.value = text
        win.eb:SetText(text)
        win.count:SetText((q and q ~= "") and (n .. " found") or "")
    end
    if not search then win.q:SetText("") end
    win.Render()
    win:Show()
    C_Timer.After(0, function()
        win.sf:SetVerticalScroll(math.max(0, win.eb:GetHeight() - win.sf:GetHeight()))
        if search then win.q:SetFocus() else win.eb:SetFocus() end
    end)
end
function ns.SearchFrame(cf) ns.CopyFrame(cf, true) end
function ns.CopyActive() ns.CopyFrame(Selected()) end

-- ------------------------------------------------------------ corner button
ns.Module("copy", function()
    local b = CreateFrame("Button", "FreeChatCopyButton", UIParent)
    b:SetSize(20, 20); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(20)
    local bg = b:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.07, 0.074, 0.085, 0.8)
    local t = b:CreateFontString(nil, "OVERLAY"); UI.SetFont(t, 11); t:SetPoint("CENTER"); t:SetText("C"); t:SetTextColor(unpack(C.accent))
    b:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_LEFT"); GameTooltip:AddLine("Copy this window"); GameTooltip:Show() end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self) if self.cf then ns.CopyFrame(self.cf) end end)
    b:SetAlpha(0)
    local acc = 0
    b:SetScript("OnUpdate", function(self, el)
        acc = acc + el
        if acc < 0.15 then return end
        acc = 0
        -- the visible permanent window under the mouse (or the button itself)
        local over
        if self:IsMouseOver() then over = self.cf
        else
            for _, cf in ipairs(ns.ChatFrames()) do
                if cf:IsVisible() and cf:IsMouseOver(20, 0, 0, 0) then over = cf; break end
            end
        end
        if over ~= self.cf and over then
            self.cf = over
            self:ClearAllPoints(); self:SetPoint("TOPRIGHT", over, "TOPRIGHT", 0, -18)
        end
        -- the Free Chat look has its own Copy button: the corner "C" is only for the game's look
        local P = ns.P()
        if P.look and P.look.skin and P.buttons.mode ~= "NEVER" and not (P.buttons.off and P.buttons.off.copy) then over = nil end
        self:SetAlpha(over and 1 or 0)
        self:EnableMouse(over and true or false)
    end)
end)
