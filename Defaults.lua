-- Free Chat - settings shipped with the addon (Decard's choices). Used only for a new profile.
-- Everything here is a plain value: Core.lua fills in any key a profile is missing.

local ADDON, ns = ...

ns.DEFAULTS = {
    -- links
    urls = true,               -- web addresses, discord.gg, IP:port become clickable (opens a copy box)
    hoverTips = true,          -- hovering an item / spell / quest link shows its tooltip
    nameClicks = true,         -- Alt-click a name = invite, Ctrl-click = copy the full name

    -- cleaning
    dropEmptySystem = true,    -- Forever sends empty system lines: drop them
    spamThrottle = true,       -- same text from the same player within spamWindow seconds is shown once
    spamWindow = 30,

    -- gains (short lines in the Gains tab)
    gains = { loot = true, lootOthers = true, money = true, currency = true, xp = true, rep = true, skill = true, quest = true },
    ledger = true,             -- session bar on top of the window that shows loot
    ledgerWindow = "AUTO",     -- AUTO (the Gains window, else the one that shows loot) | a chat window's name

    -- mentions
    mentions = true,
    mentionWords = "",         -- extra words, comma separated (your name and character names are always included)
    mentionSound = true,
    mentionToast = true,

    -- rolls
    rolls = true,
    rollsAutoShow = true,      -- open the roll table on the first roll in a group

    -- typing box
    history = true,            -- Up / Down recall what you sent, kept between sessions
    historySize = 200,

    -- reply bar
    replyBar = true,
    replyChips = 3,

    -- names and whispers
    classColorsInText = true,  -- names of known players in class colour inside messages
    nameHover = true,          -- hovering a name shows class, level, guild rank, note, main and their last lines
    inbox = true,              -- sum up the whispers received while fighting or away
    lfgLinks = true,           -- [Whisper] after group-search messages in public channels

    -- windows
    windowLayout = "ASK",      -- ASK (the first time) | ALL (one window, tabs) | SPLIT (one window per kind)
    font = "ARIALN",
}
