local P={}
local noop=function() end
local widget={}
widget.__index=function(t,k) return widget[k] or noop end
function CreateFrame(_,name) return setmetatable({name=name or "",scripts={}},widget) end
function widget:CreateTexture()
    local t=CreateFrame()
    if self.template=="SecureHandlerClickTemplate" or self.name=="ForeverPvPMinimapButton" then
        self.textures=rawget(self,"textures") or {}
        table.insert(self.textures,t)
    end
    return t
end
widget.CreateFontString=widget.CreateTexture
function CreateColor(r,g,b,a) return {r,g,b,a} end
function widget:SetScript(k,v) self.scripts[k]=v; if k=="OnEvent" and not _G.event then _G.event=function(...) v(self,...) end end end
local buttons={}
function widget:SetText(t) self.text=t; buttons[t]=self end
function widget:GetTextColor() return unpack(self.textColor) end
function widget:SetTextColor(r,g,b,a) self.textColor={r,g,b,a or 1}; self.rgb=string.format("%02x%02x%02x",r*255,g*255,b*255) end
function widget:GetText() return self.text end
function widget:GetStringWidth() return #self.text*7 end
function widget:SetJustifyH(align) self.align=align end
function widget:Show() self.visible=true end
function widget:Hide() self.visible=false end
function widget:IsShown() return self.visible==true end
function widget:SetPoint(point,x,y,dx,dy)
    self.x=x; self.y=y
    if (point=="TOP" or point=="CENTER") and y=="CENTER" then self.cx,self.top=dx,dy
    else self.cx,self.top=nil,nil end
end
function widget:SetFrameStrata(strata) self.strata=strata end
function widget:SetFrameLevel(level) self.frameLevel=level end
function widget:GetFrameLevel() return rawget(self,"frameLevel") or 1 end
function widget:GetScale() return self.scale end
function widget:GetCenter() return rawget(self,"cx") and self.cx+600/self.scale or 800 end
function widget:GetTop() return rawget(self,"top") and self.top+400/self.scale or 600 end
function widget:SetDrawLayer(layer,order) self.drawOrder=order end
function widget:SetVertexColor(r,g,b) self.tint=string.format("%02x%02x%02x",r*255,g*255,b*255) end
function widget:SetAlpha(alpha) self.alpha=alpha end
function widget:SetTexture(path) self.texturePath,self.texture=path,path end
function widget:SetSize(w,h) self.width=w; self.height=h end
function widget:SetFont(path,size) self.font=size; self.fontPath=path end
function widget:SetTexCoord(l,r,t,b) self.uv={l,r,t,b} end
function widget:SetHeight(h) self.h=h end
function widget:SetWidth(w) self.width=w end
function widget:SetScale(scale) self.scale=scale end
UIParent=CreateFrame()
function UIParent:GetWidth() return 1200 end
function UIParent:GetHeight() return 800 end
Minimap=CreateFrame()
GameTooltip=CreateFrame()
function Minimap:GetFrameLevel() return 2 end
function Minimap:GetWidth() return 160 end
Minimap.GetHeight=Minimap.GetWidth
function Minimap:GetCenter() return 100,100 end
function Minimap:GetEffectiveScale() return 1 end
function GetCursorPosition() return 100,180 end
UISpecialFrames={}
SlashCmdList={}
C_Timer={NewTicker=noop,After=function(_,fn) fn() end}
local now=1700000000
time=function(d) return d and os.time(d) or now end
date=os.date
local function const(v) return function() return v end end
UnitName=const("Player")
UnitGUID=const("ID")
GetRealmName=const("Realm")
UnitLevel=const(60)
UnitFactionGroup=const("Alliance")
GetNumGroupMembers=const(0)
GetRealZoneText=const("Zone")
C_Map={GetBestMapForUnit=const(123)}
C_AreaPoiInfo={GetAreaPOIForMap=const({5}),GetAreaPOIInfo=const({name="Farm",atlasName="test-horde"})}
GetNumBattlefieldScores=const(1)
local bg=false
GetInstanceInfo=function() return "Warsong Gulch",bg and "pvp" or "none",nil,nil,nil,nil,nil,489 end
local points=15
C_CurrencyInfo={GetCurrencyInfo=function(id) return {quantity=id==1792 and points or 1} end}
local secret={}
issecretvalue=function(x) return x==secret end
local row={guid="ID",faction=1,honorGained=secret,damageDone=secret,name="Player"}
C_PvP={GetScoreInfoByPlayerGuid=const(row),GetScoreInfo=function(i) if i==1 then return row end end}
C_Item={}
for file in io.lines("ForeverPvP/ForeverPvP.toc") do
    if file:match("%.lua$") then assert(loadfile("ForeverPvP/"..file))("ForeverPvP",P) end
end
-- Check the actual text rectangles emitted by each page and HUD state.
-- The mock cannot measure the glyph widths of fonts in the game client.
do
    local finish=P.UI.finish
    function P.UI:finish()
        finish(self)
        local f=self.frame
        -- Catch new dashboard panels that bypass UI:card and stretch a mask directly.
        if P.window and self==P.window.ui then
            local textures=self.pools.tex or {}
            for i=1,textures.used or 0 do
                local t=textures[i]
                local style=t.width>=64 and t.height>=64 and tostring(t.texturePath):match("(%w+)%.tga$")
                if style=="Tile" or style=="Card" or style=="Strip" then
                    local l,r,top,bottom=unpack(t.uv)
                    assert((l>0 and r<1) or (top>0 and bottom<1),
                        "Stretched dashboard corners at "..t.x..","..(-t.y)..". Use UI:card")
                end
            end
        end
        local pool=self.pools.text or {}
        for i=1,pool.used or 0 do
            local t=pool[i]
            assert(t.width>0 and t.height>=t.font, "Invalid label size: "..t.text)
            if type(f.width)=="number" then
                -- HUD height is assigned after the canvas finishes.
                assert(t.x>=0 and t.x+t.width<=f.width and t.y<=0 and
                    (f==P.hud or f==P.announcementPanel or -t.y+t.height<=f.height), "Label outside panel: "..t.text)
            end
            for j=1,i-1 do
                local u=pool[j]
                if t.text~="" and u.text~="" and t.x<u.x+u.width and u.x<t.x+t.width
                    and t.y>u.y-u.height and u.y>t.y-t.height then
                    error(f.name.." overlapping labels: "..t.text.." / "..u.text)
                end
            end
        end
    end
end
UnitNameUnmodified=const("Player Example")
-- Reuse the client mocks and text bounds checks before PLAYER_LOGIN.
if ...=="design-tests" then return P end
do
    local active={matches={},favorites={},log={{kind="Honor"}}}
    local match={map="Arathi Basin",events={{text="Flag returned"}}}
    local alt={matches={match},encounters={{result="Victory"}},ledger={{kind="honor"}},log={{kind="Death"}}}
    ForeverPvPDB={version=1,characters={["Player-Realm"]=active,Alt=alt},settings={}}
    local post,poll
    local oldTicker=C_Timer.NewTicker
    C_Timer.NewTicker=function(delay,fn) if delay==.2 then poll=fn end end
    Enum={TooltipDataType={Item=0}}
    TooltipDataProcessor={AddTooltipPostCall=function(kind,fn) assert(kind==0); post=fn end}
    hooksecurefunc=function(name) error("Unexpected Blizzard hook "..name) end
    ContainerFrame_GenerateFrame,MerchantFrame_UpdateMerchantInfo,MerchantFrame_UpdateBuybackInfo=noop,noop,noop
    -- A protected event can trigger Blizzard's popup even inside pcall.
    -- Record attempts outside the call so a swallowed error cannot pass.
    local registered={}
    function widget:RegisterEvent(name) registered[name]=true end
    event("PLAYER_LOGIN")
    widget.RegisterEvent=nil
    assert(registered.NAME_PLATE_UNIT_ADDED and registered.CHAT_MSG_PING)
    assert(not registered.UNIT_PING_PIN_ADDED and not registered.UNIT_PING_PIN_REMOVED)
    C_Timer.NewTicker=oldTicker
    P.testIndicators={post=post,poll=poll}
    local output,previous={},print
    print=function(line) output[#output+1]=line end
    event("ADDON_ACTION_BLOCKED","Other","TestAction")
    event("ADDON_ACTION_FORBIDDEN","ForeverPvP","TestAction")
    event("ADDON_ACTION_FORBIDDEN","ForeverPvP","TestAction")
    print=previous
    assert(#output==1 and output[1]:find("TestAction"))
    Enum,TooltipDataProcessor,hooksecurefunc=nil,nil,nil
    ContainerFrame_GenerateFrame,MerchantFrame_UpdateMerchantInfo,MerchantFrame_UpdateBuybackInfo=nil,nil,nil
    assert(P.d==active and active.log==nil and P.analytics.log==nil)
    assert(P.db.characters.Alt==alt and alt.log==nil)
    assert(alt.matches[1]==match and match.events[1].text=="Flag returned")
    assert(alt.encounters[1].result=="Victory" and alt.ledger[1].kind=="honor")
    P.db.characters.Alt=nil
end
event("CHAT_MSG_COMBAT_HONOR_GAIN","Honor gained")
event("DUEL_INBOUNDS")
assert(P.duel==now)
event("DUEL_FINISHED")
assert(not P.duel and P.d.log==nil)
assert(P.d.displayName=="Player Example" and P.key=="Player-Realm")
local cmd=SlashCmdList.FOREVERPVPCONTROL
function P.checkPanelIcon(frame,index)
    for _,tex in ipairs(frame.ui.pools.tex) do
        if tex.visible and type(tex.texturePath)=="string" and tex.texturePath:find(P.UI.panelIcons[index]..".tga",1,true) then
            local title=index==1 and frame.ui.pools.text[1] or buttons[index==2 and "Battle Alerts" or "Threat Tracker"]
            assert(title.font==14 and title.height==28)
            assert(math.abs((tex.y-tex.height/2)-(title.y-title.height/2))<.01)
            return
        end
    end
    error("Missing live panel icon "..P.UI.panelIcons[index])
end
-- Exercise the live renderer with simulated matches, never a shipping test command.
local function fixture(code)
    local maps={ab={"Arathi Basin","1240 / 980"},di={"Darkspear Islands"},av={"Alterac Valley"},wsg={"Warsong Gulch","2 / 1"}}
    local map=maps[code]
    local m={map=map[1],bars=map[2],events={},duration=812,instance=select(8,GetInstanceInfo())}
    P.objectives.preview(m,code=="di")
    P.objectives.previewAnnouncements(m)
    P.d.live,P.view=m,2
    P.render()
end
local b=P.minimap
assert(b.textures[4].texturePath:find("BattleHUD.tga",1,true))
b.scripts.OnClick(b,"LeftButton")
assert(P.window:IsShown())
b.scripts.OnClick(b,"LeftButton")
assert(not P.window:IsShown())
local function toggleUI() b.scripts.OnClick(b,"RightButton") end
toggleUI()
P.render()
assert(not P.window:IsShown() and not P.hud:IsShown() and b:IsShown())
toggleUI()
assert(P.hud:IsShown() and not P.window:IsShown())
P.checkPanelIcon(P.hud,1)
cmd("hud")
toggleUI()
toggleUI()
assert(P.cfg.hidden and not P.hud:IsShown())
cmd("hud")
cmd("settings")
do
    P.pressEditor=assert(loadfile("test-layout.lua"))(P,cmd)
end
-- Only the active settings group expands. Every header keeps the same
-- icon and two lines of text clear of the landscape and has no tab hits.
do
    local ui=P.window.ui
    local function checkSettings(title,art,icon,children)
        local banner,badge
        for _,t in ipairs(ui.pools.tex) do
            if t.visible and t.y==-14 and t.texturePath:find(art..".tga",1,true) then banner=t end
            if t.visible and t.x>=228 and t.y>=-108 and t.texturePath:find(icon..".tga",1,true) then badge=t end
        end
        assert(badge and banner and banner.width==4*banner.height,title)
        local lines,child=0,0
        for _,label in ipairs(ui.pools.text) do
            if label.visible and label.x>=228 and label.y>=-108 then
                lines=lines+1
                assert(label.x>=badge.x+badge.width and label.x+label.width<=banner.x,label.text)
                if lines==1 then assert(label.text==title,label.text) end
            end
        end
        local bottom=0
        for _,hit in ipairs(ui.pools.hits) do
            if hit.visible and hit.x<204 then
                assert(-hit.y>=bottom and -hit.y+hit.height<=642,title)
                bottom=-hit.y+hit.height
                if hit.x>30 then
                    child=child+1
                    assert(hit.tip==children[child],title)
                end
            elseif hit.visible then
                assert(-hit.y>=108,title)
            end
        end
        assert(lines==2 and child==#children,title)
    end
    local alerts={"Panel","Ping sounds"}
    local threats={"Panel","Tracking","Enemy alerts"}
    P.nav[11].action()
    checkSettings("Battle HUD","Basin","BattleHUD",{})
    local initial=P.cfg.bgView
    P.setting("Warsong Gulch • Click to cycle HUD view")
    assert(P.layout.viewFor("Warsong Gulch")==1 and P.layout.viewFor("Alterac Valley")==2)
    P.cfg.mapViews,P.cfg.bgView=nil,initial
    P.nav[12].action()
    checkSettings("Battle Alerts  •  Panel","Watch","BattleAlerts",alerts)
    assert(not P.cfg.buffReminder)
    P.setting("Announce missing buffs")
    assert(P.cfg.buffReminder)
    P.setting("Announce missing buffs")
    assert(not P.cfg.buffReminder)
    P.setting("Mouse-only callout wheel")
    P.setting("Hide when empty")
    assert(P.cfg.wheelMouseOnly and P.cfg.alertHideEmpty)
    P.setting("Mouse-only callout wheel")
    P.setting("Hide when empty")
    P.setting("Ping sounds")
    checkSettings("Battle Alerts  •  Ping sounds","Watch","BattleAlerts",alerts)
    P.nav[13].action()
    checkSettings("Threat Tracker  •  Panel","Pines","ThreatTracker",threats)
    for _,name in ipairs({"Tracking","Enemy alerts","Panel"}) do
        P.setting(name)
        checkSettings("Threat Tracker  •  "..name,"Pines","ThreatTracker",threats)
    end
    P.nav[12].action()
    checkSettings("Battle Alerts  •  Ping sounds","Watch","BattleAlerts",alerts)
    P.setting("Panel")
    P.nav[14].action()
    checkSettings("Equipment","Dusk","Gear",{})
    do
        local post,poll=P.testIndicators.post,P.testIndicators.poll
        local function tooltip(id)
            local lines={}
            GameTooltip.AddLine=function(_,line) lines[#lines+1]=line end
            post(GameTooltip,{id=id})
            GameTooltip.AddLine=nil
            return table.concat(lines," ")
        end
        local function button(slot)
            local b=CreateFrame()
            b.icons={}
            function b:CreateTexture()
                local texture=CreateFrame()
                self.icons[#self.icons+1]=texture
                return texture
            end
            b.GetID=const(slot)
            b.GetBagID=const(0)
            b:Show()
            return b
        end
        local bag,slot=CreateFrame(),button(3)
        bag:Show()
        function bag:EnumerateValidItems() return ipairs({slot}) end
        ContainerFrameUtil_EnumerateContainerFrames=function() return ipairs({bag}) end
        local id=273406
        C_Container={GetContainerItemID=function(b,i) assert(b==0 and i==3); return id end}
        MerchantFrame,MerchantItem1ItemButton=CreateFrame(),button(11)
        MerchantFrame.selectedTab=1
        MerchantFrame:Show()
        GetMerchantItemID=function(index) assert(index==11); return id end
        local merchant=MerchantItem1ItemButton.icons
        P.d.favorites={id}
        P.itemIndicators.refresh()
        assert(tooltip(id):find("Balance") and tooltip(id):find("Requires PvP rank") and tooltip(id):find("Favorite"))
        assert(tooltip(273414):find("Restoration %(Healing%)") and not tooltip(273414):find("Favorite"))
        assert(tooltip(999999)=="" and tooltip(secret)=="")
        for _,icons in ipairs({slot.icons,merchant}) do
            assert(icons[1].visible and icons[1].texturePath:find("RaidTargetingIcon_1"))
            assert(icons[2].visible and icons[2].texturePath:find("StarFall"))
        end
        local function toggleIndicators()
            for _,hit in ipairs(P.window.ui.pools.hits) do
                if hit.visible and hit.height==49 and hit.y==buttons["PvP item indicators"].y+4 then
                    hit.action()
                    return
                end
            end
            error("Missing indicator toggle")
        end
        toggleIndicators()
        assert(P.cfg.itemIndicators==false and tooltip(id)=="")
        assert(not slot.icons[1].visible and not slot.icons[2].visible and not merchant[1].visible)
        toggleIndicators()
        assert(slot.icons[1].visible and merchant[2].visible)
        P.d.favorites={}
        P.itemIndicators.refresh()
        assert(not merchant[1].visible and merchant[2].visible and not tooltip(id):find("Favorite"))
        id=273414
        MerchantFrame.page=3
        InCombatLockdown=const(true)
        poll()
        assert(merchant[2].texturePath:find("StarFall"))
        InCombatLockdown=nil
        poll()
        assert(merchant[2].texturePath:find("HealingTouch") and #merchant==2)
        MerchantFrame.selectedTab=2
        poll()
        assert(not merchant[2].visible)
        id=nil
        bag:Hide()
        poll()
        bag:Show()
        poll()
        assert(not slot.icons[1].visible and not slot.icons[2].visible)
        MerchantFrame,MerchantItem1ItemButton,GetMerchantItemID=nil,nil,nil
        C_Container,ContainerFrameUtil_EnumerateContainerFrames,P.testIndicators=nil,nil,nil
    end
    P.nav[15].action()
    checkSettings("Tools","Frost","Ledger",{})
    P.nav[11].action()
end
toggleUI()
assert(not P.window:IsShown())
toggleUI()
assert(P.window:IsShown() and buttons["Battle HUD"].visible)
cmd("")
b.scripts.OnDragStart(b)
b.scripts.OnUpdate()
b.scripts.OnDragStop(b)
assert(math.abs(P.cfg.minimapAngle-math.pi/2)<0.001 and not b.scripts.OnUpdate)
b:Hide()
cmd("minimap")
assert(b:IsShown() and P.cfg.minimapAngle==nil)
do
    local h,w=P.hud,P.world.panel
    local free=P.cfg.worldFree
    local rows=P.world.rows
    P.world.rows=function() return {{name="Scout",at=time(),class="ROGUE",level=60}} end
    P.render()
    toggleUI()
    P.world.draw()
    assert(not w:IsShown() and not h:IsShown())
    toggleUI()
    assert(w:IsShown() and h:IsShown())
    for _,separate in ipairs({true,false}) do
        P.cfg.worldFree=separate
        P.render()
        for _,f in ipairs({h,w,P.announcementPanel}) do
            assert(not rawget(f,"dragBar") and not f.scripts.OnDragStart and not f.scripts.OnDragStop)
        end
    end
    P.cfg.worldFree=free
    P.world.rows=rows
    P.render()
end
P.cfg.bgView=3
assert(P.hud.h==84)
do
    local team=P.d.team
    for side,sky in pairs({[0]="HordeSky",[1]="AllianceSky"}) do
        P.d.team=side
        P.render()
        assert(P.hud.ui.pools.tex[1].texturePath:find(sky..".tga",1,true))
    end
    P.d.team=team
    P.render()
end
do
    local bar=P.UI.bar
    local announcements=P.cfg.showAnnouncements
    P.cfg.showAnnouncements=false
    for _,scene in ipairs({"ab","av","di","wsg"}) do
        local checked,centers,scores=0,{},0
        function P.UI:bar(x,y,w,h,...)
            assert(h==2,scene.." objective bar height")
            if scores<2 then
                assert(w==162)
                scores=scores+1
            elseif scene~="av" and w>200 then
                local labels=self.pools.text
                local name,status=labels[labels.used-1],labels[labels.used]
                assert(name.x==x and status.x+status.width==x+w)
                assert(name.font==12 and status.font==12,scene)
                centers[x+w+6]=9-y
                checked=checked+1
            elseif scene=="av" and h==2 then
                assert(x==18 or x==200)
                centers[x+w+6]=9-y
                checked=checked+1
            end
            return bar(self,x,y,w,h,...)
        end
        fixture(scene)
        assert(scores==2 and checked>0,scene)
        P.checkPanelIcon(P.hud,1)
        if scene=="ab" or scene=="di" then
            assert(buttons.Estimate.font==12 and buttons.Estimate.height==26)
        end
        local stripes=0
        for _,tex in ipairs(P.hud.ui.pools.tex) do
            if tex.visible and tex.height==26 and tex.drawOrder==-5 and (tex.width==344 or tex.width==162) then
                assert(tex.x==12 or (tex.width==162 and tex.x==194),scene)
                assert(tex.x+tex.width==356 or tex.x+tex.width==174,scene)
                stripes=stripes+1
                local line=scene=="av" and stripes<=14 and (stripes-1)%7+1 or stripes
                if scene=="av" and stripes==15 then line=8 end
                assert(tex.tint==(line%2==1 and "152238" or "101929"),scene)
            end
        end
        assert(stripes==#P.d.live.nodes,scene)
        local sweeps=P.hud.ui.pools.sweeps
        assert((sweeps and sweeps.used or 0)==(scene=="di" and 1 or 0))
        if scene=="di" then assert(sweeps[1].height==2) end
        if scene=="ab" then
            assert(buttons.Stables.rgb=="83bfff" and buttons.Farm.rgb=="ff8995")
            assert(buttons["Lumber Mill"].rgb=="ffffff")
        elseif scene=="wsg" then
            assert(buttons["Alliance flag"].rgb=="83bfff" and buttons["Horde flag"].rgb=="ff8995")
        elseif scene=="di" then
            assert(buttons["Shipwreck Cove"].rgb=="ff8995" and buttons.Camp.rgb=="83bfff")
            assert(buttons.Ruins.rgb=="ffffff" and buttons[P.d.live.nodes[5].name].rgb=="83bfff")
        end
        for x,center in pairs(centers) do
            local aligned=false
            for _,hit in ipairs(P.hud.ui.pools.hits) do
                if hit.visible and hit.x+hit.width==x+26 and hit.width>=162 and hit.height==26 and hit.y-13==center then aligned=true end
            end
            assert(aligned,"Announcement button must center on the entire objective row")
        end
        if scene=="di" then
            -- A stray carried state on a base must never trigger the flag animation.
            local nodes=P.d.live.nodes
            nodes[1].state,nodes[5].state="Carried","Home"
            P.UI.bar=bar
            P.render()
            assert(sweeps.used==0 and not sweeps[1]:IsShown())
        end
    end
    P.d.live=nil
    P.UI.bar=bar
    P.cfg.showAnnouncements=announcements
end
for _,c in ipairs({"live","gear","settings",""}) do cmd(c) end
assert(#P.d.matches==0 and P.d.tasks==nil)
do
    local status,ms="queued",65000
    GetBattlefieldStatus=function(i) if i==1 then return status,"Warsong Gulch"
        elseif i==2 then return status,"Arathi Basin" end
    end
    GetBattlefieldTimeWaited=function(i) if i==1 then return ms end end
    event("UPDATE_BATTLEFIELD_STATUS")
    for _,mode in ipairs({1,3}) do
        P.view=mode
        P.render()
        assert(P.hud.h==152)
        assert(buttons["Warsong Gulch"].x==40 and buttons["Arathi Basin"].x==40)
        assert(math.abs(buttons["Warsong Gulch"].y-buttons["Arathi Basin"].y)==30)
        for _,t in ipairs(P.hud.ui.pools.tex) do
            if t.visible and t.height==26 then assert(-t.y+t.height<=P.hud.h-6) end
        end
    end
    now=now+10
    status,ms="confirm",0
    event("UPDATE_BATTLEFIELD_STATUS")
    now=now+5
    event("UPDATE_BATTLEFIELD_STATUS")
    assert(P.queues[1].wait==75 and P.queues[2].wait==10)
    GetBattlefieldStatus,GetBattlefieldTimeWaited=nil,nil
    event("UPDATE_BATTLEFIELD_STATUS")
end
local function shown(text)
    for _,l in ipairs(P.hud.ui.pools.text) do
        if l.visible and l.text==text then return true end
    end
end
local function checkReputationStrip(rate,top)
    local found,divider,repRow,timeRow
    for _,h in ipairs(P.hud.ui.pools.hits) do
        if h.visible and type(h.tip)=="string" and h.tip:find(rate.." rep per hour",1,true) then found=true end
    end
    for _,t in ipairs(P.hud.ui.pools.tex) do
        if t.visible and t.width==368 then
            if t.height==20 and t.y==-top then repRow=true end
            if t.height==20 and t.y==-top-21 then timeRow=true end
            if t.height==2 and t.y==-top-41 then divider=true end
        end
    end
    assert(repRow and timeRow and found and divider and not shown(rate.."/h"))
end
C_Reputation={GetFactionDataByID=function(id)
    if id==890 then return C_Reputation.standing end
end,standing={name="Silverwing Sentinels",reaction=5,currentReactionThreshold=3000,
    nextReactionThreshold=9000,currentStanding=8950}}
bg=true
P.minimap:Hide()
event("PLAYER_ENTERING_WORLD")
assert(P.minimap:IsShown())
assert(P.d.live.markers[1].state=="Horde" and P.d.live.alliance==1)
assert(P.view==2 and P.d.live.damageDone==nil)
event("PLAYER_DEAD")
assert(P.d.live.observedDeaths==1 and P.d.log==nil)
assert(P.d.live.startRep==8950 and P.d.live.repGained==0)
now=now+120
do
    local rep=C_Reputation.standing
    rep.reaction,rep.currentReactionThreshold,rep.nextReactionThreshold,rep.currentStanding=6,9000,21000,9050
    P.cfg.showReputation=true
    P.tick()
    assert(P.d.live.repGained==100 and shown("+100 rep"))
    checkReputationStrip("3,000",54)
end
points=34
event("CURRENCY_DISPLAY_UPDATE")
event("CHAT_MSG_BG_SYSTEM_ALLIANCE","Flag returned")
row.honorGained=19
event("PVP_MATCH_COMPLETE",1,120)
event("PVP_MATCH_COMPLETE",1,120)
P.tick()
local m=P.d.matches[1]
assert(m.wait==75)
assert(m.repGained==100 and P.analytics.summary(5).repGained==100)
C_Reputation.standing.currentStanding=9100
P.tick()
assert(m.repGained==150 and shown("+150 rep"))
checkReputationStrip("4,500",34)
do
    local mode=P.view
    for _,v in ipairs({1,3}) do
        P.view=v
        P.render()
        assert(shown("Result") and shown("Duration") and shown("Win") and shown("02:00"))
        assert(buttons.Result.y==-81 and buttons.Duration.y==buttons.Result.y)
        assert(buttons.Win.y==buttons.Result.y and buttons["02:00"].y==buttons.Duration.y)
        assert((not not shown("Final blows"))==(v==3))
        assert(P.hud.h==(v==1 and 115 or 207))
    end
    P.view=mode
    P.render()
end
C_Reputation.standing.reaction=8
C_Reputation.standing.currentStanding=42999
P.tick()
assert(m.repGained==150 and not shown("+150 rep") and not shown("Maximum standing"))
assert(P.analytics.summary(5).byMap[m.map].repGained==150)
P.cfg.showReputation=false
P.render()
assert(not shown("+150 rep"))
do
    local stats=P.analytics.summary(5,{matches={m,{ended=now,map=m.map,wait=0}}})
    assert(stats.q==1 and stats.wait==75 and stats.byMap[m.map].q==1)
    local A=P.analytics
    local ab,wsg="Arathi Basin","Warsong Gulch"
    local late={map=ab,at=now-300,ended=now,duration=1800,wait=300,joinedLate=true,honorGained=100,rp=10,result="Win"}
    local r=A.summary(5,{matches={late,{map=wsg,ended=now,duration=300,wait=60,honorGained=50,rp=40,result="Loss"},
        {map=wsg,ended=now,duration=900,wait=540,honorGained=150,result="Win"},
        {map=wsg,ended=now,duration=60,rp=100,result="Win"},
        {map=ab,ended=now,duration=900,wait=60,rp=999,result="Partial"},
        {map=ab,ended=now,duration=1800,wait=200,joinedLate=true,honorGained=500,result="Win"}}})
    assert(A.playTime(late)==300 and late.duration==1800)
    assert(r.byMap[ab].hour==1200 and r.byMap[ab].farm.hour==600 and r.byMap[ab].farm.rpHour==60)
    assert(r.byMap[wsg].farm.hour==400 and r.byMap[wsg].farm.honorN==2)
    assert(r.byMap[wsg].farm.rpN==1 and r.byMap[wsg].farm.rpHour==400)
    assert(A.bestFarm(r,"hour",true)==ab and A.bestFarm(r,"rpHour",true)==wsg)
    assert(not A.bestFarm(A.summary(5,{matches={}}),"hour",true))
    assert(A.honor({matchHonor=80,honorGained=0})==0 and A.honor({matchHonor=80})==80)
end
assert(m.result=="Win" and m.honorGained==19 and m.net==19 and #m.rows==1 and #m.events==1 and #P.d.matches==1)
assert(P.d.ledger==nil and P.earned==19)
bg=false; P.tick()
now=now+50; bg=true; P.tick()
-- Both scoreboard APIs still return 19 from the previous match.
assert(P.matchHonor(P.d.live)==0 and P.earned==19)
assert(not P.d.live.startRep and not P.d.live.repGained)
C_Reputation=nil
row.honorGained=0
event("UPDATE_BATTLEFIELD_SCORE")
assert(P.d.live.honorGained==0)
row.honorGained=19
bg=false; P.tick()
assert(P.d.matches[2].result=="Partial")
cmd("export")
assert(P.copy.edit.text:find("Warsong Gulch"))
assert(P.nav[6] and P.nav[9] and not P.nav[10] and P.nav[11])
assert(not P.nav[3] and not P.nav[4] and not P.nav[5] and not P.nav[7])
do
    C_QuestLog={
        IsQuestFlaggedCompleted=function(id) return id==96912 end,
        IsOnQuest=function(id) return id==96913 or id==96921 end,
        ReadyForTurnIn=function(id) return id==96921 end,
        GetQuestObjectives=function() return {{numRequired=3,numFulfilled=2}} end,
    }
    local function inHeader(text)
        for _,label in ipairs(P.window.profileUI.pools.text) do
            if label.visible and label.text==text and label.x>P.window.questInfo.x and
                label.x+label.width<P.window.questInfo.x+P.window.questInfo.width then return true end
        end
    end
    P.nav[1].action()
    assert(inHeader("PvP Quest  •  Week 10") and inHeader("Gadgetzan") and inHeader("Ready"))
    local tip=P.window.questInfo.tip
    assert(tip:find("Week 2 • Complete 3 Warsong Gulch battles",1,true) and tip:find("2 / 3",1,true))
    assert(tip:find("Week 10 • Gadgetzan",1,true) and tip:find("Ready to turn in",1,true))
    local function checkQuestHighlight(week)
        local found
        for _,t in ipairs(P.window.ui.pools.tex) do
            if t.visible and t.width==944 and t.height==38 and t.tint=="163e44" then
                assert(not found and week and t.y==-(169+(week-1)*41))
                found=true
            end
        end
        assert(found==(week and true))
    end
    P.window.questInfo.action()
    checkQuestHighlight(10)
    assert(buttons["1 / 10 completed"].visible and buttons["2 / 3"].visible)
    assert(buttons["Ready to turn in"].visible and buttons["Completed"].visible)
    local missing=0
    for _,label in ipairs(P.window.ui.pools.text) do
        if label.visible and label.x==buttons["PROGRESS"].x and label.text=="—" then missing=missing+1 end
    end
    assert(missing==7)
    C_QuestLog.IsOnQuest=function(id) return id==96913 end
    P.refresh()
    checkQuestHighlight(2)
    assert(inHeader("WSG battles") and inHeader("2 / 3") and not inHeader("Ready"))
    C_QuestLog.IsOnQuest=function() return false end
    P.refresh()
    checkQuestHighlight(nil)
    assert(inHeader("—") and not inHeader("2 / 3"))
    C_QuestLog.IsQuestFlaggedCompleted=function() return true end
    P.refresh()
    checkQuestHighlight(nil)
    assert(inHeader("10 / 10 completed"))
    local map,canvas=CreateFrame(),CreateFrame()
    WorldMapFrame=map
    map.ScrollContainer={GetCanvas=function() return canvas end}
    function map:SetMapID(id) self.mapID=id end
    function map:GetMapID() return self.mapID end
    canvas.GetWidth,canvas.GetHeight,canvas.GetFrameLevel=Minimap.GetWidth,Minimap.GetHeight,Minimap.GetFrameLevel
    map:Show()
    for _,hit in ipairs(P.window.ui.pools.hits) do
        if hit.visible and hit.x==buttons["Show on map"].x and hit.y==buttons["Show on map"].y then
            hit.action()
            break
        end
    end
    assert(map.mapID==1446 and not P.window:IsShown())
    WorldMapFrame,C_QuestLog=nil,nil
    P.nav[1].action()
end
local function openHistory()
    P.nav[2].action()
    for _,l in ipairs(P.window.ui.pools.text) do
        if l.visible and l.text=="Match history" then
            for _,b in ipairs(P.window.ui.pools.hits) do
                if b.visible and b.x==l.x and b.y==l.y then b.action(); return end
            end
        end
    end
    error("Missing Battlegrounds history")
end
for idx,title in pairs({[1]="Overview",[2]="Battlegrounds",[6]="World PvP",[8]="Gear",[11]="Settings"}) do
    local nav=P.nav[idx]
    nav.scripts.OnClick(nav,"LeftButton")
    if idx==2 then
        local flag,label=false,false
        for _,t in ipairs(P.window.ui.pools.tex) do
            if t.visible and t.x<54 and t.texturePath:find("Season.tga",1,true) then flag=true end
        end
        for _,l in ipairs(P.window.ui.pools.text) do
            if l.visible and l.x==54 and l.text==title then label=true end
        end
        assert(flag and label)
    end
    if idx==11 then
        assert(P.cfg.showAnnouncements~=false and buttons["Battle Alerts"].visible)
        for _,enabled in ipairs({false,true}) do
            P.nav[12].action()
            P.setting("Enable Battle Alerts")
            P.nav[11].action()
            assert(P.cfg.showAnnouncements==enabled)
        end
    end
    for _,label in ipairs(P.window.ui.pools.text) do
        assert(not (label.visible and label.x>=228 and label.y==-13 and label.text==title))
    end
    local close=P.window.closeButton
    assert(P.window.characterButton.x==10 and P.window.characterButton.y==-70 and P.window.characterButton.height==56)
    assert(close.visible and close.x+close.width==P.window.width-7 and close.y==-7)
    assert(P.window.characterButton.width==184 and P.nav[1].width==184)
    local title
    for _,label in ipairs(P.window.profileUI.pools.text) do
        if label.visible and label.text==P.d.displayName then title=label end
    end
    assert(title and title.y-buttons["Playing now"].y==18)
    for _,tex in ipairs(P.window.profileUI.pools.tex) do
        assert(not (tex.visible and type(tex.texturePath)=="string" and tex.texturePath:find("Right.tga",1,true)))
    end
    assert(P.window.width==1196 and P.window.body.width==1196 and P.window.characterButton.visible and buttons["Playing now"].visible)
end
assert(buttons["PvP"].visible and not buttons["Players"] and not buttons["Relationship"])
assert(P.nav[2].y-P.nav[6].y==32 and P.nav[6].y-P.nav[8].y==32)
-- A dropdown opens without cycling, survives periodic refreshes, and
-- selects any period directly on every filtered page.
do
    local function click(button) button.scripts.OnClick(button,"LeftButton") end
    local f=P.window
    for i,page in ipairs({1,2,3,2,1}) do
        if page==3 then openHistory() else click(P.nav[page]) end
        click(f.periodButton)
        local menu=f.periodMenu
        assert(menu:IsShown() and menu.ui.pools.hits.used==5)
        P.refresh()
        assert(menu:IsShown())
        local selected=({4,1,3,2,5})[i]
        click(menu.ui.pools.hits[selected])
        assert(not menu:IsShown())
        local expected=({"Session","Today","7 days","30 days","All time"})[selected]
        local found=false
        for _,l in ipairs(f.ui.pools.text) do
            if l.visible and l.x==(page==1 and 1023 or 230) and l.text==expected then found=true end
        end
        assert(found)
    end
    click(f.periodButton); click(f.periodButton)
    assert(not f.periodMenu:IsShown())
    click(f.periodButton)
    f.periodMenu.scripts.OnEvent(f.periodMenu)
    assert(not f.periodMenu:IsShown())
    click(f.periodButton); click(P.nav[11])
    assert(not f.periodMenu:IsShown())
end
-- Selecting saved profiles must never redirect live match collection.
do
    local f,live=P.window,P.d
    local function click(button) button.scripts.OnClick(button,"LeftButton") end
    local other={team=0,displayName="Other Character",race="Orc",sex=2,honor=7654,rank=6,step=500,threshold=1000,rp=9876,classToken="SHAMAN",
        matches={{ended=now,map="Arathi Basin",duration=1800,rp=250,result="Win"}},
        mapStats={Basin={marks=17}}}
    P.db.characters.Other=other
    P.db.characters["Old-"]={matches={}}
    click(P.nav[1]); click(f.characterButton)
    local menu=f.characterMenu
    local hits=menu.ui.pools.hits
    assert(menu.y==-132 and hits[1].height==40 and hits[1].width==252)
    assert(hits.used==3 and hits[1].tip:find("Alliance") and hits[2].tip:find("Horde") and hits[3].tip:find("Unknown faction"))
    assert(f.profileUI.pools.tex[1].texturePath:find("AllianceSky.tga",1,true))
    click(hits[2])
    assert(f.profileUI.pools.tex[1].texturePath:find("HordeSky.tga",1,true))
    assert(P.hud.ui.pools.tex[1].texturePath:find("Pines.tga",1,true))
    assert(P.d==live and not menu:IsShown() and buttons["Offline • saved"].visible and buttons["7,654"].visible)
    assert(buttons["Next reward"].visible and buttons["Battle standard"].visible)
    assert(buttons["500 RP to Rank 7"].visible and buttons["~1h 00m in battle"].visible)
    for _,result in ipairs({"Loss","Partial","Unknown","Win"}) do
        other.matches[1].result=result
        P.refresh()
        local badge=buttons[result]
        assert(badge.visible and badge.align=="CENTER" and badge.y==-485)
        assert(badge.rgb==(({Win="60e8c1",Loss="ff8995"})[result] or "a9bcd4"))
        local tile,wholeRow
        for _,t in ipairs(f.ui.pools.tex) do
            if t.visible and t.x==badge.x and t.width==badge.width and t.height==42 and t.y==-463 then
                assert(badge.y-badge.height-(t.y-t.height)==4)
                for _,icon in ipairs(f.ui.pools.tex) do
                    if icon.visible and icon.texturePath:find("Battle.tga",1,true) and icon.x>t.x and icon.x<t.x+t.width
                        and math.abs(icon.y-icon.height/2-(t.y-13))<.01 then tile=true end
                end
            end
        end
        for _,hit in ipairs(f.ui.pools.hits) do
            if hit.visible and hit.x==badge.x-10 and hit.y==-457 and hit.width==944 and hit.height==54 then wholeRow=true end
        end
        assert(tile and wholeRow)
    end
    local separators=0
    for _,t in ipairs(f.ui.pools.tex) do
        if t.visible and t.width==1 and (t.y==-21 or t.y==-48 or t.y==-71) then separators=separators+1 end
    end
    assert(separators==5)
    for _,label in ipairs(f.ui.pools.text) do
        assert(not (label.visible and label.text==other.displayName))
    end
    local artwork
    for _,t in ipairs(f.ui.pools.tex) do
        if t.visible and t.texturePath:find("Dusk.tga",1,true) and t.y==-12 then artwork=t end
    end
    assert(artwork and artwork.width==4*artwork.height and artwork.x+artwork.width<f.periodButton.x)
    assert(f.periodButton.y-f.periodButton.height/2==artwork.y-artwork.height/2)
    assert(buttons["9,876"].visible and buttons["17"].visible and buttons["50.0%"].visible)
    for _,value in ipairs({"500 / 1,000","50.0%"}) do
        local label=buttons[value]
        assert(label.visible and label.y==-39 and label.height==16)
    end
    assert(f.questInfo.tip:find("Log in to check progress",1,true))
    assert(f.rankInfo.tip:find("500 rank points remaining") and f.rankInfo.tip:find("1h 00m"))
    for _,i in ipairs({2,6,8}) do click(P.nav[i]); assert(P.d==live and buttons["Other Character"].visible) end
    for _,b in ipairs(f.ui.pools.hits) do
        if b.visible and b.tip=="Favorites" then b.action(); break end
    end
    click(f.characterButton); click(hits[3]); assert(buttons.Old.visible)
    assert(f.profileUI.pools.tex[1].texturePath:find("Citadel.tga",1,true))
    assert(buttons.Favorites.visible and f.rankInfo.tip=="Rank progress unavailable")
    click(f.characterButton); click(hits[1]); assert(P.d==live and buttons[live.displayName].text==live.displayName and not menu:IsShown())
    P.db.characters.Other=nil; P.db.characters["Old-"]=nil
end
-- A lifetime total includes logged matches. It must not be added to them.
do
    local scans=0
    local names={"Warsong Gulch battles","Warsong Gulch victories","Alterac Valley battles","Alterac Valley victories",
        "Arathi Basin battles","Arathi Basin victories","Darkspear Islands battles","Darkspear Island victories","Battlegrounds played","Battlegrounds won"}
    GetStatisticsCategoryList=function() scans=scans+1; return {22} end
    GetCategoryNumAchievements=function(cat) assert(cat==22); return #names end
    GetAchievementInfo=function(cat,i) return 100+i,names[i] end
    GetStatistic=function(id) return ({"1,200","600","246","139","184","111","42","22","1,672","872"})[id-100] end
    C_Reputation={GetFactionDataByID=function(id)
        if id==890 then return {name="Silverwing Sentinels",reaction=6,currentReactionThreshold=9000,nextReactionThreshold=21000,currentStanding=12000} end
    end}
    local function onCard(value)
        for _,l in ipairs(P.window.ui.pools.text) do if l.visible and l.text==value then return true end end
    end
    local function checkStatIcons(y,expected)
        for _,label in ipairs(P.window.ui.pools.text) do
            local asset=expected[label.text]
            if label.visible and label.y==-y and asset then
                assert(label:GetStringWidth()<=label.width,label.text.." clipped")
                local left=label.x+(label.align=="CENTER" and (label.width-label:GetStringWidth())/2 or 0)
                for _,icon in ipairs(P.window.ui.pools.tex) do
                    if icon.visible and tostring(icon.texturePath):find(asset..".tga",1,true)
                        and math.abs(icon.y-icon.height/2-(label.y-label.height/2))<1
                        and icon.x+icon.width<=left and icon.x>=left-24 then
                        expected[label.text]=nil
                        break
                    end
                end
            end
        end
        assert(not next(expected),"Missing card icon for "..tostring(next(expected)))
    end
    local function checkRecords(y)
        checkStatIcons(y,{["Final blows"]="Battle",["Honorable kills"]="Players",Damage="Battle",Healing="Plus",Honor="Honor"})
    end
    local bankItems={}
    local bag={[20560]=13,[20559]=8,[20558]=0,[274895]=20}
    C_Item.GetItemCount=function(id,bank,charges,reagent,account)
        assert(charges==false and reagent==false and account==false)
        if bank then return (bag[id] or 0)+(bankItems[id] or 0) end
        assert(bank==false)
        return bag[id]
    end
    for page=1,2 do
        P.nav[page].scripts.OnClick(P.nav[page],"LeftButton")
        if page==1 then
            assert(not P.window.sourceRail:IsShown() and onCard("Recent battles") and onCard("Battles / hour"))
            assert(onCard("1,672") and onCard("Lifetime win rate"))
            assert(onCard("872 / 800"))
            local function checkRewards(enabled)
                local columns={}
                for _,label in ipairs(P.window.ui.pools.text) do
                    if label.visible and label.y==-463 then columns[label.text]=label.x end
                end
                assert(not columns["Honor / hour"] and columns.Honor<columns["Rank points"])
                if enabled then
                    assert(columns.Honor<columns.Reputation and columns.Reputation<columns["Rank points"])
                else
                    assert(not columns.Reputation)
                end
            end
            checkRewards(true)
            local function selectPeriod(i)
                local f=P.window
                f.periodButton.scripts.OnClick(f.periodButton,"LeftButton")
                local hit=f.periodMenu.ui.pools.hits[i]
                hit.scripts.OnClick(hit,"LeftButton")
            end
            -- Changing periods must refresh the summary and each map card,
            -- even when the client has a much larger lifetime record.
            do
                local saved=P.d.matches
                local function battle(days,result)
                    return {map="Warsong Gulch",ended=now-days*86400,result=result,duration=600,honorGained=17,rp=5}
                end
                P.d.matches={battle(40,"Win"),battle(10,"Loss"),battle(2,"Win"),battle(0,"Loss")}
                P.analytics.changed(P.d.matches[4])
                local function checkPeriod(i,games,wins,rate)
                    selectPeriod(i)
                    local values,summary,empty={},{},0
                    for _,l in ipairs(P.window.ui.pools.text) do
                        if l.visible and l.y==-137 then summary[#summary+1]=l.text end
                        if l.visible and l.y==-288 then values[#values+1]=l.text end
                        if l.visible and l.text=="No games played" then empty=empty+1 end
                    end
                    assert(not onCard("1,672") and not onCard("Lifetime win rate") and not onCard("1,200"))
                    assert(onCard(wins.." / "..(games-wins)) and onCard(games.." battles"))
                    assert(summary[2]==tostring(games) and summary[3]==rate)
                    assert(empty==3 and table.concat(values,",")==games..","..wins..","..rate)
                end
                checkPeriod(2,1,0,"0%")
                checkPeriod(3,2,1,"50%")
                checkPeriod(4,3,1,"33%")
                checkPeriod(1,1,0,"0%")
                selectPeriod(5)
                assert(onCard("872 / 800") and onCard("1,200") and onCard("Lifetime win rate"))
                checkPeriod(2,1,0,"0%")
                for _,hit in ipairs(P.window.ui.pools.hits) do
                    if hit.visible and hit.height==202 and hit.tip:find("Warsong Gulch",1,true) then
                        hit.action()
                        break
                    end
                end
                assert(onCard("0W   1L") and onCard("0%") and not onCard("1,200"))
                P.nav[1].action()
                P.d.matches=saved
                P.analytics.changed(saved[#saved])
                selectPeriod(5)
            end
            assert(onCard("+150 rep"))
            P.cfg.showReputation=true
            local bar,repFill=P.UI.bar
            function P.UI:bar(x,y,w,h,progress,color,alpha)
                if y==380 and progress==.25 then repFill=color end
                return bar(self,x,y,w,h,progress,color,alpha)
            end
            P.refresh()
            P.UI.bar=bar
            checkRewards(true)
            local dividers=0
            for _,t in ipairs(P.window.ui.pools.tex) do
                if t.visible and t.width==1 and t.y==-71 then dividers=dividers+1 end
            end
            assert(dividers==4)
            assert(repFill=="674b99" and buttons["Standing 6"].rgb=="d6baff")
            assert(onCard("+150 rep") and buttons["+150 rep"].rgb=="d6baff")
            local original=C_Reputation.GetFactionDataByID
            C_Reputation.GetFactionDataByID=function(id)
                if id==890 then return {name="Silverwing Sentinels",reaction=8,currentStanding=42999} end
                return original(id)
            end
            P.refresh()
            checkRewards(true)
            assert(onCard("Standing 8") and onCard("+150 rep"))
            openHistory()
            assert(onCard("+150 rep"))
            C_Reputation.GetFactionDataByID=original
            P.refresh()
            assert(onCard("+150 rep") and buttons["+150 rep"].rgb=="d6baff")
            P.cfg.showReputation=false
            P.nav[1].action()
            assert(onCard("+150 rep"))
            local function marks()
                local counts={}
                for _,label in ipairs(P.window.profileUI.pools.text) do
                    if label.visible and (label.x==931 or label.x==1053) and (label.y==-10 or label.y==-40) then counts[#counts+1]=label.text end
                end
                return table.concat(counts,",")
            end
            assert(marks()=="13,8,0,20")
            bag[20560]=12
            P.refresh()
            assert(marks()=="12,8,0,20")
        end
        local rows=0
        if page==1 then
            assert(onCard("1,200") and onCard("600") and onCard("50%"))
            assert(onCard("3,000 / 12,000") and onCard("Win rate"))
            checkStatIcons(271,{Games="Battle",Wins="Check",["Win rate"]="Ranks"})
            checkStatIcons(463,{KB="Battle",HK="Players",Deaths="Close",Honor="Honor",["Rank points"]="Ranks"})
            for _,label in ipairs(P.window.ui.pools.text) do
                if label.visible and (label.text=="3,000 / 12,000" or label.text=="25.0%") then
                    assert(label.y==-380 and label.height==16)
                end
            end
            assert(onCard("22") and onCard("52%") and not onCard("Silverwing Sentinels") and onCard("Standing 6") and onCard("25.0%"))
        else
            assert(onCard("1,200") and onCard("50%"))
            checkRecords(183)
            assert(onCard("Queue") and onCard("Played") and onCard("Honor/h"))
            assert(onCard("Best for honor") and onCard("Best for rank points") and onCard("Warsong Gulch  •  350/h"))
            P.setting("Battle only")
            assert(onCard("Warsong Gulch  •  570/h"))
            P.setting("With queue")
        end
        for _,hit in ipairs(P.window.ui.pools.hits) do
            if hit.visible and (page==1 and (hit.width==228 or hit.width==229) or page==2 and hit.width==720) and hit.height==(page==1 and 202 or 58) then
                assert(hit.y==-(page==1 and 212 or 299+65*rows))
                rows=rows+1
            end
        end
        assert(rows==4)
    end
    do
        local f=P.window
        local function press(text)
            for _,b in ipairs(f.ui.pools.hits) do
                if b.visible and b.tip==text then b.action(); return end
            end
            for _,l in ipairs(f.ui.pools.text) do
                if l.visible and l.text==text then
                    for _,b in ipairs(f.ui.pools.hits) do
                        if b.visible and b.x==l.x and b.y==l.y and b.action then b.action(); return end
                    end
                end
            end
            error("Missing gear control "..text)
        end
        local original=P.d.team
        P.d.classToken="WARRIOR"
        local function banner(name)
            for _,b in ipairs(f.ui.pools.hits) do
                if b.visible and (((b.width==228 or b.width==229) and b.height==202) or (b.width==720 and b.height==58)) and b.tip:find(name,1,true)==1 then
                    b.action()
                    return
                end
            end
            error("Missing banner "..name)
        end
        local function hoverClass(i)
            local menu=f.classMenu
            local row=menu.ui.pools.hits[i]
            row.scripts.OnEnter(row,true)
            return menu.submenu
        end
        local function rank(n)
            local bar=f.rowSlider
            for i=0,bar.last do
                bar.scripts.OnValueChanged(bar,i)
                for _,l in ipairs(f.ui.pools.text) do
                    if l.visible and l.y==-115 and tostring(l.text):find("Rank "..n.."   •   ",1,true)==1 then return end
                end
            end
            error("Missing group "..n)
        end
        local function nav(n) P.nav[n].action() end
        for side=0,1 do
            P.d.team=side
            local factions={Frost={[0]=729,730},Pines={[0]=889,890},Basin={[0]=510,509},Isles={[0]=2798,2799}}
            local marks={Frost=20560,Basin=20559,Pines=20558,Isles=274895}
            local book=P.rewards.browser(side,factions,marks,{"Frost","Basin","Pines","Isles"})
            local seen={}
            for _,e in ipairs(book.honor) do
                assert(e.rank==0 and not e.tier and e.mark==marks[e.scene])
                seen[e.id]="honor"
            end
            for _,e in ipairs(book.ranked) do
                assert(e.rank>0 and not e.tier and not seen[e.id])
                seen[e.id]="rank"
            end
            for scene,groups in pairs(book.maps) do
                for _,r in ipairs(P.rewards.honor[factions[scene][side]]) do
                    assert(seen[r[1]]==(r[4]==0 and "honor" or "rank"))
                end
                for tier,items in pairs(groups) do
                    assert(tier>=5 and tier<=9)
                    for _,e in ipairs(items) do
                        assert(e.tier==tier and e.scene==scene and not e.rank and not seen[e.id])
                        seen[e.id]="map"
                    end
                end
            end
            for id in pairs(book.byID) do assert(seen[id]) end
            local setIDs={}
            for class,items in pairs(book.sets) do
                for _,e in ipairs(items) do
                    assert(e.class==class and e.base and e.seal and e.rank>0)
                    assert(seen[e.id]=="rank" and seen[e.base.id]=="honor" and not setIDs[e.id])
                    setIDs[e.id]=true
                end
            end
            for _,e in ipairs(book.ranked) do
                if e.class and e.base then assert(setIDs[e.id]) end
            end
            for page=1,2 do
                nav(page)
                for _,map in ipairs({"Warsong Gulch","Arathi Basin","Alterac Valley","Darkspear Islands"}) do
                    banner(map)
                    assert(not onCard("Preview HUD"))
                    assert(onCard("Statistics") and onCard(map) and onCard("Personal bests"))
                    checkRecords(408)
                    if map=="Warsong Gulch" then assert(onCard("600W   600L")) end
                    press("Match history")
                    assert(not onCard("Rewards") and not onCard("Friendly"))
                    press("Statistics")
                    press(page==1 and "Back to Overview" or "Back to Battlegrounds")
                end
            end
            nav(8)
            assert(not rawget(f,"search") and f.classButton.y-f.classButton.height==f.slotButton.y+10)
            assert(f.classButton.x==f.slotButton.x)
            local rail=f.sourceRail
            assert(rail:IsShown() and rail.width==232 and rail.x==204 and rail.y==0 and rail.height-rail.y==642)
            assert(onCard("All ranks") and onCard("Epic sets") and not onCard("Upgrades"))
            press("Honor & Ranks")
            assert(not onCard("Epic sets"))
            press("Honor & Ranks")
            local oldInstant=C_Item.GetItemInfoInstant
            C_Item.GetItemInfoInstant=function(id) return id,nil,nil,id%2==0 and "INVTYPE_SHOULDER" or "INVTYPE_HEAD" end
            press("Honor gear")
            assert(onCard("Head") or onCard("Shoulders"))
            press("Battlegrounds")
            assert(not onCard("Epic sets") and onCard("Alterac Valley"))
            press("Alterac Valley")
            assert(onCard("All rewards") and not onCard("Honor gear") and (onCard("Head") or onCard("Shoulders")))
            press("Quests")
            assert(onCard("Quest reward"))
            C_Item.GetItemInfoInstant=oldInstant
            assert(not onCard("All gear"))
            press("Honor & Ranks")
            press("All ranks")
            do
                local saved=P.rank
                local function checkHeader(level,status,tint)
                    P.rank=level
                    P.refresh()
                    rank(1)
                    assert(buttons[status] and buttons[status].visible,status)
                    for _,t in ipairs(f.ui.pools.tex) do
                        if t.visible and t.y==-115 and t.height==24 and t.drawOrder==-4 then
                            assert(t.tint==tint,status)
                            return
                        end
                    end
                    error("Missing rank background")
                end
                checkHeader(nil,"Rank unavailable","1c2d45")
                checkHeader(0,"Locked","1c2d45")
                checkHeader(1,"Current rank","49381f")
                checkHeader(2,"Earned","163e44")
                P.rank=saved
                P.refresh()
            end
            local tabard=side==1 and "Item #272694" or "Item #272449"
            press("Collapse Rank 1   •   Tabard")
            assert(P.d.collapsedGear["ranks:1"] and not onCard(tabard))
            nav(2)
            nav(8)
            assert(not onCard(tabard))
            press("Expand Rank 1   •   Tabard")
            assert(not P.d.collapsedGear["ranks:1"] and onCard(tabard))
            for n=1,14 do
                rank(n)
                local checked=0
                for _,icon in ipairs(f.ui.pools.hits) do
                    if icon.visible and icon.x==452 and (icon.height==38 or icon.height==50) then
                        local center=icon.y-icon.height/2
                        for _,pool in ipairs({f.ui.pools.text,f.ui.pools.item}) do
                            for _,part in ipairs(pool) do
                                if part.visible and part.x>=452 and math.abs(part.y-part.height/2-center)<31 then
                                    assert(part.y<=icon.y and part.y-part.height>=icon.y-icon.height,"Gear row exceeds icon bounds")
                                    checked=checked+1
                                end
                            end
                        end
                    end
                end
                assert(checked>0)
                assert(not onCard("No items match these filters."))
                if n==1 then assert(onCard(side==1 and "Item #272694" or "Item #272449")) end
                if n==2 then assert(onCard("5,250")) end
                if n==3 then assert(onCard("4,500") and onCard("10")) end
                if n==8 then
                    assert(onCard("5,700") and onCard("7,500") and onCard("Seal   |cffffd0801,200|r honor"))
                    local rare=side==1 and 272828 or 272579
                    local function checks()
                        local count=0
                        for _,t in ipairs(f.ui.pools.tex) do
                            if t.visible and t.drawOrder==3 and t.texturePath:find("Check.tga",1,true) then
                                count=count+1
                            end
                        end
                        return count
                    end
                    bankItems[rare]=1
                    P.refresh()
                    assert(onCard("Rare   |cff60e8c1Owned|r") and onCard("1,200") and checks()==1)
                    bag[275240]=1
                    P.refresh()
                    assert(onCard("Both items owned") and checks()==2)
                    bankItems[rare]=nil
                    P.refresh()
                    assert(onCard("4,500") and onCard("Seal   |cff60e8c1Owned|r") and checks()==1)
                    bag[275240]=nil
                    P.refresh()
                    assert(onCard("5,700") and checks()==0)
                end
                if n==13 then assert(onCard("11,650") and onCard("12,000")) end
                if n==14 then
                    assert(onCard("22,500") and onCard("20"))
                    local bar=f.rowSlider
                    bar.scripts.OnValueChanged(bar,0)
                    assert(bar:IsShown() and bar.first==0 and not onCard("Next"))
                    f.scripts.OnMouseWheel(f,-1)
                    assert(bar.first==1)
                    bar.scripts.OnValueChanged(bar,bar.last)
                    assert(bar.first==bar.last)
                    press("Collapse Rank 14   •   Epic weapons")
                    assert(P.d.collapsedGear["ranks:14"])
                    press("Expand Rank 14   •   Epic weapons")
                    bar.scripts.OnValueChanged(bar,0)
                    assert(bar.first==0)
                    rank(1)
                    assert(bar:IsShown() and bar.first==0)
                end
            end
            for i,name in ipairs({"All classes","Warrior","Hunter","Mage","Rogue","Priest","Druid","Warlock","Paladin","Shaman"}) do
                f.classButton.action()
                assert(f.classMenu:IsShown() and f.classMenu.ui.pools.hits.used>=10)
                P.refresh()
                local specs=({Priest={"Holy","Shadow"},Druid={"Balance","Feral","Restoration"},
                    Paladin={"Holy","Retribution"},Shaman={"Elemental","Enhancement","Restoration"}})[name] or {}
                local sub=hoverClass(i)
                assert(sub:IsShown()==(#specs>0))
                local arrow=false
                for _,t in ipairs(f.classMenu.ui.pools.tex) do
                    if t.visible and tostring(t.texturePath):match("Right%.tga$") and -t.y>=i*32 and -t.y<(i+1)*32 then arrow=true end
                end
                assert(arrow==(#specs>0))
                if #specs>0 then
                    assert(sub.ui.pools.hits.used==#specs)
                    for j,spec in ipairs(specs) do assert(sub.ui.pools.text[j].text==spec) end
                end
                f.classMenu.ui.pools.hits[i].action()
                assert(not f.classMenu:IsShown() and onCard(name))
                for _,n in ipairs({8,9,10,12,13}) do
                    rank(n)
                    assert(onCard(name) and not onCard("No items match these filters.") and P.d.classToken=="WARRIOR" and P.d.team==side)
                end
                press("Epic sets")
                assert(not onCard("No items match these filters."))
                if i==6 then
                    assert(onCard("Holy"))
                    f.rowSlider.scripts.OnValueChanged(f.rowSlider,f.rowSlider.last)
                    assert(onCard("Shadow"))
                end
                press("All ranks")
            end
            f.classButton.action()
            nav(8)
            assert(not f.classMenu:IsShown() and onCard("Shaman") and not onCard("My plan"))
            press("Reset all filters")
            assert(onCard("Warrior"))
            rank(8)
            press("Battlegrounds")
            press("Warsong Gulch")
            press("Friendly")
            press("Add to Favorites")
            local saved=P.d.favorites[1]
            nav(8)
            press("Favorites")
            assert(onCard("Item #"..saved))
            assert(onCard("Total") and onCard("Missing") and onCard("WSG"))
            assert(onCard("Item #"..saved))
            press("Remove from Favorites")
            assert(#P.d.favorites==0)
            press("Honor & Ranks")
            press("All ranks")
            rank(14)
            press("Add to Favorites")
            local weapon=P.d.favorites[1]
            press("Favorites")
            assert(onCard("Total") and onCard("Missing") and not onCard("All favorites"))
            assert(onCard("Item #"..weapon))
            local oldPrices,oldHonor=P.d.gearPrices,P.d.honor
            P.d.gearPrices={
                [weapon]={honor=2500,mark=20558,marks=9},
                [saved]={honor=750,mark=20560,marks=3}
            }
            P.d.honor=250
            table.insert(P.d.favorites,saved)
            P.refresh()
            local function cell(x,y)
                for _,l in ipairs(f.ui.pools.text) do
                    if l.visible and l.x==452+x and l.y==-y then return tostring(l.text) end
                end
            end
            assert(onCard("Item #"..saved))
            assert(onCard("2 starred items"))
            assert(cell(84,78)=="3,250" and cell(84,106)=="3,000")
            assert(cell(192,78)=="12" and cell(192,106)=="9")
            assert(cell(288,78)=="3" and cell(504,106)=="9")
            assert(cell(396,78)=="—" and cell(396,106)=="—")
            local covered=false
            for _,hit in ipairs(f.ui.pools.hits) do
                if hit.visible and hit.x==452+288 and hit.y==-106 then
                    covered=hit.tip=="You have enough Alterac Valley marks."
                end
            end
            assert(covered)
            P.d.honor=nil
            P.refresh()
            assert(cell(84,106)=="?")
            table.remove(P.d.favorites)
            P.d.gearPrices,P.d.honor=oldPrices,oldHonor
            P.refresh()
            press("Remove from Favorites")
            assert(#P.d.favorites==0 and onCard("Star items in Gear to save them here."))
            nav(8)
            press("Epic sets")
            local oldInfo,oldSlot=C_Item.GetItemInfo,C_Item.GetItemInfoInstant
            C_Item.GetItemInfo=function(id) if id==saved then return "Sentinel Cap","item:"..id,3 end end
            C_Item.GetItemInfoInstant=function(id) if id==saved then return id,nil,nil,"INVTYPE_HEAD" end end
            f.classButton.action()
            local sub=hoverClass(7)
            assert(sub:IsShown() and onCard("Warrior"))
            hoverClass(2)
            assert(not sub:IsShown())
            hoverClass(6)
            assert(sub:IsShown() and sub.ui.pools.hits.used==2 and onCard("Warrior"))
            sub.IsMouseOver=const(true)
            f.classMenu.scripts.OnEvent(f.classMenu)
            assert(f.classMenu:IsShown())
            sub.IsMouseOver=nil
            sub.ui.pools.hits[2].action()
            assert(onCard("Priest") and onCard("Shadow") and not f.classMenu:IsShown())
            local holy,shadow=side==1 and 273421 or 273434,side==1 and 272818 or 272575
            assert(not onCard("Item #"..holy) and not onCard("Usable items"))
            f.classButton.action()
            f.classMenu.ui.pools.hits[6].action()
            assert(onCard("All specs") and onCard("Item #"..holy))
            f.classButton.action()
            hoverClass(6).ui.pools.hits[2].action()
            assert(onCard("Shadow") and not onCard("Item #"..holy))
            P.d.gearFilters.onlyUsable=false
            nav(8)
            press("Epic sets")
            assert(onCard("Shadow") and not onCard("Item #"..holy))
            assert(onCard("Item #"..shadow))
            f.classButton.action()
            f.classMenu.ui.pools.hits[7].action()
            assert(not f.classMenu:IsShown() and onCard("Druid"))
            C_Item.GetItemInfoInstant=function(id) return id,nil,nil,"INVTYPE_CHEST",nil,4,4 end
            press("Battlegrounds")
            press("Warsong Gulch")
            assert(not onCard("Sentinel Cap"))
            f.classButton.action()
            f.classMenu.ui.pools.hits[1].action()
            assert(onCard("All classes") and onCard("Sentinel Cap"))
            f.classButton.action()
            f.classMenu.ui.pools.hits[7].action()
            assert(not onCard("Sentinel Cap"))
            C_Item.GetItemInfoInstant=function(id) if id==saved then return id,nil,nil,"INVTYPE_HEAD",nil,4,2 end end
            P.refresh()
            assert(onCard("Sentinel Cap") and not onCard("Owned"))
            bag[saved]=1
            P.refresh()
            assert(onCard("Owned"))
            bag[saved],bankItems[saved]=nil,1
            P.refresh()
            assert(onCard("Owned"))
            bankItems[saved]=nil
            P.refresh()
            assert(not onCard("Owned"))
            C_Item.GetItemInfo=oldInfo
            P.refresh()
            assert(onCard("Warsong Gulch") and onCard("Item #"..saved))
            f.slotButton.action()
            assert(f.slotMenu:IsShown())
            f.slotMenu.ui.pools.hits[2].action()
            assert(onCard("Head") and onCard("Warsong Gulch") and onCard("Item #"..saved))
            press("Honor & Ranks")
            press("All ranks")
            assert(onCard("Head") and onCard("No items match these filters."))
            press("Battlegrounds")
            press("Warsong Gulch")
            assert(onCard("Head") and onCard("Item #"..saved))
            press("Battlegrounds")
            assert(onCard("Head"))
            press("Reset all filters")
            assert(onCard("All slots") and onCard("Warrior"))
            press("Honor & Ranks")
            press("All ranks")

            local previousHonor,previousRank=P.d.honor,P.rank
            P.d.honor=0
            rank(14)
            assert(onCard("22,500 short"))
            press("Affordable")
            assert(onCard("No items match these filters."))
            press("Epic sets")
            assert(onCard("No items match these filters."))
            local wrist=side==1 and 272828 or 272579
            bag[wrist],bag[275240]=1,1
            P.refresh()
            assert(onCard("Both items owned") and onCard("Rare   |cff60e8c1Owned|r") and onCard("Seal   |cff60e8c1Owned|r"))
            bag[wrist],bag[275240]=nil,nil
            P.refresh()
            assert(onCard("No items match these filters."))
            press("All ranks")
            press("Affordable")
            P.rank=0
            press("Unlocked")
            assert(onCard("No items match these filters."))
            P.d.honor,P.rank=previousHonor,previousRank
            press("Reset all filters")
            C_Item.GetItemInfoInstant=oldSlot
            nav(2)
        end
        local upgrade={base={id=123,honor=4500,marks=10,mark=20559},seal={456,8,1200}}
        local totals=P.rewards.favoriteTotals({},{upgrade,{honor=500,marks=6,mark=20560},{id=99},{quest=true}})
        assert(totals.honor==6200 and totals.marks==16 and totals.byMark[20559]==10 and totals.byMark[20560]==6 and totals.unknown==1)
        local full=P.rewards.cost({},upgrade)
        assert(full.honor==5700 and full.marks==10)
        do
            local rewards=P.rewards
            local alt={equipped={[9]="item:123"}}
            local discounted=rewards.cost(alt,upgrade)
            assert(discounted.honor==1200 and discounted.marks==0 and not discounted.mark)
            bag[456]=1
            local sealOnly=rewards.cost(P.d,upgrade)
            assert(sealOnly.honor==4500 and sealOnly.marks==10 and sealOnly.mark==20559)
            assert(rewards.cost(alt,upgrade).honor==1200)
            local other={base={id=124,honor=7500,marks=10,mark=20558},seal=upgrade.seal}
            bankItems[123]=1
            local both=rewards.cost(P.d,upgrade)
            assert(both.honor==0 and both.marks==0 and both.money==0)
            local shared=rewards.favoriteTotals(P.d,{upgrade,other})
            assert(shared.honor==8700 and shared.marks==10 and shared.byMark[20558]==10)
            bag[456]=2
            assert(rewards.favoriteTotals(P.d,{upgrade,other}).honor==7500)
            bag[456],bankItems[123]=nil,nil
        end
        P.d.team=original
        GetMerchantNumItems=const(2)
        GetMerchantItemID=function(i) return i==1 and 20071 or 20041 end
        C_MerchantFrame={GetItemInfo=function(i) return {price=i==1 and 12345 or 0,hasExtendedCost=i==2} end}
        GetMerchantItemCostInfo=const(2)
        GetMerchantItemCostItem=function(i,j)
            if j==1 then return nil,300,"currency:1792" end
            return nil,4,"item:20559"
        end
        event("MERCHANT_SHOW")
        assert(P.d.gearPrices[20071].money==12345 and P.d.gearPrices[20041].marks==4)
        nav(8)
        press("Battlegrounds")
        press("Arathi Basin")
        press("Friendly")
        assert(onCard("1g 23s 45c"))
        press("Honored")
        assert(onCard("300") and onCard("4"))
        assert(not onCard("Honor gear"))
        nav(8)
        press("Honor gear")
        assert(onCard("6,350") and onCard("9,350") and onCard("10"))
        GetMerchantItemID=function(i) return i==1 and 272694 or 275240 end
        GetMerchantItemCostInfo=const(1)
        event("MERCHANT_UPDATE")
        nav(8)
        rank(1)
        assert(onCard("1g 23s 45c"))
        rank(8)
        assert(onCard("4,800") and onCard("Seal   |cffffd080300|r honor"))
        nav(2)
        GetMerchantNumItems,GetMerchantItemID,C_MerchantFrame,GetMerchantItemCostInfo,GetMerchantItemCostItem=nil,nil,nil,nil,nil
    end
    event("PLAYER_LOGOUT")
    assert(P.d.mapStats.All.games==1672 and P.d.mapStats.Frost.marks==12)
    assert(P.d.mapStats.Pines.rep[1]=="Silverwing Sentinels")
    GetStatistic=function() return "--" end
    P.refresh()
    assert(scans==1 and not onCard("1,200") and onCard("—"))
    for _,l in ipairs(P.window.ui.pools.text) do
        if l.visible then assert(not l.text:lower():find("logged") and not l.text:find("Recorded")) end
    end
    GetStatisticsCategoryList,GetCategoryNumAchievements,GetAchievementInfo,GetStatistic,C_Reputation=nil,nil,nil,nil,nil
    P.nav[11].scripts.OnClick(P.nav[11],"LeftButton")
end
-- A second battle provides real item-shaped mock data and a full roster.
local link="|cff0070dd|Hitem:456:9|h[Test Cap]|h|r"
local inventory={
    GetItemInfo=function(id) return "Test gear","item:"..id,3 end,
    GetItemIconByID=function(id) return id+9000 end,
}
for k,v in pairs(inventory) do C_Item[k]=v end
function GetInventoryItemID(unit,slot) if slot==1 then return 456 end end
function GetInventoryItemLink(unit,slot) if slot==1 then return link end end
function GameTooltip:SetInventoryItem(unit,slot) self.slot=slot end
function GameTooltip:SetHyperlink(value) self.link=value end
function GameTooltip:SetOwner(owner,anchor)
    assert(anchor=="ANCHOR_CURSOR","Tooltip must follow the pointer")
    self.owner=owner
end
function GameTooltip:IsOwned(owner) return self.owner==owner end
function GameTooltip:Hide() self.owner=false end
local function checkTooltip(h)
    h.scripts.OnEnter(h)
    assert(GameTooltip:IsOwned(h))
    h.scripts.OnLeave(h)
    assert(not GameTooltip:IsOwned(h))
end
checkTooltip(P.minimap)
C_PvP.GetPostMatchItemRewards=function() return {{link="item:777",quantity=2}} end
GetNumBattlefieldScores=const(20)
C_PvP.GetScoreInfo=function(i)
    return {name="Test"..i,killingBlows=2,honorableKills=18,deaths=3,damageDone=i*50,healingDone=44,honorGained=110}
end
bg=true; now=now+10; event("PLAYER_ENTERING_WORLD")
row.stats={{name="Flags Captured",pvpStatValue=2},{name="Flags Returned",pvpStatValue=0},
    {name=secret,pvpStatValue=100},{name="Hidden",pvpStatValue=secret}}
event("CHAT_MSG_BG_SYSTEM_ALLIANCE","A captured flag")
now=now+90; event("PVP_MATCH_COMPLETE",0,90)
row.stats=nil
local last=P.d.matches[3]
assert(last.objectives["Flags Captured"]==2 and last.objectives["Flags Returned"]==0 and not last.objectives.Hidden)
assert(last.links[1]==link and last.gear[1]==456 and last.items[1].id==777)
local function visit(i)
    if i==3 then openHistory(); return end
    local nav=P.nav[i]; nav.scripts.OnClick(nav,"LeftButton")
end
local function hoverFirstItem(skip)
    local hits=P.window.ui.pools.hits
    for i=1,hits.used do
        local h=hits[i]
        if type(rawget(h,"tip"))=="function" and skip then skip=false
        elseif type(rawget(h,"tip"))=="function" then
            checkTooltip(h)
            return h
        end
    end
    error("Expected an item tooltip")
end
openHistory()
local function openLatest()
    for _,b in ipairs(P.window.ui.pools.hits) do
        if b.visible and b.tip=="Open the full scoreboard and equipment" then b.action(); return end
    end
    error("Missing battle")
end
openLatest()
do
    assert(buttons["Flags Captured  2   •   Flags Returned  0"].visible)
    P.setting("Toggle match timeline")
    assert(buttons["A captured flag"].visible and buttons["Close timeline"].visible)
    P.setting("Toggle match timeline")
    for _,l in ipairs(P.window.ui.pools.text) do assert(not l.visible or l.text~="A captured flag") end
    local header,sidebar
    for _,label in ipairs(P.window.ui.pools.text) do
        if label.visible and label.align=="CENTER" and label.font==11 and
            (label.text=="Win" or label.text=="Loss" or label.text=="Partial" or label.text=="Unknown") then
            if label.y==-119 and label.height==16 then header=true end
            if label.height==24 then sidebar=true end
        end
    end
    assert(header and sidebar)
    local icon=hoverFirstItem()
    assert(GameTooltip.link==link)
    local shift,inserted=false,nil
    IsShiftKeyDown=function() return shift end
    ChatEdit_InsertLink=function(value) inserted=value end
    icon.scripts.OnClick(icon,"LeftButton")
    shift=true
    icon.scripts.OnClick(icon,"RightButton")
    assert(not inserted)
    icon.scripts.OnClick(icon,"LeftButton")
    assert(inserted==link)
    IsShiftKeyDown,ChatEdit_InsertLink=nil,nil
end
local hits=P.window.ui.pools.hits
for i=1,hits.used do
    local h=hits[i]
    if type(h.tip)=="string" and h.tip:find("Total damage dealt") then h.scripts.OnClick(h,"LeftButton"); break end
end
local function firstPlayer()
    for _,l in ipairs(P.window.ui.pools.text) do
        if l.visible and l.text:match("^Test%d+$") then return l.text end
    end
end
assert(firstPlayer()=="Test1" and last.rows[1].name=="Test1")
do
    local expected={Test1="f2f6ff",["2"]="ff994d",["18"]="60e8c1",["3"]="ff8995",
        ["50"]="83bfff",["44"]="60e8c1",["110"]="ffd080"}
    for _,l in ipairs(P.window.ui.pools.text) do
        if l.visible and l.y==buttons.Test1.y and expected[l.text] then
            assert(l.rgb==expected[l.text],l.text)
            expected[l.text]=nil
        end
    end
    assert(not next(expected))
end
for i=1,20 do P.window.scripts.OnMouseWheel(P.window,-1) end
hoverFirstItem(true)
assert(GameTooltip.link=="item:777")
do
    local f=P.window
    local function press(title)
        for _,l in ipairs(f.ui.pools.text) do
            if l.visible and l.text==title then
                for _,b in ipairs(f.ui.pools.hits) do
                    if b.visible and b.action and b.y==l.y and b.x<=l.x and b.x+b.width>=l.x+l.width then b.action(); return end
                end
            end
        end
        error("Missing "..title)
    end
    press("Back to history")
    assert(buttons["Match history"].visible)
    press("Victories")
    openLatest()
    press("Back to history")
    press("All results")
end
visit(11)
assert(P.window.ui.pools.item[1].visible==false)
-- Queue HUD: independent currency/rank progress, delayed updates and rates.
bg=false
P.tick()
local rank={renownLevel=6,renownReputationEarned=225,renownLevelThreshold=1650}
C_MajorFactions={GetMajorFactionData=const(rank)}
local balance=0
C_CurrencyInfo.GetCurrencyInfo=function(id) return {quantity=id==1792 and points or balance} end
GetBattlefieldStatus=function(i) if i==1 then return "confirm","Alterac Valley" end end
local function announcementCount()
    local count=0
    for _,l in ipairs(P.hud.ui.pools.text) do
        if l.visible and l.x==319 and l.text:match("^%d+s$") then count=count+1 end
    end
    return count
end
points=4876
cmd("session")
assert(P.earned==0 and P.earnedRP==0)
cmd("live") -- Dismiss the previous match before checking queue content.
do
    local currency=C_CurrencyInfo.GetCurrencyInfo
    C_CurrencyInfo.GetCurrencyInfo=function(id)
        if id==3468 then return {quantity=balance,quantityEarnedThisWeek=1200,maxWeeklyQuantity=4000} end
        return currency(id)
    end
    event("CURRENCY_DISPLAY_UPDATE")
    P.refresh()
    assert(buttons["Weekly RP 1,200 / 4,000"].visible and P.window.rankInfo.tip:find("2,800 remaining",1,true))
    C_CurrencyInfo.GetCurrencyInfo=currency
    event("CURRENCY_DISPLAY_UPDATE")
    P.refresh()
    assert(not P.window.rankInfo.tip:find("Weekly RP",1,true))
    P.render()
end
assert(P.hud.h==84 and shown("13.6%") and not shown("To rank 7   13.6%"))
do
    assert(shown("225 / 1,650"))
    local amount,pct=buttons["225 / 1,650"],buttons["13.6%"]
    assert(amount.height==16 and pct.height==16 and amount.y==-7 and pct.y==amount.y)
    assert(amount.x+amount.width==pct.x and pct.x+pct.width<335)
    local rank,step,threshold=P.rank,P.step,P.threshold
    P.rank,P.step,P.threshold=14,nil,nil
    P.render()
    assert(shown("Maximum") and shown("100.0%"))
    P.rank=6
    P.render()
    assert(shown("Unavailable") and not shown("100.0%"))
    P.rank,P.step,P.threshold=rank,step,threshold
    P.render()
end
for _,hit in ipairs(P.hud.ui.pools.hits) do
    assert(not hit.visible or hit.tip~="Expand or collapse")
end
now=now+1800
points=points+600
rank.renownReputationEarned=325
P.tick()

assert(shown("Rank 6") and shown("19.7%") and shown("5,476"))
assert(shown("12") and shown("8") and shown("0") and shown("20"))
do
    local marks=0
    for _,hit in ipairs(P.hud.ui.pools.hits) do
        if hit.visible and hit.y==-34 and hit.width==20 then
            assert(hit.x==108+marks*62)
            marks=marks+1
        end
    end
    assert(marks==4)
end
assert(P.hud.h==122 and shown("Enter now") and not shown("Final blows") and not shown("0W   0L    —") and not shown("0W   1L    0%"))
assert(shown("+600") and shown("1,200/h") and shown("+100") and shown("200/h"))
assert(buttons["Enter now"].x+buttons["Enter now"].width==buttons["200/h"].x+buttons["200/h"].width)
do
    local aligned=0
    for _,label in ipairs(P.hud.ui.pools.text) do
        if label.visible and (label.text=="+600" or label.text=="5,476") then
            assert(label.x==34)
            if label.text=="+600" then assert(label.height==26) end
            aligned=aligned+1
        end
    end
    assert(aligned==2)
end
assert(buttons["1,200/h"].rgb=="a9bcd4" and buttons["200/h"].rgb=="a9bcd4")
points=points-1200
balance=100
P.tick()
assert(P.earned==600 and P.earnedRP==100)
rank.renownLevel=7
P.tick()
rank.renownReputationEarned=50
P.tick()
assert(P.earnedRP==1475)
cmd("session")
assert(P.earned==0 and P.earnedRP==0)
balance=155
P.tick()
assert(P.earnedRP==55)
-- A cached zero row, then the server refreshes only the indexed roster.
local requests=0
function RequestBattlefieldScoreData() requests=requests+1 end
row.damageDone,row.healingDone,row.honorGained=0,0,0
local mine={guid="ID",faction=1,damageDone=0,healingDone=0,deaths=0}
-- Scoreboard ranks must not depend on the separate personal rank tracker.
mine.classToken,mine.roleAssigned,mine.honorLevel="PRIEST",128,P.rank==14 and 13 or 14
local enemy={classToken="MAGE",honorLevel=11,roleAssigned=secret,guid="OTHER",name="Player",faction=0,damageDone=999999}
GetNumBattlefieldScores=const(2)
C_PvP.GetScoreInfo=function(i) return i==1 and enemy or mine end
bg=true
now=now+10
P.tick()
local active=P.d.live
do
    local function hit(ui,tip)
        for _,b in ipairs(ui.pools.hits) do
            if b.visible and b.tip==tip then return b.action end
        end
    end
    hit(P.hud.ui,"Team composition")()
    local f=P.teams
    local function has(text)
        for _,l in ipairs(f.ui.pools.text) do
            if l.visible and l.text==text then return true end
        end
    end
    local function click(title)
        local label=buttons[title]
        for _,b in ipairs(f.ui.pools.hits) do
            if b.visible and b.x==label.x and b.y==label.y then return b.action() end
        end
        error(title)
    end
    local function checkCenter(mid)
        assert(has("Team composition") and has(active.map))
        for _,name in ipairs({"Mage","Warlock"}) do
            local label=buttons[name]
            assert(label.align=="CENTER")
            local center=label.x+label.width/2
            local half=label:GetStringWidth()/2
            local icon
            for _,t in ipairs(f.ui.pools.tex) do
                if t.visible and t.width==18 and t.y-9==label.y-label.height/2 then icon=t end
            end
            assert(icon and center-half-icon.x-icon.width==5)
            assert((icon.x+center+half)/2==mid)
        end
    end
    local function reopen()
        hit(f.ui,"Close")()
        hit(P.hud.ui,"Team composition")()
    end
    checkCenter(520)
    -- Simulate loading a saved view that differs from the current frame.
    P.db.settings.teamOverview=true
    reopen()
    assert(f.width==380 and has("Full roster"))
    click("Full roster")
    assert(P.db.settings.teamOverview==false)
    reopen()
    assert(f.width==1040 and has("Overview"))
    assert(f:IsShown() and has("Priest (1)") and has("Mage (1)") and has("YOU"))
    assert(has("11") and has("Rank") and has("1 / 10") and not has("Performance") and not has("Dmg"))
    local function checkRowRank(nameX,rankX,rank)
        local y
        for _,label in ipairs(f.ui.pools.text) do
            if label.visible and label.x==nameX and label.text=="Player" then y=label.y end
        end
        for _,label in ipairs(f.ui.pools.text) do
            if label.visible and label.x==rankX and label.y==y and label.text==tostring(rank) then return end
        end
        error("Missing rank on player row: "..rank)
    end
    checkRowRank(33,329,mine.honorLevel)
    checkRowRank(698,994,11)
    hit(f.ui,"Filter by Mage")()
    assert(not has("YOU") and has("Mage (1)") and has("No Mage players reported"))
    hit(f.ui,"Clear class filter")()
    hit(f.ui,"Collapse Priest")()
    assert(not has("YOU") and has("Priest (1)"))
    hit(f.ui,"Expand Priest")()
    assert(has("YOU") and not has("Role") and not has("Healer") and has("+1"))
    click("Collapse all")
    assert(not has("YOU") and not has("11"))
    click("Expand all")
    assert(has("YOU") and has("11"))
    local rows=P.teamRows
    P.teamRows={rows[1],{side=0,name="Second",class="HUNTER",rank=6},
        {side=0,name="Unknown",class="MAGE"},rows[2]}
    P.render()
    assert(has("Avg rank 8.5") and has("Avg rank "..mine.honorLevel..".0"))
    hit(f.ui,"Filter by Mage")()
    assert(has("Avg rank 8.5"))
    hit(f.ui,"Clear class filter")()
    P.teamRows={rows[2]}
    P.render()
    assert(not has("+1") and not has("-1") and has("Awaiting Horde roster") and not has("0 players") and has("—") and has("0"))
    click("Overview")
    assert(P.db.settings.teamOverview==true)
    reopen()
    checkCenter(190)
    assert(has("Avg rank —") and has("Avg rank "..mine.honorLevel..".0"))
    assert(f.width==380 and has("Full roster") and not has("YOU") and has("1 / 10"))
    P.teamRows={}
    P.render()
    assert(not has("0") and not has("1 / 10"))
    P.teamRows={{side=1,name="Missing class"}}
    P.render()
    assert(has("1 / 10") and not has("0"))
    P.teamRows={rows[1],rows[2],{side=1,name="Missing class"}}
    P.render()
    assert(not has("+1") and not has("-1"))
    P.teamRows=rows
    P.render()
    assert(has("+1") and has("-1"))
    hit(f.ui,"Filter by Priest")()
    assert(P.db.settings.teamOverview==false)
    reopen()
    assert(f.width==1040 and has("YOU") and not has("Mage (1)"))
    hit(f.ui,"Show all classes")()
    assert(P.db.settings.teamClassFilter==nil)
    P.teamRows={}
    for side=0,1 do
        for _,class in ipairs({"WARRIOR","HUNTER","MAGE"}) do
            local n=class=="HUNTER" and (side==1 and 3 or 6) or 1
            for i=1,n do table.insert(P.teamRows,{side=side,class=class,name=class..i}) end
        end
    end
    P.render()
    local function headingY(x,title)
        for _,l in ipairs(f.ui.pools.text) do
            if l.visible and l.x==x and l.text==title then return l.y end
        end
        error(title)
    end
    assert(has("+3") and buttons["+3"].x==574 and buttons["+3"].rgb=="ff8995")
    assert(has("-3") and buttons["-3"].x==402 and buttons["-3"].rgb=="83bfff")
    assert(buttons["-3"].y==buttons["+3"].y)
    assert(not has("+0") and not has("-0") and not has("Rank"))
    for _,x in ipairs({56,721}) do
        local n=x==56 and 3 or 6
        local y=headingY(x,"Hunter ("..n..")")
        assert(math.abs(y-headingY(x,"Warrior (1)"))==44)
        assert(math.abs(y-headingY(x,"Mage (1)"))==(n+1)*22)
    end
    local widths={}
    for _,t in ipairs(f.ui.pools.tex) do
        if t.visible and t.height==6 and t.drawOrder==-1 then widths[#widths+1]=t.width end
    end
    assert(#widths==6 and widths[3]==3*widths[1] and widths[4]==2*widths[3])
    hit(f.ui,"Filter by Hunter")()
    assert(P.db.settings.teamClassFilter=="HUNTER")
    reopen()
    assert(has("Hunter (3)") and has("Hunter (6)") and not has("MAGE1") and has("8 / 10"))
    hit(f.ui,"Clear class filter")()
    assert(P.db.settings.teamClassFilter==nil)
    reopen()
    assert(has("MAGE1") and has("Hunter (3)"))
    P.teamRows={{side=1,name="A",class="MAGE"},{side=1,name="B",class="MAGE"},{side=0,name="C",class="ROGUE"}}
    P.render()
    assert(has("+2") and buttons["+2"].x==402 and buttons["+2"].rgb=="83bfff")
    assert(has("-2") and buttons["-2"].x==574 and buttons["-2"].rgb=="ff8995")
    assert(buttons["+2"].y==buttons["-2"].y)
    P.teamRows={
        {side=1,name="Сноу Феникс",class="DRUID",role=0,damage=100,healing=9000},
        {side=1,name="Test ~ Tank",class="WARRIOR",spec="Protection",damage=15000,healing=0},
        {side=0,name="New Player",class="SHAMAN",damage=0,healing=0},
        {side=0,name="Caster",class="PRIEST",damage=8000,healing=300},
        {side=0,name="Hidden",class="PALADIN",healing=10000},
    }
    P.render()
    assert(has("Warrior (1)") and has("Druid (1)") and not has("Tanks"))
    local found,tilde
    for _,l in ipairs(f.ui.pools.text) do
        if l.visible and l.text=="Test ~ Tank" then tilde=l.fontPath end
        if l.visible and l.text=="Сноу Феникс" then found=l.fontPath end
    end
    assert(found=="Fonts\\ARIALN.TTF" and tilde==found)
    P.teamRows={}
    for i=1,80 do
        table.insert(P.teamRows,{side=i%2,name=string.format("Test%02d",i),class="MAGE",role="DAMAGER"})
    end
    P.render()
    for _,l in ipairs(f.ui.pools.text) do
        if l.visible then assert(l.fontPath~="Fonts\\ARIALN.TTF") end
    end
    local left,right=unpack(f.panes)
    assert(not has("+0") and not has("+1"))
    assert(has("40") and left.rowSlider:IsShown() and right.rowSlider:IsShown() and not has("Test80"))
    assert(f.height+left.y-left.rowSlider.length==10)
    right.IsMouseOver=const(true)
    f.scripts.OnMouseWheel(f,-10)
    assert(has("Test80") and has("Test01") and not has("Test79"))
    left.rowSlider.scripts.OnValueChanged(left.rowSlider,30)
    assert(has("Test79") and has("Test80"))
    click("Overview")
    assert(not left:IsShown() and not right:IsShown() and not has("Test79"))
    click("Full roster")
    assert(left:IsShown() and right:IsShown() and has("Test79"))
    rows[2].damage,rows[2].healing=10000,0
    P.teamRows=rows
    P.render()
    assert(has("Priest (1)") and not has("Priest *"))
    assert(has("YOU") and not left.rowSlider:IsShown() and not right.rowSlider:IsShown())
    hit(f.ui,"Close")()
    assert(not f:IsShown())
    hit(P.hud.ui,"Team composition")()
end
assert(requests==1 and active.damageDone==0 and active.horde==1 and active.alliance==1)
now=now+4; P.tick()
assert(requests==1)
now=now+1; P.tick()
assert(requests==2)
mine.damageDone,mine.healingDone,mine.honorGained=3245,421,19
mine.killingBlows,mine.honorableKills,mine.deaths=2,10,1
mine.stats={{pvpStatValue=0},{pvpStatValue=3}}
mine.honorLevel=nil
enemy.honorLevel=12
event("UPDATE_BATTLEFIELD_SCORE")
assert(P.teamRows[1].rank==12)
assert(requests==2 and active.damageDone==3245 and active.healingDone==421 and active.honorGained==19)
assert(active.killingBlows==2 and active.honorableKills==10 and active.deaths==1)
assert(active.stats[2]==3 and not shown("Damage") and not shown("Objective 2"))
row.damageDone=4000
mine.guid=nil; mine.name="Player"; mine.healingDone=800
event("UPDATE_BATTLEFIELD_SCORE")
assert(active.damageDone==4000 and active.healingDone==800)
local reads=P.metrics.rosters
now=now+5; P.tick()
assert(P.metrics.rosters==reads)
now=now+2; P.tick()
assert(P.metrics.rosters==reads+1)
P.view=1
P.render()
assert(shown("+0") and shown("0/h") and not shown("+19"))
points=points+60
balance=balance+30
now=now+48; P.tick()
assert(shown("+60") and not shown("+30") and shown("3,600/h") and not shown("1,800/h"))
assert(not shown("Damage"))
assert(shown("AFK est. 04:00") and not shown("01:00"))
do
    local oldTime,oldAuras=GetTime,C_UnitAuras
    GetTime=function() return 100 end
    C_UnitAuras={GetPlayerAuraBySpellID=function(id)
        if id==43681 then return {expirationTime=175} end
    end}
    P.tick()
    assert(shown("PvP! 01:15") and not shown("AFK est. 04:00"))
    event("PLAYER_STARTED_MOVING")
    assert(shown("PvP! 01:15"))
    GetTime,C_UnitAuras=oldTime,oldAuras
    P.tick()
end
assert(P.hud.h==115 and shown("Battle Alerts") and shown("01:00") and not shown("In battle    01:00"))
active.bars="2 / 1"
P.render()
assert(P.hud.h==115 and shown("Battle Alerts") and shown(active.bars))
local function headerGeometry()
    local positions={}
    for _,key in ipairs({"text","tex","hits"}) do
        for _,v in ipairs(P.hud.ui.pools[key]) do
            if v.visible and v.y>-74 and not (key=="text" and v.y==-28) then
                positions[#positions+1]=table.concat({key,v.x,v.y,v.width,v.height,rawget(v,"font") or 0},",")
            end
        end
    end
    return table.concat(positions,";")
end
local function checkFold()
    local folded=headerGeometry()
    P.view=3; P.render()
    assert(P.hud.h>74 and headerGeometry()==folded)
    P.view=1; P.render()
    assert(headerGeometry()==folded)
end
checkFold()
active.bars=nil
P.render()
checkFold()
P.view=3
P.tick()
assert(not shown("Last score update") and shown("01:00") and shown("+60") and not shown("Rank points") and not shown("+30"))
event("PVP_MATCH_COMPLETE",1,90)
P.render()
assert(shown("Damage") and shown("Healing") and not shown("Net honor / RP") and not P.teams:IsShown())
now=now+8
local oldSummary=P.analytics.summary(5)
mine.damageDone=5210
event("UPDATE_BATTLEFIELD_SCORE")
assert(P.completed.damageDone==5210 and #P.d.matches==4)
assert(P.analytics.summary(5)~=oldSummary and P.analytics.summary(5).best.damageDone==P.completed)
local unchanged=P.analytics.summary(5)
event("UPDATE_BATTLEFIELD_SCORE")
assert(P.analytics.summary(5)==unchanged)
local old=requests
bg=false; P.tick()
assert(requests==old)
-- The scoreboard has closed and the session already earned RP before entry.
assert(not P.completed and P.summary==active and active.rp==30)
assert(active.observedHonor==60 and active.matchHonor==19 and shown("+19"))
cmd("export")
assert(P.copy.edit.text:find("honorSource,observedHonor",1,true))
assert(P.copy.edit.text:find(",19,30,90,0,,scoreboard,60",1,true))
P.copy:Hide()
cmd("live")
assert(not P.summary)
rank.renownReputationEarned=200
event("CURRENCY_DISPLAY_UPDATE")
assert(active.rp==150 and not P.summary and P.analytics.summary(5)~=unchanged)
assert(P.d.matches[4].rp==150 and P.earnedRP==150)
balance=305
P.tick()
assert(active.rp==150 and P.earnedRP==205)
now=now+36
balance=325
P.tick()
assert(not P.summary and active.rp==150)
-- Timer arriving during load, resync, start and late entry.
local elapsed=0
C_PvP.GetActiveMatchDuration=function() return elapsed end
-- Already inside before the first warning. Time spent loading must not
-- become extra countdown time or trigger an early switch to elapsed.
local opened=now-14
GetBattlefieldInstanceRunTime=function() return (now-opened)*1000 end
C_PvP.HasMatchStarted=const(false)
elapsed=14
bg=true; P.tick()
for view=1,3 do
    P.view=view; P.render()
    assert(shown("Est. 01:46") and P.d.live.duration==0)
end
now=now+46; elapsed=60; P.tick()
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","The Battle for Arathi Basin will begin in 1 minute.")
assert(shown("01:00") and not P.d.live.estimatedStart and shown("60s start warning"))
now=now+30; elapsed=90; P.tick()
assert(shown("00:30"))
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","The Battle for Arathi Basin will begin in 30 seconds.")
now=now+27; P.tick()
assert(shown("00:03"))
elapsed=0
event("PLAYER_STARTED_MOVING")
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","The Battle for Arathi Basin has begun!")
assert(shown("00:00") and not P.d.live.startsAt)
now=now+4; P.tick()
assert(shown("00:04"))
bg=false; P.tick()
C_PvP.HasMatchStarted=nil
GetBattlefieldInstanceRunTime=nil
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","1 minute until the battle for Alterac Valley begins.")
now=now+8; bg=true; P.tick()
assert(shown("00:52"))
bg=false; P.tick()
elapsed=7; bg=true; P.tick()
assert(shown("00:07"))
event("START_TIMER",0,45)
now=now+2; P.tick()
assert(shown("00:43"))
bg=false; P.tick()
elapsed=0
event("START_TIMER",0,90)
now=now+5
bg=true; P.tick()
P.view=1; P.render()
assert(shown("01:25") and P.hud.h==115 and shown("Battle Alerts"))
checkFold()
event("START_TIMER",2,3)
P.tick()
assert(shown("01:25"))
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","30 seconds until the battle for Alterac Valley begins!")
assert(shown("00:30"))
do
    local oldCount,oldChat,oldAuras=GetNumGroupMembers,C_ChatInfo,C_UnitAuras
    local roster={raid1="PRIEST",raid2="PALADIN",raid3="WARRIOR"}
    local buffs={raid1={"Prayer of Fortitude","Blessing of Kings"},raid2={"Power Word: Fortitude","Greater Blessing of Might"},
        raid3={"Blessing of Wisdom"}}
    local calls,scans={},0
    local network={}
    C_ChatInfo={RegisterAddonMessagePrefix=function(prefix)
        assert(prefix=="FPvPBuff1")
        return 0
    end,SendAddonMessage=function(prefix,text,channel)
        assert(prefix=="FPvPBuff1" and channel=="INSTANCE_CHAT")
        network[#network+1]=text
        return true
    end,SendChatMessage=function(text,channel)
        assert(channel=="INSTANCE_CHAT")
        calls[#calls+1]=text
    end}
    IsInRaid=const(true)
    GetNumGroupMembers=const(6)
    UnitClass=function(u) return u,roster[u] end
    UnitIsConnected=function(u) return u~="raid5" end
    UnitIsVisible=function(u) return u~="raid6" end
    C_UnitAuras={GetAuraDataByIndex=function(u,i,filter)
        assert(filter=="HELPFUL")
        scans=scans+1
        local name=buffs[u] and buffs[u][i]
        if name then return {name=name} end
    end}
    P.cfg.buffReminder=true
    local after,timers=C_Timer.After,{}
    C_Timer.After=function(delay,fn) timers[delay]=fn end
    event("START_TIMER",0,29)
    event("START_TIMER",0,30)
    C_Timer.After=after
    now=now+10; P.tick()
    now=now+6; P.tick()
    assert(#network==2)
    now=now+3; timers[19](); P.tick()
    assert(scans==0)
    now=now+1; timers[20]()
    assert(#calls==1)
    P.tick(); P.tick()
    assert(#calls==1 and calls[1]=="Missing buffs (players): Fortitude (1)")
    now=now+1; P.tick()
    local function check(expected,options)
        local m=options or {}
        m.waiting=true
        if not m.startsAt then
            for _,seconds in ipairs({20,14,10}) do
                m.startsAt=now+seconds
                if seconds>10 then P.checkBuffs(m) end
            end
        end
        local before=#calls
        P.checkBuffs(m)
        P.checkBuffs(m)
        assert(#calls==before+(expected and 1 or 0))
        if expected then assert(calls[#calls]=="Missing buffs (players): "..expected,calls[#calls]) end
    end
    check(nil,{estimatedStart=true})
    check(nil,{startsAt=now+9})
    check(nil,{engaged=true})
    P.cfg.buffReminder=false
    check(nil)
    P.cfg.buffReminder=true
    assert(#calls==1)
    -- Simulate separate addon copies with independent election state.
    local oldGUID=UnitGUID
    UnitGUID=function(u) return ({raid1="Player-3",raid2="Player-1",raid3="Player-2"})[u] end
    local function election(disable,disconnect,fail,drop)
        local clients={}
        for i=1,3 do
            local client={guid="Player-"..i,cfg={buffReminder=true},read=P.read}
            assert(loadfile("ForeverPvP/Buffs.lua"))("ForeverPvP",client)
            client.m={waiting=true}
            clients[i]=client
        end
        local before=#calls
        local send=C_ChatInfo.SendAddonMessage
        if fail then C_ChatInfo.SendAddonMessage=function() return false end end
        for _,seconds in ipairs({30,20,14,12,10}) do
            network={}
            if seconds==12 and disable then clients[1].cfg.buffReminder=false end
            if seconds==12 and disconnect then
                UnitIsConnected=function(u) return u~="raid2" end
                clients[1].m.ended=true
            end
            for i=3,1,-1 do
                local client=clients[i]
                client.m.startsAt=now+seconds
                local n=#calls
                client.checkBuffs(client.m)
                if #calls>n then assert(seconds==10 and i==((disable or disconnect) and 2 or 1)) end
            end
            for _,msg in ipairs(network) do
                for _,client in ipairs(clients) do
                    if not (drop and seconds>12 and client==clients[2]) then
                        client.buffMessage(client.m,"FPvPBuff1",msg,"INSTANCE_CHAT")
                    end
                end
            end
        end
        assert(#calls==before+(fail and 0 or 1))
        C_ChatInfo.SendAddonMessage=send
        UnitIsConnected=function(u) return u~="raid5" end
    end
    election()
    election(true)
    election(false,true)
    election(false,false,true)
    election(false,false,false,true)
    UnitGUID=oldGUID
    check(nil,{startsAt=now+10})
    roster.raid5,roster.raid6="MAGE","DRUID"
    buffs.raid3[2]="Power Word: Fortitude"
    check(nil)
    roster.raid4="PALADIN"
    buffs.raid4={"Prayer of Fortitude","Blessing of Kings","Greater Blessing of Kings"}
    check("Blessings - need 2 different (4)")
    for i=1,4 do buffs["raid"..i][3]="Blessing of Sanctuary" end
    check(nil)
    roster.raid3="PALADIN"
    check(nil)
    buffs.raid3={secret}
    check(nil)
    IsInRaid=const(false)
    GetNumSubgroupMembers=const(2)
    roster.player,roster.party1,roster.party2="MAGE","DRUID","ROGUE"
    buffs.player={"Arcane Brilliance","Mark of the Wild"}
    buffs.party2={"Gift of the Wild"}
    check("Mark of the Wild (1), Arcane Intellect (1)")
    P.cfg.buffReminder=false
    GetNumGroupMembers,C_ChatInfo,C_UnitAuras=oldCount,oldChat,oldAuras
    IsInRaid,GetNumSubgroupMembers,UnitClass,UnitIsConnected,UnitIsVisible=nil,nil,nil,nil,nil
end
assert(shown("00:09"))
event("PVP_MATCH_ACTIVE")
assert(shown("00:00") and not P.d.live.startsAt)
elapsed=25; P.tick()
assert(shown("00:25"))
bg=false; P.tick()
elapsed=0; bg=true; P.tick()
assert(shown("Waiting"))
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","Die Schlacht beginnt in 30 Sekunden!")
assert(shown("00:30"))
elapsed=150; P.tick()
assert(shown("02:30") and not P.d.live.startsAt)
local rep={name="Silverwing Sentinels",reaction=6,currentReactionThreshold=9000,nextReactionThreshold=21000,currentStanding=12000}
FACTION_STANDING_LABEL6="Honored"
FACTION_STANDING_LABEL8="Exalted"
local factionID
C_Reputation={GetFactionDataByID=function(id) factionID=id; return rep end}
P.view=1
P.render()
local function checkBanner(height)
    assert(P.hud.ui.pools.tex[1].height==height)
    assert(P.hud.ui.pools.text[1].x==34)
    P.checkPanelIcon(P.hud,1)
end
assert(not factionID and P.hud.h==155 and shown("Battle Alerts"))
checkBanner(74)
visit(11)
local function toggleRep()
    P.setting("Reputation bar")
end
toggleRep()
assert(P.cfg.showReputation and factionID==890 and shown("25.0%") and not shown(rep.name) and P.hud.h==176 and shown("Battle Alerts"))
checkBanner(74)
assert(shown("3,000 / 12,000") and buttons["3,000 / 12,000"].y==-54 and buttons["3,000 / 12,000"].height==20)
local repHit
for _,h in ipairs(P.hud.ui.pools.hits) do
    if h.visible and type(h.tip)=="string" and h.tip:find(rep.name,1,true) then repHit=h end
end
checkTooltip(assert(repHit))
assert(buttons["25.0%"].align=="RIGHT")
P.view=3
rep.currentStanding=15000
P.tick()
assert(shown("6,000 / 12,000"))
checkBanner(74)
P.view=1
P.team=0
rep.reaction=8; rep.nextReactionThreshold=rep.currentReactionThreshold
P.render()
assert(factionID==889 and P.hud.h==155 and not shown("Maximum standing") and not shown("Exalted"))
assert(P.cfg.hideExalted)
P.setting("Hide Exalted")
assert(shown("Exalted") and shown("100.0%") and P.hud.h==176)
P.setting("Hide Exalted")
assert(not shown("Exalted") and P.hud.h==155)
local colors={}
local originalBar=P.UI.bar
function P.UI:bar(x,y,w,h,progress,color,trackAlpha)
    if w==226 then assert(x==12 and y==58 and h==12 and trackAlpha==.78); colors[color]=true end
    return originalBar(self,x,y,w,h,progress,color,trackAlpha)
end
rep.nextReactionThreshold=21000
for i=1,8 do rep.reaction=i; P.render() end
local count=0
for _ in pairs(colors) do count=count+1 end
assert(count==1)
local map=P.d.live.map
rep.reaction=6
for _,name in ipairs({"Alterac Valley","Arathi Basin","Darkspear Islands","Warsong Gulch"}) do
    P.d.live.map=name
    P.render()
    assert(shown("6,000 / 12,000"))
    P.setting(name)
    assert(not shown("6,000 / 12,000") and P.hud.h==155)
    P.d.live.map=name==map and "Arathi Basin" or map
    P.render()
    assert(shown("6,000 / 12,000"))
    P.d.live.map=name
    P.setting(name)
    assert(shown("6,000 / 12,000"))
end
P.d.live.map=map
count=0
for _ in pairs(colors) do count=count+1 end
assert(count==1 and colors["674b99"])
P.UI.bar=originalBar
rep.currentStanding=secret; rep.reaction=6; rep.nextReactionThreshold=21000
P.render()
assert(P.hud.h==155 and shown("Battle Alerts"))
checkBanner(74)
toggleRep()
assert(not P.cfg.showReputation)
for _,style in ipairs({"Tile","Card","Strip","Dusk","Frost","Basin","Pines","Isles","Clock"}) do
    local hud=P.hud.ui:art(style,0,0,20,20)
    local journal=P.window.ui:art(style,0,0,20,20)
    assert(journal.uv[1]==0 and journal.uv[2]==1)
    assert((hud.uv[1]>0)==(style~="Clock"))
    local src=assert(io.open("ForeverPvP/Media/"..style..".tga","rb"))
    local bytes=src:read("*a"); src:close()
    local w,h=bytes:byte(13)+256*bytes:byte(14),bytes:byte(15)+256*bytes:byte(16)
    if style~="Clock" then
        for _,u in ipairs({hud.uv[1],hud.uv[2]}) do
            for _,v in ipairs({hud.uv[3],hud.uv[4]}) do
                local pos=18+4*(math.floor(h*v)*w+math.floor(w*u)+1)
                assert(bytes:byte(pos)==255,style.." has a transparent corner")
            end
        end
    end
end
-- Settings cards and future dashboard panels must not scale their corner masks.
do
    local canvas=P.UI.canvas(CreateFrame())
    for _,size in ipairs({{480,322},{448,322},{944,90},{200,500},{300,300},{64,64}}) do
        local w,h=unpack(size)
        canvas:begin()
        canvas:card(10,20,w,h)
        canvas:finish()
        local area,corners=0,0
        local textures=canvas.pools.tex
        for i=1,textures.used do
            local t=textures[i]
            assert(t.x>=10 and t.x+t.width<=10+w and -t.y>=20 and -t.y+t.height<=20+h)
            for j=1,i-1 do
                local u=textures[j]
                assert(t.x+t.width<=u.x or u.x+u.width<=t.x or
                    -t.y+t.height<=-u.y or -u.y+u.height<=-t.y)
            end
            area=area+t.width*t.height
            local l,r,top,bottom=unpack(t.uv)
            if (l==0 or r==1) and (top==0 or bottom==1) then
                corners=corners+1
                assert(t.width==9 and t.height==9)
                assert((l==0)==(t.x==10) and (top==0)==(-t.y==20))
            end
        end
        assert(corners==4 and area==w*h)
    end
end
-- Objective state is populated while the player uses Small, too.
local O=P.objectives
local function send(match,side,text)
    O.message(match,"CHAT_MSG_BG_SYSTEM_"..side,text)
end
local ab={map="Arathi Basin",opening=true,team=1}
local function claim(target,side)
    send(ab,side,"Test claims the "..target.."! If left unchallenged, the "..side.." will control it!")
end
claim("Stables","ALLIANCE")
local st=ab.nodes[1]
assert(st.ends==now+60 and st.side=="Alliance" and #ab.nodes==5)
now=now+20
ab.markers={{name="Stables",state="Contested"}}
O.markers(ab)
assert(st.ends==now+40)
send(ab,"NEUTRAL","The Alliance has taken the Stables!")
assert(not st.ends and st.state=="Alliance")
send(ab,"HORDE","Someone has assaulted the Stables!")
assert(st.side=="Horde" and st.ends==now+60)
send(ab,"ALLIANCE","Someone has defended the Stables!")
assert(st.state=="Alliance" and not st.ends)
for _,base in ipairs({"Blacksmith","Gold Mine"}) do send(ab,"NEUTRAL","The Alliance has taken the "..base.."!") end
for _,base in ipairs({"Farm","Lumber Mill"}) do send(ab,"NEUTRAL","The Horde has taken the "..base.."!") end
local left,right=1240,980
C_UIWidgetManager={GetTopCenterWidgetSetID=const(1),GetAllWidgetsBySetID=const({{widgetID=1}}),
    GetDoubleStatusBarWidgetVisualizationInfo=function()
        return {shownState=1,leftBarValue=left,rightBarValue=right,leftBarMax=2000}
    end}
O.update(ab)
local outcome,seconds=O.forecast(ab,left,right)
assert(outcome=="Win" and seconds==456)
now=now+3; O.update(ab)
assert(select(2,O.forecast(ab,left,right))==453)
ab.team=0
assert(O.forecast(ab,left,right)=="Loss")
now=now+21; O.update(ab)
assert(not O.forecast(ab,left,right))
left=secret; O.update(ab)
assert(ab.bars=="1240 / 980" and not O.forecast(ab,1240,980))
left=1240
O.update(ab)
send(ab,"HORDE","Someone has assaulted the Gold Mine!")
local projected,eta=O.forecast(ab,1240,980)
assert(projected=="Win" and eta>600 and eta<650)
now=now+61
assert(not O.forecast(ab,1240,980))
send(ab,"NEUTRAL","The Horde has taken control of the Gold Mine!")
assert(ab.nodes[4].state=="Horde")
local late={map="Arathi Basin",markers={{name="Farm",state="Contested",side="Alliance"}}}
O.markers(late)
assert(late.nodes[5].state=="Contested" and not late.nodes[5].ends and not O.forecast(late,100,50))
do
    local saved,view=P.d.live,P.view
    local game={map="Alterac Valley",opening=true,team=1,events={},duration=245,at=now-245}
    P.d.live,P.view=game,2
    local yell="The West Frostwolf Tower is under attack! If left unchecked, the Alliance will destroy it!"
    event("CHAT_MSG_MONSTER_YELL",yell,"Herald")
    local west=game.nodes[8]
    local deadline=now+301
    assert(west.ends==deadline and west.side=="Alliance" and shown("05:01"))
    assert(not shown("Game") and shown("West FW") and shown("Under attack"))
    event("CHAT_MSG_RAID_BOSS_EMOTE",yell)
    P.render()
    assert(announcementCount()==1)
    game.markers={{name=west.name,state="Horde",explicit=true}}
    now=now+12; O.update(game,true)
    event("CHAT_MSG_RAID_BOSS_EMOTE",yell)
    assert(west.ends==deadline and shown("04:49"))
    event("CHAT_MSG_MONSTER_YELL","The Snowfall Graveyard is under attack! If left unchecked, the Horde will take it!")
    P.view=3; P.render()
    assert(shown("04:49") and shown("05:01"))
    assert(buttons["West Frostwolf"].y==buttons["04:49"].y and buttons["West Frostwolf"].x==200)
    assert(buttons["Snowfall Graveyard"].y==buttons["05:01"].y and buttons["Snowfall Graveyard"].x==18)
    event("CHAT_MSG_MONSTER_YELL","The West Frostwolf Tower was saved by the Horde!")
    assert(not west.ends and west.state=="Horde" and game.nodes[12].ends)
    local tower={name="Iceblood Tower",state="Contested",explicit=true}
    game.markers={tower}; O.markers(game)
    assert(not game.nodes[5].ends)
    tower.state="Horde"; O.markers(game)
    tower.state="Contested"; O.markers(game)
    assert(game.nodes[5].ends==now+301)
    tower.state="Destroyed"; O.markers(game)
    assert(not game.nodes[5].ends)
    P.d.live,P.view=saved,view
end
-- Screenshot regression: four simultaneous assaults without readable yells.
do
    local saved,view,poi=P.d.live,P.view,C_AreaPoiInfo
    local game={map="Alterac Valley",opening=true,team=1,events={},duration=293,at=now-293}
    P.d.live,P.view=game,2
    local ids={1354,1407,1400,1369,1388,999}
    C_AreaPoiInfo={
        GetAreaPOIForMap=function(map) assert(map==123); return ids end,
        GetAreaPOIInfo=const({name="Tower Point",description="Horde Controlled"}),
        GetAreaPOISecondsLeft=function(id) if id==1388 then return 154 end end,
    }
    event("AREA_POIS_UPDATED")
    for _,i in ipairs({1,6,10,14}) do
        assert(game.nodes[i].ends==now+301 and game.nodes[i].state=="Contested")
    end
    assert(game.nodes[1].side=="Horde" and game.nodes[6].side=="Alliance")
    assert(shown("02:34") and shown("05:01"))
    now=now+12
    event("AREA_POIS_UPDATED")
    assert(shown("04:49") and game.nodes[6].ends==now+289)
    ids={1354,1400,1369,1388,999}
    event("AREA_POIS_UPDATED")
    assert(game.nodes[6].state=="Horde" and not game.nodes[6].ends)
    local late={map=game.map,joinedLate=true,markers=game.markers}
    O.markers(late)
    assert(not late.nodes[1].ends and late.nodes[12].ends==now+154)
    P.d.live,P.view,C_AreaPoiInfo=saved,view,poi
end
local av={map="Alterac Valley"}
send(av,"ALLIANCE","Tower Point is under attack! If left unchallenged, the Alliance will destroy it!")
assert(av.nodes[6].ends==now+301)
send(av,"NEUTRAL","Tower Point was destroyed by the Alliance!")
assert(av.nodes[6].state=="Destroyed" and not av.nodes[6].ends)
now=now+3
av.markers={{name="Tower Point",state="Horde"}}
O.markers(av)
assert(av.nodes[6].state=="Destroyed")
do
    local game={map="Alterac Valley",opening=true,team=0,events={},duration=140}
    send(game,"NEUTRAL","North Dun Baldar Bunker was destroyed by the Horde!")
    send(game,"NEUTRAL","North Dun Baldar Bunker was destroyed by the Horde!")
    send(game,"ALLIANCE","Tower Point is under attack!")
    send(game,"ALLIANCE","The Alliance has taken the Iceblood Graveyard!")
    local preview,view=P.d.live,P.view
    P.d.live=game
    P.view=1; P.render()
    assert(shown("4 / 3") and shown("Destroyed") and buttons["Destroyed"].y<buttons["Battle Alerts"].y and not shown("Graveyards"))
    local function checkScores(left,right,icons)
        local bar,icon=P.UI.bar,P.UI.icon
        local scores,assets={},{}
        local top
        function P.UI:bar(x,y,w,h,progress,color,...)
            if w==162 and not scores[x] then
                assert(h==2)
                scores[x]=progress
                top=y+11
            end
            return bar(self,x,y,w,h,progress,color,...)
        end
        function P.UI:icon(asset,x,y,size,color)
            if top and (y==top or y==top-3) then
                assets[#assets+1]=asset=="Clock" and "*" or asset=="Close" and "X" or color=="dim" and "?" or asset=="Bunker" and "B" or asset=="Tower" and "T" or "!"
            end
            return icon(self,asset,x,y,size,color)
        end
        P.view=2; P.render()
        P.UI.bar,P.UI.icon=bar,icon
        assert(scores[12]==left and scores[194]==right)
        assert(table.concat(assets)==icons,table.concat(assets))
    end
    checkScores(1,.75,"TT*TTXBBB")
    assert(shown("3/4") and shown("4/4") and not shown("4 / 3") and shown("Snowfall Graveyard"))
    assert(shown("Towers") and shown("Bunkers") and shown("05:01"))
    assert(buttons["DB South"].rgb=="83bfff" and buttons["Aid Station"].rgb=="83bfff")
    assert(buttons["West Frostwolf"].rgb=="ff8995" and buttons["Relief Hut"].rgb=="ff8995")
    assert(buttons["DB North"].rgb=="839bb9" and buttons["Tower Point"].rgb=="ffffff")
    local function checkColumns()
        assert(buttons["Towers"].y==buttons["Bunkers"].y)
        -- The feed may repeat the objective name below the map.
        local tower
        for _,label in ipairs(P.hud.ui.pools.text) do
            if label.visible and label.text=="Tower Point" and (label.x==18 or label.x==200) and label.height==26 then tower=label end
        end
        assert(tower and buttons["DB South"].y==tower.y)
        local matches=0
        for _,label in ipairs(P.hud.ui.pools.text) do
            if label.visible and label.text=="Iceblood" then
                matches=matches+1
                local graveyard=label.y==buttons["Aid Station"].y
                assert(graveyard or label.y==buttons["DB North"].y)
                assert(label.height==26 and label.rgb==(graveyard and "83bfff" or "ff8995"))
            end
        end
        assert(matches==2)
        assert(buttons["Tower Point"].rgb=="ffffff")
    end
    checkColumns()
    game.nodes[12].state="Horde"
    game.team=1; P.render()
    checkColumns()
    assert(buttons["Snowfall Graveyard"].rgb=="ff8995")
    game.nodes[12].state="Contested"
    game.nodes[12].side="Alliance"
    game.team=0; P.render()
    assert(buttons["Snowfall Graveyard"].rgb=="ffffff")
    assert(O.report(game,"TP 2 incoming","Scout"))
    P.render()
    assert(shown("2 Incoming") and shown("Battle Alerts") and buttons["2 Incoming"].y<buttons["Snowfall Graveyard"].y)
    game.team=1; P.render()
    assert(shown("Alliance") and shown("Horde"))
    P.view=1; P.render()
    assert(shown("3 / 4"))
    P.view=3; P.render()
    assert(not shown("3 / 4") and shown("3/4") and shown("4/4"))
    for i=1,3 do game.nodes[i].state="Destroyed" end
    checkScores(.25,1,"XXXBTT*TT")
    assert(shown("1/4"))
    for i=4,6 do game.nodes[i].state="Destroyed" end
    checkScores(0,.5,"XXXXXXTT")
    assert(shown("0/4") and shown("2/4") and not shown("4/4"))
    P.view=1; P.render()
    assert(shown("0 / 2"))
    game.team=0; P.render()
    assert(shown("2 / 0"))
    game.nodes[7].state="Unknown"; P.render()
    assert(shown("1+ / 0"))
    checkScores(.25,0,"XX?TXXXX")
    assert(shown("1+/4"))
    for i=5,8 do game.nodes[i].state="Unknown" end
    checkScores(0,0,"????XXXX")
    for i=1,8 do game.nodes[i].state=i<=4 and "Alliance" or "Horde" end
    checkScores(1,1,"TTTTBBBB")
    assert(shown("4/4"))
    P.d.live,P.view=preview,view
end
local di={map="Darkspear Islands",opening=true,team=1}
send(di,"NEUTRAL","The Alliance has taken control of the Shipwreck Cove!")
send(di,"NEUTRAL","The Horde has taken control of the Abandoned Tower!")
send(di,"NEUTRAL","The flag has been dropped!")
assert(di.nodes[1].state=="Alliance" and di.nodes[2].state=="Horde" and di.nodes[5].ends==now+10)
for j=1,30 do
    now=now+1; left=100+j*2; right=200+j; O.update(di)
end
assert(O.forecast(di,left,right)=="Win")
-- Deposits change the remaining score, never the measured scoring rate.
left=left+100; O.update(di)
assert(di.bars=="260 / 230" and select(2,O.forecast(di,left,right))==870)
-- Sustained Darkspear income must survive multiple sample windows.
do
    local savedTime,savedLeft,savedRight=now,left,right
    local game={map=di.map,opening=true,team=1}
    send(game,"ALLIANCE","Alliance controls Shipwreck Cove!")
    send(game,"HORDE","Horde controls Camp!")
    left,right=1000,900
    local function step(da,db)
        now=now+1
        left,right=left+da,right+db
        O.update(game)
        return O.forecast(game,left,right)
    end
    step(0,0)
    for i=1,200 do
        local result,eta=step(2,1)
        if i<8 then assert(not result)
        else assert(result=="Win" and eta==500-i,"Darkspear forecast at "..i) end
    end
    game.team=0
    assert(O.forecast(game,left,right)=="Loss")
    for i=1,20 do
        local result,eta=step(0,0)
        assert(result=="Loss" and eta==300)
    end
    assert(not step(0,0))
    for i=1,25 do assert((step(2,1)~=nil)==(i>=9)) end
    local result,eta=step(2,1)
    assert(result=="Loss" and eta==274)
    -- A frozen scoring faction matters even if its opponent still gains points.
    for i=1,21 do step(2,0) end
    assert(not O.forecast(game,left,right))
    send(game,"ALLIANCE","Alliance controls Camp!")
    for i=1,26 do step(2,0) end
    assert(O.forecast(game,left,right)=="Loss")
    now,left,right=savedTime,savedLeft,savedRight
end
-- Interrupted Darkspear widgets and repeated flag deposits must not
-- force a fresh warm-up while both sides keep their bases and pace.
do
    local savedTime,savedLeft,savedRight=now,left,right
    local game={map=di.map,opening=true,team=1}
    send(game,"ALLIANCE","Alliance controls Shipwreck Cove!")
    send(game,"HORDE","Horde controls Camp!")
    for i=0,90 do
        now=now+1
        left,right=500+2*i+100*math.floor(i/15),500+i+60*math.floor(i/18)
        if i%15==0 or i%18==0 then
            local a,b=left,right
            if i%15==0 and i>0 then left=left-100 end
            if i%18==0 and i>0 then right=right-60 end
            O.update(game)
            left,right=a,b
        end
        if i%13==0 and i>0 then
            local a=left
            left=secret
            O.update(game)
            assert(not O.forecast(game,a,right))
            left=a
        end
        O.update(game)
        local result,eta=O.forecast(game,left,right)
        if i>=8 then assert(result=="Win" and eta==(2000-left)/2,"Darkspear interruption at "..i) end
    end
    -- A full missed second should pause the forecast, then recover.
    local previous=left
    now=now+1
    left=secret
    O.update(game)
    assert(not O.forecast(game,previous,right))
    now,left,right=now+1,previous+4,right+2
    O.update(game)
    assert(select(2,O.forecast(game,left,right))==(2000-left)/2)
    local valid=game.bars
    left=left-100
    O.update(game)
    assert(game.bars==valid and not O.forecast(game,left+100,right))
    now=now+7
    left=left+114
    O.update(game)
    assert(not O.forecast(game,left,right))
    for i=1,8 do
        now,left,right=now+1,left+2,right+1
        O.update(game)
    end
    assert(O.forecast(game,left,right)=="Win")
    send(game,"HORDE","Horde controls Shipwreck Cove!")
    O.update(game)
    assert(not O.forecast(game,left,right))
    now,left,right=savedTime,savedLeft,savedRight
end
-- Late entry: a loading zero and a partial first tick are not scoring history.
do
    local savedTime,savedLeft,savedRight=now,left,right
    local function step(game,a,b)
        now=now+1
        left,right=a,b
        O.update(game)
        return O.forecast(game,a,b)
    end
    local game={map=ab.map,at=now,duration=720,team=1}
    for _,name in ipairs({"Stables","Blacksmith","Gold Mine"}) do send(game,"ALLIANCE","Alliance controls "..name.."!") end
    for _,name in ipairs({"Farm","Lumber Mill"}) do send(game,"HORDE","Horde controls "..name.."!") end
    assert(not step(game,0,0) and game.joinedLate and not game.bars)
    local result,eta=step(game,1320,1880)
    assert(result=="Loss" and eta==108)
    game.team=0
    assert(step(game,1320,1880)=="Win")

    -- Equal ten-second tick rates. Alliance scores one second after joining,
    -- Horde ten seconds after joining. Horde reaches 2,000 at second 300.
    game={map=di.map,at=now,duration=720,team=1}
    for _,name in ipairs({"Shipwreck Cove","Camp"}) do send(game,"ALLIANCE","Alliance controls "..name.."!") end
    for _,name in ipairs({"Abandoned Tower","Ruins"}) do send(game,"HORDE","Horde controls "..name.."!") end
    for i=0,105 do
        local a=1650+10*math.floor((i+9)/10)
        local b=1700+10*math.floor(i/10)
        result,eta=step(game,a,b)
        if i<25 then assert(not result)
        else
            assert(result=="Loss" and eta==300-i,"Offset ticks at "..i)
            game.team=0
            assert(O.forecast(game,a,b)=="Win")
            game.team=1
        end
    end
    game={map=di.map,at=now,duration=720,team=1}
    for i=0,85 do assert(not step(game,1400+2*i,1500)) end
    for i=1,30 do result,eta=step(game,1570+2*i,1500+i) end
    assert(result=="Win" and eta==185)
    for i=1,21 do result=step(game,1630+2*i,1530) end
    assert(not result)
    now,left,right=savedTime,savedLeft,savedRight
end
local wg={map="Warsong Gulch"}
send(wg,"HORDE","The Alliance flag was picked up by Test!")
assert(wg.nodes[1].state=="Carried")
send(wg,"NEUTRAL","The Alliance flag was returned to its base!")
assert(wg.nodes[1].state=="Home")
do
    local game={map=wg.map,opening=true}
    O.update(game)
    assert(game.bars=="0 / 0")
    for i=1,2 do send(game,"ALLIANCE","Scout captured the Horde flag!") end
    O.update(game)
    assert(game.bars=="1 / 0")
    assert(game.nodes[1].state=="Home" and not game.nodes[1].ends)
    assert(game.nodes[2].state=="Resetting" and game.nodes[2].ends==time()+14)
    send(game,"NEUTRAL","The flags are now placed at their bases.")
    send(game,"HORDE","Scout captured the Alliance flag!")
    assert(game.bars=="1 / 1")
    assert(game.nodes[1].state=="Resetting" and game.nodes[1].ends==time()+14)
    assert(game.nodes[2].state=="Home" and not game.nodes[2].ends)
    local late={map=wg.map,joinedLate=true}
    send(late,"HORDE","Scout captured the Alliance flag!")
    O.update(late)
    assert(not late.bars)
    send(late,"ALLIANCE","Scout picked up the Horde flag!")
    assert(late.nodes[1].state=="Resetting" and late.nodes[1].ends==time()+14)
    assert(late.nodes[2].state=="Carried" and not late.nodes[2].ends)
    send(late,"NEUTRAL","The Alliance flag has respawned!")
    assert(late.nodes[1].state=="Home" and not late.nodes[1].ends and late.nodes[2].state=="Carried")
    local center={map="Darkspear Islands",opening=true}
    local saved=now
    send(center,"HORDE","Scout captured the flag!")
    local flag=center.nodes[5]
    assert(flag.ends==time()+25)
    now=now+21
    send(center,"NEUTRAL","The flag has been reset.")
    assert(flag.state=="Home" and not flag.ends)
    send(center,"ALLIANCE","Scout captured the flag!")
    now=now+31
    O.update(center)
    assert(flag.state=="Unknown" and not flag.ends)
    now=saved
end
bg=false; P.tick()
-- Joining mid-match can yield a zero clock, then a late score before icons settle.
do
    local manager,oldElapsed,view,poi=C_UIWidgetManager,elapsed,P.view,C_AreaPoiInfo
    local bar={shownState=1,leftBarValue=0,rightBarValue=0,leftBarMax=2000}
    local pair={shownState=0}
    local icons={shownState=1,leftIcons={{iconState=1}},rightIcons={}}
    C_UIWidgetManager={GetTopCenterWidgetSetID=const(1),GetAllWidgetsBySetID=const({{widgetID=1}}),
        GetDoubleStatusBarWidgetVisualizationInfo=const(bar),
        GetDoubleIconAndTextWidgetVisualizationInfo=const(pair),
        GetDoubleStateIconRowVisualizationInfo=const(icons)}
    -- Widgets can arrive before the first tick builds the objective rows.
    P.d.live={map="Arathi Basin",at=now,events={},team=1,opening=true,waiting=true,duration=0}
    icons.leftIcons[1].state1Tooltip="Stables"
    pair.shownState,pair.leftText,pair.rightText=1,"520","630"
    event("UPDATE_UI_WIDGET",{widgetID=1})
    assert(P.d.live.bars=="520 / 630" and P.d.live.nodes[1].state=="Alliance")
    for _,map in ipairs({"Arathi Basin","Darkspear Islands","Warsong Gulch","Alterac Valley"}) do
        local game={map=map,at=now,events={},team=1,opening=true,waiting=true,duration=0}
        P.d.live,P.view=game,2
        bar.shownState,pair.shownState=0,0
        O.update(game)
        elapsed=720
        event("UPDATE_BATTLEFIELD_SCORE")
        assert(game.joinedLate and not game.opening and not game.waiting,map)
        if map=="Alterac Valley" then
            assert(game.nodes[1].state=="Unknown" and game.nodes[5].state=="Unknown")
            C_AreaPoiInfo={GetAreaPOIForMap=const({1,2}),GetAreaPOIInfo=function(_,id)
                if id==1 then return {name="Dun Baldar North",description="Destroyed"} end
                return {name="Iceblood Tower",description="Horde Controlled"}
            end}
            event("UPDATE_BATTLEFIELD_SCORE")
            assert(game.nodes[1].state=="Destroyed" and game.nodes[5].state=="Horde" and shown("1+/4"))
        else
            local wsg=map=="Warsong Gulch"
            if wsg then assert(not game.bars and game.nodes[1].state=="Unknown") end
            icons.leftIcons[1].state1Tooltip=game.nodes[1].name
            bar.leftBarMax=wsg and 3 or 2000
            bar.shownState,pair.shownState=1,1
            pair.leftText,pair.rightText=wsg and "2" or "1,290",wsg and "1" or "1,840"
            event("UPDATE_BATTLEFIELD_SCORE")
            local score=wsg and "2 / 1" or "1290 / 1840"
            assert(game.bars==score,map)
            if not wsg then assert(game.nodes[1].state=="Alliance") end
            P.view=1
            pair.shownState=0
            event("UPDATE_UI_WIDGET",{widgetID=1})
            assert(shown(score))
            bar.leftBarValue,bar.rightBarValue=wsg and 2 or 1320,wsg and 2 or 1880
            pair.shownState=1
            event("UPDATE_UI_WIDGET",{widgetID=1})
            assert(shown(wsg and "2 / 2" or "1320 / 1880"))
            bar.leftBarValue,bar.rightBarValue=0,0
        end
    end
    P.d.live=nil
    C_UIWidgetManager,elapsed,P.view,C_AreaPoiInfo=manager,oldElapsed,view,poi
end
-- Recover flags on late entry without replaying pickup messages.
do
    local savedCount,savedPos,savedAuras=GetNumBattlefieldFlagPositions,C_PvP.GetBattlefieldFlagPosition,C_UnitAuras
    local savedTime,savedView,savedLive=now,P.view,P.d.live
    local markers={}
    GetNumBattlefieldFlagPositions=function() return #markers end
    C_PvP.GetBattlefieldFlagPosition=function(i,map)
        if map==123 then return .4,.6,markers[i] end
    end
    local function join(map)
        local m={map=map,at=now,events={},team=1,duration=720,bars=map==wg.map and "1 / 1" or "700 / 500"}
        P.d.live,P.view=m,2
        O.update(m,true)
        assert(m.joinedLate)
        return m
    end
    local function check(m,index,state,color,barColor,sweeps)
        P.render()
        local n=m.nodes[index]
        assert(n.state==state,n.name.." "..n.state)
        local ui=P.hud.ui.pools
        assert(ui.sweeps.used==sweeps,n.name.." sweeps")
        if state=="Carried" then assert(shown("Flag taken") and not shown("Carried")) end
        for _,label in ipairs(ui.text) do
            if label.visible and label.x==42 and label.text==n.name then
                assert(label.rgb==color,n.name)
                for _,bar in ipairs(ui.tex) do
                    if bar.visible and bar.x==42 and bar.y==label.y-22 and bar.drawOrder==-1 then
                        assert(bar.tint==barColor and bar.alpha==(state=="Home" and .5 or 1))
                        return
                    end
                end
            end
        end
        error("Missing flag bar "..n.name)
    end
    local blue,red,white="83bfff","ff8995","ffffff"
    markers={137218,137200}
    local m=join(wg.map)
    check(m,1,"Carried",blue,red,2)
    check(m,2,"Carried",red,blue,2)
    send(m,"NEUTRAL","The Alliance flag was returned to its base!")
    O.update(m,true)
    check(m,1,"Home",blue,white,1)
    markers={}
    m=join(wg.map)
    assert(m.nodes[1].state=="Unknown")
    now=now+5
    O.update(m,true)
    check(m,1,"Home",blue,white,0)
    check(m,2,"Home",red,white,0)
    markers={"HordeFlag"}
    O.update(m,true)
    check(m,2,"Carried",red,blue,1)
    m=join(di.map)
    check(m,5,"Carried",red,red,1)
    markers={137200}
    O.update(m,true)
    check(m,5,"Carried",blue,blue,1)
    markers={}
    O.update(m,true)
    now=now+5
    O.update(m,true)
    check(m,5,"Home",white,white,0)
    GetNumBattlefieldFlagPositions=function() error("unavailable") end
    m=join(di.map)
    now=now+6
    O.update(m,true)
    assert(m.nodes[5].state=="Unknown")
    C_UnitAuras={GetUnitAuraBySpellID=function(unit,id)
        if unit=="player" and (id==1284560 or id==23333) then return {spellId=id} end
    end}
    O.update(m,true)
    check(m,5,"Carried",blue,blue,1)
    m=join(wg.map)
    check(m,2,"Carried",red,blue,1)
    m.markers={{name="Alliance flag",description="At base"}}
    O.update(m,true)
    check(m,1,"Home",blue,white,1)
    C_UnitAuras=nil
    local oldRow=C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo
    local icon={iconState=2,state1Tooltip="Center flag at base",state2Tooltip="Center flag carried by Scout"}
    C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo=const({shownState=1,rightIcons={icon}})
    m=join(di.map)
    O.update(m,false,{[12]=true})
    check(m,5,"Carried",red,red,1)
    icon.iconState=1
    O.update(m,false,{[12]=true})
    check(m,5,"Home",white,white,0)
    C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo=oldRow
    GetNumBattlefieldFlagPositions,C_PvP.GetBattlefieldFlagPosition,C_UnitAuras=savedCount,savedPos,savedAuras
    now,P.view,P.d.live=savedTime,savedView,savedLive
end
-- A missed defense and a stale Mine owner, as in the 30 / 240 screenshot.
local live={map="Arathi Basin",at=now,events={},team=1}
P.d.live=live
send(live,"ALLIANCE","Someone has assaulted the Stables!")
send(live,"ALLIANCE","The Alliance has taken the Gold Mine!")
local manager=C_UIWidgetManager
do
    local widgets,bar,single=manager.GetAllWidgetsBySetID,manager.GetDoubleStatusBarWidgetVisualizationInfo,manager.GetIconAndTextWidgetVisualizationInfo
    manager.GetAllWidgetsBySetID=const({{widgetID=1},{widgetID=2}})
    manager.GetDoubleStatusBarWidgetVisualizationInfo=const({shownState=1,leftBarValue=1,rightBarValue=0,leftBarMax=2000})
    manager.GetIconAndTextWidgetVisualizationInfo=function(id)
        return {shownState=1,text=id==1 and "Alliance 2/3" or "Horde 1 / 3"}
    end
    local a,h=O.scores(wg)
    assert(a==2 and h==1)
    manager.GetAllWidgetsBySetID,manager.GetDoubleStatusBarWidgetVisualizationInfo,manager.GetIconAndTextWidgetVisualizationInfo=widgets,bar,single
end
manager.GetAllWidgetsBySetID=const({{widgetID=1},{widgetID=2}})
manager.GetDoubleStateIconRowVisualizationInfo=function(id)
    if id==2 then return {shownState=1,leftIcons={{iconState=1,state1Tooltip="Stables"}},
        rightIcons={{iconState=1,state1Tooltip="Gold Mine"},{iconState=2,state2Tooltip="Farm"}}} end
end
left,right=30,240
event("UPDATE_UI_WIDGET",{widgetID=2})
assert(live.nodes[1].state=="Alliance" and not live.nodes[1].ends)
assert(live.nodes[4].state=="Horde" and live.nodes[5].side=="Horde")
now=now+3
live.markers={{name="Gold Mine",state="Alliance"}}
O.update(live,true)
assert(live.bars=="30 / 240" and live.nodes[4].state=="Horde")
manager.GetDoubleStateIconRowVisualizationInfo=nil
local oldPoi=C_AreaPoiInfo.GetAreaPOIInfo
send(live,"HORDE","Someone has assaulted the Stables!")
live.poiOffset=0 -- alternate icon layout
C_AreaPoiInfo.GetAreaPOIInfo=const({name="Stables",textureIndex=18})
now=now+2
event("AREA_POIS_UPDATED")
assert(live.nodes[1].state=="Alliance" and not live.nodes[1].ends)
live.poiOffset=nil
-- Replay Forever's short Mine messages and a texture-only Classic client.
send(live,"NEUTRAL","The Alliance has taken the mine!")
now=now+3
C_AreaPoiInfo.GetAreaPOIInfo=const({name="Gold Mine",textureIndex=17})
event("AREA_POIS_UPDATED")
local gold=live.nodes[4]
assert(live.poiOffset==1 and gold.state=="Alliance" and not gold.ends)
send(live,"HORDE","Someone has assaulted the mine!")
assert(gold.ends==now+60 and gold.side=="Horde")
event("AREA_POIS_UPDATED")
assert(gold.ends==now+60)
now=now+3
C_AreaPoiInfo.GetAreaPOIInfo=const({name="Gold Mine",textureIndex=18})
event("AREA_POIS_UPDATED")
assert(gold.ends==now+57 and gold.side=="Horde")
send(live,"NEUTRAL","The Horde has taken the mine!")
now=now+3
C_AreaPoiInfo.GetAreaPOIInfo=const({name="Gold Mine",textureIndex=18,description="Horde Controlled"})
event("AREA_POIS_UPDATED")
assert(gold.state=="Horde" and not gold.ends)
-- No announcement. A transition starts one timer and a defense stops it.
C_AreaPoiInfo.GetAreaPOIInfo=const({name="Gold Mine",description="Alliance Contested"})
event("AREA_POIS_UPDATED")
assert(gold.ends==now+60 and gold.side=="Alliance")
now=now+8
event("AREA_POIS_UPDATED")
assert(gold.ends==now+52)
send(live,"HORDE","Someone has defended the mine!")
assert(gold.state=="Horde" and not gold.ends)
-- Replay the 21:34 late join. Duration initially reads zero during loading.
do
    local oldIDs=C_AreaPoiInfo.GetAreaPOIForMap
    local lateJoin={map="Arathi Basin",at=now,events={},team=1,waiting=true,opening=true}
    P.d.live=lateJoin
    local names={"Stables","Blacksmith","Lumber Mill","Gold Mine","Farm"}
    local textures={17,24,29,32,39}
    C_AreaPoiInfo.GetAreaPOIForMap=const({1,2,3,4,5})
    C_AreaPoiInfo.GetAreaPOIInfo=function(_,id) return {name=names[id],textureIndex=textures[id]} end
    left,right=1290,1840
    event("AREA_POIS_UPDATED")
    lateJoin.waiting=nil
    lateJoin.duration=1294
    left,right=1320,1880
    now=now+28
    event("AREA_POIS_UPDATED")
    for i,n in ipairs(lateJoin.nodes) do
        assert(n.state==((i==1 or i==4) and "Alliance" or "Horde") and not n.ends)
    end
    local result,seconds=O.forecast(lateJoin,left,right)
    assert(result=="Loss" and seconds==72)
    textures[1]=18
    event("AREA_POIS_UPDATED")
    assert(lateJoin.nodes[1].ends==now+60 and lateJoin.nodes[1].side=="Horde")
    local joining={map="Arathi Basin",opening=true,markers=lateJoin.markers}
    O.markers(joining)
    assert(joining.nodes[1].state=="Contested" and not joining.nodes[1].ends)
    assert(not O.forecast(joining,left,right))
    local restored={map="Arathi Basin",nodes=lateJoin.nodes}
    local real=restored.nodes[2]
    send(lateJoin,"ALLIANCE","Someone has assaulted the blacksmith!")
    O.markers(restored)
    assert(not restored.nodes[1].ends and real.ends==now+60)
    textures={18,25,30,33,40}
    P.d.live={map="Arathi Basin",at=now,events={},team=1,opening=true}
    event("AREA_POIS_UPDATED")
    for i,n in ipairs(P.d.live.nodes) do
        assert(n.state==((i==1 or i==4) and "Alliance" or "Horde") and not n.ends)
    end
    textures={16,21,26,31,36}
    left,right=0,0
    local start={map="Arathi Basin",at=now,events={},team=1,waiting=true,duration=0}
    P.d.live=start
    event("AREA_POIS_UPDATED")
    assert(start.poiOffset==0)
    for _,n in ipairs(start.nodes) do assert(n.state=="Neutral" and not n.side and not n.ends) end
    start.waiting=nil
    start.duration=12
    send(start,"HORDE","Someone claims the farm!")
    event("AREA_POIS_UPDATED")
    assert(start.nodes[5].side=="Horde" and start.nodes[5].ends==now+60)
    for i=1,4 do assert(start.nodes[i].state=="Neutral" and not start.nodes[i].side) end
    C_AreaPoiInfo.GetAreaPOIForMap=oldIDs
end
C_AreaPoiInfo.GetAreaPOIInfo=oldPoi
P.d.live=nil
do
    local opening={map="Arathi Basin",at=now,events={},waiting=true,bars="0 / 0",
        markers={{name="Farm",state="Contested",side="Horde"}}}
    P.d.live=opening
    O.markers(opening)
    for view=2,3 do
        P.view=view; P.render()
        assert(shown("Farm") and not shown("Contested") and not shown("Neutral"))
    end
    opening.waiting=nil
    opening.duration=10
    P.render()
    assert(not shown("Contested"))
    send(opening,"HORDE","Someone claims the farm!")
    P.render()
    assert(shown("01:00"))
    P.d.live=nil
end
do
    cmd("settings")
    local function click(tip,x,y)
        for _,h in ipairs(P.window.ui.pools.hits) do
            if h.visible and (tip and h.tip==tip or h.x==x and h.y==y) then h.action(); return end
        end
        error("Missing settings control "..tostring(tip))
    end
    click("Battle Alerts")
    click("Panel")
    assert(not P.cfg.ringHover)
    click("Open announcement ring on hover")
    assert(P.cfg.ringHover)
    click("Open announcement ring on hover")
    assert(not P.cfg.ringHover)
    click("Ping sounds")
    do
        local oldSound=PlaySoundFile
        local played={}
        PlaySoundFile=function(path,channel)
            assert(channel=="SFX" and path:find("Media\\Pings\\",1,true))
            played[#played+1]=path:match("([^\\]+)$")
            return true
        end
        local function press(title)
            local label=buttons[title]
            click(nil,label.x-58,label.y+4)
        end
        local cfg=P.cfg
        assert(P.announcementsMuted())
        cfg.playerVoice,cfg.gameVoice,cfg.voiceVolume=true,false,50
        cfg.mutedVoiceLines={obsolete=true}
        P.initPings()
        assert(cfg.playerPing and not cfg.gamePing and cfg.pingVolume==50 and not cfg.mutedVoiceLines)
        P.refresh()
        local m={map="Arathi Basin",opening=true,events={}}
        P.d.live=m
        P.objectives.report(m,"ST 3 incoming","Scout")
        P.objectives.message(m,"CHAT_MSG_BG_SYSTEM_HORDE","Stables is under attack!")
        assert(#played==1 and played[1]=="50.ogg")
        press("Game objective updates")
        for i=1,2 do P.objectives.message(m,"CHAT_MSG_BG_SYSTEM_NEUTRAL","The battle has begun!") end
        assert(#played==2)
        press("Ping sound")
        P.objectives.report(m,"Farm 3 incoming","Scout")
        assert(#played==2 and P.announcementsMuted())
        press("Ping sound")
        local slider=P.window.pingSlider
        for _,n in ipairs({25,50,75,100}) do
            slider.scripts.OnValueChanged(slider,n)
            local after,reset=C_Timer.After
            C_Timer.After=function(delay,fn) assert(delay==.4); reset=fn end
            press("Play ping")
            C_Timer.After=after
            assert(buttons.Play.rgb=="0b1220")
            reset()
            assert(buttons.Play.rgb=="f2f6ff")
            assert(played[#played]==n..(n==100 and ".wav" or ".ogg"))
        end
        slider.scripts.OnValueChanged(slider,0)
        P.objectives.report(m,"Farm 3 incoming","Scout")
        assert(#played==6)
        P.toggleAnnouncementAudio()
        assert(cfg.pingVolume==100)
        cfg.playerPing,cfg.gamePing=false,false
        P.d.live=nil
        PlaySoundFile=oldSound
    end
    click("Battle HUD")
    click("Edit HUD")
    local L,press=P.layout,P.pressEditor
    local sample=L.frames[1]
    local function sampleShown(text)
        for _,l in ipairs(sample.ui.pools.text) do
            if l.visible and l.text==text then return true end
        end
    end
    local states={"Waiting","Estimated","Countdown","Starting","Small","Score","Objectives","Battle Alerts","AFK","Inactive","Win","Loss","Partial","Unknown"}
    for j,map in ipairs({"Arathi Basin","Alterac Valley","Warsong Gulch","Darkspear Islands"}) do
        for i,label in ipairs({"Waiting","Est. 01:00","00:45","00:08",false,false,false,"Battle Alerts","AFK est. 00:45","PvP! 00:20","Win","Loss","Partial","Unknown"}) do
            local remembered=P.cfg.bgView
            press("State")
            press(states[i])
            assert(not L.picker:IsShown() and L.state==states[i] and P.cfg.bgView==remembered)
            assert(not P.window:IsShown() and not P.hud:IsShown() and sample:IsShown() and not P.preview)
            assert(sampleShown("Battle Alerts") and L.frames[3]:IsShown() and not L.frames[2]:IsShown(),map)
            if states[i]=="Objectives" then
                local chat
                for _,tex in ipairs(sample.ui.pools.tex) do
                    if tex.visible and tex.texturePath:find("Chat.tga",1,true) then chat=true end
                end
                assert(chat,map)
            end
            if i==8 then
                local bottom,header
                for _,l in ipairs(sample.ui.pools.text) do
                    if l.visible and l.text=="Battle Alerts" then header=l.y
                    elseif l.visible and l.text=="Snowfall Graveyard" then bottom=l.y-l.height
                    elseif l.visible and type(l.text)=="string" and
                        (l.text:find("to win at this score") or l.text:find("Next capture wins")) then
                        bottom=l.y-(l.height+l.font)/2
                    end
                end
                if j==1 or j==4 then
                    for _,t in ipairs(sample.ui.pools.tex) do
                        if t.visible and t.width==344 and t.height==26 then bottom=t.y-t.height end
                    end
                end
                assert(bottom and header and bottom-header==7,map)
            end
            assert(L.match.map==map and (not label or sampleShown(label)),map.." "..tostring(label))
            local centered=false
            for _,t in ipairs(sample.ui.pools.tex) do
                if t.visible and t.width==1 and t.height==14 and t.x==O.hudWidth/2 then centered=true end
            end
            assert(centered,"Missing centered HUD divider")
            assert(L.view==(i==5 and 1 or i==6 and 4 or i>=11 and 3 or 2))
            if i==6 or i==7 then
                local divider=false
                for _,t in ipairs(sample.ui.pools.tex) do
                    if t.visible and t.width==O.hudWidth-24 and t.height==1 then divider=true end
                end
                assert(divider==(i==7),map.." score divider")
            end
            if i>=5 and i<=7 then
                local resource=j==1 or j==4
                local eta,guidance=false,false
                for _,l in ipairs(sample.ui.pools.text) do
                    if l.visible and type(l.text)=="string" then
                        if l.text:match("^Est%. %d+:%d+ left$") then eta=true end
                        if l.text:find("to win at this score") then guidance=true end
                    end
                end
                assert(eta==(resource and i==5),map.." compact estimate")
                assert(guidance==(resource and i~=5),map.." base target")
                assert((not not sampleShown("Estimate"))==(resource and i~=5),map)
            end
            if i==6 then
                assert(sampleShown("Alliance") and sampleShown("Horde"))
                -- A base name may occur below the score in an inline alert.
                for _,l in ipairs(sample.ui.pools.text) do
                    if l.visible and l.text=="Battle Alerts" then break end
                    if l.visible then assert(l.text~=L.match.nodes[1].name and l.text~="Bunkers") end
                end
            end
            if i>=11 then
                assert(sampleShown("Healing") and sampleShown("Damage") and sampleShown("Deaths") and sampleShown("Final blows"))
                local damage,healing=buttons["124,820"],buttons["12,460"]
                assert(damage.font==16 and healing.font==16 and damage.y==healing.y)
                assert(buttons["8"].rgb=="ff994d")
                assert(damage.rgb=="83bfff" and healing.rgb=="60e8c1")
                assert(damage.y>buttons.Damage.y and buttons.Damage.y==buttons.Healing.y)
                assert(damage.x+damage.width<healing.x and damage.width==healing.width)
                assert(not sampleShown("On this map") and not sampleShown("Weekly rank points"))
            end
        end
        press("Map")
        press(({"Alterac Valley","Warsong Gulch","Darkspear Islands","Arathi Basin"})[j])
    end
    press("Cancel")
    assert(not L.draft and P.window:IsShown())
    P.cfg.showAnnouncements=false
    cmd("edit")
    press("State")
    press("Battle Alerts")
    assert(sampleShown("Battle Alerts") and not P.cfg.showAnnouncements)
    local oldTime=GetTime
    local start=GetTime and GetTime() or time()
    GetTime=function() return start+10 end
    P.render()
    assert(sampleShown("5s") and not P.cfg.showAnnouncements)
    GetTime=oldTime
    press("Cancel")
    P.nav[12].action()
    click("Panel")
    click("Enable Battle Alerts")
    click("Edit HUD")
    press("Separate")
    press("Save")
    assert(not P.announcementPanel:IsShown())
    fixture("ab")
    local function toggleCalls(setting)
        P.nav[12].action()
        click("Edit HUD")
        press(setting)
        press("Save")
    end
    local panel=P.announcementPanel
    toggleUI()
    P.render()
    assert(not panel:IsShown() and not P.hud:IsShown())
    toggleUI()
    assert(panel.width==272 and P.cfg.separateAnnouncements and panel:IsShown() and not shown("Battle Alerts"))
    P.checkPanelIcon(panel,2)
    assert(panel.ui.pools.text[1].text=="Battle Alerts" and panel.ui.pools.text.used==13)
    local card=panel.ui.pools.tex[1]
    assert(card.x==0 and card.y==0 and panel.width==card.width and panel.h==card.height)
    assert(panel.ui.pools.text[1].height==28 and panel.ui.pools.text[1].x==34)
    for _,tex in ipairs(panel.ui.pools.tex) do assert(not (tex.visible and tex.height==2)) end
    P.view=1; P.render()
    assert(panel:IsShown() and panel.ui.pools.text.used==13)
    P.view=4; P.render()
    assert(panel:IsShown() and not shown("Battle Alerts"))
    P.view=1; P.render()
    assert(not panel.scripts.OnDragStart and not rawget(panel,"dragBar"))
    P.view=2
    toggleCalls("Inline")
    assert(not panel:IsShown() and announcementCount()==4)
    P.checkPanelIcon(P.hud,2)
    local previous=P.cfg.bgView
    P.cfg.bgView=2
    for _,mode in ipairs({1,4,2}) do
        local match,view=P.d.live,P.view
        cmd("edit")
        assert(L.state=="Objectives")
        press("State")
        press(L.views[mode])
        press("Save")
        assert(P.cfg.bgView==2 and P.view==view and P.d.live==match)
    end
    P.cfg.bgView=previous
    P.d.live=nil
    cmd("live")
    toggleCalls("Separate")
    assert(not panel:IsShown())
    P.d.live={map="Arathi Basin",events={},duration=30,opening=true}
    P.render()
    assert(panel:IsShown() and panel.h==28 and panel.ui.pools.text.used==2 and panel.ui.pools.text[2].text=="0")
    assert(card.x==0 and card.y==0 and panel.width==card.width and panel.h==card.height)
    assert(panel.ui.pools.text[1].height==28 and panel.ui.pools.text[1].x==34)
    assert(panel.ui.pools.text[1].text=="Battle Alerts")
    P.cfg.alertHideEmpty=true
    P.render()
    assert(not panel:IsShown())
    P.cfg.alertHideEmpty=false
    P.render()
    local emptyIcon=panel.ui.pools.hits[1]
    assert(emptyIcon.visible and emptyIcon.tip=="Unmute alert pings")
    emptyIcon.action()
    assert(P.cfg.playerPing and P.cfg.gamePing and not P.announcementsMuted() and emptyIcon.tip=="Mute alert pings")
    emptyIcon.action()
    assert(P.announcementsMuted())
    P.cfg.playerPing,P.cfg.gamePing,P.cfg.announcementsMuted=false,false,false
    event("CHAT_MSG_SYSTEM","A duel has begun.")
    P.render()
    assert(panel.ui.pools.text.used==2 and panel.ui.pools.text[2].text=="0")
    event("CHAT_MSG_BG_SYSTEM_ALLIANCE","The Alliance has taken the Farm!")
    P.render()
    assert(panel.ui.pools.text[2].text=="1" and panel.ui.pools.text[3].text=="Farm" and panel.ui.pools.text[4].text=="Alliance control")
    assert(O.report(P.d.live,"Farm 3 incoming","Scout"))
    P.render()
    assert(panel.ui.pools.text.used==8 and panel.ui.pools.text[2].text=="2" and panel.ui.pools.text[4].text=="3 Incoming")
    local labels=panel.ui.pools.text
    assert(labels[1].font==14 and labels[2].font==13 and labels[3].font==12 and labels[4].font==13 and labels[5].font==11)
    local arrival=GetTime and GetTime() or time()
    GetTime=function() return arrival+4.9 end; P.render()
    assert(panel.ui.pools.text.used==8 and panel.ui.pools.text[2].text=="2")
    GetTime=function() return arrival+5 end; P.render()
    GetTime=oldTime
    assert(panel.ui.pools.text.used==2 and panel.ui.pools.text[2].text=="0")
    cmd("testalert")
    assert(labels[2].text=="1" and labels[3].text=="Farm" and labels[4].text=="3 Incoming")
    P.d.live.result="Win"; P.render()
    assert(not panel:IsShown())
    P.d.live=nil
    GetTime=function() return arrival+10 end
    cmd("testalert")
    assert(panel:IsShown() and labels[3].text=="Farm" and labels[4].text=="3 Incoming")
    GetTime=function() return arrival+15 end
    P.render()
    assert(not panel:IsShown() and not P.d.live)
    GetTime=oldTime
    cmd("edit")
    L.state="Waiting"
    L.refresh()
    assert(L.frames[2]:IsShown() and L.frames[2].height>22 and L.frames[3]:IsShown() and not panel:IsShown())
    press("Cancel")
    toggleCalls("Inline")
    assert(not panel:IsShown())
    cmd("settings")
end
for _,sample in ipairs({{"wsg","2/3","1/3"},{"di","1100","980"},{"ab","1240","980"}}) do
    fixture(sample[1])
    P.view=1; P.render()
    assert(shown(P.d.live.bars))
    for mode=2,3 do
        P.view=mode; P.render()
        assert(not shown(P.d.live.bars) and not shown("Flag control"))
        assert(shown("Alliance") and shown("Horde") and shown(sample[2]) and shown(sample[3]))
    end
    cmd("live")
end
local saved=P.cfg.bgView
fixture("ab")
local function switch(button)
    for _,h in ipairs(P.hud.ui.pools.hits) do
        if h.visible and h.x==306 then h.scripts.OnClick(h,button); return end
    end
    error("Missing view control")
end
local fullHeight=P.hud.h
assert(not shown("First to 2,000") and not shown(P.d.live.bars) and shown("1240"))
assert(P.view==2 and shown("Stables") and shown("00:28") and not shown("Damage"))
assert(not shown("First to 2,000") and not shown(P.d.live.bars) and shown("1240"))
assert(buttons.Estimate.y<buttons.Alliance.y and buttons.Estimate.y>buttons.Stables.y)
switch("LeftButton"); assert(P.view==1 and shown("Battle Alerts") and not shown("Estimate"))
assert(shown("Est. 07:36 left") and not shown("Hold 3 bases to win at this score"))
switch("RightButton"); assert(P.view==4 and P.cfg.bgView==4 and P.hud.h>74 and P.hud.h<fullHeight)
assert(shown("1240") and shown("980") and buttons.Stables.y<buttons["Battle Alerts"].y and shown("Estimate") and shown("Win  07:36") and shown("Battle Alerts"))
switch("LeftButton"); assert(P.view==2 and P.hud.h==fullHeight)
switch("RightButton"); assert(P.view==1)
switch("LeftButton"); assert(P.view==4)
switch("LeftButton"); assert(P.view==2 and not shown("Damage"))
assert(P.cfg.bgView==2)
do
    local L=P.layout
    L.rememberView("Warsong Gulch",4)
    L.rememberView("Alterac Valley",1)
    assert(L.viewFor("Warsong Gulch")==4 and L.viewFor("Alterac Valley")==1 and L.viewFor("Arathi Basin")==2)
end
P.cfg.mapViews=nil
P.cfg.bgView=saved
P.d.live=nil
cmd("live")
-- Simulated time and chat. No live chat calls.
local t,scheduled,messages=0,{},{}
GetTime=function() return t end
C_Timer.After=function(delay,fn) table.insert(scheduled,{at=t+delay,fn=fn}) end
local function advance(dt)
    t=t+dt
    for _,job in ipairs(scheduled) do
        if not job.done and job.at<=t then job.done=true; job.fn() end
    end
end
C_ChatInfo={SendChatMessage=function(text,channel)
    assert(channel=="INSTANCE_CHAT")
    messages[#messages+1]=text
end}
local function press(name,btn)
    for _,h in ipairs(P.hud.ui.pools.hits) do
        if h.visible and type(h.tip)=="string" and h.tip:find(name.." (",1,true) and rawget(h,"action") then
            h.scripts.OnClick(h,btn or "LeftButton")
            return
        end
    end
    error("No callout control for "..name)
end
fixture("ab")
assert(shown("1240") and shown("980") and shown("Win  07:36"))
assert(announcementCount()==4 and shown("5s") and shown("3s") and shown("2s") and shown("1s"))
assert(shown("Battle Alerts") and buttons["Battle started"].y<buttons["Estimate"].y)
assert(not shown("4 active") and not shown("Kira") and not shown("Thorn"))
assert(shown("On my way") and shown("Battle started") and shown("Attack"))
advance(1); P.render()
assert(announcementCount()==3 and not shown("Rowan") and shown("4s"))
advance(3); P.render()
assert(announcementCount()==1 and shown("1s") and shown("3 Incoming"))
advance(1); P.render()
for _,mode in ipairs({1,4,2}) do
    P.view=mode
    P.render()
    assert(shown("Battle Alerts") and announcementCount()==0 and not P.announcementPanel:IsShown())
    local mute
    for _,hit in ipairs(P.hud.ui.pools.hits) do
        if hit.visible and (hit.tip=="Mute alert pings" or hit.tip=="Unmute alert pings") then mute=hit end
    end
    assert(mute and mute.action)
end
do
    local game,oldPing,n=P.d.live,P.ping,0
    P.ping=function() n=n+1 end
    P.cfg.alertHideEmpty=true
    P.render()
    assert(not shown("Battle Alerts"))
    for i=1,10 do assert(O.report(game,"Farm 3 incoming","Scout"..i)) end
    P.render()
    assert(n==1 and announcementCount()==1 and shown("3 Incoming"))
    advance(4)
    assert(O.report(game,"inc Farm 3","Scout1"))
    P.render()
    assert(n==1 and announcementCount()==1 and shown("5s") and shown("3 Incoming"))
    advance(4)
    assert(O.report(game,"Farm 3 incoming","Another scout"))
    P.render()
    assert(n==1 and announcementCount()==1 and shown("5s") and shown("3 Incoming"))
    advance(4.9)
    P.render()
    assert(shown("1s") and announcementCount()==1)
    advance(.1)
    P.render()
    assert(announcementCount()==0 and not shown("Battle Alerts"))
    local sound=P.cfg.playerPing
    P.cfg.showAnnouncements,P.cfg.playerPing=false,true
    assert(O.report(game,"Farm 3 incoming","Scout"))
    assert(O.report(game,"Farm 3 incoming","Other"))
    P.cfg.showAnnouncements,P.cfg.playerPing=true,sound
    P.render()
    assert(n==2 and announcementCount()==0)
    assert(O.report(game,"OMW ST","Scout"))
    advance(4)
    assert(O.report(game,"On my way to Stables","Other"))
    P.render()
    assert(n==3 and announcementCount()==1 and shown("On my way") and shown("5s"))
    P.cfg.alertHideEmpty=false
    P.ping=oldPing
end
fixture("ab")
assert(announcementCount()==4)
P.cfg.showAnnouncements=false
fixture("ab")
assert(not shown("Battle Alerts"))
P.cfg.showAnnouncements=true
P.d.live=nil
cmd("live")
bg=true
local function simulateMatch(code)
    P.d.live=nil
    local announcements=P.cfg.showAnnouncements
    P.cfg.showAnnouncements=false
    fixture(code)
    P.cfg.showAnnouncements=announcements
end
-- Simulate protected frames. Only verify macro attributes, never run chat.
local create=CreateFrame
local choices,launchers,reports={},{},{}
local locked=false
RegisterStateDriver=function(frame,key,condition)
    assert(not locked and key=="visibility" and condition=="[combat] hide; show")
    frame.hideInCombat=true
end
local function reportClick(b,button)
    assert(b.menu.hideInCombat==true)
    if locked or not b.visible then return end
    b.scripts.PreClick(b,button)
    local text=b:GetAttribute("macrotext1")
    assert(b:GetAttribute("type1")=="macro")
    if button=="LeftButton" and text then
        assert(text:sub(1,3)=="/i ")
        messages[#messages+1]=text:sub(4)
    end
end
InCombatLockdown=function() return locked end
SecureHandlerWrapScript=function(frame,event,control,body)
    assert(not locked)
    local original=frame.scripts[event]
    frame.scripts[event]=function(button,motion)
        if event~="OnEnter" or motion then
            setfenv(assert(loadstring(body)),{self=frame,control=control,button=button,PlayerInCombat=function() return locked end})()
        end
        if original then original(button,motion) end
    end
end
function widget:SetFrameRef(key,target) self[key]=target end
function widget:GetFrameRef(key) return self[key] end
function widget:GetAttribute(key) return rawget(self,key) end
function widget:SetAttribute(key,val)
    assert(not locked)
    self[key]=val
end
function widget:GetLeft() return 100 end
function widget:GetTop() return 700 end
function widget:GetEffectiveScale() return 1 end
CreateFrame=function(kind,name,parent,template)
    local f=create(kind,name)
    f.template=template
    if template=="SecureActionButtonTemplate" then
        f.menu=parent
        if parent.hideInCombat==true then reports[#reports+1]=f else choices[#choices+1]=f end
    end
    if template=="SecureHandlerClickTemplate" then launchers[#launchers+1]=f end
    return f
end
P.d.live=nil
cmd("test ab")
assert(not P.d.live and not P.preview and not P.layout.draft and #choices==0)
cmd("edit")
assert(P.layout.frames[1]:IsShown() and #choices==0 and not P.hud:IsShown())
cmd("edit")
do
    local hint="Click an objective timer to announce it in chat"
    local function timerIcon(asset)
        for _,tex in ipairs(P.hud.ui.pools.tex) do
            if tex.visible and tex.texturePath:find(asset..".tga",1,true) then return true end
        end
    end
    local function timerHit()
        for _,h in ipairs(reports) do
            if h.visible and h.width==19 and h.tip=="Click to announce timer in instance chat" then return h end
        end
    end
    assert(#messages==0)
    simulateMatch("ab")
    assert(not shown(hint) and timerIcon("Chat"))
    locked=true
    event("PLAYER_REGEN_DISABLED")
    assert(not shown(hint) and timerIcon("Chat"))
    locked=false
    event("PLAYER_REGEN_ENABLED")
    local h=assert(timerHit())
    assert(h.type1=="macro" and h.macrotext1:find("^/i Lumber Mill contested"))
    assert(h.width==19 and h.height==21 and h.reportGlow.width==344 and h.reportGlow.height==26)
    assert(h:GetFrameLevel()>launchers[3].defense.row:GetFrameLevel())
    local node=P.d.live.nodes[3]
    local ends=node.ends
    node.ends=time()+17
    reportClick(h,"RightButton")
    assert(#messages==0)
    reportClick(h,"LeftButton")
    assert(table.remove(messages)=="Lumber Mill contested by Horde - 00:17 remaining")
    assert(h.macrotext1=="/i Lumber Mill contested by Horde - 00:17 remaining")
    local msg=h.macrotext1:sub(4)
    O.echo(P.d.live,msg,"Other")
    O.echo(P.d.live,"unrelated",P.guid)
    P.render()
    assert(timerIcon("Chat") and not shown(hint))
    event("CHAT_MSG_INSTANCE_CHAT","Lumber Mill contested by Horde - 00:17 remaining","Player",nil,nil,nil,nil,nil,nil,nil,nil,123,"ID")
    advance(.25)
    assert(not shown(hint) and timerIcon("Check"))
    advance(2)
    P.render()
    assert(timerIcon("Chat") and not shown(hint))
    locked=true
    P.render()
    reportClick(h,"LeftButton")
    local combatTip=false
    for _,hit in ipairs(P.hud.ui.pools.hits) do
        if hit.visible and type(hit.tip)=="string" and hit.tip:find("^Live reports unavailable") then
            assert(not rawget(hit,"action"))
            combatTip=true
        end
    end
    assert(combatTip and #messages==0)
    locked=false
    node.ends=time()+12
    event("PLAYER_REGEN_ENABLED")
    h=assert(timerHit())
    assert(h.macrotext1=="/i Lumber Mill contested by Horde - 00:12 remaining")
    node.ends=time()
    reportClick(h,"LeftButton")
    P.render()
    assert(#messages==0 and not timerHit())
    node.ends=ends
    P.render()
end
assert(#launchers==5 and #choices==70)
assert(P.hud.strata=="LOW" and P.announcementPanel.strata=="LOW")
for _,launcher in ipairs(launchers) do
    assert(launcher.strata=="LOW" and launcher:GetFrameLevel()>P.hud:GetFrameLevel()+1)
    for _,wheel in ipairs({launcher.attack,launcher.defense}) do
        assert(wheel.strata=="LOW" and wheel:GetFrameLevel()>launcher:GetFrameLevel())
    end
end
assert(#reports>0)
for _,report in ipairs(reports) do
    assert(report.menu.strata=="LOW" and report.strata=="LOW")
    assert(report:GetFrameLevel()>P.hud:GetFrameLevel()+1 and report:GetFrameLevel()<choices[1].menu:GetFrameLevel())
end
do
    local live,mode,scale=P.d.live,P.view,P.cfg.scale
    assert(O.callsActive())
    cmd("edit")
    P.pressEditor("Edit scale (50–200%)")
    P.layout.input:SetText("117")
    P.layout.input.scripts.OnEnterPressed()
    assert(not O.callsActive() and P.layout.window:IsShown())
    assert(not P.hud:IsShown() and P.d.live==live and P.view==mode)
    locked=true
    P.layout.window.scripts.OnEvent(P.layout.window,"PLAYER_REGEN_DISABLED")
    assert(not P.layout.draft and not P.window:IsShown() and P.cfg.scale==scale)
    assert(P.hud:IsShown() and P.d.live==live and P.view==mode)
    cmd("edit")
    assert(not P.layout.draft)
    locked=false
    P.render()
    assert(O.callsActive())
end
do
    local bindings={}
    local function prepare(menu)
        function menu:RegisterAutoHide(delay) self.delay=delay end
        function menu:AddToAutoHide(row) assert(row==self.row and row.width==318) end
        function menu:UnregisterAutoHide() self.delay=nil end
        function menu:ClearBindings() bindings={} end
        function menu:SetBindingClick(priority,key,name,button)
            assert(priority and button=="LeftButton")
            bindings[key]=name
        end
        function menu:Show() self.visible=true; setfenv(assert(loadstring(self._onshow)),{self=self})() end
        function menu:Hide() self.visible=false; setfenv(assert(loadstring(self._onhide)),{self=self})() end
    end
    prepare(choices[1].menu)
    prepare(choices[8].menu)
    local first,second=launchers[1],launchers[2]
    local body=first.defense.row
    assert(body==first.attack.row and body.width+first.width==344 and body.height==26)
    assert(not body.scripts.OnEnter)
    P.cfg.wheelMouseOnly=true
    P.render()
    body.scripts.OnClick("LeftButton")
    assert(first.defense:IsShown() and not next(bindings) and choices[6].shortcut.text=="")
    locked=true
    P.cfg.wheelMouseOnly=false
    P.render()
    assert(first.defense.mouseOnly)
    locked=false
    P.render()
    assert(not first.defense.mouseOnly)
    body.scripts.OnClick("LeftButton")
    assert(bindings.C==choices[6].name)
    choices[7].scripts.OnClick("LeftButton")
    assert(not next(bindings))
    for _,launcher in ipairs({first,second}) do
        function launcher:IsVisible() return self.visible end
        function launcher:IsMouseOver() return true end
    end
    first.scripts.OnEnter(first,true)
    advance(.6)
    locked=true
    first.scripts.OnEnter(first,true)
    assert(not next(bindings))
    locked=false
    P.cfg.ringHover=true
    P.render()
    first.scripts.OnEnter(first,true)
    P.cfg.ringHover=false
    P.render()
    advance(.6)
    assert(not next(bindings) and not first:GetAttribute("ringHover"))
    P.cfg.ringHover=true
    P.render()
    second.scripts.OnEnter(second,true)
    advance(.3)
    second.scripts.OnLeave()
    first.scripts.OnEnter(first,true)
    advance(.25)
    assert(not choices[15].menu.visible and not next(bindings))
    first.scripts.OnLeave()
    first.scripts.OnEnter(first,true)
    advance(.49)
    assert(not next(bindings))
    advance(.02)
    assert(choices[1].menu.delay==0.4)
    for i=1,6 do assert(bindings[("12345C"):sub(i,i)]==choices[i].name) end
    choices[7].scripts.OnClick("RightButton")
    for i=1,6 do assert(bindings[("12345C"):sub(i,i)]==choices[i+7].name) end
    assert(not rawget(choices[14],"macrotext1") and not rawget(choices[14],"type1"))
    choices[13].scripts.OnEnter()
    local center=buttons.Attack
    assert(center.text=="Attack" and choices[13].macrotext1=="/i Attack ST")
    choices[13].scripts.OnLeave()
    assert(center.text=="" and choices[14].caption.text=="Cancel")
    choices[14].scripts.OnClick("LeftButton")
    assert(not next(bindings))
    first.scripts.OnEnter(first,true)
    first.scripts.OnMouseDown()
    setfenv(assert(loadstring(first._onclick)),{self=first,button="RightButton"})()
    assert(bindings.C==choices[13].name)
    choices[14].scripts.OnClick("LeftButton")
    advance(.6)
    assert(not next(bindings))
    first.scripts.OnEnter(first,true)
    first.scripts.OnHide()
    advance(.6)
    assert(not next(bindings))
    first.scripts.OnEnter(first,true)
    locked=true
    advance(.6)
    assert(not next(bindings))
    first.scripts.OnEnter(first,true)
    assert(bindings.C==choices[6].name)
    local attempts=P.metrics.chatAttempts
    choices[7].scripts.OnClick("LeftButton")
    assert(not choices[7].menu.visible and P.metrics.chatAttempts==attempts)
    first.scripts.OnEnter(first,false)
    assert(not next(bindings))
    body.scripts.OnClick("RightButton")
    assert(bindings.C==choices[13].name)
    choices[14].scripts.OnClick("LeftButton")
    assert(not next(bindings))
    locked=false
    P.cfg.ringHover=false
    P.render()
end
for i,name in ipairs({"ST","BS","LM","GM","Farm"}) do
    assert(choices[14*i-13].macrotext1=="/i "..name.." - 1 incoming")
    assert(choices[14*i-8].macrotext1=="/i "..name.." clear")
end
assert(choices[3].menu.width==182 and choices[3].menu.height==182)
for i,caption in ipairs({"1 inc","2 inc","3 inc","4 inc","5+ inc","Clear"}) do
    choices[i].scripts.OnEnter()
    assert(buttons[caption].text==caption)
    choices[i].scripts.OnLeave()
    assert(choices[7].caption.text=="Cancel")
    for j=i+1,7 do
        local a,b=choices[i],choices[j]
        assert(math.abs(a.x-b.x)*2>=a.width+b.width or math.abs(a.y-b.y)*2>=a.height+b.height)
    end
end
for _,width in ipairs({320,441,600,368}) do
    P.cfg.hudWidth=width
    P.place()
    P.render()
    assert(P.hud.width==width and launchers[1].defense.row.width+launchers[1].width==width-24)
    assert(buttons.Stables.font==12)
end
P.cfg.hudWidth=nil
assert(choices[59].macrotext1=="/i Farm - 3 incoming" and choices[59].type1=="macro")
assert(choices[62].macrotext1=="/i Farm clear")
assert(choices[61].macrotext1=="/i Farm - 5+ incoming")
advance(6)
cmd("testalert")
assert(not shown("You") and shown("3 Incoming") and #messages==0 and announcementCount()==1)
advance(6)
choices[59].scripts.PostClick(nil,"LeftButton",false)
advance(.21)
assert(not shown("You") and shown("3 Incoming") and announcementCount()==1)
event("CHAT_MSG_INSTANCE_CHAT_LEADER","Farm - 3 incoming","Player",nil,nil,nil,nil,nil,nil,nil,nil,123,"ID")
advance(.21)
assert(P.metrics.chatEchoes==1 and not shown("You") and announcementCount()==1)
do
    local function alertTooltip(expected)
        local found=false
        for _,h in ipairs(P.hud.ui.pools.hits) do
            if h.visible and type(h.tip)=="string" then
                assert(not h.tip:find("Scout") and not h.tip:find("BG Defender") and not h.tip:find("You (",1,true))
                if h.tip==expected then found=true end
            end
        end
        assert(found,expected)
    end
    alertTooltip("Farm • 3 Incoming")
    event("CHAT_MSG_RAID","BG Defender: Farm - 3 incoming","Scout")
    event("CHAT_MSG_PARTY_LEADER","inc LM 4","Scout")
    event("CHAT_MSG_RAID_WARNING","5 BS incoming","Scout")
    advance(.21)
    alertTooltip("Farm • 3 Incoming")
    assert(not shown("You") and not shown("Scout"))
    assert(announcementCount()==3 and shown("3 Incoming") and shown("4 Incoming") and shown("5 Incoming"))
    local hidden=P.metrics.chatHidden
    event("CHAT_MSG_INSTANCE_CHAT",secret,secret)
    assert(P.metrics.chatHidden==hidden+1)
    advance(6)
end
assert(launchers[5].enemy and not launchers[1].enemy)
local function modeAsset(i)
    return launchers[i].textures[2].texture:match("(%w+)%.tga$")
end
assert(modeAsset(1)=="Gear" and modeAsset(5)=="Battle")
assert(choices[66].macrotext1=="/i Attack Farm - 3 defenders")
assert(choices[69].macrotext1=="/i Attack Farm")
choices[66].scripts.OnEnter()
assert(buttons["3 def"])
choices[66].scripts.OnLeave()
local match=P.d.live
P.cfg.showAnnouncements=false
assert(not O.report(match,"Farm 3 incoming","Scout"))
event("CHAT_MSG_BG_SYSTEM_NEUTRAL","The Horde is near victory!")
P.render()
assert(not shown("Battle Alerts"))
P.cfg.showAnnouncements=true
-- Common addon messages go through the same instance-chat path as typed calls.
event("CHAT_MSG_INSTANCE_CHAT","BG Defender: Farm 3 incoming.","Scout")
advance(.21)
assert(shown("3 Incoming"))
event("CHAT_MSG_INSTANCE_CHAT_LEADER","BG Defender: On my way to Farm.","Helper")
advance(.21)
assert(shown("3 Incoming") and shown("On my way") and not shown("Helper"))
event("CHAT_MSG_INSTANCE_CHAT","BG Defender: Farm is safe.","Scout")
advance(.21)
assert(not shown("3 Incoming") and shown("Clear"))
assert(O.report(match,"3 incoming at Blacksmith (from Lumber Mill)","Scout"))
assert(O.report(match,"SAFE LM","Scout"))
P.render()
assert(shown("3 Incoming"))
assert(O.report(match,"All clear at BS","Scout"))
P.render()
assert(not shown("3 Incoming") and shown("Clear"))
for _,msg in ipairs({"2 INC @ Stables!","INCOMING 3 - Lumber Mill","INC 5+ GM","3 INC BS","[BG Defender] {skull} Help at Farm!","3 ST"}) do
    assert(O.report(match,msg,"Scout"),msg)
end
P.render()
assert(shown("Help") and shown("5+ Incoming") and announcementCount()==4)
for _,base in ipairs({"ST","LM","GM","BS","Farm"}) do assert(O.report(match,base.." safe","Scout")) end
assert(not O.report(match,"BG Defender: Farm is not safe.","Scout"))
assert(not O.report(match,"3 incoming at nowhere (from Stables)","Scout"))
assert(not O.report(match,"EFC mid","Scout"))
assert(O.report(match,"3 inc st","Kira"))
assert(O.report(match,"GM clear","Thorn"))
assert(O.report(match,"LM - 5+ incoming","Kira"))
assert(not O.report(match,"please don't attack farm","Kira"))
assert(not O.report(match,"incoming elsewhere","Kira"))
event("CHAT_MSG_INSTANCE_CHAT",secret,secret)
P.render()
assert(shown("3 Incoming") and shown("Clear") and not shown("0s") and shown("5+ Incoming") and shown("00:28"))
advance(2)
event("CHAT_MSG_INSTANCE_CHAT","ST - 4 incoming","Other")
advance(.21)
assert(shown("4 Incoming") and not shown("7 Incoming"))
assert(shown("5s") and shown("3s") and buttons["4 Incoming"].y>buttons["5+ Incoming"].y)
advance(3); P.render()
assert(announcementCount()==1 and shown("2s") and not shown("3 Incoming"))
advance(2); P.render()
assert(not shown("4 Incoming") and shown("Battle Alerts") and announcementCount()==0)
locked=true
match.nodes[1].state="Horde"
P.render()
assert(buttons["R"] and not launchers[1].enemy and modeAsset(1)=="Battle")
advance(6)
assert(#messages==0 and #choices==70)
toggleUI()
assert(P.hud:IsShown() and launchers[1].visible)
locked=false
P.render()
assert(not P.hud:IsShown() and not launchers[1].visible)
toggleUI()
assert(P.hud:IsShown())
assert(launchers[1].enemy)
match.team=0
P.render()
assert(not launchers[1].enemy and launchers[2].enemy and modeAsset(1)=="Gear")
P.view=1; P.render()
assert(not launchers[1].visible)
for _,pair in ipairs({{"av","TP"},{"wsg","A flag"},{"di","Mid flag"}}) do
    simulateMatch(pair[1])
    local other=P.d.live
    local actionable=0
    for _,node in ipairs(other.nodes) do
        if node.state~="Destroyed" then actionable=actionable+1 end
    end
    for i,launcher in ipairs(launchers) do
        assert(launcher:IsShown()==(i<=actionable))
        if launcher.visible then
            local row=launcher.defense.row
            local full=pair[1]~="av" or i==actionable
            assert(row.width+launcher.width==(full and 344 or 162),pair[1].." row "..i)
            assert(row.height==26 and row.strata=="LOW")
        end
    end
    for i=7,#choices,7 do
        local cancel=choices[i]
        assert(cancel.x==0 and cancel.y==0 and cancel.caption.text=="Cancel")
        assert(not cancel:GetAttribute("type1") and not cancel:GetAttribute("macrotext1"))
        choices[i-1].scripts.OnEnter()
        assert(cancel.caption.text=="Cancel")
        choices[i-1].scripts.OnLeave()
    end
    local target=({av="IBT",wsg="A flag",di="Ship"})[pair[1]]
    if pair[1]=="di" then
        assert(choices[13].macrotext1=="/i Attack Ship")
        assert(choices[15].macrotext1=="/i Tower - 1 incoming")
        assert(O.report(other,"Attack Tower","Scout"))
        assert(O.report(other,"Attack SC","Scout"))
        assert(O.report(other,"AT clear","Scout"))
    end
    local enemyIndex=({av=7,wsg=1,di=1})[pair[1]]
    if pair[1]=="wsg" then other.nodes[2].state="Home"; other.nodes[2].ends=nil; P.render() end
    assert(launchers[enemyIndex].enemy and modeAsset(enemyIndex)=="Battle")
    if pair[1]=="wsg" then
        local team=other.team
        for faction=0,1 do
            other.team=faction
            P.render()
            assert(launchers[2-faction].enemy and not launchers[1+faction].enemy)
            for i,flag in ipairs({"Alliance flag","Horde flag"}) do
                local home,carrier="83bfff","ff8995"
                if i==2 then home,carrier=carrier,home end
                for _,action in ipairs({"returned","picked up","dropped","captured","returned"}) do
                    send(other,i==1 and "HORDE" or "ALLIANCE","The "..flag.." was "..action.."!")
                    P.render()
                    local row,icon,bar
                    local asset=action=="picked up" and i==1+faction and "CapturedFlag.tga" or "Season.tga"
                    for _,label in ipairs(P.hud.ui.pools.text) do
                        if label.visible and label.x==42 and label.text==flag then row=label end
                    end
                    assert(row and row.rgb==home,flag.." "..action)
                    local sweeps=P.hud.ui.pools.sweeps
                    assert(sweeps.used==(action=="picked up" and 1 or 0))
                    if action=="picked up" then
                        assert(sweeps[1]:IsShown() and sweeps[1].y==row.y-22 and sweeps[1].height==2)
                    else assert(not sweeps[1]:IsShown()) end
                    for _,t in ipairs(P.hud.ui.pools.tex) do
                        if t.visible and t.x<18 and math.abs(t.y-row.y)<1 and t.texturePath:find(asset,1,true) then icon=t end
                        if t.visible and t.x==42 and t.y==row.y-22 and t.drawOrder==-1 then bar=t end
                    end
                    assert(icon and icon.tint==home)
                    if action=="returned" then assert(bar and bar.tint=="ffffff" and bar.alpha==.5)
                    elseif action=="picked up" then assert(bar and bar.tint==carrier and bar.alpha==1) end
                    assert(launchers[i].enemy==(i==2-faction))
                end
            end
            send(other,"HORDE","The Alliance flag was picked up!")
            send(other,"ALLIANCE","The Horde flag was picked up!")
            P.render()
            local sweeps=P.hud.ui.pools.sweeps
            assert(sweeps.used==2 and sweeps[1].y~=sweeps[2].y)
            local glow=sweeps[1]
            local start=glow.x
            glow.scripts.OnUpdate(glow,.5)
            local moved=glow.x
            assert(moved>start and moved+glow.width<=324 and glow.alpha>0)
            P.render()
            assert(sweeps[1]==glow and glow.x==moved)
            glow.scripts.OnUpdate(glow,1.5)
            assert(glow.x==start)
            send(other,"NEUTRAL","The flags are now placed at their bases.")
            P.render()
            assert(not glow:IsShown() and not sweeps[2]:IsShown())
            local macros={}
            for _,button in ipairs(choices) do
                if button.macrotext1 then macros[button.macrotext1]=true end
            end
            for _,message in ipairs({"EFC out our Tun","EFC up their Ramp","FC out their GY","FC up our Tun","FC at our Roof","EFC at their FR","FC mid"}) do
                assert(macros["/i "..message],message)
                assert(O.report(other,message,"Scout"))
            end
            assert(O.report(other,"EFC from their tunnel","Scout"))
            assert(O.report(other,"FC to our flag room","Scout"))
            P.render()
            assert(announcementCount()==4 and not shown("EFC out our Tun") and shown("FC Mid"))
            assert(shown("EFC from their Tun") and shown("FC to our FR"))
            advance(10)
            assert(O.report(other,"BG Defender: EFC our GY side.","Scout"))
            assert(O.report(other,"BG Defender: FC mid.","Scout"))
            P.render()
            assert(shown("EFC our GY") and shown("FC Mid"))
            assert(O.report(other,faction==1 and "A flag safe" or "H flag safe","Scout"))
            P.render()
            assert(shown("EFC our GY") and shown("FC Mid") and shown("Clear"))
            assert(O.report(other,faction==1 and "H flag safe" or "A flag safe","Scout"))
        end
        other.team=team
    end
    event("CHAT_MSG_INSTANCE_CHAT","BG Defender: "..target.." 2 incoming.","Other")
    advance(.21)
    assert(shown("2 Incoming"))
    event("CHAT_MSG_INSTANCE_CHAT_LEADER",target.." clear","Other")
    advance(.21)
    assert(shown("Clear") and not shown("2 Incoming"))
    assert(O.report(other,"Attack "..target.." - 3 defenders","Other"))
    P.render()
    assert(shown("ATK 3"))
    advance(10)
    P.render()
    assert(not shown("ATK 3"))
    local found=false
    for _,button in ipairs(choices) do
        local expected=pair[1]=="wsg" and "EFC out our Tun" or pair[2].." - 1 incoming"
        if button.macrotext1=="/i "..expected then found=true end
    end
    assert(found)
end
P.d.live=nil
P.render()
for _,button in ipairs(launchers) do assert(not button.visible) end
assert(#messages==0)
do
    local function share(tip)
        for _,h in ipairs(reports) do
            if h.visible and type(h.tip)=="string" and (h.tip==tip or tip~="Click to announce timer in instance chat" and h.tip:find(tip,1,true)==1) then
                reportClick(h,"RightButton")
                assert(#messages==0)
                reportClick(h,"LeftButton")
                assert(#messages==1)
                return table.remove(messages)
            end
        end
        error("Missing "..tip)
    end
    local function estimateIcon(asset)
        for _,tex in ipairs(P.hud.ui.pools.tex) do
            if tex.visible and tex.x>330 and tex.y<buttons.Estimate.y and tex.y>buttons.Estimate.y-23
                and tex.texturePath:find(asset..".tga",1,true) then return true end
        end
    end
    local function confirmEstimate(message)
        assert(estimateIcon("Chat"))
        O.echo(P.d.live,message,"Other")
        P.render()
        assert(estimateIcon("Chat"))
        event("CHAT_MSG_INSTANCE_CHAT",message,"Player",nil,nil,nil,nil,nil,nil,nil,nil,123,"ID")
        advance(.25)
        assert(estimateIcon("Check"))
        advance(2)
        P.render()
        assert(estimateIcon("Chat"))
    end
    local estimateTip="Click to announce estimate in instance chat"
    simulateMatch("ab")
    local message=share(estimateTip)
    assert(message=="Estimated 07:36 left (Win).")
    confirmEstimate(message)
    assert(not shown("You") and shown("Estimate • Win 07:36") and announcementCount()==1)
    assert(share("Announce|nMinimum")==message)
    confirmEstimate(message)
    P.view=4
    P.render()
    assert(share(estimateTip)==message and not O.callsActive())
    P.view=2
    simulateMatch("di")
    message=share(estimateTip)
    assert(message=="Estimated 07:30 left (Win).")
    assert(shown("Aim for about 2 bases to win at this score"))
    confirmEstimate(message)
    assert(share("Announce|nApproximate")==message)
    confirmEstimate(message)
    assert(share("Click to announce timer in instance chat"):find("Ruins contested"))
    for _,code in ipairs({"ab","di"}) do
        simulateMatch(code)
        local game,manager=P.d.live,C_UIWidgetManager
        local firstY=buttons[game.nodes[1].name].y
        game.bars=nil
        local base=game.nodes[1].name
        game.nodes[1].state="Unknown"
        local pair={shownState=1,leftText="995",rightText="|cffffffff1,124 / 2,000|r",
            leftTooltip="Horde",rightTooltip="Alliance"}
        C_UIWidgetManager={GetTopCenterWidgetSetID=const(1),
            GetAllWidgetsBySetID=const({{widgetID=9},{widgetID=10}}),
            GetDoubleIconAndTextWidgetVisualizationInfo=function(id) if id==9 then return pair end end,
            GetDoubleStateIconRowVisualizationInfo=function(id)
                if id==10 then return {shownState=1,leftIcons={{iconState=1,state1Tooltip=base}}} end
            end}
        local function refresh()
            event("UPDATE_UI_WIDGET",{widgetID=9})
            advance(.21)
        end
        locked=true
        refresh()
        assert(game.bars=="1124 / 995" and shown("1124") and shown("995"))
        assert(game.nodes[1].state=="Alliance")
        pair.shownState=0
        refresh()
        assert(buttons[base].y==firstY,code.." objectives moved in combat")
        locked=false
        P.render()
        assert(game.bars=="1124 / 995" and not O.forecast(game,1124,995))
        if code=="di" then assert(shown("Waiting for score update")) end
        assert(not estimateIcon("Chat") and not estimateIcon("Check"))
        assert(buttons[base].y==firstY+19,code.." stalled forecast should use one row")
        P.view=1
        P.render()
        for _,l in ipairs(P.hud.ui.pools.text) do
            assert(not (l.visible and tostring(l.text):match("^Est%. .+ left$")))
        end
        P.view=2
        pair.shownState,pair.leftText,pair.rightText=1,"1000","900"
        refresh()
        assert(game.bars=="1124 / 995")
        pair.leftText,pair.rightText="1000","1250"
        locked=true
        refresh()
        assert(buttons[base].y==firstY+19,code.." objectives moved on recovery in combat")
        locked=false
        P.render()
        assert(game.bars=="1250 / 1000" and shown("1250") and shown("1000"))
        C_UIWidgetManager=manager
    end
    do
        local game=P.d.live
        for team=0,1 do
            game.team=team
            local function checkFlag(side,action,rgb)
                send(game,side,"The flag was "..action.."!")
                P.render()
                for _,label in ipairs(P.hud.ui.pools.text) do
                    if label.visible and label.x==42 and label.text=="Center flag" then
                        assert(label.rgb==rgb)
                        local ours=side==(team==1 and "ALLIANCE" or "HORDE")
                        local asset=action=="picked up" and ours and "CapturedFlag.tga" or "Season.tga"
                        local found
                        for _,t in ipairs(P.hud.ui.pools.tex) do
                            if t.visible and t.x<18 and math.abs(t.y-label.y)<1 and t.texturePath:find(asset,1,true) then found=true end
                        end
                        assert(found,asset)
                        local sweeps=P.hud.ui.pools.sweeps
                        assert(sweeps.used==(action=="picked up" and 1 or 0))
                        assert(sweeps[1]:IsShown()==(action=="picked up"))
                        if action=="returned" or action=="picked up" then
                            local bar
                            for _,t in ipairs(P.hud.ui.pools.tex) do
                                if t.visible and t.x==42 and t.y==label.y-22 and t.drawOrder==-1 then bar=t end
                            end
                            assert(bar and bar.tint==rgb and bar.alpha==(action=="returned" and .5 or 1),action)
                        end
                        return
                    end
                end
                error("Missing center flag row")
            end
            checkFlag("HORDE","picked up","ff8995")
            checkFlag("NEUTRAL","dropped","ffffff")
            checkFlag("ALLIANCE","picked up","83bfff")
            checkFlag("ALLIANCE","captured","ffffff")
            assert(shown("Respawn 20–25s"))
            assert(share("Click to announce estimated flag respawn in instance chat"):find("Respawn 20–25s",1,true))
            checkFlag("NEUTRAL","returned","ffffff")
        end
    end
    simulateMatch("wsg")
    local manager=C_UIWidgetManager
    local game=P.d.live
    game.bars=nil
    local pair={shownState=1,leftText="1",rightText="|cffffffff2 / 3|r",leftTooltip="Horde",rightTooltip="Alliance"}
    C_UIWidgetManager={GetTopCenterWidgetSetID=const(1),GetAllWidgetsBySetID=const({{widgetID=9}}),
        GetDoubleIconAndTextWidgetVisualizationInfo=function(id) if id==9 then return pair end end}
    event("UPDATE_UI_WIDGET",{widgetID=9})
    advance(.21)
    assert(game.bars=="2 / 1" and shown("2/3") and shown("1/3"))
    local flags={}
    for _,t in ipairs(P.hud.ui.pools.tex) do
        if t.visible and math.abs(t.y-buttons["2/3"].y+32.6)<1 then
            if t.texturePath:find("CapturedFlag.tga",1,true) then flags[#flags+1]=t.tint
            elseif t.texturePath:find("Season.tga",1,true) then flags[#flags+1]="empty" end
        end
    end
    assert(table.concat(flags,",")=="83bfff,83bfff,empty,ff8995,empty,empty",table.concat(flags,","))
    pair.shownState=0
    O.update(game)
    assert(game.bars=="2 / 1")
    C_UIWidgetManager=manager
    assert(share("Announce|nFlag score"):find("1 capture to win"))
    assert(share("Click to announce timer in instance chat"):find("Horde flag dropped"))
    send(game,"ALLIANCE","Scout captured the Horde flag!")
    P.render()
    assert(shown("Respawn 10–14s") and not game.nodes[1].ends and game.nodes[2].ends==time()+14)
    assert(share("Click to announce estimated flag respawn in instance chat")=="Horde flag - Respawn 10–14s (estimated)")
    local saved=now
    now=now+11
    send(game,"ALLIANCE","Scout captured the Horde flag!")
    P.render()
    assert(shown("Respawn 0–3s"))
    send(game,"NEUTRAL","The flags are now placed at their bases.")
    assert(not game.nodes[1].ends and not game.nodes[2].ends)
    now=saved
    simulateMatch("av")
    assert(shown("Icewing") and not shown("Click an objective timer to announce it in chat"))
    assert(share("Announce|nAlliance"):find("Fortifications remaining"))
    assert(share("Click to announce timer in instance chat"):find("contested"))
    advance(.21)
    assert(not shown("You") and announcementCount()==2)
    local names={"DB North","DB South","Icewing","Stonehearth","Iceblood","Tower Point","East Frostwolf","West Frostwolf",
        "Aid Station","Stormpike","Stonehearth","Snowfall Graveyard","Iceblood","Frostwolf","Relief Hut"}
    for _,node in ipairs(P.d.live.nodes) do
        node.state,node.ends,node.span="Contested",time()+60,120
    end
    P.render()
    for _,name in ipairs(names) do assert(shown(name),name) end
end
-- Replay an event storm using the deferred timer mock.
simulateMatch("ab")
local renders,scans,rosters=0,0,0
local render=P.render
P.render=function() renders=renders+1; render() end
C_AreaPoiInfo.GetAreaPOIForMap=function() scans=scans+1; return {} end
GetNumBattlefieldScores=function() rosters=rosters+1; return 0 end
local before=#scheduled
for i=1,1000 do
    event("UPDATE_UI_WIDGET",{widgetID=2})
    event("AREA_POIS_UPDATED")
    event("UPDATE_BATTLEFIELD_SCORE")
end
assert(#scheduled==before+1 and renders==0)
advance(.21)
assert(renders==1 and scans==1 and rosters==1)
event("UPDATE_BATTLEFIELD_SCORE")
P.d.live=nil
advance(.21)
assert(renders==1 and rosters==1)
-- Restricted collections can occur at the list, row or nested icon level.
local blocked=setmetatable({{}},{__index=function() error("restricted field") end})
canaccesstable=function(x) return x~=blocked end
assert(P.read(const(blocked))==nil)
manager.GetAllWidgetsBySetID=const(blocked)
assert(not O.scores(ab,{}))
manager.GetDoubleStateIconRowVisualizationInfo=const({shownState=1,leftIcons=blocked,rightIcons={blocked}})
assert(not O.widget(ab,2))
assert(renders==1 and #messages==0)
assert(P.metrics.restricted>=3 and P.metrics.widgets>=1000 and P.metrics.renders>0)
P.copy:Hide()
cmd("debug")
assert(not P.copy:IsShown())
table.insert(P.unavailable,"TEST_EVENT")
P.nav[15].action()
for _,label in ipairs(P.window.ui.pools.text) do
    assert(not label.visible or (label.text~="Callout practice" and label.text~="TEST_EVENT"))
end
assert(buttons["Export CSV"].visible and buttons["Start"].visible)
assert(buttons["Open report"].visible and not P.layout.draft)
cmd("edit")
for _,label in ipairs(P.layout.window.ui.pools.text) do
    assert(not label.visible or label.text~="Diagnostics")
end
cmd("edit")
P.nav[11].action()
cmd("debug")
assert(P.window:IsShown() and buttons["Open report"].visible)
local report=buttons["Open report"]
for _,hit in ipairs(P.window.ui.pools.hits) do
    if hit.visible and hit.x==report.x and hit.y==report.y then hit.action(); break end
end
assert(P.copy:IsShown() and P.copy.edit.text:find("TEST_EVENT"))
table.remove(P.unavailable)
assert(P.copy.edit.text:find("chatFailures") and not P.copy.edit.text:find("Player"))
P.copy:Hide()
cmd("export")
assert(P.copy.edit.text:find("timestamp,map"))
bg=false
for i=1,65 do now=now+60; P.tick() end
assert(#P.d.performance==60 and P.d.performance[60].at==now)
-- A full history, four maps and repeated visits to idle pages.
do
    local A=P.analytics
    local maps={"Arathi Basin","Warsong Gulch","Darkspear Islands","Alterac Valley"}
    P.d.matches={}
    for i=1,2000 do
        local r={ended=now-2000+i,map=maps[1+i%4],result=i%2==0 and "Win" or "Loss",
            honorGained=10,duration=60,wait=20,damageDone=i,team=1}
        if i>1900 then r.rows={{name="Example",faction=i%2}} end
        P.d.matches[i]=r
    end
    local last=P.d.matches[2000]
    P.d.matches[1996].rp=0
    last.rp=12
    A.changed(last)
    assert(A.summary(5).byMap[maps[1]].rpHour==360)
    assert(A.summary(5).byMap[maps[2]].rpHour==nil)
    last.rp=18
    A.changed(last)
    assert(A.summary(5).byMap[maps[1]].rpHour==540)
    local full=A.summary(5)
    assert(full.n==2000 and full.w==1000 and full.hour==600 and full.q==2000)
    assert(full.best.damageDone==last and full.byMap[maps[1]].n==500 and #A.maps(full)==4)
    assert(full.matches[1]==last and A.players==nil)
    -- Late rosters refresh the scoreboard without rebuilding match totals.
    local revision=A.detailRevision
    last.rows={{name="Late",faction=1}}
    A.changed(last)
    assert(A.summary(5)==full and full.matches[1].rows[1].name=="Late" and A.detailRevision==revision+1)
    P.view=3
    P.window:Show()
    for _,page in ipairs({2,3,6}) do
        visit(page)
        P.render() -- warm the HUD session cache before measuring idle refreshes
        local pages,builds=P.metrics.pages,P.metrics.summaries
        for i=1,60 do now=now+1; P.render() end
        assert(P.metrics.pages==pages and P.metrics.summaries==builds)
    end
    visit(2)
    local pages=P.metrics.pages
    last.honorGained=40
    A.changed(last)
    P.render()
    assert(P.metrics.pages==pages+1 and A.summary(5).h==20030)
    local all=A.summary(5)
    P.startSession()
    assert(A.summary(1).n==0 and A.summary(5)==all)
    local nextMatch={ended=now,map=maps[1],result="Win"}
    table.remove(P.d.matches,1)
    table.insert(P.d.matches,nextMatch)
    A.changed(nextMatch)
    assert(A.summary(1).n==1 and A.summary(5).n==2000)
    local today=A.summary(2)
    assert(today.n>=1 and today.expires>now)
    now=today.expires
    assert(A.summary(2).n==0)
    for period,span in ipairs({604800,2592000}) do
        now=nextMatch.ended+span
        assert(A.summary(period+2).n==1)
        now=now+1
        assert(A.summary(period+2).n==0)
    end
end
assert(loadfile("test-world.lua"))(P)
print("passed")
