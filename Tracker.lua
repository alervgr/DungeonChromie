local _, D = ...
local L = D.L
local events = CreateFrame("Frame")
local encounters, bossUnits, specs = {}, {}, {}
local function now() return GetServerTime() end
function D.say(msg) print("|cffffcb65DungeonChromie|r  "..msg) end

-- Forever exposes the class as a specialization. The actual branches have
-- localized names and separate spent-point totals in the active trait config.
local function talentBranch(inspectConfig)
    local traits=C_Traits
    if not traits or not traits.GetConfigInfo or not traits.GetGroupDisplayInfoByTreeID or not traits.GetGroupCurrencyInfo then return end
    local config=inspectConfig or C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_ClassTalents.GetActiveConfigID()
    local api=C_SpecializationInfo
    if not config and api and api.GetActiveSpecGroup and api.GetCombatConfigIDForSpecGroup then
        local group=api.GetActiveSpecGroup()
        if group then config=api.GetCombatConfigIDForSpecGroup(group) end
    end
    local info=config and traits.GetConfigInfo(config)
    local winner,points,order=nil,0,math.huge
    local tied=false
    for _,tree in ipairs(info and info.treeIDs or {}) do
        local names,ids={},{}
        for _,g in ipairs(traits.GetGroupDisplayInfoByTreeID(tree) or {}) do
            if g.displayName and g.displayName~="" and g.groupID then
                names[g.groupID]=g
                ids[#ids+1]=g.groupID
            end
        end
        if #ids>0 then
            for _,entry in ipairs(traits.GetGroupCurrencyInfo(config,ids) or {}) do
                local group=names[entry.traitNodeGroupID]
                local currency=entry.currencyInfos and entry.currencyInfos[1]
                local spent=currency and (currency.spent or currency.spentInTree) or 0
                if group and spent>0 then
                    local index=group.orderIndex or group.groupID
                    if spent>=points then tied=spent==points end
                    if spent>points or (spent==points and index<order) then
                        winner,points,order=group.displayName,spent,index
                    end
                end
            end
        end
    end
    if inspectConfig and tied then return end
    return winner
end

local function distinctSpec(name,unit)
    local class,token=UnitClass(unit)
    if type(name)=="string" and name~="" and name~=class and name:upper()~=token then
        return name
    end
end

local function ownSpec()
    local branch=talentBranch()
    if branch then return branch end
    local best, points = nil, 0
    local legacy=GetTalentTabInfo and GetNumTalentTabs and not (C_Traits and C_Traits.GetGroupCurrencyInfo)
    for tab=1,(legacy and GetNumTalentTabs() or 0) do
        local first, second, third, _, fifth = GetTalentTabInfo(tab)
        local name,spent = second,fifth
        if type(first)=="string" then name,spent=first,third end
        if type(spent)=="number" and spent > points then best,points=name,spent end
    end
    if best then return best end
    local declared=DungeonChromieDB and DungeonChromieDB.specs and DungeonChromieDB.specs[UnitGUID("player")]
    if distinctSpec(declared,"player") then return declared end
    local api=C_SpecializationInfo or {}
    local get=api.GetSpecialization or GetSpecialization
    local info=api.GetSpecializationInfo or GetSpecializationInfo
    local index=get and get()
    if index and info then
        local first,name=info(index)
        if type(first)=="table" then name=first.name end
        if distinctSpec(name,"player") then return name end
    end
    return "?"
end
D.ownSpec = ownSpec

local function inspectSpec(unit)
    local api=C_SpecializationInfo or {}
    local get=api.GetInspectSpecialization or GetInspectSpecialization
    local info=api.GetSpecializationInfoByID or GetSpecializationInfoByID
    if not get or not info then return end
    local id=get(unit)
    if id and id>0 then
        local first,name=info(id)
        if type(first)=="table" then name=first.name end
        return distinctSpec(name,unit)
    end
end

local function members()
    local list = {}
    for u in D.groupUnits(true) do
        local guid = UnitGUID(u)
        if guid then
            local name, suffix = (UnitNameUnmodified or UnitName)(u)
            if name and suffix and suffix~="" then
                local sep = Constants and Constants.CharacterNameSeparatorConsts
                name = name .. (RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() and
                    (sep and sep.CHARACTERNAME_SURNAME_SEPARATOR or " ") or "-") ..suffix
            end
            local spec = u=="player" and ownSpec() or specs[guid]
            if not spec then spec=inspectSpec(u) end
            local _,class=UnitClass(u)
            list[#list+1]={guid=guid,class=class,name=name or "?",race=UnitRace(u) or "?",
                spec=spec or "?",level=math.max(0,UnitLevel(u) or 0)}
        end
    end
    return list
end

function D.noteSpec(guid,spec)
    specs[guid]=spec
    local r=DungeonChromieSession
    if r and r.start and not r.done then
        for _,m in ipairs(r.members) do if m.guid==guid then m.spec=spec end end
    end
end

-- Inspect one nearby party member at a time, leaving the player's inspect window alone.
local requested,attempted=nil,{}
C_Timer.NewTicker(3,function()
    local r=DungeonChromieSession
    if not r or r.done or r.outside or not NotifyInspect or not CanInspect or
        InCombatLockdown() or (InspectFrame and InspectFrame:IsShown()) then return end
    for unit in D.groupUnits(false) do
        local guid=UnitGUID(unit)
        local needsBuild=false
        for _,m in ipairs(r.members) do
            if m.guid==guid and not m.talents then needsBuild=true break end
        end
        if guid and (needsBuild or not specs[guid] or (specs[guid]=="?" or specs[guid]=="Sin determinar")) and
            now()-(attempted[guid] or 0)>24 and CanInspect(unit) and CheckInteractDistance(unit,1) then
            requested,attempted[guid]=guid,now()
            NotifyInspect(unit)
            return
        end
    end
end)

local function choose(key)
    local r=DungeonChromieSession
    if r.key and r.key~=key then
        r.route,r.signature,r.delta,r.wingFinish=nil,nil,nil,nil
    end
    r.key=key
    r.target=D.board(key)[1]
    if D.requestRecord then D.requestRecord(key,r.target) end
    D.selected=key
    if D.refresh then D.refresh() end
end
function D.raceRoute(key,route,signature)
    local r=DungeonChromieSession
    if not r or r.key~=key or r.done or r.outside then return end
    r.route,r.signature=route,signature
    r.delta=nil
    r.target=D.board(key,route,signature)[1]
    D.requestRecord(key,r.target,route,signature)
    D.refresh()
end
function D.chooseWing(key)
    local r=DungeonChromieSession
    if r and not r.outside and not r.done and r.key~=key and D.byKey[key] and
        (r.unknown or D.byKey[key].map==r.map) then choose(key) end
end

local outside=false
local resetMessages={}
local function groupKey(list)
    local ids={}
    for _,m in ipairs(list) do ids[#ids+1]=m.guid end
    table.sort(ids)
    return table.concat(ids,",")
end

local function readable(value)
    return not issecretvalue or not issecretvalue(value)
end

local function worldPosition(unit)
    if not UnitPosition then return end
    local ok,x,y,z,map=pcall(UnitPosition,unit)
    if ok and readable(x) and readable(y) and readable(z) and readable(map) and
        type(x)=="number" and type(y)=="number" and (x~=0 or y~=0) then
        return x,y,z,map
    end
end

-- Keep floor-map positions in their own coordinate space. Outdoor portal
-- pins and coordinates from a different floor cannot establish proximity.
local function readFloorPosition(unit)
    if not C_Map or not Enum or not Enum.UIMapType or not C_Map.GetBestMapForUnit
        or not C_Map.GetMapInfo or not C_Map.GetPlayerMapPosition
        or not C_Map.GetMapWorldSize then return end
    local id=C_Map.GetBestMapForUnit(unit)
    local info=id and C_Map.GetMapInfo(id)
    if not info or info.mapType~=Enum.UIMapType.Dungeon then return end
    local pos=C_Map.GetPlayerMapPosition(id,unit)
    if not pos then return end
    local x,y=pos:GetXY()
    local w,h=C_Map.GetMapWorldSize(id)
    if issecretvalue and (issecretvalue(x) or issecretvalue(y) or issecretvalue(w) or issecretvalue(h)) then return end
    if type(x)=="number" and type(y)=="number" and x>=0 and x<=1 and y>=0 and y<=1
        and (x~=0 or y~=0) and type(w)=="number" and w>0 and type(h)=="number" and h>0 then
        return {id=id,x=x*w,y=y*h}
    end
end
local function floorPosition(unit)
    local ok,pos=pcall(readFloorPosition,unit or "player")
    if ok then return pos end
end

-- Ordinary dungeons can report no lockout counters (0/0). Keep unknown
-- distinct from both a confirmed clean instance and a confirmed boss kill.
local function updateProgress(r)
    if not GetInstanceLockTimeRemaining then return end
    local ok,_,_,total,killed=pcall(GetInstanceLockTimeRemaining)
    if not ok or (issecretvalue and (issecretvalue(total) or issecretvalue(killed))) then return end
    if type(killed)=="number" and killed>#r.splits then
        r.bossKilled=true
    elseif killed==0 and type(total)=="number" and total>0 then
        r.cleanProgress=true
    end
end

-- Floor coordinates use a separate cache from world coordinates. Older
-- versions saved world entrances as {x, y} records with named fields.
local function nearDoor(doors,x,y,floorID,radiusSquared)
    for _,door in ipairs(doors or {}) do
        if door.id==floorID and (x-door.x)^2+(y-door.y)^2<=radiusSquared then return true end
    end
    return false
end

local function rememberDoor(map,x,y,floorID)
    if not map or not x then return end
    local field=floorID and "floorEntrances" or "entrances"
    local doors=DungeonChromieDB[field] or {}
    DungeonChromieDB[field]=doors
    doors[map]=doors[map] or {}
    if not nearDoor(doors[map],x,y,floorID,10^2) then
        table.insert(doors[map],{id=floorID,x=x,y=y})
    end
end

local function captureFloor(r)
    r.doorFloor=floorPosition()
    if r.doorFloor and not r.unknown then
        rememberDoor(r.map,r.doorFloor.x,r.doorFloor.y,r.doorFloor.id)
    end
end

local entranceRadius=100
local entranceRadiusSquared=entranceRadius^2

-- Keep a conservative estimate of travel while the map is loading or hidden.
-- Waiting still costs nothing. Only a witnessed portal crossing starts a budget.
local function movementSpeed()
    if not GetUnitSpeed then return end
    local ok,speed=pcall(GetUnitSpeed,"player")
    if ok and not (issecretvalue and issecretvalue(speed)) and type(speed)=="number" then
        return speed
    end
end

-- Estimate ten yards per second when speed data is unavailable.
local fallbackSpeed=10
local function trackMovement(r,event)
    if r.loadedInside~=false or r.outside or r.start or r.done then return end
    local speed=movementSpeed()
    local time=GetTime()
    if r.movingSince then
        local elapsed=time-r.movingSince
        if elapsed<0 then r.travel=nil end
        if r.travel then
            r.travel=r.travel+elapsed*math.max(7,r.lastSpeed or fallbackSpeed,speed or fallbackSpeed)
        end
    end
    local moving=speed and speed>0 or (not speed and r.movingSince~=nil)
    if event=="PLAYER_STARTED_MOVING" then moving=true end
    if event=="PLAYER_STOPPED_MOVING" then moving=false end
    if moving then r.moved=true end
    r.movingSince=moving and time or nil
    r.lastSpeed=speed
end

local function captureDoor(r)
    r.moved=false
    r.beyondDoor=nil
    r.travel=0
    r.movingSince=nil
    r.doorX,r.doorY=worldPosition("player")
    captureFloor(r)
    rememberDoor(r.map,r.doorX,r.doorY)
    trackMovement(r)
    if (r.doorX and r.doorFloor) or r.moved or not GetUnitSpeed then return end
    -- Never learn a new portal from a location reached after moving.
    local function retry()
        if DungeonChromieSession~=r or r.outside or r.start or r.done or r.moved
            or movementSpeed()~=0 then return end
        if not r.doorX then
            r.doorX,r.doorY=worldPosition("player")
            rememberDoor(r.map,r.doorX,r.doorY)
        end
        if not r.doorFloor then captureFloor(r) end
    end
    for _,delay in ipairs({0.5,2,5}) do C_Timer.After(delay,retry) end
end

C_Timer.NewTicker(0.3,function()
    local r=DungeonChromieSession
    if r and not r.start and not r.outside and not r.done then trackMovement(r) end
end)

function D.atEntrance(r)
    if r.loadedInside and r.unknown then return false end
    trackMovement(r)
    local x,y=worldPosition("player")
    if x and r.doorX then
        r.beyondDoor=(x-r.doorX)^2+(y-r.doorY)^2>entranceRadiusSquared
        return not r.beyondDoor
    end
    local pos=floorPosition()
    if pos and r.doorFloor then
        r.beyondDoor=pos.id~=r.doorFloor.id or (pos.x-r.doorFloor.x)^2+(pos.y-r.doorFloor.y)^2>entranceRadiusSquared
        return not r.beyondDoor
    end
    local doors=DungeonChromieDB.entrances
    local floors=DungeonChromieDB.floorEntrances
    if x and doors and nearDoor(doors[r.map],x,y,nil,entranceRadiusSquared) then return true end
    if pos and floors and nearDoor(floors[r.map],pos.x,pos.y,pos.id,entranceRadiusSquared) then return true end
    if r.loadedInside~=false or r.beyondDoor then return false end
    if r.movingSince and not r.lastSpeed then return false end
    return not r.moved or (r.travel~=nil and r.travel<=entranceRadius)
end

local function progressBlock(r)
    updateProgress(r)
    if r.bossKilled or #r.splits>0 then return "practiceBossKilled" end
    if r.earlyFight then return "practiceCombat" end
    if not r.cleanProgress and (r.loadedInside~=false or r.needsProgress or r.unknown) then
        return "practiceProgressUnknown"
    end
end

local function startLocationAllowed(r)
    return (r.loadedInside==false and not r.unknown) or D.atEntrance(r)
end

function D.startBlock(r)
    local reason=progressBlock(r)
    if reason then return reason end
    if not startLocationAllowed(r) then return "practiceEntrance" end
end

function D.canStartRanked(r)
    return D.startBlock(r)==nil
end

local function refreshMissingLevels(r)
    for _,member in ipairs(r.members) do
        if member.level==0 then
            for unit in D.groupUnits(true) do
                if UnitGUID(unit)==member.guid then
                    member.level=math.max(0,UnitLevel(unit) or 0)
                    break
                end
            end
        end
    end
end

-- Freeze the roster at the start; a later wing correction reuses the same levels.
function D.levelNotice(r)
    local cap=D.levelCap(r.key,r.map)
    if not cap then return end
    local level
    if r.start then
        level=D.highestLevel(r.members)
    else
        level=0
        for unit in D.groupUnits(true) do
            local current=UnitLevel(unit)
            if not current or current<1 then return D.L.levelMissing end
            level=math.max(level,current)
        end
    end
    if level==0 then return D.L.levelMissing end
    if level>cap then return D.L.levelPractice:format(level,cap) end
end

-- UnitPosition can expose the instance ID even when coordinates are hidden.
local function unitInstanceID(unit)
    if not UnitPosition then return end
    local ok,_,_,_,id=pcall(UnitPosition,unit)
    if ok and readable(id) and type(id)=="number" and id>=0 then return id end
end

-- Until the first boss dies, remember positive evidence of participation.
-- An out-of-range player may still be inside. Only a different instance ID
-- proves absence, and a corpse run must not erase earlier participation.
local function watchParticipants(r,firstKill)
    if not r.start or r.outside or r.done or #r.splits>0 then return end
    r.seenInside=r.seenInside or {}
    local own=unitInstanceID("player")
    for unit in D.groupUnits(true) do
        local guid=UnitGUID(unit)
        local other=unitInstanceID(unit)
        if readable(guid) and guid then
            local visible=UnitIsVisible and UnitIsVisible(unit)
            if unit=="player" or (own and other and own==other) or
                (not (own and other) and readable(visible) and visible) then
                r.seenInside[guid]=true
            elseif firstKill and own and other and not r.seenInside[guid] then
                for _,m in ipairs(r.members) do
                    if m.guid==guid then m.missedBoss=true end
                end
            end
        end
    end
end
C_Timer.NewTicker(2.5,function()
    local r=DungeonChromieSession
    if r then watchParticipants(r,false) end
end)

local function begin(r,stamp,ranked,fromParty)
    local reason
    if not r.lateJoin then reason=progressBlock(r) end
    -- Accept the party's witnessed pull on a freshly loaded client.
    r.startEligible=not reason or (reason=="practiceProgressUnknown" and not r.needsProgress and not r.unknown)
    if fromParty and ranked and r.startEligible then reason=nil end
    if not reason and not fromParty and not startLocationAllowed(r) then reason="practiceEntrance" end
    if not reason and not ranked then reason="practicePartyStart" end
    r.practiceReason=reason
    r.pull=true
    r.start=stamp
    r.deaths,r.dead=0,{}
    local previous=r.members
    r.members=members()
    r.meterStart=GetTime()-(now()-stamp)
    for _,m in ipairs(r.members) do
        if m.guid==UnitGUID("player") then
            m.talents=D.readTalents(false)
            m.selfBuild=m.talents and true
        else
            for _,old in ipairs(previous or {}) do
                if old.guid==m.guid then m.talents=old.talents break end
            end
        end
    end
    if UnitIsDeadOrGhost then
        for unit in D.groupUnits(true) do
            local dead=UnitIsDeadOrGhost(unit)
            local guid=UnitGUID(unit)
            if readable(dead) and dead and readable(guid) and guid then r.dead[guid]=true end
        end
    end
    r.fresh=not reason
    r.splits={}
    watchParticipants(r,false)
    local notice=D.levelNotice(r)
    if notice or not r.fresh then D.say(notice or L[r.practiceReason] or L.practice) end
    if r.key then
        r.target=D.board(r.key,r.route,r.signature)[1]
        D.requestRecord(r.key,r.target,r.route,r.signature)
    else D.say(r.unknown and L.pickWing or L.autoWing) end
    D.requestSpecs()
    D.refresh()
end

local function announceStart(r)
    if r~=DungeonChromieSession or r.outside or r.startAnnounced or
        r.announcer~=UnitGUID("player") then return end
    r.startAnnounced=true
    D.announceParty("start",L.partyStarted:format(r.key and D.byKey[r.key].name or r.zone))
end

local function supportedInstance(kind,map)
    if map==D.byKey.ubrs.map and (kind=="party" or kind=="raid") then
        return D.groupSize()<=D.maxMembers("ubrs")
    end
    return kind=="party" and not IsInRaid()
end

local function firstPull(r)
    if not r or r.start or r.done or r.outside then return end
    local name,kind,_,_,_,_,_,map=GetInstanceInfo()
    if not supportedInstance(kind,map) or name~=r.zone or map~=r.map then return end
    local stamp=now()
    begin(r,stamp,true,false)
    if D.groupSize()>1 then
        r.announcer=UnitGUID("player")
        D.sendPartyStart(map,stamp,r.fresh)
        -- Let simultaneous start messages settle before posting in visible chat.
        C_Timer.After(1,function() if not r.done then announceStart(r) end end)
    end
end

function D.receivePartyStart(map,stamp,ranked,senderGUID,pull)
    if not pull then return end
    local r=DungeonChromieSession
    if not r or r.done or r.lateJoin or r.outside or map~=r.map or not stamp or stamp~=math.floor(stamp) or
        stamp<r.enteredAt or stamp>now()+1 or now()-stamp>10 then return end
    if r.start then
        if senderGUID and (stamp<r.start or (stamp==r.start and r.announcer and senderGUID<r.announcer)) then
            r.announcer=senderGUID
        end
        -- Use the earliest pull observed by the party.
        if stamp<r.start and r.startEligible~=nil then
            local offset=r.start-stamp
            r.start=stamp
            for _,split in ipairs(r.splits) do split.at=split.at+offset end
            if r.delta then r.delta=r.delta+offset end
            r.fresh=r.startEligible and ranked
            if r.fresh then r.practiceReason=nil
            elseif r.startEligible then r.practiceReason="practicePartyStart" end
        elseif stamp==r.start and not ranked then
            r.fresh=false
            r.practiceReason=r.practiceReason or "practicePartyStart"
        end
        return
    end
    r.announcer=senderGUID
    begin(r,stamp,ranked,true)
end
-- Late arrivals display the original clock. The clients present at the pull
-- publish the complete splits and death count when the run finishes.
function D.joinPull(map,stamp,ranked,sender,entry,deaths,missedBoss)
    local r=DungeonChromieSession
    if not r or r.outside or r.done or r.map~=map or r.enteredAt~=entry or
        not stamp or stamp>entry or entry-stamp>604800 or now()-entry>30 then return end
    if r.start and (r.start<stamp or (r.start==stamp and not missedBoss)) then return end
    if missedBoss then r.bossKilled=true end
    r.lateJoin=true
    if r.start then
        for _,split in ipairs(r.splits) do split.at=split.at+r.start-stamp end
        r.start=stamp
    else
        begin(r,stamp,ranked,true)
    end
    r.announcer=sender
    r.fresh=ranked and not r.bossKilled and not r.earlyFight
    r.practiceReason=r.bossKilled and "practiceBossKilled" or r.earlyFight and "practiceCombat" or
        not ranked and "practicePartyStart" or nil
    r.deaths=deaths
end

local function inCombat(unit)
    if not UnitAffectingCombat then return false end
    local fighting=UnitAffectingCombat(unit)
    return readable(fighting) and fighting
end

-- Ignore a local combat flag already set while zoning in. A new combat
-- transition after it clears, or a confirmed hit inside, can start the run.
local entryCombat
local function zone()
    local name,kind,_,_,_,_,_,map=GetInstanceInfo()
    local r=DungeonChromieSession
    if not supportedInstance(kind,map) then
        outside=kind=="none"
        if r and r.enteredAt then r.outside=r.outside or now() else DungeonChromieSession=nil end
        encounters,bossUnits={},{}
        return
    end
    local crossed=outside
    outside=false
    local resetAt=name and INSTANCE_RESET_SUCCESS and resetMessages[INSTANCE_RESET_SUCCESS:format(name)]
    local reset=crossed and resetAt and now()-resetAt<=60
    local party=members()
    resetMessages={}
    if not reset and r and r.enteredAt and r.map==map and r.zone==name and
        (not r.outside or (not r.done and now()-r.outside<1800)) then
        if r.loadedInside==nil and not r.start and not r.done then
            -- A pending visit saved by 1.5.0 has no trusted portal provenance.
            r.loadedInside=not r.fresh
        end
        if crossed or entryCombat==nil then entryCombat=inCombat("player") or false end
        if r.outside or (not r.start and not r.meterBaseline) then pcall(D.markMeterEntry,r) end
        r.outside=nil
        if crossed and not r.start then
            r.loadedInside=false
            captureDoor(r)
            r.enteredAt=now()
            D.askForPull(r)
        end
        if not r.done and r.key then
            local best=D.board(r.key,r.route,r.signature)[1]
            if (r.target and r.target.id)~=(best and best.id) then r.delta=nil end
            r.target=best
        end
        return
    end
    specs,attempted,requested={},{},nil
    local choices=D.candidates(name,map)
    -- Re-entering the same map after a known partial or completed visit
    -- needs a reset or a clean count before it can qualify again.
    local previousProgress=r and r.map==map and (r.done or r.bossKilled or r.earlyFight or
        (r.needsProgress and not r.cleanProgress) or #r.splits>0)
    DungeonChromieSession={loadedInside=not crossed,partyStart=true,map=map,zone=name,members=party,splits={},unknown=#choices==0,
        enteredAt=now(),cleanProgress=reset or nil,
        needsProgress=not reset and previousProgress or nil}
    local visit=DungeonChromieSession
    local inEncounter=C_InstanceEncounter and C_InstanceEncounter.IsEncounterInProgress or IsEncounterInProgress
    if crossed and inEncounter then
        local ok,active=pcall(inEncounter)
        if ok and readable(active) and active then visit.earlyFight=true end
    end
    pcall(D.markMeterEntry,visit)
    entryCombat=inCombat("player") or false
    visit.fresh=crossed and not progressBlock(visit) or false
    if crossed then captureDoor(DungeonChromieSession) end
    encounters,bossUnits={},{}
    if #choices==1 then
        choose(choices[1].key)
    elseif map==D.byKey.ubrs.map and D.groupSize()>D.maxMembers("lbrs") then
        choose("ubrs")
    end
    D.askForPull(visit)
end

local function finish()
    local r=DungeonChromieSession
    if not r or r.outside or r.done or not r.key or #r.splits==0 then return end
    local last=r.splits[#r.splits]
    r.done=true
    r.differentRoute=r.signature and D.routeSignature(r)~=r.signature
    if not r.start then r.hidePrompt=true return end
    if r.lateJoin then return end
    if r.announcer and r.announcer==UnitGUID("player") then
        announceStart(r)
        D.announceParty("finish",L.completed:format(D.byKey[r.key].name,D.clock(last.at)))
    end
    updateProgress(r)
    if r.bossKilled then
        r.fresh=false
        r.practiceReason="practiceBossKilled"
    end
    local notice=D.levelNotice(r)
    if notice or not r.fresh then D.say(notice or L[r.practiceReason] or L.practice) return end
    if #r.members<2 or #r.members>D.maxMembers(r.key) or #r.members~=D.groupSize() or r.changed or groupKey(members())~=groupKey(r.members) then
        D.say(L.unranked)
        return
    end
    local guids={}
    for _,m in ipairs(r.members) do guids[#guids+1]=m.guid end
    table.sort(guids)
    local result={id=guids[1]..":"..r.key..":"..(r.start+last.at),
        key=r.key,deaths=r.deaths,total=last.at,members=r.members,splits=r.splits}
    r.meterEnd=GetTime()
    D.finalizeMeter(r)
    r.meterFrozen=true
    if D.save(result) then
        D.say(L.completed:format(D.byKey[r.key].name,D.clock(result.total)))
        if D.broadcast then D.broadcast(result) end
    else
        D.publishData(result)
    end
    if Details then
        local function collectDelayed()
            local before={}
            for i,m in ipairs(r.members) do before[i]=D.memberData(m) end
            D.finalizeMeter(r)
            for i,m in ipairs(r.members) do
                if before[i]~=D.memberData(m) then D.publishData(result) break end
            end
        end
        C_Timer.After(4,collectDelayed)
        C_Timer.After(15,collectDelayed)
        C_Timer.After(60,function()
            collectDelayed()
            r.meterSegments=nil
        end)
    end
end


local function split(id,name,start,guid)
    local r=DungeonChromieSession
    if not r or not r.enteredAt or r.outside or r.done then return end
    if not r.start then r.earlyFight=true end
    local at=math.max(1,now()-(r.start or r.enteredAt))
    local last=r.splits[#r.splits]
    if last and last.name==name and math.abs(last.at-at)<=4 then
        last.guid=last.guid or guid
        return
    end
    local item={id=id,name=name or L.boss,at=at,duration=start and math.max(0,now()-start),guid=guid}
    watchParticipants(r,true)
    r.splits[#r.splits+1]=item
    pcall(D.markMeterBoss,r,item)
    if r.start and r.announcer and r.announcer==UnitGUID("player") then
        announceStart(r)
        D.announceParty("boss",L.partyBoss:format(item.name))
    end
    if r.start then D.say(item.name.."  "..D.clock(at)..(item.duration and " · "..L.combat.." "..D.clock(item.duration) or "")) end
    r.delta=nil
    for _,s in ipairs(r.target and r.target.splits or {}) do
        if (D.encounterAlias[s.id] or s.id)==(D.encounterAlias[id] or id) or s.name==name then r.delta=at-s.at break end
    end
    if D.refresh then D.refresh() end
end

local function matchesFinal(r,d)
    return d and (d.key==r.key or (d.map==r.map and (not r.key or
        (d.family and d.family==D.byKey[r.key].family))))
end

local function finalSplit(r,d)
    if r.key and r.key~=d.key and r.start then
        r.wingFinish={key=d.key,index=#r.splits}
        return
    end
    if r.key~=d.key then choose(d.key) end
    r.wingFinish=nil
    finish()
end

function D.confirmWing()
    local r=DungeonChromieSession
    local candidate=r and r.wingFinish
    if not candidate or r.done or r.outside then return end
    for i=#r.splits,candidate.index+1,-1 do r.splits[i]=nil end
    r.route,r.signature,r.delta,r.wingFinish=nil,nil,nil,nil
    choose(candidate.key)
    finish()
end

local function encounterKill(id,name)
    local r=DungeonChromieSession
    if not r or not r.enteredAt or r.outside or r.done then return end
    local key=D.finalEncounter[id]
    local d=D.byKey[key]
    if matchesFinal(r,d) and not r.key then choose(key) end
    split("e"..id,name,encounters[id])
    if matchesFinal(r,d) then finalSplit(r,d) end
end

local function npcID(guid)
    if guid and guid:match("^Creature%-") then return tonumber((select(6,strsplit("-",guid)))) end
end
local function observe()
    local r=DungeonChromieSession
    if not r or not r.enteredAt or r.outside or r.done then return end
    for i=1,5 do
        local guid=UnitGUID("boss"..i)
        if guid then bossUnits[guid]=bossUnits[guid] or now() end
    end
end
local function deathInside(unit,r)
    local zone,kind,_,_,_,_,_,map=GetInstanceInfo()
    if r.outside or not supportedInstance(kind,map) or map~=r.map or zone~=r.zone then return false end
    if unit=="player" or (IsInRaid() and UnitIsUnit(unit,"player")) then return true end
    local own,other=unitInstanceID("player"),unitInstanceID(unit)
    if own and other then return own==other end
    local visible=UnitIsVisible and UnitIsVisible(unit)
    return readable(visible) and visible
end

local function trackDeath(r,guid,dead,unit)
    if not r or not r.dead or not readable(guid) or not guid or r.done or not readable(dead) then return end
    if not dead then r.dead[guid]=nil return end
    if r.dead[guid] then return end
    for _,m in ipairs(r.members) do
        if m.guid==guid then
            -- Remember outside deaths too, so entering as a ghost cannot add a death.
            r.dead[guid]=true
            if not unit then
                for token in D.groupUnits(true) do
                    if UnitGUID(token)==guid then unit=token break end
                end
            end
            if unit and deathInside(unit,r) then r.deaths=r.deaths+1 end
            return
        end
    end
end
local function partyActor(guid)
    if not guid then return false end
    if guid==UnitGUID("player") or guid==UnitGUID("pet") then return true end
    for unit in D.groupUnits(false) do
        local pet=unit:gsub("(%d+)$","pet%1")
        if guid==UnitGUID(unit) or guid==UnitGUID(pet) then return true end
    end
    return false
end

-- UNIT_COMBAT identifies the victim, not the attacker. Use only combat
-- outcomes involving a fighting party member visible inside this instance.
local attackOutcome={
    WOUND=true, BLOCK=true, DODGE=true, PARRY=true, MISS=true,
    RESIST=true, ABSORB=true, IMMUNE=true, DEFLECT=true, EVADE=true,
}

local function visiblePartyUnit(unit)
    if unit=="player" then return true end
    if unit~="pet" and not unit:match("^party[1-4]$") and not unit:match("^partypet[1-4]$")
        and not unit:match("^raid%d+$") and not unit:match("^raidpet%d+$") then return false end
    if not UnitIsVisible then return false end
    local visible=UnitIsVisible(unit)
    return readable(visible) and visible
end

local function engagedEnemy(unit)
    if not UnitCanAttack or not UnitIsPlayer then return false end
    local attackable=UnitCanAttack("player",unit)
    local player=UnitIsPlayer(unit)
    return readable(attackable) and attackable and readable(player) and not player and inCombat(unit)
end

local function unitPull(event,unit,action)
    local r=DungeonChromieSession
    if not r or r.start or r.done or r.outside then return end
    if event=="PLAYER_REGEN_DISABLED" then
        if not entryCombat and inCombat("player") then firstPull(r) end
        return
    end
    if not readable(unit) or type(unit)~="string" then return end
    if event=="UNIT_COMBAT" then
        if not readable(action) or not attackOutcome[action] then return end
        if visiblePartyUnit(unit) and inCombat(unit) then
            firstPull(r)
            return
        end
        -- An outgoing hit can be reported on the target before the mob
        -- retaliates. Corroborate it with the targeting party unit's combat state.
        local actor=unit=="target" and "player" or unit:match("^(.-)target$")
        if actor and visiblePartyUnit(actor) and inCombat(actor) and engagedEnemy(unit) then firstPull(r) end
    elseif visiblePartyUnit(unit) and inCombat(unit) then
        if unit=="player" and entryCombat then return end
        local target=unit=="player" and "target" or unit.."target"
        if engagedEnemy(target) then firstPull(r) end
    end
end

local function combat()
    local r=DungeonChromieSession
    if not r or not r.enteredAt or r.outside or r.done then return end
    local ok,_,event,_,src,_,_,_,dst,name=pcall(CombatLogGetCurrentEventInfo)
    if not ok or not readable(event) or type(event)~="string" or
        not readable(src) or not readable(dst) or not readable(name) then return end
    if event=="UNIT_DIED" then
        trackDeath(r,dst,true)
        local npc=npcID(dst)
        if not npc then return end
        local final
        for _,d in ipairs(D.catalog) do
            if d.final==npc and matchesFinal(r,d) then final=d break end
        end
        if final or bossUnits[dst] then
            -- Multi-actor encounters are timed as one fight by ENCOUNTER_END.
            if not next(encounters) or (final and not D.hasFinalEvent[final.key]) then
                local _,engage=next(encounters)
                if final and not r.key then choose(final.key) end
                split("n"..npc,name,engage or bossUnits[dst],dst)
                if final then finalSplit(r,final) end
            end
        end
    elseif event:find("_DAMAGE",1,true) or event:find("_MISSED",1,true) then
        if not r.start and ((npcID(src) and partyActor(dst)) or (npcID(dst) and partyActor(src))) then
            firstPull(r)
        end
        for _,guid in ipairs({src or "",dst or ""}) do
            local npc=npcID(guid)
            local d=r.key and D.byKey[r.key]
            if npc and (D.bossNPC[npc] or (d and npc==d.final)) then bossUnits[guid]=bossUnits[guid] or now() end
        end
    end
end

local function roster()
    local r=DungeonChromieSession
    if not r or not r.enteredAt or r.outside or r.done then return end
    local current=members()
    if r.start and not r.changed and #current==D.groupSize() and
        groupKey(current)~=groupKey(r.members) then
        r.changed=true
        D.say(L.groupChanged)
    end
end

for _,e in ipairs({"ADDON_LOADED","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","GROUP_ROSTER_UPDATE",
    "INSTANCE_ENCOUNTER_ENGAGE_UNIT","ENCOUNTER_START","ENCOUNTER_END","COMBAT_LOG_EVENT_UNFILTERED",
    "TRAIT_CONFIG_UPDATED","ACTIVE_PLAYER_SPECIALIZATION_CHANGED","PLAYER_TALENT_UPDATE",
    "PLAYER_STARTED_MOVING","PLAYER_STOPPED_MOVING","UNIT_FLAGS","UNIT_HEALTH","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","UNIT_COMBAT","UNIT_TARGET","PLAYER_REGEN_DISABLED","CHAT_MSG_SYSTEM","BOSS_KILL","INSPECT_READY","PLAYER_REGEN_ENABLED"}) do
    if e~="COMBAT_LOG_EVENT_UNFILTERED" or CombatLogGetCurrentEventInfo then
        pcall(events.RegisterEvent,events,e)
    end
end
events:SetScript("OnEvent",function(_,event,...)
    if UnitIsDeadOrGhost and (event=="UNIT_FLAGS" or event=="UNIT_HEALTH" or event=="PLAYER_DEAD"
        or event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST") then
        local unit=(event=="UNIT_FLAGS" or event=="UNIT_HEALTH") and (...) or "player"
        if unit=="player" or unit:match("^party%d$") or unit:match("^raid%d+$") then
            trackDeath(DungeonChromieSession,UnitGUID(unit),UnitIsDeadOrGhost(unit),unit)
        end
    end
    if event=="ADDON_LOADED" then
        if ...=="DungeonChromie" then
            if DungeonChromieSession and not DungeonChromieSession.partyStart then DungeonChromieSession=nil end
            DungeonChromieDB=DungeonChromieDB or {}
            DungeonChromieDB.partyRuns=DungeonChromieDB.partyRuns or {}
        end
    elseif event=="PLAYER_STARTED_MOVING" or event=="PLAYER_STOPPED_MOVING" then
        local r=DungeonChromieSession
        if r then trackMovement(r,event) end
    elseif event=="PLAYER_REGEN_ENABLED" then
        entryCombat=false
        if not next(encounters) then bossUnits={} end
    elseif event=="PLAYER_REGEN_DISABLED" or event=="UNIT_COMBAT" or event=="UNIT_FLAGS" or event=="UNIT_TARGET" then
        unitPull(event,...)
    elseif event=="CHAT_MSG_SYSTEM" then
        local msg=...
        if outside and INSTANCE_RESET_SUCCESS and type(msg)=="string" then
            for _,d in ipairs(D.catalog) do
                local name=(GetRealZoneText and GetRealZoneText(d.map)) or d.name
                if name and msg==INSTANCE_RESET_SUCCESS:format(name) then resetMessages[msg]=now() break end
            end
        end
    elseif event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" then zone()
    elseif event=="INSPECT_READY" then
        local guid=...
        if requested and requested==guid then
            for unit in D.groupUnits(false) do
                if UnitGUID(unit)==guid then
                    local live=DungeonChromieSession
                    local inspected
                    if live and not live.done and not live.outside then
                        for _,m in ipairs(live.members) do
                            if m.guid==guid then
                                inspected=m
                                if not m.talents then m.talents=D.readTalents(true) end
                                break
                            end
                        end
                    end
                    local name=inspectSpec(unit)
                    if name then
                        D.noteSpec(guid,name)
                    elseif inspected and D.memberSpec(inspected)==L.unknown then
                        local config=Constants and Constants.TraitConsts and Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID or -1
                        local ok,branch=pcall(talentBranch,config)
                        if ok and branch then D.noteSpec(guid,"≈ "..branch) end
                    end
                end
            end
            requested=nil
        end
    elseif event=="TRAIT_CONFIG_UPDATED" or event=="ACTIVE_PLAYER_SPECIALIZATION_CHANGED" or event=="PLAYER_TALENT_UPDATE" then
        local guid=UnitGUID("player")
        local spec=ownSpec()
        if guid and specs[guid]~=spec then
            D.noteSpec(guid,spec)
            if D.shareSpec then D.shareSpec() end
        end
        if D.refreshBuild then D.refreshBuild() end
    elseif event=="GROUP_ROSTER_UPDATE" then roster()
    elseif event=="INSTANCE_ENCOUNTER_ENGAGE_UNIT" then observe()
    elseif event=="COMBAT_LOG_EVENT_UNFILTERED" then combat()
    elseif event=="ENCOUNTER_START" then
        local id=...
        local r=DungeonChromieSession
        if not r or not r.enteredAt or r.outside or r.done then return end
        firstPull(r)
        encounters[id]=now()
        observe()
    elseif event=="ENCOUNTER_END" then
        local id,name,_,_,won=...
        if won==1 then encounterKill(id,name) end
        encounters[id]=nil
        bossUnits={}
    elseif event=="BOSS_KILL" then
        local id,name=...
        encounterKill(id,name)
    end
end)
