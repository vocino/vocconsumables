local _, ns = ...
local consumables = {}
ns.consumables = consumables

-- VocConsumables: character-specific macros that always use the
-- best available item or spell in the player's bags. The player
-- presses the key; the addon keeps the macro text. Six macros:
-- AutoPotion, AutoManaPotion, AutoFood, AutoDrink, AutoBandage,
-- AutoScroll. Extracted from the VocUI Consumables module; the
-- toggle is the whole interface, everything else is baked in:
-- Well Fed first for food, every known heal in the potion order,
-- rejuvenation counted, Stamina first for scrolls.

consumables.MACROS = { "AutoPotion", "AutoManaPotion", "AutoFood", "AutoDrink", "AutoBandage", "AutoScroll" }

consumables.defaults = {
  enabled = true,
}

-- The live state table: VocConsumablesDB and nowhere else.
-- Missing keys fill from defaults; a wrong-typed key resets.
function consumables.opts()
  if type(VocConsumablesDB) ~= "table" then
    VocConsumablesDB = {}
  end
  for key, value in pairs(consumables.defaults) do
    if type(VocConsumablesDB[key]) ~= type(value) then
      VocConsumablesDB[key] = value
    end
  end
  return VocConsumablesDB
end

local function setEnabled(on, announce)
  consumables.opts().enabled = on
  ns.play(on and "on" or "off")
  consumables.Scan.setEnabled(on)
  if announce then
    ns.say(on and "auto consumables on" or "auto consumables off")
  end
end
consumables.setEnabled = setEnabled

ns.HELP = {
  "/vc           toggle auto consumables",
  "/vc on        turn it on",
  "/vc off       turn it off",
  "/vc config    open Settings > AddOns > VocConsumables",
  "/vc help      this list (/vocconsumables works too)",
}

local category = nil

local function openSettings()
  if category and type(Settings) == "table" and type(Settings.OpenToCategory) == "function" then
    Settings.OpenToCategory(category:GetID())
  end
end

local function buildSettings()
  if category ~= nil then
    return
  end
  if type(Settings) ~= "table" or type(Settings.RegisterVerticalLayoutCategory) ~= "function" then
    return
  end
  category = Settings.RegisterVerticalLayoutCategory("VocConsumables")
  Settings.RegisterAddOnCategory(category)
  local setting = Settings.RegisterAddOnSetting(
    category,
    "VocConsumables_enabled",
    "enabled",
    consumables.opts(),
    "boolean",
    "Auto Consumables",
    consumables.defaults.enabled
  )
  if setting and type(setting.SetValueChangedCallback) == "function" then
    setting:SetValueChangedCallback(function()
      local on = consumables.opts().enabled
      ns.play(on and "on" or "off")
      consumables.Scan.setEnabled(on)
    end)
  end
  if type(Settings.CreateCheckbox) == "function" then
    Settings.CreateCheckbox(
      category,
      setting,
      "Best-item macros for potions, mana, food, drink, bandages, and scrolls"
    )
  end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" and arg1 == "VocConsumables" then
    consumables.opts()
    buildSettings()
    consumables.Scan.init()
  elseif event == "PLAYER_LOGIN" then
    buildSettings()
  end
end)

SLASH_VOCCONSUMABLES1 = "/vc"
SLASH_VOCCONSUMABLES2 = "/vocconsumables"
SlashCmdList["VOCCONSUMABLES"] = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "" then
    setEnabled(not consumables.opts().enabled, true)
  elseif msg == "on" then
    setEnabled(true, true)
  elseif msg == "off" then
    setEnabled(false, true)
  elseif msg == "config" then
    openSettings()
  else
    for _, line in ipairs(ns.HELP) do
      print(line)
    end
  end
end

function VocConsumables_CompartmentClick()
  openSettings()
end

function VocConsumables_CompartmentEnter(_, button)
  if type(GameTooltip) ~= "table" then
    return
  end
  GameTooltip:SetOwner(button, "ANCHOR_LEFT")
  GameTooltip:SetText("|cffffd100VocConsumables|r")
  GameTooltip:AddLine("Best-item macros for potions, mana, food, drink, bandages, and scrolls", 1, 1, 1)
  GameTooltip:AddLine("/vc toggles, /vc help lists the rest", 0.5, 0.5, 0.5)
  GameTooltip:Show()
end

function VocConsumables_CompartmentLeave()
  if type(GameTooltip) == "table" then
    GameTooltip:Hide()
  end
end
