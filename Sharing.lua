local _, D = ...
local prefix="DChromieParty1"
local comm=C_ChatInfo
local pending,queue={},{}
local serial=0
local function partyChannel()
    if IsInRaid() then
        local r=DungeonChromieSession
        if not r or r.outside or r.map~=D.byKey.ubrs.map or D.groupSize()>10 then return end
        return IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and "INSTANCE_CHAT" or "RAID"
    end
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInGroup() then return "PARTY" end
end
function D.partyNoticeEnabled(kind)
    local prefs=DungeonChromieDB.partyNotices
    return not prefs or prefs[kind]~=false
end
function D.announceParty(kind,message)
    if not D.partyNoticeEnabled(kind) then return end
    local channel=partyChannel()
    local sendChat=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    if channel and sendChat then pcall(sendChat,"[DungeonChromie] "..message,channel) end
end
local function enqueue(ch,target,...)
    if not ch or not comm then return end
    local fields={...}
    for i,v in ipairs(fields) do fields[i]=tostring(v):gsub("[%c|]"," ") end
    local msg=table.concat(fields,"\t")
    if #msg<=250 then
        queue[#queue+1]={ch,msg,target}
        return true
    end
end
local function send(ch,...) enqueue(ch,nil,...) end
local function whisper(target,...) enqueue("WHISPER",target,...) end
C_Timer.NewTicker(0.18,function()
    local item=queue[1]
    if not item or (comm.InChatMessagingLockdown and comm.InChatMessagingLockdown()) then return end
    local ok,result=pcall(comm.SendAddonMessage,prefix,item[2],item[1],item[3])
    local codes=Enum and Enum.SendAddonMessageResult or {}
    if ok and (result==(codes.AddonMessageThrottle or 3) or result==(codes.ChannelThrottle or 8)
        or result==(codes.AddOnMessageLockdown or 11)) then return end
    table.remove(queue,1)
end)
-- Entry handshakes expire while long history transfers may still be queued.
local function sendVisit(ch,...)
    if enqueue(ch,nil,...) then table.insert(queue,1,table.remove(queue)) end
end
function D.sendPartyStart(map,stamp,ranked)
    -- Bypass the history queue so the other timers start together.
    local ch=partyChannel()
    if ch and comm then
        local flag=ranked and 1 or 0
        local message=table.concat({"GO",map,stamp,flag,"PULL"},"\t")
        local ok,result=pcall(comm.SendAddonMessage,prefix,message,ch)
        if not ok or (result and result~=0) then
            table.insert(queue,1,{ch,message})
        end
    end
end
function D.askForPull(r)
    if D.groupSize()>1 then sendVisit(partyChannel(),"JOIN",r.map,r.enteredAt) end
end
function D.shareSpec()
    send(partyChannel(),"P",UnitGUID("player"),D.ownSpec())
end
function D.requestSpecs()
    send(partyChannel(),"Q")
    D.shareSpec()
end
function D.requestRecord(key,record,route,signature)
    local limit=record and record.total or 0
    local op=signature and "R2" or "R"
    local filter=signature or route
    send(partyChannel(),op,key,limit,filter)
    if IsInGuild() then send("GUILD",op,key,limit,filter) end
end
local function knownRun(id)
    local runs=DungeonChromieDB.partyRuns
    if runs[id] then return runs[id] end
    local prefix,stamp=id:match("^(.*:)(%d+)$")
    if prefix and #stamp<=10 then
        for offset=-2,2 do
            local r=runs[prefix..(tonumber(stamp)+offset)]
            if r then return r end
        end
    end
end
local function memberByGUID(r,guid)
    for _,m in ipairs(r.members) do if m.guid==guid then return m end end
end
local function transmitData(r,ch,target)
    if not ch then return end
    for _,m in ipairs(r.members) do
        local data=D.memberData(m)
        local size=230-#r.id-#m.guid
        if data~="" and size>0 then
            local parts=math.ceil(#data/size)
            for i=1,parts do
                enqueue(ch,target,"X",r.id,m.guid,i,parts,data:sub((i-1)*size+1,i*size))
            end
        end
    end
end
function D.publishData(r)
    local saved=knownRun(r.id)
    if not saved then return end
    if saved~=r then
        for _,m in ipairs(r.members) do
            local target=memberByGUID(saved,m.guid)
            if target then D.mergeMemberData(target,D.memberData(m),saved) end
        end
    end
    transmitData(r,partyChannel())
    if IsInGuild() then transmitData(r,"GUILD") end
    if D.refresh then D.refresh() end
end
local fragments={}
local function receiveData(sender,ch,id,guid,index,count,part)
    if not id or #id>100 or not part or #part==0 then return end
    local run=knownRun(id)
    local member=run and memberByGUID(run,guid)
    index,count=tonumber(index),tonumber(count)
    if not member or not index or not count or count~=math.floor(count) or count>64
        or index~=math.floor(index) or index<1 or index>count then return end
    local k=sender.."\t"..ch
    if index==1 then fragments[k]={id=id,guid=guid,count=count,next=1,data="",expires=GetTime()+120} end
    local f=fragments[k]
    if not f or f.id~=id or f.guid~=guid or f.count~=count or f.next~=index then return end
    f.data=f.data..part
    if #f.data>6000 then fragments[k]=nil return end
    f.next=index+1
    if index==count then
        fragments[k]=nil
        D.mergeMemberData(member,f.data,run)
        if D.refresh then D.refresh() end
    end
end
local function transmit(r,ch,target)
    if not ch then return end
    serial=serial+1
    local token=tostring(serial)
    enqueue(ch,target,"H",token,r.id,r.key,r.total,#r.members,#r.splits,r.deaths)
    for _,m in ipairs(r.members) do
        if not (m.class and enqueue(ch,target,"M",token,m.guid,m.name,m.race,m.spec,m.level,m.class)) then
            enqueue(ch,target,"M",token,m.guid,m.name,m.race,m.spec,m.level)
        end
    end
    for _,s in ipairs(r.splits) do enqueue(ch,target,"S",token,s.id,s.name,s.at,s.duration or "-") end
    enqueue(ch,target,"E",token)
    transmitData(r,ch,target)
end
function D.broadcast(r)
    transmit(r,partyChannel())
    if IsInGuild() then transmit(r,"GUILD") end
end
local function integer(v,min,max)
    local n=tonumber(v)
    if n and n==math.floor(n) and n>=min and n<=max then return n end
end
local function word(s,limit)
    return type(s)=="string" and #s>0 and #s<=limit and not s:find("[%c|]")
end
-- A hello discovers other installations. Compare small pages of run IDs by
-- whisper; the recipient requests only missing runs, then the next page.
local peers,contacted={},{}
local function beginExchange(sender)
    local current=peers[sender]
    if current and current.expires>GetTime() then return false end
    local count=0
    for _,peer in pairs(peers) do if peer.expires>GetTime() then count=count+1 end end
    if count>=8 or #queue>180 then return false end
    local ids={}
    for id in pairs(DungeonChromieDB.partyRuns) do ids[#ids+1]=id end
    table.sort(ids)
    peers[sender]={ids=ids,index=1,wanted={},expires=GetTime()+120}
    return true
end
-- A peer may already have the time but only part of the roster's extra data.
local function fingerprint(id)
    local r=id and DungeonChromieDB.partyRuns[id]
    if not r then return "-" end
    local items={}
    for _,m in ipairs(r.members) do
        local data=D.memberData(m)
        if data~="" then items[#items+1]=m.guid..":"..data end
    end
    if #items==0 then return "-" end
    table.sort(items)
    local hash=0
    local blob=table.concat(items,"|")
    for i=1,#blob do hash=(hash*31+blob:byte(i))%2147483647 end
    return tostring(hash)
end
local function offer(sender)
    local p=peers[sender]
    if not p or not p.ids or #queue>220 then return end
    local first,second=p.ids[p.index],p.ids[p.index+1]
    if not first then p.ids=nil return end
    p.index=p.index+2
    whisper(sender,"OFFER",first,second or "-",p.index<=#p.ids and "MORE" or "END",fingerprint(first),fingerprint(second))
    if p.index>#p.ids then p.ids=nil end
end
local function syncMessage(op,ch,sender,t,a,b,c,d)
    if op=="HELLO" or (op=="ACK" and ch=="WHISPER") then
        if t==UnitGUID("player") or not word(t,64) or not beginExchange(sender) then return true end
        contacted[sender]=GetTime()+600
        if op=="HELLO" then whisper(sender,"ACK",UnitGUID("player")) end
        offer(sender)
        return true
    end
    if ch~="WHISPER" then return false end
    local p=peers[sender]
    if not p or p.expires<GetTime() then return true end
    p.expires=GetTime()+120
    if op=="OFFER" then
        local fingerprints={c,d}
        for i,id in ipairs({t,a}) do
            if word(id,100) and id~="-" and not DungeonChromieDB.partyRuns[id] and not p.wanted[id] then
                p.wanted[id]=true
                whisper(sender,"GET",id)
            elseif word(id,100) and DungeonChromieDB.partyRuns[id] and integer(fingerprints[i],0,2147483646)
                and fingerprints[i]~=fingerprint(id) then
                whisper(sender,"EXTRA",id)
            end
        end
        if b=="MORE" then whisper(sender,"NEXT") end
    elseif op=="NEXT" then offer(sender)
    elseif op=="EXTRA" then
        local r=t and DungeonChromieDB.partyRuns[t]
        if r and #queue<220 then transmitData(r,ch,sender) end
    elseif op=="GET" then
        local r=t and DungeonChromieDB.partyRuns[t]
        if r and #queue<220 then transmit(r,ch,sender) end
    else return false end
    return true
end
local function nearby(unit)
    if comm and comm.InChatMessagingLockdown and comm.InChatMessagingLockdown() then return end
    if not unit or not UnitIsPlayer(unit) or UnitIsUnit(unit,"player") or not UnitIsFriend("player",unit) then return end
    local name,suffix=(UnitNameUnmodified or UnitName)(unit)
    if issecretvalue and (issecretvalue(name) or issecretvalue(suffix)) then return end
    if not name or name==UNKNOWNOBJECT then return end
    if suffix and suffix~="" then
        local sep=Constants and Constants.CharacterNameSeparatorConsts
        name=name..(RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() and
            (sep and sep.CHARACTERNAME_SURNAME_SEPARATOR or " ") or "-")..suffix
    end
    if (contacted[name] or 0)>GetTime() or #queue>40 then return end
    contacted[name]=GetTime()+600
    whisper(name,"HELLO",UnitGUID("player"))
end
local function receive(msg,ch,sender)
    if issecretvalue and (issecretvalue(sender) or issecretvalue(msg)) then return end
    if not sender or #msg>250 or (ch~="WHISPER" and ch~="GUILD" and ch~=partyChannel()) then return end
    local op,t,a,b,c,d,e,extra=strsplit("\t",msg)
    if (op=="GO" or op=="JOIN" or op=="ACTIVE") and ch==partyChannel() then
        for unit in D.groupUnits(false) do
            local name,realm=UnitFullName(unit)
            if not realm or realm=="" then realm=GetNormalizedRealmName and GetNormalizedRealmName() end
            if name and (sender==name or (realm and sender==name.."-"..realm)) then
                local r=DungeonChromieSession
                if op=="GO" then
                    D.receivePartyStart(tonumber(t),tonumber(a),b=="1",UnitGUID(unit),c=="PULL")
                elseif op=="JOIN" then
                    if r and r.pull and r.start and not r.done and not r.outside
                        and not r.lateJoin and r.map==tonumber(t) and tonumber(a) and r.start<=tonumber(a) then
                        local guid=UnitGUID(unit)
                        local first=r.splits[1]
                        local missed=first and r.start+first.at<tonumber(a) and not (r.seenInside and r.seenInside[guid])
                        if missed then
                            for _,m in ipairs(r.members) do
                                if m.guid==guid then m.missedBoss=true end
                            end
                        end
                        sendVisit(ch,"ACTIVE",r.map,r.start,r.fresh and not r.changed and 1 or 0,a,r.deaths,guid,missed and 1 or 0)
                    end
                elseif e==UnitGUID("player") and integer(d,0,604800) and (b=="0" or b=="1") then
                    D.joinPull(tonumber(t),integer(a,1,4294967295),b=="1",UnitGUID(unit),tonumber(c),tonumber(d),extra=="1")
                end
                return
            end
        end
        return
    end
    if op=="X" then
        if ch~="WHISPER" or peers[sender] then receiveData(sender,ch,t,a,b,c,d) end
        return
    end
    if syncMessage(op,ch,sender,t,a,b,c,d) then return end
    if (op=="R" or op=="R2") and ch~="WHISPER" and D.byKey[t] and integer(a,0,604800) then
        if op=="R2" and (not b or not b:match("^[en%d,]+$")) then return end
        local best=D.board(t,t=="brd" and b=="full" and "full" or nil,op=="R2" and b or nil)[1]
        if best and (tonumber(a)==0 or best.total<tonumber(a)) then transmit(best,ch) end
        return
    end
    if op=="Q" and ch==partyChannel() then send(ch,"P",UnitGUID("player"),D.ownSpec()) return end
    if op=="P" and ch==partyChannel() and word(a,70) then
        for unit in D.groupUnits(false) do
            if UnitGUID(unit)==t then D.noteSpec(t,a) return end
        end
        return
    end
    if not integer(t,1,1000000000) then return end
    local key=sender.."\t"..ch
    if op=="H" then
        pending[key]=nil
        if ch=="WHISPER" then
            local wanted=peers[sender].wanted
            if not wanted[a] then return end
            wanted[a]=nil
        end
        if not word(a,100) or not D.byKey[b] or not integer(c,1,604800)
            or not integer(d,2,D.maxMembers(b)) or not integer(e,1,100) or DungeonChromieDB.partyRuns[a] then return end
        pending[key]={token=t,expires=GetTime()+120,n=tonumber(d),s=tonumber(e),
            run={id=a,key=b,deaths=integer(extra,0,604800),total=tonumber(c),members={},splits={}}}
        return
    end
    local p=pending[key]
    if not p or p.token~=t then return end
    local r=p.run
    if op=="M" and #r.members<p.n and word(a,64) and word(b,90) and word(c,50)
        and word(d,70) and integer(e,0,100) then
        for _,m in ipairs(r.members) do if m.guid==a then pending[key]=nil return end end
        r.members[#r.members+1]={guid=a,name=b,race=c,spec=d,level=tonumber(e),
            class=word(extra,16) and extra:match("^%u+$") or nil}
    elseif op=="S" and #r.splits<p.s and word(a,24) and word(b,120)
        and integer(c,1,r.total) and (d=="-" or integer(d,0,tonumber(c))) then
        local last=r.splits[#r.splits]
        if last and last.at>tonumber(c) then pending[key]=nil return end
        r.splits[#r.splits+1]={id=a,name=b,at=tonumber(c),duration=tonumber(d)}
    elseif op=="E" then
        pending[key]=nil
        if #r.members==p.n and #r.splits==p.s and r.splits[p.s].at==r.total then D.save(r) end
    else pending[key]=nil end
end
C_Timer.NewTicker(30,function()
    for k,p in pairs(peers) do if p.expires<GetTime() then peers[k]=nil end end
    for k,untilTime in pairs(contacted) do if untilTime<GetTime() then contacted[k]=nil end end
    for k,p in pairs(fragments) do if p.expires<GetTime() then fragments[k]=nil end end
    for k,p in pairs(pending) do if p.expires<GetTime() then pending[k]=nil end end
end)
local f=CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("CHAT_MSG_ADDON")
for _,event in ipairs({"NAME_PLATE_UNIT_ADDED","PLAYER_TARGET_CHANGED","UPDATE_MOUSEOVER_UNIT","GROUP_ROSTER_UPDATE","PLAYER_GUILD_UPDATE"}) do
    f:RegisterEvent(event)
end
local lastGreeting={}
local function greet(ch)
    if ch and (not lastGreeting[ch] or GetTime()-lastGreeting[ch]>=60) then
        lastGreeting[ch]=GetTime()
        send(ch,"HELLO",UnitGUID("player"))
    end
end
C_Timer.NewTicker(600,function()
    greet(partyChannel())
    if IsInGuild() then greet("GUILD") end
end)
f:SetScript("OnEvent",function(_,event,prefixIn,msg,ch,sender)
    if event=="PLAYER_LOGIN" then
        if comm then comm.RegisterAddonMessagePrefix(prefix) end
        greet(partyChannel())
        if IsInGuild() then greet("GUILD") end
    elseif event=="GROUP_ROSTER_UPDATE" then greet(partyChannel())
    elseif event=="PLAYER_GUILD_UPDATE" then
        if IsInGuild() then greet("GUILD") end
    elseif event=="NAME_PLATE_UNIT_ADDED" then nearby(prefixIn)
    elseif event=="PLAYER_TARGET_CHANGED" then nearby("target")
    elseif event=="UPDATE_MOUSEOVER_UNIT" then nearby("mouseover")
    elseif prefixIn==prefix then receive(msg,ch,sender) end
end)
