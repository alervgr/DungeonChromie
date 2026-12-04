-- Load each translation in isolation to catch missing entries masked by English fallback.
local function loadModule(file,D)
    assert(loadfile(file..".lua"))("DungeonChromie",D)
end
local function signature(text)
    local formats={}
    for token in text:gmatch("%%[ds]") do formats[#formats+1]=token end
    return table.concat(formats)
end
local function language(code)
    GetLocale=function() return code end
    local d={}
    loadModule("Locale",d)
    return d
end
local english=language("enUS")
for _,locale in ipairs({"esES","deDE","frFR","itIT","ptBR","ruRU","koKR","zhCN","zhTW"}) do
    local d=language(locale)
    d.L={}
    loadModule("Locales/"..locale,d)
    for k,v in pairs(english.L) do
        assert(type(d.L[k])=="string" and #d.L[k]>0,locale.." missing "..k)
        assert(signature(d.L[k])==signature(v),locale.." format "..k)
    end
    for k in pairs(d.L) do assert(english.L[k],locale.." extra "..k) end
    assert(d.displaySpec("Sin determinar")==d.L.unknown)
    assert(d.displaySpec("Escarcha")=="Escarcha")
    GetRealZoneText=function(id) return "Zone "..id end
    loadModule("Catalog",d)
    assert(#d.candidates("Zone 189",189)==4,locale)
    if locale~="esES" then
        assert(d.byKey.smlib.name=="Zone 189 · "..d.L.lib)
        assert(d.byKey.scholo.name=="Zone 289")
    end
end
local mx=language("esMX")
loadModule("Locales/esES",mx)
assert(mx.L.dungeons=="Mazmorras")
assert(language("enGB").L.groups=="Groups")
assert(language("xxXX").L.groups=="Groups")
print("OK: 10 languages, format strings, localized wings, esMX/enGB and English fallback")
