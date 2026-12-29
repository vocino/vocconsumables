-- Headless tests for VocConsumables. No game client needed.
-- Run from the repo root:  lua tests/run.lua
-- Consumables cases ported from VocUI tests/run.lua.

local mock = dofile("tests/mock.lua")
mock.install()

local pass, fail = 0, 0
local function check(name, cond)
  if cond then
    pass = pass + 1
  else
    fail = fail + 1
    print("FAIL " .. name)
  end
end

-- Consumables: descriptor registers on Action Bars, defaults present
local FILES = {
  "VocConsumables/Palette.lua",
  "VocConsumables/Chat.lua",
  "VocConsumables/Sounds.lua",
  "VocConsumables/Inventory.lua",
  "VocConsumables/Main.lua",
  "VocConsumables/Data.lua",
  "VocConsumables/Build.lua",
  "VocConsumables/Scan.lua",
}
local function loadConsumables()
  _G.VocConsumablesDB = nil
  local ns = {}
  for _, file in ipairs(FILES) do
    assert(loadfile(file))("VocConsumables", ns)
  end
  return ns
end

local function stubCtx(ns, over)
  local ctx = {
    counts = {},
    known = {},
    minLevel = {},
    playerLevel = 80,
    firstAid = 300,
    battleground = nil,
    mapID = nil,
    faction = nil,
    rapidRegenKnown = false,
    spellName = function(id)
      return "Spell" .. tostring(id)
    end,
    spellIcon = function(id)
      return 135805
    end,
    itemName = function(id)
      return "Item" .. tostring(id)
    end,
    itemIcon = function(id)
      return 134330
    end,
  }
  if over ~= nil then
    for k, v in pairs(over) do
      ctx[k] = v
    end
  end
  return ctx
end

do
  local ns = loadConsumables()
  check("six macros named", #ns.consumables.MACROS == 6 and ns.consumables.MACROS[1] == "AutoPotion")
  check("defaults on", ns.consumables.defaults.enabled == true)
  check("opts fills defaults", ns.consumables.opts().enabled == true)
  check("slash registered", _G.SLASH_VOCCONSUMABLES1 == "/vc" and _G.SLASH_VOCCONSUMABLES2 == "/vocconsumables")
end

do
  local ns = loadConsumables()
  local defaults = ns.consumables.defaults
  check(
    "consumables keeps one toggle",
    defaults.enabled == true and defaults.includeBuffFood == nil and defaults.soulburn == nil
  )
end

do
  local ns = loadConsumables()
  local Data = ns.consumables.Data
  check("pots lead with major", Data.pots[1].id == 13446)
  check("healthstones strongest first", Data.healthstones[1] == 19013)
  local ranks = 0
  for _, entry in ipairs(Data.spells) do
    if entry.id == 19236 and entry.ranks ~= nil then
      ranks = #entry.ranks
    end
  end
  check("desperate prayer ranks travel", ranks == 7)
end

do
  local ns = loadConsumables()
  local Build = ns.consumables.Build
  local ctx = stubCtx(ns, { counts = { [13446] = 3 }, known = {} })
  check("usable means in bags", Build.usable({ id = 13446 }, ctx) == true)
  check("missing means unusable", Build.usable({ id = 99999 }, ctx) == false)
  check("nil entry never usable", Build.usable(nil, ctx) == false)
  local low =
    stubCtx(ns, { counts = { [13446] = 3 }, minLevel = { [13446] = 80 }, playerLevel = 74, levelKnown = true })
  check("low level blocks", Build.usable({ id = 13446 }, low) == false)
  local okLevel =
    stubCtx(ns, { counts = { [13446] = 3 }, minLevel = { [13446] = 80 }, playerLevel = 80, levelKnown = true })
  check("level met passes", Build.usable({ id = 13446 }, okLevel) == true)
  local unknown = stubCtx(ns, { counts = { [13446] = 3 }, minLevel = {}, playerLevel = 80, levelKnown = true })
  check("unknown level waits for info", Build.usable({ id = 13446 }, unknown) == false)
  local noInfo = stubCtx(ns, { counts = { [13446] = 3 }, minLevel = {}, playerLevel = 80, levelKnown = false })
  check("no info api stays usable", Build.usable({ id = 13446 }, noInfo) == true)
  local weak = stubCtx(ns, { counts = { [19307] = 1 }, firstAid = 225 })
  check("bandage rank gates", Build.usable({ id = 19307, tags = { aid = 300 } }, weak) == false)
  local strong = stubCtx(ns, { counts = { [19307] = 1 }, firstAid = 300 })
  check("bandage rank met passes", Build.usable({ id = 19307, tags = { aid = 300 } }, strong) == true)
  local group = { { id = 268883 }, { id = 929 } }
  local plain = stubCtx(ns, { counts = { [268883] = 0, [929] = 2 } })
  local picked = Build.firstUsable(group, plain)
  check("groups fall through to usable", picked ~= nil and picked.id == 929)
  local full = stubCtx(ns, { counts = { [268883] = 1, [929] = 2 } })
  check("groups prefer the fleeting tier", (Build.firstUsable(group, full) or {}).id == 268883)
end

do
  local ns = loadConsumables()
  local Build = ns.consumables.Build
  local both = stubCtx(ns, { counts = { [238638] = 1, [1113] = 1 } })
  local found = Build.food(both)
  check("well fed wins over conjured", found ~= nil and found.id == 238638)
  local conjured = stubCtx(ns, { counts = { [1113] = 2 } })
  check("conjured is the fallback", (Build.food(conjured) or {}).id == 1113)
  local none = stubCtx(ns, { counts = {} })
  check("no food stays empty", Build.food(none) == nil)
  local buffDrink = stubCtx(ns, { counts = { [249870] = 1 } })
  check("buff drinks never count", Build.drink(buffDrink) == nil)
end

do
  local ns = loadConsumables()
  local Data = ns.consumables.Data
  check("scrolls lead with stamina", Data.scrolls[1][1].id == 10307)
  local Build = ns.consumables.Build
  local mixed = stubCtx(ns, { counts = { [1180] = 1, [954] = 1 } })
  check("stamina outranks strength", (Build.scrolls(mixed) or {}).id == 1180)
  local ranks = stubCtx(ns, { counts = { [4422] = 1, [1180] = 1 } })
  check("strongest rank wins the family", (Build.scrolls(ranks) or {}).id == 4422)
  local low = stubCtx(ns, {
    counts = { [10307] = 1 },
    minLevel = { [10307] = 50 },
    playerLevel = 40,
    levelKnown = true,
  })
  check("scroll level gates", Build.scrolls(low) == nil)
  local none = stubCtx(ns, { counts = {} })
  check("no scroll stays empty", Build.scrolls(none) == nil)
  local text = Build.macroText("scroll", mixed)
  check("scroll macro uses at player", text == "#showtooltip\n/use [@player] item:1180")
  check("empty scroll stays bare", Build.macroText("scroll", none) == "#showtooltip\n")
  check("scroll stays quiet with nothing", #Build.describe("scroll", none) == 0)
end

do
  local ns = loadConsumables()
  local Build = ns.consumables.Build
  local ctx = stubCtx(ns, {
    counts = { [13446] = 2 },
    known = { [19236] = true },
    spellName = function(id)
      if id == 19236 then
        return "Desperate Prayer"
      end
    end,
  })
  local text = Build.macroText("potion", ctx)
  local expected = "#showtooltip\n/castsequence [@player] reset=combat Desperate Prayer, item:13446"
  check("potion macro threads spell then potion", text == expected)
end

do
  local ns = loadConsumables()
  local Build = ns.consumables.Build
  local ctx = stubCtx(ns, {
    counts = { [19013] = 2, [13446] = 5 },
    minLevel = {},
    known = {},
    spellName = function(id)
      return nil
    end,
  })
  local text = Build.macroText("potion", ctx)
  check("stones lead the potion order", text:find("item:19013, item:13446", 1, true) ~= nil)
end

do
  local ns = loadConsumables()
  local Build = ns.consumables.Build
  local ctx = stubCtx(ns, {
    counts = { [17348] = 1, [13446] = 3 },
    known = {},
    battleground = nil,
    spellName = function(id)
      return nil
    end,
  })
  local seq = Build.potionOrder(ctx)
  local ids = {}
  for _, e in ipairs(seq) do
    if e.kind == "item" then
      ids[#ids + 1] = e.id
    end
  end
  check("potion order skips idle draughts outside battlegrounds", #ids >= 1 and ids[1] == 13446)
end

do
  local ns = loadConsumables()
  local Build = ns.consumables.Build
  local ctx = stubCtx(ns, {
    counts = { [19236] = 0, [13446] = 1 },
    known = { [19236] = true },
    spellName = function(id)
      if id == 19236 then
        return "Desperate Prayer"
      end
    end,
  })
  local text = Build.macroText("potion", ctx)
  check(
    "reset is always plain combat",
    text:find("reset=combat ", 1, true) ~= nil and text:find("reset=combat/", 1, true) == nil
  )
end

do
  local ns = loadConsumables()
  local Build = ns.consumables.Build
  local ctx = stubCtx(ns, {
    counts = { [271884] = 2, [5512] = 1 },
    known = {},
    spellName = function(id)
      return "S" .. tostring(id)
    end,
    itemName = function(id)
      return "Item" .. tostring(id)
    end,
    itemIcon = function(id)
      return 99
    end,
  })
  local lines = Build.describe("potion", ctx)
  check("show lists the potion order", #lines > 0 and lines[1].icon == 99)
  local empty = stubCtx(ns, { counts = {} })
  check("show stays quiet with nothing", #Build.describe("mana", empty) == 0)
end

do
  local ns = loadConsumables()
  ns.db = {}
  local Scan = ns.consumables.Scan
  local edited = {}
  _G.GetMacroIndexByName = function(name)
    if name == "AutoManaPotion" then
      return 3
    end
    return 0
  end
  _G.GetNumMacros = function()
    return 1, 0
  end
  local perChar = {}
  _G.CreateMacro = function(name, icon, body, perCharacter)
    edited[name] = body
    perChar[name] = perCharacter
    return 5
  end
  _G.EditMacro = function(index, name, icon, body)
    edited[name] = body
  end
  _G.InCombatLockdown = function()
    return false
  end
  _G.GetBuildInfo = function()
    return "Forever", "1.60.1", "16001", 16001
  end
  local bags = { [2287] = 5 }
  _G.C_Item = {
    GetItemCount = function(id)
      return bags[id] or 0
    end,
    GetItemInfo = function(id)
      return "Item", "link", 2, 25, 1
    end,
    GetItemNameByID = function(id)
      return "Item" .. tostring(id)
    end,
    GetItemIconByID = function(id)
      return 134330
    end,
  }
  _G.C_Spell = {
    GetSpellName = function(id)
      return nil
    end,
  }
  _G.UnitClass = function()
    return "Hunter", "HUNTER"
  end
  _G.UnitLevel = function()
    return 80
  end
  _G.C_Map = nil
  _G.C_AddOns = nil
  Scan.init()
  check("init builds the scanner", Scan.frame ~= nil)
  check("refresh writes new macros", Scan.refresh() == true and type(edited["AutoPotion"]) == "string")
  check(
    "new macros are character-specific",
    perChar["AutoPotion"] == true and perChar["AutoFood"] == true and perChar["AutoScroll"] == true
  )
  check("scroll macro joins the refresh", edited["AutoScroll"] == "#showtooltip\n")
  local firstWrite = edited["AutoFood"]
  Scan.refresh()
  check("unchanged macros are not rewritten", edited["AutoFood"] == firstWrite)
  check("empty macros stay bare", edited["AutoPotion"]:find("#showtooltip\n", 1, true) == 1)
  _G.GetMacroIndexByName, _G.GetNumMacros, _G.CreateMacro, _G.EditMacro = nil, nil, nil, nil
  _G.InCombatLockdown, _G.GetBuildInfo, _G.C_Item, _G.C_Spell = nil, nil, nil, nil
  _G.UnitClass, _G.UnitLevel, _G.C_Map, _G.C_AddOns = nil, nil, nil, nil
end

do
  local ns = loadConsumables()
  ns.db = {}
  local Scan = ns.consumables.Scan
  local said = {}
  ns.say = function(text)
    said[#said + 1] = text
  end
  _G.GetMacroIndexByName = function(name)
    return 0
  end
  _G.MAX_CHARACTER_MACROS = 18
  _G.GetNumMacros = function()
    return 0, 18
  end
  _G.InCombatLockdown = function()
    return false
  end
  _G.GetBuildInfo = function()
    return "Forever", "1.60.1", "16001", 16001
  end
  _G.C_Item = {
    GetItemCount = function(id)
      return 0
    end,
    GetItemInfo = function(id)
      return nil
    end,
  }
  _G.C_Spell = {}
  _G.UnitClass = function()
    return "Hunter", "HUNTER"
  end
  _G.UnitLevel = function()
    return 80
  end
  _G.C_Map = nil
  _G.C_AddOns = nil
  Scan.init()
  Scan.refresh()
  check("full slots warn once per macro", #said >= 1)
  local saidAgain = #said
  Scan.refresh()
  check("full slots warn only once", #said == saidAgain)
  _G.GetMacroIndexByName, _G.GetNumMacros, _G.MAX_CHARACTER_MACROS = nil, nil, nil
  _G.InCombatLockdown, _G.GetBuildInfo, _G.C_Item, _G.C_Spell = nil, nil, nil, nil
  _G.UnitClass, _G.UnitLevel, _G.C_Map, _G.C_AddOns = nil, nil, nil, nil
end

do
  local ns = loadConsumables()
  ns.db = {}
  local Scan = ns.consumables.Scan
  _G.GetMacroIndexByName = function(name)
    return 0
  end
  _G.GetNumMacros = function()
    return 0, 0
  end
  _G.CreateMacro = function(name, icon, body)
    return 1
  end
  _G.InCombatLockdown = function()
    return true
  end
  _G.GetBuildInfo = function()
    return "Forever", "1.60.1", "16001", 16001
  end
  _G.C_Item = {
    GetItemCount = function(id)
      return 5
    end,
    GetItemInfo = function(id)
      return nil
    end,
  }
  _G.C_Spell = {}
  _G.UnitClass = function()
    return "Hunter", "HUNTER"
  end
  _G.UnitLevel = function()
    return 80
  end
  _G.C_Map = nil
  _G.C_AddOns = nil
  check("combat defers the rebuild", Scan.refresh() == false)
  _G.GetMacroIndexByName, _G.GetNumMacros, _G.CreateMacro = nil, nil, nil
  _G.InCombatLockdown, _G.GetBuildInfo, _G.C_Item, _G.C_Spell = nil, nil, nil, nil
  _G.UnitClass, _G.UnitLevel, _G.C_Map, _G.C_AddOns = nil, nil, nil, nil
end

do
  local ns = loadConsumables()
  ns.db = {}
  local Scan = ns.consumables.Scan
  local updated = {}
  _G.GetMacroIndexByName = function(name)
    return 7
  end
  _G.GetNumMacros = function()
    return 1, 0
  end
  _G.CreateMacro = function(name, icon, body)
    return 8
  end
  _G.EditMacro = function(index, name, icon, body)
    updated[name] = body
  end
  _G.InCombatLockdown = function()
    return false
  end
  _G.GetBuildInfo = function()
    return "Forever", "1.60.1", "16001", 16001
  end
  _G.C_Item = {
    GetItemCount = function(id)
      return 2
    end,
    GetItemInfo = function(id)
      return "n", "l", 1, 5, 1
    end,
  }
  _G.C_Spell = {}
  _G.UnitClass = function()
    return "Hunter", "HUNTER"
  end
  _G.UnitLevel = function()
    return 80
  end
  _G.C_Map = nil
  _G.C_AddOns = {
    IsAddOnLoaded = function(name)
      return name == "MegaMacro"
    end,
  }
  _G.MegaMacro = {
    Macros = { { DisplayName = "AutoPotion" } },
    UpdateMacro = function(macro, text)
      updated.mega = text
    end,
  }
  Scan.init()
  Scan.refresh()
  check("megamacro receives the text", updated.mega ~= nil)
  _G.GetMacroIndexByName, _G.GetNumMacros, _G.CreateMacro, _G.EditMacro = nil, nil, nil, nil
  _G.InCombatLockdown, _G.GetBuildInfo, _G.C_Item, _G.C_Spell = nil, nil, nil, nil
  _G.UnitClass, _G.UnitLevel, _G.C_Map, _G.C_AddOns, _G.MegaMacro = nil, nil, nil, nil, nil
end

do
  local ns = loadConsumables()
  ns.db = {}
  local Scan = ns.consumables.Scan
  Scan.init()
  check("init creates the frame", Scan.frame ~= nil)
  Scan.setEnabled(false)
  local empty = true
  for _ in pairs(Scan.frame.events) do
    empty = false
  end
  check("disabling clears events", empty == true)
  ns.db.modules = { consumables = { enabled = true } }
  Scan.setEnabled(true)
  check("enabling registers bag changes", Scan.frame.events["BAG_UPDATE_DELAYED"] == true)
end

do
  local ns = loadConsumables()
  local Build = ns.consumables.Build
  local base = stubCtx(ns, {
    counts = { [19013] = 2, [13446] = 5 },
    known = {},
    spellName = function(id)
      return nil
    end,
  })
  local text = Build.macroText("potion", base)
  check("healthstones lead with plain reset", text:find("reset=combat item:19013", 1, true) ~= nil)
  local bg = stubCtx(ns, { counts = { [17348] = 1, [13446] = 1 }, battleground = "pvp" })
  check(
    "battleground draughts lead in pvp",
    Build.macroText("potion", bg):find("item:17348, item:13446", 1, true) ~= nil
  )
end

do
  local ns = loadConsumables()
  local Build = ns.consumables.Build
  local ctx = stubCtx(ns, { counts = { [13444] = 3, [2287] = 1 } })
  check("mana picks one item", Build.macroText("mana", ctx) == "#showtooltip\n/use item:13444")
  local none = stubCtx(ns, { counts = {} })
  check("empty mana stays a bare showtooltip", Build.macroText("mana", none) == "#showtooltip\n")
  local food = stubCtx(ns, { counts = { [1113] = 2 } })
  check("food uses at-player", Build.macroText("food", food) == "#showtooltip\n/use [@player] item:1113")
  local drink = stubCtx(ns, { counts = { [8079] = 1 } })
  check("drink uses at-player", Build.macroText("drink", drink) == "#showtooltip\n/use [@player] item:8079")
  local band = stubCtx(ns, { counts = { [14529] = 4 }, firstAid = 300, rapidRegenKnown = true })
  band.spellName = function(id)
    return "Spell" .. tostring(id)
  end
  local withSpell = Build.macroText("bandage", band)
  check(
    "bandage spell plus item casts in order",
    withSpell:find("/castsequence %[@player%] reset=combat/180", 1) ~= nil
      and withSpell:find("item:14529", 1, true) ~= nil
  )
  local noSpell = stubCtx(ns, { counts = { [14529] = 4 }, firstAid = 300, rapidRegenKnown = false })
  check(
    "bandage alone uses at-player",
    Build.macroText("bandage", noSpell) == "#showtooltip\n/use [@player] item:14529"
  )
  local bare = stubCtx(ns, { counts = {} })
  check("empty bandage stays bare", Build.macroText("bandage", bare) == "#showtooltip\n")
end

do -- The toggle is the whole interface: flipping stays headless-safe
  local ns = loadConsumables()
  check("toggle off applies headless", pcall(ns.consumables.setEnabled, false, false) == true)
  check("toggle state sticks", ns.consumables.opts().enabled == false)
  check("toggle on applies headless", pcall(ns.consumables.setEnabled, true, false) == true)
end

do -- describe stays quiet on empty bags, names the pick with its count
  local ns = loadConsumables()
  local Build = ns.consumables.Build
  local empty = stubCtx(ns, { counts = {} })
  check("describe stays quiet with nothing", #Build.describe("mana", empty) == 0)
  local full = stubCtx(ns, {
    counts = { [13444] = 3 },
    itemName = function(id)
      return "Item" .. tostring(id)
    end,
    itemIcon = function(id)
      return 134330
    end,
  })
  local lines = Build.describe("mana", full)
  check(
    "describe lists the mana pick with its count",
    #lines == 1 and lines[1].text == "Item13444" and lines[1].count == 3
  )
end

-- Consumables Scan.counts: settled cache first, Blizzard fallback
do
  local ns = loadConsumables()
  _G.Syndicator = {
    API = {
      IsReady = function()
        return true
      end,
      IsBagEventPending = function()
        return false
      end,
      GetCurrentCharacter = function()
        return "Me-Realm"
      end,
      GetByCharacterFullName = function()
        return {
          bags = {
            [1] = {
              { itemLink = "|cffffffff|Hitem:13446::::::::70:::::|h[Major Healing Potion]|h|r" },
              { itemLink = "|cffffffff|Hitem:13446::::::::70:::::|h[Major Healing Potion]|h|r" },
            },
          },
        }
      end,
    },
  }
  _G.C_AddOns = {
    IsAddOnLoaded = function()
      return true
    end,
  }
  local queried = {}
  _G.C_Item = {
    GetItemCount = function(id)
      queried[#queried + 1] = id
      return 0
    end,
  }
  local out = ns.consumables.Scan.counts({ 13446, 99999 })
  check("cache answers without per-item queries", out[13446] == 2 and out[99999] == nil and #queried == 0)
  _G.Syndicator, _G.C_AddOns, _G.C_Item = nil, nil, nil
end

-- Consumables Scan.counts: Blizzard answers without the guest
do
  local ns = loadConsumables()
  _G.C_Item = {
    GetItemCount = function(id)
      return id == 7 and 3 or 0
    end,
  }
  local out = ns.consumables.Scan.counts({ 7, 8 })
  check("blizzard counts answer without the guest", out[7] == 3 and out[8] == nil)
  _G.C_Item = nil
end


print(string.format("%d passed, %d failed", pass, fail))
os.exit(fail == 0 and 0 or 1)
