local _, ns = ...
local inventory = {}
ns.inventory = inventory

-- Guest bag data from Syndicator (Baganator's data backend): it
-- already scans and caches every bag item, so when it is present
-- and settled the scanner reads its cache instead of re-querying
-- per item. A guest, never a dependency: every read is
-- presence-gated and pcall-guarded, and a missing, loading, or
-- broken Syndicator answers nil so the caller uses Blizzard's own
-- APIs. Carried from VocUI core, trimmed to the bag counts the
-- consumables scanner reads.

local function api()
  if type(Syndicator) ~= "table" then
    return nil
  end
  if type(Syndicator.API) ~= "table" then
    return nil
  end
  return Syndicator.API
end

function inventory.Available()
  local a = api()
  if not a or type(a.IsReady) ~= "function" then
    return false
  end
  local ok, ready = pcall(a.IsReady)
  return ok and ready == true
end

function inventory.Pending()
  local a = api()
  if not a or type(a.IsBagEventPending) ~= "function" then
    return false
  end
  local ok, pending = pcall(a.IsBagEventPending)
  return ok and pending == true
end

-- Item links in this character's bags (backpack plus the four bag
-- slots), or nil when Syndicator cannot answer.
function inventory.BagLinks()
  local a = api()
  if not a then
    return nil
  end
  if not inventory.Available() or inventory.Pending() then
    return nil
  end
  if type(a.GetCurrentCharacter) ~= "function" then
    return nil
  end
  if type(a.GetByCharacterFullName) ~= "function" then
    return nil
  end
  local okName, character = pcall(a.GetCurrentCharacter)
  if not okName or type(character) ~= "string" then
    return nil
  end
  local okData, data = pcall(a.GetByCharacterFullName, character)
  if not okData or type(data) ~= "table" or type(data.bags) ~= "table" then
    return nil
  end
  local links = {}
  for index = 1, 5 do
    local bag = data.bags[index]
    if type(bag) == "table" then
      for _, slot in ipairs(bag) do
        if type(slot) == "table" and type(slot.itemLink) == "string" then
          links[#links + 1] = slot.itemLink
        end
      end
    end
  end
  return links
end

-- {[itemID] = bags count} parsed from the cache, or nil when the
-- cache cannot answer.
function inventory.Counts()
  local links = inventory.BagLinks()
  if links == nil then
    return nil
  end
  local counts = {}
  for _, link in ipairs(links) do
    local id = tonumber(string.match(link, "item:(%d+)"))
    if id ~= nil then
      counts[id] = (counts[id] or 0) + 1
    end
  end
  return counts
end
