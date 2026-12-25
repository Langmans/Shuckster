local addonName = ...

-- English, the default: a missing translation falls back to these.
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)

L.GENERAL = "General"
L.GENERAL_DESC = "Opens the clams, boxes and bags of loot in your bags."
L.OPENING_ON = "Open what is in the bags"
L.OPENING_ON_DESC =
    "One item a second. Not in combat, in stealth, while you cast, or at a merchant, the bank, the mailbox or a trade."
L.SAY = "Say in the chat what is opened"
L.KEEP_FREE = "Free slots needed"
L.KEEP_FREE_DESC = "With fewer slots free nothing is opened, so that there is always room for loot."
L.LEAVE = "Leave alone"
L.LEAVE_DESC = "Drag an item here, or type its ID, and it stays shut."
L.LEFT = "Stays shut"
L.LEFT_DESC = "Uncheck an item to have it opened again."
L.OPENING = "Opening %s"
L.WONT_OPEN = "%s won't open, so it is left alone. /%s open tries again."
L.NO_ITEM = "That is no item: use a link or an ID."
L.LEAVES = "%s stays shut from now on."
L.OPENS = "%s is opened again."
L.HELP_OPEN = "opens everything now, also when switched off"
L.HELP_LEAVE = "leaves an item alone, or no more"
L.HELP_LEAVE_ARGS = "<link or ID>"
L.HELP_OPTIONS = "opens or closes the options"
