local ns = NS
local pass, fail = 0, 0
local function eq(name, got, want)
    if got == want then pass = pass + 1
    else fail = fail + 1; io.write("FAIL " .. name .. "\n   got:  " .. tostring(got) .. "\n   want: " .. tostring(want) .. "\n") end
end
local function strip(s) return (tostring(s):gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

FIRE("ADDON_LOADED", "FreeChat")
FIRE("PLAYER_LOGIN")
eq("no init error", #(FreeChatDB.errors or {}), 0)
for _, e in ipairs(FreeChatDB.errors or {}) do io.write("  init error: " .. e.where .. ": " .. e.msg .. "\n") end

-- patterns
local p = ns.Pattern("%s dies, you gain %d experience. (%s exp %s bonus)")
local r = ns.Match(p, "Defias Thug dies, you gain 120 experience. (+60 exp Rested bonus)")
eq("pattern 1", r and r[1], "Defias Thug"); eq("pattern 2", r and r[2], "120"); eq("pattern 4", r and r[4], "Rested")
local pp = ns.Pattern("%2$s gains %1$d")
local r2 = ns.Match(pp, "Bob gains 5")
eq("positional", r2 and r2[1], "5"); eq("positional 2", r2 and r2[2], "Bob")
eq("no match", ns.Match(p, "hello"), nil)

-- gains rewrites through the real filter chain
local LINK = "|cff1eff00|Hitem:2589::::::::1:::::::|h[Linen Cloth]|h|r"
local b, m = FILTER("CHAT_MSG_LOOT", "You receive loot: " .. LINK .. "x3.")
eq("loot multiple", strip(m), "+ [Linen Cloth] x3")
b, m = FILTER("CHAT_MSG_LOOT", "You receive loot: " .. LINK .. ".")
eq("loot single", strip(m), "+ [Linen Cloth]")
b, m = FILTER("CHAT_MSG_LOOT", "Megas Magisos receives loot: " .. LINK .. ".")
eq("loot other (space in name)", strip(m), "Megas Magisos  [Linen Cloth]")
b, m = FILTER("CHAT_MSG_COMBAT_XP_GAIN", "Defias Thug dies, you gain 120 experience.")
eq("xp named", strip(m), "+ 120 XP  Defias Thug")
b, m = FILTER("CHAT_MSG_COMBAT_XP_GAIN", "Defias Thug dies, you gain 120 experience. (+60 exp Rested bonus)")
eq("xp rested", strip(m), "+ 120 XP  Defias Thug  (+60 Rested)")
b, m = FILTER("CHAT_MSG_COMBAT_FACTION_CHANGE", "Your Stormwind reputation has increased by 25.")
eq("rep up", strip(m), "+ 25  Stormwind")
b, m = FILTER("CHAT_MSG_COMBAT_FACTION_CHANGE", "Your Defias Brotherhood reputation has decreased by 5.")
eq("rep down", strip(m), "- 5  Defias Brotherhood")
b, m = FILTER("CHAT_MSG_SKILL", "Your skill in Tailoring has increased to 87.")
eq("skill", strip(m), "+ Tailoring 87")
b, m = FILTER("CHAT_MSG_MONEY", "You loot 1 Silver, 20 Copper")
eq("money", strip(m), "+ 1 Silver, 20 Copper")
b, m = FILTER("CHAT_MSG_SYSTEM", "Experience gained: 1250.")
eq("quest xp", strip(m), "+ 1250 XP  quest")
b, m = FILTER("CHAT_MSG_LOOT", "Something new the game says.")
eq("unknown passes", m, "Something new the game says.")
-- secret passes whole
b, m = FILTER("CHAT_MSG_LOOT", SECRET)
eq("secret untouched", m, SECRET)

-- empty system line
b = FILTER("CHAT_MSG_SYSTEM", "")
eq("empty system blocked", b, true)
b = FILTER("CHAT_MSG_SYSTEM", "Hello")
eq("system kept", b, false)

-- urls
eq("url http", strip(ns.WrapURLs("see https://wago.io/abc, ok")), "see [https://wago.io/abc], ok")
eq("url www", strip(ns.WrapURLs("www.curseforge.com/wow")), "[www.curseforge.com/wow]")
eq("url discord", ns.WrapURLs("join discord.gg/abcd!"):find("Haddon:FreeChat:url:discord.gg/abcd|h", 1, true) ~= nil, true)
eq("url ip", ns.WrapURLs("server 1.2.3.4:3724") :find("url:1.2.3.4:3724", 1, true) ~= nil, true)
eq("url inside link untouched", ns.WrapURLs(LINK .. " http://x.io"):sub(1, #LINK), LINK)
eq("no url", ns.WrapURLs("just words."), "just words.")
eq("number not url", ns.WrapURLs("I have 3.5 gold"), "I have 3.5 gold")
b, m = FILTER("CHAT_MSG_GUILD", "look www.example.com", "Bob", "", "", "", "", 0, 0, "", 0, 77)
eq("url via filter", m:find("Haddon:FreeChat:url:www.example.com", 1, true) ~= nil, true)

-- spam: same text twice from the same author, different line IDs -> second blocked; same line ID (other window) -> same answer
NOW = 2000
b = FILTER("CHAT_MSG_CHANNEL", "WTS stuff", "Seller", "", "", "", "", 0, 0, "", 0, 501)
eq("spam first shown", b, false)
b = FILTER("CHAT_MSG_CHANNEL", "WTS stuff", "Seller", "", "", "", "", 0, 0, "", 0, 501)
eq("spam same line, other window", b, false)
NOW = 2005
b = FILTER("CHAT_MSG_CHANNEL", "WTS  STUFF", "Seller", "", "", "", "", 0, 0, "", 0, 502)
eq("spam repeat blocked", b, true)
NOW = 2100
b = FILTER("CHAT_MSG_CHANNEL", "WTS stuff", "Seller", "", "", "", "", 0, 0, "", 0, 503)
eq("spam after window shown", b, false)

-- mentions
ns.P().mentionWords = "tank, Onyxia"
ns.Changed()
local hm, found = ns.HighlightMentions("need a TANK for onyxia, Decard?")
eq("mention found", found, true)
eq("mention text", strip(hm), "need a TANK for onyxia, Decard?")
local _, f2 = ns.HighlightMentions("tanks are fine, Decardo")
eq("whole words only", f2, false)
local _, f3 = ns.HighlightMentions(LINK .. " decard")
eq("mention after link", f3, true)
local hm4 = ns.HighlightMentions("|cff1eff00|Hitem:1|h[Decard's Tank]|h|r")
eq("inside link untouched", hm4, "|cff1eff00|Hitem:1|h[Decard's Tank]|h|r")
SOUNDS = 0
FIRE("CHAT_MSG_GUILD", "hey Decard", "Megas Magisos")
eq("mention stored", FreeChatDB.account.mentions[1] and FreeChatDB.account.mentions[1].who, "Megas Magisos")
eq("mention sound", SOUNDS, 1)
FIRE("CHAT_MSG_GUILD", "hey Decard", "Decard")
eq("own message ignored", #FreeChatDB.account.mentions, 1)
-- the client gives the first name and the surname apart; the author of a message has them together
do
    local one = UnitName
    UnitName = function(u) if u == "party1" then return "Decard", "Other" elseif u == "party2" then return "Decard", "Third" end return "Decard", "Exe" end
    eq("my full name", ns.MyName(), "Decard Exe")
    FIRE("CHAT_MSG_GUILD", "hey Decard", "Decard Exe-Realm")
    eq("own message ignored, full name", #FreeChatDB.account.mentions, 1)
    FIRE("CHAT_MSG_GUILD", "hey Decard", "Decard Other-Realm")
    eq("same first name, another player", FreeChatDB.account.mentions[1].who, "Decard Other-Realm")
    eq("full name of a unit", ns.UnitFull("party1"), "Decard Other")
    table.remove(FreeChatDB.account.mentions, 1)
    UnitName = one
end

-- rolls
local n, roll, lo, hi = ns.ParseRoll("Megas Magisos rolls 57 (1-100)")
eq("roll name", n, "Megas Magisos"); eq("roll value", roll, 57); eq("roll hi", hi, 100)
local sorted = ns.SortRolls({ { name = "A", roll = 40, low = 1, high = 100, n = 1 }, { name = "B", roll = 90, low = 1, high = 50, n = 2 },
                              { name = "C", roll = 75, low = 1, high = 100, n = 3 } })
eq("roll sort", sorted[1].name .. sorted[2].name .. sorted[3].name, "CAB")
eq("item id", ns.ItemRollItemID("|cff1eff00|Hitem:19019:0:0|h[Thunderfury]|h|r"), 19019)
local rs = ns.ItemRollSort({ { name = "Low", roll = 10, rank = 0 }, { name = "Win", roll = 5, rank = 2, winner = true }, { name = "Hi", roll = 90, rank = 1 } })
eq("roll order winner first", rs[1].name .. rs[2].name .. rs[3].name, "WinLowHi")
local sum = ns.ItemRollSummary({ { name = "Win", roll = 97, kind = "Need", winner = true }, { name = "Me", roll = 41, kind = "Need", mine = true }, { name = "C", roll = 12, kind = "Greed" }, { name = "D", kind = "Greed" } })
eq("folded: my roll", sum.kind .. sum.roll, "Need41"); eq("folded: the others", sum.need .. "/" .. sum.greed, "1/2"); eq("folded: the winner", sum.winner.name, "Win"); eq("folded: not me", sum.won, false)
sum = ns.ItemRollSummary({ { name = "C", roll = 12, kind = "Greed" } }, "Pass")
eq("folded: passed", sum.kind .. sum.need .. sum.greed .. tostring(sum.roll), "Pass01nil")

-- history
eq("keep normal", ns.KeepSent("hello"), true)
eq("drop secure", ns.KeepSent("/cast Fireball"), false)
eq("drop empty", ns.KeepSent("  "), false)
eq("drop secret", ns.KeepSent(SECRET), false)
local eb = ChatFrame1EditBox
local mt0 = getmetatable(eb)
local enter = mt0._methods.GetScript(eb, "hook:OnKeyDown")
eb._text = "first message"; enter(eb, "ENTER")
eb._text = "second"; enter(eb, "ENTER")
eq("history saved", #FreeChatDB.account.sent, 2)
eq("no edit box callback", CALLBACKS["ChatFrame.OnEditBoxPreSendText"] == nil and CALLBACKS["ChatFrame.OnEditBoxShow"] == nil, true)
local key = nil
for f, _ in pairs({}) do end
eb._text = "draft"
-- the OnKeyDown hook
local hook
for _, h in ipairs({}) do end
local mt = getmetatable(eb)
hook = mt._methods.GetScript(eb, "hook:OnKeyDown")
ns.P().historyRecall = true   -- off by default since 03/12 (the game's own recall); the code stays tested
hook(eb, "UP"); eq("up 1", eb._text, "second")
hook(eb, "UP"); eq("up 2", eb._text, "first message")
hook(eb, "UP"); eq("up stays", eb._text, "first message")
hook(eb, "DOWN"); eq("down", eb._text, "second")
hook(eb, "DOWN"); eq("down to draft", eb._text, "draft")
LOCKDOWN = true; eb._text = "x"; hook(eb, "UP"); eq("lockdown untouched", eb._text, "x"); LOCKDOWN = false
-- commands are taken on Enter (the game runs them before "pre send")
eb._text = "/fnp"; hook(eb, "ENTER"); eb._text = ""
hook(eb, "UP"); eq("up command", eb._text, "/fnp")
eb._text = "/cast Fireball"; hook(eb, "ENTER")
eq("secure command not kept", FreeChatDB.account.sent[#FreeChatDB.account.sent], "/fnp")
eq("is command", ns.IsCommand(" /reload"), true)

-- reply list
local list = {}
ns.ReplyAdd(list, "Megas Magisos", "MAGE", true, 3)
ns.ReplyAdd(list, "Cold", nil, true, 3)
ns.ReplyAdd(list, "Megas Magisos", nil, true, 3)
eq("reply order", list[1].name, "Megas Magisos"); eq("reply unread", list[1].unread, 2); eq("reply class kept", list[1].class, "MAGE")
ns.ReplyAdd(list, "Megas Magisos", nil, false, 3)
eq("reply read", list[1].unread, 0)
for i = 1, 5 do ns.ReplyAdd(list, "P" .. i, nil, true, 3) end
eq("reply cap", #list, 3)

-- ledger
eq("money fmt", strip(ns.FormatMoney(12345)), "1g 23s")
eq("money small", strip(ns.FormatMoney(250)), "2s 50c")
eq("big", ns.FormatBig(12400), "12.4k")
local s = { start = 0, earned = 36000, spent = 0, xp = 6000, rep = { Stormwind = 75 }, items = 3, quality = { [2] = 2, [1] = 1 }, levels = 0 }
eq("ledger text", strip((ns.LedgerText(s, 1800, 3000))), "7g 20s/h  ·  12.0k XP/h  ·  level in 15 min  ·  rep +75  ·  2 green+")
MONEY = 100; FIRE("PLAYER_ENTERING_WORLD", true, false)
MONEY = 1100; FIRE("PLAYER_MONEY")
eq("ledger money", ns.LedgerSession().earned, 1000)
XP, XPMAX = 900, 1000; FIRE("PLAYER_XP_UPDATE")
XP, XPMAX = 50, 1200; FIRE("PLAYER_XP_UPDATE")
eq("ledger xp with level up", ns.LedgerSession().xp, 800 + 150)
FIRE("CHAT_MSG_COMBAT_FACTION_CHANGE", "Your Stormwind reputation has increased by 25.")
eq("ledger rep", ns.LedgerSession().rep.Stormwind, 25)
FIRE("CHAT_MSG_LOOT", "You receive loot: " .. LINK .. "x3.")
eq("ledger items", ns.LedgerSession().items, 3)
eq("ledger quality from colour", ns.LedgerSession().quality[2], 3)

-- split layout
local L = ns.SplitLayout(1920, 1080, { 20, 40, 430, 180 })
eq("split narrow: whispers above guild", L.Whispers[3] > L.Guild[3], true)
local W = ns.SplitLayout(3440, 1440, { 20, 40, 430, 180 })
eq("split wide: whispers beside chat", W.Whispers[2] > 430, true)
eq("gains right", L.Gains[1], "BOTTOMRIGHT")

eq("no runtime error", #(FreeChatDB.errors or {}), 0)
for _, e in ipairs(FreeChatDB.errors or {}) do io.write("  error: " .. e.where .. ": " .. e.msg .. "\n") end
io.write(string.format("%d passed, %d failed", pass, fail), "\n")

-- ===== 0.2: names, inbox, LFG
pass, fail = 0, 0
ns.PutName("Megas Magisos", "MAGE", 24, { guild = true, rank = "Officer", note = "Main: Cold", main = "Cold" })
ns.PutName("Cold", "MAGE", 60)
eq("colour two-word name", ns.ColourNames("ask Megas Magisos now"), "ask |cff3fc7ebMegas Magisos|r now")
eq("colour one-word name", ns.ColourNames("Cold, come"), "|cff3fc7ebCold|r, come")
eq("no partial", ns.ColourNames("Colder"), "Colder")
eq("link untouched", ns.ColourNames("|Hplayer:Cold|h[Cold]|h"), "|Hplayer:Cold|h[Cold]|h")
eq("colour code untouched", ns.ColourNames("|cffff0000Cold|r"), "|cffff0000Cold|r")
eq("texture untouched", ns.ColourNames("|TInterface\\Cold:0|t x"), "|TInterface\\Cold:0|t x")
eq("main from note", ns.MainFromNote("Main: Megas Magisos"), "Megas Magisos")
eq("alt of", ns.MainFromNote("alt of Cold"), "Cold")
eq("alt de", ns.MainFromNote("alt de Cold"), "Cold")
eq("plain note", ns.MainFromNote("good healer"), nil)
eq("inbox text", ns.InboxText({ ["Megas Magisos"] = 2, Cold = 1 }, { "Megas Magisos", "Cold" }, "fighting"),
   "3 whispers while you were fighting: Megas Magisos (2), Cold")
eq("inbox empty", ns.InboxText({}, {}, "x"), nil)
eq("lfm", ns.IsGroupPost("LFM Deadmines need heal"), true)
eq("lf2m", ns.IsGroupPost("LF2M SFK!"), true)
eq("need tank", ns.IsGroupPost("need tank for RFC"), true)
eq("not lfg", ns.IsGroupPost("selling linen cloth"), false)
eq("not inside word", ns.IsGroupPost("elfgate"), false)
local b2, m2 = FILTER("CHAT_MSG_CHANNEL", "LFM DM need heal", "Megas Magisos", "", "", "", "", 0, 0, "", 0, 900)
eq("lfg link added", m2:find("Haddon:FreeChat:lfg:Megas Magisos|h[Whisper]", 1, true) ~= nil, true)
eq("name coloured in lfg post", m2:find("|cff3fc7eb", 1, true) == nil, true)
eq("no runtime error 0.2", #(FreeChatDB.errors or {}), 0)
for _, e in ipairs(FreeChatDB.errors or {}) do io.write("  error: " .. e.where .. ": " .. e.msg .. "\n") end
io.write(string.format("0.2: %d passed, %d failed\n", pass, fail))

-- ------------------------------------------------------------ 0.3: ledger spot, realm key
pass, fail = 0, 0
local x, y, w = NS.LedgerSpot(100, 430, 260)        -- tabs end at 260: bar from there to the right edge, in the tab row
eq("ledger x after tabs", x, 166); eq("ledger in tab row", y, 4); eq("ledger width", w, 264)
x, y, w = NS.LedgerSpot(100, 430, 450)              -- tabs nearly fill the row: one row higher, full width
eq("ledger above tabs x", x, 0); eq("ledger above tabs y", y, 28); eq("ledger above tabs w", w, 430)
x, y, w = NS.LedgerSpot(100, 430, nil)              -- no tab
eq("ledger no tab", x, 0); eq("ledger no tab w", w, 430)
local LFP = LibStub("LibFreeProfiles-1.0")
eq("lfp minor 5", select(2, LibStub:GetLibrary("LibFreeProfiles-1.0")), 5)
GetRealmName = function() return "" end; GetNormalizedRealmName = nil
eq("no key while realm unknown", LFP.CharKey(), nil)
GetRealmName = function() return "CAMWOW EU4 Realm 2 PvP" end
eq("key with realm", LFP.CharKey(), "Decard - CAMWOW EU4 Realm 2 PvP")
local store = { profiles = { Decard = { a = 1 } }, profileKeys = { ["Decard - "] = "Decard" } }
local m = LFP:New("Test", store, nil, nil, nil, { perCharacter = true })
eq("adopts empty-realm key", store.profileKeys["Decard - CAMWOW EU4 Realm 2 PvP"], "Decard")
eq("old key removed", store.profileKeys["Decard - "], nil)
eq("same data", m:Data().a, 1)
io.write(string.format("0.3: %d passed, %d failed\n", pass, fail))

-- ------------------------------------------------------------ 0.3b: key while the realm is unknown
pass, fail = 0, 0
local LFP2 = LibStub("LibFreeProfiles-1.0")
GetRealmName = function() return "" end
local st2 = { profiles = { MAge = { b = 2 }, Default = { b = 0 } }, profileKeys = { ["Decard - CAMWOW EU4 Realm 2 PvP"] = "MAge" } }
local m2 = LFP2:New("Test2", st2, nil, nil, nil, { perCharacter = true })
eq("realm unknown: known key used", m2:Data().b, 2)
eq("no empty-realm key written", st2.profileKeys["Decard - "], nil)
GetRealmName = function() return "CAMWOW EU4 Realm 2 PvP" end
eq("realm known: same profile", m2:Data().b, 2)
-- 4: a realm that never comes (seen on Forever) and no saved key: "Name - ", never the shared "?"
GetRealmName = function() return "" end
local st3 = { profiles = { ["Free UI"] = { b = 9 }, Default = { b = 0 } }, profileKeys = { ["?"] = "Free UI" } }
local m3 = LFP2:New("Test3", st3, nil, nil, nil, { perCharacter = true })
eq("no shared ? key", st3.profileKeys["?"], nil)
m3:Set("Free UI", m3:Current())
eq("realm-less key kept", st3.profileKeys["Decard - "], "Free UI")
eq("profile active", m3:Data().b, 9)
GetRealmName = function() return "CAMWOW EU4 Realm 2 PvP" end
eq("realm known later: taken over", m3:Current(), "Free UI")
io.write(string.format("0.3b: %d passed, %d failed\n", pass, fail))

-- Free UI layout (0.3)
do
    local pass0, fail0 = pass, fail
    local opened, reset, undock = {}, 0, 0
    WINNAMES = {}
    FCF_ResetChatWindows = function() reset = reset + 1; WINNAMES = { "General" } end
    FCF_SetWindowName = function(cf, n) WINNAMES[cf:GetID() or 1] = n end
    FCF_OpenNewWindow = function(n) local i = #WINNAMES + 1; WINNAMES[i] = n; opened[#opened + 1] = n; return _G["ChatFrame" .. i] end
    FCF_UnDockFrame = function() undock = undock + 1 end
    local L = LibStub("LibFreeLayout-1.0")
    local lay = { ["CHAT:main"] = { point = "BOTTOMLEFT", x = 4, y = 4, w = 544, h = 231 },
                  ["CHAT:guild"] = { point = "BOTTOMLEFT", x = 552, y = 4, w = 400, h = 231 } }
    L:ApplyLayout(lay, {})
    eq("freeui: reset once", reset, 1)
    eq("freeui: 3 windows opened", #opened, 3)
    eq("freeui: signature", ns.P().windowLayout, "FREEUI:Guild")
    eq("freeui: main saved", ns.P().freeLayout.w, 544)
    eq("freeui: guild undocked", undock >= 1, true)
    L:ApplyLayout(lay, {})
    eq("freeui: no rebuild when same", reset, 1)
    lay["CHAT:whisper"] = { point = "BOTTOMLEFT", x = 956, y = 4, w = 400, h = 231 }
    L:ApplyLayout(lay, {})
    eq("freeui: rebuild when changed", reset, 2)
    eq("freeui: signature 2", ns.P().windowLayout, "FREEUI:Guild:Whispers")
    io.write(string.format("freeui: %d passed, %d failed\n", pass - pass0, fail - fail0))
end

-- 0.4 look, buttons, edit box, channels ; 0.5 comfort
do
    local pass0, fail0 = pass, fail
    -- settings per window
    eq("resolve own", ns.Resolve({ bg = "VERRE" }, { bg = "BRAISE" }, "bg"), "BRAISE")
    eq("resolve general", ns.Resolve({ bg = "VERRE" }, {}, "bg"), "VERRE")
    eq("resolve false kept", ns.Resolve({ strip = true }, { strip = false }, "strip"), false)
    eq("bg alpha hover", ns.BgAlpha("BRAISE", 35, 85, true, false, true), 0.85)
    eq("bg alpha idle", ns.BgAlpha("BRAISE", 35, 85, false, false, true), 0.35)
    eq("bg alpha combat", ns.BgAlpha("BRAISE", 35, 85, true, true, true), 0)
    eq("bg alpha none", ns.BgAlpha("NONE", 35, 85, true, false, false), 0)
    ns.WinSet("Guild", "bg", "BRAISE")
    eq("winset stored", ns.P().windows.Guild.bg, "BRAISE")
    -- strip groups: two windows side by side on one row, one far above
    local g = ns.StripGroups({ { l = 400, r = 700, b = 10, t = 250 }, { l = 0, r = 390, b = 12, t = 250 }, { l = 0, r = 390, b = 400, t = 600 } })
    eq("strip: one group", #g, 1)
    eq("strip: two in it", g[1] and #g[1], 2)
    eq("strip: sorted", g[1] and g[1][1].l, 0)
    -- buttons
    local cfg = ns.P().buttons
    local shown = ns.ButtonsShown(cfg)
    eq("buttons shown by default", table.concat(shown, ","), "friends,channels,copy,search,settings,bottom")
    eq("buttons new id appended", table.concat(ns.ButtonsShown({ order = { "copy" }, off = {} }), ","):sub(1, 13), "copy,friends,")
    local a, r, x, y, v = ns.ButtonsAnchor("TABS")
    eq("anchor tabs horizontal", v, false)
    a, r, x, y, v = ns.ButtonsAnchor("LEFT_OUT")
    eq("anchor left out", a .. ">" .. r, "TOPRIGHT>TOPLEFT")
    -- edit box
    eq("label say", ns.EditLabel("SAY"), "Say")
    eq("label whisper", ns.EditLabel("WHISPER", "Megas Magisos-Realm"), "To Megas Magisos")
    eq("vertical name", ns.VerticalName("Gains", 9), "G\na\ni\nn\ns")
    eq("vertical cut", ns.VerticalName("Whispers", 4), "W\nh\ni\n.")
    eq("upper keeps bnet code", ns.UpperKeep("To |Kq23|k"), "TO |Kq23|k")
    eq("upper plain", ns.UpperKeep("1. General"), "1. GENERAL")
    eq("label raid warning", ns.EditLabel("RAID_WARNING"), "Raid warning")
    local c1, near = ns.EditCounter(string.rep("a", 240))
    eq("counter", c1, "240 / 255"); eq("counter near", near, true)
    eq("anchors above", ns.EditAnchors("ABOVE", nil, 0)[1][1], "BOTTOMLEFT")
    eq("anchors free", ns.EditAnchors("FREE", { 100, 200, 300 }, 0)[2][4], 400)
    eq("anchors reserve", ns.EditAnchors("BELOW", nil, 50)[2][4], -46)
    -- channels
    local rows = ns.ChannelRows({ "General", "Trade" })
    local found
    for _, rr in ipairs(rows) do if rr[1] == "CH:Trade" then found = rr end end
    eq("channel row inserted", found and found[4], "Trade")
    do local hs, party = {}, nil; for _, rr in ipairs(rows) do if rr[1] == "h" then hs[#hs + 1] = rr[2] end; if rr[1] == "PARTY_LEADER" then party = rr end end
       eq("sections like the game", table.concat(hs, "|"), "Player messages|Channels|Combat|Player vs. Player|Other|Creature messages")
       eq("party leader row", party and party[2], "Party leader") end
    do local wg = ns.WizardGroups(); local n = 0; for _ in pairs(wg) do n = n + 1 end; eq("wizard windows", n, 4) end
    local map, warn = ns.ChannelMap({ { "SAY", "Say", { "SAY" } }, { "LOOT", "Loot", { "LOOT" } }, { "GUILD", "Guild", { "GUILD" } } },
        { { g = { SAY = true, GUILD = true } }, { g = { GUILD = true } } },
        function(w, row) return w.g[row[3][1]] or false end)
    eq("channel map say", #map.SAY, 1)
    eq("channel nowhere", warn.LOOT, "nowhere")
    eq("channel twice", warn.GUILD, "twice")
    -- comfort
    eq("raid icon", ns.RaidIcons("pull {skull} now"), "pull |TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:0|t now")
    eq("raid rt", ns.RaidIcons("{RT1}"), "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t")
    eq("raid unknown kept", ns.RaidIcons("{hello}"), "{hello}")
    eq("item icon", ns.ItemIcons("x |cff1eff00|Hitem:2589|h[Linen]|h|r", function(id) return id == 2589 and 132889 or nil end),
        "x |cff1eff00|T132889:0|t|Hitem:2589|h[Linen]|h|r")
    eq("asks invite", ns.AsksInvite("inv pls", "inv, invite, 1"), true)
    eq("asks invite 1", ns.AsksInvite(" 1 ", "inv, invite, 1"), true)
    eq("no invite inside word", ns.AsksInvite("investing", "inv, invite"), false)
    eq("no invite number in text", ns.AsksInvite("I have 1 sword", "1"), false)
    local found2, n2 = ns.SearchLines({ "Megas: hello there", "Cold: bye", "megas again" }, "MEGAS")
    eq("search count", n2, 2)
    eq("search highlight", found2[1], "|cffff8a3dMegas|r: hello there")
    eq("pill text", ns.PillText(12):sub(1, 6), "12 new")
    -- filters: invite link, raid icons in channels
    local _, wm = FILTER("CHAT_MSG_WHISPER", "inv please", "Megas Magisos")
    eq("invite link added", wm and wm:find("addon:FreeChat:invite:Megas Magisos", 1, true) ~= nil, true)
    local _, cm = FILTER("CHAT_MSG_CHANNEL", "LFM {skull} DM", "Holy Bea")
    eq("raid icon in channel", cm and cm:find("RaidTargetingIcon_8", 1, true) ~= nil, true)
    local _, sm = FILTER("CHAT_MSG_WHISPER", SECRET, "Megas Magisos")
    eq("secret whisper untouched", sm, SECRET)
    -- the drivers run without error, look on and off, every button place, every edit box place
    FreeChatDB.errors = {}
    -- a visible window with a tab and an edit box being typed in, mouse over it
    ChatFrame1:Show(); ChatFrame3:Show(); ChatFrame3.isDocked = false
    for i = 1, 3 do
        local tab = CreateFrame("Button", "ChatFrame" .. i .. "Tab"); tab:Show()
        local tx = setmetatable({ _type = "Texture" }, getmetatable(tab))
        tab._regions = { tx }
        tab.Text = tab:CreateFontString()
    end
    ChatFrame1EditBox:Show(); ChatFrame1EditBox._attr = { chatType = "GUILD" }; ChatFrame1EditBox._text = "hello"
    ChatTypeInfo = { GUILD = { r = 0.25, g = 1, b = 0.25 }, SAY = { r = 1, g = 1, b = 1 } }
    MOUSEOVER = true; SCROLLED = true
    ChatFrame1:AddMessage("x")
    ns.ApplySkin(); ns.ApplyEditBox(); ns.ApplyButtons()
    RUN_UPDATES(0.25, 3)
    for _, pos in ipairs({ "LEFT_OUT", "LEFT_IN", "RIGHT_OUT", "RIGHT_IN", "TABS", "BOTTOM", "FREE" }) do
        ns.P().buttons.pos = pos; ns.Changed(); RUN_UPDATES(0.25, 2)
    end
    for _, mode in ipairs({ "ALWAYS", "HOVER", "NEVER" }) do ns.P().buttons.mode = mode; ns.Changed(); RUN_UPDATES(0.25, 2) end
    for _, pos in ipairs({ "BELOW", "ABOVE", "TOP", "FREE", "FOLLOW" }) do
        ns.P().editbox.pos = pos; ns.Changed(); RUN_UPDATES(0.25, 2)
    end
    ns.P().editbox.free = { 100, 300, 500 }; ns.Changed(); RUN_UPDATES(0.25, 1)
    for _, bg in ipairs({ "BRAISE", "VERRE", "NONE" }) do ns.P().look.bg = bg; ns.Changed(); RUN_UPDATES(0.25, 2) end
    ns.P().look.skin = false; ns.Changed(); RUN_UPDATES(0.25, 2)
    ns.P().look.skin = true; ns.Changed(); RUN_UPDATES(0.25, 2)
    ns.EditMover(true); ns.EditMover(false)
    ns.CopyFrame(ChatFrame1); ns.SearchFrame(ChatFrame1)
    FreeChat_Binding("NEXT"); FreeChat_Binding("BOTTOM"); FreeChat_Binding("COPY")
    -- options window with the new pages
    local refs = {}
    local fk = { W = 900, PAD = 18, LX = 18, Hint = function() end, OnRefresh = function(_, fn) refs[#refs + 1] = fn end,
                 Refresh = function() for _, fn in ipairs(refs) do fn() end end,
                 Text = function() return CreateFrame("Frame"):CreateFontString() end }
    GetChatWindowMessages = function(i) if i == 1 then return "SAY", "GUILD" end return "GUILD" end
    GetChatWindowChannels = function(i) if i == 1 then return "Trade", 2 end end
    WINNAMES = { "Chat", "Combat", "Guild" }
    ns.BuildChannelsPage(fk, CreateFrame("Frame"))
    fk:Refresh()
    local added
    ns.ChatAddGroup = function(cf, grp) added = grp end
    ns.ChannelToggle({ index = 3, name = "Guild", cf = ChatFrame3 }, { "SAY", "Say", { "SAY" } })
    eq("channel toggle adds", added, "SAY")
    -- channel list (0.5)
    eq("game channel", ns.IsGameChannel("Trade - City"), true)
    eq("custom channel", ns.IsGameChannel("cainguild"), false)
    local wl = ns.ChannelWindowsOf("Trade", { { index = 1, name = "Chat" }, { index = 3, name = "Guild" } },
        function(i) return i == 1 and { Trade = true } or {} end)
    eq("channel windows", table.concat(wl, ","), "Chat")
    eq("no space in channel names", ns.JoinChannel("a b"), false)
    local joined
    JoinPermanentChannel = function(n, pw, id) joined = n .. ":" .. tostring(pw) .. ":" .. tostring(id) end
    local jr = ns.JoinChannel(" cainguild ", "pw")
    eq("join", jr, true)
    eq("join args", joined, "cainguild:pw:1")
    eq("admin actions", #ns.ChannelActions("cainguild"), 10)
    MOUSEOVER = false; RUN_UPDATES(0.25, 2)
    -- the options window builds with its new pages and refreshes
    local okOpt, errOpt = pcall(ns.Toggle)
    eq("options build", okOpt, true)
    if not okOpt then io.write("  options: " .. tostring(errOpt) .. "\n") end
    if ns.kit and ns.kit.frame then ns.kit.frame:Show(); local okR, errR = pcall(ns.kit.Refresh, ns.kit); eq("options refresh", okR, true); if not okR then io.write("  refresh: " .. tostring(errR) .. "\n") end end
    eq("no runtime error 0.4", #(FreeChatDB.errors or {}), 0)
    for _, e in ipairs(FreeChatDB.errors or {}) do io.write("  error: " .. e.where .. ": " .. e.msg .. "\n") end
    io.write(string.format("0.4: %d passed, %d failed\n", pass - pass0, fail - fail0))
end

-- 0.6: text drawn by Free Chat
do
    local pass0, fail0 = pass, fail
    local T = "|Hchannel:channel:2|h[2. Trade - City]|h |Hplayer:Cold Exe|h[Cold Exe]|h: WTS"
    eq("short channel", ns.ShortChannels(T, "SHORT"), "|Hchannel:channel:2|h[T]|h |Hplayer:Cold Exe|h[Cold Exe]|h: WTS")
    eq("number channel", ns.ShortChannels(T, "NUMBER"):sub(1, 26), "|Hchannel:channel:2|h[2]|h")
    eq("none channel", ns.ShortChannels(T, "NONE"), T)
    eq("unknown channel number", ns.ShortChannels("|Hchannel:channel:5|h[5. MyChan]|h", "SHORT"), "|Hchannel:channel:5|h[5]|h")
    eq("guild short", ns.ShortChannels("|Hchannel:GUILD|h[Guild]|h x", "SHORT"), "|Hchannel:GUILD|h[GU]|h x")
    eq("services short", ns.ShortChannels("|Hchannel:channel:3|h[3. Services - X]|h", "SHORT"), "|Hchannel:channel:3|h[SV]|h")
    eq("player link kept", ns.ShortChannels("|Hplayer:Bob|h[Bob]|h", "SHORT"), "|Hplayer:Bob|h[Bob]|h")
    eq("addon from stack", ns.AddonFromStack("[string \"@Interface/AddOns/FreeChat/Display.lua\"]\n[string \"@Interface/AddOns/Details/core.lua\"]:12"), "Details")
    eq("blizzard ignored", ns.AddonFromStack("Interface/AddOns/Blizzard_ChatFrame/x.lua"), nil)
    local set = ns.WordSet("Details, DBM ")
    eq("hidden addon", ns.AddonHidden("DBM-Core", set), true)
    eq("not hidden", ns.AddonHidden("Bagnon", set), false)
    eq("time prefix", ns.TimePrefix(nil, 3, "%H:%M", true):find("addon:FreeChat:line:3", 1, true) ~= nil, true)
    -- switch it on in the fake client
    FreeChatDB.errors = {}
    ChatFrame1.FontStringContainer = CreateFrame("Frame"); ChatFrame3.FontStringContainer = CreateFrame("Frame")
    GetCVar = function() return "%H:%M " end
    ns.P().display.on = true; ns.Changed()
    eq("timestamps saved", ns.P().display.savedTs, "%H:%M ")
    eq("game text held", ChatFrame1.FontStringContainer:GetAlpha(), 0)
    local called = 0
    for _, h in ipairs(HOOKED or {}) do
        if h[1] == ChatFrame1 and h[2] == "AddMessage" then called = called + 1; pcall(h[3], ChatFrame1, "|Hchannel:channel:2|h[2. Trade]|h hi", 1, 1, 1) end
    end
    eq("display hooked", called >= 1, true)
    ns.P().look.tabs = "SIDE"; ns.Changed(); RUN_UPDATES(0.25, 2)
    LOCKDOWN = true; RUN_UPDATES(0.25, 1)
    eq("lockdown gives the text back", ChatFrame1.FontStringContainer:GetAlpha(), 1)
    LOCKDOWN = false; RUN_UPDATES(0.25, 1)
    eq("after lockdown held again", ChatFrame1.FontStringContainer:GetAlpha(), 0)
    ns.P().display.on = false; ns.Changed()
    eq("off: text back", ChatFrame1.FontStringContainer:GetAlpha(), 1)
    eq("off: timestamps back", ns.P().display.savedTs, nil)
    eq("no runtime error 0.6", #(FreeChatDB.errors or {}), 0)
    for _, e in ipairs(FreeChatDB.errors or {}) do io.write("  error: " .. e.where .. ": " .. e.msg .. "\n") end
    io.write(string.format("0.6: %d passed, %d failed\n", pass - pass0, fail - fail0))
end
do
    local pass0, fail0 = pass, fail
    local a = ns.ParseAliases("fc = fchat copy, /rl=/reload, bad")
    eq("aliases parsed", #a, 2); eq("alias target", a[1][2], "/fchat copy"); eq("alias slash stripped", a[2][1], "rl")
    local got
    SLASH_TESTX1 = "/testx"; SlashCmdList.TESTX = function(m) got = m end
    ns.P().aliases = "tx = testx hello"; ns.Changed()
    SlashCmdList.FREECHATALIAS1("world")
    eq("alias runs", got, "hello world")
    ns.P().aliases = "c = cast Fireball"; ns.Changed(); PRINTED = {}
    SlashCmdList.FREECHATALIAS1("")
    eq("secure refused", (PRINTED[1] or ""):find("macro", 1, true) ~= nil, true)
    io.write(string.format("aliases: %d passed, %d failed\n", pass - pass0, fail - fail0))
end
-- safety modes and taint check
do
    local pass0, fail0 = pass, fail
    eq("auto outside", ns.AllowedIn("AUTO", false, "reply"), true)
    eq("auto inside", ns.AllowedIn("AUTO", true, "reply"), false)
    eq("safe", ns.AllowedIn("SAFE", false, "display"), false)
    eq("full inside", ns.AllowedIn("FULL", true, "display"), true)
    eq("not risky always", ns.AllowedIn("SAFE", true, "copy"), true)
    local t = { a = 1, b = 2, c = 3 }
    local mine, others = ns.TaintFindings(t, function(_, k)
        if k == "a" then return false, "FreeChat" elseif k == "b" then return false, "Prat-3.0" end
        return true
    end)
    eq("taint mine", table.concat(mine, ","), "a"); eq("taint others", others[1], "b (Prat-3.0)")
    -- the check itself, with a fake issecurevariable: the edit box has one field written by Free Chat
    ChatFrame1EditBox.chatType = "WHISPER"
    issecurevariable = function(tbl, key)
        if key == nil then return true end
        if tbl == ChatFrame1EditBox and key == "chatType" then return false, "FreeChat" end
        return true
    end
    PRINTED = {}
    local onBox = ns.TaintCheck()
    eq("taint check finds the box", onBox, 1)
    eq("taint check prints", (PRINTED[1] or ""):find("taint check", 1, true) ~= nil, true)
    ChatFrame1EditBox.chatType = nil
    issecurevariable = function() return true end
    PRINTED = {}
    eq("taint check clean", ns.TaintCheck(), 0)
    eq("clean message", (PRINTED[1] or ""):find("OK", 1, true) ~= nil, true)
    -- safe mode: no [Whisper] link on group posts, no /tt
    ns.P().safety = "SAFE"; ns.P().lfgLinks = true
    local _, lm = FILTER("CHAT_MSG_CHANNEL", "LFM Deadmines need tank", "Holy Bea")
    eq("safe: no whisper link", lm and lm:find("lfg:", 1, true) == nil, true)
    PRINTED = {}
    SlashCmdList.FREECHATTT("hi")
    eq("safe: /tt held back", (PRINTED[1] or ""):find("safe mode", 1, true) ~= nil, true)
    ns.P().safety = "FULL"
    local _, lm2 = FILTER("CHAT_MSG_CHANNEL", "LF2M SFK need heal", "Tank Lord", "", "", "", "", 0, 0, "", 0, 950)
    eq("full: whisper link", lm2 and lm2:find("lfg:", 1, true) ~= nil, true)
    ns.P().safety = "AUTO"
    io.write(string.format("safety: %d passed, %d failed\n", pass - pass0, fail - fail0))
end

-- /fchat mode (0.4): the command ran a local P that Core.lua does not have
do
    local ok0, bad0 = pass, fail
    SlashCmdList.FREECHAT("mode full")
    eq("mode full", ns.P().safety, "FULL")
    SlashCmdList.FREECHAT("mode auto")
    eq("mode auto", ns.P().safety, "AUTO")
    io.write(string.format("mode: %d passed, %d failed\n", pass - ok0, fail - bad0))
end
do
    ns.P().historyRecall = false
    local e = ChatFrame1EditBox
    local h = getmetatable(e)._methods.GetScript(e, "hook:OnKeyDown")
    e._text = "typed"; h(e, "UP")
    eq("arrows left to the game", e._text, "typed")
end

-- 0.8: typed repeats (drunk, duel requests, spell links), off by default
do
    local ok0, bad0 = pass, fail
    DRUNK_MESSAGE_OTHER1 = "%s is drunk."
    DUEL_REQUESTED = "%s has challenged you to a duel."
    eq("kind drunk", ns.SpamKind("CHAT_MSG_SYSTEM", "Bob is drunk."), "drunk")
    eq("kind duel", ns.SpamKind("CHAT_MSG_SYSTEM", "Bob has challenged you to a duel."), "duel")
    eq("kind spell", ns.SpamKind("CHAT_MSG_SAY", "look |Hspell:123|h[Fireball]|h"), "spell")
    eq("kind none", ns.SpamKind("CHAT_MSG_SAY", "hello there"), nil)
    eq("kind none system", ns.SpamKind("CHAT_MSG_SYSTEM", "Experience gained: 5."), nil)
    eq("typed off by default", ns.P().spamTypes.drunk, false)
    NOW = 3000
    local b1 = FILTER("CHAT_MSG_SYSTEM", "Bob is drunk.", "", "", "", "", "", 0, 0, "", 0, 601)
    local b2 = FILTER("CHAT_MSG_SYSTEM", "Bob is drunk.", "", "", "", "", "", 0, 0, "", 0, 602)
    eq("drunk off: shown twice (1)", b1, false)
    eq("drunk off: shown twice (2)", b2, false)
    ns.P().spamTypes.drunk = true
    NOW = 3100
    b1 = FILTER("CHAT_MSG_SYSTEM", "Bob is drunk.", "", "", "", "", "", 0, 0, "", 0, 603)
    eq("drunk on: first shown", b1, false)
    NOW = 3105
    b2 = FILTER("CHAT_MSG_SYSTEM", "Bob is drunk.", "", "", "", "", "", 0, 0, "", 0, 604)
    eq("drunk on: repeat blocked", b2, true)
    NOW = 3200
    b2 = FILTER("CHAT_MSG_SYSTEM", "Bob is drunk.", "", "", "", "", "", 0, 0, "", 0, 605)
    eq("drunk on: after window shown", b2, false)
    ns.P().spamTypes.drunk = false
    ns.P().spamTypes.spell = true
    NOW = 3300
    b1 = FILTER("CHAT_MSG_SAY", "WTS |Hspell:123|h[Fireball]|h", "Seller", "", "", "", "", 0, 0, "", 0, 606)
    eq("spell: first shown", b1, false)
    NOW = 3305
    b2 = FILTER("CHAT_MSG_SAY", "again |Hspell:123|h[Fireball]|h!", "Seller", "", "", "", "", 0, 0, "", 0, 607)
    eq("spell: same spell same player blocked", b2, true)
    b2 = FILTER("CHAT_MSG_SAY", "other |Hspell:456|h[Frostbolt]|h", "Seller", "", "", "", "", 0, 0, "", 0, 608)
    eq("spell: other spell shown", b2, false)
    ns.P().spamTypes.spell = false
    io.write(string.format("typed repeats: %d passed, %d failed\n", pass - ok0, fail - bad0))
end

-- 0.8: tab contents (profile overrides, built-in set by default)
do
    local ok0, bad0 = pass, fail
    eq("tab default size", #ns.TabGroups("Guild"), 3)
    ns.SetTabGroups("Guild", { "GUILD" })
    eq("tab override", #ns.TabGroups("Guild"), 1)
    eq("tab override kept in profile", ns.P().tabGroups.Guild and ns.P().tabGroups.Guild[1], "GUILD")
    eq("other tab untouched", #ns.TabGroups("Gains"), #ns.WINDOW_GROUPS.Gains)
    ns.SetTabGroups("Guild", nil)
    eq("tab reset", #ns.TabGroups("Guild"), 3)
    eq("tab reset clears profile", ns.P().tabGroups.Guild, nil)
    eq("all groups list has GUILD", (function() for _, g in ipairs(ns.AllGroups()) do if g == "GUILD" then return true end end return false end)(), true)
    io.write(string.format("tab contents: %d passed, %d failed\n", pass - ok0, fail - bad0))
end

-- 0.9.1: the short names never replace a chat window's AddMessage (it broke the game's own code after each line:
-- endless "players have joined the battle." in battlegrounds); they are applied to the visible lines on redraw
do
    local ok0, bad0 = pass, fail
    local cf = CreateFrame("Frame", "ChatFrame4")
    local original, refresh, dirty = function() end, nil, 0
    cf.AddMessage = original
    cf.AddOnDisplayRefreshedCallback = function(_, fn) refresh = fn end
    cf.MarkDisplayDirty = function() dirty = dirty + 1 end
    local a, b, c = cf:CreateFontString(), cf:CreateFontString(), cf:CreateFontString()
    cf.visibleLines = { a, b, c }
    local frames = ns.ChatFrames
    ns.ChatFrames = function() return { cf } end
    ns.InstallNativeShort()
    eq("AddMessage left alone", rawget(cf, "AddMessage"), original)
    eq("redraw callback set", type(refresh), "function")
    local first = refresh
    ns.InstallNativeShort()
    eq("callback set once", refresh, first)
    eq("redraw asked", dirty, 2)
    local T = "|Hchannel:channel:2|h[2. Trade - City]|h hi"
    local function draw() a:SetText(T); b:SetText("7 players have joined the battle."); c:SetText(SECRET); refresh(cf) end
    ns.P().nativeShort = true; ns.P().display.on = false
    draw()
    eq("short on screen", a:GetText(), "|Hchannel:channel:2|h[T]|h hi")
    eq("other line kept", b:GetText(), "7 players have joined the battle.")
    eq("secret line kept", c:GetText(), SECRET)
    ns.P().nativeShort = false
    draw()
    eq("off: full name", a:GetText(), T)
    ns.P().nativeShort = true
    ns.ChatFrames = frames
    -- 0.10.3: window 1 moved in Edit Mode keeps its place (Free UI layout)
do
    local p, c = ns.P(), ChatFrame1
    p.windowLayout, p.freeLayout = "FREEUI:Guild", { point = "BOTTOMLEFT", x = 4, y = 4, w = 544, h = 231 }
    c.SetPoint = function(s, _, _, _, x, y) s.x, s.y = x, y end
    c.SetSize = function(s, w, h) s.w, s.h = w, h end
    c.GetLeft = function(s) return s.x end; c.GetBottom = function(s) return s.y end
    c.GetWidth = function(s) return s.w end; c.GetHeight = function(s) return s.h end
    c.GetRight = function(s) return s.x and s.x + s.w end; c.GetTop = function(s) return s.y and s.y + s.h end
    c.x, c.y, c.w, c.h = 100, 100, 300, 100
    local function run() local t = TIMERS or {}; TIMERS = {}; for _, f in ipairs(t) do pcall(f) end end
    FIRE("PLAYER_ENTERING_WORLD"); run()
    local home = c.x
    eq("main on the layout", c.x < 60 and c.w > 450, true)
    CALLBACKS["EditMode.Enter"](); c.x = 700; FIRE("EDIT_MODE_LAYOUTS_UPDATED"); run(); eq("not pulled back while editing", c.x, 700)
    c.x = 0; CALLBACKS["EditMode.Exit"](); run(); eq("not saved: layout place", c.x, home)
    CALLBACKS["EditMode.Enter"](); CALLBACKS["EditMode.SavedLayouts"](); CALLBACKS["EditMode.Exit"](); run()
    eq("saved for something else: nothing kept", p.freeLayout.moved, nil)
    CALLBACKS["EditMode.Enter"](); c.x, c.w = 700, 420; CALLBACKS["EditMode.SavedLayouts"](); CALLBACKS["EditMode.Exit"]()
    c.x = 0; run(); eq("saved: kept", c.x .. " " .. c.w, "700 420")
    c.x, c.w = 0, 100; FIRE("PLAYER_ENTERING_WORLD"); run(); eq("after a reload", c.x .. " " .. c.w, "700 420")
end
io.write(string.format("native short: %d passed, %d failed\n", pass - ok0, fail - bad0))
end
