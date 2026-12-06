-- Free Chat - whisper inbox: whispers that arrive while you fight or are away are counted, and when the fight ends
-- (or you come back) one line sums them up: "3 whispers while you were fighting: Megas Magisos (2), Cold (1)".
-- A click on the line opens the Whispers tab (or the reply bar). Nothing changes while the whispers arrive: they are
-- still shown as usual; this only makes sure none is missed.

local ADDON, ns = ...
local UI = LibStub("LibFreeUI-1.0")
local C = UI.C

local pending, order, reason = {}, {}, nil

-- pure: summary text from counts { name = n } in arrival order
function ns.InboxText(counts, names, why)
    local total, parts = 0, {}
    for _, n in ipairs(names) do
        local c = counts[n] or 0
        total = total + c
        parts[#parts + 1] = (ns.Short(n) or n) .. (c > 1 and (" (" .. c .. ")") or "")
    end
    if total == 0 then return nil end
    return string.format("%d whisper%s while you were %s: %s", total, total > 1 and "s" or "", why or "busy", table.concat(parts, ", "))
end

local bar
local function ShowSummary()
    local text = ns.InboxText(pending, order, reason)
    wipe(pending); wipe(order); reason = nil
    if not text then return end
    if not bar then
        bar = CreateFrame("Button", "FreeChatInbox", UIParent)
        bar:SetSize(420, 30); bar:SetPoint("TOP", 0, -190); bar:SetFrameStrata("HIGH")
        local bg = bar:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(unpack(C.bg))
        local top = bar:CreateTexture(nil, "BORDER"); top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetColorTexture(unpack(C.accent))
        bar.t = bar:CreateFontString(nil, "OVERLAY"); UI.SetFont(bar.t, 12); bar.t:SetPoint("LEFT", 10, -1); bar.t:SetPoint("RIGHT", -10, -1)
        bar.t:SetJustifyH("LEFT"); bar.t:SetWordWrap(false); bar.t:SetTextColor(unpack(C.text))
        bar:SetScript("OnClick", function(self)
            self:Hide()
            -- the Whispers tab when it is docked
            for _, cf in ipairs(ns.ChatFrames()) do
                if GetChatWindowInfo(cf:GetID()) == "Whispers" and FCFDock_SelectWindow and GENERAL_CHAT_DOCK then
                    pcall(FCFDock_SelectWindow, GENERAL_CHAT_DOCK, cf)
                end
            end
        end)
    end
    bar.t:SetText(text)
    bar:Show()
    bar.hideAt = GetTime() + 12
    bar:SetScript("OnUpdate", function(self) if GetTime() > self.hideAt then self:Hide(); self:SetScript("OnUpdate", nil) end end)
    ns.Print(text)
end

local function Busy()
    if InCombatLockdown() then return "fighting" end
    local afk = UnitIsAFK and UnitIsAFK("player")
    if not ns.IsSecret(afk) and afk then return "away" end   -- secret test first
end

ns.Module("inbox", function()
    ns.On("CHAT_MSG_WHISPER", function(_, msg, author)
        if not ns.P().inbox then return end
        author = ns.Str(author)
        if not author then return end
        local why = Busy()
        if not why then return end
        reason = reason or why
        if not pending[author] then order[#order + 1] = author end
        pending[author] = (pending[author] or 0) + 1
    end)
    ns.On("PLAYER_REGEN_ENABLED", function() if not Busy() then ShowSummary() end end)
    ns.On("PLAYER_FLAGS_CHANGED", function(_, unit) if unit == "player" and not Busy() and next(pending) then ShowSummary() end end)
end)
