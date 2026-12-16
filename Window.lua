local _, D = ...
local L = D.L
local gold={1,.84,.53}
local edge={.48,.35,.19}
local white="Interface\\Buttons\\WHITE8X8"
local media="Interface\\AddOns\\DungeonChromie\\Media\\"
local function label(parent,font,x,y)
    local f=parent:CreateFontString(nil,"OVERLAY",font)
    f:SetPoint("TOPLEFT",x,y)
    f:SetJustifyH("LEFT")
    return f
end
local function rect(parent,layer,x,y,w,h,r,g,b,a)
    local t=parent:CreateTexture(nil,layer)
    t:SetPoint("TOPLEFT",x,y)
    t:SetSize(w,h)
    t:SetColorTexture(r,g,b,a or 1)
    return t
end
local function skin(f,r,g,b)
    f:SetBackdrop({bgFile=white,edgeFile=white,edgeSize=1})
    f:SetBackdropColor(r,g,b,1)
    f:SetBackdropBorderColor(unpack(edge))
end
local function button(parent,text,x,y,w,action)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    b:SetSize(w,25)
    b:SetPoint("TOPLEFT",x,y)
    skin(b,.095,.105,.10)
    b.caption=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    b.caption:SetPoint("CENTER")
    b.caption:SetText(text)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
    b:SetScript("OnClick",action)
    return b
end
local function panel(name,w,h)
    local f=CreateFrame("Frame",name,UIParent,"BackdropTemplate")
    f:SetSize(w,h)
    skin(f,.032,.052,.059)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",f.StartMoving)
    f:SetScript("OnDragStop",f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    f:Hide()
    return f
end
local window=panel("DungeonChromieWindow",804,500)
window:SetPoint("CENTER")
window:SetFrameStrata("DIALOG")
table.insert(UISpecialFrames,"DungeonChromieWindow")
rect(window,"BACKGROUND",2,-2,800,97,.063,.078,.079)
rect(window,"ARTWORK",2,-99,800,2,.56,.39,.18)
local crest=window:CreateTexture(nil,"ARTWORK")
crest:SetSize(52,52)
crest:SetPoint("TOPLEFT",19,-19)
crest:SetTexture(media.."Icon")
label(window,"GameFontNormalLarge",82,-19):SetText("DungeonChromie")
local close=CreateFrame("Button",nil,window,"UIPanelCloseButton")
close:SetPoint("TOPRIGHT",-3,-3)

-- Use the unit's portrait camera so the framing follows race and body size.
local portraitFrame=CreateFrame("Frame",nil,window,"BackdropTemplate")
portraitFrame:SetPoint("TOPLEFT",455,-12)
portraitFrame:SetSize(74,76)
skin(portraitFrame,.10,.14,.15)
local portrait=CreateFrame("PlayerModel",nil,portraitFrame)
portrait:SetPoint("TOPLEFT",2,-2)
portrait:SetPoint("BOTTOMRIGHT",-2,2)
portrait:EnableMouse(false)
local playerName=label(window,"GameFontNormalLarge",541,-16)
local guild=label(window,"GameFontHighlightSmall",542,-42)
local build=label(window,"GameFontHighlight",542,-63)
for _,f in ipairs({playerName,guild,build}) do
    f:SetWidth(224)
    f:SetWordWrap(false)
end
guild:SetTextColor(.65,.82,.78)
local function refreshProfile()
    local name,suffix=(UnitNameUnmodified or UnitName)("player")
    if suffix and suffix~="" then
        local sep=Constants and Constants.CharacterNameSeparatorConsts
        name=(name or "")..(RegionalUniqueNamesEnabled and RegionalUniqueNamesEnabled() and
            (sep and sep.CHARACTERNAME_SURNAME_SEPARATOR or " ") or "-")..suffix
    end
    playerName:SetText(name or "")
    local guildName=GetGuildInfo("player")
    guild:SetText(guildName and ("<"..guildName..">") or L.noGuild)
    local class,token=UnitClass("player")
    local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
    build:SetText((class or "").."  ·  "..D.displaySpec(D.ownSpec()))
    build:SetTextColor(color and color.r or 1,color and color.g or .88,color and color.b or .67)
end
function D.refreshBuild()
    if window:IsShown() then refreshProfile() end
end
local function refreshModel()
    portrait:SetUnit("player")
    portrait:SetPortraitZoom(1)
    portrait:SetFacing(.13)
end
window:RegisterEvent("PLAYER_GUILD_UPDATE")
window:RegisterEvent("UNIT_MODEL_CHANGED")
window:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
window:SetScript("OnEvent",function(self,event,unit)
    if not self:IsShown() then return end
    if event=="PLAYER_EQUIPMENT_CHANGED" or (event=="UNIT_MODEL_CHANGED" and unit=="player") then
        refreshModel()
    else
        refreshProfile()
    end
end)

local gallery=window:CreateTexture(nil,"BACKGROUND",nil,1)
gallery:SetPoint("TOPLEFT",270,-102)
gallery:SetSize(532,396)
gallery:SetTexture(media.."Vault")
rect(window,"ARTWORK",268,-101,2,397,.36,.28,.16)
rect(window,"ARTWORK",270,-102,532,46,.025,.048,.053,.91)
rect(window,"ARTWORK",270,-147,532,1,.48,.35,.19)
local emptyPlate=rect(window,"ARTWORK",270,-426,532,72,.025,.042,.044,.88)
local emptyLabel=label(window,"GameFontHighlight",288,-449)
emptyLabel:SetWidth(490)
emptyLabel:SetText(L.empty)
local function arrow(parent,x,y,direction,click)
    local b=CreateFrame("Button",nil,parent)
    b:SetPoint("TOPLEFT",x,y)
    b:SetSize(22,22)
    local base="Interface\\Buttons\\UI-ScrollBar-Scroll"..direction.."Button-"
    b:SetNormalTexture(base.."Up")
    b:SetPushedTexture(base.."Down")
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight","ADD")
    b:SetScript("OnClick",click)
    return b
end
local function setBossPortrait(texture,id)
    local display=D.bossPortraits[id]
    if display and SetPortraitTextureFromCreatureDisplayID then
        SetPortraitTextureFromCreatureDisplayID(texture,display)
    else
        texture:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
    end
end
-- A separate scale per column lets healers and damage dealers both stand out.
local function setMeter(cell,amount,peak,color)
    local filled=amount and amount>0 and peak>0
    cell.fill:SetShown(filled or false)
    if filled then
        cell.fill:SetWidth(math.max(1,124*amount/peak))
        cell.fill:SetVertexColor(color.r,color.g,color.b,.78)
    end
    cell.amount:SetText(amount and (BreakUpLargeNumbers and BreakUpLargeNumbers(amount) or amount) or "—")
end

local function meterCell(parent,x)
    local cell=CreateFrame("Frame",nil,parent)
    cell:SetPoint("TOPLEFT",x,-4)
    cell:SetSize(124,21)
    rect(cell,"BACKGROUND",0,0,124,21,.11,.13,.14)
    cell.fill=cell:CreateTexture(nil,"ARTWORK")
    cell.fill:SetPoint("TOPLEFT")
    cell.fill:SetHeight(21)
    cell.fill:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    cell.amount=cell:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    cell.amount:SetPoint("RIGHT",-5,0)
    cell.amount:SetShadowColor(0,0,0,1)
    cell.amount:SetShadowOffset(1,-1)
    return cell
end

local function list(parent,x,y,w,count,height)
    local f=CreateFrame("Frame",nil,parent)
    f:SetPoint("TOPLEFT",x,y)
    f:SetSize(w,count*height)
    local data,offset,rows={},0,{}
    local up,down
    local function paint()
        up:SetShown(offset>0)
        down:SetShown(offset+count<#data)
        for i,b in ipairs(rows) do
            local item=data[offset+i]
            b.item=item
            b:SetShown(item~=nil)
            if item then
                local inset=item.boss and 29 or 0
                b.portrait:SetShown(item.boss~=nil)
                if item.boss then
                    setBossPortrait(b.portrait,item.boss)
                end
                b.caption:ClearAllPoints()
                b.caption:SetPoint("TOPLEFT",10+inset,-6)
                b.caption:SetWidth((item.middle and w-212 or item.value and w-110 or w-20)-inset)
                b.caption:SetText(item.text)
                local meter=item.meter
                b.damage:SetShown(meter~=nil)
                b.healing:SetShown(meter~=nil)
                if meter then
                    b.caption:SetWidth(w-278)
                    local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[meter.class] or {r=.48,g=.65,b=.72}
                    setMeter(b.damage,meter.stats[1],meter.peaks[1],color)
                    setMeter(b.healing,meter.stats[2],meter.peaks[2],color)
                end
                b.middle:ClearAllPoints()
                b.middle:SetPoint("TOPLEFT",item.meterHeader and w-234 or w-202,-8)
                b.middle:SetText(item.middle or "")
                b.value:SetText(item.value or "")
                b.caption:SetTextColor(unpack(item.active and gold or {.86,.86,.80}))
                b.fill:SetColorTexture(item.active and .20 or .064,item.active and .17 or .092,
                    item.active and .10 or .099,item.active and 1 or .94)
                b.mark:SetShown(item.active and true or false)
            end
        end
    end
    local function scroll(step)
        offset=math.max(0,math.min(math.max(0,#data-count),offset+step))
        paint()
    end
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,d) scroll(-d*3) end)
    for i=1,count do
        local b=CreateFrame("Button",nil,f)
        b:SetSize(w,height)
        rect(b,"BORDER",0,-height+1,w,1,.46,.34,.18,.72)
        b:SetPoint("TOPLEFT",0,-(i-1)*height)
        b.fill=rect(b,"BACKGROUND",0,-1,w,height-2,.064,.092,.099)
        b.damage=meterCell(b,w-263)
        b.healing=meterCell(b,w-132)
        b.mark=rect(b,"ARTWORK",0,-2,3,height-4,.93,.68,.32)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
        b.portrait=b:CreateTexture(nil,"ARTWORK")
        b.portrait:SetSize(25,25)
        b.portrait:SetPoint("LEFT",9,0)
        b.caption=label(b,"GameFontHighlight",10,-6)
        b.caption:SetWidth(w-20)
        b.caption:SetWordWrap(false)
        b.middle=label(b,"GameFontHighlightSmall",w-202,-8)
        b.value=label(b,"GameFontNormal",w-102,-7)
        for _,field in ipairs({b.middle,b.value}) do
            field:SetWidth(90)
            field:SetWordWrap(false)
            field:SetJustifyH("RIGHT")
        end
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnClick",function(self,mouse)
            local item=self.item
            if not item then return end
            if mouse=="RightButton" then
                if item.talents then
                    if MenuUtil and MenuUtil.CreateContextMenu then
                        MenuUtil.CreateContextMenu(self,function(_,menu)
                            menu:CreateButton(L.viewTalents,item.talents)
                        end)
                    else item.talents() end
                end
            elseif item.click then item.click() end
        end)
        b:SetScript("OnEnter",function(self)
            if self.item and (self.item.tooltip or self.caption:IsTruncated()) then
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                GameTooltip:SetText(self.item.tooltip or self.item.text)
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        rows[i]=b
    end
    up=arrow(parent,x+w-46,y+32,"Up",function() scroll(-count) end)
    down=arrow(parent,x+w-22,y+32,"Down",function() scroll(count) end)
    return function(items,reset)
        data=items
        if reset then offset=0 end
        scroll(0)
    end
end

local sideTitle=label(window,"GameFontNormal",19,-119)
local scoreHelp=label(window,"GameFontHighlight",19,-152)
scoreHelp:SetWidth(228)
scoreHelp:SetText(L.scoreHelp)
local title=label(window,"GameFontNormalLarge",286,-116)
title:SetWidth(444)
title:SetWordWrap(false)
-- Each tile is 512 x 128 in the shared 2048 x 1024 atlas. Related wings
-- intentionally share their location art and keep separate names and records.
local tiles={
    rfc=1,than=2,lorda=3,wc=4,dm=5,sfk=6,bfd=7,stock=8,dig=9,gnom=10,dala=11,rfk=12,
    smgy=13,smlib=13,smarm=13,smcat=13,drown=14,rfd=12,ulda=15,krol=12,zf=16,mara=17,
    st=14,alcaz=8,brd=18,maw=12,dme=19,dmw=19,dmn=19,lbrs=18,ubrs=18,strlive=3,
    strdead=3,scholo=20,terr=15,
}
local function locationArt(texture,key,verticalInset)
    local n=tiles[key]-1
    local x,y=(n%4)/4,math.floor(n/4)/8
    texture:SetTexture(media.."Dungeons")
    local inset=verticalInset or .001
    texture:SetTexCoord(x+.001,x+.249,y+inset,y+.125-inset)
end
local banner=window:CreateTexture(nil,"ARTWORK",nil,2)
banner:SetPoint("TOPLEFT",270,-102)
banner:SetSize(532,45)
banner:SetVertexColor(.36,.33,.29)
local selectedArt=window:CreateTexture(nil,"ARTWORK")
selectedArt:SetPoint("TOPLEFT",13,-150)
selectedArt:SetSize(242,79)
local index=CreateFrame("Frame",nil,window,"BackdropTemplate")
index:SetPoint("TOPLEFT",2,-101)
index:SetSize(800,397)
skin(index,.032,.052,.059)
index:SetFrameLevel(window:GetFrameLevel()+8)
index:EnableMouse(true)
index:EnableMouseWheel(true)
label(index,"GameFontNormalLarge",15,-12):SetText(L.dungeons)
local pageLabel=label(index,"GameFontHighlightSmall",640,-16)
local cards,first={},1
local function deaths(run)
    if run.deaths==nil then return "" end
    return "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:15:15|t "..run.deaths.."   "
end
local function paintCards()
    local best={}
    for _,run in pairs(DungeonChromieDB.partyRuns) do
        if D.levelRanked(run) and (not best[run.key] or run.total<best[run.key]) then best[run.key]=run.total end
    end
    local ordered={}
    for i,d in ipairs(D.catalog) do ordered[i]=d end
    table.sort(ordered,function(a,b)
        local x,y=best[a.key] or math.huge,best[b.key] or math.huge
        if x~=y then return x<y end
        if a.minLevel~=b.minLevel then return a.minLevel<b.minLevel end
        if a.maxLevel~=b.maxLevel then return a.maxLevel<b.maxLevel end
        return a.key<b.key
    end)
    for i,card in ipairs(cards) do
        local dungeon=ordered[first+i-1]
        card:SetShown(dungeon~=nil)
        if dungeon then
            card.key=dungeon.key
            locationArt(card.art,card.key)
            card.caption:SetText(dungeon.name)
            local record=best[card.key]
            local range=("%d–%d"):format(dungeon.minLevel,dungeon.maxLevel)
            card.time:SetText(range..(record and ("   ·   "..L.record.."  "..D.clock(record)) or ""))
        end
    end
    pageLabel:SetText(("%d / %d"):format(math.ceil(first/6),math.ceil(#D.catalog/6)))
end
local function turnPage(direction)
    first=math.max(1,math.min(1+6*math.floor((#D.catalog-1)/6),first+direction*6))
    paintCards()
end
arrow(index,732,-7,"Up",function() turnPage(-1) end)
arrow(index,760,-7,"Down",function() turnPage(1) end)
local function pageWheel(_,delta) turnPage(delta>0 and -1 or 1) end
index:SetScript("OnMouseWheel",pageWheel)
local mode,detail="catalog",nil
local talentMember,bossDetail
local brdRoute,signature
local function selectMode(m)
    mode,detail,signature=m,nil,nil
    talentMember,bossDetail=nil,nil
    D.refresh(true)
end
for i=1,6 do
    local card=CreateFrame("Button",nil,index,"BackdropTemplate")
    card:SetPoint("TOPLEFT",13+((i-1)%2)*390,-42-math.floor((i-1)/2)*114)
    card:SetSize(382,106)
    skin(card,.08,.08,.07)
    card.art=card:CreateTexture(nil,"ARTWORK")
    card.art:SetPoint("TOPLEFT",2,-2)
    card.art:SetPoint("BOTTOMRIGHT",-2,2)
    rect(card,"OVERLAY",2,-70,378,34,.016,.027,.029,.87)
    card.caption=label(card,"GameFontNormal",12,-79)
    card.caption:SetWidth(356)
    card.caption:SetWordWrap(false)
    rect(card,"OVERLAY",2,-2,378,23,.016,.027,.029,.93)
    card.time=label(card,"GameFontNormal",12,-7)
    card.time:SetShadowOffset(1,-1)
    card.time:SetShadowColor(0,0,0,1)
    card:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
    card:SetScript("OnClick",function(self)
        D.selected=self.key
        brdRoute=nil
        selectMode("group")
    end)
    card:EnableMouseWheel(true)
    card:SetScript("OnMouseWheel",pageWheel)
    cards[i]=card
end
local scoringTarget=label(window,"GameFontHighlightSmall",19,-288)
scoringTarget:SetWidth(232)
local right=list(window,280,-154,512,10,30)
local backToCatalog=button(window,L.dungeons,13,-245,242,function() selectMode("catalog") end)
local emperor=button(window,L.emperorRoute,13,-315,242,function()
    brdRoute=nil
    selectMode("group")
end)
local full=button(window,L.fullBRD,13,-346,242,function()
    brdRoute="full"
    selectMode("group")
end)
local race=button(window,L.raceRoute,13,-381,242,function() D.raceRoute(D.selected,brdRoute,signature) end)
local compare=button(window,L.sameBosses,13,-414,242,function()
    if signature then
        signature=nil
    elseif detail then
        signature=D.routeSignature(detail)
    end
    detail,talentMember,bossDetail=nil,nil,nil
    D.refresh(true)
end)
local groups=button(window,L.groups,82,-53,113,function() first=1 selectMode("catalog") end)
local individual=button(window,L.individual,199,-53,113,function() selectMode("points") end)
local settings=button(window,L.settings,316,-53,125,function() selectMode("settings") end)
local options=CreateFrame("Frame",nil,window,"BackdropTemplate")
options:SetAllPoints(index)
options:SetFrameLevel(index:GetFrameLevel())
options:EnableMouse(true)
skin(options,.032,.052,.059)
label(options,"GameFontNormalLarge",18,-18):SetText(L.partyNotices)
local checks={}
for i,kind in ipairs({"start","boss","finish"}) do
    local check=CreateFrame("CheckButton",nil,options,"UICheckButtonTemplate")
    check:SetSize(28,28)
    check:SetPoint("TOPLEFT",18,-54-(i-1)*36)
    check:SetHitRectInsets(0,-260,0,0)
    local caption=check:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    caption:SetPoint("LEFT",check,"RIGHT",6,0)
    caption:SetText(L["notice_"..kind])
    check:SetScript("OnClick",function(self)
        DungeonChromieDB.partyNotices=DungeonChromieDB.partyNotices or {}
        DungeonChromieDB.partyNotices[kind]=self:GetChecked() and true or false
    end)
    checks[kind]=check
end
local share=button(window,L.share,627,-463,157,function()
    if detail and (IsInGroup() or IsInGuild()) then
        D.broadcast(detail)
        D.say(L.sent)
    else D.say(L.shareHelp) end
end)
local wing=button(window,L.wing,282,-463,185,function()
    D.chooseWing(D.selected)
end)
wing:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_TOP")
    GameTooltip:SetText(L.objective:format(D.finishBosses[D.selected]))
    GameTooltip:Show()
end)
wing:SetScript("OnLeave",function() GameTooltip:Hide() end)
local hint=label(window,"GameFontDisableSmall",20,-470)
hint:SetText(L.hint)
hint:SetWidth(232)
-- Blizzard class-sheet cells, in the same order as the portrait atlas.
local cells={WARRIOR=0,MAGE=1,ROGUE=2,DRUID=3,HUNTER=4,SHAMAN=5,PRIEST=6,WARLOCK=7,
    PALADIN=8,DEATHKNIGHT=9,MONK=10,DEMONHUNTER=11}
local function playerLabel(member)
    local class=member.class
    if not class and GetPlayerInfoByGUID and member.guid and member.guid:match("^Player%-") then
        local ok,_,token=pcall(GetPlayerInfoByGUID,member.guid)
        if ok then class=token end
    end
    local cell=cells[class]
    if not cell then return member.name end
    local x,y=(cell%4)*64,math.floor(cell/4)*64
    local icon=("|TInterface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES:14:14:0:0:256:256:%d:%d:%d:%d|t"):format(x+2,x+62,y+2,y+62)
    local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    local name=member.name
    if color then name=("|cff%02x%02x%02x%s|r"):format(color.r*255,color.g*255,color.b*255,name) end
    return icon.." "..name
end
local function row(text,active,click,value,middle,boss)
    return {text=text,active=active,click=click,value=value,middle=middle,boss=boss}
end
-- Read-only historical view. Keep the three branches on one grid even when
-- the inspected character is offline or belongs to a different class.
local trees=CreateFrame("Frame",nil,window,"BackdropTemplate")
trees:SetPoint("TOPLEFT",2,-101)
trees:SetSize(800,397)
trees:SetFrameLevel(window:GetFrameLevel()+15)
trees:EnableMouse(true)
skin(trees,.036,.047,.049)
trees:Hide()
local treeTitle=label(trees,"GameFontNormalLarge",18,-12)
button(trees,"‹  "..(BACK or L.groups),665,-7,122,function()
    talentMember=nil
    D.refresh(true)
end)
local branches={}
for i=1,3 do
    local branch=CreateFrame("Frame",nil,trees,"BackdropTemplate")
    branch:SetSize(255,347)
    branch:SetPoint("TOPLEFT",11+(i-1)*262,-40)
    skin(branch,.075,.082,.080)
    branch.heading=label(branch,"GameFontNormal",10,-9)
    branch.heading:SetWidth(198)
    branch.points=label(branch,"GameFontHighlight",207,-9)
    rect(branch,"ARTWORK",7,-32,241,1,.46,.32,.16)
    branch.buttons={}
    branch.lines={}
    branches[i]=branch
end
local function showTrees(member,groups)
    local height,cols=1,1
    local names={}
    if C_Traits and C_Traits.GetGroupDisplayInfoByTreeID then
        local ok,info=pcall(C_Traits.GetGroupDisplayInfoByTreeID,groups[1].tree)
        for _,g in ipairs(ok and info or {}) do names[g.groupID]=g.displayName end
    end
    for _,g in ipairs(groups) do height=math.max(height,g.rows) cols=math.max(cols,g.cols) end
    local stepX=math.min(56,240/cols)
    local stepY=math.min(48,301/height)
    local size=math.floor(math.min(37,stepX-4,stepY-5))
    treeTitle:SetText(playerLabel(member).."   ·   "..(TALENTS or L.viewTalents))
    for i,g in ipairs(groups) do
        local branch=branches[i]
        branch.heading:SetText(names[g.id] or g.name)
        branch.points:SetText(g.points)
        for j,n in ipairs(g.nodes) do
            local b=branch.buttons[j]
            if not b then
                b=CreateFrame("Button",nil,branch,"BackdropTemplate")
                skin(b,.05,.05,.05)
                b.icon=b:CreateTexture(nil,"ARTWORK")
                b.icon:SetPoint("TOPLEFT",2,-2)
                b.icon:SetPoint("BOTTOMRIGHT",-2,2)
                b.rank=b:CreateFontString(nil,"OVERLAY","NumberFontNormalSmall")
                b.rank:SetPoint("BOTTOMRIGHT",1,-2)
                b:SetScript("OnEnter",function(self)
                    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                    GameTooltip:SetSpellByID(self.node.spell)
                    GameTooltip:AddLine(self.node.rank.."/"..self.node.max,1,.82,.4)
                    GameTooltip:Show()
                end)
                b:SetScript("OnLeave",function() GameTooltip:Hide() end)
                branch.buttons[j]=b
            end
            b.node=n
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",(255-g.cols*stepX)/2+(n.x-.5)*stepX-size/2,-40-(n.y-1)*stepY)
            b:SetSize(size,size)
            local spell=C_Spell and C_Spell.GetSpellInfo(n.spell)
            b.icon:SetTexture(spell and spell.iconID or 134400)
            b.icon:SetDesaturated(n.rank==0)
            b.rank:SetText(n.rank.."/"..n.max)
            if n.rank>0 then b:SetBackdropBorderColor(unpack(gold))
            else b:SetBackdropBorderColor(.26,.26,.26) end
            b:Show()
        end
        for j=#g.nodes+1,#branch.buttons do branch.buttons[j]:Hide() end
        local count=0
        for j,n in ipairs(g.nodes) do
            for _,target in ipairs(n.links) do
                count=count+1
                local line=branch.lines[count]
                if not line then
                    line=branch:CreateLine(nil,"ARTWORK")
                    line:SetThickness(2)
                    branch.lines[count]=line
                end
                line:SetStartPoint("CENTER",branch.buttons[j])
                line:SetEndPoint("CENTER",branch.buttons[target])
                if g.nodes[target].rank>0 then line:SetColorTexture(.74,.57,.29)
                else line:SetColorTexture(.27,.26,.23) end
                line:Show()
            end
        end
        for j=count+1,#branch.lines do branch.lines[j]:Hide() end
    end
    trees:Show()
end
function D.refresh(reset)
    if not window:IsShown() or not DungeonChromieDB then return end
    trees:Hide()
    local isGroup=mode=="catalog" or mode=="group"
    groups:SetBackdropColor(isGroup and .24 or .095,isGroup and .18 or .105,.10)
    individual:SetBackdropColor(mode=="points" and .24 or .095,mode=="points" and .18 or .105,.10)
    index:SetShown(mode=="catalog")
    local editing=mode=="settings"
    settings:SetBackdropColor(editing and .24 or .095,editing and .18 or .105,.10)
    options:SetShown(editing)
    if editing then
        for kind,check in pairs(checks) do check:SetChecked(D.partyNoticeEnabled(kind)) end
        return
    end
    compare:Hide()
    if mode=="catalog" then paintCards() return end
    D.selected=D.selected or D.catalog[1].key
    selectedArt:SetShown(isGroup)
    backToCatalog:SetShown(isGroup)
    sideTitle:SetText(isGroup and L.dungeons or L.scoring)
    scoreHelp:SetShown(not isGroup)
    scoringTarget:SetShown(isGroup)
    local brd=isGroup and D.selected=="brd"
    local route=brd and brdRoute or nil
    emperor:SetShown(brd)
    full:SetShown(brd)
    local live=DungeonChromieSession
    race:SetShown(isGroup and live and live.key==D.selected and not live.done and not live.outside and
        (live.route~=route or live.signature~=signature) or false)
    if isGroup then
        local selectedSignature=detail and D.routeSignature(detail) or signature
        local scoringRoute=(detail and D.isFullBRD(detail)) and "full" or route
        if selectedSignature and D.selected=="brd" and not detail then
            local first=D.board(D.selected,route,selectedSignature)[1]
            if first and D.isFullBRD(first) then scoringRoute="full" end
        end
        local caption=selectedSignature and L.scoreTarget or L.initialTarget
        scoringTarget:SetText(caption.."  "..D.clock(D.scoreTarget(D.selected,scoringRoute,selectedSignature)))
    end
    banner:SetShown(isGroup)
    if isGroup then
        locationArt(selectedArt,D.selected)
        locationArt(banner,D.selected,.036)
    end
    local s=DungeonChromieSession
    wing:SetShown(isGroup and s and not s.outside and not s.done and s.key~=D.selected and
        (s.unknown or D.byKey[D.selected].map==s.map) or false)
    local rows={}
    share:SetShown(detail~=nil)
    compare:SetShown(signature~=nil or (detail and D.routeSignature(detail)~=nil) or false)
    compare.caption:SetText(signature and L.allRoutes or L.sameBosses)
    if mode=="points" then
        title:SetText(L.ranking)
        for i,p in ipairs(D.scores()) do
            rows[#rows+1]=row(i..".   "..playerLabel(p),i==1,nil,L.scoreValue:format(p.points))
        end
    elseif detail then
        title:SetText(D.byKey[detail.key].name.."   "..D.clock(detail.total).."   "..deaths(detail))
        local function back()
            talentMember,bossDetail=nil,nil
            D.refresh(true)
        end
        local function rosterRows(split)
            local entries,peaks={}, {0,0}
            local showStats=split~=nil
            for _,m in ipairs(detail.members) do
                local stats=m.stats
                if split then stats=m.bossStats and m.bossStats[split.id] end
                if stats then
                    showStats=true
                    for i=1,2 do peaks[i]=math.max(peaks[i],stats[i] or 0) end
                end
                entries[#entries+1]={member=m,stats=stats or {},order=#entries+1}
            end
            if showStats then
                local header=row(split and "‹  "..(BACK or L.groups) or D.byKey[detail.key].name,
                    true,split and back or nil,HEALING or L.healing,DAMAGE or L.damage)
                header.meterHeader=true
                rows[#rows+1]=header
                table.sort(entries,function(a,b)
                    local left,right=a.stats[1] or -1,b.stats[1] or -1
                    if left==right then return a.order<b.order end
                    return left>right
                end)
            end
            for i,entry in ipairs(entries) do
                local m=entry.member
                local name=playerLabel(m)
                local info=L.member:format(name,m.race,D.displaySpec(m.spec),tonumber(m.level) or 0)
                local item=row(info)
                if showStats then
                    item.text=i..".   "..name
                    item.tooltip=info
                    item.meter={class=m.class,stats=entry.stats,peaks=peaks}
                end
                item.talents=function()
                    talentMember=m
                    D.refresh(true)
                end
                rows[#rows+1]=item
            end
        end
        if talentMember then
            local groups=D.decodeTrees(talentMember.talents)
            if groups then
                showTrees(talentMember,groups)
                return
            end
            title:SetText(playerLabel(talentMember).."   ·   "..(TALENTS or L.viewTalents))
            rows[1]=row("‹  "..(BACK or L.groups),true,function() talentMember=nil D.refresh(true) end)
            for spell,rank in (talentMember.talents or ""):gmatch("(%d+):(%d+)") do
                local info=C_Spell and C_Spell.GetSpellInfo(tonumber(spell))
                local text=info and info.name or "#"..spell
                if info and info.iconID then text="|T"..info.iconID..":18|t  "..text end
                rows[#rows+1]=row(text,false,nil,rank)
            end
            if #rows==1 then rows[2]=row(L.noTalents) end
        elseif bossDetail then
            title:SetText(bossDetail.name)
            rosterRows(bossDetail)
        else
            rosterRows()
            local boss,fight,elapsed=L.columns:match("^(.-)%s*/%s*(.-)%s*/%s*(.-)$")
            rows[#rows+1]=row(boss,true,nil,elapsed,fight)
            for _,b in ipairs(detail.splits) do
                local split=b
                rows[#rows+1]=row(b.name,false,function() bossDetail=split D.refresh(true) end,
                    D.clock(b.at),b.duration and D.clock(b.duration) or "—",b.id or "")
            end
        end
    else
        title:SetText(signature and L.sameBosses or brd and (route=="full" and L.fullBRD or L.emperorRoute) or D.byKey[D.selected].name)
        local function addRun(r,prefix,first)
            local names={}
            for _,m in ipairs(r.members) do names[#names+1]=playerLabel(m) end
            rows[#rows+1]=row(prefix..deaths(r)..table.concat(names,"   "),first,function()
                detail=r
                D.refresh(true)
            end,D.clock(r.total))
        end
        for i,r in ipairs(D.board(D.selected,route,signature)) do addRun(r,i..".   ",i==1) end
        for _,r in ipairs(D.boardFrom(DungeonChromieDB.partyRuns,D.selected,route,signature,true)) do
            addRun(r,L.levelHistory.." · ",false)
        end
    end
    local empty=#rows==0
    emptyPlate:SetShown(empty)
    emptyLabel:SetShown(empty)
    emptyLabel:ClearAllPoints()
    emptyLabel:SetPoint("TOPLEFT",288,wing:IsShown() and -436 or -449)
    gallery:SetVertexColor(empty and 1 or .40,empty and 1 or .43,empty and 1 or .44)

    right(rows,reset)
end
window:SetScript("OnShow",function()
    if mode=="catalog" then first=1 end
    refreshProfile()
    refreshModel()
    D.refresh(true)
end)
local function toggle()
    local r=DungeonChromieSession
    if r and not r.start then r.hidePrompt=nil end
    window:SetShown(not window:IsShown())
end

local icon=CreateFrame("Button","DungeonChromieMinimapButton",Minimap)
icon:SetSize(24,24)
icon:SetFrameStrata("MEDIUM")
icon:SetFrameLevel(Minimap:GetFrameLevel()+8)
icon:SetPoint("CENTER",Minimap,"CENTER",Minimap:GetWidth()*.36,Minimap:GetHeight()*.36)
icon:SetNormalTexture("Interface\\AddOns\\DungeonChromie\\Media\\Icon")
icon:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
icon:SetScript("OnClick",toggle)
icon:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_LEFT")
    GameTooltip:SetText("DungeonChromie")
    GameTooltip:AddLine(L.tooltip,1,1,1)
    GameTooltip:Show()
end)
icon:SetScript("OnLeave",function() GameTooltip:Hide() end)
SLASH_DUNGEONCHROMIE1="/dchromie"
SlashCmdList.DUNGEONCHROMIE=function(msg)
    local spec=msg:match("^spec%s+(.+)$")
    if not spec then toggle() return end
    if #spec>64 or spec:find("[%c|]") then D.say(L.specLimit) return end
    local guid=UnitGUID("player")
    DungeonChromieDB.specs=DungeonChromieDB.specs or {}
    if spec=="auto" then spec=nil end
    DungeonChromieDB.specs[guid]=spec
    D.noteSpec(guid,D.ownSpec())
    D.requestSpecs()
    if window:IsShown() then refreshProfile() end
    D.say(L.specLabel.." · "..D.displaySpec(D.ownSpec()))
end

local hud=panel("DungeonChromieTimer",285,95)
hud:SetPoint("TOP",UIParent,"TOP",0,-95)
local zone=label(hud,"GameFontNormal",12,-9)
local timer=label(hud,"GameFontHighlightLarge",12,-29)
local target=label(hud,"GameFontHighlightSmall",12,-54)
local bossFace=hud:CreateTexture(nil,"ARTWORK")
bossFace:SetSize(26,26)
bossFace:SetPoint("TOPLEFT",11,-70)
local bossName=label(hud,"GameFontHighlight",43,-73)
bossName:SetWidth(163)
bossName:SetWordWrap(true)
local delta=label(hud,"GameFontHighlightSmall",208,-78)
delta:SetWidth(64)
delta:SetJustifyH("RIGHT")
local waitingRecord=label(hud,"GameFontNormal",12,-31)
local waitingHint=label(hud,"GameFontHighlightSmall",12,-53)
waitingHint:SetWidth(261)
waitingHint:SetWordWrap(true)
waitingHint:SetText(L.firstCombat)
local dismiss=CreateFrame("Button",nil,hud,"UIPanelCloseButton")
dismiss:SetPoint("TOPRIGHT",-2,-2)
dismiss:SetScript("OnClick",function()
    local r=DungeonChromieSession
    if r and not r.start then r.hidePrompt=true; hud:Hide() end
end)
local status=label(hud,"GameFontHighlightSmall",12,-58)
status:SetWidth(261)
status:SetWordWrap(true)
local correction=button(hud,"",12,-115,260,D.confirmWing)
local shownSplit
C_Timer.NewTicker(.25,function()
    local r=DungeonChromieSession
    hud:SetShown(r~=nil and not r.outside and (r.start~=nil or (not r.done and not r.hidePrompt)))
    if not r or r.outside then return end
    zone:SetText(r.key=="brd" and (r.route=="full" and L.fullBRD or L.emperorRoute) or (r.key and D.byKey[r.key].name or r.zone))
    local pending=r.start==nil
    local notice=D.levelNotice(r)
    if pending then
        notice=notice or L[D.startBlock(r)]
    else
        notice=notice or L[r.practiceReason] or (r.changed and L.groupChanged)
    end
    waitingRecord:SetShown(pending and r.key~=nil)
    waitingHint:SetShown(pending)
    dismiss:SetShown(pending)
    timer:SetShown(not pending)
    target:SetShown(not pending)
    bossName:SetShown(not pending)
    delta:SetShown(not pending)
    status:SetShown(pending or notice~=nil)
    correction:SetShown(r.wingFinish~=nil and not r.done and not pending)
    if r.wingFinish then
        correction.caption:SetText(L.correctWing:format(D.byKey[r.wingFinish.key].name))
    end
    if pending then
        local hintOffset=r.key and 53 or 31
        if r.key then
            waitingRecord:SetText(r.target and (L.record.." "..D.clock(r.target.total)) or L.noRecord)
        end
        waitingHint:ClearAllPoints()
        waitingHint:SetPoint("TOPLEFT",12,-hintOffset)
        local statusOffset=hintOffset+(waitingHint:GetStringHeight() or 14)+6
        status:ClearAllPoints()
        status:SetPoint("TOPLEFT",12,-statusOffset)
        status:SetText(notice or (r.key and L.objective:format(D.finishBosses[r.key])) or
            (r.unknown and L.pickWing or L.autoWing))
        bossFace:Hide()
        hud:SetHeight(statusOffset+(status:GetStringHeight() or 14)+10)
        return
    end
    local last=r.splits[#r.splits]
    local elapsed=r.done and last and last.at or math.max(0,GetServerTime()-r.start)
    timer:SetText(D.clock(elapsed).."   "..deaths(r)..(r.done and "   "..L.finish or ""))
    if r.differentRoute then
        target:SetText(L.differentRoute)
    elseif r.target then
        local diff=r.target.total-elapsed
        target:SetText(L.record.." "..D.clock(r.target.total).."    ·    "..(diff>=0 and L.left.." " or L.over.." ")..D.clock(diff))
    else target:SetText(r.key and L.noRecord or (r.unknown and L.pickWing or L.autoWing)) end
    if last~=shownSplit then
        shownSplit=last
        if last then setBossPortrait(bossFace,last.id) end
        bossName:SetText(last and last.name or "")
    end
    bossFace:SetShown(last~=nil)
    local height=last and 111 or 77
    if notice then
        status:ClearAllPoints()
        status:SetPoint("TOPLEFT",12,-height)
        status:SetText(notice)
        height=height+8+(status:GetStringHeight() or 14)
    end
    if r.wingFinish and not r.done then
        correction:ClearAllPoints()
        correction:SetPoint("TOPLEFT",12,-height)
        height=height+30
    end
    hud:SetHeight(height)
    delta:SetText(not r.differentRoute and last and r.delta and ((r.delta<=0 and "−" or "+")..D.clock(r.delta)) or "")
end)
