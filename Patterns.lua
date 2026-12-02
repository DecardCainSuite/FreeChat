-- Free Chat - patterns built from the game's own message formats (LOOT_ITEM_SELF, FACTION_STANDING_INCREASED...).
-- Built at run time from the client's globals, so they work in every client language (idea seen in Chattynator's
-- RedundantText; our own code). Positional arguments ("%2$s") are handled: Match returns values in argument order.

local ADDON, ns = ...

local MAGIC = "[%^%$%(%)%.%[%]%*%+%-%?]"

-- fmt: a format string such as "You receive loot: %sx%d." -> matcher table, or nil if fmt is not a string
function ns.Pattern(fmt)
    if type(fmt) ~= "string" or fmt == "" then return nil end
    local out, order = { "^" }, {}
    local i, n, argn = 1, #fmt, 0
    while i <= n do
        local c = fmt:sub(i, i)
        if c == "%" then
            local rest = fmt:sub(i + 1)
            if rest:sub(1, 1) == "%" then
                out[#out + 1] = "%%"; i = i + 2
            else
                local pos, conv, len
                local p, cv = rest:match("^(%d+)%$[%-%d%.]*([sdfiu])")
                if p then
                    pos, conv = tonumber(p), cv
                    len = #rest:match("^%d+%$[%-%d%.]*[sdfiu]")
                else
                    cv = rest:match("^[%-%d%.]*([sdfiu])")
                    if cv then
                        argn = argn + 1
                        pos, conv = argn, cv
                        len = #rest:match("^[%-%d%.]*[sdfiu]")
                    end
                end
                if pos then
                    if conv == "s" then out[#out + 1] = "(.-)"
                    elseif conv == "f" then out[#out + 1] = "(%-?[%d%.,]+)"
                    else out[#out + 1] = "(%-?[%d,]+)" end
                    order[#order + 1] = pos
                    i = i + 1 + len
                else
                    out[#out + 1] = "%%"; i = i + 1
                end
            end
        elseif c:match(MAGIC) then
            out[#out + 1] = "%" .. c; i = i + 1
        else
            out[#out + 1] = c; i = i + 1
        end
    end
    out[#out + 1] = "$"
    return { pat = table.concat(out), order = order, fmt = fmt }
end

-- returns the values in argument order (1, 2, ...), or nil when text does not match
function ns.Match(p, text)
    if not p or type(text) ~= "string" then return nil end
    local caps = { text:match(p.pat) }
    if caps[1] == nil then return nil end
    local res = {}
    for k, pos in ipairs(p.order) do res[pos] = caps[k] end
    return res
end

-- number from a captured string ("1,250" -> 1250)
function ns.Num(s)
    if type(s) == "number" then return s end
    if type(s) ~= "string" then return nil end
    return tonumber((s:gsub(",", "")))
end

-- a list of global names -> list of matchers (missing globals are skipped)
function ns.Patterns(names)
    local list = {}
    for _, name in ipairs(names) do
        local p = ns.Pattern(_G[name])
        if p then p.name = name; list[#list + 1] = p end
    end
    return list
end

-- first matcher of the list that matches: values, matcher name
function ns.MatchAny(list, text)
    for _, p in ipairs(list) do
        local r = ns.Match(p, text)
        if r then return r, p.name end
    end
end
