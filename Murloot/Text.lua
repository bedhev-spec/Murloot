-- Player texts: French on a French client, English otherwise.
local _, ns = ...
local en = {
    ready = "Murloot %s: item data loaded.",
    failed = "Murloot %s: the item data could not be loaded (%s). Enable the addon \"Murloot Data\", then type /reload.",
}
local fr = {
    ready = "Murloot %s : données des objets chargées.",
    failed = "Murloot %s : impossible de charger les données des objets (%s). Activez l'addon « Murloot Data », puis tapez /reload.",
}
ns.Text = GetLocale() == "frFR" and fr or en
