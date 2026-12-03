-- Free Chat - safe and full modes, and a taint check you can run anywhere (no dungeon needed).
--
-- Why: during chat lockdown (raid encounters, challenge modes, PvP matches) the game drops a message silently when
-- the edit box was last set up by addon code ("taint"). Some features open the edit box from addon code: the reply
-- bar, /tt and /tf, the [Whisper] link on group posts, and clicks on names in the text Free Chat draws itself.
--
-- Modes (P().safety):
--   SAFE : those features are off (the reply bar only shows who whispered you: press R to answer, the game's own
--          reply; Free Chat does not draw the text). Everything else stays.
--   AUTO : (default) full in the open world, safe inside dungeons, raids, battlegrounds and arenas.
--   FULL : everything, everywhere.
--
-- /fchat taint : checks the edit boxes, the chat windows, the chat colour table and every global variable, and
--                lists what was last written by Free Chat or by another addon. Nothing tainted by Free Chat on the
--                edit boxes = messages will go out in a dungeon too. Run it after using a feature (reply bar,
--                name clicks...) to test that feature.
-- /fchat taintlog on|off : the game's own taint log (Logs\taint.log), for a deeper look.

local ADDON, ns = ...

-- features that open the edit box from addon code
ns.RISKY = { reply = true, tell = true, lfgWhisper = true, display = true }

-- pure: is a risky feature allowed for a mode and a place
function ns.AllowedIn(mode, inInstance, feature)
    if not ns.RISKY[feature] then return true end
    if mode == "FULL" then return true end
    if mode == "SAFE" then return false end
    return not inInstance                -- AUTO
end

local function InInstance()
    if not IsInInstance then return false end
    local ok, inside, kind = pcall(IsInInstance)
    if not ok then return false end
    return inside and kind ~= "none" and true or false
end
ns.InInstance = InInstance

function ns.Allowed(feature)
    return ns.AllowedIn(ns.P().safety or "AUTO", InInstance(), feature)
end
-- a line for the player when a feature is held back
function ns.HeldBack(what)
    local mode = ns.P().safety or "AUTO"
    if mode == "SAFE" then ns.Print(what .. " is off in safe mode (/fchat mode).")
    else ns.Print(what .. " is off inside instances in auto mode, so your messages always go out (/fchat mode).") end
end

-- ------------------------------------------------------------ taint check
-- pure: sort the findings of issecurevariable(table, key) -> { key, by } lists
function ns.TaintFindings(t, check)
    local mine, others = {}, {}
    if type(t) ~= "table" then return mine, others end
    for k in pairs(t) do
        if type(k) == "string" then
            local ok, secure, by = pcall(check, t, k)
            if ok and not secure and by then
                if by == ADDON then mine[#mine + 1] = k else others[#others + 1] = k .. " (" .. by .. ")" end
            end
        end
    end
    table.sort(mine); table.sort(others)
    return mine, others
end

local function Check(label, t, report)
    local mine, others = ns.TaintFindings(t, issecurevariable)
    report[#report + 1] = { label = label, mine = mine, others = others }
    return #mine
end

function ns.TaintCheck(quiet)
    if not issecurevariable then ns.Print("this client has no taint check.") return end
    local report = {}
    local onBox = 0
    for _, eb in ipairs(ns.EditBoxes()) do onBox = onBox + Check(eb:GetName() or "edit box", eb, report) end
    for _, cf in ipairs(ns.ChatFrames()) do Check(cf:GetName() or "chat", cf, report) end
    if type(ChatTypeInfo) == "table" then
        for k, v in pairs(ChatTypeInfo) do if type(v) == "table" then Check("ChatTypeInfo." .. tostring(k), v, report) end end
    end
    -- every global written by Free Chat
    local globals = {}
    local tooltipLines = 0
    for k in pairs(_G) do
        if type(k) == "string" then
            local ok, secure, by = pcall(issecurevariable, k)
            if ok and not secure and by == ADDON and not k:match("^FreeChat") and not k:match("^SLASH_FREECHAT") and not k:match("^BINDING_")
                and k ~= "FreeChat_Binding" then
                -- the game names each new tooltip line globally (GameTooltipTextLeft9...): made while Free Chat showed
                -- a tooltip, harmless for the chat (03/12: the only globals found)
                if k:match("^GameTooltipText") or k:match("^ItemRefTooltipText") or k:match("^ShoppingTooltip%dText") then
                    tooltipLines = tooltipLines + 1
                else
                    globals[#globals + 1] = k
                end
            end
        end
    end
    table.sort(globals)
    local mineTotal = 0
    for _, r in ipairs(report) do mineTotal = mineTotal + #r.mine end
    ns.P().lastTaint = { at = time(), box = onBox, total = mineTotal, globals = globals, mode = ns.P().safety, inside = InInstance() }
    local db = FreeChatDB
    db.taintReport = report
    if quiet then return onBox, mineTotal, globals end
    if onBox == 0 and #globals == 0 then
        ns.Print("|cff73d982taint check OK|r: nothing on the edit boxes or in the game's globals was last written by Free Chat. Messages go out in dungeons too.")
    else
        ns.Print("|cffff6b61taint check|r: " .. onBox .. " value(s) on the edit boxes, " .. #globals .. " global(s) last written by Free Chat.")
    end
    for _, r in ipairs(report) do
        if #r.mine > 0 then ns.Print("  " .. r.label .. ": " .. table.concat(r.mine, ", ")) end
    end
    if #globals > 0 then ns.Print("  globals: " .. table.concat(globals, ", ", 1, math.min(#globals, 15))) end
    if tooltipLines > 0 then ns.Print("  (" .. tooltipLines .. " tooltip line(s) named while Free Chat showed a tooltip: harmless, not counted)") end
    local others = 0
    for _, r in ipairs(report) do others = others + #r.others end
    if others > 0 then ns.Print("  (" .. others .. " value(s) written by other addons: saved in FreeChatDB.taintReport)") end
    return onBox, mineTotal, globals
end

function ns.TaintLog(on)
    if not SetCVar then return end
    pcall(SetCVar, "taintLog", on and "2" or "0")
    ns.Print(on and "the game's taint log is on: play, then /reload or log out; the file is Logs\\taint.log in the game folder. /fchat taintlog off when done."
        or "taint log off.")
end

-- ------------------------------------------------------------ automatic check after a risky feature was used
-- (quiet; the result is shown by /fchat taint and on the Chat options tab)
function ns.AfterRisky(what)
    C_Timer.After(0.5, function()
        local onBox = ns.TaintCheck(true)
        if onBox and onBox > 0 then ns.P().lastTaint.after = what end
    end)
end

ns.Module("safety", function()
    -- tell the player once when auto mode switches
    local was
    ns.On("PLAYER_ENTERING_WORLD", function()
        local inside = InInstance()
        if (ns.P().safety or "AUTO") == "AUTO" and was ~= nil and was ~= inside and ns.P().safetyNotice then
            ns.Print(inside and "safe mode inside this instance (reply bar: press R; the game draws the chat text)." or "back to full mode.")
        end
        was = inside
        ns.Changed()
    end)
end)
