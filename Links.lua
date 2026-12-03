-- Free Chat - clickable web addresses, link tooltips on hover, Alt/Ctrl clicks on names, the one-line copy box.
--
-- Web addresses become our own "addon" links: |Haddon:FreeChat:url:<address>|h[<address>]|h. A click is caught
-- through EventRegistry "SetItemRef" (the game's channel for addon links; no global hook needed) and opens a copy
-- box (the game cannot open a browser). Existing links in the message are never touched.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

-- ------------------------------------------------------------ web addresses (pure)
local URL_TESTS = {
    "^%a[%w+.%-]+://.+",                         -- http://..., https://..., ftp://...
    "^www%.[%w%-_]+%.[%w%-_%.]*%a%a.*",           -- www.example.com/...
    "^discord%.gg/[%w%-_]+.*",                    -- discord.gg/abc
    "^discord%.com/invite/[%w%-_]+.*",
    "^%d+%.%d+%.%d+%.%d+:%d+.*",                  -- 1.2.3.4:3724
    "^[%w%._%-]+@[%w%-_]+%.[%w%.%-_]*%a%a$",     -- name@mail.com
}
local TRAIL = "[%.,;:!%?%)%]\"']+$"

local function LinkFor(url)
    return "|cff6fb7ff|Haddon:FreeChat:url:" .. url .. "|h[" .. url .. "]|h|r"
end

local function WrapWord(word)
    if word:find("|", 1, true) then return word end
    local tail = word:match(TRAIL) or ""
    local core = tail ~= "" and word:sub(1, #word - #tail) or word
    if #core < 5 then return word end
    for _, t in ipairs(URL_TESTS) do
        if core:find(t) then return LinkFor(core) .. tail end
    end
    return word
end

local function WrapPlain(s)
    if s == "" then return s end
    return (s:gsub("%S+", WrapWord))
end

-- msg -> msg with web addresses made clickable; parts inside existing |H...|h...|h links stay as they are
function ns.WrapURLs(msg)
    if type(msg) ~= "string" then return msg end
    if not (msg:find("://", 1, true) or msg:find("www.", 1, true) or msg:find("discord", 1, true)
            or msg:find("@", 1, true) or msg:find("%d+%.%d+%.%d+%.%d+:%d")) then
        return msg
    end
    local out, pos = {}, 1
    while true do
        local s, e = msg:find("|H.-|h.-|h", pos)
        if not s then break end
        out[#out + 1] = WrapPlain(msg:sub(pos, s - 1))
        out[#out + 1] = msg:sub(s, e)
        pos = e + 1
    end
    out[#out + 1] = WrapPlain(msg:sub(pos))
    return table.concat(out)
end

-- ------------------------------------------------------------ copy box (one line)
local box
function ns.ShowCopy(text, title)
    if not box then
        box = CreateFrame("Frame", "FreeChatCopyLine", UIParent)
        box:SetSize(460, 74)
        box:SetPoint("CENTER", 0, 180)
        box:SetFrameStrata("DIALOG")
        box:SetToplevel(true)
        box:EnableMouse(true)
        box:SetMovable(true)
        box:RegisterForDrag("LeftButton")
        box:SetScript("OnDragStart", box.StartMoving)
        box:SetScript("OnDragStop", box.StopMovingOrSizing)
        tinsert(UISpecialFrames, "FreeChatCopyLine")
        local bg = box:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(unpack(C.bg))
        local top = box:CreateTexture(nil, "BORDER"); top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetColorTexture(unpack(C.accent))
        box.title = box:CreateFontString(nil, "OVERLAY"); UI.SetFont(box.title, 12)
        box.title:SetPoint("TOPLEFT", 12, -10); box.title:SetTextColor(unpack(C.dim))
        local hint = box:CreateFontString(nil, "OVERLAY"); UI.SetFont(hint, 11)
        hint:SetPoint("TOPRIGHT", -12, -10); hint:SetTextColor(unpack(C.muted)); hint:SetText("Ctrl+C to copy · Esc to close")
        local eb = CreateFrame("EditBox", nil, box)
        eb:SetPoint("BOTTOMLEFT", 12, 12); eb:SetPoint("BOTTOMRIGHT", -12, 12); eb:SetHeight(26)
        eb:SetAutoFocus(false); eb:SetTextInsets(6, 6, 0, 0)
        UI.SetFont(eb, 13); eb:SetTextColor(unpack(C.text))
        local ebg = eb:CreateTexture(nil, "BACKGROUND"); ebg:SetAllPoints(); ebg:SetColorTexture(unpack(C.control))
        eb:SetScript("OnEscapePressed", function() box:Hide() end)
        eb:SetScript("OnEnterPressed", function() box:Hide() end)
        -- typing changes nothing: the text always goes back to the copied one
        eb:SetScript("OnTextChanged", function(self, user) if user and self.value then self:SetText(self.value); self:HighlightText() end end)
        eb:SetScript("OnKeyUp", function(_, key) if key == "C" and IsControlKeyDown() then C_Timer.After(0.05, function() box:Hide() end) end end)
        box.eb = eb
    end
    box.title:SetText(title or "Copy")
    box.eb.value = text
    box.eb:SetText(text or "")
    box:Show()
    box.eb:SetFocus()
    box.eb:HighlightText()
end

-- ------------------------------------------------------------ clicks
local function OnAddonLink(link)
    local url = type(link) == "string" and link:match("^addon:FreeChat:url:(.+)$")
    if url then ns.ShowCopy(url, "Web address"); return true end
    local who = type(link) == "string" and link:match("^addon:FreeChat:invite:(.+)$")
    if who then
        local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
        if invite then pcall(invite, who) end
        return true
    end
end

local function OnAnyLink(link, text, button)
    if type(link) ~= "string" or ns.IsSecret(link) then return end
    local P = ns.P()
    if not EventRegistry then OnAddonLink(link) end
    if not P.nameClicks then return end
    local name = link:match("^player:([^:]+)")
    if not name or name == "" then return end
    if IsAltKeyDown() and not IsShiftKeyDown() and not IsControlKeyDown() then
        local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
        if invite then pcall(invite, name) end
    elseif IsControlKeyDown() and not IsShiftKeyDown() then
        ns.ShowCopy(name, "Player name")
    end
end

-- ------------------------------------------------------------ hover tooltips
local TIP_TYPES = { item = true, spell = true, enchant = true, quest = true, achievement = true, currency = true,
                    talent = true, glyph = true, instancelock = true, mount = true, battlepet = false }
local owned
local function OnEnterLink(self, link)
    if not ns.P().hoverTips then return end
    if type(link) ~= "string" or ns.IsSecret(link) then return end
    local kind = link:match("^(%a+):")
    if not (kind and TIP_TYPES[kind]) then return end
    GameTooltip:SetOwner(self, "ANCHOR_CURSOR_RIGHT", 12, 4)
    if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then GameTooltip:Show(); owned = self else GameTooltip:Hide() end
end
local function OnLeaveLink(self)
    if owned == self then owned = nil; GameTooltip:Hide() end
end

ns.Module("links", function()
    ns.AddRewriter(ns.PLAYER_EVENTS, function(ctx)
        if ns.P().urls then ctx.msg = ns.WrapURLs(ctx.msg) end
    end, 30)
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("SetItemRef", function(_, link) ns.Safe("url click", OnAddonLink, link) end, "FreeChat_URL")
    end
    if SetItemRef then hooksecurefunc("SetItemRef", function(...) ns.Safe("link click", OnAnyLink, ...) end) end
    -- frame scripts on the permanent windows only (the edit boxes are never hooked here)
    for _, cf in ipairs(ns.ChatFrames()) do
        cf:HookScript("OnHyperlinkEnter", OnEnterLink)
        cf:HookScript("OnHyperlinkLeave", OnLeaveLink)
    end
    -- also for the text Free Chat draws itself (Display.lua)
    ns.hyperEnter = ns.hyperEnter or {}; ns.hyperLeave = ns.hyperLeave or {}
    table.insert(ns.hyperEnter, OnEnterLink); table.insert(ns.hyperLeave, OnLeaveLink)
end)
