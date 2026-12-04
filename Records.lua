local _, D = ...
function D.clock(s)
    s = math.floor(math.abs(s or 0))
    return string.format("%d:%02d", math.floor(s/60), s%60)
end
-- BRD's 19 encounters in journal order, Gerstahn through Emperor Thaurissan.
-- The Ring of Law variants share one encounter; the Seven can also be proven
-- by all seven distinct NPC kills on clients that only report combat-log IDs.
local brdEncounter={
    n9018=227,n9025=228,n9319=229,n9027=230,n9028=230,n9029=230,n9030=230,n9031=230,n9032=230,
    n9024=231,n9017=232,n9041=233,n9056=234,n9016=235,n9033=236,n8983=237,n9537=238,
    n9502=239,n9543=240,n9499=241,n9156=242,n9938=244,n9019=245,e2790=245,
}
for id=227,245 do brdEncounter["e"..id]=id end
local seven={n9034=true,n9035=true,n9036=true,n9037=true,n9038=true,n9039=true,n9040=true}
function D.isFullBRD(run)
    if run.key~="brd" or not run.splits or #run.splits<19 then return false end
    local seen,spirits={},{}
    local count,spiritCount=0,0
    for _,split in ipairs(run.splits) do
        local id=split.id
        local encounter=brdEncounter[id]
        if seven[id] and not spirits[id] then
            spirits[id]=true
            spiritCount=spiritCount+1
            if spiritCount==7 then encounter=243 end
        end
        if encounter and not seen[encounter] then
            seen[encounter]=true
            count=count+1
        end
    end
    return count==19
end
-- Compare recorded encounters across locales, independent of kill order.
local function routeSignature(run)
    local ids,seen,spirits={},{},{}
    for _,split in ipairs(run.splits or {}) do
        local id=split.id
        if type(id)~="string" or not id:match("^[en]%d+$") then return end
        if run.key=="brd" and seven[id] then
            spirits[id]=true
        else
            seen[D.encounterAlias[id] or id]=true
        end
    end
    local count=0
    for _ in pairs(spirits) do count=count+1 end
    if count==7 then seen.e243=true end
    if not seen.e243 then
        for id in pairs(spirits) do seen[id]=true end
    end
    for id in pairs(seen) do ids[#ids+1]=id end
    if #ids==0 then return end
    table.sort(ids)
    return table.concat(ids,",")
end
D.routeSignature=routeSignature
function D.boardFrom(runs,key,route,signature)
    local list = {}
    for _, r in pairs(runs) do
        if r.key == key and (route~="full" or D.isFullBRD(r)) and
            (not signature or routeSignature(r)==signature) then list[#list+1] = r end
    end
    table.sort(list, function(a,b)
        if a.total == b.total then return a.id < b.id end
        return a.total < b.total
    end)
    return list
end
function D.board(key,route,signature)
    return D.boardFrom(DungeonChromieDB.entryRuns,key,route,signature)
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
function D.scoreTarget(key,route)
    if key=="brd" and route=="full" then return 7200 end
    return referenceMinutes[key]*60
end
function D.runPoints(key,seconds,route)
    return math.max(1,math.floor(200*D.scoreTarget(key,route)/seconds))
end
-- Per character, only the highest score for each dungeon contributes.
function D.scoresFrom(runs)
    local players = {}
    for _, r in pairs(runs) do
        local score = D.runPoints(r.key,r.total,D.isFullBRD(r) and "full" or nil)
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
    return D.scoresFrom(DungeonChromieDB.entryRuns)
end
function D.save(r)
    if DungeonChromieDB.entryRuns[r.id] then return end
    -- Clients can observe the same kill on either side of a server-second boundary.
    local reporter,key,stamp=r.id:match("^([^:]+):([^:]+):(%d+)$")
    if reporter and key==r.key then
        for offset=-2,2 do
            if DungeonChromieDB.entryRuns[reporter..":"..key..":"..(tonumber(stamp)+offset)] then return end
        end
    end
    DungeonChromieDB.entryRuns[r.id] = r
    local live=DungeonChromieSession
    if live and not live.done and live.key==r.key and
        (live.route~="full" or D.isFullBRD(r)) and
        (not live.signature or routeSignature(r)==live.signature) and (not live.target or r.total<live.target.total) then
        live.target=r
        live.delta=nil
    end
    if D.refresh then D.refresh() end
    return true
end
