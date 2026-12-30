--!strict
-- Fishing Leonida 0.9.2 | Model 69 sounders and expanded fleet.
-- Local integration based on Patasnijak's Fish Basket 1.4.0 and your Cal Photos
-- and Off the Grid changes. Local settings follow the fishing_leonida script name.
-- The original save key is read only for import. All writes go to a new key.
local FL = require("fishing_leonida/core")(require("fishing_leonida/specials"),require("fishing_leonida/catalog"))
require("fishing_leonida/market")(FL)
local GameUI = require("game_ui")

-- ============================================================================
-- SETTINGS
-- ============================================================================

local LANGUAGE = "auto"         -- "auto" = like the game, "en" = English, "de" = Deutsch
local KEY_KEEP = "B" -- K is already the camera in vise-mnk
local KEY_BASKET = "F8"
-- Controller: hold L1/LB + D-pad. (L1 + right and R1 + left open the VISE
-- menu, so this mod uses down, left and up.)
local PAD_HOLD = "L1"
local PAD_BASKET = "DPAD_DOWN"  -- with a fish in hand: keep it
local PAD_SPOT = "DPAD_UP"      -- hold 2 seconds: add your own spot
local PAD_SPOT_SECONDS = 2.0
local PAD_EAT = "DPAD_LEFT"     -- eat a fish
-- Keyboard eating is available through the cooler.
-- At an open trunk: load the carried cooler in / take it out (D-pad right alone, since
-- L1 opens the game's own trunk menu there)
local TRUNK_KEYS = { pad = "DPAD_RIGHT", key = "F7" }
local DELETE_KEPT_FISH = true
local COOLER = true
local keepMode = { auto = false, seconds = 3.0 } -- reset to manual on script load
local COOLER_BEHIND = 2.3 -- initial offset before probing the dry placement spot
local COOLER_KEEP_RANGE = 150.0 -- further away the box leaves the world (it comes back when you return)
-- Carry the cooler: at the box, interact -> "Carry cooler" (the game's own carrying,
-- both hands). Put it into any car's trunk and take it out again, carry it to a fish
-- buyer. false = at the box, interact moves its fish into the stock (like 1.3).
local COOLER_CARRY = true
-- After the catch screen ends, the game plays its "throw back" animation.
-- "cut" stops it at once (your character puts the rod away), "play" lets it run.
local THROW_ANIM = "cut"
-- How a fish lies on the ice: height above the box's base and turn (x, y, z)
local FISH_HEIGHT = 0.50
local FISH_TURN = { -90, 0, 0 }
-- Show an info box (title and details) together with the menus. The game can
-- hold back menu input for a few seconds while that box fades in, so it is off.
local MENU_INFO_BOX = false
local SHOP_PROMPT_RANGE = 5.0
local GRILL_SPACING = 1000.0    -- a new grill spot of your own only this far (m) from any other grill spot

local WEIGHT_UNIT = "auto"      -- "auto" = like the game, "lb" = pounds/ounces, "kg" = kilograms

-- Grilling and eating
local COOK_SECONDS = 15         -- grill time for the first fish
local COOK_SECONDS_EXTRA = 5    -- each extra fish with "Grill all"
local EAT_SECONDS = 6
-- Health in % of max: 15 % + 12 % per sqrt(kg), at most 75 %
local HEAL_BASE, HEAL_PER_SQRT_KG, HEAL_MAX = 15, 12, 75
local RAW_HEAL_FACTOR = 0.4     -- raw fish gives only 40 % of that
local RAW_SICK_CHANCE = 0.75    -- chance that raw fish makes you sick
local SICK_SECONDS = 40         -- how long the nausea lasts
local SICK_HEALTH_LOSS = 10     -- health lost in % (never below 15 % of max)
local RAW_CONFIRM_SECONDS = 4   -- time window for the second press with raw fish

-- Rarity controls tags and line tension. Dockside prices live in fishing_leonida.
local RARITY = {
    { name = "Gewöhnlich", en = "Common" },
    { name = "Ungewöhnlich", en = "Uncommon" },
    { name = "Selten", en = "Rare" },
    { name = "Legendär", en = "Legendary" },
}

local SIZE_SKEW = 1.7 -- > 1: small fish more common than big ones

-- Real weights from the optional Patasnijak_FishScale.asi plugin. Without the plugin the
-- weight is rolled (see SIZE_SKEW).
local SCALE_UNIT = "lb"         -- unit of the game's weight value: "lb", "kg", "oz" or "g"
local SCALE_MAX_AGE = 60        -- seconds a weight reading stays valid for keeping

-- The line can snap if you keep reeling while the fish fights (needs
-- Patasnijak_FishScale.asi 1.2.0 or newer; without it nothing changes).
local LINE_SNAP = "normal"      -- "off", "easy", "normal" or "hard"
local SNAP_LIMITS = { easy = 0.22, normal = 0.15, hard = 0.10 } -- the game's line tension
local SNAP_RARITY = { 1.0, 0.95, 0.9, 0.85 } -- rarer fish snap the line a bit sooner
local SNAP_WARN = 0.4           -- warn at 40 % of the limit
-- How the fish gets away when the line snaps: "delete_fish", "line_off", "delete_and_line_off"
-- or "stop_fishing"
local SNAP_METHOD = "stop_fishing"

-- Glowing lure (needs Patasnijak_FishScale.asi 1.3.0 or newer): while the lure is in the
-- water, a small red dot pulses on it, with a faint red light at night.
-- The dot never shows? With frame generation (e.g. VODKA) VISE may turn drawing off at start.
-- Add "frame_gen_compat = off" under [vise] in vise.ini next to your runner's .exe.
local LURE_GLOW = true
local GLOW_IMAGE = "fishing_leonida/lure_glow.png" -- relative to scripts
local GLOW_SIZE = 14            -- dot size in pixels at 20 m (closer = a bit bigger)
local GLOW_MIN, GLOW_MAX = 8, 22 -- smallest and biggest dot in pixels
local GLOW_PULSE = 2.0          -- seconds for one pulse, dark pause included
local GLOW_DARK = 0.25          -- share of each pulse that is fully dark (0.25 = 0.5 s)
local GLOW_LIGHT_RANGE = 2.0    -- metres the red light reaches at night
local GLOW_LIGHT = 6.0          -- brightness of that light (0 = no light)
local GLOW_MIN_DISTANCE = 4.0   -- no glow while the lure is this close to you
local GLOW_HIDE_BEHIND = true   -- hide the dot while Jason, a car or a wall is in front of it
-- what hides it: 1 = world, 2 = cars and boats, 4 = rough body outline of people, 8 = the real body
local GLOW_HIDE_FLAGS = 1 + 2 + 8

-- Fish buyers (coordinates from the vise-menu POI catalog).
local SHOPS = {
    { name = "Palmer Fisheries", x = -5401.9, y = -3121.7, z = 4.2 },
    { name = "Paul Fisher & Sons", x = -5157.0, y = -3166.4, z = 5.0 },
    { name = "Kingfishers Dock", x = -3474.0, y = -4553.0, z = 3.0 },
    -- Key Lento
    { name = "Chuck's Tackle & Shot", x = -2143.3, y = -5533.0, z = 5.9 },
    { name = "Shrimp & Save", x = -2812.4, y = -6320.6, z = 4.7 },
}

-- Grill spots (coordinates from the vise-menu POI catalog). Add your own with
-- L1 + D-pad up.
local COOK_SPOTS = {
    -- (Jason's House is gone in 1.4: its spot lay inside the house. Grill on your dock
    -- with L1 + D-pad up -> "Grill here" or "Grill spot here".)
    { name = "Paradise RV Park", x = -4091.5, y = -3088.1, z = 6.2 },
    { name = "Flea Market BBQ Stand", x = -2826.9, y = 741.3, z = 3.7 },
    { name = "Bareback Bronc BBQ", x = -3244.5, y = 4361.0, z = 28.4 },
}

-- Game scenarios, from vise-menu scenario_catalog.hpp
local SCENARIO_COOK = 0x53DFBB0E  -- prop_flattopgrill_cook_meat (Grill Test 0.3: the one Jason plays)
local SCENARIO_EAT = 0xA399EA23   -- stand_eat_handheldfood
local SCENARIO_VOMIT = 0x658FA5E4 -- kneel_vomit_drunk
local SHAKE_DRUNK = 0x38208C89    -- DRUNK_SHAKE (camera sway)

-- Species: model hash (from vise-menu ped_catalog_data.hpp), name (German / English),
-- weight min/max in kg, rarity 1..4.
type Species = { key: string, model: string, name: string, en: string, min: number, max: number, rarity: number }

local SPECIES: { Species } = {
    { key = "barracuda", model = "0x7F9C9A53448B095E", name = "Grosser Barrakuda", en = "Great Barracuda", min = 2, max = 25, rarity = 2 }, -- vise-validate: model-hash
    { key = "bass_lm", model = "0x763AEC56FEF02612", name = "Forellenbarsch", en = "Largemouth Bass", min = 0.5, max = 5, rarity = 1 }, -- vise-validate: model-hash
    { key = "bass_sr", model = "0x394D5729078711DB", name = "Felsenbarsch", en = "Rock Sea Bass", min = 0.3, max = 2, rarity = 1 }, -- vise-validate: model-hash
    { key = "bass_st", model = "0x31A72D634EE06CFC", name = "Streifenbarsch", en = "Striped Bass", min = 1, max = 15, rarity = 2 }, -- vise-validate: model-hash
    { key = "bluegill", model = "0x7EFE132328B8A025", name = "Blauer Sonnenbarsch", en = "Bluegill", min = 0.1, max = 0.6, rarity = 1 }, -- vise-validate: model-hash
    { key = "koi", model = "0x7EB1764F767D6DB6", name = "Koi", en = "Koi", min = 1, max = 10, rarity = 3 }, -- vise-validate: model-hash
    { key = "catfish", model = "0x7DB8AF74BA896E37", name = "Getüpfelter Gabelwels", en = "Channel Catfish", min = 1, max = 12, rarity = 1 }, -- vise-validate: model-hash
    { key = "chubsucker", model = "0xF2ECFE4F3DADC788", name = "Seesauger", en = "Lake Chubsucker", min = 0.2, max = 1, rarity = 1 }, -- vise-validate: model-hash
    { key = "cobia", model = "0x14DD6EE78894DBED", name = "Offiziersbarsch", en = "Cobia", min = 5, max = 40, rarity = 2 }, -- vise-validate: model-hash
    { key = "damsel", model = "0xF91F69A1FA7E3482", name = "Gelbschwanz-Riffbarsch", en = "Yellowtail Damselfish", min = 0.05, max = 0.2, rarity = 1 }, -- vise-validate: model-hash
    { key = "mahi", model = "0x7443A70527844EB4", name = "Goldmakrele", en = "Mahi-Mahi", min = 3, max = 25, rarity = 2 }, -- vise-validate: model-hash
    { key = "drum", model = "0x590C4FEC573771A1", name = "Schwarzer Trommler", en = "Black Drum", min = 2, max = 30, rarity = 2 }, -- vise-validate: model-hash
    { key = "eel", model = "0xA6DA38950FE0CD06", name = "Amerikanischer Aal", en = "American Eel", min = 0.5, max = 4, rarity = 1 }, -- vise-validate: model-hash
    { key = "moray_g", model = "0x3483B991545EB8C3", name = "Grüne Muräne", en = "Green Moray", min = 3, max = 25, rarity = 3 }, -- vise-validate: model-hash
    { key = "moray_s", model = "0xE07715A62483A78F", name = "Gefleckte Muräne", en = "Spotted Moray", min = 1, max = 6, rarity = 2 }, -- vise-validate: model-hash
    { key = "salt", model = "0x9C2151090FF80B2A", name = "Meeresfisch", en = "Saltwater Fish", min = 0.2, max = 1.5, rarity = 1 }, -- vise-validate: model-hash
    { key = "sweet", model = "0x0B135E2D42816BCB", name = "Süsswasserfisch", en = "Freshwater Fish", min = 0.2, max = 1.5, rarity = 1 }, -- vise-validate: model-hash
    { key = "franken", model = "0x0D8BB09A64DBF5F9", name = "Schlangenkopffisch", en = "Northern Snakehead", min = 1, max = 8, rarity = 3 }, -- vise-validate: model-hash
    { key = "gar", model = "0xB6E532E2CA5A44DB", name = "Florida-Knochenhecht", en = "Florida Gar", min = 1, max = 6, rarity = 2 }, -- vise-validate: model-hash
    { key = "grouper_b", model = "0x6BF3296CA050F086", name = "Schwarzer Zackenbarsch", en = "Black Grouper", min = 5, max = 50, rarity = 3 }, -- vise-validate: model-hash
    { key = "goliath", model = "0x5BA85D8A8C5DF8FF", name = "Goliath-Zackenbarsch", en = "Atlantic Goliath Grouper", min = 30, max = 300, rarity = 4 }, -- vise-validate: model-hash
    { key = "grouper_t", model = "0xB6A3DAC55A48CBAF", name = "Tiger-Zackenbarsch", en = "Tiger Grouper", min = 2, max = 10, rarity = 2 }, -- vise-validate: model-hash
    { key = "grunt", model = "0x20A01E0A3DFB74DF", name = "Blaustreifen-Grunzer", en = "Bluestriped Grunt", min = 0.2, max = 1, rarity = 1 }, -- vise-validate: model-hash
    { key = "herring", model = "0xD2EB9FFBE65A59E4", name = "Fadenhering", en = "Atlantic Thread Herring", min = 0.05, max = 0.3, rarity = 1 }, -- vise-validate: model-hash
    { key = "hogfish", model = "0xF9E6D0D00315F95F", name = "Schweinslippfisch", en = "Hogfish", min = 0.5, max = 8, rarity = 2 }, -- vise-validate: model-hash
    { key = "amberjack", model = "0x5768F373FBEB1D09", name = "Grosse Bernsteinmakrele", en = "Greater Amberjack", min = 5, max = 60, rarity = 3 }, -- vise-validate: model-hash
    { key = "lionfish", model = "0x43593B465A4CAEE5", name = "Rotfeuerfisch", en = "Red Lionfish", min = 0.2, max = 1.2, rarity = 2 }, -- vise-validate: model-hash
    { key = "mackerel", model = "0xC70D3751ADB2F360", name = "Spanische Makrele", en = "Spanish Mackerel", min = 0.5, max = 5, rarity = 1 }, -- vise-validate: model-hash
    { key = "parrot", model = "0x55583DCC6F7F4F4D", name = "Signal-Papageifisch", en = "Stoplight Parrotfish", min = 0.5, max = 2.5, rarity = 2 }, -- vise-validate: model-hash
    { key = "permit", model = "0x8D8BB9C60CC63D76", name = "Pompano", en = "Permit", min = 2, max = 20, rarity = 3 }, -- vise-validate: model-hash
    { key = "pickerel", model = "0x04739EA95782A9C9", name = "Rotflossen-Hecht", en = "Redfin Pickerel", min = 0.1, max = 0.5, rarity = 1 }, -- vise-validate: model-hash
    { key = "porgy", model = "0x4B600D7CC43F914B", name = "Kleinkopf-Meerbrasse", en = "Littlehead Porgy", min = 0.2, max = 1, rarity = 1 }, -- vise-validate: model-hash
    { key = "eagleray", model = "0x69013EA33CA9D767", name = "Gefleckter Adlerrochen", en = "Spotted Eagle Ray", min = 10, max = 150, rarity = 3 }, -- vise-validate: model-hash
    { key = "sailfish", model = "0x04018E13211264C8", name = "Atlantischer Fächerfisch", en = "Atlantic Sailfish", min = 20, max = 60, rarity = 4 }, -- vise-validate: model-hash
    { key = "blacktip", model = "0x3C01CDE11F3550CE", name = "Schwarzspitzenhai", en = "Blacktip Shark", min = 10, max = 60, rarity = 3 }, -- vise-validate: model-hash
    { key = "bullshark", model = "0x849096680F879F41", name = "Bullenhai", en = "Bull Shark", min = 50, max = 230, rarity = 4 }, -- vise-validate: model-hash
    { key = "hammer", model = "0x617DEE7EADF9B4E4", name = "Grosser Hammerhai", en = "Great Hammerhead", min = 100, max = 450, rarity = 4 }, -- vise-validate: model-hash
    { key = "nurse", model = "0x4014084A72F4F532", name = "Ammenhai", en = "Nurse Shark", min = 30, max = 110, rarity = 3 }, -- vise-validate: model-hash
    { key = "tiger", model = "0xCBA36F16F60127AB", name = "Tigerhai", en = "Tiger Shark", min = 100, max = 600, rarity = 4 }, -- vise-validate: model-hash
    { key = "snapper_r", model = "0x150551C453EA7AF1", name = "Roter Schnapper", en = "Northern Red Snapper", min = 1, max = 12, rarity = 2 }, -- vise-validate: model-hash
    { key = "snapper_y", model = "0x16F688DD327AB1AF", name = "Gelbschwanz-Schnapper", en = "Yellowtail Snapper", min = 0.3, max = 2.5, rarity = 1 }, -- vise-validate: model-hash
    { key = "snook", model = "0x8B19306E7F81E808", name = "Snook", en = "Common Snook", min = 1, max = 20, rarity = 2 }, -- vise-validate: model-hash
    { key = "spade", model = "0xC141C11066A12B8F", name = "Atlantischer Spatenfisch", en = "Atlantic Spadefish", min = 0.5, max = 6, rarity = 1 }, -- vise-validate: model-hash
    { key = "stingray", model = "0x16D9C21E0562FBFB", name = "Atlantischer Stechrochen", en = "Atlantic Stingray", min = 0.5, max = 5, rarity = 2 }, -- vise-validate: model-hash
    { key = "sunfish", model = "0xA7CF530F0F0C474F", name = "Rotbrust-Sonnenbarsch", en = "Redbreast Sunfish", min = 0.1, max = 0.5, rarity = 1 }, -- vise-validate: model-hash
    { key = "sword", model = "0xA81503572F836490", name = "Schwertfisch", en = "Swordfish", min = 40, max = 300, rarity = 4 }, -- vise-validate: model-hash
    { key = "tarpon", model = "0x00A7CA802D95CF65", name = "Atlantischer Tarpon", en = "Atlantic Tarpon", min = 10, max = 100, rarity = 3 }, -- vise-validate: model-hash
    { key = "bluefin", model = "0x60484B4C8192A3B9", name = "Blauflossen-Thun", en = "Bluefin Tuna", min = 50, max = 500, rarity = 4 }, -- vise-validate: model-hash
    { key = "yellowfin", model = "0xE3B9AC6FEE19E020", name = "Gelbflossen-Thun", en = "Yellowfin Tuna", min = 10, max = 100, rarity = 3 }, -- vise-validate: model-hash
}

-- ============================================================================
-- Nothing to change below this line
-- ============================================================================

-- In-game texts. The hint box takes no line breaks; keep menu rows short.
local STRINGS: { [string]: { en: string, de: string } } = {
    mod_name = { en = "Fishing Leonida", de = "Fischkorb" },
    oz = { en = "%d oz", de = "%d Unze(n)" },
    lb_oz = { en = "%d lb %d oz", de = "%d Pfund %d Unze(n)" },
    grilled_name = { en = "%s (grilled)", de = "%s (gebraten)" },
    trophy_tag = { en = " (trophy!)", de = " (Trophäe!)" },
    trophy_short = { en = " (trophy)", de = " (Trophäe)" },
    full_title = { en = "Cooler full", de = "Fischkorb voll" },
    full_body = { en = "Only %d fish fit in. Sell some first.", de = "Es passen nur %d Fische hinein. Verkauf zuerst welche." },
    kept_title = { en = "Fish kept", de = "Fisch behalten" },
    in_basket = { en = " · In cooler: %d/%d", de = " · Im Korb: %d/%d" },
    prompt_keep = { en = "KEEP FISH", de = "FISCH BEHALTEN" },
    how_keep_pad = { en = "Interact or L1 + D-pad down", de = "Interagieren oder L1 + Steuerkreuz unten" },
    how_keep_key = { en = "Interact or %s", de = "Interagieren oder %s" },
    catch_body = { en = "%s: %s to keep it.", de = "%s: %s, um ihn zu behalten." },
    wallet = { en = "Wallet: $%d", de = "Portemonnaie: $%d" },
    wallet_unknown = { en = "Wallet: ?", de = "Portemonnaie: ?" },
    own_sell = { en = "Your fish buyer", de = "Eigene Verkaufsstelle" },
    own_cook = { en = "Your grill spot", de = "Eigener Grillplatz" },
    shop_title = { en = "Fish buyer", de = "Fischhändler" },
    nothing_to_sell = { en = "Nothing to sell.", de = "Nichts zu verkaufen." },
    pay_failed = { en = "Payment failed right now. Try again in a moment.", de = "Bezahlung ging gerade nicht. Versuch es gleich nochmal." },
    sold_body = { en = "%s: sold %d fish for $%d. Wallet: $%d · Left: %d", de = "%s: %d Fisch(e) für $%d verkauft. Portemonnaie: $%d · Übrig: %d" },
    more_after = { en = " (%d more after that)", de = " (%d weitere danach)" },
    which_sell = { en = "Which fish do you want to sell?", de = "Welchen Fisch verkaufen?" },
    done = { en = "Done", de = "Fertig" },
    what_single = { en = "Single", de = "Einzeln" },
    what_all = { en = "All", de = "Alles" },
    what_common = { en = "Common", de = "Gewöhnliche" },
    sold_one = { en = "Sold %s for $%d", de = "%s für $%d verkauft" },
    shop_empty = { en = "You have no fish on you. Come back when you have some.", de = "Du hast keine Fische dabei. Komm wieder, wenn du welche hast." },
    shop_cooler_away = { en = "Your cooler is not here (%d fish). Bring it here.", de = "Deine Kühlbox steht nicht hier (%d Fische). Bring sie her." },
    shop_cooler_in_car = { en = "Your cooler is in the car (%d fish). Take it out and bring it here.", de = "Deine Kühlbox ist im Auto (%d Fische). Hol sie aus dem Kofferraum und bring sie her." },
    shop_no_cooler = { en = "You have no cooler with fish on you.", de = "Du hast keine Kühlbox mit Fischen dabei." },
    shop_basket_empty = { en = "There are no raw fish in your cooler.", de = "Im Korb sind keine rohen Fische." },
    shop_from_body = { en = "Cooler: %d raw fish ($%d). Cooler: %d fish ($%d). %s", de = "Korb: %d rohe Fische ($%d). Kühlbox: %d Fische ($%d). %s" },
    row_from_basket = { en = "Sell from the cooler", de = "Aus dem Korb verkaufen" },
    row_from_cooler = { en = "Sell from the cooler", de = "Aus der Kühlbox verkaufen" },
    row_from_both = { en = "Sell all (cooler and cooler)", de = "Alles verkaufen (Korb und Kühlbox)" },
    what_both = { en = "Cooler and cooler", de = "Korb und Kühlbox" },
    shop_only_grilled = { en = "We don't buy grilled fish. That's for eating!", de = "Gebratenen Fisch kaufen wir nicht an. Der ist zum Essen da!" },
    shop_body = { en = "Raw fish: %d for $%d. Common ones: %d for $%d. %s", de = "Rohe Fische: %d für $%d. Davon gewöhnlich: %d für $%d. %s" },
    row_pick = { en = "Choose single fish", de = "Einzeln auswählen" },
    row_sell_all = { en = "Sell all", de = "Alles verkaufen" },
    row_sell_common = { en = "Sell common only", de = "Nur gewöhnliche verkaufen" },
    row_cancel = { en = "Cancel", de = "Abbrechen" },
    x_closes = { en = " (X closes)", de = " (X schliesst)" },
    no_fish = { en = "You have no fish on you.", de = "Du hast keine Fische dabei." },
    all_grilled = { en = "Every fish in your cooler is already grilled.", de = "Alle Fische im Korb sind schon gebraten." },
    grill_body = { en = "Raw fish in cooler: %d. Smallest: %s. Biggest: %s.", de = "Rohe Fische im Korb: %d. Kleinster: %s. Grösster: %s." },
    row_grill_small = { en = "Grill the smallest", de = "Kleinsten Fisch grillen" },
    row_grill_big = { en = "Grill the biggest", de = "Grössten Fisch grillen" },
    row_grill_all = { en = "Grill all", de = "Alle grillen" },
    grill_title = { en = "Grilling", de = "Grillen" },
    cooler_put_down_first = { en = "Put the cooler down first.", de = "Stell zuerst die Kühlbox ab." },
    grill_rod_away = { en = "Put the fishing rod away first.", de = "Steck zuerst die Angelrute weg." },
    grill_started = { en = "%d fish on the grill (%d s).", de = "%d Fisch(e) auf dem Grill (%d s)." },
    which_grill = { en = "Which fish do you want to grill?", de = "Welchen Fisch grillen?" },
    grill_done = { en = "Done: %d fish grilled. L1 + D-pad left (or %s) to eat one.", de = "Fertig: %d Fisch(e) gebraten. Mit L1 + Steuerkreuz links (oder %s) isst du einen." },
    eat_title = { en = "Eating", de = "Essen" },
    row_recall_box = { en = "Bring cooler here (%d fish)", de = "Kühlbox herholen (%d Fische)" },
    recall_ground = { en = "Move to flat ground and try again.", de = "Versuche es auf ebenem Boden." },
    recall_pending = { en = "Cooler still loading. Try again in a moment.", de = "Kühlbox lädt noch. Bitte gleich erneut versuchen." },
    recall_wait = { en = "Stand on foot and finish your catch first.", de = "Steig aus und beende zuerst den Fang." },
    recall_ready = { en = "Cooler beside you. %d fish inside.", de = "Kühlbox neben dir. %d Fische darin." },
    recall_loading = { en = "Bringing your cooler here. %d fish inside.", de = "Kühlbox wird geholt. %d Fische darin." },
    row_basket_eat = { en = "Eat a fish", de = "Fisch essen" },
    row_basket_drop = { en = "Throw a fish away", de = "Fisch wegwerfen" },
    row_auto_keep = { en = "Enable auto-keep (3 seconds)", de = "Automatisch behalten (3 Sek.)" },
    row_manual_keep = { en = "Switch to manual keep (Cal photos)", de = "Manuell behalten (Fotos für Cal)" },
    keep_pad_hint = { en = "KEEP  [L1 + D-PAD DOWN]     THROW BACK  [CIRCLE]", de = "BEHALTEN  [L1 + STEUERKREUZ UNTEN]     ZURÜCKWERFEN  [KREIS]" },
    keep_key_hint = { en = "KEEP  [%s]     Use the game prompt to throw back", de = "BEHALTEN  [%s]     Zurückwerfen über die Spielanzeige" },
    row_close = { en = "Close", de = "Schliessen" },
    which_eat = { en = "Which fish do you want to eat?", de = "Welchen Fisch essen?" },
    which_drop = { en = "Which fish do you want to throw away?", de = "Welchen Fisch wegwerfen?" },
    dropped = { en = "%s thrown away.", de = "%s weggeworfen." },
    on_foot_only = { en = "You can only eat on foot.", de = "Das geht nur zu Fuss." },
    full_health = { en = "Your health is full. Save the fish for later.", de = "Du bist bei voller Lebensenergie. Heb dir den Fisch auf." },
    raw_title = { en = "Only raw fish", de = "Nur roher Fisch" },
    raw_confirm = { en = "Press again to eat %s raw. You'll probably feel sick.", de = "Nochmal drücken, um %s roh zu essen. Dir wird wahrscheinlich übel." },
    yum_title = { en = "Delicious!", de = "Lecker!" },
    ate_grilled = { en = "Ate %s: +%d %% health.", de = "%s gegessen: +%d %% Lebensenergie." },
    ate_raw_title = { en = "Eaten raw", de = "Roh gegessen" },
    ate_raw = { en = "%s: +%d %% health. Hm, that tasted odd …", de = "%s: +%d %% Lebensenergie. Hm, schmeckt komisch …" },
    grill_cancelled = { en = "Grilling cancelled", de = "Grillen abgebrochen" },
    eat_cancelled = { en = "Eating cancelled", de = "Essen abgebrochen" },
    not_on_foot = { en = "You're no longer on foot.", de = "Du bist nicht mehr zu Fuss." },
    walked_from_grill = { en = "You walked away from the grill.", de = "Du bist vom Grill weggelaufen." },
    walked_away = { en = "You walked away.", de = "Du bist weggelaufen." },
    sick_title = { en = "You feel sick …", de = "Dir ist übel …" },
    sick_body = { en = "That raw fish was not a good idea.", de = "Der rohe Fisch war keine gute Idee." },
    better_title = { en = "Feeling better", de = "Geht wieder" },
    better_body = { en = "The nausea is gone. Grill it next time!", de = "Die Übelkeit ist vorbei. Nächstes Mal lieber grillen!" },
    prompt_grill = { en = "START GRILL", de = "GRILL STARTEN" },
    prompt_sell = { en = "SELL FISH", de = "FISCH VERKAUFEN" },
    blip_grill = { en = "Grill spot", de = "Grillplatz" },
    blip_shop = { en = "Fish buyer", de = "Fischhändler" },
    own_title = { en = "Your own spot", de = "Eigener Ort" },
    own_body = { en = "What should be here?", de = "Was soll hier sein?" },
    row_own_sell = { en = "Fish buyer here", de = "Verkaufsstelle hier" },
    row_own_grill = { en = "Grill spot here", de = "Grillplatz hier" },
    row_grill_here = { en = "Grill here (just now)", de = "Hier grillen (nur jetzt)" },
    temp_grill = { en = "Grill", de = "Grill" },
    own_grill_added = { en = "You can grill fish here now.", de = "Hier kannst du jetzt Fische grillen." },
    grill_too_close = { en = "The next grill (%s) is only %d m away. A new grill spot needs %d m.", de = "Der nächste Grill (%s) ist nur %d m entfernt. Ein neuer Grillplatz braucht %d m Abstand." },
    own_sell_added = { en = "You can sell fish here now.", de = "Hier kannst du jetzt Fische verkaufen." },
    own_here_sell = { en = "Your own fish buyer is here.", de = "Hier ist deine eigene Verkaufsstelle." },
    own_here_grill = { en = "Your own grill spot is here.", de = "Hier ist dein eigener Grillplatz." },
    row_own_remove = { en = "Remove this spot", de = "Diesen Ort entfernen" },
    own_sell_removed = { en = "Your fish buyer here was removed.", de = "Deine Verkaufsstelle hier wurde entfernt." },
    own_grill_removed = { en = "Your grill spot here was removed.", de = "Dein Grillplatz hier wurde entfernt." },
    own_removed = { en = "Your own fish buyers and grill spots were removed.", de = "Eigene Verkaufsstellen und Grillplätze gelöscht." },
    basket_empty = { en = "Empty (0/%d). Earned so far: $%d", de = "Leer (0/%d). Insgesamt verdient: $%d" },
    basket_title = { en = "Fishing Leonida %d/%d · Value $%d", de = "Fischkorb %d/%d · Wert $%d" },
    cooler_prompt = { en = "TAKE COOLER", de = "KÜHLBOX MITNEHMEN" },
    cooler_put_prompt = { en = "INTO THE COOLER", de = "IN DIE KÜHLBOX" },
    basket_put_prompt = { en = "KEEP FISH", de = "IN DEN KORB" },
    cooler_started = { en = "Cooler full (%d). Further catches go into the cooler.", de = "Korb voll (%d). Weitere Fänge kommen in die Kühlbox." },
    cooler_catch = { en = "%s: Circle to throw it back.", de = "%s: Kreis zum Zurückwerfen." },
    cooler_title = { en = "Cooler", de = "Kühlbox" },
    cooler_in = { en = "%s · In the cooler: %d/%d", de = "%s · In der Kühlbox: %d/%d" },
    cooler_full = { en = "The cooler is full (%d fish). Take it at the box, or throw this one back.", de = "Die Kühlbox ist voll (%d Fische). Nimm sie an der Box mit oder wirf diesen zurück." },
    cooler_taken = { en = "%d fish from the cooler are now in your cooler (%d/%d).", de = "%d Fische aus der Kühlbox sind jetzt im Korb (%d/%d)." },
    cooler_left = { en = "%d fish from the cooler are in your cooler; %d did not fit and stay in the box.", de = "%d Fische aus der Kühlbox sind im Korb; %d passten nicht hinein und bleiben in der Box." },
    cooler_moved = { en = "Your cooler from before: %d fish went into the cooler.", de = "Deine Kühlbox von vorhin: %d Fische sind in den Korb gekommen." },
    cooler_count = { en = " · Cooler: %d", de = " · Kühlbox: %d" },
    cooler_carry_prompt = { en = "CARRY COOLER", de = "KÜHLBOX TRAGEN" },
    cooler_prompt_menu = { en = "COOLER", de = "KÜHLBOX" },
    cooler_menu_body = { en = "In the cooler: %d fish. Cooler: %d of %d.", de = "In der Kühlbox: %d Fische. Im Korb: %d von %d." },
    row_cooler_carry = { en = "Carry the cooler", de = "Kühlbox tragen" },
    row_cooler_take_fish = { en = "Fish into the cooler", de = "Fische in den Korb" },
    cooler_load_prompt = { en = "LOAD COOLER", de = "KÜHLBOX EINLADEN" },
    cooler_unload_prompt = { en = "TAKE OUT COOLER", de = "KÜHLBOX HERAUSNEHMEN" },
    trunk_load_line = { en = "D-pad right (or F7): load the cooler", de = "Steuerkreuz rechts (oder F7): Kühlbox einladen" },
    trunk_unload_line = { en = "D-pad right (or F7): take out the cooler", de = "Steuerkreuz rechts (oder F7): Kühlbox herausnehmen" },
    cooler_no_trunk = { en = "This car has no trunk for the cooler.", de = "Dieses Auto hat keinen Kofferraum für die Kühlbox." },
    cooler_car_gone = { en = "The car with your cooler is gone. The cooler (%d fish) is now behind you.", de = "Das Auto mit deiner Kühlbox ist weg. Die Kühlbox (%d Fische) steht jetzt hinter dir." },
    cooler_to_basket = { en = "%d fish from the cooler went into the cooler.", de = "%d Fische aus der Kühlbox sind in den Korb gekommen." },
    cooler_car_catch = { en = "Your cooler is in the car: %s went into the cooler.", de = "Deine Kühlbox ist im Auto: %s ist in den Korb gekommen." },
    line_tight = { en = "Line is tight! Stop reeling until the fish calms down.", de = "Schnur spannt! Hör auf einzuholen, bis sich der Fisch beruhigt." },
    line_snapped = { en = "Line snapped! The fish got away. Reel in and try again.", de = "Schnur gerissen! Der Fisch ist weg. Schnur einholen und nochmal versuchen." },
}

-- What the mod uses right now. With "auto" these follow the game's settings
-- (read every few seconds, see refresh_game_settings); until then English / lb.
local current_lang = if LANGUAGE == "de" then "de" else "en"
local current_unit = if WEIGHT_UNIT == "kg" then "kg" else "lb"

local function tr(key: string, ...: any): string
    local entry = STRINGS[key]
    if entry == nil then
        return key
    end
    local text = if current_lang == "de" then entry.de else entry.en
    if select("#", ...) == 0 then
        return text
    end
    return string.format(text, ...)
end

local function species_name(s: Species): string
    return if current_lang == "de" then s.name else s.en
end

local function rarity_name(r: number): string
    local entry = RARITY[r]
    return if current_lang == "de" then entry.name else entry.en
end

local VERSION = "0.9.2"
local SAVE_NAME = FL.key
local STORAGE_KEY = "fischkorb"
local STORAGE_SHOPS = "fischkorb_spots"
local WALLET = 0x96F2DE61 -- PATHSET_PLAYER_CURRENCY
local FISHING_ROD = 0xCCCA787D
local NO_HANDLE = string.rep("\0", 16)

local by_model: { [string]: Species } = {}
local by_key: { [string]: Species } = {}
for _, s in SPECIES do
    by_model["0x" .. string.upper(string.sub(s.model, 3))] = s
    by_key[s.key] = s
end

type Fish = { key: string, grams: number, cooked: boolean? }
local stock: { Fish } = {}
local earned = 0

local function log(msg: string)
    vise.log("Fishing Leonida: " .. msg)
end

-- The game's hint box takes no line breaks and at most 255 bytes.
local HINT_MAX = 255

local function fit(text: string, max: number?): string
    local limit = max or HINT_MAX
    text = string.gsub(text, "%c+", " · ")
    if #text <= limit then
        return text
    end
    local cut = limit - 3
    -- don't cut in the middle of a UTF-8 character
    while cut > 0 and bit32.band(string.byte(text, cut + 1) or 0, 0xC0) == 0x80 do
        cut -= 1
    end
    return string.sub(text, 1, cut) .. "…"
end

-- Messages are short (1.4: they stayed too long and held Jason up) and X closes them.
local NOTIFY_SECONDS = 3
local last_hint: number? = nil

local function notify(title: string, body: string, seconds: number?): number?
    local secs = math.min(seconds or NOTIFY_SECONDS, 4)
    -- "(X closes)" at the end, so you know how to get rid of it
    local suffix = tr("x_closes")
    local id, err = GameUI.hint(fit(title), fit(body, HINT_MAX - #suffix) .. suffix, secs)
    if type(id) ~= "number" then
        log("hint not shown: " .. tostring(err))
        return nil
    end
    last_hint = id
    return id
end

-- Closes a hint box early (type 7 = hint box).
local function close_hint(id: number)
    pcall(vise.native.call, "HUD::_CLEAR_MESSAGE_REQUEST", "i32,i32->", 7, id)
end

-- X (Cross / A) closes the message that is showing
local function close_hint_on_cross()
    local id = last_hint
    if id == nil then
        return
    end
    if vise.input.pad_just_pressed("CROSS") then
        close_hint(id)
        last_hint = nil
    end
end

-- Opens a game list menu; with MENU_INFO_BOX also the info box above it.
type AskOpts = { title: string?, body: string?, options: { any }, on_select: (number, any) -> (), on_cancel: (() -> ())? }
-- A menu that opens right after a pick (X) in another one waits until X is let go:
-- opened at once, O did nothing there until the D-pad was pressed (Test 50).
local ask: (AskOpts) -> (boolean, string?)
local update_pending_menu: (number) -> ()
local menu_waiting: () -> boolean
do
local menu_t = 0.0
local menu_event_t = -10.0
local pending_menu: AskOpts? = nil
local pending_since = 0.0
function FL.clearPending() pending_menu=nil end
local function open_menu_now(opts: AskOpts): (boolean, string?)
    local on_select, on_cancel = opts.on_select, opts.on_cancel
    local wrapped: AskOpts = {
        title = opts.title, body = opts.body, options = opts.options,
        on_select = function(index, label)
            menu_event_t = menu_t
            on_select(index, label)
        end,
        on_cancel = function()
            menu_event_t = menu_t
            if on_cancel then
                on_cancel()
            end
        end,
    }
    if MENU_INFO_BOX then
        return GameUI.ask(wrapped :: any)
    end
    return GameUI.menu(wrapped.options, { on_select = wrapped.on_select, on_cancel = wrapped.on_cancel })
end

ask = function(opts: AskOpts): (boolean, string?)
    if menu_t - menu_event_t < 0.5 then
        pending_menu, pending_since = opts, menu_t
        return true, nil
    end
    return open_menu_now(opts)
end

-- Every tick: opens a waiting menu once the buttons of the last one are let go.
menu_waiting = function(): boolean
    return pending_menu ~= nil
end

update_pending_menu = function(dt: number)
    menu_t += dt
    local p = pending_menu
    if p == nil then
        return
    end
    local held = vise.input.pad_is_down("CROSS") or vise.input.pad_is_down("CIRCLE")
    if menu_t - menu_event_t < 0.2 or (held and menu_t - pending_since < 2) then
        return
    end
    pending_menu = nil
    if GameUI.is_menu_open() then
        return
    end
    local ok, err = open_menu_now(p)
    if not ok then
        log("menu did not open: " .. tostring(err))
    end
end
end

if not vise.native.available() then
    log("no natives on this host (offline test); nothing to do")
    return
end

-- ---------------------------------------------------------------------------
-- Prices and text
-- ---------------------------------------------------------------------------

local function size_of(s: Species, grams: number): number
    if s.max <= s.min then
        return 0.5
    end
    return math.clamp((grams / 1000 - s.min) / (s.max - s.min), 0, 1)
end

local function price_of(f: Fish): number
    local s = by_key[f.key]
    if s == nil then
        return 0
    end
    return FL.marketPrice(s.key, f.grams, size_of(s, f.grams) >= 0.9)
end

local function kg(grams: number): string
    if current_unit == "lb" then
        -- The game cuts off instead of rounding. grams is already cut to whole grams,
        -- so up to 1 g (0.035 oz) may be missing: allow for that.
        local ounces = math.floor(grams / 28.349523125 + 0.036)
        local pounds, rest = ounces // 16, ounces % 16
        if pounds == 0 then
            return tr("oz", math.max(rest, 1))
        end
        return tr("lb_oz", pounds, rest)
    end
    local text = if grams >= 10000
        then string.format("%.0f", grams / 1000)
        elseif grams >= 1000 then string.format("%.1f", grams / 1000)
        else string.format("%.2f", grams / 1000)
    if current_lang == "de" then
        text = (string.gsub(text, "%.", ","))
    end
    return text .. " kg"
end

local function is_raw(f: Fish): boolean
    return f.cooked ~= true
end

local function name_of(f: Fish): string
    local s = by_key[f.key]
    local name = if s then species_name(s) else f.key
    return if f.cooked then tr("grilled_name", name) else name
end

local function describe(f: Fish): string
    if f.cooked then
        return string.format("%s, %s", name_of(f), kg(f.grams))
    end
    local s = by_key[f.key]
    local name = name_of(f)
    local tag = ""
    if s then
        tag = if size_of(s, f.grams) >= 0.9 then tr("trophy_tag") else ""
        tag = " · " .. rarity_name(s.rarity) .. tag
    end
    return string.format("%s, %s%s · $%d", name, kg(f.grams), tag, price_of(f))
end

local function basket_value(filter: ((Fish) -> boolean)?): (number, number)
    local total, count = 0, 0
    for _, f in stock do
        if filter == nil or filter(f) then
            total += price_of(f)
            count += 1
        end
    end
    return total, count
end

-- ---------------------------------------------------------------------------
-- Saving: in the story save, otherwise in vise.storage
-- ---------------------------------------------------------------------------

-- The cooler box: where it stands and what is in it (saved with the stock).
type Shown = { e: string, slot: number, lay_at: number?, born: number, dead: boolean, fails: number, hide: boolean }
type CoolerBox = {
    x: number, y: number, z: number, h: number, fish: { Fish },
    box: string?, asked: boolean, wait: number, prompt: any, shown: { Shown }, next_slot: number,
    release: boolean, -- end the catch screen as soon as the box is there
    grounded: number, -- tries left to set the box on the ground
    mode: string, -- "ground", "taking", "carried" or "car"
    held: string?, -- the game's box in his hands that the cooler rides on
    take_from: string?, -- "ground" or "car": where it is being taken from
    take_t: number?, -- when the taking began
    car: string?, -- the car it is in
    spot: { x: number, y: number, z: number, lid: boolean, rear: number }?, -- where in that car (car space)
    car_wait: number, -- after loading a save: seconds spent looking for the car
    car_model: string?, -- the car's model, to find it again after loading a save
    shut_at: number?, -- close the trunk then
}
local cooler: CoolerBox? = nil
-- set further down: takes the box and its fish out of the world (the data stays)
local cooler_leave_world: () -> () = function() end

local save_gen: number? = nil -- nil = story save storage not available
local save_checked = false

local function encode(): string
    return FL.pack(stock,earned,cooler)
end

local function save(): boolean
    if FL.write(vise.gameui, save_gen, stock, earned, cooler) then return true end
    log("Write refused for this story. No legacy data changed.")
    return false
end

local function sync_save()
    local ok,gen,data,err=pcall(vise.gameui.save_get,SAVE_NAME)
    if not ok or type(gen)~="number" or err then return false end
    if gen==save_gen and save_checked then return FL.active end
    if FL.failedGen==gen then return false end
    if data~=nil and type(data)~="string" then return false end
    local importing=data==nil or data==""
    if importing then
        local read,g,p,e=pcall(vise.gameui.save_get,FL.importKey)
        if not read or g~=gen or e or (p~=nil and type(p)~="string") then return false end
        data=p
    end
    if data==nil or data=="" then
        local read,g,p,e=pcall(vise.gameui.save_get,FL.previous)
        if not read or g~=gen or e or (p~=nil and type(p)~="string") then return false end
        data=p
    end
    local old=data==nil or data==""
    if old then
        local read,g,p,e=pcall(vise.gameui.save_get,FL.oldKey)
        if not read or g~=gen or e then return false end
        data=p
        if data==nil and not save_checked then data=vise.storage.get(STORAGE_KEY) end
    end
    local state,why=FL.parse(data,old,by_key)
    if not state then
        FL.active=false;FL.failedGen=gen
        log("Load stopped: "..tostring(why))
        notify("Fishing Leonida","Could not read catches. Original save unchanged.")
        return false
    end
    if save_checked then FL.reset() end
    cooler_leave_world()
    cooler=nil
    if state.box then
        local b=state.box
        cooler={x=b.x,y=b.y,z=b.z,h=b.h,fish={},box=nil,asked=false,wait=0,prompt=nil,
            shown={},next_slot=0,release=false,grounded=0,mode=b.car and "car" or "ground",
            car=nil,spot=nil,car_wait=0,shut_at=nil,car_model=b.model}
    end
    stock=state.fish;earned=state.earned;FL.net=state.net;FL.sales=state.sales
    if state.net then
        log(string.format("Restored net at %.1f, %.1f / %d waiting / %d taken",
            state.net.x,state.net.y,#state.net.items,state.net.taken))
    end
    save_gen=gen;save_checked=true
    FL.active=true;FL.generation=gen;FL.blocked=false;FL.trading=false;FL.shop=nil;FL.failedGen=nil
    FL.level(state.tier)
    FL.restoreOrders(state)
    if importing and not save() then
        FL.active=false;save_checked=false
        return false
    end
    log(string.format("%s %d/%d catches, $%d earned",importing and "Imported" or "Loaded",#stock,FL.capacity,earned))
    return true
end
-- ---------------------------------------------------------------------------
-- Natives
-- ---------------------------------------------------------------------------

local function call(name: string, sig: string, ...: any): (boolean, ...any)
    return pcall(vise.native.call, name, sig, ...)
end

local function is_entity(h: any): boolean
    return type(h) == "string" and #h == 16 and h ~= NO_HANDLE and vise.native.handle_valid(h)
end

local function exists(h: string): boolean
    local ok, yes = call("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    return ok and yes == true
end

local function player(): string?
    local ok, ped = call("PLAYER::PLAYER_PED_ID", "->h")
    return if ok and is_entity(ped) then ped else nil
end

local function coords(h: string): (number?, number, number)
    local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
    if not ok or type(x) ~= "number" then
        return nil, 0, 0
    end
    return x, y, z
end

local function model_of(h: string): string?
    local ok, m = call("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
    if not ok then
        return nil
    end
    if type(m) == "string" and string.match(m, "^0[xX]%x+$") then
        local hex = string.upper(string.sub(m, 3))
        if #hex < 16 then
            hex = string.rep("0", 16 - #hex) .. hex
        end
        return "0x" .. hex
    elseif type(m) == "number" then
        return string.format("0x%016X", m)
    end
    return nil
end

local function holds_rod(ped: string): boolean
    local ok, w = call("WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", ped)
    return ok and w == FISHING_ROD
end

-- A fish in the player's hand, else a fish right next to them while they hold the rod.
local function fish_near(ped: string): (string?, Species?)
    for _, native in { "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" } do
        local ok, h = call(native, "h->h", ped)
        if ok and is_entity(h) then
            local m = model_of(h)
            if m and by_model[m] then
                return h, by_model[m]
            end
        end
    end
    if not holds_rod(ped) then
        return nil, nil
    end
    local px, py, pz = coords(ped)
    if px == nil then
        return nil, nil
    end
    local out = buffer.create(16)
    local ok, found = call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
        px, py, pz, 2.0, true, true, out, false, false, false, false)
    if ok and found == true then
        local h = buffer.readstring(out, 0, 16)
        if is_entity(h) and h ~= ped then
            local m = model_of(h)
            if m and by_model[m] then
                return h, by_model[m]
            end
        end
    end
    return nil, nil
end

local function delete_entity(h: string)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
    local b = buffer.create(16)
    buffer.writestring(b, 0, h, 16)
    call("ENTITY::DELETE_ENTITY", "buf->", b)
end

local function add_cash(delta: number): number
    local ok, balance = call("VISE::_ADD_CASH", "u32,i64->i64", WALLET, delta)
    return if ok and type(balance) == "number" then balance else -1
end

-- Wallet balance as text (adding 0 only reads it).
local function wallet_text(): string
    local balance = add_cash(0)
    return if balance >= 0 then tr("wallet", balance) else tr("wallet_unknown")
end

-- Short menu row text for a fish (stays the same for the same fish).
local function row_text(f: Fish): string
    if f.cooked then
        return string.format("%s %s", name_of(f), kg(f.grams))
    end
    return string.format("%s %s $%d", name_of(f), kg(f.grams), price_of(f))
end

-- ---------------------------------------------------------------------------
-- Keeping
-- ---------------------------------------------------------------------------

type Catch = { entity: string, species: Species, prompt: any, age: number, gone: number, manual: boolean, owner: string, generation: number?, photoUntil: number? }
local catch: Catch? = nil
local handled: { [string]: number } = {} -- fish already handled -> time
local clock = 0
local scan = 0

local function pad_combo(button: string): boolean
    return vise.input.pad_is_down(PAD_HOLD) and vise.input.pad_just_pressed(button)
end

local function end_catch()
    local c = catch
    if c and c.prompt then
        pcall(c.prompt.remove, c.prompt)
    end
    catch = nil
end

-- ---------------------------------------------------------------------------
-- Real weight from Patasnijak_FishScale.asi (host event "fish_scale:weight")
-- ---------------------------------------------------------------------------

local GRAMS_PER = { lb = 453.59237, kg = 1000, oz = 28.349523125, g = 1 }

type Reading = { grams: number, at: number, used: boolean }
local reading: Reading? = nil
-- The last kept fish whose weight was rolled, in case its reading comes late.
local last_rolled: Fish? = nil
local last_rolled_at = -math.huge
local scale_seen = false
-- After a snapped line no landed fish and no weight reading counts.
local snap_block_until = -math.huge

local function on_scale(payload: any)
    if type(payload) ~= "table" then
        return
    end
    local value = payload.value
    if type(value) ~= "number" or value ~= value or value <= 0 or value > 100000 then
        return
    end
    if clock < snap_block_until then
        log("scale: ignored, the line snapped")
        return
    end
    -- "caught" and "weighed" usually report the same catch; the first one counts.
    local r = reading
    if r ~= nil and clock - r.at < 2 then
        return
    end
    local grams = math.floor(value * (GRAMS_PER[SCALE_UNIT] or GRAMS_PER.lb) + 1e-6) -- like the catch screen: 778.7 g shows as 778 g
    if not scale_seen then
        scale_seen = true
        log("Patasnijak_FishScale.asi is talking to the stock")
    end
    log(string.format("scale: %s %.4f -> %d g", tostring(payload.native), value, grams))
    -- A fish kept moments before its reading arrived gets the real weight now,
    -- unless a new fish is already in hand (then the reading is that one's).
    local late = last_rolled
    if late ~= nil and catch == nil and clock - last_rolled_at < 10 then
        late.grams = math.max(grams, 1)
        last_rolled = nil
        save()
        log("weight corrected: " .. describe(late))
        reading = { grams = grams, at = clock, used = true }
        return
    end
    reading = { grams = grams, at = clock, used = false }
end

vise.events.on("fish_scale:weight", on_scale)

-- ---------------------------------------------------------------------------
-- Line snaps (host events "fish_line:*" from Patasnijak_FishScale.asi 1.2.0+)
-- ---------------------------------------------------------------------------

-- "<lo cell><hi cell>" as 32 hex digits -> 16-byte entity handle
local function handle_from_hex(hex: any): string?
    if type(hex) ~= "string" or #hex ~= 32 then
        return nil
    end
    local b = buffer.create(16)
    for cell = 0, 1 do
        local part = string.sub(hex, cell * 16 + 1, cell * 16 + 16)
        local high = tonumber(string.sub(part, 1, 8), 16)
        local low = tonumber(string.sub(part, 9, 16), 16)
        if high == nil or low == nil then
            return nil
        end
        buffer.writeu32(b, cell * 8, low)
        buffer.writeu32(b, cell * 8 + 4, high)
    end
    local h = buffer.tostring(b)
    return if h ~= NO_HANDLE then h else nil
end

type Line = {
    fish: string?, rod: string?, species: Species?, limit: number?,
    tension: number, top: number, fighting: boolean, warned: boolean, snapped: boolean, at: number,
}
local line: Line? = nil
local line_off_until: number? = nil
local line_off_rod: string? = nil
local line_seen = false

-- Line messages go to the subtitle line: the hint box would block the reel
-- input while it is shown.
local line_sub: number? = nil

local function line_message(text: string, ms: number)
    local ok, h = pcall(vise.subtitle.show, text, ms)
    if ok and type(h) == "number" and h ~= 0 then
        line_sub = h
    else
        log("subtitle not shown: " .. tostring(h))
    end
end

local function clear_line_message()
    if line_sub ~= nil then
        pcall(vise.subtitle.clear, line_sub)
        line_sub = nil
    end
end

local function snap_limit(species: Species?): number?
    local base = SNAP_LIMITS[LINE_SNAP]
    if base == nil then
        return nil
    end
    local factor = if species then SNAP_RARITY[species.rarity] or 1 else 1
    return base * factor
end

local function snap_line(l: Line)
    l.snapped = true
    snap_block_until = clock + 120
    log(string.format("line snapped: tension %.3f, limit %.3f, %s, method %s", l.tension, l.limit or 0,
        if l.species then l.species.en else "unknown fish", SNAP_METHOD))
    clear_line_message()
    line_message(tr("line_snapped"), 5000)
    if SNAP_METHOD == "delete_fish" or SNAP_METHOD == "delete_and_line_off" then
        if l.fish and exists(l.fish) then
            delete_entity(l.fish)
        end
    end
    if SNAP_METHOD == "line_off" or SNAP_METHOD == "delete_and_line_off" then
        if l.rod then
            call("OBJECT::_SET_FISHING_ROD_LINE_DISABLED", "h,b->", l.rod, true)
            line_off_rod, line_off_until = l.rod, clock + 2
        end
    elseif SNAP_METHOD == "stop_fishing" then
        local ped = player()
        if ped then
            call("TASK::CLEAR_PED_TASKS", "h,b,b->", ped, false, false)
        end
    end
end

vise.events.on("fish_line:hooked", function(p: any)
    if type(p) ~= "table" then
        return
    end
    if not line_seen then
        line_seen = true
        log("Patasnijak_FishScale.asi reports the line (snapping: " .. LINE_SNAP .. ")")
    end
    local fish = handle_from_hex(p.fish)
    local species: Species? = nil
    if fish then
        local m = model_of(fish)
        species = if m then by_model[m] else nil
    end
    snap_block_until = -math.huge
    line = {
        fish = fish, rod = nil, species = species, limit = snap_limit(species),
        tension = 0, top = 0, fighting = true, warned = false, snapped = false, at = clock,
    }
end)

vise.events.on("fish_line:fight", function(p: any)
    local l = line
    if l == nil or type(p) ~= "table" then
        return
    end
    l.fighting = p.on == true
    l.rod = handle_from_hex(p.rod) or l.rod
    l.at = clock
end)

vise.events.on("fish_line:tension", function(p: any)
    local l = line
    if l == nil or l.snapped or type(p) ~= "table" or type(p.value) ~= "number" then
        return
    end
    local v = p.value
    l.tension = v
    l.top = math.max(l.top, v)
    l.rod = handle_from_hex(p.rod) or l.rod
    l.at = clock
    local limit = l.limit
    if limit == nil then
        return
    end
    if v >= limit then
        snap_line(l)
    elseif v >= limit * SNAP_WARN and not l.warned then
        l.warned = true
        line_message(tr("line_tight"), 3000)
    elseif v < limit * 0.4 and l.warned then
        l.warned = false
        clear_line_message()
    end
end)

-- ---------------------------------------------------------------------------
-- Glowing lure (host event "fish_line:tackle" from Patasnijak_FishScale.asi 1.3.0+)
-- ---------------------------------------------------------------------------

local lure: string? = nil
local lure_seen = false
local glow_t = 0.0
-- what the HUD draws this frame: 0..1 screen position, pixel size, alpha
local glow_x: number? = nil
local glow_y = 0.0
local glow_px = 0.0
local glow_a = 0.0
local glow_bx, glow_by = buffer.create(4), buffer.create(4)
local glow_hidden = false
local glow_check_at = 0.0
local los_hit, los_pos, los_normal, los_entity = buffer.create(8), buffer.create(16), buffer.create(16), buffer.create(16)

vise.events.on("fish_line:tackle", function(p: any)
    if type(p) ~= "table" then
        return
    end
    lure = handle_from_hex(p.tackle)
    if lure and not lure_seen then
        lure_seen = true
        log("Patasnijak_FishScale.asi reports the lure (glow: " .. tostring(LURE_GLOW) .. ")")
    end
end)

local function lure_in_water(h: string): boolean
    local ok, yes = call("ENTITY::IS_ENTITY_IN_WATER", "h->b", h)
    return ok and yes == true
end

local function to_screen(x: number, y: number, z: number): (number?, number?)
    local ok, on = call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, glow_bx, glow_by)
    if not ok or on ~= true then
        return nil, nil
    end
    local sx, sy = buffer.readf32(glow_bx, 0), buffer.readf32(glow_by, 0)
    if sx ~= sx or sy ~= sy then
        return nil, nil
    end
    return sx, sy
end

-- Is something solid (a person, a car, a building) between the camera and the lure?
-- The dot is drawn on top of the picture, so without this it shows through Jason.
local function lure_hidden(h: string, x: number, y: number, z: number): boolean
    local ok, cx, cy, cz = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    if not ok or type(cx) ~= "number" then
        return false
    end
    local dx, dy, dz = x - cx, y - cy, z - cz
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    if len < 1 then
        return false
    end
    -- stop just before the lure, so the water and the lure itself don't count
    local k = (len - 0.4) / len
    local ok2, probe = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
        cx, cy, cz, cx + dx * k, cy + dy * k, cz + dz * k, GLOW_HIDE_FLAGS, h, 7)
    if not ok2 or type(probe) ~= "number" or probe == 0 then
        return false
    end
    buffer.writei32(los_hit, 0, 0)
    local ok3, state = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32",
        probe, los_hit, los_pos, los_normal, los_entity, false)
    return ok3 and state == 2 and buffer.readi32(los_hit, 0) ~= 0
end

local function update_glow(ped: string, dt: number)
    glow_x = nil
    local h = lure
    if not LURE_GLOW or h == nil then
        return
    end
    if not exists(h) then
        lure = nil
        return
    end
    local px, py = coords(ped)
    local lx, ly, lz = coords(h)
    if px == nil or lx == nil then
        return
    end
    local dist = math.sqrt((lx - px) ^ 2 + (ly - py) ^ 2)
    if dist < GLOW_MIN_DISTANCE or not lure_in_water(h) then
        glow_t = 0
        return
    end
    -- fade in and out, then fully dark for a moment
    glow_t = (glow_t + dt) % GLOW_PULSE
    local phase = glow_t / GLOW_PULSE
    local lit = 1 - GLOW_DARK
    local glow = if phase < lit then math.sin(phase / lit * math.pi) else 0
    if glow <= 0.02 then
        return
    end
    if GLOW_LIGHT > 0 then
        call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->",
            lx, ly, lz + 0.25, 255, 30, 20, GLOW_LIGHT_RANGE, GLOW_LIGHT * glow)
    end
    local sx, sy = to_screen(lx, ly, lz + 0.05)
    if GLOW_HIDE_BEHIND and sx ~= nil and clock >= glow_check_at then
        glow_check_at = clock + 0.1
        glow_hidden = lure_hidden(h, lx, ly, lz + 0.05)
    end
    if sx ~= nil and sy ~= nil and not (GLOW_HIDE_BEHIND and glow_hidden) then
        glow_x, glow_y = sx, sy
        glow_px = math.clamp(GLOW_SIZE * 20 / math.max(dist, 1), GLOW_MIN, GLOW_MAX)
        glow_a = glow
    end
end

pcall(vise.ui.on_hud, function()
    local x = glow_x
    if x == nil then
        return
    end
    local w, h = vise.ui.viewport_size()
    if w <= 0 or h <= 0 then
        return
    end
    local size = glow_px * 2 -- core plus halo
    vise.ui.draw_image(GLOW_IMAGE, x * w - size / 2, glow_y * h - size / 2, size, size, 1, 1, 1, glow_a)
end)

local function update_line()
    if line_off_until ~= nil and clock >= line_off_until then
        if line_off_rod then
            call("OBJECT::_SET_FISHING_ROD_LINE_DISABLED", "h,b->", line_off_rod, false)
        end
        line_off_until, line_off_rod = nil, nil
    end
    local l = line
    if l ~= nil and clock - l.at > 30 then
        if not l.snapped and l.top > 0 then
            log(string.format("line: highest tension %.3f (limit %.3f)", l.top, l.limit or 0))
        end
        line = nil
    end
end

-- A kept fish: the real weight from Patasnijak_FishScale.asi when there is a fresh
-- reading, else a rolled one.
local function make_fish(s: Species): (Fish, boolean)
    local grams: number
    local r = reading
    -- A long wait for a photo must not replace this catch's scale weight.
    local c = catch
    local maxAge = SCALE_MAX_AGE
    if c and c.manual and c.species == s then maxAge = math.max(maxAge, c.age + 2) end
    local weighed = r ~= nil and not r.used and clock - r.at <= maxAge
    if weighed and r then
        r.used = true
        grams = r.grams
        if grams < s.min * 1000 / 5 or grams > s.max * 1000 * 5 then
            log(string.format("weight %d g looks odd for %s; is SCALE_UNIT right?", grams, s.en))
        end
    else
        local roll = math.random() ^ SIZE_SKEW
        grams = math.floor((s.min + roll * (s.max - s.min)) * 1000 + 0.5)
    end
    local fish: Fish = { key = s.key, grams = math.max(grams, 1) }
    if weighed then
        last_rolled = nil
    else
        last_rolled, last_rolled_at = fish, clock
    end
    return fish, weighed
end


local function keep_fish()
    local c=catch
    if not c or not FL.valid(vise.gameui,c.generation) then return end
    if not FL.canKeep(stock) then
        if not c.manual then keepMode.auto=false;c.manual=true end
        notify("Fishing Leonida", FL.tier==0 and "Buy a fish cooler from a fish buyer first" or "Cooler full. Release this catch or make room.")
        return
    end
    local prev=reading and reading.used
    local fish,weighed=make_fish(c.species)
    table.insert(stock,fish)
    if not save() then
        table.remove(stock)
        if reading then reading.used=prev==true end
        last_rolled=nil;c.manual=true
        notify("Fishing Leonida","Save failed. Fish still in hand.")
        return
    end
    handled[c.entity]=clock
    end_catch()
    if DELETE_KEPT_FISH then delete_entity(c.entity) end
    local status=string.format("   %d / %d",#stock,FL.limit())
    if FL.order then
        local held,plan=FL.allocate(stock)
        local spec=held[fish]
        if spec then
            local have=plan[spec]
            status=status..(#have==spec.count and "   Order ready" or ("   Order "..#have.."/"..spec.count))
        end
    end
    notify("Fish cooler",describe(fish)..status)
    log("Kept "..describe(fish)..(weighed and " (weighed)" or " (estimated)"))
end

-- ---------------------------------------------------------------------------
-- Cooler box
-- ---------------------------------------------------------------------------

local COOLER_HASH = "0x8D6C48D6F5825D37" -- prop_am_coolbox_03a (closed; as wide as the game's carry box) -- vise-validate: model-hash
local ATTACH_SIG = "h,h,i32,v3,v3,b,b,b,b,i32->"
local in_cooler: { [string]: boolean } = {} -- fish entities lying in the box (no catches)

local function dist2(ax: number, ay: number, az: number, bx: number, by: number, bz: number): number
    local dx, dy, dz = ax - bx, ay - by, az - bz
    return dx * dx + dy * dy + dz * dz
end

local function delete_object(h: string)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
    call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
end

-- Lays a fish on the ice at its slot (3 per row, two rows).
local function lay_fish(c: CoolerBox, sh: Shown)
    local box = c.box
    if box == nil or not exists(sh.e) then
        return
    end
    local col, row = sh.slot % 3, math.floor(sh.slot / 3) % 2
    call("ENTITY::DETACH_ENTITY", "h,b,b->", sh.e, false, false)
    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", sh.e, false, false)
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", sh.e, not sh.hide)
    local t = FISH_TURN
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH_SIG, sh.e, box, -1,
        (col - 1) * 0.12, (row - 0.5) * 0.10, FISH_HEIGHT, t[1], t[2], t[3], false, false, false, false, 2)
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", sh.e, true)
end

-- Takes the box and the fish lying in it out of the world. The data stays.
cooler_leave_world = function()
    local c = cooler
    if c == nil then
        return
    end
    if c.prompt then
        pcall(c.prompt.remove, c.prompt)
        c.prompt = nil
    end
    for _, sh in c.shown do
        in_cooler[sh.e] = nil
        if exists(sh.e) then
            delete_entity(sh.e)
        end
    end
    c.shown = {}
    if c.box and exists(c.box) then
        delete_object(c.box)
    end
    local held = c.held
    if held and exists(held) then
        call("ENTITY::DETACH_ENTITY", "h,b,b->", held, false, false)
        delete_object(held)
    end
    c.held = nil
    if c.mode == "taking" or c.mode == "carried" then
        c.mode = "ground"
    end
    c.box, c.asked, c.wait = nil, false, 0
end

local cut_throw_at: number? = nil

-- Ends the catch screen the way "throw back" does: rod flag 32. The game then
-- lets go of the fish, and update_cooler lays it into the box.
local function release_catch(ped: string)
    local ok, rod = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", ped, 0)
    if ok and is_entity(rod) then
        call("OBJECT::_SET_FISHING_ROD_STATE_FLAGS", "h,i32,b->", rod, 32, true)
        if THROW_ANIM == "cut" then
            cut_throw_at = clock + 0.15
        end
    else
        log("cooler: no rod found to end the catch screen")
    end
end

local function ask_for_box(c: CoolerBox)
    if c.asked then
        return
    end
    -- a box still standing there (the script was reloaded) is taken over
    for _, mission in { true, false } do
        local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h",
            c.x, c.y, c.z, 0.8, COOLER_HASH, 0, mission)
        if ok and is_entity(h) and exists(h) then
            c.asked, c.wait = true, 0
            return
        end
    end
    local ok, queued = call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", COOLER_HASH, c.x, c.y, c.z, false)
    c.asked, c.wait = true, 0
    if not ok or queued == 0 then
        log("cooler: the box could not be placed (" .. tostring(queued) .. ")")
    end
end

-- set in the carrying part: puts a (re)made box back into the hands or the car
local on_box_found: (CoolerBox) -> () = function(_c) end

local function find_box(c: CoolerBox, dt: number)
    if c.box ~= nil or not c.asked then
        return
    end
    c.wait += dt
    for _, mission in { true, false } do
        local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h",
            c.x, c.y, c.z, 0.8, COOLER_HASH, 0, mission)
        if ok and is_entity(h) and model_of(h) == "0x" .. string.upper(string.sub(COOLER_HASH, 3)) then
            c.box = h
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
            -- the lid is a loose piece: keep it on (VISE 0.9.5: the lid swung open while carried)
            call("VISE::_SET_ENTITY_CAN_BREAK", "h,b->i32", h, false)
            call("ENTITY::SET_ENTITY_HEADING", "h,f32->", h, c.h)
            c.grounded = 20 -- the ground may not be loaded yet: try for a few seconds
            if c.mode ~= "ground" then
                on_box_found(c)
                return
            end
            for _, sh in c.shown do
                lay_fish(c, sh)
            end
            if c.release then
                c.release = false
                local ped = player()
                if ped then
                    release_catch(ped)
                end
            end
            return
        end
    end
    if c.wait > 8 then
        log("cooler: the box did not appear; trying again")
        c.asked = false
    end
end

local function new_cooler(ped: string): CoolerBox?
    local ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, 0.3, -COOLER_BEHIND, -0.9)
    if not ok or type(x) ~= "number" then
        return nil
    end
    local okh, heading = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    local h = if okh and type(heading) == "number" then heading else 0
    -- sideways to you (the heading may come in degrees or radians)
    h = if math.abs(h) > 6.3 then h + 90 else h + math.pi / 2
    local c: CoolerBox = { x = x, y = y, z = z, h = h, fish = {}, box = nil, asked = false, wait = 0, prompt = nil, shown = {}, next_slot = 0, release = false, grounded = 0,
        mode = "ground", car = nil, spot = nil, car_wait = 0, shut_at = nil }
    return c
end

-- Deliberately do not spawn a box under a boat or on a kayak.
-- Physical placement is requested on foot. The inventory never changes containers.
local function into_cooler(ped: string)
    if not catch or catch.owner~=ped then return end
    keep_fish()
end

local cooler_check = 0.0

local pick_up_cooler: () -> ()
local put_down_cooler: (string) -> ()
local update_carry: (CoolerBox, string, number) -> ()
local allow_gestures: (string, boolean) -> ()
local hands_full: (string) -> boolean
local recall_cooler: (CoolerBox?) -> boolean
local carry_quiet = { until_t = 0.0 } -- after each cooler action no new prompt for a moment

-- ---------------------------------------------------------------------------
-- Carrying the cooler and the car's trunk
-- ---------------------------------------------------------------------------
-- Found in game (Carry Test 0.22): the box hangs in front of the belly, turned
-- across, and the game's own arm IK reaches both hands to its handles. Any arm
-- animation of our own stops Jason from walking, the IK does not.
do
-- Found in game (Carry Test 0.29-0.41): the game's own carry system holds a box
-- with both hands and lets Jason walk with it. Its "put down box" scenario puts its
-- box straight into his hands; stopped at once, he keeps carrying it. The cooler
-- rides on that box (which is a bit smaller, so it is hidden inside). The game's own
-- square button puts it down again; the box then goes away and the cooler stands.
local IN_CAR_Z = -0.15                       -- the smaller cooler (1.4) sat 15 cm too high in a truck bed (Test 46)
local TRUNK_REACH = 2.8                       -- metres from the trunk for the prompt
local TRUNK_DOOR = 5
local SCEN_BOX_IN_HANDS = 0x3B0545B0           -- carry_putdown_box_1: starts with the box in the hands
local TAKE_WAIT = 4.0                         -- seconds the box may take to come
local ON_BOX_Z, ON_BOX_TURN = -0.05, math.pi  -- the cooler on the carried box (Carry Test 0.39)

local function signed32(n: number): number
    return if n >= 2147483648 then n - 4294967296 else n
end

hands_full = function(ped: string): boolean
    local ok, w = call("WEAPON::GET_CURRENT_PED_WEAPON_ENTITY_INDEX", "h,i32->h", ped, 0)
    return ok and is_entity(w) and exists(w)
end

local function cannot_carry(ped: string): boolean
    local ok1, veh = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false)
    local ok2, swim = call("PED::IS_PED_SWIMMING", "h->b", ped)
    local ok3, rag = call("PED::IS_PED_RAGDOLL", "h->b", ped)
    local ok4, dead = call("ENTITY::IS_ENTITY_DEAD", "h->b", ped)
    return (ok1 and veh == true) or (ok2 and swim == true) or (ok3 and rag == true) or (ok4 and dead == true)
end

allow_gestures = function(_ped: string, _on: boolean)
    -- the game's own carrying needs nothing of ours any more (kept for older callers)
end

-- The car straight ahead, else the nearest one (some parked cars are only found the first way).
local probe_hit, probe_pos, probe_normal, probe_entity = buffer.create(8), buffer.create(16), buffer.create(16), buffer.create(16)
local PROBES = { { 0, 3.5, 0.0 }, { 0, 3.5, -0.4 }, { -2.2, 2.8, -0.2 }, { 2.2, 2.8, -0.2 }, { -3.5, 0.5, -0.2 }, { 3.5, 0.5, -0.2 } }
local function car_near(ped: string): string?
    for _, pr in PROBES do
        local ok1, fx, fy, fz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, 0, 0, pr[3])
        local ok2, tx, ty, tz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, pr[1], pr[2], pr[3])
        if ok1 and ok2 and type(fx) == "number" and type(tx) == "number" then
            local okp, probe = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32",
                fx, fy, fz, tx, ty, tz, 2, ped, 7)
            if okp and type(probe) == "number" and probe ~= 0 then
                buffer.writei32(probe_hit, 0, 0)
                local okr, state = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32",
                    probe, probe_hit, probe_pos, probe_normal, probe_entity, false)
                if okr and state == 2 and buffer.readi32(probe_hit, 0) ~= 0 then
                    local e = buffer.tostring(probe_entity)
                    if is_entity(e) and exists(e) then
                        return e
                    end
                end
            end
        end
    end
    local x, y, z = coords(ped)
    if x == nil then
        return nil
    end
    for _, flags in { 70, 127 } do
        local ok, v = call("VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", x, y, z, 6.0, "0x0000000000000000", flags)
        if ok and is_entity(v) and exists(v) then
            return v
        end
    end
    return nil
end

-- Where the cooler goes in a car (car space), from the trunk hinge and the car's size.
-- nil = no trunk (no "boot" bone).
local dims_min, dims_max = buffer.create(16), buffer.create(16)
local function trunk_spot(v: string): { x: number, y: number, z: number, lid: boolean, rear: number }?
    local okb, bi = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", v, signed32(vise.joaat("boot")))
    if not okb or type(bi) ~= "number" or bi < 0 then
        return nil
    end
    local okp, wx, wy, wz = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", v, bi)
    if not okp or type(wx) ~= "number" then
        return nil
    end
    local okl, bx, by, bz = call("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", v, wx, wy, wz)
    if not okl or type(by) ~= "number" then
        return nil
    end
    local ymin: number? = nil
    local okm, model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", v)
    if okm and type(model) == "string" and call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, dims_min, dims_max) then
        local y0 = buffer.readf32(dims_min, 4)
        if y0 < -0.5 then -- a real car is longer than that
            ymin = y0
        end
    end
    if ymin ~= nil and by - ymin < 0.6 then
        -- hinge low at the back (pickup tailgate): the bed is in front of it
        return { x = 0, y = by + 0.85, z = bz + 0.20 + IN_CAR_Z, lid = false, rear = ymin + 0.30 }
    end
    -- hinge high in front (a lid): the trunk is behind it and lower
    local back = if ymin ~= nil then ymin + 0.45 else by - 0.5
    local rear = if ymin ~= nil then ymin + 0.30 else by - 0.6
    return { x = 0, y = (by + back) / 2, z = bz - 0.40 + IN_CAR_Z, lid = true, rear = rear }
end

-- How far the trunk is open (0 = shut, 1 = open). The player opens it with the game's own "Open".
local function trunk_open(v: string): boolean
    local ok, r = call("VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO", "h,i32->f32", v, TRUNK_DOOR)
    return ok and type(r) == "number" and r > 0.5
end

local function spot_world(v: string, sp: { x: number, y: number, z: number, lid: boolean, rear: number }): (number?, number, number)
    -- at the back edge of the trunk, where you stand: easy to find (Test 7: inside it was hard)
    local ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", v, sp.x, sp.rear, sp.z + 0.25)
    if ok and type(x) == "number" then
        return x, y, z
    end
    return nil, 0, 0
end

-- after each cooler action no new prompt for a moment (one press = one action)

local function drop_prompt(c: CoolerBox)
    if c.prompt then
        pcall(c.prompt.remove, c.prompt)
        c.prompt = nil
    end
end

-- The fish lying in the box are only shown on the ground; carried or in a car they are data.
local function clear_shown(c: CoolerBox)
    for _, sh in c.shown do
        in_cooler[sh.e] = nil
        if exists(sh.e) then
            delete_entity(sh.e)
        end
    end
    c.shown = {}
end

local function attach_in_car(c: CoolerBox, hide: boolean)
    local box, v, sp = c.box, c.car, c.spot
    if box == nil or v == nil or sp == nil then
        return
    end
    call("ENTITY::DETACH_ENTITY", "h,b,b->", box, false, false)
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", box, false)
    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", box, false, false)
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH_SIG, box, v, -1,
        sp.x, sp.y, sp.z, 0, 0, math.pi / 2, false, false, false, false, 2)
    -- under a closed lid it would show through: only a pickup bed shows it
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", box, not (hide and sp.lid))
end

-- the box the game holds in his hands right now (nil = none)
local function box_in_hands(ped: string): string?
    local ok, e = call("PED::_GET_FIRST_ENTITY_PED_IS_CARRYING", "h->h", ped)
    if ok and is_entity(e) and exists(e) then
        return e
    end
    return nil
end

local function in_right_hand(ped: string): string?
    local ok, e = call("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "h->h", ped)
    if ok and is_entity(e) and exists(e) then
        return e
    end
    return nil
end

local function seat_on_box(c: CoolerBox)
    local box, held = c.box, c.held
    if box == nil or held == nil then
        return
    end
    call("ENTITY::DETACH_ENTITY", "h,b,b->", box, false, false)
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", box, false)
    call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", box, true)
    call("VISE::_SET_ENTITY_CAN_BREAK", "h,b->i32", box, false)
    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", box, false, false)
    call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH_SIG, box, held, -1,
        0, 0, ON_BOX_Z, 0, 0, ON_BOX_TURN, false, false, false, false, 2)
end

local function forget_held(c: CoolerBox)
    local held = c.held
    c.held = nil
    if held and exists(held) then
        call("ENTITY::DETACH_ENTITY", "h,b,b->", held, false, false)
        delete_object(held)
    end
end

-- the cooler stands on the ground at x, y, z
local function stand_cooler(c: CoolerBox, x: number, y: number, z: number, h: number)
    c.mode = "ground"
    c.x, c.y, c.z, c.h = x, y, z, h
    local box = c.box
    if box and exists(box) then
        call("ENTITY::DETACH_ENTITY", "h,b,b->", box, false, false)
        call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", box, x, y, z, false, false, false, 0.0)
        call("ENTITY::SET_ENTITY_HEADING", "h,f32->", box, h)
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", box, true, true)
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", box, true)
        c.grounded = 20
    end
end

-- Move the existing ground cooler. Never copy a catch, empty the box or detach a stowed one.
recall_cooler = function(expected: CoolerBox?): boolean
    local c = cooler
    if c == nil or c ~= expected or FL.tier==0 then
        notify(tr("cooler_title"), tr("shop_no_cooler"))
        return false
    end
    if c.mode == "car" then
        notify(tr("cooler_title"), tr("shop_cooler_in_car", #stock))
        return false
    end
    local ped = player()
    if c.mode ~= "ground" or ped == nil or catch ~= nil or c.release or cannot_carry(ped) then
        notify(tr("cooler_title"), tr("recall_wait"))
        return false
    end
    -- Keep it in view within the 2.5 m interaction radius. Test both sides and behind.
    local px, py, pz = coords(ped)
    if px == nil then return false end
    local x, y, z = 0, 0, 0
    local found = false
    local projected = false
    local probed = false
    for _, off in ipairs({ { 0.96, 0.50 }, { -0.96, 0.50 }, { 0.25, -1.05 }, { 0, 1.10 } }) do
        local ok, tx, ty = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, off[1], off[2], 0)
        if ok and type(tx) == "number" and type(ty) == "number" and (tx-px)^2 + (ty-py)^2 < 4 then
            if not projected then
                x, y, z = tx, ty, pz - 0.68
                projected = true
            end
            local started, probe = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE",
                "v3,v3,i32,h,i32->i32", tx, ty, pz + 0.35, tx, ty, pz - 1.55, 17, ped, 7)
            if started and type(probe) == "number" and probe ~= 0 then
                buffer.writei32(los_hit, 0, 0)
                local read, status = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32",
                    probe, los_hit, los_pos, los_normal, los_entity, false)
                if read and status == 2 then
                    probed = true
                    if buffer.readi32(los_hit, 0) ~= 0 then
                        local floorZ = buffer.readf32(los_pos, 8)
                        if floorZ >= pz - 1.45 and floorZ <= pz - 0.43 and buffer.readf32(los_normal, 8) >= 0.65 then
                            x, y, z = tx, ty, floorZ + 0.14
                            found = true
                            break
                        end
                    end
                end
            end
        end
    end
    if not projected or (probed and not found) then
        notify(tr("cooler_title"), tr("recall_ground"))
        return false
    end
    -- If a spawn is already queued, let it resolve before issuing another.
    if c.box == nil and c.asked and c.wait < 8 then
        notify(tr("cooler_title"), tr("recall_pending"))
        return false
    end
    drop_prompt(c)
    clear_shown(c)
    local old = c.box
    if old and exists(old) then
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", old, false)
        stand_cooler(c, x, y, z, c.h)
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", old, true)
    else
        c.box, c.asked, c.wait = nil, false, 0
        c.x, c.y, c.z = x, y, z
        ask_for_box(c)
    end
    carry_quiet.until_t = clock + 0.45
    save()
    local msg = "recall_loading"
    if c.box then msg = "recall_ready" end
    notify(tr("cooler_title"), tr(msg, #stock))
    log(string.format("cooler recall: %d fish at %.2f %.2f %.2f (%s)", #stock, x, y, z, msg))
    return true
end

local function heading_deg(h: string): number
    local ok, v = call("ENTITY::GET_ENTITY_HEADING", "h->f32", h)
    return if ok and type(v) == "number" then v else 0
end

-- Our "carry cooler": the game's scenario puts its box into his hands (see update_carry).
local function start_taking(c: CoolerBox, ped: string, from: string)
    drop_prompt(c)
    clear_shown(c)
    c.take_from, c.take_t = from, clock
    c.mode = "taking"
    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->",
        ped, SCEN_BOX_IN_HANDS, -1, true, 0, heading_deg(ped), false)
end

pick_up_cooler = function()
    carry_quiet.until_t = clock + 1.0
    local c, ped = cooler, player()
    if c == nil or ped == nil or c.box == nil or c.mode ~= "ground" or hands_full(ped) or cannot_carry(ped) then
        return
    end
    start_taking(c, ped, "ground")
    log(string.format("cooler: taking it (%d fish)", #stock))
end

-- Our own put-down (key or controller): the game lets go of its box, update_carry does the rest.
put_down_cooler = function(ped: string)
    carry_quiet.until_t = clock + 1.0
    local c = cooler
    if c == nil or c.mode ~= "carried" then
        return
    end
    local held = c.held
    if held and exists(held) then
        call("PED::DETACH_CARRIABLE_ENTITY", "h,b,b->", held, false, false)
    end
    log("cooler: put down (own button)")
end

-- the box is no longer in his hands: the cooler stands where the box went down
local function let_go(c: CoolerBox, ped: string)
    local held = c.held
    local x, y, z = nil, 0, 0
    if held and exists(held) then
        local ok, bx, by, bz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", held, true)
        if ok and type(bx) == "number" then
            x, y, z = bx, by, bz
        end
    end
    local px, py, pz = coords(ped)
    if x == nil or (px and dist2(x :: number, y, z, px, py, pz) > 4 * 4) then
        -- no sensible place from the box: in front of his feet
        local ok, fx, fy, fz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, 0, 0.75, -0.9)
        if ok and type(fx) == "number" then
            x, y, z = fx, fy, fz
        end
    end
    forget_held(c)
    if x == nil then
        x, y, z = c.x, c.y, c.z
    end
    stand_cooler(c, x :: number, y, z, heading_deg(ped) + 90)
    save()
    log("cooler: put down")
end

local function load_into_car(ped: string, v: string)
    carry_quiet.until_t = clock + 1.0
    local c = cooler
    if c == nil or c.mode ~= "carried" then
        return
    end
    local sp = trunk_spot(v)
    if sp == nil then
        notify(tr("cooler_title"), tr("cooler_no_trunk"))
        return
    end
    drop_prompt(c)
    c.mode, c.car, c.spot, c.car_wait = "car", v, sp, 0
    c.car_model = model_of(v)
    call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", v, true, true) -- the car stays while the cooler is in it
    attach_in_car(c, false)
    local held = c.held
    if held and exists(held) then
        call("PED::DETACH_CARRIABLE_ENTITY", "h,b,b->", held, false, false)
    end
    forget_held(c)
    local cx, cy, cz = coords(v)
    if cx then
        c.x, c.y, c.z = cx, cy, cz
    end
    save()
    log(string.format("cooler: into the car (%s, %d fish)", if sp.lid then "trunk lid" else "tailgate", #stock))
end

local function take_out_of_car()
    carry_quiet.until_t = clock + 1.0
    local c, ped = cooler, player()
    if c == nil or ped == nil or c.mode ~= "car" or c.box == nil or hands_full(ped) then
        return
    end
    start_taking(c, ped, "car")
    log("cooler: taking it out of the car")
end

on_box_found = function(c: CoolerBox)
    if c.mode == "car" then
        attach_in_car(c, true)
    elseif c.mode == "carried" and c.held and exists(c.held :: string) then
        seat_on_box(c)
    end
end

-- An empty carried cooler: Jason puts it away (Test 8: he still held it after selling everything).

local carry_check = 0.0
local car_seek = 0.0
local car_saved_at: { x: number, y: number }? = nil

-- The car with the cooler is gone (or not found after loading): the cooler and
-- all its fish stand behind Jason instead.
local function cooler_out_of_lost_car(c: CoolerBox, ped: string)
    cooler_leave_world()
    local m = new_cooler(ped)
    if m then
        c.x, c.y, c.z, c.h = m.x, m.y, m.z, m.h
    end
    c.mode, c.car, c.spot, c.car_wait = "ground", nil, nil, 0
    save()
    notify(tr("cooler_title"), tr("cooler_car_gone", #stock))
end
local near_car: string? = nil
local unload_reach = false

local function trunk_key(): boolean
    return vise.input.pad_just_pressed(TRUNK_KEYS.pad) or vise.input.just_pressed(TRUNK_KEYS.key)
end

-- Runs instead of the ground part of update_cooler while the box is taken, carried or in a car.
update_carry = function(c: CoolerBox, ped: string, dt: number)
    if c.shut_at ~= nil and clock >= c.shut_at then
        c.shut_at = nil
        local v = c.car
        if v and exists(v) then
            call("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", v, TRUNK_DOOR, false)
            if c.mode == "car" then
                attach_in_car(c, true)
            end
        end
    end
    if c.mode == "taking" then
        local e = box_in_hands(ped)
        if e then
            -- stop the scenario before it puts the box down: he keeps carrying it
            call("TASK::CLEAR_PED_TASKS", "h,b,b->", ped, false, false)
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", e, true, true)
            c.held = e
            c.mode = "carried"
            if c.take_from == "car" then
                c.car, c.spot = nil, nil
                save()
            end
            seat_on_box(c)
            log(string.format("cooler: carried (box in the hands after %.2f s)", clock - (c.take_t or clock)))
        elseif clock - (c.take_t or clock) > TAKE_WAIT then
            call("TASK::CLEAR_PED_TASKS", "h,b,b->", ped, false, false)
            c.mode = if c.take_from == "car" then "car" else "ground"
            log("cooler: the game gave no box to carry")
        end
        return
    end
    if c.mode == "carried" then
        local box, held = c.box, c.held
        if box == nil or not exists(box) then
            -- the cooler went missing: a new one is put down where we stand
            forget_held(c)
            c.mode, c.box, c.asked, c.wait = "ground", nil, false, 0
            local x, y, z = coords(ped)
            if x then
                c.x, c.y, c.z = x, y, z - 0.9
            end
            return
        end
        local carrying = held ~= nil and box_in_hands(ped) == held
        local putting_down = held ~= nil and not carrying and in_right_hand(ped) == held
        if not carrying and not putting_down then
            let_go(c, ped)
            return
        end
        -- the game sometimes lets go of what hangs on its box: put the cooler back on it
        local oka, att = call("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", box, held)
        if oka and att ~= true then
            seat_on_box(c)
        end
        if putting_down then
            return
        end
        if cannot_carry(ped) or hands_full(ped) then
            put_down_cooler(ped)
            return
        end
        local x, y, z = coords(ped)
        if x then
            c.x, c.y, c.z = x, y, z
        end
        local at_car = near_car
        if at_car and trunk_key() and clock >= carry_quiet.until_t and not GameUI.is_menu_open() then
            load_into_car(ped, at_car)
            return
        end
        -- a car's trunk in front of you: "load cooler"
        carry_check -= dt
        if carry_check <= 0 then
            carry_check = 0.3
            local v = car_near(ped)
            local sp = if v then trunk_spot(v) else nil
            local reach = false
            if v and sp then
                local tx, ty, tz = spot_world(v, sp)
                reach = tx ~= nil and dist2(tx, ty, tz, x or 0, y, z) < TRUNK_REACH * TRUNK_REACH
                reach = reach and clock >= carry_quiet.until_t and trunk_open(v :: string)
                if reach and (v ~= near_car or c.prompt == nil or not c.prompt:exists()) then
                    drop_prompt(c)
                    local car = v
                    c.prompt = GameUI.prompt_at(tx :: number, ty, tz + 0.3, tr("cooler_load_prompt"), function()
                        local p = player()
                        if p then
                            load_into_car(p, car)
                        end
                    end)
                end
            end
            if not reach then
                drop_prompt(c)
            end
            if reach and near_car == nil then
                line_message(tr("trunk_load_line"), 3000)
            end
            near_car = if reach then v else nil
        end
        return
    end
    -- in a car
    local v = c.car
    if v == nil then
        -- after loading a save: find the car again (Test 49: the cooler stayed invisible)
        car_seek -= dt
        if car_seek > 0 then
            return
        end
        car_seek = 0.5
        local px, py, pz = coords(ped)
        local near = px ~= nil and dist2(c.x, c.y, c.z, px, py, pz) <= 60 * 60
        local found: string? = nil
        local how = ""
        -- the car Jason drove last, if it is the same model (it may stand elsewhere now)
        for _, name in { "PLAYER::GET_PLAYERS_LAST_VEHICLE", "VEHICLE::GET_LAST_DRIVEN_VEHICLE" } do
            local ok, h = call(name, "->h")
            if ok and is_entity(h) and exists(h) then
                local same = if c.car_model then model_of(h) == c.car_model else true -- (a save from before: no model)
                local hx, hy, hz = coords(h)
                local here = hx ~= nil and dist2(c.x, c.y, c.z, hx, hy, hz) <= 10 * 10
                if same or here then
                    found, how = h, "last driven"
                    break
                end
            end
        end
        if found == nil and px and c.car_model then
            -- the same model close to Jason (after loading, his car often stands next to him)
            for _, flags in { 70, 127 } do
                local ok, h = call("VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", px, py, pz, 25.0, "0x0000000000000000", flags)
                if ok and is_entity(h) and exists(h) and model_of(h) == c.car_model then
                    found, how = h, "same model nearby"
                    break
                end
            end
        end
        if found == nil and near then
            for _, flags in { 70, 127 } do
                local ok, h = call("VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", c.x, c.y, c.z, 4.0, "0x0000000000000000", flags)
                if ok and is_entity(h) and exists(h) and (c.car_model == nil or model_of(h) == c.car_model) then
                    found, how = h, "where it stood"
                    break
                end
            end
        end
        local sp = if found then trunk_spot(found) else nil
        if found and sp then
            c.car, c.spot, c.car_wait = found, sp, 0
            c.car_model = model_of(found)
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", found, true, true)
            log("cooler: car from the save found (" .. how .. ")")
        else
            -- not found within 15 s (near or far): it stands behind Jason, so it never stays
            -- invisible with its fish (Test 56)
            c.car_wait += 0.5
            if c.car_wait > 15 then
                -- no car there: the cooler with all its fish stands behind Jason (none get lost)
                cooler_out_of_lost_car(c, ped)
                log(string.format("cooler: car from the save not found, the cooler (%d fish) is behind you", #stock))
            end
        end
        return
    end
    if not exists(v) then
        -- gone for a moment while a save loads: wait 2 s before believing it
        c.car_wait += dt
        if c.car_wait < 2 then
            return
        end
        cooler_out_of_lost_car(c, ped)
        log(string.format("cooler: the car is gone, the cooler (%d fish) is behind you", #stock))
        return
    end
    c.car_wait = 0
    local cx, cy, cz = coords(v)
    if cx then
        c.x, c.y, c.z = cx, cy, cz
        local last = car_saved_at
        if last == nil or (cx - last.x) ^ 2 + (cy - last.y) ^ 2 > 50 * 50 then
            car_saved_at = { x = cx, y = cy }
            save()
        end
    end
    local box = c.box
    if box == nil then
        -- (again) in the world: the box is made next to the car and put in
        if not c.asked then
            local sp = c.spot
            if sp then
                local tx, ty, tz = spot_world(v, sp)
                if tx then
                    c.x, c.y, c.z = tx, ty, tz
                end
            end
            ask_for_box(c)
        end
        find_box(c, dt)
        return
    end
    -- "take out cooler" at the trunk, on foot and with free hands
    if unload_reach and trunk_key() and clock >= carry_quiet.until_t and not GameUI.is_menu_open() then
        unload_reach = false
        take_out_of_car()
        return
    end
    carry_check -= dt
    if carry_check > 0 then
        return
    end
    carry_check = 0.3
    local sp = c.spot
    if sp and sp.lid then
        -- under a closed lid it would show through
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", box, trunk_open(v))
    end
    local px, py, pz = coords(ped)
    local reach = false
    if sp and px then
        local tx, ty, tz = spot_world(v, sp)
        reach = tx ~= nil and dist2(tx, ty, tz, px, py, pz) < TRUNK_REACH * TRUNK_REACH and not cannot_carry(ped)
            and not hands_full(ped)
            and clock >= carry_quiet.until_t and trunk_open(v)
        if reach and (c.prompt == nil or not c.prompt:exists()) then
            c.prompt = GameUI.prompt_at(tx :: number, ty, tz + 0.3, tr("cooler_unload_prompt"), take_out_of_car)
        end
    end
    if not reach then
        drop_prompt(c)
    end
    if reach and not unload_reach then
        line_message(tr("trunk_unload_line"), 3000)
    end
    unload_reach = reach
end
FL.cannotCarry=cannot_carry
end

-- At the cooler, interact opens a little menu: carry it, or take fish out into the stock.
function FL.bring()
    local ped=player()
    if not ped or FL.tier==0 or not FL.valid(vise.gameui,save_gen) or catch or FL.cannotCarry(ped) or hands_full(ped) or vise.story.is_mission_active()~=false then
        notify("Fish cooler","Stand on dry ground with free hands")
        return
    end
    local ok,wet=call("ENTITY::IS_ENTITY_IN_WATER","h->b",ped)
    if not ok or wet~=false then return notify("Fish cooler","Move to dry ground") end
    local fresh=cooler==nil
    if fresh then cooler=new_cooler(ped) end
    if not cooler then return notify("Fish cooler","No safe spot") end
    if not recall_cooler(cooler) and fresh then cooler_leave_world();cooler=nil end
end

local function open_cooler_menu()
    local c=cooler
    if not c or c.mode~="ground" or GameUI.is_menu_open() then return end
    carry_quiet.until_t=clock+1
    ask({options={"Carry fish cooler","View catches","Cancel"},on_select=function(i)
        if c~=cooler or c.mode~="ground" then return end
        if i==1 then pick_up_cooler() elseif i==2 then FL.inventory() end
    end})
end

local function update_cooler(ped: string, dt: number)
    if cut_throw_at ~= nil and clock >= cut_throw_at then
        cut_throw_at = nil
        call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
        log("cooler: throw-back animation cut")
    end
    local c = cooler
    if c == nil then
        return
    end
    if c.mode ~= "ground" then
        update_carry(c, ped, dt)
        return
    end
    local px, py, pz = coords(ped)
    if px == nil then
        return
    end
    local d2 = dist2(c.x, c.y, c.z, px, py, pz)
    -- in the world only while you are around
    if d2 > COOLER_KEEP_RANGE * COOLER_KEEP_RANGE then
        if c.box or c.asked then
            cooler_leave_world()
        end
        return
    end
    if c.box == nil and not c.asked and d2 < (COOLER_KEEP_RANGE * 0.8) ^ 2 then
        ask_for_box(c)
    end
    find_box(c, dt)
    local box = c.box
    if box == nil then
        return
    end
    -- "take the cooler" next to the box
    local near = d2 < 2.5 * 2.5 and not (COOLER_CARRY and hands_full(ped))
    local live = c.prompt ~= nil and c.prompt:exists()
    if near and not live and clock >= carry_quiet.until_t then
        c.prompt = GameUI.prompt_at(c.x,c.y,c.z+0.6,"Fish cooler",open_cooler_menu)
    elseif not near and c.prompt ~= nil then
        pcall(c.prompt.remove, c.prompt)
        c.prompt = nil
    end
    -- the game takes a released fish out of the box: it comes back, dead and still
    cooler_check -= dt
    if cooler_check > 0 then
        return
    end
    cooler_check = 0.25
    if not exists(box) then
        log("cooler: the box was gone; placing it again")
        c.box, c.asked, c.wait = nil, false, 0
        return
    end
    if c.grounded > 0 then
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", box, false)
        local okg, on_ground = call("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", box, false, false)
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", box, true)
        c.grounded = if okg and on_ground == true then 0 else c.grounded - 1
        if c.grounded == 0 then
            local okc, bx, by, bz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", box, true)
            if okc and type(bx) == "number" then
                c.x, c.y, c.z = bx, by, bz
            end
            for _, sh in c.shown do
                lay_fish(c, sh)
            end
        end
    end
    for _, sh in c.shown do
        if sh.lay_at ~= nil then
            if clock >= sh.lay_at and sh.hide and sh.dead then
                -- this kind goes under the ice: the fish is kept as data only
                sh.lay_at = nil
                in_cooler[sh.e] = nil
                handled[sh.e] = clock
                if exists(sh.e) then
                    delete_entity(sh.e)
                end
                sh.e = NO_HANDLE
                log("cooler: fish put under the ice")
            elseif clock >= sh.lay_at then
                sh.lay_at = nil
                lay_fish(c, sh)
                if sh.fails == 0 then
                    log("cooler: fish laid on the ice")
                end
            end
        elseif exists(sh.e) then
            local ok, held = call("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", sh.e, box)
            local loose = ok and held ~= true
            if not sh.dead and (loose or clock - sh.born > 2.5) then
                -- a dead fish lies still; it is laid in again once it stops moving
                call("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", sh.e, 0,
                    "0x0000000000000000", "0x0000000000000000", false, false)
                sh.dead = true
                sh.lay_at = clock + 1.2
                log("cooler: fish laid to rest" .. (if loose then " (the game took it out)" else ""))
            elseif loose then
                sh.fails += 1
                if sh.fails == 3 then
                    log("cooler: the fish does not stay in the box; it is only kept as data")
                end
                if sh.fails <= 12 then
                    sh.lay_at = clock + 0.3
                end
            else
                sh.fails = 0
            end
        end
    end
end

-- Passive text only. Keep the native lower-right action area free.
pcall(vise.ui.on_hud, function()
    local c = catch
    if not c or not c.manual or c.gone > 0 or c.age < .45 or clock < (c.photoUntil or 0)
        or GameUI.is_menu_open() or menu_waiting() then return end
    local w, h = vise.ui.viewport_size()
    if w < 320 or h < 200 then return end
    local text=tr("keep_pad_hint")
    if not vise.input.pad_connected() then text=tr("keep_key_hint", KEY_KEEP) end
    if FL.tier==0 then text="Fish cooler required to keep a catch"
    elseif #stock>=FL.limit() then text="Fish cooler full" end
    local width = #text * 9
    if vise.ui.measure_text then
        local ok, measured = pcall(vise.ui.measure_text, text)
        if ok and type(measured) == "number" and measured > 0 then width = measured end
    end
    local x, y = math.max(8, math.floor((w - width) / 2)), math.floor(h * .865)
    vise.ui.draw_text(x-1,y-1,text,0,0,0,.95)
    vise.ui.draw_text(x+1,y+1,text,0,0,0,.95)
    vise.ui.draw_text(x,y,text,1,1,1,1)
end)

local function start_catch(ped: string,entity: string,species: Species)
    cut_throw_at=nil
    if cooler then cooler.release=false end
    catch={entity=entity,species=species,prompt=nil,age=0,gone=0,
        manual=not keepMode.auto or not FL.canKeep(stock),owner=ped,generation=save_gen}
    log("Landed "..species.en)
end

local function update_catch(ped: string, dt: number)
    local c = catch
    if c == nil then
        return
    end
    if c.owner ~= ped or c.generation ~= save_gen then
        end_catch()
        return
    end
    c.age += dt
    -- Gone (released, thrown back) or too far from the player?
    local still_here = exists(c.entity)
    if still_here then
        local px, py, pz = coords(ped)
        local fx, fy, fz = coords(c.entity)
        if px == nil or fx == nil then
            still_here = false
        else
            local dx, dy, dz = fx - px, fy - py, fz - pz
            still_here = dx * dx + dy * dy + dz * dz < 4.0 * 4.0
        end
    end
    c.gone = if still_here then 0 else c.gone + dt
    if still_here then
        local keep = vise.input.just_pressed(KEY_KEEP) or pad_combo(PAD_BASKET)
        if c.manual or vise.input.pad_is_down("CROSS") or vise.input.pad_is_down("CIRCLE") then
            c.manual=true
            if vise.input.pad_is_down("CROSS") then
                c.photoUntil = clock + 1.5
                return
            end
            local release = vise.input.pad_just_pressed("CIRCLE")
            if (not release and not keep) or clock < (c.photoUntil or 0)
                or GameUI.is_menu_open() or menu_waiting() then return end
            local ok, phone = call("PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", "h,b->b", ped, true)
            if ok and phone then return end
            if release then
                -- GTA receives Circle directly. Never touch the entity, rod, tasks or save here.
                handled[c.entity] = clock
                if reading then reading.used = true end
                end_catch()
                log("native throw back: " .. c.species.en)
                return
            end
            if vise.input.pad_is_down("CIRCLE") then return end
            -- Recheck the same catch at the moment of the keep request.
            local h, species = fish_near(ped)
            if h ~= c.entity or species ~= c.species then return end
        elseif not keep and not (COOLER and c.age >= keepMode.seconds) then
            return
        end
        if not c.manual then
            if GameUI.is_menu_open() or menu_waiting() or vise.story.is_mission_active()~=false then return end
            local good,phone=call("PED::IS_PED_RUNNING_MOBILE_PHONE_TASK","h,b->b",ped,true)
            if not good or phone then return end
            local h,species=fish_near(ped)
            if h~=c.entity or species~=c.species then return end
        end
        if COOLER then
            into_cooler(ped)
        else
            keep_fish()
        end
        return
    end
    -- Wait as long as the fish is in hand; stop only once it is really gone.
    if c.gone > 1.0 then
        handled[c.entity] = clock
        end_catch()
    end
end

-- ---------------------------------------------------------------------------
-- Selling
-- ---------------------------------------------------------------------------

-- Spots: "sell" = fish buyer, "cook" = grill spot
type Shop = {
    name: string, kind: string, x: number, y: number, z: number,
    venue: string?, area: string?, prompt: any, poiId: number?, nextMarker: number?, markerFails: number?, own: boolean?,
    curbX: number?, curbY: number?, curbZ: number?,
    temp: boolean?, -- "Grill here": for now only, not saved
    -- a grill spot's covered grill and coal bag (1.4)
    lid: string?, lid_t: number?, lid_failed: boolean?,
    tx: number?, ty: number?, -- the grill's front looks at this point (where you stood)
    lh: number?, -- the heading orient() gave the covered grill
    coal: string?, coal_t: number?, coal_at: { x: number, y: number, z: number }?,
}
local shops: { Shop } = {}

local function own_name(kind: string): string
    return if kind == "cook" then tr("own_cook") else tr("own_sell")
end

local function load_own_spots()
    local text = vise.storage.get(STORAGE_SHOPS)
    if type(text) ~= "string" then
        return
    end
    for _, entry in string.split(text, ";") do
        -- "c,x,y,z[,fx,fy]" = grill spot (its front looks at fx,fy); "s,x,y,z" or "x,y,z"
        -- (older version) = fish buyer
        local k, x, y, z, rest = string.match(entry, "^(%a?),?(%-?[%d.]+),(%-?[%d.]+),(%-?[%d.]+)(.*)$")
        if x then
            local kind = if k == "c" then "cook" else "sell"
            local fx, fy = string.match(rest or "", "^,(%-?[%d.]+),(%-?[%d.]+)$")
            table.insert(shops, { name = FL.venues[k] or own_name(kind), venue=FL.venues[k] and k or nil, kind = kind, x = tonumber(x) :: number,
                y = tonumber(y) :: number, z = tonumber(z) :: number, prompt = nil, own = true,
                tx = tonumber(fx), ty = tonumber(fy) })
        end
    end
end

local function save_own_spots()
    local parts = {}
    for _, s in shops do
        if s.own then
            local h = if s.kind == "cook" and s.tx and s.ty then string.format(",%.2f,%.2f", s.tx, s.ty) else ""
            table.insert(parts, string.format("%s,%.2f,%.2f,%.2f%s", if s.kind == "cook" then "c" else (s.venue or "s"), s.x, s.y, s.z, h))
        end
    end
    vise.storage.set(STORAGE_SHOPS, table.concat(parts, ";"))
end

for _, s in SHOPS do
    table.insert(shops, { name = s.name, kind = "sell", x = s.x, y = s.y, z = s.z, prompt = nil })
end
for _, s in COOK_SPOTS do
    table.insert(shops, { name = s.name, kind = "cook", x = s.x, y = s.y, z = s.z, prompt = nil })
end
load_own_spots()
for _, s in ipairs(FL.storefronts()) do
    table.insert(shops,s)
end

function FL.near(shop)
    local ped=player()
    if not ped or not shop or (shop~=FL.display and not table.find(shops,shop)) or vise.story.is_mission_active()~=false then return false end
    local x,y,z=coords(ped)
    if shop.kind=="display" then return FL.displayValid(shop,ped,x,y,z) end
    return x~=nil and FL.inRange(shop,x,y,z,SHOP_PROMPT_RANGE) and (not shop.area or FL.onFoot(ped))
end
function FL.atCounter()
    return FL.valid(vise.gameui,FL.customerGen) and FL.customer==player() and FL.near(FL.shop)
end

local function pick_fish(title: string, body: string, list: { Fish }, last_row: string, on_pick: (Fish) -> (), on_leave: (() -> ())?, on_back: (() -> ())?)
    table.sort(list, function(a, b)
        local pa, pb = price_of(a), price_of(b)
        if pa ~= pb then
            return pa > pb
        end
        return a.grams > b.grams
    end)
    local function page(start)
        local choices,shown={},{}
        for i=start,math.min(start+7,#list) do
            table.insert(choices,row_text(list[i]))
            table.insert(shown,list[i])
        end
        local more,prev=0,0
        if start+8<=#list then table.insert(choices,"Next catches");more=#choices end
        if start>1 then table.insert(choices,"Previous catches");prev=#choices end
        table.insert(choices,last_row)
        ask({title=title,body=fit(body),options=choices,on_cancel=on_back or on_leave,
            on_select=function(index)
                if shown[index] then on_pick(shown[index])
                elseif index==more then page(start+8)
                elseif index==prev then page(start-8)
                elseif on_leave then on_leave() end
            end})
    end
    page(1)
end

local function is_common(f: Fish): boolean
    local s = by_key[f.key]
    return s ~= nil and s.rarity == 1 and is_raw(f)
end

function FL.counterQuote(shop)
    if not shop or not FL.buyer(shop) then return end
    local q=FL.market.demand(shop,FL.market.day(FL.marketStamp()))
    if not q then return end
    local result=FL.market.quote(q,stock,price_of)
    result.order,result.sales,result.gen,result.player=FL.jobs,FL.sales,save_gen,player()
    result.stock,result.count=stock,#stock
    return result
end

local function sell_fish(list,what,shown)
    local shop=FL.shop
    local function current()
        return shop==FL.shop and FL.atCounter() and FL.buyer(shop)
    end
    if not current() then return false end
    local now=FL.counterQuote(shop)
    if not shown or not now or shown.q.shop~=shop or shown.q.day~=now.q.day
        or shown.order~=FL.jobs or shown.sales~=FL.sales or shown.gen~=save_gen or shown.player~=player()
        or shown.stock~=stock or shown.count~=#stock then
        notify("Fish buyer","Market changed. Reopen the counter.")
        return false
    end
    local left,total,sales=FL.market.prepare(now,stock,list)
    if not left then
        notify("Fish buyer","Catch or demand changed. Reopen the counter.")
        return false
    end
    for _,fish in ipairs(list) do
        if shown.unit[fish]~=now.unit[fish] then
            notify("Fish buyer","Price changed. Reopen the counter.")
            return false
        end
    end
    local ok,result=FL.trade(total,add_cash,function()
        return current() and FL.market.day(FL.marketStamp())==now.q.day
            and FL.write(vise.gameui,save_gen,left,earned+total,cooler,nil,nil,sales)
    end,current)
    if not ok then notify("Fish buyer",tostring(result));return false end
    stock=left;earned=earned+total;FL.sales=sales
    if what~="single" then notify(shop.name,"Sold "..#list.." fish for $"..total.." / "..#stock.." left") end
    log(string.format("Sold %d for $%d at %s",#list,total,shop.name))
    return true
end

local open_shop
local open_sell_menu

-- Physical counter menus only render option rows. Keep the quoted dollar
-- amount visible in every sale row, including when the hint box is off.
local function counter_page(shop,mode,start,message)
    if FL.shop~=shop or not FL.atCounter() then return end
    local offer=FL.counterQuote(shop)
    if not offer then return end
    local q=offer.q
    local rows,actions={},{}
    local function back() open_sell_menu(shop) end
    local function add(text,fn)
        if fn then rows[#rows+1]=text;actions[#rows]=fn
        else rows[#rows+1]={text=text,enabled=false} end
    end
    local individual=mode=="single"
    local items=individual and offer.all or FL.market.lineKeys(q)
    if #items==0 and individual then
        if message then notify(shop.name,message) end
        return back()
    end
    if start>#items then start=math.max(1,start-7) end
    add(message or (individual and "Select a fish" or ("Demand / "..FL.market.limitText(q))))
    if q.unlimited and not individual then add("All raw species / 85% of market") end
    for i=start,math.min(#items,start+6) do
        local item=items[i]
        if individual then
            local value=offer.unit[item]
            add(name_of(item).."  "..kg(item.grams).."  $"..value,function()
                if sell_fish({item},"single",offer) then
                    counter_page(shop,mode,start,"Sold "..name_of(item).." for $"..value)
                end
            end)
        else
            add(FL.market.wanted(q,item,name_of({key=item,grams=1})))
        end
    end
    if start+7<=#items then add("Next",function() counter_page(shop,mode,start+7) end) end
    if start>1 then add("Previous",function() counter_page(shop,mode,start-7) end) end
    add("Back",back)
    ask({title=shop.name,options=rows,on_cancel=back,on_select=function(i)
        if actions[i] then actions[i]() end
    end})
end

open_sell_menu = function(shop)
    if FL.shop~=shop or not FL.atCounter() then return end
    local offer=FL.counterQuote(shop)
    if not offer then return end
    local q=offer.q
    local rows,actions={},{}
    local function add(text,fn)
        if fn then rows[#rows+1]=text;actions[#rows]=fn
        else rows[#rows+1]={text=text,enabled=false} end
    end
    local function back() open_shop(shop) end
    add(q.label.."  "..q.pct.."% / "..FL.market.limitText(q))
    if q.special then add(FL.market.wanted(q,q.special,name_of({key=q.special,grams=1}))) end
    if offer.held>0 then add(offer.held.." reserved for your order") end
    if offer.total>0 then
        add("Sell eligible catch   "..#offer.list.." fish   $"..offer.total,function()
            sell_fish(offer.list,"eligible",offer)
        end)
        add("Select individual fish",function() counter_page(shop,"single",1) end)
        local common,total={},0
        for _,fish in ipairs(offer.list) do
            if is_common(fish) then common[#common+1]=fish;total=total+offer.unit[fish] end
        end
        if #common>0 and #common<#offer.list then
            add("Sell common   "..#common.." fish   $"..total,function() sell_fish(common,"common",offer) end)
        end
    elseif not q.unlimited and q.left==0 then add("Sold out until 5 AM")
    else add("No eligible fresh fish") end
    add("View remaining demand",function() counter_page(shop,"demand",1) end)
    add("Back",back)
    ask({title=shop.name,options=rows,on_cancel=back,on_select=function(i)
        if FL.shop==shop and FL.atCounter() and actions[i] then actions[i]() end
    end})
end


open_shop = function(shop: Shop)
    if GameUI.is_menu_open() or not FL.near(shop) or catch then return end
    FL.customer=player();FL.customerGen=save_gen;FL.shop=shop
    local n=FL.tier+1
    local offer=FL.counterQuote(shop)
    local rows={}
    local sell,buy,grill,orders=-1,-1,-1,-1
    if shop.kind=="display" or FL.meeting(shop) then
        table.insert(rows,{text="Fishing gear",enabled=false})
    elseif offer then
        local label="View demand"
        if offer.total>0 then label=string.format("Sell fish    %d eligible    $%d",#offer.list,offer.total)
        elseif not offer.q.unlimited and offer.q.left==0 then label="Sold out until 5 AM / View demand" end
        table.insert(rows,label);sell=#rows
    else table.insert(rows,{text="Market unavailable",enabled=false}) end
    if FL.sizes[n] and not FL.dual(shop) and not shop.venue then
        local action=FL.tier==0 and "Buy" or "Upgrade"
        table.insert(rows,string.format("%s %s cooler    %d fish    $%d",action,FL.names[n],FL.sizes[n],FL.prices[n]))
        buy=#rows
    end
    if FL.dual(shop) then
        table.insert(rows,"Start grill");grill=#rows
    end
    local here=FL.atSite(shop)
    if FL.tier>0 and (FL.buyer(shop) or (FL.meeting(shop) and #here>0)) then
        local text="Special orders"
        if #here>1 then text="Local orders    "..#here
        elseif #here==1 then
            local job=here[1]
            local chosen,total=FL.quote(job.spec,stock,price_of)
            text=(total and FL.windowNow(job,shop)) and ("Deliver order    $"..total) or ("Active order    "..#chosen.."/"..job.spec.count)
        end
        table.insert(rows,text)
        orders=#rows
    end
    table.insert(rows,"Cancel")
    ask({title=shop.name,options=rows,on_select=function(i)
        if FL.shop~=shop or not FL.atCounter() then return end
        if i==sell then open_sell_menu(shop)
        elseif i==orders then FL.counterOrders(shop,function() open_shop(shop) end)
        elseif i==grill then FL.grill(shop)
        elseif i==buy and n==FL.tier+1 then
            ask({options={string.format("Confirm %s cooler   $%d",FL.names[n],FL.prices[n]),"Cancel"},
                on_cancel=function() open_shop(shop) end,
                on_select=function(j)
                    if j~=1 or FL.shop~=shop or not FL.atCounter() then return end
                    local ok,msg=FL.buy(n,add_cash,save,FL.atCounter)
                    if ok then
                        log("Purchased "..FL.names[n].." cooler")
                        notify("Fishing Leonida",FL.names[n].." cooler ready. "..FL.capacity.." fish capacity.")
                    else notify("Fishing Leonida",tostring(msg)) end
                end})
        end
    end})
end

-- ---------------------------------------------------------------------------
-- Grilling, eating, nausea
-- ---------------------------------------------------------------------------

-- What the character is doing: grilling, eating or vomiting (a game scenario).
type Action = { kind: string, ends: number, x: number, y: number, z: number, fish: { Fish }, start_at: number? }
local action: Action? = nil
local basket_menu: () -> ()
local sick_at: number? = nil     -- when the nausea starts
local sick_until: number? = nil  -- when it ends
local vomited = false
local raw_confirm_until = 0

local function in_vehicle(ped: string): boolean
    local ok, yes = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false)
    return ok and yes == true
end

local function swimming(ped: string): boolean
    local ok, yes = call("PED::IS_PED_SWIMMING", "h->b", ped)
    return ok and yes == true
end

local function on_foot(ped: string): boolean
    return not in_vehicle(ped) and not swimming(ped)
end
FL.onFoot=on_foot

local function play_scenario(ped: string, scenario: number, heading: number?)
    local ok, h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
    if heading == nil then
        heading = if ok and type(h) == "number" then h else 0.0
    end
    call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
    call("TASK::TASK_START_SCENARIO_IN_PLACE_HASH", "h,u32,i32,b,u32,f32,b->",
        ped, scenario, -1, true, 0, heading, false)
end

local function stop_scenario(ped: string)
    -- (CLEAR_PED_TASKS left the grilling going on after the grill was shut, Test 24/28)
    call("TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h,b,b->", ped, false, false)
end

local function health(ped: string): (number?, number)
    local ok1, hp = call("ENTITY::GET_ENTITY_HEALTH", "h->i32", ped)
    local ok2, max = call("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", ped, false)
    if not ok1 or not ok2 or type(hp) ~= "number" or type(max) ~= "number" or max <= 0 then
        return nil, 0
    end
    return hp, max
end

local function set_health(ped: string, hp: number)
    call("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", ped, math.floor(hp),
        "0x0000000000000000", "0x0000000000000000", false, false)
end

-- Health in % of max that this fish restores.
local function heal_percent(f: Fish): number
    local pct = math.clamp(HEAL_BASE + HEAL_PER_SQRT_KG * math.sqrt(f.grams / 1000), HEAL_BASE, HEAL_MAX)
    return if f.cooked then pct else pct * RAW_HEAL_FACTOR
end

local function remove_fish(f: Fish)
    for i, other in stock do
        if other == f then
            table.remove(stock, i)
            return
        end
    end
end

local function busy(): boolean
    return action ~= nil
end

-- 1.4: grilling for real (Grill Test 0.11). At every grill spot (and where you say
-- "Grill here") a covered gas grill stands, a bag of charcoal beside it. At the grill,
-- interact ("START GRILL") lets you pick the fish; the cover comes off (the open grill
-- takes its place), Jason steps in front of it and cooks with the game's own "flat-top
-- meat" scenario, and the fish lie on the grate: made as peds (a fish is an animal in
-- the game), put on the grate at once, killed there and rolled onto their side.
local grill_show_start: (string, { Fish }, Shop?) -> ()
local cook_scenario_heading: () -> number?

local grill_show_stop: () -> ()
local grill_show_update: () -> ()
local spot_grills_update: (string) -> ()
local spot_grill_remove: (Shop) -> ()
do
local GRILL_OPEN = "0xB60B26AE0328AAEC"  -- prop_am_bbq_08a (lid open) -- vise-validate: model-hash
local GRILL_SHUT = "0xB966D8C6DBBAA916"  -- prop_am_bbq_08b (covered) -- vise-validate: model-hash
local COAL_BAG = "0x7771A82575EA2ED3"    -- prop_am_charcoal_bbq_fireking_01a -- vise-validate: model-hash
local FADE = 0.6                         -- seconds for the cover to come off / go back on
-- Which way is front (the knobs) on both grill models: +1 = their +Y. Headings are not
-- worked out by formula any more (Tests 15-22 turned round and round): orient() tries
-- the possible headings and keeps the one whose front really points at the target.
local FRONT = -1 -- (Test 23: with +1 both grills showed you their back)
local place_jason = false -- step Jason up to the open grill when it appears
local open_heading: number? = nil
-- The cooking scenario ignores the heading it is given (Test 29: A/B/C all alike) and
-- shifts Jason a bit to his right: so he steps in this far to his left of the middle.
local JASON_SIDE = -0.1 -- (Test 31, standing straight: -0.45 was too far left)
-- Jason's heading: the open grill's (whose -Y front looks at him, so he looks along its
-- +Y) + JASON_TURN. Turning him to face the grill's middle skewed him (Test 28-30).
local JASON_TURN = 0
local GRILL_DIST = 0.6                   -- Jason stands this far in front (Grill Test 0.7: 1/4)
local GRATE_Z = 0.95                     -- the grate, above the grill's foot
local FISH_ROLL = { 0, math.pi / 2, math.pi / 2 } -- on its side (Grill Test 0.11: 1/3)
local GRILL_SHOW_MAX = 3                 -- fish on the grate at most
-- shown on the grate: Yellowtail Snapper (Test 43; the mackerel was too long for three)
local GRILL_FISH = "0x16F688DD327AB1AF" -- vise-validate: model-hash
-- where they lie (grill frame; y > 0 = towards the back, z above the grate)
-- A triangle as drawn in Test 38: one at the back in the middle, two in front left and
-- right. (A mackerel was too long for it, Test 39-42: a shorter fish is shown.)
local GRATE_SLOTS = {
    { x = 0, y = 0.1, z = 0, rz = math.pi / 2 },      -- back, middle (lay right in Test 38)
    { x = -0.2, y = -0.03, z = 0, rz = math.pi / 2 },  -- front left (Test 43: 4 cm more to the left)
    { x = 0.12, y = -0.03, z = 0, rz = math.pi / 2 },  -- front right
}
local GRILL_LOAD = 60.0                  -- the covered grill stands while you are this close
local NO_ONE = string.rep("\0", 16)

type Show = {
    grill: string?, lid: string?,
    want: { x: number, y: number, z: number, tx: number, ty: number, t: number }?,
    models: { string }, fish: { string }, fish_t: number, fade_t: number?,
}
local show: Show? = nil
-- after grilling: the open grill fades out, the cover fades back in
local closing: { grill: string?, lid: string?, t: number }? = nil

local function alpha(h: string?, a: number)
    if h and exists(h) then
        call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, math.clamp(math.floor(a), 0, 255), false)
    end
end

local function find_object(model: string, x: number, y: number, z: number, r: number): string?
    local ok, h = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", x, y, z, r, model, 0, false)
    if ok and is_entity(h) and exists(h) then
        return h
    end
    return nil
end

local function remove(h: string?)
    if h and exists(h) then
        call("ENTITY::DETACH_ENTITY", "h,b,b->", h, false, false)
        delete_entity(h)
        if exists(h) then
            delete_object(h) -- objects: the old grill stayed after a reload (Test 28)
        end
    end
end

-- grills and coal bags left over at a spot (e.g. from before a reload)
local function clear_leftovers(x: number, y: number, z: number)
    for _, model in { GRILL_SHUT, GRILL_OPEN, COAL_BAG } do
        for _ = 1, 4 do
            local old = find_object(model, x, y, z, 2.5)
            if old == nil then
                break
            end
            remove(old)
        end
    end
end

-- the grill's front (its +Y) turned towards the point px, py (radians, like the game)
-- Turns e so that its local axis (0, axis, 0) points at tx, ty. Checked on the entity
-- itself, so it does not matter how the game counts headings.
local function orient(e: string, tx: number, ty: number, axis: number): number?
    local ok, ex, ey = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)
    if not ok or type(ex) ~= "number" then
        return nil
    end
    local dx, dy = tx - ex, ty - ey
    local dl = math.sqrt(dx * dx + dy * dy)
    if dl < 0.01 then
        return nil
    end
    local base = math.atan2(-dx, dy)
    local best, best_h = -2, base
    for _, h in { base, -base, base + math.pi, math.pi - base } do
        call("ENTITY::SET_ENTITY_HEADING", "h,f32->", e, h)
        local oko, ox, oy = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, 0, axis, 0)
        if oko and type(ox) == "number" then
            local vx, vy = ox - ex, oy - ey
            local vl = math.sqrt(vx * vx + vy * vy)
            local dot = if vl > 0 then (vx * dx + vy * dy) / (vl * dl) else -2
            if dot > best then
                best, best_h = dot, h
            end
        end
    end
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", e, best_h)
    return best_h
end

-- Covered grills at the grill spots near you; gone again when you are far away.
spot_grills_update = function(ped: string)
    local px, py, pz = coords(ped)
    if px == nil then
        return
    end
    for _, sp in shops do
        if sp.kind == "cook" then
            local d2 = (sp.x - px) ^ 2 + (sp.y - py) ^ 2
            if d2 < GRILL_LOAD * GRILL_LOAD then
                if sp.tx == nil then
                    sp.tx, sp.ty = px, py -- a fixed spot: it looks at where you come from
                end
                if sp.lid == nil and sp.lid_t == nil and not sp.lid_failed then
                    clear_leftovers(sp.x, sp.y, sp.z)
                    call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", GRILL_SHUT, sp.x, sp.y, sp.z, false)
                    sp.lid_t = clock
                elseif sp.lid == nil and sp.lid_t then
                    local g = find_object(GRILL_SHUT, sp.x, sp.y, sp.z, 3.0)
                    if g then
                        sp.lid, sp.lid_t = g, nil
                        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", g, true, true)
                        call("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", g, false, false)
                        sp.lh = orient(g, sp.tx :: number, sp.ty :: number, FRONT)
                        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", g, true)
                        -- the coal bag at the grill's side (Jason's right when he cooks)
                        local okc, cx, cy, cz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", g, -0.8 * FRONT, 0.0, 0)
                        if okc and type(cx) == "number" then
                            call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", COAL_BAG, cx, cy, cz, false)
                            sp.coal_t = clock
                            sp.coal_at = { x = cx, y = cy, z = cz }
                        end
                    elseif clock - sp.lid_t > 6 then
                        sp.lid_t, sp.lid_failed = nil, true
                        log("grill: no covered grill at " .. sp.name)
                    end
                end
                local ca = sp.coal_at
                if ca and sp.coal == nil and sp.coal_t then
                    local c = find_object(COAL_BAG, ca.x, ca.y, ca.z, 2.0)
                    if c then
                        sp.coal, sp.coal_t = c, nil
                        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", c, true, true)
                        call("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", c, false, false)
                        orient(c, sp.tx :: number, sp.ty :: number, 1)
                    elseif clock - sp.coal_t > 6 then
                        sp.coal_t = nil
                    end
                end
            elseif d2 > (GRILL_LOAD + 20) ^ 2 and (sp.lid or sp.coal) then
                spot_grill_remove(sp)
            end
        end
    end
end

spot_grill_remove = function(sp: Shop)
    remove(sp.lid)
    remove(sp.coal)
    sp.lid, sp.coal, sp.lid_t, sp.coal_t, sp.coal_at, sp.lh = nil, nil, nil, nil, nil, nil
end

grill_show_start = function(ped: string, fish: { Fish }, spot: Shop?)
    grill_show_stop()
    place_jason = false
    open_heading = nil
    -- always the same fish on the grate, whatever was caught: a big barracuda or a
    -- colourful parrotfish looked silly there (Test 40)
    local models = {}
    for _ = 1, math.min(#fish, GRILL_SHOW_MAX) do
        table.insert(models, GRILL_FISH)
    end
    local lid = if spot then spot.lid else nil
    local x, y, z, tx, ty
    if lid and exists(lid) and spot and spot.tx and spot.ty then
        -- the cover comes off: the open grill takes the covered one's place, same front
        local ok
        ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", lid, true)
        if not ok or type(x) ~= "number" then
            return
        end
        tx, ty = spot.tx, spot.ty
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", lid, false, false)
        -- Jason steps up to the OPEN grill once it stands (grill_show_update): the
        -- covered model is built differently, measuring from it put him at the side (Test 27)
        place_jason = true
    else
        -- no covered grill (it did not come): the open one right in front of Jason
        local ok
        ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", ped, 0, GRILL_DIST, -0.95)
        if not ok or type(x) ~= "number" then
            return
        end
        tx, ty = coords(ped)
        lid = nil
    end
    show = { want = { x = x, y = y, z = z, tx = tx or x, ty = ty or y, t = clock }, lid = lid, models = models, fish = {}, fish_t = 0 }
    -- (no covered grill: Jason stays as he stands)
    call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", GRILL_OPEN, x, y, z, false)
end

cook_scenario_heading = function(): number?
    return nil -- (ignored by the scenario anyway)
end

grill_show_stop = function()
    local sh = show
    show = nil
    if sh == nil then
        return
    end
    for _, f in sh.fish do
        remove(f)
    end
    local cl = closing
    if cl then
        remove(cl.grill)
    end
    -- the cover goes back on (faded in), the open grill fades out
    closing = { grill = sh.grill, lid = sh.lid, t = clock }
    local lid = sh.lid
    if lid and exists(lid) then
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", lid, true)
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", lid, true, true)
        alpha(lid, 0)
    end
end

-- the next fish: made as a ped above the grill, then found and put on the grate
local function next_fish(sh: Show, g: string)
    local n = #sh.fish
    local model = sh.models[n + 1]
    if model == nil then
        return
    end
    local _, gx, gy, gz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", g, true)
    if type(gx) ~= "number" then
        return
    end
    if sh.fish_t == 0 then
        call("VISE::_CREATE_PED", "u64,v3,f32->i32", model, gx, gy, gz + 1.2, 0.0)
        sh.fish_t = clock
        return
    end
    local out = buffer.create(16)
    local ok, found = call("PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
        gx, gy, gz + 1.2, 1.5, true, true, out, false, false, false, false)
    local f = if ok and found == true then buffer.readstring(out, 0, 16) else nil
    local taken = f == nil or f == NO_ONE or f == player()
    for _, e in sh.fish do
        taken = taken or e == f
    end
    if not taken and f and exists(f) then
        sh.fish_t = 0
        table.insert(sh.fish, f)
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", f, true, true)
        call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", f, false, false)
        call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", f, true)
        -- two rows on the grate (front and back), the third on the rack above at the
        -- back (Test 36: three in a line hung over the edge)
        local slot = if #sh.models == 1 then { x = 0, y = 0, z = 0, rz = FISH_ROLL[3] } else (GRATE_SLOTS[n + 1] or GRATE_SLOTS[1])
        call("ENTITY::ATTACH_ENTITY_TO_ENTITY", ATTACH_SIG, f, g, -1,
            slot.x, slot.y * -FRONT, GRATE_Z + slot.z, FISH_ROLL[1], FISH_ROLL[2], slot.rz, false, false, false, false, 2)
        call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", f, true)
        call("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", f, 0, NO_ONE, false, false)
    elseif clock - sh.fish_t > 4 then
        log("grill: a fish for the grate did not come")
        table.remove(sh.models, n + 1)
        sh.fish_t = 0
    end
end

grill_show_update = function()
    local cl = closing
    if cl then
        local k = math.min(1, (clock - cl.t) / FADE)
        alpha(cl.grill, 255 * (1 - k))
        alpha(cl.lid, 255 * k)
        if k >= 1 then
            remove(cl.grill)
            local lid = cl.lid
            if lid and exists(lid) then
                call("ENTITY::RESET_ENTITY_ALPHA", "h->", lid)
            end
            closing = nil
        end
    end
    local sh = show
    if sh == nil then
        return
    end
    -- the cover comes off: open grill fades in, cover fades out
    local ft = sh.fade_t
    if ft then
        local k = math.min(1, (clock - ft) / FADE)
        alpha(sh.grill, 255 * k)
        alpha(sh.lid, 255 * (1 - k))
        if k >= 1 then
            sh.fade_t = nil
            local g = sh.grill
            if g and exists(g) then
                call("ENTITY::RESET_ENTITY_ALPHA", "h->", g)
            end
            local lid = sh.lid
            if lid and exists(lid) then
                call("ENTITY::SET_ENTITY_VISIBLE", "h,b->", lid, false)
            end
        end
    end
    local w = sh.want
    if w then
        local g = find_object(GRILL_OPEN, w.x, w.y, w.z, 2.0)
        if g then
            sh.grill = g
            sh.want = nil
            call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", g, true, true)
            call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", g, w.x, w.y, w.z, false, false, false, 0.0)
            call("OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h,b,b->b", g, false, false)
            open_heading = orient(g, w.tx, w.ty, FRONT) -- front to where Jason stands
            call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", g, true)
            local ped = player()
            if place_jason and ped then
                place_jason = false
                -- in front of the knobs, then the game turns him to face the grill
                local okp, jx, jy, jz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", g, JASON_SIDE, GRILL_DIST * FRONT, 1.0)
                if okp and type(jx) == "number" then
                    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, jx, jy, jz, false, false, false, 0.0)
                    local oh = open_heading
                    if oh then
                        call("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, oh + JASON_TURN)
                    else
                        call("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", ped, g, 900, 0.0, 0.0, 0.0)
                    end
                    local a = action
                    if a then
                        -- cook once he has turned; "walked away" counts from here
                        a.start_at = clock + 1.0
                        a.x, a.y, a.z = jx, jy, jz
                    end
                    log("grill: Jason steps up to the grill")
                end
            end
            if sh.lid then
                alpha(g, 0)
                sh.fade_t = clock
            end
        elseif clock - w.t > 6 then
            sh.want = nil
            log("grill: the open grill did not come")
        end
    end
    local g = sh.grill
    if g == nil or not exists(g) then
        return
    end
    if #sh.fish < #sh.models then
        next_fish(sh, g)
    end
    -- a warm glow under the grate
    local ok, x, y, z = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", g, 0, 0, GRATE_Z - 0.1)
    if ok and type(x) == "number" then
        call("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", x, y, z, 255, 90, 20, 1.2, 6.0)
    end
end
end

local function start_action(ped: string, kind: string, seconds: number, fish: { Fish }, scenario: number, spot: Shop?)
    local x, y, z = coords(ped)
    if x == nil then
        return
    end
    action = { kind = kind, ends = clock + seconds, x = x, y = y, z = z, fish = fish }
    if kind == "cook" then
        -- the grill comes first; the scenario needs a moment to load (Grill Test 0.3)
        call("STREAMING::_REQUEST_SCENARIO_TYPE_FOR_PED", "h,u32,i32,i32->i32", ped, scenario, 0, 0)
        grill_show_start(ped, fish, spot)
        local a = action :: Action
        a.start_at = clock + 1.0
        -- Jason may have stepped up to the grill: "walked away" counts from there
        local nx, ny, nz = coords(ped)
        if nx then
            a.x, a.y, a.z = nx, ny, nz
        end
        return
    end
    play_scenario(ped, scenario)
end

local function raw_fish_sorted(): { Fish }
    local list = {}
    for _, f in stock do
        if is_raw(f) then
            table.insert(list, f)
        end
    end
    table.sort(list, function(a, b)
        return a.grams < b.grams
    end)
    return list
end

-- Local Rolling Home extension. Never lend a fish from the sale cooler.
-- No serialized fish copies or direct save writes in the RV script.
do
    local snapshot = nil
    local sequence = 0
    local function camp_grill(command, ped, ticket, index)
        -- Campfire only. This receipt is finalized while the confirmed sandwich
        -- is in hand. Validate the same raw fish by identity, never by row alone.
        if command == "camp_take" or command == "camp_check" then
            local t = snapshot
            if not t or not t.camp or not t.start or t.id ~= ticket or t.ped ~= ped or player() ~= ped
                or t.selected ~= index or not save_checked or save_gen ~= t.gen or clock < t.start
                or clock - t.start > 32 or vise.story.is_mission_active() ~= false or busy() or catch ~= nil
                or not on_foot(ped) then return false, "Campfire order expired" end
            local f = t.raw[index]
            local pos = f and table.find(stock, f)
            if not pos or not is_raw(f) then return false, "Catch unavailable" end
            local gen, _, err = vise.gameui.save_get(SAVE_NAME)
            if gen ~= t.gen or err then return false, "Cooler save changed" end
            if command == "camp_check" then return true end
            snapshot = nil
            table.remove(stock, pos)
            local ok, saved = pcall(function() return vise.gameui.save_set(SAVE_NAME, gen, encode()) end)
            if not ok or saved ~= true then
                table.insert(stock, pos, f)
                return false, "Fish not saved"
            end
            log("Rolling Home campfire served one fish: " .. f.key)
            return true
        end
        if not save_checked or save_gen == nil or player() ~= ped or not on_foot(ped)
            or vise.story.is_mission_active() ~= false or busy() or menu_waiting()
            or GameUI.is_menu_open() or hands_full(ped) or catch ~= nil then
            return false, "Finish fishing and put the rod away"
        end
        if cooler and (cooler.mode == "carried" or cooler.mode == "taking") then
            return false, "Set the fish cooler down first"
        end
        local gen, _, err = vise.gameui.save_get(SAVE_NAME)
        if gen ~= save_gen or err then return false, "Wait for Fishing Leonida to load" end
        if command == "list" or command == "camp_list" then
            local raw = raw_fish_sorted()
            snapshot = nil
            if #raw == 0 then return false, "No raw fish in your cooler" end
            local rows = {}
            for _, f in ipairs(raw) do
                local label = name_of(f) .. "  " .. kg(f.grams)
                table.insert(rows, (label:gsub("[%c|]", " ")))
            end
            sequence = sequence + 1
            local id = tostring(gen) .. "/" .. tostring(clock) .. "/" .. tostring(sequence)
            snapshot = {id=id, ped=ped, gen=gen, raw=raw, at=clock, camp=command=="camp_list"}
            return id, table.concat(rows, "|")
        end
        local t = snapshot
        if not t or t.ped ~= ped or t.gen ~= gen or t.id ~= ticket or clock < t.at or clock-t.at > 90
            or type(index) ~= "number" or index%1 ~= 0 then return false, "Choose your fish again" end
        local f = t.raw[index]
        if not f or not table.find(stock, f) or not is_raw(f) then
            return false, "That fish is no longer available"
        end
        if command == "select" then
            if t.selected then return false, "Choose your fish again" end
            t.selected, t.start = index, clock
            return true
        end
        if t.camp or command ~= "finish" or t.selected ~= index or clock-t.start > 18 then
            return false, "Grill selection expired"
        end
        snapshot = nil
        local previous = f.cooked
        f.cooked = true
        local ok, saved = pcall(function() return vise.gameui.save_set(SAVE_NAME, gen, encode()) end)
        if not ok or saved ~= true then
            f.cooked = previous
            return false, "Fish not saved. Check your cooler"
        end
        log("Rolling Home grilled one fish: " .. f.key)
        return true
    end
    if vise.exports and vise.exports.provide then
        vise.exports.provide("rolling_home.fish.v1", camp_grill)
    end
end

local open_grill: (Shop) -> ()
open_grill = function(spot: Shop)
    if GameUI.is_menu_open() or busy() then
        return
    end
    -- only the stock's fish are grilled: the cooler keeps its fish for selling (Test 59)
    local raw = raw_fish_sorted()
    if #raw == 0 then
        notify(spot.name, if #stock == 0
            then tr("no_fish")
            else tr("all_grilled"))
        return
    end
    local ped = player()
    if ped == nil or not on_foot(ped) then
        return
    end
    local cb = cooler
    if cb and (cb.mode == "carried" or cb.mode == "taking") then
        notify(spot.name, tr("cooler_put_down_first"))
        return
    end
    if hands_full(ped) then
        -- nobody grills with a rod in hand (Test 19: putting it away for you did not work)
        notify(spot.name, tr("grill_rod_away"))
        return
    end
    local ok, err = ask({
        title = spot.name,
        body = fit(tr("grill_body",
            #raw, describe(raw[1]), describe(raw[#raw]))),
        options = { tr("row_pick"), tr("row_grill_small"), tr("row_grill_big"), tr("row_grill_all"), tr("row_cancel") },
        on_select = function(index)
            local function grill(chosen: { Fish })
                local p = player()
                if p == nil then
                    return
                end
                -- only fish still in the stock (the cooler's may have gone back in the meantime)
                local fish: { Fish } = {}
                for _, f in chosen do
                    if table.find(stock, f) then
                        table.insert(fish, f)
                    end
                end
                if #fish == 0 then
                    log("grill: the chosen fish are no longer in the stock")
                    return
                end
                local seconds = COOK_SECONDS + COOK_SECONDS_EXTRA * (#fish - 1)
                start_action(p, "cook", seconds, fish, SCENARIO_COOK, spot)
                -- (no message: you see the fish on the grill; Test 34)
                log(string.format("grilling: %d fish, %d s", #fish, seconds))
            end
            if index == 1 then
                pick_fish(spot.name, tr("which_grill"), table.clone(raw), tr("row_cancel"), function(f)
                    grill({ f })
                end, nil, function()
                    open_grill(spot) -- O: back to the grill menu
                end)
            elseif index == 2 then
                grill({ raw[1] })
            elseif index == 3 then
                grill({ raw[#raw] })
            elseif index == 4 then
                grill(raw)
            end
        end,
    })
    if not ok then
        log("grill menu did not open: " .. tostring(err))
    end
end

-- Which fish gets eaten: grilled first, namely the smallest one that fills
-- the missing health (else the biggest). Raw: the smallest.
local function pick_food(missing_pct: number): (Fish?, boolean)
    local cooked = {}
    for _, f in stock do
        if f.cooked then
            table.insert(cooked, f)
        end
    end
    if #cooked > 0 then
        table.sort(cooked, function(a, b)
            return a.grams < b.grams
        end)
        for _, f in cooked do
            if heal_percent(f) >= missing_pct then
                return f, true
            end
        end
        return cooked[#cooked], true
    end
    local raw = raw_fish_sorted()
    return raw[1], false
end

local function try_eat(ped: string)
    if busy() or GameUI.is_menu_open() then
        return
    end
    -- only from the stock, and not while carrying the cooler (Test 60)
    local cb = cooler
    if cb and (cb.mode == "carried" or cb.mode == "taking") then
        notify(tr("eat_title"), tr("cooler_put_down_first"))
        return
    end
    if not on_foot(ped) then
        notify(tr("eat_title"), tr("on_foot_only"))
        return
    end
    local hp, max = health(ped)
    if hp == nil then
        log("health not readable")
        return
    end
    if hp >= max then
        notify(tr("eat_title"), tr("full_health"))
        return
    end
    local missing_pct = (max - hp) / max * 100
    local fish, cooked = pick_food(missing_pct)
    if fish == nil then
        notify(tr("eat_title"), tr("no_fish"))
        return
    end
    if not cooked and clock > raw_confirm_until then
        raw_confirm_until = clock + RAW_CONFIRM_SECONDS
        notify(tr("raw_title"), tr("raw_confirm", name_of(fish)), RAW_CONFIRM_SECONDS)
        return
    end
    raw_confirm_until = 0
    start_action(ped, "eat", EAT_SECONDS, { fish }, SCENARIO_EAT)
end

-- From the stock (L1 + D-pad down): eat a fish of your choice, also at full health,
-- or throw one away (Test 33: a stock full of grilled fish could not be emptied).
local function basket_eat_pick()
    if busy() or #stock == 0 then
        return
    end
    local cb = cooler
    if cb and (cb.mode == "carried" or cb.mode == "taking") then
        notify(tr("eat_title"), tr("cooler_put_down_first"))
        return
    end
    pick_fish(tr("eat_title"), tr("which_eat"), table.clone(stock), tr("row_cancel"), function(f)
        local ped = player()
        if ped == nil or busy() then
            return
        end
        if not on_foot(ped) then
            notify(tr("eat_title"), tr("on_foot_only"))
            return
        end
        raw_confirm_until = 0
        start_action(ped, "eat", EAT_SECONDS, { f }, SCENARIO_EAT)
        log("eat from the stock: " .. name_of(f))
    end, nil, function()
        basket_menu() -- O: back to the stock menu
    end)
end

-- No timers or popups while fishing. All order actions start from a menu.
do
    local function valid(p,g)
        return p and player()==p and save_gen==g and not catch and FL.tier>0
            and not busy() and vise.story.is_mission_active()==false and FL.valid(vise.gameui,g)
    end
    -- A release changes the same save as a sale. The screen never removes
    -- anything from the live list until the full replacement has been saved.
    local catches=require("fishing_leonida/catches")(FL)
    local function releaseSelected(p,g,v)
        if not valid(p,g) or FL.trading or FL.blocked then return false,"Release canceled" end
        local keep=v.remaining(stock)
        if not keep then return false,"Catch changed. Review again" end
        if not FL.write(vise.gameui,g,keep,earned,cooler) then return false,"Save failed. Fish kept" end
        stock=keep
        log("Released "..v.count.." cooler fish")
        return true
    end
    function FL.releaseMenu(browse)
        local p,g=player(),save_gen
        if not valid(p,g) then return end
        local v=catches.visit(stock,name_of,price_of)
        local list={}
        for _,group in ipairs(v.groups) do
            if browse or #group.free>0 then list[#list+1]=group end
        end
        local function page(start)
            local rows,actions={},{}
            local function add(label,cb) rows[#rows+1]=label;actions[#rows]=cb end
            local function again() page(start) end
            for i=start,math.min(start+6,#list) do
                local group=list[i]
                local function amounts()
                    local options,counts={},{}
                    for _,n in ipairs({1,5,10,#group.free}) do
                        if n<=#group.free and n~=counts[#counts] then
                            counts[#counts+1]=n
                            options[#options+1]="Release "..n.."   /   "..kg(group.free[n].grams).." or less"
                        end
                    end
                    options[#options+1]="Back"
                    ask({title=group.name,body="Smallest first. Reserved and cooked fish stay.",options=options,on_cancel=again,on_select=function(j)
                        local n=counts[j]
                        if not n then return again() end
                        for k,q in ipairs(group.free) do v.mark(q,k<=n) end
                        ask({title="Release "..n.." x "..group.name.."?",body="$"..v.value.." market value. No payout.",
                            options={"Keep fish","Confirm release"},on_cancel=amounts,on_select=function(k)
                                if k~=2 then return amounts() end
                                local ok,why=releaseSelected(p,g,v)
                                notify("Fish cooler",ok and (n.." released") or why)
                            end})
                    end})
                end
                if browse then
                    add(group.name.."   /   "..#group.items.." fish   $"..group.value,function()
                        local items={}
                        for _,item in ipairs(group.items) do items[#items+1]=item.fish end
                        pick_fish(group.name,group.reserved.." reserved for orders",items,"Back",function(fish)
                            notify("Catch details",describe(fish))
                        end,again,again)
                    end)
                else add(group.name.."   /   "..#group.free.." available",amounts) end
            end
            if #list==0 then rows[1]={text="No unreserved fresh fish",enabled=false} end
            if start+7<=#list then add("Next species",function() page(start+7) end) end
            if start>1 then add("Previous species",function() page(start-7) end) end
            add("Back",basket_menu)
            ask({title=browse and "View catches" or "Release fish",options=rows,on_cancel=basket_menu,on_select=function(i)
                if actions[i] and valid(p,g) then actions[i]() end
            end})
        end
        page(1)
    end

    local function destination(order)
        for _,shop in ipairs(shops) do
            if FL.handoff(shop) and FL.site(shop)==order.site then return shop end
        end
    end
    local function label(spec)
        local name=spec.key=="any" and "Any fresh fish" or name_of({key=spec.key,grams=spec.grams})
        local text=spec.count.." x "..name
        if spec.grams>0 then
            local minimum=kg(spec.grams)
            if current_unit=="lb" then
                local ounces=math.ceil(spec.grams/28.349523125)
                minimum=string.format("%d lb %d oz",math.floor(ounces/16),ounces%16)
            end
            text=text.."   "..minimum.."+"
        end
        return text
    end
    local function lead(spec)
        local area=FL.areas[spec.key]
        if area then return "Try around "..area end
    end
    local function info(rows,text)
        rows[#rows+1]={text=text,enabled=false}
    end
    local function stamp()
        local function read(name)
            local ok,x=pcall(vise.native.call,name,"->i32")
            if ok then return x end
        end
        local y=read("CLOCK::GET_CLOCK_YEAR")
        local m=read("CLOCK::GET_CLOCK_MONTH")
        local d=read("CLOCK::GET_CLOCK_DAY_OF_MONTH")
        local h=read("CLOCK::GET_CLOCK_HOURS")
        local n=read("CLOCK::GET_CLOCK_MINUTES")
        if d~=read("CLOCK::GET_CLOCK_DAY_OF_MONTH") then return end
        return FL.minutes(y,m,d,h,n)
    end
    FL.marketStamp=stamp
    local function terms(spec,s)
        local days,_,_,window=FL.terms(spec,s)
        return math.floor(days*24).."h  /  "..window.."  /  +"..spec.pct.."%"
    end
    local function drop(spec,s)
        if not s then return "Counter removed" end
        return (FL.personal(spec) and "Meet at " or "Deliver to ")..s.name
    end
    local function board()
        local now=stamp()
        return now and FL.board(shops,now) or {}
    end
    local function distanceTo(shop,p)
        local x,y=coords(p)
        if not x then return "" end
        local d=math.sqrt((x-shop.x)^2+(y-shop.y)^2)
        if d<160 then return string.format("%d ft",math.floor(d*3.28084+.5)) end
        return string.format("%.1f mi",d/1609.344)
    end
    local function publish(g,state)
        if not FL.write(vise.gameui,g,stock,earned,cooler,state) then return false end
        FL.restoreOrders(state)
        return true
    end
    local function cancelJob(p,g,task)
        local now=stamp()
        if not now or not valid(p,g) or not FL.contains(task) then return false end
        if publish(g,FL.transition(now,nil,task,false)) then return true end
        notify("Special orders","Save unavailable. Order unchanged.")
        return false
    end
    local function accept(p,g,entry)
        local now=stamp()
        if not now or not valid(p,g) then return nil,"Check game time and player" end
        local spec=entry.spec
        local reason=FL.blockReason(spec)
        if reason then return nil,reason end
        for _,v in ipairs(FL.board(shops,now)) do
            if v.spec==spec and v.shop==entry.shop and v.shift==entry.shift then
                local order={spec=spec,site=FL.site(v.shop),due=now+spec.hours*60}
                if publish(g,FL.transition(now,order)) then
                    log("Accepted "..spec.id.." at "..order.site)
                    return order
                end
                return nil,"Save unavailable"
            end
        end
        return nil,"Listings changed. Check again"
    end
    function FL.windowNow(order,s)
        return FL.window(order,s,stamp())
    end
    local nextCheck=0
    function FL.checkDeadline()
        if not FL.order or FL.trading or clock<nextCheck then return end
        nextCheck=clock+1
        local now=stamp()
        if not now then return end
        local update,expired=false,false
        for _,job in ipairs(FL.jobs) do
            if not job.due then update=true
            elseif job.due<=now then update,expired=true,true end
        end
        if update then
            local state=FL.transition(now,nil,nil,false,function(v) return FL.terms(v.spec,destination(v)) end)
            if publish(save_gen,state) then FL.expired=expired else nextCheck=clock+5 end
        end
    end
    local got,recipient=pcall(function()
        local function read(name,sig,...)
            local ok,value=pcall(vise.native.call,name,sig,...)
            if ok then return value end
        end
        return require("fishing_leonida/recipient")(require("npc_director"),GameUI,read,coords,log)
    end)
    if not got then recipient=nil;log("Personal orders use counter fallback") end
    local function atBuyer(order,shop,p)
        if recipient and recipient.attending(order) then
            return vise.story.is_mission_active()==false and recipient.near(order,p)
        end
        return FL.near(shop)
    end
    function FL.customerPresent(order)
        return recipient and recipient.attending(order)
    end
    local nextBuyer,meeting=0,nil
    function FL.stopBuyer()
        if recipient then pcall(recipient.stop) end
        nextBuyer,meeting,nextCheck=0,nil,0
    end
    function FL.updateBuyer(dt,p)
        if not recipient then return end
        if not FL.order or not p then
            if meeting then FL.stopBuyer() end
            return
        end
        if clock>=nextBuyer or (meeting and not FL.contains(meeting.order)) then
            nextBuyer=clock+.5
            meeting=nil
            local x,y=coords(p)
            local best=60*60
            if x and y and vise.story.is_mission_active()==false then
                for _,order in ipairs(FL.jobs) do
                    if FL.personal(order.spec) then
                        local shop=destination(order)
                        if shop and #FL.atSite(shop)==1 and FL.windowNow(order,shop) then
                            local d=(shop.x-x)^2+(shop.y-y)^2
                            if d<best then meeting={order=order,shop=shop};best=d end
                        end
                    end
                end
            end
            if not meeting then recipient.stop() end
        end
        if meeting then
            recipient.tick(dt,p,meeting.order,meeting.shop,function(t)
                if FL.contains(t) and player()==p and not GameUI.is_menu_open() and on_foot(p) then
                    FL.activeOrder(function() end,t)
                end
            end)
        end
    end
    local function deliver(p,g,order,shop,shown,amount)
        local function here()
            return valid(p,g) and FL.contains(order) and destination(order)==shop and atBuyer(order,shop,p)
                and FL.windowNow(order,shop)
                and on_foot(p) and not FL.blocked
        end
        if not here() then return notify("Fish orders","Return to the delivery counter") end
        local selected,total,base,left=FL.quote(order.spec,stock,price_of)
        if not left or total~=amount or #shown~=#selected then return notify("Fish orders","Review your catches again") end
        for i,item in ipairs(selected) do
            if shown[i]~=item then return notify("Fish orders","Your cooler changed. Review the order.") end
        end
        local now=stamp()
        if not now or not FL.window(order,shop,now) then return notify("Fish orders","Check the delivery window") end
        local nextState=FL.transition(now,nil,order,true)
        local ok,msg=FL.trade(total,add_cash,function()
            return here() and FL.write(vise.gameui,g,left,earned+total,cooler,nextState)
        end,here)
        if not ok then return notify("Fish orders",tostring(msg)) end
        stock=left
        earned=earned+total
        FL.restoreOrders(nextState)
        log("Delivered "..order.spec.id.." at "..shop.name.." for $"..total)
        notify("Order delivered",FL.orderBuyer(order.spec,shop).." paid $"..total.." including a $"..(total-base).." bonus.")
    end
    function FL.activeOrder(back,order)
        local p,g=player(),save_gen
        if not order or not valid(p,g) then return end
        local spec,shop=order.spec,destination(order)
        local chosen,total,base=FL.quote(spec,stock,price_of)
        local rows={}
        local open,window=FL.windowNow(order,shop)
        info(rows,FL.orderBuyer(spec,shop).."   +"..spec.pct.."%")
        info(rows,drop(spec,shop))
        info(rows,window)
        for n,line in ipairs(spec.lines or {spec}) do
            info(rows,chosen.counts[n].."/"..label(line):gsub(" x "," ",1))
        end
        if shop and shop.area then info(rows,"Outside in "..shop.area) end
        local handoff,route=-1,-1
        if shop and total and open and atBuyer(order,shop,p) and on_foot(p) then
            rows[#rows+1]="Deliver for $"..total.."   (+$"..(total-base)..")"
            handoff=#rows
        elseif total then info(rows,"Total payout   $"..total) end
        if shop then rows[#rows+1]="Set GPS to counter";route=#rows end
        rows[#rows+1]="Cancel order"
        local cancel=#rows
        rows[#rows+1]="Back"
        local function again() FL.activeOrder(back,order) end
        ask({options=rows,on_cancel=back,on_select=function(i)
            if not valid(p,g) or not FL.contains(order) then return end
            if i==handoff then
                ask({options={"Confirm delivery   $"..total,"Back"},on_cancel=again,on_select=function(j)
                    if j==1 then deliver(p,g,order,shop,chosen,total) else again() end
                end})
            elseif i==route and destination(order)==shop then
                local dest=GameUI.map and GameUI.map.destination
                local ok,done=pcall(dest and dest.set_coords,{x=shop.x,y=shop.y,z=shop.z})
                notify("Fish orders",ok and done and shop.name or "GPS unavailable")
            elseif i==cancel then
                ask({options={"Cancel and keep all fish","Back"},on_cancel=again,on_select=function(j)
                    if j~=1 then again()
                    elseif cancelJob(p,g,order) then notify("Fish orders","Order canceled. No fee.") end
                end})
            elseif i==#rows then back() end
        end})
    end
    local function review(entry,again)
        local p,g,spec=player(),save_gen,entry.spec
        local rows={}
        info(rows,spec.customer.."   $"..spec.minimum.." min")
        info(rows,spec.title)
        info(rows,drop(spec,entry.shop))
        info(rows,terms(spec,entry.shop))
        for _,line in ipairs(spec.lines) do info(rows,label(line)) end
        local reason=FL.blockReason(spec)
        if reason then info(rows,reason) else rows[#rows+1]="Accept order" end
        local take=#rows
        rows[#rows+1]="Back"
        ask({title="Special orders",body=spec.why,options=rows,on_cancel=again,on_select=function(i)
            if i==take and not reason then
                local task,why=accept(p,g,entry)
                if task then FL.activeOrder(again,task) else notify("Special orders",why) end
            elseif i==#rows then again() end
        end})
    end
    local function showOrders(back,site)
        local p,g=player(),save_gen
        if not valid(p,g) then return end
        local rows,actions={},{}
        local function again() showOrders(back,site) end
        local function add(text,fn) rows[#rows+1]=text;actions[#rows]=fn end
        for _,job in ipairs(site and FL.atSite(site) or FL.jobs) do
            local have,total=FL.quote(job.spec,stock,price_of)
            local status=total and ("$"..total) or (#have.."/"..job.spec.count)
            add("Active   "..job.spec.customer.."   "..status,function()
                if FL.contains(job) then FL.activeOrder(again,job) else again() end
            end)
        end
        if site then
            add("Browse all orders",function() showOrders(again) end)
        else
            for _,e in ipairs(board()) do
                add(e.spec.kind.."   "..e.spec.customer.."   $"..e.spec.minimum.."+",function() review(e,again) end)
            end
        end
        if #rows==0 then info(rows,"No listings available") end
        add("Back",back)
        ask({title="Special orders",options=rows,on_cancel=back,on_select=function(i)
            if valid(p,g) and actions[i] then actions[i]() end
        end})
    end
    function FL.counterOrders(shop,back)
        local localJobs=FL.atSite(shop)
        if #localJobs==1 then FL.activeOrder(back,localJobs[1])
        elseif #localJobs>1 then showOrders(back,shop)
        else showOrders(back) end
    end
    function FL.orders() showOrders(basket_menu) end
    local got,fleet=pcall(function()
        return require("fishing_leonida/fleet")(FL,{player=player,now=function() return clock end,
            kayakStatus=function(p)
                if line and line.fighting then return "fighting" end
                if lure and is_entity(lure) and lure_in_water(lure) then return "lure in water" end
                return holds_rod(p) and "rod selected" or "rod stowed"
            end,
            coolerAboard=function(h) return cooler~=nil and cooler.mode=="car" and cooler.car==h end,
            busy=function() return catch~=nil or busy() end,onFoot=on_foot,map=GameUI.map,ui=GameUI,log=log})
    end)
    if got and fleet then
        FL.fleet=fleet
        FL.extra=function() return fleet.capacity(player()) end
        local installed,gear=pcall(function()
            return require("fishing_leonida/net")(FL,{clock=stamp,valid=valid,ui=GameUI,log=log,
                name=name_of,weight=kg,price=price_of,metric=function() return current_unit=="kg" end,
                -- Never consume a FishScale event from an unrelated rod catch.
                skew=SIZE_SKEW,
                species=function(h)
                    if handled[h] or in_cooler[h] or (catch and catch.entity==h)
                        or (line and line.fish==h) then return end
                    local m=model_of(h)
                    if m then return by_model[m] end
                end,
                landed=function(h)
                    handled[h]=clock
                    if DELETE_KEPT_FISH then delete_entity(h) end
                end,
                occupied=function(p)
                    return catch~=nil or busy() or FL.trading or FL.blocked
                        or (cooler and (cooler.mode=="carried" or cooler.prompt~=nil))
                        or GameUI.is_menu_open() or menu_waiting()
                        or vise.story.is_mission_active()~=false or vise.gameui.phone.is_open()
                        or vise.input.pad_is_down("L1")
                end,
                rod=holds_rod,
                fishing=function(p) return (line and line.fighting) or holds_rod(p) end,
                count=function() return #stock end,
                commit=function(p,g,expected,nextNet,haul)
                    if not valid(p,g) or FL.net~=expected or FL.trading or FL.blocked then return false end
                    if #haul>0 and #stock+#haul>FL.limit() then return false end
                    local updated={}
                    for i,f in ipairs(stock) do updated[i]=f end
                    for _,f in ipairs(haul) do
                        if not by_key[f.key] then return false end
                        updated[#updated+1]=f
                    end
                    if not FL.write(vise.gameui,g,updated,earned,cooler,nil,nextNet or false) then return false end
                    stock=updated
                    FL.net=nextNet
                    return true
                end})
        end)
        if installed then FL.gear=gear else log("Commercial fishing unavailable "..tostring(gear)) end
    else log("Fleet unavailable "..tostring(fleet)) end
    -- The phone uses the existing order transaction. Only a physical counter
    -- can complete it. Keep optional phone code isolated from fishing.
    local function installPhone()
        local Phone=require("phone_app")
        local api=vise.gameui
        local phone=api.phone
        if not phone or not phone.app_add or not phone.app_poll or not phone.overlay_set then return end
        local key,title="fishing_leonida.orders","Fishing Leonida"
        local tile,icon,epoch,owner,generation,app,back,home
        local ready,guard,retry,serial=false,0,0,0
        local function close()
            if owner and tile then pcall(phone.overlay_set,tile,false) end
            serial=serial+1
            owner,generation,back,ready=nil,nil,nil,false
            app.visible=false
        end
        local function allowed()
            return owner and owner==player() and generation==save_gen and not catch and not busy()
                and not GameUI.is_menu_open() and not menu_waiting() and vise.story.is_mission_active()==false
        end
        local pictures={}
        local function preparePictures(rows)
            for _,row in ipairs(rows) do
                if row.sonarDesign then
                    local name="fl_model69_"..row.sonarDesign
                    if pictures[name]==nil then
                        local ok,id=pcall(api.picture_load,"fishing_leonida/model69/preview"..row.sonarDesign..".png",name)
                        pictures[name]=ok and type(id)=="string" and #id>0 and {key=id,name=name} or false
                    end
                    row.sounderPic=pictures[name]
                elseif row.species then
                    local n,uv=catches.portrait(row.species)
                    if n then
                        if pictures[n]==nil then
                            local name="fl_catch_"..n
                            local ok,keyArt=pcall(api.picture_load,"fishing_leonida/catch_"..n..".png",name)
                            if ok and type(keyArt)=="string" and #keyArt>0 then
                                pictures[n]={key=keyArt,name=name}
                            else
                                pictures[n]=false
                                log("Fish portrait unavailable "..name)
                            end
                        end
                        row.portrait=pictures[n]
                        row.crop=uv
                    end
                end
            end
        end

        local function stage(title2,rows,parent)
            preparePictures(rows)
            serial=serial+1
            local version=serial
            for _,row in ipairs(rows) do
                if row.on_select then
                    local callback=row.on_select
                    row.on_select=function()
                        if version~=serial or not allowed() then return end
                        callback()
                    end
                end
            end
            back=parent or close
            app.visible=true
            app.subtitle=title2
            app.selected=1
            app:set_rows(rows)
            for i,row in ipairs(rows) do if row.focusSonar then app.selected=i;break end end
            guard=clock+.24
            ready=false
        end
        local function button(rows,text,fn,detail)
            rows[#rows+1]={kind="action",label=text,detail=detail,on_select=fn}
        end
        local function caption(rows,text)
            rows[#rows+1]={kind="info",label=text}
        end
        local refreshAt=0
        local function countdown(rows,task,shop)
            local _,window=FL.windowNow(task,shop)
            caption(rows,window)
            rows[#rows].ticket=task
        end
        local function route(shop,parent)
            if not table.find(shops,shop) or not FL.handoff(shop) then return home("Buyer unavailable") end
            local dest=GameUI.map and GameUI.map.destination
            local ok,done=pcall(dest and dest.set_coords,{x=shop.x,y=shop.y,z=shop.z})
            local rows={}
            caption(rows,shop.name)
            button(rows,"Back",parent)
            stage(ok and done and "GPS route set" or "GPS unavailable",rows,parent)
        end
        local marketApp,orderPage
        local function note(rows,text,detail)
            caption(rows,text)
            rows[#rows].detail=detail
        end
        local function needs(rows,spec,chosen,preview)
            for n,line in ipairs(spec.lines or {spec}) do
                local detail=chosen.counts[n].."/"..line.count..(preview and " in cooler" or " set aside")
                if lead(line) then detail=detail.."   /   "..lead(line) end
                if line.grams>0 and chosen.counts[n]<line.count then
                    local best=0
                    for _,fish in ipairs(stock) do
                        if fish.key==line.key and not fish.cooked then best=math.max(best,fish.grams) end
                    end
                    if best>0 and best<line.grams then detail="Best "..best.." g / Need "..line.grams.." g each" end
                end
                note(rows,label(line),detail)
                if #chosen.counts==1 then rows[#rows].species=line.key end
            end
        end
        local function active(task)
            if not FL.contains(task) then return orderPage() end
            local spec,shop=task.spec,destination(task)
            local rows={}
            local function again() active(task) end
            local chosen,total=FL.quote(spec,stock,price_of)
            local function progress()
                local list={}
                needs(list,spec,chosen)
                countdown(list,task,shop)
                button(list,"Back",again)
                stage("Order progress",list,again)
            end
            note(rows,spec.title or spec.customer,drop(spec,shop))
            if spec.lines and #spec.lines==1 then rows[1].species=spec.lines[1].key end
            countdown(rows,task,shop)
            local status=total and ("Ready   /   $"..total) or (#chosen.." of "..spec.count.." ready")
            button(rows,"Catch requirements",progress,status.."   /   +"..spec.pct.."%"..(spec.minimum and ("   /   $"..spec.minimum.." min") or ""))
            if shop then
                button(rows,"Set GPS to counter",function()
                    if FL.contains(task) then route(shop,again) else orderPage() end
                end,shop.name)
                caption(rows,shop.area and ("Outside in "..shop.area) or
                    (FL.personal(spec) and "Meet buyer or use counter" or "Deliver in person at counter"))
            else caption(rows,"Counter removed. Cancel for free.") end
            button(rows,"Cancel order",function()
                local confirm={}
                caption(confirm,"Keep your fish. Listing retires.")
                button(confirm,"Keep order",again)
                button(confirm,"Confirm cancellation",function()
                    if cancelJob(owner,generation,task) then orderPage("Order canceled") else home("Order unchanged") end
                end)
                stage("Cancel this order?",confirm,again)
            end)
            button(rows,"Back",orderPage)
            stage(spec.customer,rows,orderPage)
        end
        local function watch(rows,shift)
            rows[1].listedShift=shift
            rows[1].snapshot=FL.jobs
        end
        local function details(entry)
            local spec,shop=entry.spec,entry.shop
            local function again() details(entry) end
            local function reviewTerms()
                local list={}
                local chosen=FL.quote(spec,stock,price_of)
                needs(list,spec,chosen,true)
                local reason=FL.blockReason(spec)
                if reason then note(list,reason,#FL.jobs>=3 and "Complete or cancel an active order" or "Upgrade or finish another order")
                else
                    button(list,"Accept order",function()
                        local job,why=accept(owner,generation,entry)
                        if job then active(job) else orderPage(why) end
                    end,"$"..spec.minimum.." min   /   "..terms(spec,shop))
                end
                button(list,"Back",again)
                watch(list,entry.shift)
                stage(spec.customer,list,again)
            end
            local rows={}
            note(rows,spec.title,spec.kind.."   /   $"..spec.minimum.." min or "..(100+spec.pct).."% of market")
            if #spec.lines==1 then rows[1].species=spec.lines[1].key end
            -- Keep the complete brief visible even on a seven-row handset.
            local line,parts="",{}
            for word in spec.why:gmatch("%S+") do
                if #line+#word>36 then parts[#parts+1]=line;line="" end
                line=line=="" and word or (line.." "..word)
            end
            if line~="" then parts[#parts+1]=line end
            for i=1,#parts,2 do note(rows,parts[i],parts[i+1] or " ") end
            note(rows,drop(spec,shop),terms(spec,shop).."   /   "..distanceTo(shop,owner))
            button(rows,"Review requirements",reviewTerms,#spec.lines==1 and label(spec.lines[1]) or
                (spec.count.." fish   /   "..#spec.lines.." species"))
            button(rows,"Back",orderPage)
            watch(rows,entry.shift)
            stage(spec.customer,rows,orderPage)
        end
        orderPage=function(status)
            local rows={}
            local now=stamp()
            for _,job in ipairs(FL.jobs) do
                local chosen,total=FL.quote(job.spec,stock,price_of)
                local hint=total and ("Ready   $"..total) or (#chosen.."/"..job.spec.count.." ready")
                button(rows,"Active   /   "..job.spec.customer,function() active(job) end,hint.."   /   "..drop(job.spec,destination(job)))
            end
            for _,entry in ipairs(board()) do
                local q=entry.spec
                local tag=q.kind=="Rush" and "RUSH   " or ""
                local request=#q.lines==1 and label(q.lines[1]) or (q.count.." fish, "..#q.lines.." species")
                button(rows,tag..q.customer,function() details(entry) end,
                    "$"..q.minimum.."+   /   "..q.hours.."h   /   "..request)
            end
            if #rows==0 then caption(rows,now and "No open listings" or "Game time unavailable") end
            if now then
                local nextHour=({12,18,5})[FL.shift(now)%3+1]
                local last=rows[#rows]
                if last.kind=="info" then last.detail=string.format("More listings at %02d:00",nextHour) end
            end
            button(rows,"Back",home)
            if now then watch(rows,FL.shift(now)) end
            stage(status or ("Special orders   /   "..#FL.jobs.." of 3 active"),rows,home)
        end
        local function directory()
            local x,y=coords(owner)
            if not x then return home("Location unavailable") end
            local rows={}
            for _,entry in ipairs(FL.directory(shops,x,y)) do
                local shop=entry.shop
                button(rows,shop.name,function() marketApp.detail(shop,directory) end,distanceTo(shop,owner))
            end
            if #rows==0 then caption(rows,"No fish buyers nearby") end
            button(rows,"Back",marketApp.report)
            stage("Fish buyers",rows,marketApp.report)
        end
        marketApp=FL.market.phone({
            button=button,caption=caption,route=route,stage=stage,stamp=stamp,
            shops=function() return shops end,stock=function() return stock end,
            coords=function() return coords(owner) end,price=price_of,
            name=function(k) return name_of({key=k,grams=1}) end,
            home=function(status) home(status) end,buyers=directory
        })
        local function inventoryPage(status)
            local p,g=owner,generation
            catches.open({stage=stage,button=button,note=note,home=home,status=status,
                stock=function() return stock end,weight=kg,name=name_of,price=price_of,
                focus=function(index) app.selected=index end,
                restart=inventoryPage,release=function(v) return releaseSelected(p,g,v) end})
        end
        home=function(status)
            local rows={}
            if FL.tier>0 then
                button(rows,"Special orders",orderPage,#FL.jobs.."/3 active   /   New at 5 AM, noon & 6 PM")
            else caption(rows,"Buy a cooler to take orders") end
            button(rows,"Market Report",marketApp.report,"Where to sell, prices and buyers")
            if FL.tier>0 then
                button(rows,"Fish cooler",function() inventoryPage() end,#stock.."/"..FL.limit())
            end
            if FL.fleet then
                button(rows,"My boats",function() FL.fleet.page(owner,generation,stage,button,caption,home,"fleet") end,"Marketplace, marinas and storage")
                if FL.gear then
                    button(rows,"Commercial fishing",function() FL.gear.page(owner,generation,stage,button,caption,home) end,
                        FL.net and "Net set" or nil)
                end
            end
            caption(rows,"Fish sales   $"..earned)
            button(rows,"Close",close)
            if FL.expired and not status then status="Order expired. Fish kept";FL.expired=nil end
            stage(status or ("Orders delivered   "..FL.round),rows,close)
        end
        local function glyph()
            local loaded,png=pcall(api.picture_load,"fishing_leonida/app_icon.png","fl_bass_round")
            if loaded and type(png)=="string" and #png>0 then return png end
            local mask=FL.glyph()
            local pixels=buffer.create(64*64*4)
            for y=0,63 do
                for x=0,63 do
                    local i=(64*y+x)*4
                    local c=0xFF56420B
                    if (x-42)^2+(y-20)^2<224 then c=0xFF589CFF end
                    if y>=40+math.sin(x/6)*2 then c=0xFF9D9625 end
                    if y>=49+math.sin(x/6)*2 then c=0xFF796511 end
                    if y>=56+math.sin(x/6)*2 then c=0xFF54410B end
                    if string.byte(mask,i+4)>0 then c=0xFFE0F9FF end
                    if (x-31.5)^2+(y-31.5)^2>810 then c=0 end
                    buffer.writeu32(pixels,i,c)
                end
            end
            return api.picture_rgba("fl_orders_icon",64,64,pixels)
        end
        app=Phone.create_app({id=key,title=title,on_back=function()
                if back then back() end end,
            theme={bg={.025,.105,.14,1},header_bg={.04,.29,.32,1},accent={1,.65,.27,1},
                row_bg={.05,.18,.22,1},row_selected={.08,.38,.39,1},
                text={1,.98,.90,1},muted={.79,.93,.90,1}}})
        local hasScreen,screen=pcall(function()
            return require("fishing_leonida/handset")(app,title,true,log,function() ready=true end)
        end)
        if not hasScreen then log("Handset unavailable "..tostring(screen));screen=nil end
        local function tick()
            if not tile then
                if clock<retry or not vise.ui.available() then return end
                retry=clock+2
                if not icon then icon=glyph() end
                if not icon then return end
                local id,why=phone.app_add(key,title,icon)
                if type(id)~="number" or id==0 then
                    if not FL.phonePending then log("Phone pending "..tostring(why));FL.phonePending=true end
                    return
                end
                tile=id
                if app.l20s==nil then
                    local ok,id=pcall(api.picture_load,"fishing_leonida/l20s.png","fl_l20s")
                    if ok and type(id)=="string" and #id>0 then app.l20s={key=id,name="fl_l20s"}
                    else app.l20s=false end
                end
                if app.boatSheet==nil then
                    local ok,keyArt,reason=pcall(api.picture_load,"fishing_leonida/boat_listings.png","fl_boats")
                    if ok and type(keyArt)=="string" and #keyArt>0 then
                        app.boatSheet={key=keyArt,name="fl_boats"}
                        log("Marketplace photos ready")
                    else
                        app.boatSheet=false
                        log("Marketplace photos unavailable "..tostring(reason or keyArt))
                    end
                end
                log("Fishing Leonida phone tile registered")
            end
            local id,why=phone.app_poll(tile)
            if why=="not_found" then close();tile=nil;return end
            if not owner and id~=tile then return end
            local state=phone.screen_state()
            if not phone.is_open() or not state or not state.home_active or state.home_fill_active then return close() end
            if not owner then
                if state.native_overlay_busy and state.overlay_token~=tile then return end
                local p=player()
                if not p or catch or busy() or menu_waiting() or GameUI.is_menu_open() or vise.story.is_mission_active()~=false then return end
                if not phone.overlay_set(tile,true,title) then return end
                owner,generation,epoch=p,save_gen,state.home_clear_generation
                home()
                return
            end
            if not allowed() or epoch~=state.home_clear_generation or (state.overlay_token and state.overlay_token~=tile) then return close() end
            if clock>=refreshAt then
                refreshAt=clock+1
                for _,row in ipairs(app.rows or {}) do
                    if row.netStatus and FL.gear then
                        row.label=FL.gear.status(owner)
                    elseif row.ticket then
                        if not FL.contains(row.ticket) then return home() end
                        local _,window=FL.windowNow(row.ticket,destination(row.ticket))
                        row.label=window
                    elseif row.marketDay then
                        local day=FL.market.day(stamp())
                        if (day and day~=row.marketDay) or row.marketLedger~=FL.sales or row.marketOrder~=FL.jobs
                            or row.marketStock~=stock or row.marketCount~=#stock then return marketApp.report() end
                        break
                    elseif row.listedShift then
                        local now=stamp()
                        if now and (row.listedShift~=FL.shift(now) or row.snapshot~=FL.jobs) then return orderPage() end
                        break
                    end
                end
            end
            if ready and clock>=guard then app:handle_input() end
        end
        function FL.phoneTick()
            local ok,err=pcall(tick)
            if not ok then
                close()
                if not FL.phoneError then log("Phone unavailable "..tostring(err));FL.phoneError=true end
                retry=clock+5
            end
            if screen then screen.step(clock) end
            return owner~=nil
        end
        function FL.closePhone()
            close()
            if screen then screen.step(clock) end
        end
        function FL.stopPhone()
            close()
            if screen then screen.stop() end
            for i,picture in pairs(pictures) do
                if picture then pcall(api.picture_release,picture.key) end
                pictures[i]=nil
            end
            if app.l20s then pcall(api.picture_release,app.l20s.key);app.l20s=nil end
            if app.boatSheet then pcall(api.picture_release,app.boatSheet.key);app.boatSheet=nil end
            if tile then pcall(phone.app_remove,tile);tile=nil end
            if icon then pcall(api.picture_release,icon);icon=nil end
        end
        vise.ui.on_hud(function()
            if not owner or not app.visible or (screen and screen.active()) then return end
            local ok=pcall(function() app:draw() end)
            if not ok then close();return end
            ready=true
        end)
    end
    local started,reason=pcall(installPhone)
    if not started then log("Phone disabled "..tostring(reason)) end
end

function FL.findBuyers()
    local p=player()
    if not p then return end
    local x,y=coords(p)
    if not x then return end
    local list=FL.directory(shops,x,y)
    local gen=save_gen
    local function page(start)
        local rows={}
        for i=start,math.min(start+7,#list) do table.insert(rows,list[i].label) end
        local count=#rows
        local more,prev=0,0
        if start+8<=#list then table.insert(rows,"Next buyers");more=#rows end
        if start>1 then table.insert(rows,"Previous buyers");prev=#rows end
        table.insert(rows,"Back")
        ask({options=rows,on_cancel=basket_menu,on_select=function(i)
            if i==more then page(start+8);return end
            if i==prev then page(start-8);return end
            if i<1 or i>count then basket_menu();return end
            local site=list[start+i-1].shop
            ask({options={"Set GPS to "..site.name,"Back"},on_cancel=function() page(start) end,
                on_select=function(j)
                    if j~=1 then page(start);return end
                    if player()~=p or gen~=save_gen or not table.find(shops,site) or not FL.buyer(site) then return end
                    local dest=GameUI.map and GameUI.map.destination
                    local ok,done=pcall(dest and dest.set_coords,{x=site.x,y=site.y,z=site.z})
                    if ok and done then notify("Fish buyer",site.name)
                    else notify("Fish buyer","GPS unavailable") end
                end})
        end})
    end
    page(1)
end

basket_menu = function()
    if GameUI.is_menu_open() or catch or busy() then return end
    if FL.tier==0 then
        ask({options={{text="Fish cooler   $50 at a tackle shop",enabled=false},"Find fish buyers","Close"},
            on_select=function(i)
                if i==2 then FL.findBuyers() end
            end})
        return
    end
    local c=cooler
    local value=basket_value(is_raw)
    local rows,actions={},{}
    local function add(text,fn)
        table.insert(rows,text);actions[#rows]=fn
    end
    local limit=FL.limit()
    local name=FL.names[FL.tier]
    if limit>FL.capacity then name="Livewell +"..(limit-FL.capacity)
    elseif #stock>limit then name="Over capacity" end
    table.insert(rows,{text=string.format("%s   %d/%d fish   $%d",name,#stock,limit,value),enabled=false})
    if #stock>0 then
        add("View catches",function() FL.releaseMenu(true) end)
        add("Eat a fish",basket_eat_pick)
        add("Release fish",FL.releaseMenu)
    end
    if not c or c.mode=="ground" then add("Bring cooler here",FL.bring)
    elseif c.mode=="car" then table.insert(rows,{text="Stowed in vehicle",enabled=false}) end
    local title="Special orders    "..#FL.jobs.."/3 active"
    add(title,FL.orders)
    add("Find fish buyers",FL.findBuyers)
    add(keepMode.auto and "Switch to manual keep" or "Enable timed auto-keep",function()
        keepMode.auto=not keepMode.auto
    end)
    add("Close",function() end)
    ask({title="Fishing Leonida",options=rows,on_select=function(i)
        if actions[i] and not busy() then actions[i]() end
    end})
end
FL.inventory=basket_menu
local function finish_action(ped: string)
    local a = action
    if a == nil then
        return
    end
    action = nil
    stop_scenario(ped)
    grill_show_stop()
    if a.kind == "vomit" then
        return
    end
    if a.kind == "cook" then
        for _,f in ipairs(a.fish) do
            if f.cooked or not table.find(stock,f) then return end
        end
        for _,f in ipairs(a.fish) do f.cooked=true end
        if not save() then
            for _,f in ipairs(a.fish) do f.cooked=nil end
            return notify("Fish cooler","Cook failed to save")
        end
        -- (no message: the grill closes when it is done; Test 34)
        log(string.format("grilled: %d fish", #a.fish))
        return
    end
    -- Eating
    local f = a.fish[1]
    local pos=table.find(stock,f)
    if not pos then return end
    table.remove(stock,pos)
    if not save() then table.insert(stock,pos,f);return notify("Fishing Leonida","Meal cancelled") end
    local hp, max = health(ped)
    local gained = 0
    if hp ~= nil then
        local new = math.min(max, hp + max * heal_percent(f) / 100)
        gained = math.floor((new - hp) / max * 100 + 0.5)
        set_health(ped, new)
    end
    if f.cooked then
        notify(tr("yum_title"), tr("ate_grilled", name_of(f), gained))
    else
        notify(tr("ate_raw_title"), tr("ate_raw", name_of(f), gained))
        if sick_until ~= nil or sick_at ~= nil then
            log("raw fish: already feeling sick")
        elseif math.random() < RAW_SICK_CHANCE then
            sick_at = clock + 4 + math.random() * 4
            log(string.format("raw fish: nausea in %.0f s", sick_at - clock))
        else
            log("raw fish: lucky, no nausea this time")
        end
    end
    log(string.format("eaten: %s, +%d %%", name_of(f), gained))
end

local function cancel_action(ped: string, why: string)
    local a = action
    if a == nil then
        return
    end
    action = nil
    stop_scenario(ped)
    grill_show_stop()
    if a.kind ~= "vomit" then
        notify(if a.kind == "cook" then tr("grill_cancelled") else tr("eat_cancelled"), why)
    end
end

local function update_action(ped: string)
    local a = action
    if a == nil then
        return
    end
    local x, y, z = coords(ped)
    if x == nil or not on_foot(ped) then
        cancel_action(ped, tr("not_on_foot"))
        return
    end
    local dx, dy, dz = x - a.x, y - a.y, z - a.z
    if dx * dx + dy * dy + dz * dz > 3.0 * 3.0 then
        cancel_action(ped, if a.kind == "cook" then tr("walked_from_grill") else tr("walked_away"))
        return
    end
    if a.start_at and clock >= a.start_at then
        a.start_at = nil
        play_scenario(ped, SCENARIO_COOK, cook_scenario_heading())
    end
    if clock >= a.ends then
        finish_action(ped)
    end
end

local function stop_sickness()
    if sick_until ~= nil then
        call("CAMERA::STOP_GAMEPLAY_CAM_SHAKING", "b->", true)
    end
    sick_at, sick_until, vomited = nil, nil, false
end

local function update_sickness(ped: string)
    if sick_at ~= nil and clock >= sick_at then
        sick_at = nil
        sick_until = clock + SICK_SECONDS
        vomited = false
        call("CAMERA::SHAKE_GAMEPLAY_CAM", "u32,f32->", SHAKE_DRUNK, 1.0)
        notify(tr("sick_title"), tr("sick_body"))
        log("nausea starts")
        return
    end
    local until_time = sick_until
    if until_time == nil then
        return
    end
    -- Vomit as soon as the character is on foot and not busy.
    if not vomited and not busy() and on_foot(ped) and clock >= until_time - SICK_SECONDS + 2 then
        vomited = true
        start_action(ped, "vomit", 7, {}, SCENARIO_VOMIT)
        local hp, max = health(ped)
        if hp ~= nil then
            local floor_hp = math.floor(max * 0.15)
            if hp > floor_hp then
                set_health(ped, math.max(floor_hp, hp - max * SICK_HEALTH_LOSS / 100))
            end
        end
    end
    if clock >= until_time then
        stop_sickness()
        notify(tr("better_title"), tr("better_body"))
        log("nausea over")
    end
end

FL.grill=open_grill
-- Recognize rod displays indoors. At the known Key Lento tackle shop also
-- recognize cooler shelves. The carried/placed fish cooler is never a vendor.
do
    local models={}
    for _,name in ipairs({"prop_am_fish_rod_display_01a","prop_am_coolbox_01a",
        "prop_am_coolbox_02a","prop_am_coolbox_03a","prop_am_coolbox_04a","prop_am_coolbox_05a"}) do
        local h=vise.mm3_64(name)
        if type(h)=="string" then models[h:upper()]=name=="prop_am_fish_rod_display_01a" and "rod" or "box" end
    end
    local hit,pt,norm,target=buffer.create(16),buffer.create(16),buffer.create(16),buffer.create(16)
    local function find(ped,x,y,z)
        local inside,room=call("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",ped)
        if not inside or type(room)~="number" or room<=0 or catch or busy() or vise.story.is_mission_active()~=false then return end
        local ok,dx,dy=call("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",ped)
        if not ok or type(dx)~="number" or type(dy)~="number" then return end
        for _,height in ipairs({0.75,0.38,1.08}) do
            local started,q=call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE",
                "v3,v3,i32,h,i32->i32",x,y,z+height,x+1.8*dx,y+1.8*dy,z+height,511,ped,7)
            if started and q and q~=0 then
                buffer.fill(target,0,0,16);buffer.writei32(hit,0,0)
                local done,status=call("SHAPETEST::GET_SHAPE_TEST_RESULT","i32,buf,buf,buf,buf,b->u32",q,hit,pt,norm,target,false)
                if done and status==2 and buffer.readu8(hit,0)==1 then
                    local h=buffer.tostring(target)
                    if is_entity(h) and (not cooler or cooler.box~=h) then
                        local model=model_of(h)
                        local kind=model and models[model:upper()]
                        if kind=="rod" or (room==289281 and kind=="box") then
                            return {name="Fishing gear",kind="display",target=h,x=buffer.readf32(pt,0),y=buffer.readf32(pt,4),z=buffer.readf32(pt,8)}
                        end
                    end
                end
            end
        end
    end
    function FL.clearDisplay()
        local d=FL.display
        if d and d.prompt then pcall(d.prompt.remove,d.prompt) end
        FL.display=nil
    end
    function FL.retail(ped,x,y,z)
        if GameUI.is_menu_open() or menu_waiting() then return end
        local d=FL.tier<4 and find(ped,x,y,z)
        local old=FL.display
        if old and d and old.target==d.target and old.tier==FL.tier and old.prompt and old.prompt:exists() then return end
        FL.clearDisplay()
        if not d then return end
        d.tier=FL.tier
        FL.display=d
        d.prompt=GameUI.prompt_at(d.x,d.y,d.z,FL.tier==0 and "Buy fish cooler" or "Upgrade fish cooler",function()
            if d==FL.display then open_shop(d) end
        end)
    end
    function FL.displayValid(shop,ped,x,y,z)
        if not x or shop~=FL.display or shop.tier~=FL.tier then return false end
        local d=find(ped,x,y,z)
        return d and d.target==shop.target
    end
end


local remove_spot: (Shop) -> ()

local function update_shops(ped: string)
    local px, py, pz = coords(ped)
    if px == nil then
        return
    end
    if not FL.stopRetail then
        local ok,why=pcall(FL.retail,ped,px,py,pz)
        if not ok then FL.stopRetail=true;FL.clearDisplay();log("Display disabled: "..tostring(why)) end
    end
    spot_grills_update(ped)
    -- "Grill here" ends once you walk away (and are not grilling there)
    for _, shop in table.clone(shops) do
        if shop.temp and action == nil and (shop.x - px) ^ 2 + (shop.y - py) ^ 2 > 40 * 40 then
            remove_spot(shop)
        end
    end
    for _, shop in shops do
        local near = FL.inRange(shop,px,py,pz,SHOP_PROMPT_RANGE)
        if near and shop.area then
            near=on_foot(ped) and vise.story.is_mission_active()==false
            -- A storefront pin can be inside a sealed building. Anchor the prompt
            -- at walking height toward the shop and renew it only after moving.
            if shop.prompt and shop.curbX and ((shop.curbX-px)^2+(shop.curbY-py)^2+(shop.curbZ-pz)^2>4) then
                shop.prompt:remove()
                shop.prompt=nil
            end
        end
        if shop.kind == "cook" and action ~= nil then
            near = false -- no "START GRILL" while grilling
        end
        local localJobs=near and FL.order and FL.atSite(shop)
        if localJobs and #localJobs==1 and FL.customerPresent(localJobs[1]) then
            near=false
        end
        local live = shop.prompt ~= nil and shop.prompt:exists()
        if near and not live then
            local counter=shop.kind=="sell" or FL.dual(shop)
            local text=counter and (FL.dual(shop) and "Fish buyer / grill" or (FL.tier==0 and "Fish buyer" or "Sell fish")) or tr("prompt_grill")
            if FL.meeting(shop) then text="Fishing gear" end
            if counter and localJobs and #localJobs>0 then
                text=FL.meeting(shop) and "Order / fishing gear" or "Orders / sell fish"
            end
            local ax,ay,az=shop.x,shop.y,shop.z
            if shop.area then
                shop.curbX,shop.curbY,shop.curbZ=px,py,pz
                local dx,dy=shop.x-px,shop.y-py
                local d=math.max(1,math.sqrt(dx*dx+dy*dy))
                ax,ay,az=px+dx/d,py+dy/d,pz+.25
                text=shop.name.." / "..text
            end
            shop.prompt=GameUI.prompt_at(ax,ay,az,text,function()
                if not FL.near(shop) then return end
                if counter then open_shop(shop) else open_grill(shop) end
            end)
        elseif not near and shop.prompt ~= nil then
            shop.prompt:remove()
            shop.prompt = nil
        end
        FL.addMarker(GameUI,shop,clock,log)
    end
end

local OWN_SPOT_RANGE = 10.0 -- at your own spot, L1 + up offers to remove it

remove_spot = function(spot: Shop)
    if spot.prompt then
        pcall(spot.prompt.remove, spot.prompt)
    end
    spot_grill_remove(spot)
    FL.dropMarker(GameUI,spot)
    local keep: { Shop } = {}
    for _, s in shops do
        if s ~= spot then
            table.insert(keep, s)
        end
    end
    shops = keep
    if spot.temp then
        return -- quietly: it was only for now
    end
    save_own_spots()
    notify(tr("mod_name"), if spot.kind == "cook" then tr("own_grill_removed") else tr("own_sell_removed"))
end

local function add_own_spot(ped: string)
    local story=save_gen
    local x, y, z = coords(ped)
    if x == nil or GameUI.is_menu_open() then
        return
    end
    -- Standing at one of your own spots: offer to remove it.
    local near: Shop? = nil
    local best = OWN_SPOT_RANGE * OWN_SPOT_RANGE
    for _, s in shops do
        if s.own then
            local d = (s.x - x) ^ 2 + (s.y - y) ^ 2 + (s.z - z) ^ 2
            if d <= best then
                near, best = s, d
            end
        end
    end
    if near ~= nil then
        local spot = near
        local ok, err = ask({
            title = tr("own_title"),
            body = if spot.kind == "cook" then tr("own_here_grill") else tr("own_here_sell"),
            options = { tr("row_own_remove"), tr("row_cancel") },
            on_select = function(index)
                if index == 1 then
                    remove_spot(spot)
                end
            end,
        })
        if not ok then
            log("own spot menu did not open: " .. tostring(err))
        end
        return
    end
    local ok, err = ask({
        title = tr("own_title"),
        body = tr("own_body"),
        options = { tr("row_own_sell"), tr("row_own_grill"), tr("row_grill_here"), "Seafood restaurant here", "Food truck here", "Fish market here", tr("row_cancel") },
        on_select = function(index)
            if index == 3 then
                -- a covered grill 1.2 m in front of you, for now only
                local p = player()
                local ok, gx, gy, gz = false, 0, 0, 0
                if p then
                    ok, gx, gy, gz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", p, 0, 1.2, -0.95)
                end
                if ok and type(gx) == "number" then
                    for _, old in table.clone(shops) do
                        if old.temp then
                            remove_spot(old)
                        end
                    end
                    local jx, jy = coords(p :: string)
                    table.insert(shops, { name = tr("temp_grill"), kind = "cook", x = gx, y = gy, z = gz, prompt = nil, temp = true,
                        tx = jx, ty = jy })
                    log("grill here")
                end
                return
            end
            if index>=4 and index<=6 then
                local venue=({"r","t","m"})[index-3]
                local px,py,pz=coords(ped)
                if not px or ped~=player() or story~=save_gen or not on_foot(ped) or catch
                    or vise.story.is_mission_active()~=false or dist2(px,py,pz,x,y,z)>4 then return end
                for _,other in ipairs(shops) do
                    if FL.handoff(other) and dist2(other.x,other.y,other.z,x,y,z)<(SHOP_PROMPT_RANGE*2)^2 then
                        notify("Fish orders","Already near "..other.name)
                        return
                    end
                end
                local label=FL.venues[venue]
                table.insert(shops,{name=label,kind="sell",venue=venue,x=x,y=y,z=z,own=true})
                save_own_spots()
                log(string.format("New %s at %.2f %.2f %.2f",label,x,y,z))
                notify("Fish orders",label.." added to Fish Buyers")
                return
            end
            if index ~= 1 and index ~= 2 then
                return
            end
            local kind = if index == 2 then "cook" else "sell"
            if kind == "cook" and GRILL_SPACING > 0 then
                -- not right next to another grill spot (temporary ones don't count)
                local closest: Shop? = nil
                local best = GRILL_SPACING * GRILL_SPACING
                for _, sp in shops do
                    if sp.kind == "cook" and not sp.temp then
                        local d = (sp.x - x) ^ 2 + (sp.y - y) ^ 2
                        if d < best then
                            closest, best = sp, d
                        end
                    end
                end
                if closest then
                    notify(tr("own_title"), tr("grill_too_close", closest.name, math.floor(math.sqrt(best)), math.floor(GRILL_SPACING)))
                    log("grill spot too close to " .. closest.name)
                    return
                end
            end
            if kind == "cook" then
                -- the grill goes 1.2 m in front of you, not where you stand (Test 14)
                local p = player()
                if p then
                    local okf, fx, fy, fz = call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", p, 0, 1.2, -0.95)
                    if okf and type(fx) == "number" then
                        x, y, z = fx, fy, fz
                    end
                end
            end
            -- a grill looks at where you stand now
            local jx, jy = coords(ped)
            table.insert(shops, { name = own_name(kind), kind = kind, x = x, y = y, z = z, prompt = nil, own = true,
                tx = if kind == "cook" then jx else nil, ty = if kind == "cook" then jy else nil })
            save_own_spots()
            notify(tr("mod_name"), if kind == "cook" then tr("own_grill_added") else tr("own_sell_added"))
        end,
    })
    if not ok then
        log("own spot menu did not open: " .. tostring(err))
    end
end

local function remove_own_spots()
    local keep: { Shop } = {}
    for _, s in shops do
        if s.own then
            spot_grill_remove(s)
            if s.prompt then
                s.prompt:remove()
            end
            FL.dropMarker(GameUI,s)
        else
            table.insert(keep, s)
        end
    end
    shops = keep
    save_own_spots()
    notify(tr("mod_name"), tr("own_removed"))
end

-- ---------------------------------------------------------------------------
-- Tick
-- ---------------------------------------------------------------------------

-- ---------------------------------------------------------------------------
-- Following the game's settings (language, weight unit)
-- ---------------------------------------------------------------------------

-- GTA VI reports the language as the joaat hash of its code (German:
-- joaat("de") = 1691048154, seen in game). GTA V used small numbers (German = 2),
-- so both are accepted. Only German is translated; every other language uses English.
local GAME_LANG_GERMAN = { [vise.joaat("de")] = true, [2] = true }
local last_lang_id: number? = nil
local last_metric: boolean? = nil

-- Re-labels everything that shows text after a language change.
local function relabel_spots()
    for _, shop in shops do
        if shop.own then
            shop.name = FL.venues[shop.venue or ""] or own_name(shop.kind)
        end
        if shop.prompt ~= nil then
            pcall(shop.prompt.remove, shop.prompt)
            shop.prompt = nil
        end
        FL.dropMarker(GameUI,shop)
    end
end

local function refresh_game_settings()
    if LANGUAGE == "auto" then
        local ok, id = call("LOCALIZATION::GET_CURRENT_LANGUAGE", "->i32")
        if ok and type(id) == "number" then
            if id ~= last_lang_id then
                last_lang_id = id
                log(string.format("game language id %d", id))
            end
            local lang = if GAME_LANG_GERMAN[id] then "de" else "en"
            if lang ~= current_lang then
                current_lang = lang
                relabel_spots()
            end
        end
    end
    if WEIGHT_UNIT == "auto" then
        local ok, metric = call("MISC::_SHOULD_USE_METRIC_WEIGHT", "->b")
        if not ok or type(metric) ~= "boolean" then
            ok, metric = call("MISC::SHOULD_USE_METRIC_MEASUREMENTS", "->b")
        end
        if ok and type(metric) == "boolean" then
            if metric ~= last_metric then
                last_metric = metric
                log("game weight unit: " .. (if metric then "kg" else "lb"))
            end
            current_unit = if metric then "kg" else "lb"
        end
    end
end

local shop_check = 0
local settings_check = 2 -- check right away on the first tick
local spot_hold = 0

local function toggle_basket()
    if not catch then basket_menu() end
end

function FL.reset()
    if FL.gear then FL.gear.reset() end
    FL.net=nil
    FL.stopBuyer();FL.expired=nil
    if FL.closePhone then FL.closePhone() end
    if FL.fleet then FL.fleet.reset() end
    if cooler and cooler.mode=="carried" then
        local p=player()
        if p then allow_gestures(p,true) end
    end
    FL.clearPending();FL.clearDisplay();FL.clearMap(GameUI,shops)
    if GameUI.is_menu_open() then GameUI.close_menu() end
    end_catch()
    cut_throw_at=nil
    handled={};reading=nil;last_rolled=nil
    FL.sales=nil
    action=nil;grill_show_stop();stop_sickness()
end
vise.on_tick(function(dt: number)
    clock += dt
    GameUI.update()
    if not sync_save() then
        if FL.gear then FL.gear.hide() end
        FL.stopBuyer()
        if FL.closePhone then FL.closePhone() end
        return
    end
    FL.checkDeadline()
    if not FL.buyerFailed then
        local ok,why=pcall(FL.updateBuyer,dt,player())
        if not ok then
            FL.stopBuyer();FL.buyerFailed=true
            log("Meetup fallback "..tostring(why))
        end
    end
    local inApp=FL.phoneTick and FL.phoneTick()
    update_pending_menu(dt)

    local ped = player()
    if ped == nil then
        if FL.gear then FL.gear.hide() end
        return
    end
    if FL.fleet then
        local ok,err=pcall(FL.fleet.tick,ped,save_gen,clock)
        if not ok and not FL.fleetFail then FL.fleetFail=true;log("Fleet update: "..tostring(err)) end
    end
    if FL.gear and FL.net and clock>=(FL.gear.nextAt or 0) then
        FL.gear.nextAt=clock+2
        local ok,err=pcall(FL.gear.tick,ped,clock,save_gen)
        if not ok then FL.gear.nextAt=clock+30;log("Net marker: "..tostring(err)) end
    end
    if FL.gear then
        if inApp or FL.deckError then FL.gear.hide()
        else
            local ok,err=pcall(FL.gear.onboard,ped,save_gen,clock)
            if not ok then
                FL.gear.hide()
                FL.deckError=true
                log("Net prompt unavailable: "..tostring(err))
            end
        end
    end
    if inApp then
        spot_hold=0
        return
    end
    if catch == nil or not catch.manual then close_hint_on_cross() end

    if not catch and (vise.input.just_pressed(KEY_BASKET) or vise.input.just_pressed("F9")) then
        if vise.input.just_pressed("F9") and vise.input.is_down("SHIFT") and vise.input.is_down("CTRL") then
            remove_own_spots()
        elseif vise.input.is_down("SHIFT") then
            add_own_spot(ped)
        elseif cooler and cooler.mode == "carried" then
            put_down_cooler(ped)
        else
            toggle_basket()
        end
    end

    -- Eating
    if not catch and pad_combo(PAD_EAT) then
        try_eat(ped)
    end
    update_action(ped)
    grill_show_update()
    update_sickness(ped)
    update_line()
    update_glow(ped, dt)
    update_cooler(ped, dt)

    -- Controller: show the stock (unless a fish is waiting to be kept)
    if catch == nil and pad_combo(PAD_BASKET) then
        if cooler and cooler.mode == "carried" then
            put_down_cooler(ped)
        else
            toggle_basket()
        end
    end
    if vise.input.pad_is_down(PAD_HOLD) and vise.input.pad_is_down(PAD_SPOT) then
        spot_hold += dt
        if spot_hold >= PAD_SPOT_SECONDS then
            spot_hold = -math.huge -- only again after letting go
            add_own_spot(ped)
        end
    else
        spot_hold = 0
    end

    if catch then
        update_catch(ped, dt)
    else
        scan += dt
        if scan >= 0.15 then
            scan = 0
            local fish, species = fish_near(ped)
            if fish and species and handled[fish] == nil and not in_cooler[fish] then
                if clock < snap_block_until then
                    -- the line snapped: this fish got away
                    handled[fish] = clock
                    delete_entity(fish)
                    log("snapped fish removed: " .. species.en)
                else
                    start_catch(ped, fish, species)
                end
            end
        end
    end

    -- Forget old entries so handles can be reused.
    for h, t in handled do
        if clock - t > 60 then
            handled[h] = nil
        end
    end

    settings_check += dt
    if settings_check >= 2 then
        settings_check = 0
        refresh_game_settings()
    end

    shop_check += dt
    if shop_check >= 0.5 then
        shop_check = 0
        update_shops(ped)
    end
end)

vise.on_unload(function()
    if FL.gear then FL.gear.clear() end
    FL.stopBuyer()
    if FL.stopPhone then FL.stopPhone() end
    if FL.fleet then FL.fleet.reset() end
    FL.clearDisplay();FL.clearMap(GameUI,shops)
    if cooler and cooler.mode == "carried" then
        local ped = player()
        if ped then
            allow_gestures(ped, true)
        end
    end
    cooler_leave_world()
    grill_show_stop()
    for _, sp in shops do
        spot_grill_remove(sp)
    end
    GameUI.close_all()
    stop_sickness()
    if action ~= nil then
        local ped = player()
        if ped then
            stop_scenario(ped)
        end
        action = nil
    end
end)

log(string.format("Fishing Leonida %s ready: %d species, %d buyers, %d grill spots", VERSION, #SPECIES, #FL.directory(shops,0,0), #COOK_SPOTS))
