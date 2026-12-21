local _, D = ...

-- A complete snapshot includes empty slots' talents as well as purchased ranks.
-- Each branch carries its display identity, spent points and normalized grid.
local function treeSnapshot(config,tree)
    local api=C_Traits
    if not api.GetGroupDisplayInfoByTreeID then return end
    local groups,byID,ids={},{},{}
    for _,g in ipairs(api.GetGroupDisplayInfoByTreeID(tree) or {}) do
        if g.groupID and g.displayName and g.displayName~="" then
            local branch={id=g.groupID,name=g.displayName,order=g.orderIndex or g.groupID,nodes={}}
            groups[#groups+1]=branch
            byID[g.groupID]=branch
            ids[#ids+1]=g.groupID
        end
    end
    if #groups~=3 then return end
    table.sort(groups,function(a,b)
        if a.order==b.order then return a.id<b.id end
        return a.order<b.order
    end)
    if api.GetGroupCurrencyInfo then
        local ok,currencies=pcall(api.GetGroupCurrencyInfo,config,ids)
        for _,value in ipairs(ok and currencies or {}) do
            local group=byID[value.traitNodeGroupID]
            local currency=value.currencyInfos and value.currencyInfos[1]
            if group and currency then group.points=currency.spent or currency.spentInTree end
        end
    end
    local levels={}
    for _,id in ipairs(api.GetTreeNodes(tree)) do
        local n=api.GetNodeInfo(config,id)
        if not n then return end
        for _,groupID in ipairs(n.groupIDs or {}) do
            local group=byID[groupID]
            if group and n.isVisible~=false then
                local entryID=n.activeEntry and n.activeEntry.entryID or n.entryIDs and n.entryIDs[1]
                if entryID then
                    local entry=api.GetEntryInfo(config,entryID)
                    local def=entry and entry.definitionID and api.GetDefinitionInfo(entry.definitionID)
                    local spell=def and (def.spellID or def.overriddenSpellID)
                    if not spell or not n.posX or not n.posY then return end
                    local rank=math.max(n.activeRank or 0,n.ranksPurchased or 0)
                    local maximum=n.maxRanks or entry.maxRanks
                    if not rank or not maximum or maximum<1 or rank>maximum then return end
                    table.insert(group.nodes,{x=n.posX,y=n.posY,id=spell,nodeID=id,rank=rank,max=maximum,
                        edges=n.visibleEdges or {}})
                    levels[n.posY]=true
                end
                break
            end
        end
    end
    local function coordinates(values)
        local sorted={}
        for value in pairs(values) do sorted[#sorted+1]=value end
        table.sort(sorted)
        local result={}
        for i,value in ipairs(sorted) do result[value]=i end
        return result
    end
    local rows=coordinates(levels)
    local encoded={}
    for _,g in ipairs(groups) do
        if #g.nodes==0 then return end
        local xs,sum={},0
        for _,n in ipairs(g.nodes) do xs[n.x]=true sum=sum+n.rank end
        local cols=coordinates(xs)
        table.sort(g.nodes,function(a,b)
            if a.y==b.y then return a.x<b.x end
            return a.y<b.y
        end)
        local parts,indices={},{}
        for i,n in ipairs(g.nodes) do indices[n.nodeID]=i end
        for _,n in ipairs(g.nodes) do
            local fields={cols[n.x],rows[n.y],n.id,n.rank,n.max}
            local links={}
            for _,edge in ipairs(n.edges) do
                local index=indices[edge.targetNode]
                if index and (edge.type==2 or edge.type==3) then links[#links+1]=index end
            end
            table.sort(links)
            local token=table.concat(fields,":")
            if #links>0 then token=token.."+"..table.concat(links,"+") end
            parts[#parts+1]=token
        end
        local name=g.name:gsub("[%c|;/~]"," ")
        encoded[#encoded+1]=table.concat({tree,g.id,name,g.points or sum,table.concat(parts,",")},"~")
    end
    return "@"..table.concat(encoded,"/")
end

function D.decodeTrees(data)
    if type(data)~="string" or data:sub(1,1)~="@" or #data>4500 then return end
    local groups={}
    for group in (data:sub(2).."/"):gmatch("(.-)/") do
        local tree,id,name,points,nodes=group:match("^(%d+)~(%d+)~([^~;/|%c]+)~(%d+)~(.+)$")
        if not tree or #tree>9 or #id>9 or #name>96 or #points>3 or #groups>=3 then return end
        local g={tree=tonumber(tree),id=tonumber(id),name=name,points=tonumber(points),nodes={},cols=1,rows=1}
        local occupied={}
        for token in (nodes..","):gmatch("(.-),") do
            local values,edges=token:match("^([^+]+)(.*)$")
            local x,y,spell,rank,max=(values or ""):match("^(%d+):(%d+):(%d+):(%d+):(%d+)$")
            if not x or #spell>9 then return end
            x,y,spell,rank,max=tonumber(x),tonumber(y),tonumber(spell),tonumber(rank),tonumber(max)
            if x<1 or x>8 or y<1 or y>12 or max<1 or max>99 or rank>max or spell<1 then return end
            local slot=y*10+x
            if occupied[slot] then return end
            occupied[slot]=true
            g.cols,g.rows=math.max(g.cols,x),math.max(g.rows,y)
            local links={}
            while edges~="" do
                local target,rest=edges:match("^%+(%d+)(.*)$")
                if not target or #target>2 or #links>=8 then return end
                links[#links+1]=tonumber(target)
                edges=rest
            end
            g.nodes[#g.nodes+1]={x=x,y=y,spell=spell,rank=rank,max=max,links=links}
        end
        for i,n in ipairs(g.nodes) do
            for _,target in ipairs(n.links) do
                if not g.nodes[target] or target==i then return end
            end
        end
        groups[#groups+1]=g
    end
    if #groups==3 then return groups end
end

-- Resolve from this run's snapshot, including records received from peers.
-- Keep the stored spec intact so a later report can supply a confirmed one.
function D.memberSpec(m)
    local spec=D.displaySpec(m.spec)
    if spec~=D.L.unknown and spec~="Unknown" and spec~="" then return spec end
    local groups=D.decodeTrees(m.talents)
    local best,highest=nil,0
    for _,g in ipairs(groups or {}) do
        local points=g.points
        if points==0 then
            -- Some inspect configs expose ranks but return zero branch currency.
            for _,node in ipairs(g.nodes) do points=points+node.rank end
        end
        if points>highest then best,highest=g,points
        elseif points==highest then best=nil end
    end
    if not best then return D.L.unknown end
    local name=best.name
    if C_Traits and C_Traits.GetGroupDisplayInfoByTreeID then
        local ok,info=pcall(C_Traits.GetGroupDisplayInfoByTreeID,best.tree)
        for _,group in ipairs(ok and info or {}) do
            if group.groupID==best.id and group.displayName and group.displayName~="" then
                name=group.displayName
                break
            end
        end
    end
    return "≈ "..name
end

local function snapshot(config)
    local traits=C_Traits
    local info=traits.GetConfigInfo(config)
    for _,tree in ipairs(info.treeIDs) do
        local ok,encoded=pcall(treeSnapshot,config,tree)
        if ok and encoded and D.decodeTrees(encoded) then return encoded end
    end
    local entries={}
    for _,tree in ipairs(info.treeIDs) do
        for _,id in ipairs(traits.GetTreeNodes(tree)) do
            local node=traits.GetNodeInfo(config,id)
            local active=node and node.activeEntry
            local rank=node and (node.activeRank or node.ranksPurchased)
            if active and rank and rank>0 then
                local entry=traits.GetEntryInfo(config,active.entryID)
                local definition=entry and traits.GetDefinitionInfo(entry.definitionID)
                if definition and definition.spellID then
                    entries[#entries+1]=definition.spellID..":"..rank
                end
            end
        end
    end
    table.sort(entries)
    if #entries>0 then return table.concat(entries,",") end
end

function D.readTalents(inspect)
    if not C_Traits then return end
    local ok,result=pcall(function()
        local config
        if inspect then
            config=Constants and Constants.TraitConsts and Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID or -1
        else
            config=C_ClassTalents and C_ClassTalents.GetActiveConfigID()
            if not config and C_SpecializationInfo then
                config=C_SpecializationInfo.GetCombatConfigIDForSpecGroup(C_SpecializationInfo.GetActiveSpecGroup())
            end
        end
        if config then return snapshot(config) end
    end)
    if ok then return result end
end

-- Forever's Details windows use numbered Damage Meter sessions. The classic
-- Details history may still be empty when the encounter-end event arrives.
local function nativeMeter()
    local dm=Details and Details.DM
    if dm and dm.GetAvailableCombatSessions and dm.GetCombatSessionFromID then return dm end
end
local function readable(v)
    return not issecretvalue or not issecretvalue(v)
end
local function sessions(dm)
    local ok,list=pcall(dm.GetAvailableCombatSessions)
    if ok and readable(list) and type(list)=="table" then return list end
end
function D.markMeterEntry(r)
    local dm=nativeMeter()
    local list=dm and sessions(dm)
    if not list then return end
    r.meterBaseline=r.meterBaseline or {}
    for _,s in ipairs(list) do
        if readable(s.sessionID) and s.sessionID then r.meterBaseline[s.sessionID]=true end
    end
end

local function trackSessions(r,dm)
    local list=sessions(dm)
    if not list then return end
    r.meterNative=r.meterNative or {}
    local latest
    for _,s in ipairs(list) do
        local id=s.sessionID
        if readable(id) and id and not r.meterBaseline[id] then
            local item=r.meterNative[id]
            local kill=r.meterPendingKill
            local lateKill=kill and r==DungeonChromieSession and not r.outside
                and GetTime()-kill.time<=8 and readable(s.name) and s.name==kill.name
            if not item and (not r.meterFrozen or lateKill) then
                item={seen=GetTime()}
                r.meterNative[id]=item
            end
            if item then
                if readable(s.name) and s.name then item.name=s.name end
                if lateKill and not item.boss and
                    (id==kill.candidate or item.seen>=kill.time and id~=kill.previous) then
                    item.boss=kill.id
                    r.meterPendingKill=nil
                end
                latest=id
            end
        end
    end
    return latest
end

function D.markMeterBoss(r,split)
    local dm=nativeMeter()
    if not dm or not r.meterBaseline or not r.start then return end
    local id=trackSessions(r,dm)
    local item=id and r.meterNative[id]
    local ended=r.meterStart+split.at
    local kill={name=split.name,id=split.id,time=GetTime(),previous=id}
    r.meterPendingKill=kill
    if not item or item.boss then return end
    -- A wipe against the same boss can have the same display name. Require
    -- the latest segment to belong to the successful attempt when timed.
    if split.duration and item.seen<ended-split.duration-3 then return end
    kill.candidate=id
    if item.name==split.name or (split.duration and math.abs(item.seen-(ended-split.duration))<=4) then
        item.boss=split.id
        r.meterPendingKill=nil
    end
end

local function readMetric(dm,id,attribute,byGUID,byName)
    local session=dm.GetCombatSessionFromID(id,attribute)
    if not readable(session) or not session then return end
    local sources=session.combatSources
    if not readable(sources) or not sources then return end
    local values={}
    for _,source in ipairs(sources) do
        local guid,name,n=source.sourceGUID,source.name,source.totalAmount
        local member
        if readable(guid) and guid and byGUID[guid] then member=guid
        elseif readable(guid) and not guid then
            if source.isLocalPlayer then member=byGUID[UnitGUID("player")]
            elseif readable(name) then member=byName[name] end
        end
        if member and readable(n) and type(n)=="number" and n>=0 then values[member]=math.floor(n) end
    end
    return values
end

local function collectNative(r,dm)
    local latest=trackSessions(r,dm)
    if InCombatLockdown and InCombatLockdown() then return end
    local byGUID,byName={},{}
    for _,m in ipairs(r.members) do
        byGUID[m.guid]=m.guid
        if m.name then
            if byName[m.name]==nil then byName[m.name]=m.guid else byName[m.name]=false end
        end
    end
    r.meterSegments=r.meterSegments or {}
    for id,item in pairs(r.meterNative or {}) do
        local key="session"..id
        local segment=r.meterSegments[key] or {values={}}
        if not item.complete or id==latest then
            local complete=true
            for i,attribute in ipairs({0,2}) do
                local ok,values=pcall(readMetric,dm,id,attribute,byGUID,byName)
                if ok and values then
                    for guid,n in pairs(values) do
                        local v=segment.values[guid] or {}
                        segment.values[guid]=v
                        v[i]=n
                    end
                else complete=false end
            end
            item.complete=complete and id~=latest and next(segment.values)~=nil
        end
        segment.boss=item.boss
        r.meterSegments[key]=segment
    end
end

-- Keep independent totals for completed Details segments, even after Details
-- evicts them. Re-reading a segment replaces its snapshot after parser updates.
local function collect(r)
    if not Details or not r.start or not r.meterStart then return end
    local dm=nativeMeter()
    if dm and r.meterBaseline then return collectNative(r,dm) end
    if not Details.GetCombatSegments then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local cutoff=r.meterEnd or GetTime()
    local members={}
    for _,m in ipairs(r.members) do members[m.guid]=true end
    for _,combat in ipairs(Details:GetCombatSegments()) do
        local start,stop=combat:GetStartTime(),combat:GetEndTime()
        if combat.mapId==r.map and not combat.is_mythic_dungeon_segment and start and stop and
            start>=r.meterStart-1 and start<=cutoff and stop>=start and stop<=cutoff+8 then
            local values={}
            for attribute=1,2 do
                for _,actor in combat:GetContainer(attribute):ListActors() do
                    if members[actor.serial] and type(actor.total)=="number" and actor.total>=0 then
                        local v=values[actor.serial] or {}
                        values[actor.serial]=v
                        v[attribute]=math.floor(actor.total)
                    end
                end
            end
            if next(values) then
                local boss=combat:GetBossInfo()
                local segment={values=values}
                if boss and boss.killed then
                    segment.boss=boss.id and "e"..boss.id
                    segment.name=boss.name
                end
                r.meterSegments=r.meterSegments or {}
                r.meterSegments[start]=segment
            end
        end
    end
end
C_Timer.NewTicker(2,function()
    local r=DungeonChromieSession
    if r and not r.done and not r.outside then pcall(collect,r) end
end)

-- Reports from different meters cover overlapping fights. Keep the highest
-- observed total for each metric instead of adding duplicate observations.
local function mergeStats(old,new)
    old=old or {}
    for i,n in pairs(new) do old[i]=math.max(old[i] or 0,n) end
    return old
end

function D.finalizeMeter(r)
    pcall(collect,r)
    if not r.meterSegments then return end
    for _,m in ipairs(r.members) do
        local totals={}
        for _,segment in pairs(r.meterSegments) do
            local v=segment.values[m.guid]
            if v then
                for i=1,2 do
                    if v[i] then totals[i]=(totals[i] or 0)+v[i] end
                end
                for _,s in ipairs(r.splits) do
                    if segment.boss==s.id or segment.name==s.name then
                        m.bossStats=m.bossStats or {}
                        m.bossStats[s.id]=mergeStats(m.bossStats[s.id],v)
                    end
                end
            end
        end
        if next(totals) then m.stats=mergeStats(m.stats,totals) end
    end
end

-- The member extension travels after the legacy run, so older receivers
-- still accept the original header, roster, splits and end marker.
function D.memberData(m)
    local fields={}
    if m.missedBoss then fields[#fields+1]="L" end
    if m.talents then fields[#fields+1]=(m.selfBuild and "T" or "I")..m.talents end
    local function append(key,v)
        fields[#fields+1]=key.."="..(v[1] or "-")..","..(v[2] or "-")
    end
    if m.stats then append("r",m.stats) end
    for key,v in pairs(m.bossStats or {}) do append(key,v) end
    table.sort(fields)
    return table.concat(fields,";")
end

function D.mergeMemberData(m,data,run)
    local talents,owner,stats,bossStats,missedBoss
    for field in data:gmatch("[^;]+") do
        local tag=field:sub(1,1)
        if field=="L" then
            missedBoss=true
        elseif tag=="T" or tag=="I" then
            talents,owner=field:sub(2),tag=="T"
            if talents:sub(1,1)=="@" then
                if not D.decodeTrees(talents) then return end
            else
                if #talents>2500 then return end
                for pair in (talents..","):gmatch("(.-),") do
                    local id,rank=pair:match("^(%d+):(%d+)$")
                    if not id or #id>9 or #rank>2 or tonumber(rank)<1 then return end
                end
            end
        else
            local key,a,b=field:match("^([%w]+)=([%d%-]+),([%d%-]+)$")
            if not key then return end
            local v={}
            for i,n in ipairs({a,b}) do
                if n~="-" then
                    if not n:match("^%d+$") or #n>14 then return end
                    v[i]=tonumber(n)
                end
            end
            if key=="r" then stats=v else
                local found=false
                for _,s in ipairs(run.splits) do if key==s.id then found=true break end end
                if not found then return end
                bossStats=bossStats or {}
                bossStats[key]=v
            end
        end
    end
    if missedBoss then m.missedBoss=true end
    if talents and (not m.talents or owner and not m.selfBuild or
        owner==(m.selfBuild==true) and talents>m.talents) then
        m.talents,m.selfBuild=talents,owner
    end
    if stats then m.stats=mergeStats(m.stats,stats) end
    for k,v in pairs(bossStats or {}) do
        m.bossStats=m.bossStats or {}
        m.bossStats[k]=mergeStats(m.bossStats[k],v)
    end
end
