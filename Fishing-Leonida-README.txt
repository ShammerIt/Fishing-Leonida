Fishing Leonida 0.9.2 | Test build

For single-player use. This full package includes the mod's own files.
The development setup uses game build 1.0.2.1 and VISE 1.2.0 with the
Luau loader and standard scripts/lib modules. The game, runner and VISE
are separate. VISE releases are at https://github.com/letilav0/VISE/releases

Installation
1. Make a separate story save. Exit the game and back up existing mod files.
2. Extract to a temporary folder. Locate the runner folder that contains
   vise_core.dll, scripts and plugins.
3. Merge this package's scripts folder into that runner folder. Replace
   matching Fishing Leonida files. Do not replace the whole scripts folder.
4. Use only one fishing script. Move older Fish Basket and duplicate
   Fishing Leonida scripts outside scripts before starting. Avoid running
   another marina manager for the same boats. Leave your save files intact.

Off the Grid is optional. Its cooking menu can use fish from your catch.
Patasnijak_FishScale.asi is optional and not included. If using it for
native weights and line features, leave the original Fish Basket script
disabled. No personal configuration or saved fleet comes in this archive.

Getting started
Open Fishing Leonida on the phone. Look for a cooler at the outdoor
goods counter. F8 opens the catch menu. Market Report, special orders
and buyer prices help you decide what to keep. My boats has a rotating
marketplace. A particular hull may be absent on a given day.

Commercial fishing
A fish cooler is required. Slow down, move at least 200 m away from
a marina and leave the helm. With your rod put away, stand at the aft
winch, hold D-pad Right and tap Cross as resistance increases. Return to
the buoy to haul. The phone helps locate gear and calibrate the winch.

Commercial fishing > Sonar appearance
Classic is the initial setting. Highlight A Offshore Performance,
B Night Charter, C Vice Marine or D Hybrid for an illustrative preview.
Select to save, then use Circle to return. Auto range is independent
and defaults to Off. When enabled, the chart adjusts to 3, 5, 10 or 15 m
based on the latest bottom reading. The gold line marks a measured
bottom in range. A deeper bottom still gets a numeric depth. Missing
bottom data shows dashes. The chart covers at most the upper 15 m.
Only actual contacts are plotted. The finder uses the existing sweep
interval and works at slow speed outside the active net area.

Boat calibration
On board each stationary workboat, open Commercial fishing for model
length and width in meters. These are game model bounds. If no valid
measurement is available the app reports that. Stand beside the pulley
on the aft deck and select Set winch here. Reopen to verify the saved
position. Reset winch position restores the default for that model.
The three workboats include sonar and can deploy nets. Smaller fishing
boats require a portable finder for sonar and cannot deploy a net.
All three boats now start at calibrated positions. Existing custom
settings take precedence. When the app cannot identify the floor under
your feet, it checks for contact with your last vehicle and probes for
a vehicle directly under loose deck gear. Reopen Commercial fishing on
bare deck if needed. A preview in vise.log records the candidate location.
Only a successful Set winch here saves the position.

Livewell bonuses in addition to your fish cooler
Hemming +36, Fortune +54, Cretacean +72
Rhode +30, Sea Enchantress +24, L35P +20, Bombora +12
L20S +8, Airgator +8

Test build notes
Fortune uses an initial reference value of $34,500 and a 35 m
retrieval distance. Fortune, Rhode and Sea
Enchantress have text listings until their own photos are available.
Older versions may not read fleet records containing the new hulls.
Keep the credits file with the mod. To uninstall, close the game and remove
only files named in the accompanying manifest. Restore previous files from
your backup if needed. A story save from before the update is the safest
way to return to an older version. Do not delete shared VISE libraries.
