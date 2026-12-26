-- Player texts: French on a French client, English otherwise.
local _, ns = ...
local en = {
    ready = "Murloot %s: item data loaded.",
    failed = "Murloot %s: the item data could not be loaded (%s). Check that the addon \"Murloot Data\" is installed and enabled, then restart the game.",
}
local fr = {
    ready = "Murloot %s : données des objets chargées.",
    failed = "Murloot %s : impossible de charger les données des objets (%s). Vérifiez que l'addon « Murloot Data » est installé et activé, puis relancez le jeu.",
}
ns.Text = GetLocale() == "frFR" and fr or en
