-- 1.1.5: Faesser fuer Fluor und Ammoniak. Wer das Abfuellen schon erforscht hat, bekommt die neuen Rezepte dazu.
for _, force in pairs(game.forces) do
  local tech = force.technologies["fluid-handling"]
  if tech and tech.researched then
    for _, name in pairs({"fluorine-barrel", "empty-fluorine-barrel", "ammonia-barrel", "empty-ammonia-barrel"}) do
      if force.recipes[name] then force.recipes[name].enabled = true end
    end
  end
end
