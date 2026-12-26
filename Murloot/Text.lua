-- Player texts: French on a French client, English otherwise.
local _, ns = ...
local en = {
    usage = "Murloot %s: type /murloot and an item name, in English or French.",
    failed = "Murloot %s: the item data could not be loaded (%s). Check that the addon \"Murloot Data\" is installed and enabled, then restart the game.",
    damaged = "Murloot %s: the item data is damaged or does not fit this version. Install Murloot again, then restart the game.",
    short = "Murloot: type at least 2 letters.",
    none = "Murloot: no item has this name.",
    found = "Murloot, items found: %s",
    first = "Murloot, items found: %s. The first %s:",
    pair = "%s: %s",
    tally = "%s of %s corpses",
    level = "level %s",
    others = "other mobs: %s",
    unnamed = "Unknown mob",
    noDrop = "No recorded drop",
    world = "World drop, mobs of level %s, about 1 in %s kills",
}
local fr = {
    usage = "Murloot %s : tapez /murloot et un nom d'objet, en français ou en anglais.",
    failed = "Murloot %s : impossible de charger les données des objets (%s). Vérifiez que l'addon « Murloot Data » est installé et activé, puis relancez le jeu.",
    damaged = "Murloot %s : les données des objets sont abîmées ou ne vont pas avec cette version. Réinstallez Murloot, puis relancez le jeu.",
    short = "Murloot : tapez au moins 2 lettres.",
    none = "Murloot : aucun objet ne porte ce nom.",
    found = "Murloot, objets trouvés : %s",
    first = "Murloot, objets trouvés : %s. Les %s premiers :",
    pair = "%s : %s",
    tally = "%s sur %s corps",
    level = "niveau %s",
    others = "autres monstres : %s",
    unnamed = "Monstre inconnu",
    noDrop = "Aucun butin connu",
    world = "Butin mondial, monstres de niveau %s, environ 1 fois sur %s monstres tués",
}
ns.Text = GetLocale() == "frFR" and fr or en
