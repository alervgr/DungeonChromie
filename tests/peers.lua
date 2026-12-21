-- Isolated addon clients, each with a separate SavedVariables table.
local clients, sent, time = {}, {}, 1000
local function newClient(name)
    local c={name=name, ticks={}, sentRuns=0}
    clients[name]=c
    local env=setmetatable({},{__index=_G})
    local D={}
    env.DungeonChromieDB={partyRuns={}}
    c.D,c.env=D,env
    env.LE_PARTY_CATEGORY_INSTANCE=2
    env.IsInGroup=function(category) return not category and c.party==true end
    env.IsInGuild=function() return c.guild==true end
    env.IsInRaid=function() return false end
    env.GetTime=function() return time end
    env.UnitGUID=function() return "Player-"..name end
    env.UnitName=function() return c.near end
    env.UnitIsPlayer=function() return c.near~=nil end
    env.UnitIsFriend=function() return true end
    env.UnitIsUnit=function() return false end
    env.C_Timer={NewTicker=function(interval,cb) c.ticks[interval]=cb end}
    env.CreateFrame=function()
        return {RegisterEvent=function() end, SetScript=function(_,_,cb)
            c.fire=function(event,...) cb(nil,event,...) end
        end}
    end
    env.strsplit=function(sep,input)
        local fields={}
        for s in (input..sep):gmatch("(.-)"..sep) do fields[#fields+1]=s end
        return unpack(fields)
    end
    env.C_ChatInfo={RegisterAddonMessagePrefix=function() end,SendAddonMessage=function(prefix,msg,ch,target)
        assert(prefix=="DChromieParty1","entry-timed records use their own wire protocol")
        if msg:match("^H\t") then c.sentRuns=c.sentRuns+1 end
        for other,peer in pairs(clients) do
            if (ch=="WHISPER" and target==other) or (ch=="GUILD" and c.guild and peer.guild)
                or (ch=="PARTY" and c.party and peer.party) then
                sent[#sent+1]=function() peer.fire("CHAT_MSG_ADDON",prefix,msg,ch,name) end
            end
        end
    end}
    for _,file in ipairs({"Catalog","BossPortraits","Records","RunData","Sharing"}) do
        setfenv(assert(loadfile(file..".lua")),env)("DungeonChromie",D)
    end
    return c
end
local function drain()
    for _=1,800 do
        for _,c in pairs(clients) do c.ticks[.18]() end
        local current=sent
        sent={}
        for _,deliver in ipairs(current) do deliver() end
    end
end
local a,b,c,d=newClient("Ana"),newClient("Bea"),newClient("Cris"),newClient("Dani")
for i=1,5 do
    local t=80+i
    a.D.save({id="Player-Ana:scholo:"..(10000+i*10),key="scholo",total=t,
        members={{guid="Player-Ana",name="Ana",race="Gnomo",spec="Fuego",class="MAGE",level=55},
        {guid="Player-Otro",name="Otro",race="Elfo",spec="Furia",level=60}},
        splits={{id="e2801",name="Gandling",at=t,duration=15}}})
end
local source=a.D.board("scholo")[1]
local spells={}
for i=1,50 do spells[i]=(10000+i)..":1" end
source.members[1].talents=table.concat(spells,",")
source.members[1].stats={1250,500}
source.members[1].bossStats={e2801={600,300}}
a.near="Bea"
a.fire("NAME_PLATE_UNIT_ADDED","nameplate1")
drain()
assert(#b.D.board("scholo")==5 and a.sentRuns==5)
-- Repeated sightings do not send duplicates.
a.fire("UPDATE_MOUSEOVER_UNIT")
drain()
assert(a.sentRuns==5)
b.party,c.party=true,true
c.fire("GROUP_ROSTER_UPDATE")
drain()
assert(#c.D.board("scholo")==5)
c.guild,d.guild=true,true
d.fire("PLAYER_GUILD_UPDATE")
drain()
assert(#d.D.board("scholo")==5 and d.D.board("scholo")[1].total==81)
assert(#d.D.scores()==2 and d.D.board("scholo")[1].members[1].spec=="Fuego")
assert(d.D.scores()[1].class=="MAGE" and d.D.board("scholo")[1].members[2].class==nil)
local remote=d.D.board("scholo")[1].members[1]
assert(remote.talents==source.members[1].talents and remote.stats[2]==500 and remote.bossStats.e2801[1]==600)
source.members[1].stats[1]=1600
source.members[1].missedBoss=true
time=time+700
a.ticks[30]()
b.ticks[30]()
a.fire("PLAYER_TARGET_CHANGED")
drain()
assert(a.sentRuns==5 and b.sentRuns==5)
assert(b.D.board("scholo")[1].members[1].stats[1]==1600)
local updated=b.D.board("scholo")[1]
assert(updated.members[1].missedBoss and #b.D.scoresFrom({updated})==1)
assert(b.D.scoresFrom({updated})[1].guid==updated.members[2].guid)
print("OK: proximity -> party -> guild, paginated history, forwarding and deduplication")

local routeRun={id="Player-Ana:scholo:13000",key="scholo",total=120,deaths=4,
    members=c.D.board("scholo")[1].members,
    splits={{id="n10503",name="Jandice",at=60},{id="n1853",name="Gandling",at=120}}}
c.D.save(routeRun)
d.D.requestRecord("scholo",nil,nil,"e2801,e2804")
drain()
assert(d.env.DungeonChromieDB.partyRuns[routeRun.id].deaths==4)
print("OK: guild supplies the fastest matching route even when another route is faster")

local ten={}
for i=1,10 do
    ten[i]={guid="Player-"..i,name="Player"..i,race="Orc",spec="Arms",class="WARRIOR",level=60}
end
local upper={id="Player-1:ubrs:15000",key="ubrs",members=ten,total=300,
    splits={{id="e3069",name="General Drakkisath",at=300}}}
c.D.broadcast(upper)
drain()
assert(#d.D.board("ubrs")[1].members==10)
upper.key,upper.id="lbrs","Player-1:lbrs:15000"
c.D.broadcast(upper)
drain()
assert(#d.D.board("lbrs")==0)
print("OK: ten-player UBRS record shared intact, five-player limit on other wings")
