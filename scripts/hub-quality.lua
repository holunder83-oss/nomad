-- Mutterschiff-Hub-Qualitaet (prototypes/hub-quality.lua): Der Hub des Mutterschiffs haelt so viel aus wie ein Hub
-- der erforschten Qualitaet. Die echte Qualitaet eines gebauten Hubs laesst sich nicht aendern, deshalb wird jeder
-- Treffer durch den Leben-Faktor der Qualitaet geteilt (gleiche Wirkung wie mehr Leben).
-- Toedliche Treffer: Das Spiel laesst den Hub erst nach dem Ereignis sterben; mit dem gemerkten Leben vor dem Treffer
-- (storage.ncs_hub_hp) wird nachgerechnet, ob er mit dem kleineren Treffer ueberlebt.

local config = require("scripts.hub-quality-config")

local hub_quality = {}

hub_quality.FILTER = {{filter = "type", type = "space-platform-hub"}}

local factor_cache = {}

-- Leben-Faktor der hoechsten erforschten Stufe (1 = keine Forschung)
local function factor_of(force, hub)
  local best
  local level = 1
  while true do
    local tech = force.technologies[config.TECH_PREFIX .. level]
    if not tech then break end
    if tech.researched then best = level end
    level = level + 1
  end
  if not best then return 1 end
  local key = hub.name .. "/" .. best
  if factor_cache[key] == nil then
    -- Qualitaet der Stufe: Kette ab "normal"
    local quality = prototypes.quality["normal"]
    for _ = 1, best do quality = quality and quality.next end
    local normal = hub.prototype.get_max_health("normal")
    factor_cache[key] = (quality and normal > 0) and hub.prototype.get_max_health(quality) / normal or 1
  end
  return factor_cache[key]
end

local function is_mothership_hub(entity)
  local ship = storage.ships and storage.ships[entity.force.index]
  return ship and ship.valid and ship.hub and ship.hub.valid and ship.hub == entity
end

-- Jede Sekunde: Leben der Mutterschiff-Hubs merken (Reparaturen, andere Mods), fuer toedliche Treffer
function hub_quality.remember()
  if not storage.ships then return end
  storage.ncs_hub_hp = {}
  for _, ship in pairs(storage.ships) do
    if ship.valid and ship.hub and ship.hub.valid then storage.ncs_hub_hp[ship.hub.unit_number] = ship.hub.health end
  end
end

function hub_quality.on_entity_damaged(event)
  local hub = event.entity
  if not (hub and hub.valid) or not is_mothership_hub(hub) then return end
  storage.ncs_hub_hp = storage.ncs_hub_hp or {}
  local id = hub.unit_number
  local factor = factor_of(hub.force, hub)
  local damage = event.final_damage_amount
  if factor <= 1 then
    storage.ncs_hub_hp[id] = event.final_health
    return
  end
  -- Leben vor dem Treffer: im Normalfall final_health + Schaden; bei toedlichem Treffer (Ueberschuss) das gemerkte
  local before = event.final_health + damage
  if event.final_health <= 0 and storage.ncs_hub_hp[id] then before = math.min(before, storage.ncs_hub_hp[id]) end
  local after = math.min(before - damage / factor, hub.max_health)
  if after > 0 then
    hub.health = after
    storage.ncs_hub_hp[id] = after
  else
    storage.ncs_hub_hp[id] = nil
  end
end

return hub_quality
