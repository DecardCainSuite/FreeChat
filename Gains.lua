-- Free Chat - short lines for gains: loot, money, currency, XP, reputation, skill, quest rewards.
--   "You receive loot: [Linen Cloth]x3."            ->  + [Linen Cloth] x3
--   "Defias Thug dies, you gain 120 experience."     ->  + 120 XP  Defias Thug
--   "Your Stormwind reputation has increased by 25." ->  + 25  Stormwind
-- Message filters only (pure rewrites). A line no pattern knows passes unchanged.

local ADDON, ns = ...

local PLUS = "|cff73d97f+|r "
local MINUS = "|cffff6b61-|r "
local DIM = "|cff9a9fb0"
local XPC = "|cffb38cff"     -- XP numbers
local REPC = "|cff6fb7ff"    -- reputation numbers
local SKC = "|cffffd25a"     -- skill numbers

local M = {}     -- matcher lists, built at login from the client's globals
ns.GainMatchers = M

local function Build()
    -- multiples first: the single pattern ("...: %s.") would also match "...: [x]x3."
    M.lootSelf = ns.Patterns({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "LOOT_ITEM_CREATED_SELF_MULTIPLE",
        "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_CREATED_SELF" })
    M.lootOther = ns.Patterns({ "LOOT_ITEM_MULTIPLE", "LOOT_ITEM_PUSHED_MULTIPLE", "LOOT_ITEM", "LOOT_ITEM_PUSHED" })
    M.money = ns.Patterns({ "YOU_LOOT_MONEY", "LOOT_MONEY_SPLIT", "YOU_LOOT_MONEY_GUILD", "LOOT_MONEY_SPLIT_GUILD" })
    M.currency = ns.Patterns({ "CURRENCY_GAINED_MULTIPLE_BONUS", "CURRENCY_GAINED_MULTIPLE", "CURRENCY_GAINED" })
    M.xpNamed = ns.Patterns({ "COMBATLOG_XPGAIN_EXHAUSTION1", "COMBATLOG_XPGAIN_EXHAUSTION2", "COMBATLOG_XPGAIN_EXHAUSTION4",
        "COMBATLOG_XPGAIN_EXHAUSTION5", "COMBATLOG_XPGAIN_EXHAUSTION1_GROUP", "COMBATLOG_XPGAIN_EXHAUSTION1_RAID",
        "COMBATLOG_XPGAIN_FIRSTPERSON_GROUP", "COMBATLOG_XPGAIN_FIRSTPERSON_RAID", "COMBATLOG_XPGAIN_FIRSTPERSON" })
    M.xpPlain = ns.Patterns({ "COMBATLOG_XPGAIN_QUEST", "COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED_GROUP",
        "COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED_RAID", "COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED" })
    M.repUp = ns.Patterns({ "FACTION_STANDING_INCREASED_ACH_BONUS", "FACTION_STANDING_INCREASED_BONUS",
        "FACTION_STANDING_INCREASED_DOUBLE_BONUS", "FACTION_STANDING_INCREASED" })
    M.repUpGeneric = ns.Patterns({ "FACTION_STANDING_INCREASED_GENERIC" })
    M.repDown = ns.Patterns({ "FACTION_STANDING_DECREASED" })
    M.repDownGeneric = ns.Patterns({ "FACTION_STANDING_DECREASED_GENERIC" })
    M.skill = ns.Patterns({ "SKILL_RANK_UP" })
    M.questXP = ns.Patterns({ "ERR_QUEST_REWARD_EXP_I" })
    M.questMoney = ns.Patterns({ "ERR_QUEST_REWARD_MONEY_S" })
end
ns.BuildGainMatchers = Build

-- "[Linen Cloth]x3" item text may keep "x3" when the client's single pattern caught it
local function Qty(n)
    n = ns.Num(n)
    if n and n > 1 then return " " .. DIM .. "x" .. n .. "|r" end
    return ""
end

-- each returns the short line, or nil to leave the message alone. Pure functions of the text.
local R = {}
ns.GainRewrite = R

function R.loot(msg, P)
    if P.gains.loot then
        local r, name = ns.MatchAny(M.lootSelf, msg)
        if r then
            if name:find("MULTIPLE") then return PLUS .. r[1] .. Qty(r[2]) end
            return PLUS .. r[1]
        end
    end
    if P.gains.lootOthers then
        local r, name = ns.MatchAny(M.lootOther, msg)
        if r then
            local who = r[1]
            if name:find("MULTIPLE") then return DIM .. who .. "|r  " .. r[2] .. Qty(r[3]) end
            return DIM .. who .. "|r  " .. r[2]
        end
    end
end

function R.money(msg, P)
    if not P.gains.money then return end
    local r = ns.MatchAny(M.money, msg)
    if r then return PLUS .. r[1] end
end

function R.currency(msg, P)
    if not P.gains.currency then return end
    local r, name = ns.MatchAny(M.currency, msg)
    if r then
        if name:find("MULTIPLE") then return PLUS .. r[1] .. Qty(r[2]) end
        return PLUS .. r[1]
    end
end

function R.xp(msg, P)
    if not P.gains.xp then return end
    local r, name = ns.MatchAny(M.xpNamed, msg)
    if r then
        local line = PLUS .. XPC .. r[2] .. " XP|r  " .. DIM .. r[1] .. "|r"
        if name:find("EXHAUSTION") and r[3] then line = line .. DIM .. "  (" .. r[3] .. " " .. (r[4] or "") .. ")|r" end
        return line
    end
    r, name = ns.MatchAny(M.xpPlain, msg)
    if r then
        local line = PLUS .. XPC .. r[1] .. " XP|r"
        if name == "COMBATLOG_XPGAIN_QUEST" and r[2] then line = line .. DIM .. "  (" .. r[2] .. " " .. (r[3] or "") .. ")|r" end
        return line
    end
end

function R.rep(msg, P)
    if not P.gains.rep then return end
    local r = ns.MatchAny(M.repUp, msg)
    if r then return PLUS .. REPC .. r[2] .. "|r  " .. r[1] end
    r = ns.MatchAny(M.repDown, msg)
    if r then return MINUS .. REPC .. r[2] .. "|r  " .. r[1] end
    r = ns.MatchAny(M.repUpGeneric, msg)
    if r then return PLUS .. r[1] end
    r = ns.MatchAny(M.repDownGeneric, msg)
    if r then return MINUS .. r[1] end
end

function R.skill(msg, P)
    if not P.gains.skill then return end
    local r = ns.MatchAny(M.skill, msg)
    if r then return PLUS .. r[1] .. " " .. SKC .. r[2] .. "|r" end
end

function R.quest(msg, P)
    if not P.gains.quest then return end
    local r = ns.MatchAny(M.questXP, msg)
    if r then return PLUS .. XPC .. r[1] .. " XP|r  " .. DIM .. "quest|r" end
    r = ns.MatchAny(M.questMoney, msg)
    if r then return PLUS .. r[1] .. "  " .. DIM .. "quest|r" end
end

local BY_EVENT = {
    CHAT_MSG_LOOT = R.loot,
    CHAT_MSG_MONEY = R.money,
    CHAT_MSG_CURRENCY = R.currency,
    CHAT_MSG_COMBAT_XP_GAIN = R.xp,
    CHAT_MSG_COMBAT_FACTION_CHANGE = R.rep,
    CHAT_MSG_SKILL = R.skill,
    CHAT_MSG_SYSTEM = R.quest,
}

ns.Module("gains", function()
    Build()
    local events = {}
    for e in pairs(BY_EVENT) do events[#events + 1] = e end
    ns.AddRewriter(events, function(ctx)
        local fn = BY_EVENT[ctx.event]
        local line = fn and fn(ctx.msg, ns.P())
        if line then ctx.msg = line end
    end, 20)
end)
