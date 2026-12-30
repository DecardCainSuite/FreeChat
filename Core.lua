-- Free Chat - core: saved variables, profiles, safe calls, events, slash command.
--
-- Rules this addon follows everywhere (learned from the code of EllesmereUI, Chattynator and Prat, see the plan
-- "plan-freechat-suite.md" in the project):
--   * never replace a function or write a field on a Blizzard chat frame or edit box;
--   * never hooksecurefunc an FCF_* function, never write a Blizzard global (CHAT_*_GET, CHAT_FONT_HEIGHTS...);
--   * change message text only through message event filters, which must be pure (no side effects: a filter runs
--     once per chat window that shows the event);
--   * a secret value is tested with issecretvalue() before anything else (even == nil) and passes through whole;
--   * only permanent chat windows 1 to 10 are touched, never temporary whisper windows.

local ADDON, ns = ...
local PREFIX = "|cffff8a3dFree Chat|r: "
-- in a fight the text waits in a queue and is printed when the fight ends (no chat output while locked down)
local lockdownQueue = {}
function ns.Print(msg)
    if InCombatLockdown and InCombatLockdown() then lockdownQueue[#lockdownQueue + 1] = tostring(msg); return end
    print(PREFIX .. tostring(msg))
end

local db

-- ------------------------------------------------------------ secret values
local issecret = issecretvalue
function ns.IsSecret(v) return issecret ~= nil and issecret(v) and true or false end
-- a plain string we may read, or nil
function ns.Str(v)
    if issecret and issecret(v) then return nil end
    if type(v) ~= "string" then return nil end
    return v
end

-- ------------------------------------------------------------ safe calls and error log
local MAX_ERRORS = 50
function ns.LogError(where, err)
    if not db then return end
    db.errors = db.errors or {}
    local e = db.errors
    local msg = tostring(err)
    for _, x in ipairs(e) do
        if x.where == where and x.msg == msg then x.count = (x.count or 1) + 1; return end
    end
    e[#e + 1] = { where = where, msg = msg, count = 1, time = date and date("%Y-%m-%d %H:%M:%S") or "" }
    while #e > MAX_ERRORS do table.remove(e, 1) end
end
-- runs f(...) and returns its results; an error is logged once and nil is returned
-- the last steps Free Chat ran (for /fchat watch: what ran just before a value of the game's turned "Free Chat")
local steps, stepN = {}, 0
function ns.Steps() return steps, stepN end
function ns.Safe(where, f, ...)
    stepN = stepN + 1
    steps[(stepN - 1) % 12 + 1] = { where, GetTime and GetTime() or 0 }
    local r = { pcall(f, ...) }
    if ns.WatchProbe then ns.WatchProbe(where) end
    if r[1] then return select(2, unpack(r)) end
    ns.LogError(where, r[2])
end

-- ------------------------------------------------------------ settings
local function Copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = Copy(x) end
    return t
end
ns.Copy = Copy

local function Fill(p, defaults)
    for k, v in pairs(defaults) do
        if p[k] == nil then p[k] = Copy(v)
        elseif type(v) == "table" and type(p[k]) == "table" then Fill(p[k], v) end
    end
end
local function Prepare(p)
    Fill(p, ns.DEFAULTS)
    return p
end
ns.Prepare = Prepare

function ns.GetDB() return db end
function ns.P()
    if ns.profiles then return ns.profiles:Data() end
    ns.fallback = ns.fallback or Prepare({})
    return ns.fallback
end

-- ------------------------------------------------------------ events
local handlers = {}
local ev = CreateFrame("Frame")
ns.eventFrame = ev
-- ns.On("EVENT", fn): several handlers per event; unknown events are ignored (Forever lacks some)
function ns.On(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        if not pcall(ev.RegisterEvent, ev, event) then handlers[event] = nil; return false end
    end
    table.insert(handlers[event], fn)
    return true
end
ev:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do ns.Safe(event, list[i], event, ...) end
end)
ns.On("PLAYER_REGEN_ENABLED", function()
    local list = lockdownQueue
    lockdownQueue = {}
    for i = 1, #list do print(PREFIX .. list[i]) end
end)

-- modules: ns.Module(name, init) - init runs at PLAYER_LOGIN, in file order
local modules = {}
function ns.Module(name, init) modules[#modules + 1] = { name = name, init = init } end

-- callbacks when a setting changes: ns.OnSetting(fn), ns.Changed()
local onSetting = {}
function ns.OnSetting(fn) onSetting[#onSetting + 1] = fn end
function ns.Changed()
    for _, fn in ipairs(onSetting) do ns.Safe("setting", fn) end
end

ns.On("ADDON_LOADED", function(_, name)
    if name ~= ADDON then return end
    FreeChatDB = type(FreeChatDB) == "table" and FreeChatDB or {}
    db = FreeChatDB
    db.minimap = db.minimap or { hide = false }
    db.account = db.account or {}          -- account-wide data: sent history, mentions, ledger totals
    local LFP = LibStub and LibStub("LibFreeProfiles-1.0", true)
    if LFP then
        ns.profiles = LFP:New("FreeChat", db, function() ns.Changed() end, Prepare, nil, { perCharacter = true })
    else
        db.profiles = db.profiles or {}
        db.profiles.Default = Prepare(db.profiles.Default or {})
        ns.fallback = db.profiles.Default
    end
end)

ns.On("PLAYER_LOGIN", function()
    if ns.profiles then ns.profiles:EnsureCharacter(); ns.profiles:Activate() end
    for _, m in ipairs(modules) do ns.Safe("init " .. m.name, m.init) end
end)

-- ------------------------------------------------------------ helpers shared by the modules
-- the permanent chat windows 1..10 that exist
function ns.ChatFrames()
    local out = {}
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local cf = _G["ChatFrame" .. i]
        if cf then out[#out + 1] = cf end
    end
    return out
end
function ns.IsPermanent(cf)
    if not cf or not cf.GetID then return false end
    local id = cf:GetID()
    return type(id) == "number" and id >= 1 and id <= (NUM_CHAT_WINDOWS or 10)
end

-- the edit boxes of the permanent windows
function ns.EditBoxes()
    local out = {}
    for _, cf in ipairs(ns.ChatFrames()) do
        local eb = cf.editBox or (cf.GetName and _G[cf:GetName() .. "EditBox"])
        if eb then out[#out + 1] = eb end
    end
    return out
end
function ns.IsPermanentEditBox(eb)
    if not eb then return false end
    for _, x in ipairs(ns.EditBoxes()) do if x == eb then return true end end
    return false
end

-- "Name-Realm" -> "Name" (names on Forever may contain a space: never split on spaces)
function ns.Short(name)
    name = ns.Str(name)
    if not name then return nil end
    return name:match("^([^%-]+)") or name
end
-- "First Surname" of a unit. UnitName gives the two parts apart on this client, the author of a message has them
-- together, and two players can have the same first name.
function ns.UnitFull(unit)
    local first, surname
    if UnitName then first, surname = UnitName(unit) end
    first, surname = ns.Str(first), ns.Str(surname)
    if first and surname and surname ~= "" and not first:find(" ", 1, true) then return first .. " " .. surname end
    return first
end
local myName
function ns.MyName()
    if myName then return myName end
    local LFP = LibStub and LibStub("LibFreeProfiles-1.0", true)
    local n = LFP and LFP.FullName and LFP.FullName()
    if not (n and n:find(" ", 1, true)) then n = ns.UnitFull("player") or "" end
    if n:find(" ", 1, true) then myName = n end   -- the surname can still be missing while the game loads
    return n
end
function ns.MyFirstName() return UnitName and UnitName("player") or "" end   -- what people write in a message

function ns.ClassHex(classToken)
    local c = classToken and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken]
    if c and c.colorStr then return c.colorStr end
    if c then return string.format("ff%02x%02x%02x", math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255)) end
    return "ffd9d9d9"
end

function ns.InLockdown()
    return C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() and true or false
end

-- ------------------------------------------------------------ slash
SLASH_FREECHAT1 = "/fchat"
SLASH_FREECHAT2 = "/freechat"
SlashCmdList.FREECHAT = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "copy" then if ns.CopyActive then ns.CopyActive() end
    elseif msg == "mentions" then if ns.ShowMentions then ns.ShowMentions() end
    elseif msg == "rolls" then if ns.ShowRolls then ns.ShowRolls(true) end
    elseif msg == "setup" then if ns.AskLayout then ns.AskLayout(true) end
    elseif msg == "windows" then
        -- each chat window's place, size and how far its drawn parts reach past it (layout checks)
        for i = 1, (NUM_CHAT_WINDOWS or 10) do
            local cf = _G["ChatFrame" .. i]
            local name, _, _, _, _, _, shown, _, docked = GetChatWindowInfo(i)
            if cf and cf:IsShown() and cf.GetLeft and cf:GetLeft() and ns.ChatOutset then
                local l, r, b, t = ns.ChatOutset(cf)
                ns.Print(string.format("%d %s%s: left %d bottom %d, %dx%d, reaches %d / +%d / %d / +%d", i, tostring(name),
                    docked and " (docked)" or "", cf:GetLeft(), cf:GetBottom(), cf:GetWidth(), cf:GetHeight(), l, r, b, t))
            end
        end
    elseif msg == "taint" then if ns.TaintCheck then ns.TaintCheck() end
    elseif msg == "watch" or msg == "watch off" then if ns.Watch then ns.Watch(msg == "watch") end
    elseif msg == "taintlog on" or msg == "taintlog off" then if ns.TaintLog then ns.TaintLog(msg == "taintlog on") end
    elseif msg:match("^mode") then
        local m = msg:match("^mode%s+(%a+)")
        m = m and m:upper()
        if m == "SAFE" or m == "AUTO" or m == "FULL" then ns.P().safety = m; ns.Changed() end
        ns.Print("mode: " .. (ns.P().safety or "AUTO") .. " (safe | auto | full). Auto = full outside instances, safe inside.")
    elseif msg == "unlock" then if ns.EditMover then ns.EditMover(true) end
        ns.Print("drag the orange box to place the edit box, then /fchat lock. Shift+drag a chat button to move the button bar (place: Anywhere).")
    elseif msg == "lock" then if ns.EditMover then ns.EditMover(false) end
    elseif msg == "search" then if ns.SearchFrame then ns.SearchFrame(ns.lastWindow or SELECTED_CHAT_FRAME or ChatFrame1) end
    elseif msg == "ledger reset" then if ns.LedgerReset then ns.LedgerReset() end
    elseif msg == "errors" then
        local e = db and db.errors or {}
        if #e == 0 then ns.Print("no error recorded.") return end
        for _, x in ipairs(e) do ns.Print(string.format("%s x%d %s: %s", x.time or "", x.count or 1, x.where, x.msg)) end
    elseif msg == "help" or msg == "?" then
        ns.Print("/fchat = options · /fchat copy · /fchat search · /fchat unlock (move the edit box) · /fchat mode · /fchat taint · /fchat mentions · /fchat rolls · /fchat setup (chat windows) · /fchat ledger reset · /fchat errors")
        ns.Print("/tt [text] = whisper your target · /tf [text] = whisper your focus")
    elseif ns.Toggle then ns.Toggle() end
end
function FreeChat_Toggle() if ns.Toggle then ns.Toggle() end end
