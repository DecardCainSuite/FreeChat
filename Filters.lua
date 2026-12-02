-- Free Chat - message filters: the only way this addon changes the text Blizzard shows.
--
-- One Blizzard filter per event (ChatFrameUtil.AddMessageEventFilter, or the older global). It runs our chain of
-- rewriters. Two rules:
--   * pure: a filter is called once per chat window that shows the event, so it must give the same answer each time
--     and do nothing else (counting, sounds, saving... live in normal event handlers);
--   * a secret message (chat lockdown: encounters, challenge modes, PvP matches) is never read or changed.
-- Decisions that are not pure functions of the text (spam throttle) are taken once per line, keyed by the line ID
-- (arg11), and remembered, so every window gets the same answer.

local ADDON, ns = ...

local chains = {}          -- event -> { { fn, order } ... }
local registered = {}

local AddFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter

local function Run(frame, event, msg, ...)
    if ns.IsSecret(msg) or type(msg) ~= "string" then return false end
    local chain = chains[event]
    if not chain then return false end
    local ctx = { frame = frame, event = event, msg = msg, args = { ... } }
    for i = 1, #chain do
        local ok, err = pcall(chain[i].fn, ctx)
        if not ok then ns.LogError("filter " .. event, err) end
        if ctx.block then return true end
    end
    if ctx.msg ~= msg then return false, ctx.msg, ... end
    return false
end

-- ns.AddRewriter({ "CHAT_MSG_SAY", ... }, fn(ctx), order) ; fn may set ctx.msg (new text) or ctx.block = true
-- ctx.args = the event's other arguments: [1] author, [2] language, ... [10] lineID, [11] guid (arg2.. arg12)
function ns.AddRewriter(events, fn, order)
    for _, event in ipairs(events) do
        chains[event] = chains[event] or {}
        table.insert(chains[event], { fn = fn, order = order or 50 })
        table.sort(chains[event], function(a, b) return a.order < b.order end)
        if not registered[event] and AddFilter then
            registered[event] = true
            AddFilter(event, Run)
        end
    end
end

-- once-per-line memory: decide(lineID, fn) calls fn() the first time and returns the same answer afterwards
local decided, decidedOrder = {}, {}
function ns.Decide(lineID, fn)
    if lineID == nil or ns.IsSecret(lineID) then return fn() end
    local v = decided[lineID]
    if v == nil then
        v = fn() and true or false
        decided[lineID] = v
        decidedOrder[#decidedOrder + 1] = lineID
        if #decidedOrder > 400 then
            for _ = 1, 200 do decided[table.remove(decidedOrder, 1)] = nil end
        end
    end
    return v
end

-- the player-chat events (what people type)
ns.PLAYER_EVENTS = {
    "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
    "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING",
    "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
    "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_COMMUNITIES_CHANNEL",
}

-- ------------------------------------------------------------ cleaning rewriters
ns.Module("filters", function()
    -- Forever sends system messages with no text: they show as an empty line (or a bare timestamp)
    ns.AddRewriter({ "CHAT_MSG_SYSTEM" }, function(ctx)
        if ns.P().dropEmptySystem and ctx.msg:match("^%s*$") then ctx.block = true end
    end, 1)

    -- same text from the same player within a few seconds: shown once (public channels and yells only)
    local seen, count = {}, 0
    local function Prune(now)
        count = 0
        for k, t in pairs(seen) do if now - t > 300 then seen[k] = nil else count = count + 1 end end
    end
    ns.AddRewriter({ "CHAT_MSG_CHANNEL", "CHAT_MSG_YELL", "CHAT_MSG_SAY" }, function(ctx)
        local P = ns.P()
        if not P.spamThrottle then return end
        local author = ns.Str(ctx.args[1])
        if not author or ns.Short(author) == ns.MyName() then return end
        local lineID = ctx.args[10]
        local block = ns.Decide(lineID, function()
            local key = author .. "\1" .. ctx.msg:lower():gsub("%s+", " ")
            local now = GetTime and GetTime() or 0
            local last = seen[key]
            if last == nil then count = count + 1; if count > 500 then Prune(now) end end
            seen[key] = now
            return last ~= nil and (now - last) < (tonumber(P.spamWindow) or 30)
        end)
        if block then ctx.block = true end
    end, 2)
end)
