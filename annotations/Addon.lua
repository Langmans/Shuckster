---@meta
-- The addon's own types, for the language server only: not in the .toc.

---@class Addon: AceAddon, AceConsole-3.0, AceEvent-3.0
---@field L table<string, string> the texts in the client's language
---@field NAME string the folder's name
---@field SLASH_ALIAS string the slash command's short name
---@field isEra boolean Classic Era rather than WoW: Forever
---@field db AddonDB
---@field Log fun(category: string, text: string, problem: string?)
---@field ItemID fun(text: string): number?
---@field DevOptions? fun(self: Addon): table only in a copy straight from the repository

---@class AddonDB: AceDBObject-3.0
---@field profile AddonProfile
---@field global AddonGlobal

---@class AddonProfile
---@field opening boolean
---@field say boolean say what is opened
---@field keepFree number free slots needed
---@field leave table<number, string> what stays shut: item ID -> name

---@class AddonGlobal
---@field dev? AddonDevData

---@class AddonDevData
---@field on boolean the dev screenshots are switched on
---@field shots table<string, string> when each kind was shot, which finds its screenshot

---@class AddonCommand
---@field args string what it takes, for the list
---@field help string what it does
---@field run fun(rest: string)
