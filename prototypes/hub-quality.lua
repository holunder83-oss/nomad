-- Mutterschiff-Hub-Qualitaet (User, 2026-12-04): Forschungen "Mutterschiff-Hub: <Qualitaet>" geben dem Hub des
-- Mutterschiffs die Leben dieser Qualitaet. Die Qualitaet eines gebauten Hubs laesst sich nicht aendern (er gehoert
-- fest zur Plattform), deshalb rechnet scripts/hub-quality.lua jeden Treffer auf den Hub entsprechend kleiner.
-- Stufen = Qualitaeten nach "normal" (Kette ueber quality.next), nur wenn die Qualitaets-Mod aktiv ist.
-- Laeuft in data-updates (Qualitaeten und ihre Forschungen existieren dann).

local config = require("scripts.hub-quality-config")

if not (data.raw.quality and data.raw.quality["normal"]) then return end

-- Kette der Qualitaeten nach "normal"
local chain = {}
local current = data.raw.quality["normal"]
while current and current.next and #chain < config.MAX_LEVELS do
  current = data.raw.quality[current.next]
  if not current or current.hidden then break end
  table.insert(chain, current)
end
if not chain[1] then return end

-- Voraussetzung je Qualitaet: die Forschung, die sie freischaltet (sonst die vorige Stufe)
local UNLOCK = {uncommon = "quality-module", rare = "quality-module", epic = "epic-quality",
  legendary = "legendary-quality"}

local PACKS_BY_LEVEL =
{
  {"automation-science-pack", "logistic-science-pack", "chemical-science-pack", "space-science-pack"},
  {"production-science-pack", "utility-science-pack"},
  {"metallurgic-science-pack", "electromagnetic-science-pack", "agricultural-science-pack"},
  {"cryogenic-science-pack"},
  {"promethium-science-pack"}
}

local HUB = data.raw["space-platform-hub"] and data.raw["space-platform-hub"]["space-platform-hub"]
local base_health = HUB and HUB.max_health or 5000
local hub_icon = "__space-age__/graphics/icons/space-platform-hub.png"

local list = {}
local packs = {}
for level, quality in ipairs(chain) do
  for _, pack in pairs(PACKS_BY_LEVEL[level] or {}) do
    table.insert(packs, {pack, 1})
  end
  local prerequisites = {level == 1 and "space-platform" or config.TECH_PREFIX .. (level - 1)}
  local unlock = UNLOCK[quality.name]
  if unlock and data.raw.technology[unlock] then table.insert(prerequisites, unlock) end
  -- Leben wie im Spiel: +30 % je Qualitaetsstufe (quality.level), legendaer x2,5
  local factor = 1 + 0.3 * (quality.level or level)
  local quality_icon = quality.icons and quality.icons[1].icon or quality.icon
  table.insert(list,
  {
    type = "technology",
    name = config.TECH_PREFIX .. level,
    localised_name = {"technology-name.ncs-hub-quality", quality.localised_name or {"quality-name." .. quality.name}},
    localised_description = {"technology-description.ncs-hub-quality"},
    icons =
    {
      {icon = hub_icon, icon_size = 64, scale = 2},
      {icon = quality_icon, icon_size = quality.icon_size or 64, scale = 1.1, shift = {44, 44}}
    },
    effects =
    {
      {type = "nothing", icons = {{icon = hub_icon, icon_size = 64}, {icon = quality_icon,
        icon_size = quality.icon_size or 64, scale = 0.25, shift = {8, 8}}},
        effect_description = {"ncs-tech.hub-quality", tostring(math.floor(base_health * factor + 0.5)),
          tostring(math.floor(factor * 100 + 0.5) / 100)}}
    },
    prerequisites = prerequisites,
    unit = {count = config.COSTS[level] or config.COSTS[#config.COSTS], ingredients = table.deepcopy(packs), time = 60},
    upgrade = true,
    order = "z[ncs]-h[hub-quality]-" .. level
  })
end

data:extend(list)
