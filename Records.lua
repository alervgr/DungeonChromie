local _, D = ...
function D.clock(s)
    s = math.floor(math.abs(s or 0))
    return string.format("%d:%02d", math.floor(s/60), s%60)
end
function D.boardFrom(runs,key)
    local list = {}
    for _, r in pairs(runs) do
        if r.key == key then list[#list+1] = r end
    end
    table.sort(list, function(a,b)
        if a.total == b.total then return a.id < b.id end
        return a.total < b.total
    end)
    return list
end
function D.board(key)
    return D.boardFrom(DungeonChromieDB.runs,key)
end
-- Fixed scoring targets in minutes. Sources and provisional values are listed in README.md.
local referenceMinutes={
    rfc=30, than=30, lorda=30, wc=35, dm=25,
    sfk=25, bfd=30, stock=20, dig=27.5, gnom=35,
    dala=35, rfk=25, smgy=20, smlib=25, smarm=25,
    smcat=25, drown=35, rfd=25, ulda=45, krol=45,
    zf=85, mara=60, st=65, alcaz=30, brd=60,
    maw=60, dme=30, dmw=45, dmn=40, lbrs=60,
    ubrs=60, strlive=40, strdead=35, scholo=50, terr=25,
}
function D.scoreTarget(key)
    return referenceMinutes[key]*60
end
function D.runPoints(key,seconds)
    return math.max(1,math.floor(200*D.scoreTarget(key)/seconds))
end
-- Per character, only the highest score for each dungeon contributes.
function D.scoresFrom(runs)
    local players = {}
    for _, r in pairs(runs) do
        local score = D.runPoints(r.key,r.total)
        for _, m in ipairs(r.members) do
            local p = players[m.guid] or {name=m.name, best={}, points=0, guid=m.guid}
            p.class=p.class or m.class
            local old = p.best[r.key] or 0
            if score > old then
                p.points = p.points + score - old
                p.best[r.key] = score
            end
            players[m.guid] = p
        end
    end
    local list = {}
    for _, p in pairs(players) do list[#list+1] = p end
    table.sort(list,function(a,b)
        if a.points == b.points then return a.guid < b.guid end
        return a.points > b.points
    end)
    return list
end
function D.scores()
    return D.scoresFrom(DungeonChromieDB.runs)
end
function D.save(r)
    if DungeonChromieDB.runs[r.id] then return end
    -- Clients can observe the same kill on either side of a server-second boundary.
    local reporter,key,stamp=r.id:match("^([^:]+):([^:]+):(%d+)$")
    if reporter and key==r.key then
        for offset=-2,2 do
            if DungeonChromieDB.runs[reporter..":"..key..":"..(tonumber(stamp)+offset)] then return end
        end
    end
    DungeonChromieDB.runs[r.id] = r
    local live=DungeonChromieSession
    if live and not live.done and live.key==r.key and (not live.target or r.total<live.target.total) then
        live.target=r
        live.delta=nil
    end
    if D.refresh then D.refresh() end
    return true
end
