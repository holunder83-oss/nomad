-- Fracht-Katapult (2026-12-14, Idee eines Spielers, Wunsch des Users): schiesst Fracht nur mit Strom zum Schiff.
-- Quirk "Einschaltstrom": Zum Aufladen zieht es kurz 100 MW, danach nichts mehr bis zum naechsten Schuss. Ohne
-- Akkubank bricht das Stromnetz ein. Die Ladezeit haengt an der Schwerkraft des Planeten (Vulcanus 4x Nauvis).
-- Technisch ein Raketensilo wie die Kapsel: Ein Rezept ohne Zutaten pro Planet, das Silo zieht nur beim Herstellen
-- Strom. rocket_parts_storage_cap = 0, sonst laedt es schon die naechste Ladung, waehrend die erste noch bereitsteht.
-- Rezeptwahl und Abkuehlen: scripts/catapult.lua. Laeuft nach supply-capsule.lua und vor rocket-capacity.lua.

local config = require("scripts.catapult-config")
local capsule_graphics = require("prototypes.supply-capsule") -- Helfer zum Skalieren

local NAME = config.NAME
local SCALE = 6 / 4 -- Kapsel 4x4 -> Katapult 6x6
local TINT = {r = 0.62, g = 0.78, b = 1}

local icons =
{
  {icon = "__base__/graphics/icons/rocket-silo.png", tint = {r = 0.55, g = 0.7, b = 1}},
  {icon = "__base__/graphics/icons/accumulator.png", scale = 0.25, shift = {8, 8}}
}

---------------------------------------------------------------------------
-- "Rakete": nur die Frachtkapsel fliegt, ohne Rakete, Flamme und Rauch.

local rocket = table.deepcopy(data.raw["rocket-silo-rocket"]["ncs-supply-capsule-rocket"])
rocket.name = NAME .. "-rocket"
capsule_graphics.scale_rocket(rocket, SCALE)
rocket.flying_speed = rocket.flying_speed * 3
rocket.flying_acceleration = rocket.flying_acceleration * 3
-- Die angehaengte Frachtkapsel zeichnet das Spiel nicht (im Original ist sie Teil des Raketenbilds), deshalb als
-- "Raketenbild" das Bild der Frachtkapsel. Mit leerem Bild flog unsichtbar gar nichts (Screenshot-Test).
rocket.rocket_sprite = util.sprite_load("__base__/graphics/entity/cargo-pod/pod-static-detached",
  {scale = 0.75, shift = {0, 0.75}})
rocket.rocket_shadow_sprite = nil
rocket.rocket_glare_overlay_sprite = nil
rocket.rocket_flame_animation = nil
rocket.rocket_flame_left_animation = nil
rocket.rocket_flame_right_animation = nil
for _, key in pairs({"top1", "top2", "top3", "bottom1", "bottom2"}) do
  rocket["rocket_smoke_" .. key .. "_animation"] = nil
end

---------------------------------------------------------------------------
-- Gebaeude

local catapult = table.deepcopy(data.raw["rocket-silo"]["ncs-supply-capsule"])
catapult.name = NAME
catapult.rocket_entity = rocket.name
capsule_graphics.scale_silo(catapult, SCALE)
catapult.collision_box = {{-2.8, -2.8}, {2.8, 2.8}}
catapult.selection_box = {{-3, -3}, {3, 3}}
catapult.circuit_connector = capsule_graphics.silo_connector(6 / 9)

local function tint(t)
  if type(t) ~= "table" then return end
  if t.filename or t.filenames or t.stripes then t.tint = TINT end
  for _, value in pairs(t) do tint(value) end
end
for _, key in pairs({"base_day_sprite", "base_front_sprite", "door_back_sprite", "door_front_sprite",
  "arm_01_back_animation", "arm_02_right_animation", "arm_03_front_animation"}) do
  tint(catapult[key])
end

catapult.icons = icons
catapult.minable = {mining_time = 1, result = NAME}
catapult.fast_replaceable_group = NAME
catapult.crafting_categories = {NAME}
catapult.fluid_boxes = nil
catapult.fluid_boxes_off_when_no_fluid_recipe = nil
catapult.rocket_parts_required = config.PARTS
catapult.rocket_parts_storage_cap = 0
catapult.lift_weight = config.LIFT
catapult.max_health = 3000
catapult.energy_usage = config.POWER
catapult.energy_source.drain = "0kW" -- Standard waere 1/30 der Leistung, also 3,3 MW im Leerlauf
catapult.active_energy_usage = "1MW"

---------------------------------------------------------------------------
-- Aufladen: ein Rezept pro Planet (auch Mod-Planeten, die vor Nomad laden), Dauer nach Schwerkraft

local gravity_property = data.raw["surface-property"] and data.raw["surface-property"]["gravity"]
local NORMAL_GRAVITY = gravity_property and gravity_property.default_value or 10

local charges = {}
for name, planet in pairs(data.raw.planet) do
  local gravity = (planet.surface_properties or {}).gravity or NORMAL_GRAVITY
  local factor = math.min(math.max(gravity / NORMAL_GRAVITY, config.MIN_FACTOR), config.MAX_FACTOR)
  table.insert(charges,
  {
    type = "recipe",
    name = config.RECIPE_PREFIX .. name,
    localised_name = {"recipe-name.ncs-catapult-charge"},
    icons = icons,
    enabled = true,
    hidden_in_factoriopedia = true,
    hide_from_player_crafting = true,
    auto_recycle = false,
    energy_required = config.SECONDS * factor / config.PARTS,
    categories = {NAME},
    ingredients = {},
    results = {{type = "item", name = "rocket-part", amount = 1}},
    allow_productivity = false
  })
end
data:extend(charges)

data:extend(
{
  {type = "recipe-category", name = NAME},
  rocket,
  catapult,
  {
    type = "item",
    name = NAME,
    icons = icons,
    subgroup = "space-interactors",
    order = "0[ncs-supply-capsule]-b[catapult]",
    place_result = NAME,
    stack_size = 1
  },
  {
    type = "recipe",
    name = NAME,
    enabled = false,
    energy_required = 30,
    ingredients =
    {
      {type = "item", name = "steel-plate", amount = 500},
      {type = "item", name = "concrete", amount = 500},
      {type = "item", name = "copper-cable", amount = 2000},
      {type = "item", name = "accumulator", amount = 100},
      {type = "item", name = "electric-engine-unit", amount = 100},
      {type = "item", name = "low-density-structure", amount = 100},
      {type = "item", name = "processing-unit", amount = 100}
    },
    results = {{type = "item", name = NAME, amount = 1}}
  },
  -- Auf Nauvis machbar (Wunsch des Users): je 1000 Packs ohne die der anderen Planeten
  {
    type = "technology",
    name = NAME,
    icons =
    {
      {icon = "__base__/graphics/technology/rocket-silo.png", icon_size = 256, tint = {r = 0.55, g = 0.7, b = 1}},
      {icon = "__base__/graphics/technology/electric-energy-acumulators.png", icon_size = 256, scale = 0.22, shift = {35, 35}}
    },
    effects = {{type = "unlock-recipe", recipe = NAME}},
    prerequisites = {"rocket-silo", "electric-energy-accumulators", "production-science-pack", "utility-science-pack",
      "space-science-pack"},
    unit =
    {
      count = 1000,
      time = 60,
      ingredients =
      {
        {"automation-science-pack", 1},
        {"logistic-science-pack", 1},
        {"chemical-science-pack", 1},
        {"production-science-pack", 1},
        {"utility-science-pack", 1},
        {"space-science-pack", 1}
      }
    },
    order = "z[ncs]-r[catapult]"
  }
})
