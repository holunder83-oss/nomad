-- Fracht-Katapult: gemeinsame Daten fuer prototypes/catapult.lua (Datenphase) und scripts/catapult.lua (Laufzeit).
-- Idee eines Spielers, "Einschaltstrom" auf Wunsch des Users (2026-12-14).

local config = {}

config.NAME = "ncs-catapult"
config.RECIPE_PREFIX = "ncs-catapult-charge-" -- + Planet, Dauer nach Schwerkraft
config.FALLBACK_PLANET = "nauvis"

-- Aufladen: kurz sehr viel Strom, danach nichts. 100 MW x 10 s = 1 GJ auf Nauvis (gut 330 Akkus zu 300 kW).
config.POWER = "100MW"
config.PARTS = 10          -- Schritte der Ladeanzeige
config.SECONDS = 10        -- Ladezeit bei Schwerkraft 10 (Nauvis), sonst im Verhaeltnis der Schwerkraft
config.MIN_FACTOR = 0.5    -- Grenzen fuer Mod-Planeten
config.MAX_FACTOR = 6

-- Nach jedem Schuss kuehlt es ab (kein Strom), damit es ein Stoss bleibt und keine Dauerlast.
config.COOLDOWN = 60 * 60

config.LIFT = 500000 -- 500 kg: doppelt so viel wie die Kapsel, halb so viel wie das Raketensilo

return config
