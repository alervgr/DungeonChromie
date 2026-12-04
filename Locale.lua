local _, D = ...
local locale = GetLocale()
D.locale = ({esMX="esES", enGB="enUS"})[locale] or locale
D.L = {
    emperorRoute = "BRD · Emperor run",
    fullBRD = "BRD · Full clear",
    raceRoute = "Race this route",
    dungeons = "Dungeons",
    noGuild = "No guild",
    groups = "Groups",
    individual = "Individual",
    share = "Share run",
    sent = "Run shared with your party or guild.",
    shareHelp = "Select a run and join a party or guild to share it.",
    wing = "Race this wing",
    hint = "Runs known to your account.",
    ranking = "Individual ranking",
    scoring = "Scoring",
    scoreHelp = "Each dungeon or wing has a target worth 200 points. Your total adds up your best score in each.",
    scoreTarget = "200-point target",
    points = "%d.   %s     %d points",
    scoreValue = "%d points",
    member = "%s  ·  %s  ·  %s  ·  level %d",
    columns = "Boss   /   Fight   /   Elapsed",
    empty = "No runs recorded yet.",
    tooltip = "Click to open the rankings.",
    specLimit = "Use a specialization name of up to 64 bytes.",
    specLabel = "Specialization",
    finish = "Finished",
    record = "Known record",
    left = "Remaining",
    over = "Over by",
    noRecord = "No previous record",
    pickWing = "Choose a wing in /dchromie",
    startRun = "Start",
    unranked = "Run finished unranked (solo or party changed).",
    completed = "%s completed in %s.",
    boss = "Boss",
    combat = "Fight",
    unknown = "Unknown",
    gy = "Graveyard",
    lib = "Library",
    arm = "Armory",
    cat = "Cathedral",
    east = "East",
    west = "West",
    north = "North",
    lower = "Lower",
    upper = "Upper",
    living = "Living",
    dead = "Undead",
    notes = "Dungeon rankings and races against the fastest known group.",
}

-- Keep unknown specializations from older runs readable in the current locale.
function D.displaySpec(spec)
    if not spec or spec=="Sin determinar" or spec=="?" then return D.L.unknown end
    return spec
end
