-- Free Chat - Up / Down in the typing box bring back what you sent, kept between sessions (account-wide).
--
-- How it stays clear of taint (rules read in EllesmereUI's chat code):
--   * the sent line is read on the Enter key (OnKeyDown), before the game sends and clears it. (Until 03/12 it came
--     from EventRegistry "ChatFrame.OnEditBoxPreSendText": on this client the rest of the sending then ran as Free
--     Chat, and the box's autoCompleteParams were found written by Free Chat after every message sent.)
--     Never from a hook on AddHistoryLine (that is a field written on the edit box);
--   * the only script hooked on the edit box is OnKeyDown: it runs on a physical key press only, never inside
--     SendText or the box's activation;
--   * the recalled text goes into the box as plain text, without "/g" or "/w Name": a chat type typed back by addon
--     code would switch the box's chat type as addon code (and names here contain spaces);
--   * secure commands (/cast, /ping, /target...) never enter the list; during chat lockdown (encounters, challenge
--     modes, PvP matches) Up / Down are left to the game (Alt+Up / Alt+Down).
-- Only the edit boxes of the permanent windows 1 to 10.

local ADDON, ns = ...

local hooked = {}      -- [editBox] = true
local idx, draft = 0, nil

local function IsOurs(eb) return eb and hooked[eb] end

local function List()
    local db = ns.GetDB()
    db.account.sent = db.account.sent or {}
    return db.account.sent
end

-- pure: should this sent text be kept?
function ns.KeepSent(text)
    if type(text) ~= "string" or ns.IsSecret(text) then return false end
    if text:match("^%s*$") then return false end
    local cmd = text:match("^%s*(/%S+)")
    if cmd and IsSecureCmd and IsSecureCmd(cmd) then return false end
    return true
end

local function Keep(text)
    if not ns.KeepSent(text) then return end
    local list = List()
    if list[#list] ~= text then
        list[#list + 1] = text
        local max = tonumber(ns.P().historySize) or 200
        while #list > max do table.remove(list, 1) end
    end
    idx = 0
end
-- local function Capture(_, eb) ... end   -- was the PreSendText callback (see the top of the file)

-- pure: a slash command (the game runs those before sending, so "pre send" never sees them)
function ns.IsCommand(text) return type(text) == "string" and not ns.IsSecret(text) and text:match("^%s*/%S") ~= nil end

local function OnKeyDown(eb, key)
    if key == "ENTER" or key == "NUMPADENTER" then
        -- every line, commands (/reload, /fnp...) included: taken on the Enter key, before the game sends and clears it
        if ns.P().history then Keep(eb:GetText()) end
        idx, draft = 0, nil
        return
    end
    if key == "ESCAPE" then idx, draft = 0, nil return end
    if key ~= "UP" and key ~= "DOWN" then return end
    -- 03/12, /fchat watch: putting a line back in the box from Free Chat's code (SetText) makes the game re-read the
    -- box as Free Chat, and its autoCompleteParams stay "Free Chat" until the next key typed. The arrows are now the
    -- game's own recall (plain arrows, SetAltArrowKeyMode(false) below), which also fought with ours (a line sent a
    -- moment before did not come back). Free Chat still keeps the sent lines (Keep), unused for now.
    if not ns.P().historyRecall then return end
    if not ns.P().history or IsAltKeyDown() or ns.InLockdown() then return end
    local list = List()
    if #list == 0 then return end
    if key == "UP" then
        if idx == 0 then
            local t = eb:GetText()
            draft = ns.Str(t)
        end
        if idx < #list then idx = idx + 1 end
        eb:SetText(list[#list - idx + 1]); eb:SetCursorPosition(#list[#list - idx + 1])
    else
        if idx <= 0 then return end
        idx = idx - 1
        local t = idx == 0 and (draft or "") or list[#list - idx + 1]
        eb:SetText(t); eb:SetCursorPosition(#t)
    end
end

ns.Module("history", function()
    for _, eb in ipairs(ns.EditBoxes()) do
        if not hooked[eb] then
            hooked[eb] = true
            if eb.SetAltArrowKeyMode then eb:SetAltArrowKeyMode(false) end
            eb:HookScript("OnKeyDown", function(self, key) ns.Safe("history key", OnKeyDown, self, key) end)
        end
    end
    -- no EventRegistry callback on the edit box (see the top of the file): Enter and Escape reset the recall
    -- EventRegistry:RegisterCallback("ChatFrame.OnEditBoxPreSendText", ...)
    -- EventRegistry:RegisterCallback("ChatFrame.OnEditBoxFocusLost", ...)
end)
