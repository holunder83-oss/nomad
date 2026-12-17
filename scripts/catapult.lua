-- Fracht-Katapult (Prototypen: prototypes/catapult.lua, Zahlen: scripts/catapult-config.lua)
--   1. Rezept "Aufladen" passend zum Planeten (Ladezeit nach Schwerkraft), wie bei der Versorgungskapsel.
--   2. Nach jedem Schuss kuehlt es ab (disabled_by_script): kein Strom, die Akkus koennen sich fuellen.
-- storage.catapults[unit] = {entity, launched = true (Schuss laeuft) / cool_until = Tick}

local config = require("scripts.catapult-config")
local surface_planet = require("scripts.surface-planet")

local catapult = {}

local is_catapult = function() return false end
function catapult.set_check(fn) is_catapult = fn end

local COOLING = "ncs-catapult.cooling"

local function ensure_recipe(entity)
  local planet = surface_planet.name(entity.surface) or config.FALLBACK_PLANET
  local wanted = config.RECIPE_PREFIX .. planet
  if not prototypes.recipe[wanted] then wanted = config.RECIPE_PREFIX .. config.FALLBACK_PLANET end
  local current = entity.get_recipe()
  if not current or current.name ~= wanted then entity.set_recipe(wanted) end
end

local function show_cooling(entity, cool_until)
  entity.disabled_by_script = true
  entity.custom_status = {diode = defines.entity_status_diode.yellow,
    label = {COOLING, math.max(1, math.ceil((cool_until - game.tick) / 60))}}
end

local function release(entity)
  entity.disabled_by_script = false
  entity.custom_status = nil
end

function catapult.add(entity)
  if not (entity and entity.valid and is_catapult(entity.name)) then return end
  storage.catapults[entity.unit_number] = storage.catapults[entity.unit_number] or {entity = entity}
  ensure_recipe(entity)
end

-- Traglast-Tausch (scripts/rocket-capacity.lua): Abkuehlen mitnehmen, sonst waere das neue Gebaeude sofort bereit
function catapult.save(entity)
  return is_catapult(entity.name) and storage.catapults[entity.unit_number] or nil
end
function catapult.after_swap(entry, new)
  if not is_catapult(new.name) then return end
  entry = entry or {}
  entry = {entity = new, launched = entry.launched, cool_until = entry.cool_until}
  storage.catapults[new.unit_number] = entry
  ensure_recipe(new)
  if entry.cool_until then show_cooling(new, entry.cool_until) end
end

function catapult.on_rocket_launch_ordered(event)
  local silo = event.rocket_silo
  if not (silo and silo.valid and is_catapult(silo.name)) then return end
  catapult.add(silo)
  storage.catapults[silo.unit_number].launched = true
end

-- Alle 5 Ticks: Sobald der Schuss durch ist und das Laden wieder beginnen wuerde, abkuehlen
function catapult.on_tick()
  for id, entry in pairs(storage.catapults) do
    local entity = entry.entity
    if not entity.valid then
      storage.catapults[id] = nil
    elseif entry.launched and entity.rocket_silo_status == defines.rocket_silo_status.building_rocket then
      entry.launched = nil
      entry.cool_until = game.tick + config.COOLDOWN
      show_cooling(entity, entry.cool_until)
    elseif entry.cool_until and game.tick >= entry.cool_until then
      entry.cool_until = nil
      release(entity)
    end
  end
end

-- Katapulte, die ohne Ereignis entstanden sind (Kopie durch andere Mods, z. B. T.H.U.D beim Abheben und Landen). Eine
-- Kopie aus der Abkuehlzeit ist abgeschaltet und bliebe es ohne Eintrag fuer immer: sie kuehlt noch einmal ab.
-- Gesucht wird nur, wenn mehr Katapulte stehen als gemerkt sind (die Suche kostete auf grossen Karten rund 15 ms).
local RESCAN = 600
local function complete(names)
  local count = 0
  for _, force in pairs(game.forces) do
    for _, name in pairs(names) do count = count + force.get_entity_count(name) end
  end
  return count <= table_size(storage.catapults)
end

local function rescan(names)
  if complete(names) then return end
  for _, surface in pairs(game.surfaces) do
    if not surface.platform then
      for _, entity in pairs(surface.find_entities_filtered{name = names}) do
        if not storage.catapults[entity.unit_number] then
          catapult.add(entity)
          local label = entity.custom_status and entity.custom_status.label
          if entity.disabled_by_script and type(label) == "table" and label[1] == COOLING then
            storage.catapults[entity.unit_number].cool_until = game.tick + config.COOLDOWN
          end
        end
      end
    end
  end
end

-- Jede Sekunde: Rezept pruefen (im Fenster verstellt), Countdown im Status
function catapult.update_all(names)
  if game.tick % RESCAN == 0 then rescan(names) end
  for _, entry in pairs(storage.catapults) do
    if entry.entity.valid then
      ensure_recipe(entry.entity)
      if entry.cool_until then show_cooling(entry.entity, entry.cool_until) end
    end
  end
end

function catapult.init()
  storage.catapults = storage.catapults or {}
end

return catapult
