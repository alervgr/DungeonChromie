local D={}
GetLocale=function() return "enUS" end
assert(loadfile("Locale.lua"))("DungeonChromie",D)
local tick
C_Timer={NewTicker=function(_,fn) tick=fn end}
GetTime=function() return 100 end
assert(loadfile("RunData.lua"))("DungeonChromie",D)
C_ClassTalents={GetActiveConfigID=function() return 123 end}
C_Traits={
    GetConfigInfo=function(id) assert(id==123 or id==-1) return {treeIDs={12}} end,
    GetTreeNodes=function() return {5,6} end,
    GetNodeInfo=function(_,id) return {activeRank=id==5 and 3 or 0,activeEntry={entryID=id}} end,
    GetEntryInfo=function(_,id) return {definitionID=id} end,
    GetDefinitionInfo=function(id) return {spellID=id+100} end,
}
assert(D.readTalents(false)=="105:3" and D.readTalents(true)=="105:3")
-- Forever exposes three display groups inside one tree. Exercise both
-- config IDs, unlearned entries, shuffled branch order and shared points.
local classes={
    {"Arms","Fury","Protection"},{"Holy","Protection","Retribution"},
    {"Beast Mastery","Marksmanship","Survival"},{"Assassination","Combat","Subtlety"},
    {"Discipline","Holy","Shadow"},{"Elemental","Enhancement","Restoration"},
    {"Arcane","Fire","Frost"},{"Affliction","Demonology","Destruction"},
    {"Balance","Feral Combat","Restoration"},
}
C_Traits.GetTreeNodes=function() return {11,12,21,31} end
C_Traits.GetNodeInfo=function(config,id)
    local learned=id==11
    return {entryIDs={id},activeEntry=learned and {entryID=id} or nil,
        groupIDs={99,math.floor(id/10)},posX=id%10*300,posY=id%10*600,
        activeRank=learned and (config==-1 and 2 or 3) or 0,maxRanks=5,
        visibleEdges=id==11 and {{type=3,targetNode=12}} or nil}
end
for _,names in ipairs(classes) do
    C_Traits.GetGroupDisplayInfoByTreeID=function()
        local result={}
        for _,id in ipairs({2,3,1}) do
            result[#result+1]={groupID=id,orderIndex=id,displayName=names[id]}
        end
        return result
    end
    for _,inspect in ipairs({false,true}) do
        local encoded=D.readTalents(inspect)
        local g=assert(D.decodeTrees(encoded))
        for i=1,3 do assert(g[i].name==names[i]) end
        assert(g[1].points==(inspect and 2 or 3) and g[2].points==0)
        assert(g[1].nodes[2].rank==0 and g[1].nodes[2].max==5)
        assert(g[1].nodes[1].links[1]==2 and g[1].nodes[2].y==2)
        local member={}
        D.mergeMemberData(member,D.memberData({talents=encoded,selfBuild=true}),{splits={}})
        assert(member.talents==encoded and member.selfBuild)
        assert(not D.decodeTrees(encoded:gsub("%+2","+9")))
    end
end
local saved="@12~1~First~0~1:1:101:2:5/12~2~Second~0~1:1:102:0:3/12~3~Third~1~1:1:103:1:1"
C_Traits.GetGroupDisplayInfoByTreeID=function() return {{groupID=1,displayName="Restoration"}} end
assert(D.memberSpec({spec="?",talents=saved})=="≈ Restoration")
assert(D.memberSpec({spec="Balance",talents=saved})=="Balance")
assert(D.memberSpec({spec="?",talents=saved:gsub("Third~1","Third~2")})==D.L.unknown)
assert(D.memberSpec({spec="Sin determinar",talents="101:2"})==D.L.unknown)
assert(D.memberSpec({talents=saved:gsub("Third~1","Third~0"):gsub(":2:5",":0:5"):gsub("103:1:1","103:0:1")})==D.L.unknown)
print("OK: nine class layouts, inspected builds, saved ranks, empty branches and prerequisite links")
local function combat(start,stop,map,damage,kill)
    return {
        mapId=map, GetStartTime=function() return start end, GetEndTime=function() return stop end,
        GetBossInfo=function() return {id=8,name="Boss",killed=kill} end,
        GetContainer=function(_,i)
            return {ListActors=function()
                return ipairs(i==1 and {{serial="Player-A",total=damage},{serial="Other",total=500}} or {})
            end}
        end,
    }
end
local trash=combat(40,50,289,50,false)
local wipe=combat(61,70,289,60,false)
local victory=combat(79,98,289,85,true)
local segments={trash,wipe,combat(5,20,289,1000),combat(45,50,230,1000)}
local run={start=40,meterStart=40,map=289,members={{guid="Player-A"},{guid="Player-B"}},
    splits={{id="e8",name="Boss"}}}
DungeonChromieSession=run
tick()
Details={GetCombatSegments=function() return segments end}
tick()
segments={wipe,victory,combat(101,102,289,1000)}
run.meterEnd=100
D.finalizeMeter(run)
D.finalizeMeter(run)
assert(run.members[1].stats[1]==195 and run.members[1].stats[2]==nil)
assert(run.members[1].bossStats.e8[1]==85 and not run.members[2].stats)
print("OK: historical talents, encounter victory, wipe, map, run boundaries and segment eviction")

-- Forever may expose a session before it exposes the sources (and before
-- Details has constructed a legacy combat). Earlier wipes share the boss name.
local clock,locked=10,false
GetTime=function() return clock end
InCombatLockdown=function() return locked end
local history={{sessionID=1,name="Previous instance"}}
local reads={}
Details={DM={
    GetAvailableCombatSessions=function() return history end,
    GetCombatSessionFromID=function(id,kind)
        assert(not locked and id~=1)
        reads[id]=true
        return {combatSources={
            {sourceGUID="Player-A",name="A",totalAmount=id*(kind==0 and 100 or 20)},
            {name="B",totalAmount=kind==0 and 75 or 25},
        }}
    end,
}}
local visit={map=289,start=10,meterStart=10,members={{guid="Player-A",name="A"},{guid="Player-B",name="B"}},
    splits={}}
DungeonChromieSession=visit
D.markMeterEntry(visit)
history[2]={sessionID=2,name="Cinder"}
clock=20
tick()
history[3]={sessionID=3,name="Cinder"}
clock,locked=35,true
tick()
clock=50
local kill={id="e8",name="Cinder",at=40,duration=15}
visit.splits={kill}
D.markMeterBoss(visit,kill)
locked=false
D.finalizeMeter(visit)
visit.meterFrozen=true
history[4]={sessionID=4,name="Unrelated"}
D.finalizeMeter(visit)
assert(not reads[4] and visit.members[1].stats[1]==500 and visit.members[1].stats[2]==100)
assert(visit.members[1].bossStats.e8[1]==300 and visit.members[2].bossStats.e8[2]==25)
print("OK: Forever meter without legacy history, delayed data, repeated boss and roster matching")
