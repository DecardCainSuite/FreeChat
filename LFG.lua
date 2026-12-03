-- Free Chat - group-search posts in public channels ("LFM Deadmines need heal", "LF2M SFK") get a [Whisper] link.
-- A click opens a whisper to the poster with your class and level already typed ("Mage 24 "), the same start as
-- Free LFG's "Custom" button: you type the rest. The poster's name travels inside the link, so names with a space
-- work. Detection and link = pure filter.

local ADDON, ns = ...

local KEYS = { "lfm", "lfg", "lf%dm", "lf %d", "lf tank", "lf heal", "lf healer", "lf dps", "lf1", "lf2", "lf3", "lf4",
               "need tank", "need heal", "need healer", "need dps", "need %d more" }

-- pure: does this text look like a group search?
function ns.IsGroupPost(text)
    if type(text) ~= "string" then return false end
    local t = " " .. text:lower():gsub("[%p]", " ") .. " "
    for _, k in ipairs(KEYS) do
        if t:find("%f[%w]" .. k .. "%f[%W]") then return true end
    end
    return false
end

local function LinkFor(author)
    return "  |cff6fb7ff|Haddon:FreeChat:lfg:" .. author .. "|h[Whisper]|h|r"
end

local function OnClick(link)
    local who = type(link) == "string" and link:match("^addon:FreeChat:lfg:(.+)$")
    if not who then return end
    if ns.InLockdown() then ns.Print("chat is locked during this fight.") return end
    if not ns.Allowed("lfgWhisper") then ns.HeldBack("The [Whisper] link") return end
    local send = (ChatFrameUtil and ChatFrameUtil.SendTell) or ChatFrame_SendTell
    if not send then return end
    pcall(send, who)
    local className = UnitClass("player")
    local start = (className or "") .. " " .. (UnitLevel("player") or "") .. " "
    local eb = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
    if eb and eb.Insert and not ns.IsSecret(className) then eb:Insert(start) end
    if ns.AfterRisky then ns.AfterRisky("[Whisper] link") end
end

ns.Module("lfg", function()
    ns.AddRewriter({ "CHAT_MSG_CHANNEL" }, function(ctx)
        if not ns.P().lfgLinks or not ns.Allowed("lfgWhisper") then return end
        local author = ns.Str(ctx.args[1])
        if not author or ns.Short(author) == ns.MyName() then return end
        if ns.IsGroupPost(ctx.msg) then ctx.msg = ctx.msg .. LinkFor(author) end
    end, 60)
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("SetItemRef", function(_, link) ns.Safe("lfg click", OnClick, link) end, "FreeChat_LFG")
    end
end)
