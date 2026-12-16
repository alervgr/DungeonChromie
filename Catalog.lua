local _, D = ...
D.catalog, D.byKey = {}, {}
function D.groupSize()
    if IsInRaid() then return GetNumGroupMembers() end
    return GetNumSubgroupMembers()+1
end

-- Raid unit indices span every subgroup and include the local player.
function D.groupUnits(includePlayer)
    local raid=IsInRaid()
    local size=D.groupSize()
    local index=raid and 0 or -1
    return function()
        while true do
            index=index+1
            if index>(raid and size or size-1) then return end
            local unit
            if raid then
                unit="raid"..index
                if UnitIsUnit(unit,"player") then unit="player" end
            else
                unit=index==0 and "player" or "party"..index
            end
            if includePlayer or unit~="player" then return unit end
        end
    end
end

function D.maxMembers(key)
    return key=="ubrs" and 10 or 5
end

local wingLabels={smgy="gy",smlib="lib",smarm="arm",smcat="cat",dme="east",dmw="west",
    dmn="north",lbrs="lower",ubrs="upper",strlive="living",strdead="dead"}
local mapLevelCaps={}
local function add(key, es, en, minLevel, maxLevel, map, final, family)
    local name=en
    if D.locale=="esES" then
        name=es
    elseif GetRealZoneText then
        local zone=GetRealZoneText(map)
        if zone and zone~="" then
            name=family and (zone.." · "..D.L[wingLabels[key]]) or zone
        end
    end
    local d = {key=key, name=name, es=es, en=en, map=map, final=final, family=family}
    d.minLevel,d.maxLevel=minLevel,maxLevel
    mapLevelCaps[map]=math.max(mapLevelCaps[map] or 0,maxLevel)
    D.catalog[#D.catalog+1] = d
    D.byKey[key] = d
end

add("rfc","Sima Ígnea","Ragefire Chasm",13,18,389,11519)
add("than","Salón de los Feudales","Hall of Thanes",13,20,3065)
add("lorda","Ruinas de Lordaeron","Ruins of Lordaeron",15,22,2999)
add("wc","Cuevas de los Lamentos","Wailing Caverns",15,24,43,3654)
add("dm","Minas de la Muerte","The Deadmines",17,26,36,639)
add("sfk","Castillo de Colmillo Oscuro","Shadowfang Keep",20,30,33,4275)
add("bfd","Cavernas de Brazanegra","Blackfathom Deeps",24,32,48,4829)
add("stock","Mazmorras de Ventormenta","The Stockade",24,32,34,1716)
add("dig","Excavación","Excavation Site",26,33,2998)
add("gnom","Gnomeregan","Gnomeregan",29,38,90,7800)
add("dala","Ciudad de Dalaran","City of Dalaran",28,35,2959)
add("rfk","Horado Rajacieno","Razorfen Kraul",29,38,47,4421)
add("smgy","Monasterio Escarlata · Cementerio","Scarlet Monastery: Graveyard",30,38,189,4543,"sm")
add("smlib","Monasterio Escarlata · Biblioteca","Scarlet Monastery: Library",33,41,189,6487,"sm")
add("smarm","Monasterio Escarlata · Armería","Scarlet Monastery: Armory",36,44,189,3975,"sm")
add("smcat","Monasterio Escarlata · Catedral","Scarlet Monastery: Cathedral",38,46,189,3977,"sm")
add("drown","La Ciudad Sumergida","The Drowned City",35,42,2970)
add("rfd","Zahúrda Rajacieno","Razorfen Downs",37,46,129,7358)
add("ulda","Uldaman","Uldaman",41,51,70,2748)
add("krol","Bastión Krol'dok","Krol'dok Stronghold",40,47,3039)
add("zf","Zul'Farrak","Zul'Farrak",44,54,209,7267)
add("mara","Maraudon","Maraudon",46,55,349,12201)
add("st","Templo Sumergido","The Temple of Atal'Hakkar",50,60,109,5709)
add("alcaz","Prisión de Alcaz","Alcaz Prison",48,55,2994)
add("brd","Profundidades de Roca Negra","Blackrock Depths",52,60,230,9019)
add("maw","Bastión Faucenegra","Blackmaw Hold",55,60,2974)
add("dme","La Masacre · Este","Dire Maul East",54,60,429,11492,"dire")
add("dmw","La Masacre · Oeste","Dire Maul West",56,60,429,11486,"dire")
add("dmn","La Masacre · Norte","Dire Maul North",56,60,429,11501,"dire")
add("lbrs","Cumbre de Roca Negra inferior","Lower Blackrock Spire",55,60,229,9568,"spire")
add("ubrs","Cumbre de Roca Negra superior","Upper Blackrock Spire",59,60,229,10363,"spire")
add("strlive","Stratholme · Vivos","Stratholme Living",58,60,329,10813,"strat")
add("strdead","Stratholme · No-muertos","Stratholme Undead",58,60,329,10440,"strat")
add("scholo","Scholomance","Scholomance",58,60,289,1853)
add("terr","Bancal del Creador","Shaper's Terrace",58,60,3001)

local function normalized(s)
    return (s or ""):lower():gsub("’","'"):gsub("^the ",""):gsub("^el ","")
end
function D.candidates(name, map)
    local result = {}
    for _, d in ipairs(D.catalog) do
        if normalized(name) == normalized(d.name) or normalized(name) == normalized(d.es) or normalized(name) == normalized(d.en) then
            return {d}
        end
        if map and d.map == map then result[#result+1] = d end
    end
    return result
end

-- Encounter IDs and creature IDs from DBM-Party-Forever and DBM-Party-Vanilla.
D.finalEncounter = {
    [478]="strlive", [484]="strdead",
    [2735]="rfc",
    [592]="wc",
    [2747]="dm",
    [2755]="sfk",
    [2767]="bfd",
    [2760]="stock",
    [2772]="gnom", [382]="gnom",
    [2778]="rfk",
    [2779]="smgy", [445]="smgy",
    [447]="smlib",
    [448]="smarm",
    [450]="smcat",
    [2785]="rfd",
    [554]="ulda",
    [600]="zf",
    [429]="mara",
    [493]="st", [3584]="st",
    [245]="brd", [2790]="brd",
    [346]="dme",
    [361]="dmw",
    [368]="dmn",
    [275]="lbrs",
    [3069]="ubrs",
    [2801]="scholo", [463]="scholo",
    [3496]="than",
    [3354]="lorda",
    [3482]="dig",
    [3303]="dala",
    [3479]="drown",
    [3451]="krol",
    [3409]="alcaz",
    [3334]="maw",
    [3502]="terr",
}
D.hasFinalEvent = {}
for _,key in pairs(D.finalEncounter) do D.hasFinalEvent[key]=true end
D.bossNPC = {}
for _, id in ipairs({
    639, 642, 643, 644, 645, 646, 647, 1663, 1666, 1696, 1716, 1717,
    1720, 1763, 1853, 2748, 3586, 3653, 3654, 3669, 3670, 3671, 3673, 3674,
    3872, 3886, 3887, 3914, 3927, 3974, 3975, 3976, 3977, 3983, 4274, 4275,
    4278, 4279, 4420, 4421, 4422, 4424, 4425, 4428, 4542, 4543, 4829, 4830,
    4831, 4832, 4842, 4854, 4887, 5709, 5710, 5719, 5720, 5721, 5722, 5775,
    5912, 6168, 6229, 6235, 6243, 6487, 6906, 6907, 6908, 6910, 7023, 7079,
    7206, 7228, 7267, 7271, 7272, 7273, 7275, 7291, 7354, 7355, 7356, 7357,
    7358, 7361, 7795, 7796, 7800, 8127, 8443, 8567, 8580, 8983, 9016, 9017,
    9018, 9019, 9024, 9025, 9027, 9028, 9029, 9030, 9031, 9032, 9033, 9034,
    9035, 9036, 9037, 9038, 9039, 9040, 9041, 9056, 9156, 9196, 9236, 9237,
    9319, 9499, 9502, 9537, 9543, 9568, 9736, 9816, 9938, 10220, 10264, 10268, 10339,
    10363, 10429, 10430, 10432, 10433, 10435, 10436, 10437, 10438, 10439, 10502, 10503,
    10504, 10505, 10506, 10507, 10508, 10509, 10516, 10558, 10584, 10596, 10808, 10811,
    10899, 10901, 10997, 11032, 11143, 11261, 11486, 11487, 11488, 11489, 11490, 11492,
    11496, 11501, 11517, 11518, 11519, 11520, 11622, 12201, 12203, 12225, 12236, 12258,
    13280, 13282, 13596, 13601, 14321, 14322, 14323, 14324, 14325, 14326, 14327, 16042,

}) do D.bossNPC[id] = true end

function D.levelCap(key,map)
    local dungeon=D.byKey[key]
    return dungeon and dungeon.maxLevel or mapLevelCaps[map]
end

-- Zero denotes an unverifiable roster, including old records without levels.
function D.highestLevel(members)
    local highest=0
    for _,m in ipairs(members or {}) do
        local level=tonumber(m.level)
        if not level or level<1 or level~=math.floor(level) then return 0 end
        highest=math.max(highest,level)
    end
    return highest
end

function D.levelRanked(run)
    local cap=D.levelCap(run.key)
    local level=D.highestLevel(run.members)
    return cap and level>0 and level<=cap
end
