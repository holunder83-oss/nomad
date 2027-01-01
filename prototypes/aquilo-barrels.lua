-- Faesser fuer Fluor und Ammoniak (1.1.5, Wunsch des Users nach einer Meldung von KillerAnt): Space Age schliesst beide
-- aus (auto_barrel = false). Dadurch gab es Fluorketon auf dem Schiff nur ueber Fluor-Quelle und Ammoniak-Becken aus dem
-- Boden-Extraktor. Lithium geht schon auf Aquilo in der Chemieanlage. Die Fass-Gegenstaende und -Rezepte erzeugt das
-- Grundspiel in seiner data-updates, deshalb muss das hier in data laufen. Freigeschaltet mit "fluid-handling";
-- alte Spielstaende: migrations/1.1.5-aquilo-barrels.lua.
for _, name in pairs({"fluorine", "ammonia"}) do
  local fluid = data.raw.fluid[name]
  if fluid then fluid.auto_barrel = nil end
end
