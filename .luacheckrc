-- Lint config for VocConsumables (Forever client, Lua 5.1).
-- read_globals is the allowlist of WoW API the addon reads, carried
-- from VocUI's verified ledger set; lint fails on any other global.
std = "lua51"
max_line_length = false
self = false
unused_args = false

globals = {
  "VocConsumablesDB",
  "SLASH_VOCCONSUMABLES1", "SLASH_VOCCONSUMABLES2",
  "SlashCmdList",
  "VocConsumables_CompartmentClick",
  "VocConsumables_CompartmentEnter",
  "VocConsumables_CompartmentLeave",
}

read_globals = {
  "C_AddOns", "C_EventUtils", "C_Item", "C_Map", "C_SkillInfo",
  "C_Spell", "C_SpellBook",
  "CreateFrame", "CreateMacro", "EditMacro",
  "Enum", "GameTooltip",
  "GetMacroIndexByName", "GetNumMacros", "GetNumSkillLines",
  "GetProfessions", "GetSkillLineInfo",
  "InCombatLockdown", "IsInInstance",
  "MAX_CHARACTER_MACROS",
  "PlaySound", "SOUNDKIT", "Settings",
  "Syndicator", -- soft guest: presence-gated at every call
  "UnitFactionGroup", "UnitLevel",
}

files["tests"] = {
  globals = {
    "VocConsumablesDB", "SLASH_VOCCONSUMABLES1", "SLASH_VOCCONSUMABLES2",
    "SlashCmdList", "CreateFrame",
    "C_AddOns", "C_Item", "Syndicator",
  },
}
