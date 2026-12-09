local _, D = ...
local L = D.L
local events = CreateFrame("Frame")
local encounters, bossUnits, specs = {}, {}, {}
local function now() return GetServerTime() end
function D.say(msg) print("|cffffcb65DungeonChromie|r  "..msg) end

-- Forever exposes the class as a specialization. The actual branches have
-- localized names and separate spent-point totals in the active trait config.
local function talentBranch()
    local traits=C_Traits
    if not traits or not traits.GetConfigInfo or not traits.GetGroupDisplayInfoByTreeID or not traits.GetGroupCurrencyInfo then return end
    local config=C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_ClassTalents.GetActiveConfigID()
    local api=C_SpecializationInfo
    if not config and api and api.GetActiveSpecGroup and api.GetCombatConfigIDForSpecGroup then
        local group=api.GetActiveSpecGroup()
        if group then config=api.GetCombatConfigIDForSpecGroup(group) end
    end
    local info=config and traits.GetConfigInfo(config)
    local winner,points,order=nil,0,math.huge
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
                    if spent>points or (spent==points and index<order) then
                        winner,points,order=group.displayName,spent,index
                    end
                end
            end
        end
    end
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
    for i=0,4 do
        local u = i==0 and "player" or "party"..i
        local guid = UnitGUID(u)
        if guid then
            local name, suffix = (UnitNameUnmodified or UnitName)(u)
            if name and suffix and suffix~="" then
                local sep = Constants and Constants.CharacterNameSeparatorConsts
                name = name .. (RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() and
                    (sep and sep.CHARACTERNAME_SURNAME_SEPARATOR or " ") or "-") ..suffix
            end
            local spec = i==0 and ownSpec() or specs[guid]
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
    if not r or not r.start or r.done or r.outside or not NotifyInspect or not CanInspect or
        InCombatLockdown() or (InspectFrame and InspectFrame:IsShown()) then return end
    for i=1,4 do
        local unit="party"..i
        local guid=UnitGUID(unit)
        if guid and (not specs[guid] or (specs[guid]=="?" or specs[guid]=="Sin determinar")) and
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
    if r.start and D.requestRecord then D.requestRecord(key,r.target) end
    D.selected=key
    if D.refresh then D.refresh() end
end
function D.raceRoute(key,route,signature)
    local r=DungeonChromieSession
    if not r or r.key~=key or r.done or r.outside then return end
    r.route,r.signature=route,signature
    r.delta=nil
    r.target=D.board(key,route,signature)[1]
    if r.start then D.requestRecord(key,r.target,route,signature) end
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

local partyRadiusSquared=50^2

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

-- Prefer a measured distance. If the instance hides coordinates, a positive
-- friendly range or follow check can still confirm a nearby party member.
local function withinPartyRadius(unit)
    if not UnitGUID(unit) then return false end
    if UnitDistanceSquared then
        local ok,distance,checked=pcall(UnitDistanceSquared,unit)
        if ok and readable(checked) and checked and readable(distance) and
            type(distance)=="number" and distance>=0 then
            return distance<=partyRadiusSquared
        end
    end
    local x,y,z,map=worldPosition("player")
    local u,v,w,otherMap=worldPosition(unit)
    if x and u and map and otherMap then
        if map~=otherMap then return false end
        local dz=type(z)=="number" and type(w)=="number" and z-w or 0
        return (x-u)^2+(y-v)^2+dz^2<=partyRadiusSquared
    end
    if UnitInRange then
        local ok,near,checked=pcall(UnitInRange,unit)
        if ok and readable(checked) and checked and readable(near) and near then return true end
    end
    if CheckInteractDistance then
        local ok,near=pcall(CheckInteractDistance,unit,4)
        if ok and readable(near) and near then return true end
    end
    local player=floorPosition()
    local member=floorPosition(unit)
    return player and member and player.id==member.id and
        (player.x-member.x)^2+(player.y-member.y)^2<=partyRadiusSquared
end

function D.partyPresent()
    local total=GetNumSubgroupMembers()+1
    local present=1
    for i=1,total-1 do
        if withinPartyRadius("party"..i) then present=present+1 end
    end
    return present,total
end

-- Ordinary dungeons can report no lockout counters (0/0). Keep unknown
-- distinct from both a confirmed clean instance and a confirmed boss kill.
local function updateProgress(r)
    if not GetInstanceLockTimeRemaining then return end
    local ok,_,_,total,killed=pcall(GetInstanceLockTimeRemaining)
    if not ok or (issecretvalue and (issecretvalue(total) or issecretvalue(killed))) then return end
    if type(killed)=="number" and killed>0 then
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

local function progressBlock(r,pull)
    updateProgress(r)
    if r.bossKilled or #r.splits>0 then return "practiceBossKilled" end
    -- A transient combat flag can cross the portal. Only confirmed attacks
    -- and encounters invalidate the whole visit.
    if r.earlyFight or (not pull and r.combatPending) then return "practiceCombat" end
    if not pull and UnitAffectingCombat then
        for i=0,GetNumSubgroupMembers() do
            local unit=i==0 and "player" or "party"..i
            if (i==0 or withinPartyRadius(unit)) and UnitAffectingCombat(unit) then
                return "practiceCombat"
            end
        end
    end
    if not r.cleanProgress and (r.loadedInside~=false or r.needsProgress or r.unknown) then
        return "practiceProgressUnknown"
    end
end

local function startLocationAllowed(r,pull,present,total)
    -- A witnessed first pull timestamps the run even when the tank is ahead.
    -- For a manual start farther inside, use the starter as the party anchor.
    if r.loadedInside==false and not r.unknown then
        if pull then return true end
        if not total then present,total=D.partyPresent() end
        if total>1 and present==total then return true end
    end
    return D.atEntrance(r)
end

function D.startBlock(r,present,total)
    local reason=progressBlock(r)
    if reason then return reason end
    if not startLocationAllowed(r,false,present,total) then return "practiceEntrance" end
end

function D.canStartRanked(r)
    return D.startBlock(r)==nil
end

local function refreshMissingLevels(r)
    for _,member in ipairs(r.members) do
        if member.level==0 then
            for i=0,GetNumSubgroupMembers() do
                local unit=i==0 and "player" or "party"..i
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
        for i=0,GetNumSubgroupMembers() do
            local current=UnitLevel(i==0 and "player" or "party"..i)
            if not current or current<1 then return D.L.levelMissing end
            level=math.max(level,current)
        end
    end
    if level==0 then return D.L.levelMissing end
    if level>cap then return D.L.levelPractice:format(level,cap) end
end

local function begin(r,stamp,ranked,fromParty,pull,present,total)
    local reason
    if not r.lateJoin then reason=progressBlock(r,pull) end
    -- Accept a nearby starter's entrance evidence on a freshly loaded client.
    r.startEligible=not reason or (reason=="practiceProgressUnknown" and not r.needsProgress and not r.unknown)
    if fromParty and ranked and r.startEligible then reason=nil end
    if not reason and not fromParty and not startLocationAllowed(r,pull,present,total) then reason="practiceEntrance" end
    if not reason and not ranked then reason="practicePartyStart" end
    r.practiceReason=reason
    r.pull=pull
    r.start=stamp
    r.deaths,r.dead=0,{}
    r.members=members()
    r.fresh=not reason
    r.splits={}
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

local function startRun(pull)
    local r=DungeonChromieSession
    if not r or r.start or r.done or r.outside then return end
    local name,kind,_,_,_,_,_,map=GetInstanceInfo()
    if kind~="party" or IsInRaid() or name~=r.zone or map~=r.map then return end
    local present,total=D.partyPresent()
    if not pull and present~=total then return end
    local stamp=now()
    begin(r,stamp,true,false,pull,present,total)
    if total>1 then
        r.announcer=UnitGUID("player")
        D.sendPartyStart(map,stamp,r.fresh,pull)
        -- Let simultaneous start messages settle before posting in visible chat.
        C_Timer.After(1,function() if not r.done then announceStart(r) end end)
    end
end

function D.startRun()
    startRun(false)
end

local function firstPull(r)
    if r.start or r.earlyFight then return end
    startRun(true)
    if not r.start then r.earlyFight=true end
end

function D.receivePartyStart(map,stamp,ranked,senderGUID,pull,senderUnit)
    local r=DungeonChromieSession
    if not r or r.done or r.outside or map~=r.map or not stamp or stamp~=math.floor(stamp) or
        stamp<r.enteredAt or stamp>now()+1 or now()-stamp>10 then return end
    if r.start then
        if senderGUID and (stamp<r.start or (stamp==r.start and r.announcer and senderGUID<r.announcer)) then
            r.announcer=senderGUID
        end
        -- Crossed clicks converge on the first server second. Never reset a running clock.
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
    local nearby=pull or (senderUnit and withinPartyRadius(senderUnit))
    if not nearby and not senderUnit then
        local present,total=D.partyPresent()
        nearby=present==total
    end
    if nearby then
        r.announcer=senderGUID
        begin(r,stamp,ranked,true,pull)
    end
end
-- Late arrivals display the original clock. The clients present at the pull
-- publish the complete splits and death count when the run finishes.
function D.joinPull(map,stamp,ranked,sender,entry,deaths)
    local r=DungeonChromieSession
    if not r or r.outside or r.done or r.map~=map or r.enteredAt~=entry or
        not stamp or stamp>entry or entry-stamp>604800 or now()-entry>30 then return end
    if r.start and r.start<=stamp then return end
    r.lateJoin=true
    if r.start then
        for _,split in ipairs(r.splits) do split.at=split.at+r.start-stamp end
        r.start=stamp
    else
        begin(r,stamp,ranked,true,true)
    end
    r.announcer=sender
    r.fresh=ranked
    r.practiceReason=not ranked and "practicePartyStart" or nil
    r.deaths=deaths
end

local function zone()
    local name,kind,_,_,_,_,_,map=GetInstanceInfo()
    local r=DungeonChromieSession
    if kind~="party" or IsInRaid() then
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
        if crossed then r.combatPending=nil end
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
    visit.fresh=crossed and not progressBlock(visit) or false
    if crossed then captureDoor(DungeonChromieSession) end
    encounters,bossUnits={},{}
    if #choices==1 then choose(choices[1].key) end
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
    local notice=D.levelNotice(r)
    if notice or not r.fresh then D.say(notice or L[r.practiceReason] or L.practice) return end
    if #r.members<2 or r.changed or groupKey(members())~=groupKey(r.members) then
        D.say(L.unranked)
        return
    end
    local guids={}
    for _,m in ipairs(r.members) do guids[#guids+1]=m.guid end
    table.sort(guids)
    local result={id=guids[1]..":"..r.key..":"..(r.start+last.at),
        key=r.key,deaths=r.deaths,total=last.at,members=r.members,splits=r.splits}
    if D.save(result) then
        D.say(L.completed:format(D.byKey[r.key].name,D.clock(result.total)))
        if D.broadcast then D.broadcast(result) end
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
    r.splits[#r.splits+1]=item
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
local function trackDeath(r,guid,dead)
    if not r or not r.dead or not guid or r.done then return end
    if not dead then r.dead[guid]=nil return end
    if r.outside or r.dead[guid] then return end
    for _,m in ipairs(r.members) do
        if m.guid==guid then
            r.dead[guid]=true
            r.deaths=r.deaths+1
            return
        end
    end
end
local function partyActor(guid)
    if not guid then return false end
    if guid==UnitGUID("player") or guid==UnitGUID("pet") then return true end
    for i=1,GetNumSubgroupMembers() do
        if guid==UnitGUID("party"..i) or guid==UnitGUID("partypet"..i) then return true end
    end
    return false
end

local function combat()
    local r=DungeonChromieSession
    if not r or not r.enteredAt or r.outside or r.done then return end
    local _,event,_,src,_,_,_,dst,name=CombatLogGetCurrentEventInfo()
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
    if r.start and not r.changed and #current==GetNumSubgroupMembers()+1 and
        groupKey(current)~=groupKey(r.members) then
        r.changed=true
        D.say(L.groupChanged)
    end
end

for _,e in ipairs({"ADDON_LOADED","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","GROUP_ROSTER_UPDATE",
    "INSTANCE_ENCOUNTER_ENGAGE_UNIT","ENCOUNTER_START","ENCOUNTER_END","COMBAT_LOG_EVENT_UNFILTERED",
    "TRAIT_CONFIG_UPDATED","ACTIVE_PLAYER_SPECIALIZATION_CHANGED","PLAYER_TALENT_UPDATE",
    "PLAYER_STARTED_MOVING","PLAYER_STOPPED_MOVING","PLAYER_REGEN_DISABLED","UNIT_FLAGS","UNIT_HEALTH","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","CHAT_MSG_SYSTEM","BOSS_KILL","INSPECT_READY","PLAYER_REGEN_ENABLED"}) do
    if e~="COMBAT_LOG_EVENT_UNFILTERED" or CombatLogGetCurrentEventInfo then
        pcall(events.RegisterEvent,events,e)
    end
end
events:SetScript("OnEvent",function(_,event,...)
    if UnitIsDeadOrGhost and (event=="UNIT_FLAGS" or event=="UNIT_HEALTH" or event=="PLAYER_DEAD"
        or event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST") then
        local unit=(event=="UNIT_FLAGS" or event=="UNIT_HEALTH") and (...) or "player"
        if unit=="player" or unit:match("^party%d$") then
            trackDeath(DungeonChromieSession,UnitGUID(unit),UnitIsDeadOrGhost(unit))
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
    elseif event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" then
        local r=DungeonChromieSession
        if r and not r.outside and not r.start and not UnitAffectingCombat then
            r.combatPending=event=="PLAYER_REGEN_DISABLED" or nil
        end
        if event=="PLAYER_REGEN_ENABLED" and not next(encounters) then bossUnits={} end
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
            for i=1,4 do
                local unit="party"..i
                if UnitGUID(unit)==guid then
                    local name=inspectSpec(unit)
                    if name then D.noteSpec(guid,name) end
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
