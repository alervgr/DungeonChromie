-- Run from the repository root with Lua 5.1.
local frames,tickers,messages={}, {}, {}
local env={clock=1000,map=289,name="Scholomance",kind="party",group=1,guild=true}
local D={}
if not TEST_NO_COMBAT_LOG then
    function CombatLogGetCurrentEventInfo()
        return env.clock,env.combatEvent or "SWING_DAMAGE",false,env.attacker,nil,nil,nil,env.victim
    end
end
function GetServerTime() return env.clock end
GetTime=GetServerTime
function GetInstanceInfo() return env.name,env.kind,0,"",5,nil,nil,env.map end
function UnitGUID(u)
    if u=="player" then return "Player-1-A" end
    if u=="pet" then return env.pet end
    if u=="party1" and env.group>0 then return "Player-1-"..env.group end
    if env.size and u:match("^party[234]$") then return "Player-"..u end
end
function UnitIsGroupLeader(u) return u==(env.leader or "player") end
function UnitFullName(u) return u,"Realm" end
function UnitName(u) return u,"Cromi" end
function UnitClass() return "Brujo","WARLOCK" end
function GetGuildInfo() return env.guildName end
env.guildName="Guardianes"
RAID_CLASS_COLORS={WARLOCK={r=.53,g=.53,b=.93}}
function UnitLevel(unit) return unit=="party1" and env.partnerLevel or env.level or 15 end
function UnitRace() return "Gnomo" end
function GetNumSubgroupMembers() return env.size or (env.group>0 and 1 or 0) end
function CheckInteractDistance(unit) return not env.far and not (env.away and env.away[unit]) end
function GetInstanceLockTimeRemaining() return 0,false,env.bossCount or 5,env.defeated or 0 end
function IsInRaid() return false end
function IsInGuild() return env.guild end
function IsInGroup(category) return not category and env.group>0 end
LE_PARTY_CATEGORY_INSTANCE=2
function GetSpecialization() return 1 end
function GetSpecializationInfo() return 62,"Arcano" end
function strsplit(sep,input)
    local result={}
    for s in (input..sep):gmatch("(.-)"..sep) do result[#result+1]=s end
    return unpack(result)
end
local noop=function() end
local widget={}
function widget:SetChecked(value) self.checked=value end
function widget:GetChecked() return self.checked end
function widget:SetScript(k,v) self[k]=v end
function widget:RegisterEvent(k) self.events[k]=true end
function widget:SetShown(v)
    local was=self.shown
    self.shown=v
    if v and not was and rawget(self,"OnShow") then self:OnShow() end
end
function widget:Hide() self.shown=false end
function widget:IsShown() return self.shown end
function widget:GetFrameLevel() return 2 end
function widget:GetWidth() return 150 end
widget.GetHeight=widget.GetWidth
function SetPortraitTextureFromCreatureDisplayID(texture,id) texture.display=id end
function widget:SetTexture(path) self.texture=path end
function widget:SetText(t) self.text=t end
function widget:SetUnit(unit) self.modelUnit=unit end
function widget:SetPortraitZoom(zoom) self.portraitZoom=zoom end
function CreateFrame(kind,name)
    local o=setmetatable({events={},shown=true,kind=kind,frameName=name},{__index=function(_,k) return widget[k] or noop end})
    frames[#frames+1]=o
    return o
end
widget.CreateFontString=CreateFrame
widget.CreateTexture=CreateFrame
Minimap=CreateFrame()
UIParent=CreateFrame()
UISpecialFrames={}
SlashCmdList={}
local after,chat={},{}
function SendChatMessage(msg,ch) chat[#chat+1]={msg,ch} end
C_Timer={After=function(_,cb) after[#after+1]=cb end,NewTicker=function(interval,cb) tickers[interval]=cb end}
C_ChatInfo={RegisterAddonMessagePrefix=noop,SendAddonMessage=function(p,msg,ch)
    messages[#messages+1]={p,msg,ch}
end}
local function event(e,...)
    for _,f in ipairs(frames) do if f.events[e] then f:OnEvent(e,...) end end
end
function GetCurrentRegion() return 3 end
function GetLocale() return TEST_LOCALE or "esES" end
local function loadAddon(file) assert(loadfile(file..".lua"))("DungeonChromie",D) end
for line in io.lines("DungeonChromie.toc") do
    local file=line:match("^([%w/]+)%.lua$")
    if file then loadAddon(file) end
end
assert(SLASH_DUNGEONCHROMIE1=="/dchromie" and SLASH_DUNGEONCHROMIE2==nil)
for _,dungeon in ipairs(D.catalog) do assert(D.runPoints(dungeon.key,1800)>0,dungeon.key) end
assert(D.runPoints("scholo",3000)==200 and D.runPoints("scholo",2400)==250)
assert(D.runPoints("smgy",1500)==160 and D.runPoints("smlib",1500)==200)
assert(D.runPoints("dig",1650)==200 and D.runPoints("dm",604800)==1)
assert(#D.catalog==35)
for _,d in ipairs(D.catalog) do assert(d.map and D.hasFinalEvent[d.key],d.key) end
event("ADDON_LOADED","DungeonChromie")
event("PLAYER_LOGIN")
local function enter()
    env.kind="party"
    event("PLAYER_ENTERING_WORLD")
end
local function leave()
    env.kind="none"
    event("ZONE_CHANGED_NEW_AREA")
end
local function kill(id,name,duration)
    event("ENCOUNTER_START",id,name)
    env.clock=env.clock+duration
    event("ENCOUNTER_END",id,name,1,2,1)
    event("BOSS_KILL",id,name)
end
local function hudField(value,field)
    for _,frame in ipairs(frames) do
        if type(frame.kind)=="table" and frame.kind.frameName=="DungeonChromieTimer" and rawget(frame,field)==value then return frame end
    end
end
if TEST_NO_COMBAT_LOG then
    assert(CombatLogGetCurrentEventInfo==nil)
    local fighting={}
    local inside={player=true,party1=true}
    function UnitIsVisible(unit) return inside[unit] or false end
    function UnitAffectingCombat(unit) return fighting[unit] or false end
    function UnitPosition(unit) return 120,80,0,inside[unit] and env.map or 0 end
    local function freshVisit(alreadyFighting)
        leave()
        DungeonChromieSession=nil
        env.clock=env.clock+120
        fighting={player=alreadyFighting}
        enter()
    end
    freshVisit()
    event("UNIT_COMBAT","party1","HEAL","",10,2)
    event("UNIT_COMBAT","target","WOUND","",10,1)
    assert(not DungeonChromieSession.start, "preparation should leave the timer idle")
    inside.party1=false
    fighting.party1=true
    event("UNIT_COMBAT","party1","WOUND","",10,1)
    assert(not DungeonChromieSession.start, "a party member fighting outside should not start a run")
    inside.party1=true
    event("UNIT_COMBAT","party1","WOUND","",10,1)
    local firstHit=env.clock
    assert(DungeonChromieSession.start==firstHit, "the first trash hit must start the timer")
    assert(DungeonChromieSession.fresh)
    local shared=false
    for _,msg in ipairs(messages) do
        if msg[2]=="GO\t289\t"..firstHit.."\t1\tPULL" and msg[3]=="PARTY" then shared=true end
    end
    assert(shared, "a confirmed trash pull should be shared immediately")
    env.clock=firstHit+90
    kill(2804,"Jandice",30)
    assert(DungeonChromieSession.start==firstHit and DungeonChromieSession.splits[1].at==120)
    freshVisit()
    fighting.player=true
    event("UNIT_COMBAT","player","MISS","",0,1)
    assert(DungeonChromieSession.start==env.clock, "a missed opening attack counts")
    freshVisit()
    fighting.player=true
    event("PLAYER_REGEN_DISABLED")
    assert(DungeonChromieSession.start==env.clock, "local combat entry should start the timer")
    freshVisit(true)
    event("PLAYER_REGEN_DISABLED")
    assert(not DungeonChromieSession.start, "combat carried through the portal is not a new pull")
    fighting.player=false
    event("PLAYER_REGEN_ENABLED")
    function UnitCanAttack(_,unit) return unit=="party1target" end
    function UnitIsPlayer(unit) return unit=="party1" end
    fighting.party1=true
    event("UNIT_FLAGS","party1")
    assert(not DungeonChromieSession.start, "a combat flag alone does not confirm the remote pull")
    fighting.party1target=true
    event("UNIT_TARGET","party1")
    assert(DungeonChromieSession.start==env.clock, "a fighting party member has engaged an enemy")
    freshVisit()
    fighting.party1=true
    fighting.party1target=true
    event("UNIT_COMBAT","party1target","WOUND","",10,1)
    assert(DungeonChromieSession.start==env.clock, "outgoing damage to the tank's target starts the run")
    print("OK: first trash combat without combat-log access, party sync and first boss split")
    return
end
env.clock=900
leave()
enter()
tickers[.25]()
local function attack()
    env.attacker,env.victim=UnitGUID("player"),"Creature-0-0-0-0-123-1"
    event("COMBAT_LOG_EVENT_UNFILTERED")
end
local function waiting()
    local hint=hudField(D.L.firstCombat,"text")
    return not DungeonChromieSession.start and hint and hint:IsShown()
end
assert(waiting() and hudField(D.L.noRecord,"text"):IsShown())
assert(D.startRun==nil)
-- A kill alone cannot start a retroactive run.
event("BOSS_KILL",2801,"Gandling")
event("GROUP_ROSTER_UPDATE")
enter()
assert(not DungeonChromieSession.start and DungeonChromieSession.done and #D.board("scholo")==0)
leave()
assert(DungeonChromieSession.outside)
env.clock=1000
enter()
attack()
env.clock=1001
attack()
assert(DungeonChromieSession.start==1000)
enter()
assert(DungeonChromieSession.key=="scholo")
local dead=true
function UnitIsDeadOrGhost(unit) return unit=="party1" and dead end
local partyMap=0
function UnitPosition(unit) return nil,nil,nil,unit=="player" and env.map or partyMap end
env.combatEvent,env.victim="UNIT_DIED",UnitGUID("party1")
event("COMBAT_LOG_EVENT_UNFILTERED")
assert(DungeonChromieSession.deaths==0)
env.combatEvent=nil
event("UNIT_FLAGS","party1")
assert(DungeonChromieSession.deaths==0)
partyMap=env.map
event("UNIT_HEALTH","party1")
assert(DungeonChromieSession.deaths==0)
dead=false
event("UNIT_FLAGS","party1")
dead=true
event("UNIT_FLAGS","party1")
event("UNIT_HEALTH","party1")
assert(DungeonChromieSession.deaths==1)
dead=false
event("UNIT_FLAGS","party1")
dead=true
event("UNIT_HEALTH","party1")
assert(DungeonChromieSession.deaths==2)
UnitPosition=nil
dead=false
event("ENCOUNTER_START",123,"Intento")
env.clock=1010
event("ENCOUNTER_END",123,"Intento",1,2,0)
assert(#DungeonChromieSession.splits==0)
kill(2804,"Jandice",30)
tickers[.25]()
local timerFace=assert(hudField(D.bossPortraits.e2804,"display"))
assert(timerFace:IsShown() and hudField("Jandice","text") and not DungeonChromieSession.delta)
event("PLAYER_ENTERING_WORLD")
assert(#DungeonChromieSession.splits==1)
leave()
assert(DungeonChromieSession.outside)
env.clock=1050
enter()
assert(DungeonChromieSession.start==1000 and not DungeonChromieSession.outside)
kill(2801,"Gandling",50)
tickers[.25]()
assert(timerFace.display==11070 and hudField("Gandling","text"))
local first=D.board("scholo",true)[1]
assert(first.deaths==2 and first.total==100 and #first.members==2 and #first.splits==2)
assert(first.splits[1].duration==30 and first.splits[1].at==40)
assert(#D.scores()==2 and D.scores()[1].points==6000)
-- The roster changes between attempts. The benchmark remains the overall leader.
leave()
env.group=2
env.clock=1200
enter()
tickers[.25]()
assert(waiting() and hudField(D.L.record.." "..D.clock(first.total),"text"):IsShown())
attack()
tickers[.25]()
assert(not timerFace:IsShown())
assert(DungeonChromieSession.target==first)
kill(2804,"Jandice",25)
tickers[.25]()
assert(timerFace:IsShown() and hudField("−0:15","text"))
assert(DungeonChromieSession.delta==-15)
kill(2801,"Gandling",55)
assert(#D.board("scholo",true)==2 and D.board("scholo",true)[1].total==80)
assert(#D.scores()==3 and D.scores()[1].points==7500)
-- Exercise the UI entry point and clock; spec overrides persist per character.
SlashCmdList.DUNGEONCHROMIE("")
local function visibleText(value)
    for _,f in ipairs(frames) do if f.text==value then return true end end
end
local portrait
for _,f in ipairs(frames) do if f.kind=="PlayerModel" then portrait=f end end
assert(portrait and portrait.modelUnit=="player" and portrait.portraitZoom==1)
assert(visibleText("player-Cromi") and visibleText("<Guardianes>") and visibleText("Brujo  ·  Arcano"))
env.guildName=nil
event("PLAYER_GUILD_UPDATE","player")
assert(visibleText(D.L.noGuild) and not visibleText("<Guardianes>"))
tickers[.25]()
SlashCmdList.DUNGEONCHROMIE("spec Escarcha")
assert(D.ownSpec()=="Escarcha" and visibleText("Brujo  ·  Escarcha"))
SlashCmdList.DUNGEONCHROMIE("spec auto")
assert(D.ownSpec()=="Arcano")
-- Every card is reachable, including the partially filled final page.
local cards={}
for _,frame in ipairs(frames) do
    if rawget(frame,"art") and rawget(frame,"key") then cards[#cards+1]=frame end
end
assert(#cards==6)
local seen,level={},0
for page=1,6 do
    for i,card in ipairs(cards) do
        local dungeon=(page-1)*6+i<=#D.catalog and D.byKey[card.key]
        assert(card:IsShown()==(not not dungeon))
        if dungeon then
            assert(not seen[card.key] and card.caption.text==dungeon.name)
            seen[card.key]=true
            if card.key~="scholo" then
                assert(dungeon.minLevel>=level)
                level=dungeon.minLevel
            end
        end
    end
    cards[1]:OnMouseWheel(-1)
end
for i=1,5 do cards[1]:OnMouseWheel(1) end
assert(cards[1].key=="scholo" and cards[1].time.text=="58–60   ·   "..D.L.record.."  1:20")
cards[1]:OnClick()
assert(D.selected=="scholo" and visibleText(D.byKey.scholo.name))

-- Switching tabs after selecting a dungeon must clear its artwork and controls.
local function findButton(caption)
    for _,f in ipairs(frames) do
        if rawget(f,"caption") and f.caption.text==caption then return f end
    end
    error(caption)
end
local selectedArt,scoreHelp
for _,f in ipairs(frames) do
    if type(f.texture)=="string" and f.texture:match("Dungeons$") then
        local isCard=false
        for _,card in ipairs(cards) do if card.art==f then isCard=true end end
        if not isCard then selectedArt=f end
    end
    if f.text==D.L.scoreHelp then scoreHelp=f end
end
local back=findButton(D.L.dungeons)
assert(selectedArt:IsShown() and back:IsShown() and not scoreHelp:IsShown())
findButton(D.L.individual):OnClick()
assert(not selectedArt:IsShown() and not back:IsShown() and scoreHelp:IsShown())
assert(visibleText(D.L.ranking) and visibleText(D.L.scoring))
findButton(D.L.groups):OnClick()
cards[1]:OnClick()
assert(selectedArt:IsShown() and back:IsShown() and not scoreHelp:IsShown())

-- Exercise real roster icons, boss names and individual scores.
local function firstRow()
    for _,frame in ipairs(frames) do
        if rawget(frame,"item") and frame:IsShown() then return frame end
    end
end
local _,icons=firstRow().item.text:gsub("|TInterface","")
assert(icons==3 and firstRow().item.text:find("Icon_8:15:15|t 0",1,true) and firstRow().item.value=="1:20")
firstRow():OnClick()
assert(firstRow().item.text:find("|TInterface",1,true) and visibleText("Jandice"))
assert(D.bossPortraits.e479==10698 and D.bossPortraits.n10439==12818 and D.bossPortraits.e484==10729)
local face
for _,f in ipairs(frames) do
    if rawget(f,"item") and f.item.boss=="e2801" then face=f.portrait end
end
assert(face and face:IsShown() and face.display==11070)
-- Exercise both meter views with different leaders and missing healing.
do
    local run=D.board("scholo")[1]
    local first,second=run.members[1],run.members[2]
    first.stats,second.stats={10,200},{50,0}
    first.bossStats={e2801={20,30}}
    D.refresh(true)
    local function topMeter()
        for _,frame in ipairs(frames) do
            local item=rawget(frame,"item")
            if item and item.meter and item.text:match("^1%.") then return frame end
        end
    end
    local top=topMeter()
    assert(top.item.text:find(second.name,1,true) and top.item.meter.peaks[2]==200)
    assert(top.damage.amount.text==50 and top.healing.amount.text==0)
    assert(top.damage.fill:IsShown() and not top.healing.fill:IsShown())
    assert(run.members[1]==first and top.item.talents and top.item.tooltip)
    for _,frame in ipairs(frames) do
        if rawget(frame,"item") and frame.item.boss=="e2801" then frame:OnClick() break end
    end
    assert(topMeter().item.text:find(first.name,1,true) and topMeter().damage.amount.text==20)
    local missing=false
    for _,frame in ipairs(frames) do
        local item=rawget(frame,"item")
        if item and item.meter and frame.healing.amount.text=="—" then missing=true end
    end
    assert(missing)
    firstRow():OnClick()
    first.stats,second.stats,first.bossStats=nil,nil,nil
    D.refresh(true)
    assert(not firstRow().damage:IsShown() and not firstRow().healing:IsShown())
end
local selectedAction
MenuUtil={CreateContextMenu=function(_,populate)
    populate(nil,{CreateButton=function(_,caption,action)
        assert(caption==D.L.viewTalents)
        selectedAction=action
    end})
end}
firstRow():OnClick("RightButton")
assert(selectedAction)
selectedAction()
assert(visibleText(D.L.noTalents))
firstRow():OnClick()
assert(firstRow().item.talents and visibleText("Jandice"))
local recorded=D.board("scholo")[1].members[1]
recorded.talents="@12~1~First~2~1:1:101:2:5/12~2~Second~0~2:1:102:0:3/12~3~Third~1~1:2:103:1:1"
firstRow():OnClick("RightButton")
selectedAction()
assert(visibleText("First") and visibleText("Second") and visibleText("Third"))
assert(visibleText("2/5") and visibleText("0/3") and visibleText("1/1"))
recorded.talents=nil
MenuUtil=nil
findButton(D.L.individual):OnClick()
assert(firstRow().item.text:find("|TInterface",1,true) and firstRow().item.value:match("%d+"))
-- Forever reports the class as the specialization, regardless of build.
local originalClass,originalSpec=UnitClass,GetSpecializationInfo
local active,spent=1,{5,20,0}
local middleBranch="Demonology"
C_ClassTalents={GetActiveConfigID=function() return active end}
C_Traits={
    GetConfigInfo=function(id) return {treeIDs={id+100}} end,
    GetGroupDisplayInfoByTreeID=function(tree)
        assert(tree==active+100)
        return {{groupID=2,orderIndex=1,displayName=middleBranch},
                {groupID=1,orderIndex=0,displayName="Affliction"},
                {groupID=3,orderIndex=2,displayName="Destruction"}}
    end,
    GetGroupCurrencyInfo=function(id,ids)
        assert(id==active and #ids==3)
        local result={}
        for _,group in ipairs(ids) do
            result[#result+1]={traitNodeGroupID=group,currencyInfos={{spent=spent[group]}}}
        end
        return result
    end,
}
local branches={Warlock="Demonology",Mage="Fire",Druid="Feral Combat",Warrior="Fury",
    Rogue="Combat",Paladin="Protection",Hunter="Marksmanship",Shaman="Enhancement",Priest="Holy"}
for class,branch in pairs(branches) do
    middleBranch=branch
    UnitClass=function() return class,class:upper() end
    GetSpecializationInfo=function() return 1,class end
    assert(D.ownSpec()==branch,class)
end
middleBranch=branches.Warlock
UnitClass=function() return "Warlock","WARLOCK" end
GetSpecializationInfo=function() return 1,"Warlock" end
event("TRAIT_CONFIG_UPDATED",active)
assert(visibleText("Warlock  ·  Demonology"))
active,spent=2,{0,10,31}
event("ACTIVE_PLAYER_SPECIALIZATION_CHANGED")
assert(visibleText("Warlock  ·  Destruction"))
spent={10,10,0}
assert(D.ownSpec()=="Affliction")
spent={0,0,0}
assert(D.ownSpec()=="?")
C_ClassTalents,C_Traits=nil,nil
UnitClass,GetSpecializationInfo=originalClass,originalSpec

-- Replay transmitted packets on an empty receiver and then replay duplicates.
for i=1,200 do tickers[.18]() end
DungeonChromieDB.partyRuns={}
for pass=1,2 do
    for _,v in ipairs(messages) do event("CHAT_MSG_ADDON",v[1],v[2],v[3],"Observador") end
end
assert(#D.board("scholo",true)==2 and D.board("scholo",true)[1].total==80)
assert(#D.board("scholo")[1].members==2 and #D.board("scholo")[1].splits==2)
event("CHAT_MSG_ADDON","DChromieParty1","H\t1\tbad\tscholo\t1\t2\t1","GUILD","Otro")
event("CHAT_MSG_ADDON","DChromieParty1","E\t1","GUILD","Otro")
assert(not DungeonChromieDB.partyRuns.bad)
-- Both shared-map wings and a Forever-only instance close on their final encounter.
leave()
env.map,env.name=189,"Scarlet Monastery"
enter()
assert(not DungeonChromieSession.key)
D.chooseWing("smlib")
assert(not DungeonChromieSession.start)
attack()
kill(447,"Doan",55)
assert(#D.board("smlib",true)==1)
leave()
env.map,env.name=3065,"Lokalisierter Name"
enter()
attack()
kill(3496,"Durgen",60)
assert(#D.board("than",true)==1)
print("OK: catalog, tracking, wipes, reload, re-entry, group changes, target, points, UI, sharing and wings")

-- Prove the same rule for every dungeon, including each wing on a shared map.
DungeonChromieDB.partyRuns={}
for _,d in ipairs(D.catalog) do
    local final
    for id,key in pairs(D.finalEncounter) do if key==d.key then final=id break end end
    for attempt=1,2 do
        leave()
        env.map,env.name=d.map,"Nombre localizado"
        env.clock=env.clock+60
        env.group=attempt
        enter()
        if d.family then D.chooseWing(d.key) end
        -- The second clear opens directly on the boss encounter.
        if attempt==1 then attack() end
        local r=DungeonChromieSession
        assert(r.key==d.key,d.key)
        if attempt==1 then assert(not r.target,d.key)
        else assert(r.target.key==d.key and r.target.total==120,d.key) end
        kill(final,"Final "..d.key,attempt==1 and 120 or 110)
        assert(r.done and #D.board(d.key,true)==attempt,d.key)
    end
    assert(D.board(d.key)[1].total==110,d.key)
end
print("OK: 70 runs, 35 independent leaderboards, fastest time across different groups in every dungeon")

-- Both BRD boards use the original run ID. Prove coverage from encounter or NPC splits.
local brdRuns={}
local member={guid="Player-Tester",name="Tester",level=55}
local direct={id="direct",key="brd",total=3600,members={member},splits={{id="e245"}}}
local complete={id="complete",key="brd",total=7020,members={member},splits={}}
for id=227,245 do complete.splits[#complete.splits+1]={id="e"..id} end
brdRuns.direct,brdRuns.complete=direct,complete
assert(D.runPoints("brd",7200,"full")==200 and D.runPoints("brd",7020,"full")==205)
assert(#D.boardFrom(brdRuns,"brd")==2 and D.boardFrom(brdRuns,"brd")[1]==direct)
assert(#D.boardFrom(brdRuns,"brd","full")==1 and D.boardFrom(brdRuns,"brd","full")[1]==complete)
assert(D.scoresFrom(brdRuns)[1].points==205)
direct.total=1800
assert(D.scoresFrom(brdRuns)[1].points==400)
complete.splits[4].id="n9027" -- any arena variant
complete.splits[19].id="e2790" -- Forever Emperor
complete.splits[17].id="n9034" -- one spirit alone is insufficient
complete.splits[#complete.splits+1]={id="n9028"}
assert(not D.isFullBRD(complete))
for npc=9035,9040 do complete.splits[#complete.splits+1]={id="n"..npc} end
assert(D.isFullBRD(complete))
complete.splits[1].id="n8923" -- a rare cannot replace Gerstahn
assert(not D.isFullBRD(complete))

-- Same model, different guards. NPC and encounter aliases still match across clients.
local function guards(...)
    local run={key="dmn",splits={}}
    for _,id in ipairs({...}) do run.splits[#run.splits+1]={id=id} end
    return D.routeSignature(run)
end
assert(guards("e364","e368")==guards("n11501","n14321","e364"))
assert(guards("e364","e368")~=guards("e362","e368"))
assert(not guards() and not guards("legacy"))
leave()
env.map,env.name=D.byKey.scholo.map,"Scholomance"
enter()
local function attempt(id,total,ids)
    local splits={}
    for _,boss in ipairs(ids) do splits[#splits+1]={id=boss,name=boss,at=total} end
    return {key="scholo",id=id,total=total,splits=splits,members={member}}
end
local withJandice=attempt("with-jandice",180,{"n10503","n1853"})
local filter=D.routeSignature(withJandice)
D.save(withJandice)
D.raceRoute("scholo",nil,filter)
attack()
assert(DungeonChromieSession.target==withJandice)
D.save(attempt("skip",65,{"e2801"}))
assert(DungeonChromieSession.target==withJandice)
local quicker=attempt("equivalent",150,{"e452","e463"})
D.save(quicker)
enter()
assert(DungeonChromieSession.target==quicker)
kill(2801,"Gandling",50)
assert(DungeonChromieSession.differentRoute)
assert(#D.board("scholo",nil,filter)==2)
assert(D.board("scholo",nil,filter)[1]==quicker)
print("OK: equivalent boss sets, live record updates and a different finish route")

-- Missing the first boss kill prevents a later ranked start.
local function nextVisit()
    leave()
    env.clock=env.clock+120
    enter()
end
nextVisit()
local entry=DungeonChromieSession.enteredAt
event("BOSS_KILL",2804,"Jandice")
env.clock=entry+1440
event("PLAYER_ENTERING_WORLD",false,true)
attack()
assert(DungeonChromieSession.start==entry+1440 and not DungeonChromieSession.fresh)
kill(2801,"Gandling",60)
local ranked=#D.board("scholo")
local function practice()
    assert(not DungeonChromieSession.fresh)
    attack()
    kill(2801,"Gandling",40)
    assert(#D.board("scholo")==ranked)
end
env.defeated=1
nextVisit()
practice()
env.defeated=0
env.far=true
nextVisit()
tickers[.25]()
assert(waiting())
env.far=false
DungeonChromieSession=nil
event("PLAYER_ENTERING_WORLD",false,true)
practice()
env.bossCount=0
nextVisit()
practice()
leave()
INSTANCE_RESET_SUCCESS="%s reset"
event("CHAT_MSG_SYSTEM","Scholomance reset")
enter()
assert(DungeonChromieSession.fresh)
DungeonChromieDB.runs={legacy={key="scholo",total=1}}
assert(#D.board("scholo")==ranked)
print("OK: pre-start combat, practice, reload, late join, missing progress, named reset, legacy isolation")

-- Three of five are buffing. A trip back outside to summon must keep the group waiting.
env.size,env.bossCount=4,5
env.away={party3=true,party4=true}
DungeonChromieSession=nil
nextVisit()
tickers[.25]()
assert(waiting())
leave()
env.clock=env.clock+600
enter()
env.away={party4=true}
tickers[.25]()
assert(waiting())
env.away=nil
env.clock=env.clock+300
attack()
local stamp=env.clock
local before=#chat
for _,cb in ipairs(after) do cb() end
after={}
assert(#chat==before+1 and chat[#chat][2]=="PARTY")
assert(chat[#chat][1]=="[DungeonChromie] "..D.L.partyStarted:format(D.byKey.scholo.name))
assert(DungeonChromieSession.start==stamp and DungeonChromieSession.fresh)
event("ENCOUNTER_END",2804,"Jandice",1,5,0)
assert(#chat==before+1)
kill(2804,"Jandice",20)
assert(#chat==before+2 and chat[#chat][1]=="[DungeonChromie] "..D.L.partyBoss:format("Jandice"))
kill(2801,"Gandling",50)
assert(DungeonChromieSession.splits[2].at==70)
assert(chat[#chat-1][1]=="[DungeonChromie] "..D.L.partyBoss:format("Gandling"))
assert(#chat==before+4 and chat[#chat][1]=="[DungeonChromie] "..D.L.completed:format(D.byKey.scholo.name,"1:10"))
local found=false
for _,r in ipairs(D.board("scholo")) do if #r.members==5 and r.total==70 then found=true end end
assert(found)

-- A non-leader starts once. A crossed, earlier signal can only extend elapsed time.
nextVisit()
env.leader="party1"
env.clock=env.clock+8
local firstHit=env.clock
attack()
assert(DungeonChromieSession.start==firstHit)
local roster=DungeonChromieSession.members
env.clock=env.clock+1
attack()
local function signal(sender,stamp)
    event("CHAT_MSG_ADDON","DChromieParty1","GO\t289\t"..stamp.."\t1\tPULL","PARTY",sender)
end
signal("outsider-Realm",firstHit-2)
assert(DungeonChromieSession.start==firstHit)
local beforeCrossed=#chat
signal("party2-Realm",firstHit-1)
signal("party1-Realm",firstHit+1)
assert(DungeonChromieSession.start==firstHit-1 and DungeonChromieSession.members==roster)
DungeonChromieDB.partyRuns={}
kill(2801,"Gandling",10)
for _,cb in ipairs(after) do cb() end
after={}
assert(#chat==beforeCrossed)
local points=D.scores()
assert(#D.board("scholo")==1 and #points==5)
for _,player in ipairs(points) do assert(player.points==D.runPoints("scholo",12)) end
nextVisit()
signal("party2-Realm",env.clock)
assert(DungeonChromieSession.start==env.clock)
kill(2801,"Gandling",10)
env.leader=nil
nextVisit()
event("PLAYER_STARTED_MOVING")
attack()
assert(DungeonChromieSession.fresh)
print("OK: 3/5, summoning, 4/5, buffs, shared first combat, entrance guard and group finish")

DungeonChromieDB.partyRuns={}
local function addTime(group,seconds,boss)
    local run=attempt(group.."-"..seconds..boss,seconds,{"e"..boss,"e2801"})
    run.members={{guid=group,name=group,level=55},{guid="healer",name="Healer",level=55}}
    if seconds%2==0 then run.members[1],run.members[2]=run.members[2],run.members[1] end
    D.save(run)
    return D.routeSignature(run)
end
local function playerPoints(guid)
    for _,player in ipairs(D.scores()) do
        if player.guid==guid then return player.points end
    end
end
local sig=addTime("A",2400,2804)
addTime("B",1800,2804)
addTime("C",2000,2804)
addTime("D",2200,2804)
addTime("A",5001,2804)
assert(playerPoints("A")==250 and D.scoreTarget("scholo",nil,sig)==3000)
local other=addTime("F",900,2811)
assert(D.scoreTarget("scholo",nil,sig)==3000)
addTime("E",1500,2804)
assert(D.scoreTarget("scholo",nil,sig)==2000 and playerPoints("A")==166)
addTime("G",2600,2804)
assert(D.scoreTarget("scholo",nil,sig)==2100 and playerPoints("A")==175)
addTime("D",1401,2804)
assert(D.scoreTarget("scholo",nil,sig)==1900 and playerPoints("A")==158)
assert(D.scoreTarget("scholo",nil,other)==3000)
print("OK: dynamic rescoring, roster deduplication, separate routes, median threshold and cache invalidation")

-- Use the settings controls to mute each outgoing notice independently.
local controls={}
for _,frame in ipairs(frames) do
    if frame.kind=="CheckButton" then controls[#controls+1]=frame end
end
findButton(D.L.settings):OnClick()
local kinds={"start","boss","finish"}
for i,kind in ipairs(kinds) do
    local control=controls[i]
    assert(control:GetChecked())
    control:SetChecked(false)
    control:OnClick()
    event("ADDON_LOADED","DungeonChromie")
    findButton(D.L.groups):OnClick()
    findButton(D.L.settings):OnClick()
    assert(not control:GetChecked() and DungeonChromieDB.partyNotices[kind]==false)
    local count=#chat
    for _,other in ipairs(kinds) do D.announceParty(other,other) end
    assert(#chat==count+2)
    for n=count+1,#chat do assert(chat[n][1]~="[DungeonChromie] "..kind) end
    control:SetChecked(true)
    control:OnClick()
    assert(D.partyNoticeEnabled(kind))
end
for _,control in ipairs(controls) do control:SetChecked(false) control:OnClick() end
local count=#chat
DungeonChromieDB.partyRuns={}
DungeonChromieSession=nil
nextVisit()
attack()
kill(2804,"Jandice",30)
kill(2801,"Gandling",40)
assert(#chat==count and #D.board("scholo")==1 and #D.scores()==5)
print("OK: independent party notices, persistence, re-enabling, silent ranked finish")

-- A generic shared map can start immediately. Correcting a manual pick keeps
-- the final boss timestamp even if the player takes time to confirm.
leave()
env.map,env.name=189,"Scarlet Monastery"
enter()
attack()
assert(not DungeonChromieSession.key)
kill(448,"Herod",45)
assert(DungeonChromieSession.done and DungeonChromieSession.key=="smarm")
nextVisit()
D.chooseWing("smlib")
attack()
kill(448,"Herod",42)
assert(not DungeonChromieSession.done and DungeonChromieSession.wingFinish.key=="smarm")
env.clock=env.clock+15
D.confirmWing()
local corrected=D.board("smarm")[1]
assert(DungeonChromieSession.done and corrected.total==42 and #corrected.splits==1)
nextVisit()
D.chooseWing("smarm")
attack()
DungeonChromieSession.target={splits={{id="n3975",name="Other locale",at=50}}}
kill(448,"Herod",48)
assert(DungeonChromieSession.delta==-2)
for _,d in ipairs(D.catalog) do assert(D.finishBosses[d.key],d.key) end
print("OK: automatic wing, corrected finish time, equivalent split IDs, boss objectives")

-- Learn the real portal on entry. Loading at a different location must never
-- turn that location into an entrance, even when every boss is alive.
local px,py=100,200
function UnitPosition() return px,py end
leave()
env.map,env.name=2994,"Alcaz Prison"
DungeonChromieSession=nil
enter()
local function loadInside()
    DungeonChromieSession=nil
    event("PLAYER_ENTERING_WORLD",false,true)
    tickers[.25]()
end
loadInside()
assert(waiting())
attack()
assert(DungeonChromieSession.fresh)
kill(3409,"Blazeroar",42)
assert(D.board("alcaz")[1].total==42)
px=300
loadInside()
DungeonChromieSession.loadedInside=nil
enter()
assert(DungeonChromieSession.loadedInside and not D.canStartRanked(DungeonChromieSession))
loadInside()
assert(waiting() and hudField(D.L.practiceEntrance,"text"):IsShown())
attack()
assert(not DungeonChromieSession.fresh)
px=100
env.defeated=1
loadInside()
D.receivePartyStart(2994,env.clock,true,"Player-1-A",true)
assert(not DungeonChromieSession.fresh)
env.defeated=0
env.bossCount=0
loadInside()
assert(waiting() and hudField(D.L.practiceProgressUnknown,"text"):IsShown())
env.bossCount=5
tickers[.25]()
assert(waiting())
UnitPosition=nil
loadInside()
assert(waiting() and hudField(D.L.practiceEntrance,"text"):IsShown())
D.receivePartyStart(2994,env.clock,true,"Player-1-A",true)
assert(DungeonChromieSession.fresh)
print("OK: ranked inside start, entrance evidence, boss progress and nearby shared start")

-- First through the Alcaz portal, assemble the group while the server loads
-- progress. Interior floor coordinates can verify a small step without UnitPosition.
local floorID,floorX=100,0.5
Enum=Enum or {}
Enum.UIMapType={Dungeon=4}
C_Map={
    GetBestMapForUnit=function() return floorID end,
    GetMapInfo=function() return {mapType=4} end,
    GetPlayerMapPosition=function() return {GetXY=function() return floorX,0.5 end} end,
    GetMapWorldSize=function() return 1000,800 end,
}
leave()
DungeonChromieSession=nil
env.bossCount=0
enter()
assert(D.canStartRanked(DungeonChromieSession))
tickers[.25]()
assert(waiting())
event("PLAYER_STARTED_MOVING")
floorX=0.51
env.bossCount=5
assert(D.canStartRanked(DungeonChromieSession))
floorID=101
assert(not D.atEntrance(DungeonChromieSession))
floorID,floorX=100,0.6
assert(D.atEntrance(DungeonChromieSession))
floorX=0.601
assert(not D.atEntrance(DungeonChromieSession))
floorX=0.51
env.defeated=1
assert(not D.canStartRanked(DungeonChromieSession))
env.defeated,env.bossCount=0,0
tickers[.25]()
assert(waiting() and hudField(D.L.practiceBossKilled,"text"):IsShown())
D.receivePartyStart(2994,env.clock,true,"Player-1-A",true)
assert(not DungeonChromieSession.fresh and DungeonChromieSession.practiceReason=="practiceBossKilled")

-- A fresh portal crossing can start even when the game never supplies a
-- lockout count. A cold login still needs evidence from the game or party.
leave()
DungeonChromieSession=nil
enter()
attack()
assert(DungeonChromieSession.fresh and not DungeonChromieSession.practiceReason)
loadInside()
assert(D.startBlock(DungeonChromieSession)=="practiceProgressUnknown")
D.receivePartyStart(2994,env.clock,true,"Player-1-A",true)
assert(DungeonChromieSession.fresh)
loadInside()
event("PLAYER_REGEN_DISABLED")
assert(not DungeonChromieSession.start)
D.receivePartyStart(2994,env.clock,true,"Player-1-A",true)
assert(DungeonChromieSession.fresh)
env.bossCount=5
print("OK: delayed boss progress and floor-specific entrance distance")

-- Coordinates arrive just after the loading screen. Only a player who stayed
-- still throughout the retry may supply the missing portal position.
GetUnitSpeed=function() return 0 end
C_Map=nil
local function latePositionVisit()
    leave()
    DungeonChromieSession=nil
    UnitPosition=nil
    enter()
    UnitPosition=function() return 42,75 end
    return after[#after]
end
local retry=latePositionVisit()
assert(not DungeonChromieSession.doorX)
retry()
assert(DungeonChromieSession.doorX==42)
retry=latePositionVisit()
event("PLAYER_STARTED_MOVING")
retry()
assert(not DungeonChromieSession.doorX)
print("OK: delayed doorway position and movement before retry")

for _,d in ipairs(D.catalog) do
    assert(d.minLevel>0 and d.maxLevel>=d.minLevel and d.maxLevel<=60)
    assert(D.levelRanked({key=d.key,members={{level=1},{level=d.maxLevel}}}))
    assert(not D.levelRanked({key=d.key,members={{level=1},{level=d.maxLevel+1}}}))
end
DungeonChromieDB.partyRuns={}
env.map,env.name=34,"The Stockade"
env.partnerLevel=50
nextVisit()
tickers[.25]()
assert(waiting() and hudField(D.L.levelPractice:format(50,32),"text"):IsShown())
assert(D.levelNotice(DungeonChromieSession)==D.L.levelPractice:format(50,32))
attack()
env.partnerLevel=32
kill(2760,"Thredd",20)
assert(not next(DungeonChromieDB.partyRuns))
nextVisit()
attack()
env.partnerLevel=33
kill(2760,"Thredd",40)
assert(#D.board("stock")==1 and D.board("stock")[1].total==40)
local stock=D.board("stock")[1]
local route=D.routeSignature(stock)
for i=1,5 do
    D.save({key="stock",id="carry"..i,total=i,members={{guid="X"..i,level=60}},splits=stock.splits})
end
D.save({key="stock",id="unknown",total=2,members={{guid="X",level=0}},splits=stock.splits})
assert(#D.boardFrom(DungeonChromieDB.partyRuns,"stock",nil,nil,true)==6)
assert(D.board("stock")[1]==stock and #D.scores()==#stock.members)
assert(D.scoreTarget("stock",nil,route)==1200)
env.map,env.name,env.partnerLevel=189,"Scarlet Monastery",42
nextVisit()
attack()
assert(not DungeonChromieSession.key)
kill(447,"Doan",22)
assert(#D.board("smlib")==0)
nextVisit()
D.chooseWing("smlib")
attack()
kill(448,"Herod",23)
D.confirmWing()
assert(#D.board("smarm")==1)
print("OK: all level caps, live and historic carries, frozen levels, corrected wing")

-- A saved interior floor fixes a later login at that same entrance,
-- even when UnitPosition is unavailable on both visits.
do
    leave()
    DungeonChromieSession=nil
    env.map,env.name,env.partnerLevel=2994,"Alcaz Prison",32
    UnitPosition=nil
    local floorID,floorX=100,0.5
    C_Map={
        GetBestMapForUnit=function() return floorID end,
        GetMapInfo=function() return {mapType=Enum.UIMapType.Dungeon} end,
        GetPlayerMapPosition=function() return {GetXY=function() return floorX,0.5 end} end,
        GetMapWorldSize=function() return 1000,800 end,
    }
    enter()
    floorX=0.6
    loadInside()
    assert(D.atEntrance(DungeonChromieSession))
    floorX=0.601
    assert(not D.atEntrance(DungeonChromieSession))
    floorID,floorX=101,0.5
    assert(not D.atEntrance(DungeonChromieSession))
    floorID=100
    env.map,env.name=34,"The Stockade"
    loadInside()
    assert(not D.atEntrance(DungeonChromieSession))
    C_Map=nil
end
print("OK: floor-only entrance on login, exact radius, floor and instance isolation")

-- Some normal dungeons never provide a lockout API. New witnessed entry,
-- returning to the completed copy, and a named reset must stay distinct.
do
    GetInstanceLockTimeRemaining=nil
    leave()
    DungeonChromieSession=nil
    env.map,env.name,env.partnerLevel=289,"Scholomance",32
    enter()
    tickers[.25]()
    assert(waiting())
    attack()
    kill(2801,"Gandling",35)
    nextVisit()
    assert(D.startBlock(DungeonChromieSession)=="practiceProgressUnknown")
    D.receivePartyStart(289,env.clock,true,"Player-1-A",true)
    assert(not DungeonChromieSession.fresh)
    leave()
    event("CHAT_MSG_SYSTEM","Scholomance reset")
    enter()
    assert(D.canStartRanked(DungeonChromieSession))
end
print("OK: ranked portal without lockouts, known re-entry and named reset")

-- Alcaz can hide both coordinate systems while the party gathers.
do
    env.map,env.name=2994,"Alcaz Prison"
    env.level,env.partnerLevel=50,50
    local speed=0
    GetUnitSpeed=function() return speed end
    UnitPosition=nil
    C_Map=nil
    local function walk(seconds)
        speed=7
        event("PLAYER_STARTED_MOVING")
        env.clock=env.clock+seconds
        speed=0
        event("PLAYER_STOPPED_MOVING")
    end
    leave()
    DungeonChromieSession=nil
    enter()
    walk(2)
    env.clock=env.clock+600
    tickers[.25]()
    assert(waiting())
    attack()
    assert(DungeonChromieSession.fresh)
    kill(3409,"Blazeroar",41)
    assert(D.board("alcaz")[1].total==41)
    leave()
    DungeonChromieSession=nil
    enter()
    walk(7)
    walk(7)
    assert(D.atEntrance(DungeonChromieSession))
    walk(1)
    assert(not D.atEntrance(DungeonChromieSession))
    -- Returning to a previously learned portal is verifiable once position returns.
    UnitPosition=function() return 100,200 end
    assert(D.canStartRanked(DungeonChromieSession))
    event("PLAYER_REGEN_DISABLED")
    assert(not DungeonChromieSession.start and D.canStartRanked(DungeonChromieSession))
    UnitPosition=nil
    loadInside()
    assert(not D.atEntrance(DungeonChromieSession))
    leave()
    DungeonChromieSession=nil
    enter()
    after[#after-2]()
    UnitPosition=function() return 400,400 end
    after[#after-1]()
    assert(DungeonChromieSession.doorX==400)
    UnitPosition=function() return 501,400 end
    assert(not D.atEntrance(DungeonChromieSession))
    UnitPosition=nil
    assert(not D.atEntrance(DungeonChromieSession))
end
print("OK: Alcaz short movement, stationary wait, cumulative travel, cached portal and delayed coordinates")

-- With both speed and coordinates hidden, count only the moving intervals.
do
    GetUnitSpeed=function() error("unavailable") end
    UnitPosition=nil
    C_Map=nil
    DungeonChromieSession=nil
    nextVisit()
    local function step(seconds)
        event("PLAYER_STARTED_MOVING")
        env.clock=env.clock+1
        tickers[.3]()
        env.clock=env.clock+seconds-1
        event("PLAYER_STOPPED_MOVING")
    end
    step(2)
    env.clock=env.clock+900
    tickers[.25]()
    assert(waiting())
    step(8)
    assert(D.atEntrance(DungeonChromieSession))
    step(1)
    assert(not D.atEntrance(DungeonChromieSession))
    leave()
    enter()
    assert(D.canStartRanked(DungeonChromieSession))
    function UnitAffectingCombat(unit) return unit==env.fighting end
    env.fighting="party1"
    event("UNIT_FLAGS","party1")
    assert(not DungeonChromieSession.start and D.canStartRanked(DungeonChromieSession))
    env.fighting=nil
    event("UNIT_FLAGS","party1")
    event("PLAYER_REGEN_DISABLED")
    event("PLAYER_REGEN_ENABLED")
    assert(D.canStartRanked(DungeonChromieSession))
    env.attacker="Creature-0-0-0-0-123-1"
    env.victim="Player-Stranger"
    event("COMBAT_LOG_EVENT_UNFILTERED")
    assert(D.canStartRanked(DungeonChromieSession))
    assert(not DungeonChromieSession.start)
    env.victim=env.attacker
    env.attacker=UnitGUID("party1")
    env.fighting="party1"
    local stamp=env.clock
    event("COMBAT_LOG_EVENT_UNFILTERED")
    assert(DungeonChromieSession.start==stamp and DungeonChromieSession.fresh)
    env.clock=stamp+1
    event("COMBAT_LOG_EVENT_UNFILTERED")
    attack()
    assert(DungeonChromieSession.start==stamp)
    DungeonChromieSession=nil
    nextVisit()
    local remote=env.clock
    event("CHAT_MSG_ADDON","DChromieParty1","GO\t"..env.map.."\t"..remote.."\t1\tPULL","PARTY","party1-Realm")
    assert(DungeonChromieSession.start==remote and DungeonChromieSession.fresh)
    env.clock=remote+1
    event("COMBAT_LOG_EVENT_UNFILTERED")
    assert(DungeonChromieSession.start==remote)
    env.fighting=nil
    DungeonChromieSession=nil
    nextVisit()
    env.far=true
    tickers[.25]()
    assert(waiting())
    env.attacker=UnitGUID("player")
    event("COMBAT_LOG_EVENT_UNFILTERED")
    local original=env.clock
    assert(DungeonChromieSession.start==original and DungeonChromieSession.fresh)
    DungeonChromieSession=nil
    nextVisit()
    local reply=table.concat({"ACTIVE",env.map,original,1,env.clock,2,UnitGUID("player")},"\t")
    event("CHAT_MSG_ADDON","DChromieParty1",reply,"PARTY","party1-Realm")
    assert(DungeonChromieSession.start==original and DungeonChromieSession.fresh)
    assert(DungeonChromieSession.lateJoin and DungeonChromieSession.deaths==2)
    env.far=false
    attack()
    assert(DungeonChromieSession.start==original)
end
print("OK: portal and movement events alone, regrouping, travel limit, re-entry and combat")

-- Three at the portal, two on their way. All five earn the original time.
DungeonChromieSession=nil
DungeonChromieDB.partyRuns={}
env.size=4
env.away={party3=true,party4=true}
nextVisit()
assert(not DungeonChromieSession.start)
env.attacker=UnitGUID("party1")
event("COMBAT_LOG_EVENT_UNFILTERED")
local pulledAt=env.clock
assert(DungeonChromieSession.fresh and DungeonChromieSession.start==pulledAt)
env.clock=pulledAt+120
env.away=nil
event("GROUP_ROSTER_UPDATE")
attack()
kill(3409,"Blazeroar",41)
local result=assert(D.board("alcaz")[1])
assert(result.total==161 and #result.members==5 and #D.scores()==5)
print("OK: 3/5 first attack, late arrivals and full party scoring")

-- A listed party member who first enters after a kill cannot inherit points.
do
    local prevPosition=UnitPosition
    local arrived=false
    UnitPosition=function(unit)
        return nil,nil,nil,(unit=="party1" and not arrived) and 0 or env.map
    end
    DungeonChromieSession=nil
    DungeonChromieDB.partyRuns={}
    nextVisit()
    attack()
    kill(3418,"Katerina",20)
    arrived=true
    env.clock=env.clock+4
    local entry=env.clock
    event("CHAT_MSG_ADDON","DChromieParty1","JOIN\t"..env.map.."\t"..entry,"PARTY","party1-Realm")
    kill(3409,"Blazeroar",40)
    local completed=assert(D.board("alcaz")[1])
    local absent
    for _,m in ipairs(completed.members) do
        if m.guid==UnitGUID("party1") then absent=m end
    end
    assert(absent.missedBoss and #D.scores()==#completed.members-1)
    local replica={}
    D.mergeMemberData(replica,D.memberData(absent),completed)
    assert(replica.missedBoss)
    UnitPosition=prevPosition

    -- The late arrival may see combat before the original timer reply.
    DungeonChromieSession=nil
    nextVisit()
    entry=env.clock
    attack()
    local reply=table.concat({"ACTIVE",env.map,entry-150,1,entry,0,UnitGUID("player"),1},"\t")
    event("CHAT_MSG_ADDON","DChromieParty1",reply,"PARTY","party1-Realm")
    assert(DungeonChromieSession.lateJoin and not DungeonChromieSession.fresh)
    kill(3409,"Blazeroar",30)
    assert(#D.board("alcaz")==1)

    -- Even without a peer, entering during a boss or discovering extra
    -- completed encounters at finish prevents a partial clear.
    DungeonChromieSession=nil
    IsEncounterInProgress=function() return true end
    nextVisit()
    IsEncounterInProgress=nil
    attack()
    kill(3409,"Blazeroar",30)
    assert(not DungeonChromieSession.fresh and #D.board("alcaz")==1)
    DungeonChromieSession=nil
    nextVisit()
    attack()
    local previousLock=GetInstanceLockTimeRemaining
    GetInstanceLockTimeRemaining=function() return 0,false,5,3 end
    kill(3409,"Blazeroar",30)
    GetInstanceLockTimeRemaining=previousLock
    assert(not DungeonChromieSession.fresh and #D.board("alcaz")==1)
end
print("OK: late entry after a boss, peer credit, mid-encounter entry and delayed lockout")

-- Sunken Temple follows the same automatic start rule as every dungeon.
do
    env.map,env.name=109,"The Temple of Atal'Hakkar"
    env.size,env.level,env.partnerLevel=4,52,52
    local x=1000
    function UnitPosition(unit)
        if unit=="player" then return x,200,0,109 end
    end
    DungeonChromieSession=nil
    nextVisit()
    assert(DungeonChromieSession.key=="st")
    x=1100
    assert(D.atEntrance(DungeonChromieSession))
    x=1200
    assert(not D.atEntrance(DungeonChromieSession))
    env.away={party3=true,party4=true}
    tickers[.25]()
    assert(waiting())
    local firstAttack=env.clock
    -- A manual message from an older client cannot change the waiting state.
    event("CHAT_MSG_ADDON","DChromieParty1","GO\t109\t"..firstAttack.."\t1","PARTY","party1-Realm")
    assert(not DungeonChromieSession.start)
    env.pet="Pet-0-0-0-0-456-1"
    env.combatEvent="SPELL_MISSED"
    env.attacker,env.victim=UnitGUID("pet"),"Creature-0-0-0-0-999-1"
    event("COMBAT_LOG_EVENT_UNFILTERED")
    env.pet,env.combatEvent=nil,nil
    assert(DungeonChromieSession.start==firstAttack and DungeonChromieSession.fresh)
    env.away=nil
    env.clock=firstAttack+80
    event("GROUP_ROSTER_UPDATE")
    attack()
    assert(DungeonChromieSession.start==firstAttack)
    event("CHAT_MSG_ADDON","DChromieParty1","GO\t109\t"..(env.clock-1).."\t0","PARTY","party1-Realm")
    assert(DungeonChromieSession.start==firstAttack and DungeonChromieSession.fresh)
end
print("OK: Sunken Temple combat at 200 yards, legacy start ignored and regrouping")

-- Upper and Lower Blackrock Spire share map 229. A ten-player raid uses both subgroups.
do
    function IsInRaid() return true end
    function GetNumGroupMembers() return 10 end
    function GetNumSubgroupMembers() return 4 end
    function UnitIsUnit(a,b) return UnitGUID(a)==UnitGUID(b) end
    local oldGUID=UnitGUID
    function UnitGUID(unit)
        if unit=="raid7" then return oldGUID("player") end
        if unit:match("^raid%d+$") then return "Player-"..unit end
        return oldGUID(unit)
    end
    for _,kind in ipairs({"raid","party"}) do
        DungeonChromieSession=nil
        DungeonChromieDB.partyRuns={}
        leave()
        env.map,env.name,env.kind=229,"Blackrock Spire",kind
        env.clock=env.clock+120
        event("ZONE_CHANGED_NEW_AREA")
        assert(DungeonChromieSession.key=="ubrs")
        env.attacker,env.victim=UnitGUID("raid10"),"Creature-0-0-0-0-999-1"
        event("COMBAT_LOG_EVENT_UNFILTERED")
        local run=DungeonChromieSession
        assert(run.fresh and run.start==env.clock and #run.members==10)
        local go=messages[#messages]
        assert(go[3]=="RAID" and go[2]:match("^GO"))
        kill(3069,"General Drakkisath",71)
        local record=assert(D.board("ubrs")[1])
        assert(record.total==71 and #record.members==10 and #D.scores()==10)
    end
    DungeonChromieSession=nil
    env.map,env.name,env.kind=249,"Onyxia","raid"
    event("ZONE_CHANGED_NEW_AREA")
    assert(not DungeonChromieSession)
end
print("OK: ten-player UBRS, raid sync, second subgroup pull, finish and individual credit")
