-- Typed text in lower case without accents: "Étoffe" and "etoffe" find the same items.
-- tools/names.py folds the names the same way; tests/names_spec.lua compares both.
local _, ns = ...
local Fold = {}
ns.Fold = Fold

local plain = { ["œ"] = "oe", ["Œ"] = "oe", ["’"] = "'", ["–"] = "-", ["…"] = "...", ["\194\160"] = " " }
for letter, accented in pairs({
    a = "àáâãäåÀÁÂÃÄÅ", c = "çÇ", e = "èéêëÈÉÊË", i = "ìíîïÌÍÎÏ", n = "ñÑ", o = "òóôõöÒÓÔÕÖ", u = "ùúûüÙÚÛÜ", y = "ýÿÝŸ",
}) do
    for sign in accented:gmatch("[\194-\244][\128-\191]+") do plain[sign] = letter end
end

function Fold.text(text)
    return (text:gsub("[\194-\244][\128-\191]+", plain):lower())
end
