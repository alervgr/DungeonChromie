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
-- Per character, only the highest score for each dungeon contributes.
function D.scoresFrom(runs)
    local players = {}
    for _, r in pairs(runs) do
        local score = math.max(1, math.floor(360000 / r.total))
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
