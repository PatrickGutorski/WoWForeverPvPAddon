-- End-of-suite Forever client fixtures. Exercise the same handlers as live events.
local P=...
local W=P.world
local function scan() W.scan(); return W.rows() end
local now=1700000000
time=function() return now end
local inside,inCombat,close,dead=false,false,true,false
local players={nameplate1="Player-1",nameplate2="Player-2"}
IsInInstance=function() return inside end
UnitGUID=function(u) return players[u] end
UnitIsPlayer=function(u) return players[u]~=nil end
UnitFactionGroup=function(u) return u=="nameplate3" and "Alliance" or "Horde" end
UnitNameUnmodified=function(u) return players[u] and "Enemy "..players[u] end
UnitClass=function() return "Rogue","ROGUE" end
UnitIsDeadOrGhost=function() return dead end
UnitIsUnit=function(u) return u=="nameplate1target" end
UnitAffectingCombat=function() return inCombat end
UnitCanAttack=function() return true end
CheckInteractDistance=function() return close end
P.d.live,P.duel,P.d.encounters=nil,nil,nil
P.team,P.d.team,P.cfg.worldFree=1,1,true
P.guid="Player-self"
local played={}
PlaySound=function(id) played[#played+1]=id end
local delayed
C_Timer.After=function(_,fn) delayed=fn end
local function emit(...) W.event(nil,...) end
local function add(n) emit("NAME_PLATE_UNIT_ADDED","nameplate"..n) end
local function remove(n) emit("NAME_PLATE_UNIT_REMOVED","nameplate"..n) end
emit("PLAYER_ENTERING_WORLD")
now=now+4
players.nameplate3="Player-3"
add(3)
assert(not next(W.near))
inside=true
add(1)
assert(#scan()==0)
inside=false
P.cfg.sound_enemy,P.cfg.sound_stealth,P.cfg.sound_kos=true,true,true
add(1)
add(2)
assert(#scan()==2 and not P.d.encounters)
emit("UNIT_SPELLCAST_SUCCEEDED","nameplate1",nil,1856)
delayed()
assert(#played==1 and played[1]==8959)
assert(scan()[1].warning=="Vanish")
W.draw()
assert(W.panel:IsShown())
W.mark(P.d,W.near["Player-2"],W.reasons[2])
assert(scan()[1].guid=="Player-2")
assert(not next(W.list({team=0})))
assert(not next(W.list({team=1,realm="Another"})))
P.cfg.onlyKos=true
assert(#scan()==2)
now=now+15
assert(#scan()==1)
P.cfg.onlyKos=false
inCombat=true
event("PLAYER_REGEN_DISABLED")
emit("PLAYER_REGEN_DISABLED")
scan()
scan()
assert(#P.d.encounters==1 and P.d.encounters[1].result=="Encounter")
assert(P.encounter==now)
emit("PARTY_KILL","Player-other","Player-2")
assert(#P.d.encounters==1)
emit("PARTY_KILL",P.guid,"Player-1")
assert(#P.d.encounters==1 and P.d.encounters[1].result=="Victory")
inCombat=false
emit("PLAYER_REGEN_ENABLED")
assert(not P.encounter)
now=now+4
C_DeathRecap={GetRecapEvents=function() return {
    {sourceGUID="Creature-1",sourceFlags=64,timestamp=now,overkill=42},
    {sourceGUID="Player-2",sourceFlags=64,timestamp=now,overkill=0},
    {sourceGUID="Player-4",sourceFlags=64,timestamp=now,sourceName="Second",overkill=-1},
    {sourceGUID="Player-5",sourceFlags=64,timestamp=now-80,sourceName="Stale",overkill=1}
} end}
event("PLAYER_DEAD")
delayed()
assert(not P.encounter and not W.deathPending)
C_DeathRecap.GetRecapEvents=function() return {} end
event("PLAYER_DEAD")
delayed()
delayed()
assert(not W.deathPending and P.d.log==nil)
assert(#P.d.encounters==3 and P.d.encounters[2].result=="Death" and P.d.encounters[3].result=="Encounter")
emit("PLAYER_ENTERING_WORLD")
now=now+5
add(1)
remove(1)
now=now+1
add(1)
now=now+2
assert(not scan()[1].warning)
assert(not P.cfg.infer)
remove(1)
now=now+2
assert(not scan()[1].warning)
add(1)
now=now+3
scan()
P.cfg.infer=true
remove(1)
now=now+2
assert(scan()[1].warning=="Possible stealth")
add(1)
assert(not scan()[1].warning)
close=false
scan()
remove(1)
now=now+2
assert(not scan()[1].warning)
now=now+14
assert(#scan()==0)
W.navigate(1)
W.navigate(2)
assert(W.search:IsShown())
W.search:SetText("Enemy")
W.searchChanged()
W.mark(P.d,P.d.encounters[2],nil)
assert(not next(W.list(P.d)))
P.layout.open(3)
W.draw()
assert(P.layout.frames[3]:IsShown() and not W.panel:IsShown() and #P.d.encounters==3 and not next(W.list(P.d)))
now=now+16
W.draw()
assert(P.layout.frames[3]:IsShown())
P.layout.close(false)
assert(W.panel:IsShown() and #W.rows()==0)
local function click(ui,tip)
    for _,h in ipairs(ui.pools.hits) do
        if h.visible and h.tip==tip then h.action(); return end
    end
    error("Missing "..tip)
end
SlashCmdList.FOREVERPVPCONTROL("settings")
P.nav[13].action()
click(P.window.ui,"Tracking")
P.window.scripts.OnMouseWheel(P.window,-6)
P.nav[2].action()
for _,h in ipairs(P.window.ui.pools.hits) do
    assert(not h.visible or (h.tip~="Kill on Sight" and h.tip~="Encounters"))
end
P.nav[6].action()
click(P.window.ui,"Kill on Sight")
assert(W.search:IsShown())
click(P.window.ui,"Encounters")
assert(not W.search:IsShown())
for _,h in ipairs(P.window.ui.pools.hits) do
    assert(not h.visible or h.tip~="World PvP settings")
end
local function hasSetting(title)
    for _,label in ipairs(P.window.ui.pools.text) do
        if label.visible and label.text==title then return true end
    end
    return false
end
do
    local rivals=W.rivals({encounters={{guid="one",name="Rival",at=1,result="Death"},
        {guid="one",name="Rival",at=2,result="Victory"},{guid="one",name="Rival",at=3,result="Encounter"},
        {guid="two",name="Rival",at=4,result="Death"}}})
    assert(#rivals==2 and rivals[1].total==3 and rivals[1].wins==1 and rivals[1].deaths==1 and rivals[1].last.at==3)
    click(P.window.ui,"Rivals")
    assert(hasSetting("Victories") and hasSetting("Deaths"))
    click(P.window.ui,"View encounters with Enemy Player-1")
    assert(W.filter=="Player-1" and hasSetting("Victory") and not hasSetting("Death"))
    click(P.window.ui,"Encounters")
end
P.nav[13].action()
assert(hasSetting("Track encounters") and not hasSetting("Visible rows"))
assert(hasSetting("Threat Tracker"))
click(P.window.ui,"Enemy alerts")
assert(hasSetting("Stealth warnings") and hasSetting("Stealth sound"))
do
    local ui=P.window.ui
    local labels,icons={},0
    for _,label in ipairs(ui.pools.text) do
        if label.visible and label.text=="Play" then labels[#labels+1]=label end
    end
    for _,t in ipairs(ui.pools.tex) do
        if t.visible and type(t.texturePath)=="string" and t.texturePath:match("Play%.tga$") then icons=icons+1 end
    end
    assert(#labels==3 and icons==3)
    local button
    for _,h in ipairs(ui.pools.hits) do
        if h.visible and h.width==84 and h.y==labels[1].y then button=h end
    end
    local enabled=P.cfg.sound_enemy
    button.action()
    assert(played[#played]==3175 and P.cfg.sound_enemy==enabled)
    assert(labels[1].rgb=="0b1220" and labels[2].rgb=="f2f6ff" and labels[3].rgb=="f2f6ff")
    local first=delayed
    button.action()
    first()
    assert(labels[1].rgb=="0b1220")
    delayed()
    assert(labels[1].rgb=="f2f6ff")
end
P.nav[14].action()
assert(hasSetting("Remember filters"))
P.nav[15].action()
assert(hasSetting("Match export") and hasSetting("Start a new session") and hasSetting("Diagnostics"))
assert(not hasSetting("Activity & export") and not hasSetting("Show all panels") and not hasSetting("Restore area rules"))
for _,hit in ipairs(P.window.ui.pools.hits) do
    assert(not hit.visible or hit.tip~="Diagnostics")
end
P.nav[13].action()
assert(hasSetting("Stealth sound") and not hasSetting("Track encounters"))
assert(not W.search:IsShown())
add(2)
W.draw()
do
    local function choose(ui,title)
        for _,label in ipairs(ui.pools.text) do
            if label.visible and label.text==title then
                for _,hit in ipairs(ui.pools.hits) do
                    if hit.visible and hit.y==label.y then hit.action("LeftButton"); return end
                end
            end
        end
        error("Missing reason menu item "..title)
    end
    local function context()
        W.panel.ui.pools.hits[1].action("RightButton")
        assert(W.menu:IsShown())
        for _,reason in ipairs(W.reasons) do
            local found=false
            for _,label in ipairs(W.menu.ui.pools.text) do
                if label.visible and label.text==reason then found=true end
            end
            assert(found,reason)
        end
    end
    local watch=W.list(P.d)
    local count=#P.d.encounters
    context()
    choose(W.menu.ui,"Ganking")
    assert(watch["Player-2"].reason=="Ganking" and not W.menu:IsShown() and hasSetting("Stealth sound"))
    context()
    choose(W.menu.ui,"Revenge")
    assert(watch["Player-2"].reason=="Revenge")
    context()
    choose(W.menu.ui,"Remove from KoS")
    assert(not next(watch))
    context()
    choose(W.menu.ui,"View encounters")
    assert(W.filter=="Player-2" and not W.search:IsShown())
    click(P.window.ui,"Add to Kill on Sight")
    assert(W.dropdown:IsShown())
    local dropdown=W.dropdown
    assert(dropdown.width==dropdown.trigger.width and dropdown.width<=214)
    assert(dropdown.strata=="FULLSCREEN_DIALOG" and dropdown:GetFrameLevel()>dropdown.trigger:GetFrameLevel())
    local result
    for _,label in ipairs(P.window.ui.pools.text) do
        if label.visible and label.text=="Death" then result=label end
    end
    assert(result and result.width>=90 and result.x+result.width<dropdown.trigger.x)
    choose(W.dropdown.ui,"Rival")
    assert(not W.dropdown:IsShown() and W.filter=="Player-2" and watch["Player-2"].reason=="Rival")
    click(P.window.ui,"Kill on Sight")
    assert(W.search:IsShown() and hasSetting("Rival"))
    local query=W.search:GetText()
    click(P.window.ui,"Change Kill on Sight reason")
    choose(W.dropdown.ui,"Corpse camping")
    assert(hasSetting("Corpse camping") and W.search:GetText()==query)
    click(P.window.ui,"Change Kill on Sight reason")
    W.dropdown.scripts.OnEvent(W.dropdown)
    assert(not W.dropdown:IsShown())
    local other={guid="Player-99",name="Enemy Other",at=watch["Player-2"].at-30}
    W.mark(P.d,other,"Griefing")
    P.refresh()
    assert(hasSetting("Griefing") and hasSetting("Corpse camping"))
    click(P.window.ui,"Change Kill on Sight reason")
    W.searchChanged()
    assert(not W.dropdown:IsShown())
    click(P.window.ui,"Remove from KoS")
    assert(not watch["Player-2"] and watch[other.guid].reason=="Griefing")
    assert(not hasSetting("Corpse camping") and hasSetting("Griefing"))
    click(P.window.ui,"Remove from KoS")
    assert(not next(watch) and #P.d.encounters==count and W.search:IsShown())
end
inside=true
local previous=#P.d.encounters
event("PLAYER_DEAD")
assert(#P.d.encounters==previous and not W.deathPending and P.d.log==nil)
inside=false
-- Restricted identity, crowd removals, aura access and logging preferences.
emit("PLAYER_ENTERING_WORLD")
now=now+5
local secret={}
issecretvalue=function(v) return v==secret end
players.nameplate1=secret
add(1)
assert(#scan()==0)
players.nameplate1="Player-1"
close=true
add(1)
add(2)
remove(1)
remove(2)
remove(3)
now=now+2
for _,e in ipairs(scan()) do assert(not e.warning) end
add(1)
C_UnitAuras={GetAuraDataByIndex=function(_,i)
    if i==1 then return {spellId=secret} end
    if i==2 then return {spellId=1784} end
end}
emit("UNIT_AURA","nameplate1")
assert(W.near["Player-1"].warning=="Stealth")
C_UnitAuras.GetAuraDataByIndex=function() end
emit("UNIT_AURA","nameplate1")
assert(not W.near["Player-1"].warning)
P.cfg.worldLog=false
emit("PARTY_KILL",P.guid,"Player-1")
assert(#P.d.encounters==3)
P.cfg.worldLog=true
P.duel=now
emit("PARTY_KILL",P.guid,"Player-2")
assert(#P.d.encounters==3)
P.duel=nil
for i=1,505 do
    emit("PLAYER_REGEN_DISABLED")
    emit("PARTY_KILL",P.guid,"Player-2")
end
assert(#P.d.encounters==500)

-- Recovery scans, including nameplates that existed before a reload.
emit("PLAYER_ENTERING_WORLD")
now=now+5
P.d.encounters={}
P.cfg.onlyKos=false
P.cfg.nearby=true
P.cfg.worldFree=true
P.cfg.sound_enemy,P.cfg.sound_kos,P.cfg.sound_stealth=false,false,false
local scans,groupScans,raid=0,0,false
local plates={{namePlateUnitToken="nameplate1"}}
C_NamePlate={GetNamePlates=function() scans=scans+1; return plates end}
IsInRaid=function() return raid end
GetNumSubgroupMembers=function() groupScans=groupScans+1; return 1 end
GetNumGroupMembers=function() groupScans=groupScans+1; return 1 end
UnitIsVisible=function(u) return players[u]~=nil end
P.cfg.nearby,P.cfg.worldLog=false,false
for i=1,60 do W.scan() end
assert(scans==0 and groupScans==0 and not W.plateStats)
P.cfg.worldLog=true
W.scan()
assert(scans==1 and groupScans==1)
emit("PLAYER_ENTERING_WORLD")
scans,groupScans=0,0
P.cfg.nearby=true
players.party1target="Player-20"
players.raid1target="Player-21"
players.target=players.nameplate1
UnitIsUnit=function(u) return u=="nameplate1target" or u=="targettarget" end
local names={["Player-1"]="Shadow Fang",["Player-2"]="Frostbite",["Player-20"]="Rival",["Player-21"]="Blade"}
local shortOnly=false
UnitNameUnmodified=function(u)
    local guid=players[u]
    if guid=="Player-1" then
        if shortOnly then return "Shadow" end
        return "Shadow","Fang"
    end
    if guid=="Player-20" then return "Shadow","Vale" end
    return names[guid]
end
local healthReads=0
UnitHealth=function() healthReads=healthReads+1; return 72 end
UnitHealthMax=function() healthReads=healthReads+1; return 100 end
GetGuildInfo=function() return "Watch" end
local locked=false
InCombatLockdown=function() return locked end
local b=W.targets[1]
assert(W.panel.strata=="LOW" and W.menu.strata==W.panel.strata)
for _,button in ipairs(W.targets) do
    assert(button.strata==W.panel.strata)
    assert(button:GetFrameLevel()>W.panel:GetFrameLevel()+1)
    assert(button:GetFrameLevel()<W.menu:GetFrameLevel())
    for _,method in ipairs({"SetFrameStrata","SetFrameLevel","SetAttribute","SetPoint","ClearAllPoints","SetScale","SetSize","Hide","Show"}) do
        local original=button[method]
        button[method]=function(self,...)
            assert(not locked,method.." during combat")
            return original(self,...)
        end
    end
end
local function label(value)
    for _,t in ipairs(W.panel.ui.pools.text) do
        if t.visible and t.text==value then return t end
    end
end
scan()
assert(W.near["Player-1"].guild=="Watch" and W.near["Player-20"] and groupScans==1)
W.draw()
W.draw()
assert(scans==1 and healthReads==0 and label("Targets you"))
P.checkPanelIcon(W.panel,3)
assert(label("Threat Tracker").font==14 and label("Shadow Fang").font==12)
assert(not label("72%") and not label("Health bars"))
assert(b:IsShown() and b:GetAttribute("macrotext1")=="/targetexact Shadow Fang")
assert(b.width==P.objectives.hudWidth and b.height==26)
for _,width in ipairs({320,600}) do
    P.cfg.worldWidth=width
    W.draw()
    assert(b.width==width and W.panel.width==width and label("Shadow Fang").font==12)
end
P.cfg.worldWidth=nil
W.draw()
do
    local function click(button,down)
        b.scripts.PreClick(b,button,down)
        local text=b:GetAttribute("macrotext1")
        b.scripts.PostClick(b,button,down)
        assert(b:GetAttribute("macrotext1")=="/targetexact Shadow Fang")
        return text
    end
    assert(click("LeftButton",true)=="/targetexact Shadow Fang")
    assert(click("RightButton",false)=="/targetexact Shadow Fang")
    assert(click("LeftButton",false)=="/ping [@target,nocombat,harm,nodead] 5")
    players.target=players.party1target
    assert(click("LeftButton",false)=="/targetexact Shadow Fang")
    players.target=nil
    assert(click("LeftButton",false)=="/targetexact Shadow Fang")
    players.target=players.nameplate1
end
assert(b:GetAttribute("type1")=="macro" and label("Shadow Vale"))
assert(W.targets[2]:GetAttribute("macrotext1")=="/targetexact Shadow Vale")
do
    local enemy=W.near["Player-1"]
    local saved,zone,subzone,x,y=GameTooltip,enemy.zone,enemy.subzone,enemy.x,enemy.y
    enemy.zone,enemy.subzone,enemy.x,enemy.y="Current zone","Current subzone",.321,.456
    P.d.encounters[1]={guid=enemy.guid,at=now-60,zone="Previous zone"}
    local lines={}
    GameTooltip=CreateFrame()
    function GameTooltip:AddLine(line) lines[#lines+1]=line end
    b.scripts.OnEnter(b)
    assert(GameTooltip:GetText():find("Shadow Fang",1,true))
    local text=table.concat(lines,"|")
    assert(text:find("Left-click to ping this enemy",1,true) and text:find("Right-click to manage",1,true))
    assert(text:find("1 encounter") and text:find("Last encounter") and text:find("Watch"))
    assert(not text:find("zone") and not text:find("32.1",1,true))
    GameTooltip,enemy.zone,enemy.subzone,enemy.x,enemy.y=saved,zone,subzone,x,y
    P.d.encounters[1]=nil
end
assert(not next(P.d.encounters))
P.layout.open(3)
W.draw()
assert(not b:IsShown() and not b:GetAttribute("macrotext1") and not W.panel:IsShown())
P.layout.close(false)
assert(b:IsShown() and b:GetAttribute("macrotext1")=="/targetexact Shadow Fang")
-- Target and mouseover events arrive before the next scan. Neither should
-- move the clicked row or reassign a different enemy under the pointer.
do
    local firstY,secondY=label("Shadow Fang").y,label("Shadow Vale").y
    now=now+1
    players.target=players.party1target
    emit("PLAYER_TARGET_CHANGED")
    assert(W.units.target=="Player-20")
    assert(label("Shadow Fang").y==firstY and label("Shadow Vale").y==secondY)
    assert(b:GetAttribute("macrotext1")=="/targetexact Shadow Fang")
    assert(W.targets[2]:GetAttribute("macrotext1")=="/targetexact Shadow Vale")
    players.mouseover=players.target
    emit("UPDATE_MOUSEOVER_UNIT")
    players.target=nil
    emit("PLAYER_TARGET_CHANGED")
    assert(not W.units.target and label("Shadow Vale").y==secondY)
    players.mouseover=nil
    players.target=players.nameplate1
    emit("PLAYER_TARGET_CHANGED")
    assert(label("Shadow Fang").y==firstY)
end
shortOnly=true
scan()
W.draw()
assert(label("Shadow Fang") and b:GetAttribute("macrotext1")=="/targetexact Shadow Fang")
shortOnly=false
assert(groupScans==1 and not label("72%"))
locked=true
-- Only readable, unambiguous chat targets get a marker, even in combat.
do
    local widget=getmetatable(W.panel)
    local oldTexture,oldAtlas=C_Texture,widget.SetAtlas
    C_Texture={GetAtlasInfo=function(atlas) return {name=atlas} end}
    function widget:SetAtlas(atlas) self:SetTexture(atlas) end
    local function marker(kit)
        for _,t in ipairs(W.panel.ui.pools.tex) do
            if t.visible and t.texturePath=="Ping_Marker_Icon_"..kit then return t end
        end
    end
    local y=label("Shadow Vale").y
    local target=W.near["Player-20"]
    emit("CHAT_MSG_PING","Attack here!","Shadow Vale")
    emit("CHAT_MSG_PING","Attack Shadow Vales")
    emit("CHAT_MSG_PING","Attack Shadow")
    emit("CHAT_MSG_PING","Shadow Fang and Shadow Vale")
    W.near["Player-99"]={name=target.name}
    emit("CHAT_MSG_PING","Attack Shadow Vale")
    W.near["Player-99"]=nil
    assert(not target.ping and not W.near["Player-1"].ping)
    emit("CHAT_MSG_PING","|A:Ping_Marker_Icon_Attack:16:16|a |cff00ff00|Hplayer:Shadow Vale|h[Shadow Vale]|h|r")
    assert(marker("Attack").y==y-3 and label("Shadow Vale").y==y)
    assert(b:GetAttribute("macrotext1")=="/targetexact Shadow Fang")
    assert(target.ping.expires==now+8)
    emit("CHAT_MSG_PING","Assist Shadow Vale!")
    assert(not marker("Attack") and marker("Assist").y==y-3)
    target.ping.expires=now
    W.draw()
    assert(not marker("Assist"))
    emit("CHAT_MSG_PING","[Shadow Vale]")
    assert(target.ping.kit=="Unknown")
    target.ping=nil
    C_Texture,widget.SetAtlas=oldTexture,oldAtlas
end
b.scripts.PreClick(b,"LeftButton",false)
assert(b:GetAttribute("shift-type1")=="macro")
assert(b:GetAttribute("shift-macrotext1")=="/ping [@target,combat,harm,nodead] 1")
b.scripts.PostClick(b,"LeftButton",false)
W.mark(P.d,W.near["Player-20"],"Rival")
plates[2]={namePlateUnitToken="nameplate2"}
scan()
W.draw()
assert(W.pinned and b:GetAttribute("macrotext1")=="/targetexact Shadow Fang")
assert(label("Frostbite") and not W.targets[3]:IsShown())
raid=true
now=now+2
scan()
W.draw()
assert(W.near["Player-21"] and groupScans==2)
W.mark(P.d,W.near["Player-2"],"Ganking")
locked=false
emit("PLAYER_REGEN_ENABLED")
scan()
W.draw()
assert(not W.pinned and b:GetAttribute("macrotext1")=="/targetexact Frostbite")
P.cfg.worldClick=false
W.draw()
assert(not b:IsShown() and healthReads==0)
do
    local enemy=W.near["Player-2"]
    local oldLevel=enemy.level
    enemy.level=UnitLevel("player")+3
    W.draw()
    assert(label(tostring(enemy.level)).rgb=="ff8995" and not label("Ganking"))
    local found=false
    local tip={SetText=function() end,AddLine=function(_,line) if line=="Ganking" then found=true end end}
    for _,hit in ipairs(W.panel.ui.pools.hits) do
        if hit.visible and hit.y==label("Frostbite").y then hit.tip(tip) end
    end
    assert(found)
    enemy.level=oldLevel
end
P.cfg.worldClick=true
local cvar="0"
C_CVar={GetCVar=function() return cvar end,SetCVar=function(k,v) assert(k=="nameplateShowEnemies"); cvar=v end}
assert(W.nameplatesOff())
for _,option in ipairs(W.settings()) do if option[2]=="Enemy nameplates off" then option[5]() end end
assert(not W.nameplatesOff())

-- Known opposing race, friendly race and inaccessible names on uncached kills.
GetSubZoneText=function() return "The Strand" end
C_Map.GetPlayerMapPosition=function() return {GetXY=function() return .4,.7 end} end
GetPlayerInfoByGUID=function(guid)
    return "Warrior","WARRIOR","Race",guid=="Player-31" and "Human" or "Orc",2,
        guid=="Player-32" and secret or "Opponent","Realm"
end
emit("PARTY_KILL",P.guid,"Player-30")
emit("PARTY_KILL",P.guid,"Player-31")
emit("PARTY_KILL",P.guid,"Player-32")
local log=P.d.encounters
assert(#log==1 and log[1].guid=="Player-30" and log[1].class=="WARRIOR")
assert(log[1].subzone=="The Strand" and log[1].x==.4 and log[1].y==.7)
local hit={sourceGUID="Player-2",sourceFlags=64,timestamp=now,overkill=0,spellName="Frostbolt"}
C_DeathRecap.GetRecapEvents=function() return {} end
event("PLAYER_DEAD")
delayed()
C_DeathRecap.GetRecapEvents=function() return {hit} end
delayed()
assert(#log==2 and log[2].spell=="Frostbolt" and log[2].result=="Death")
emit("PLAYER_REGEN_DISABLED")
event("PLAYER_DEAD")
delayed()
assert(#log==2 and not W.deathPending)
now=now+5
event("PLAYER_DEAD")
delayed()
delayed()
assert(#log==2 and not W.deathPending and P.d.log==nil)

-- Visibility is independent of panel placement and open-world logging.
do
    local L=P.layout
    local kind="none"
    IsInInstance=function() return kind~="none",kind end
    local map=123
    C_Map.GetBestMapForUnit=function() return map end
    P.cfg.hidden,P.cfg.nearby,P.cfg.showAnnouncements=false,true,true
    P.cfg.separateAnnouncements,P.cfg.worldFree=false,false
    P.uiHidden,P.d.live=nil,nil
    local function check(hud,calls,enemies)
        P.render()
        assert(P.hud:IsShown()==hud,L.area().." HUD")
        assert(P.announcementPanel:IsShown()==calls,L.area().." calls")
        assert(W.panel:IsShown()==enemies,L.area().." enemies")
    end
    emit("PLAYER_ENTERING_WORLD")
    map=1453
    W.near={}
    check(true,false,false)
    L.toggleArea(P.cfg,3,"city")
    check(true,false,true)
    assert(label("No enemies detected") and not label("0"))
    L.toggleArea(P.cfg,3,"city")
    map=123
    add(1)
    check(true,false,true)
    assert(label("1").y==label("Threat Tracker").y)
    for id=1453,1458 do map=id; check(true,false,false) end
    map=123
    for _,v in ipairs({"party","raid"}) do kind=v; check(false,false,false) end
    kind="pvp"
    P.d.live={map="Arathi Basin",duration=30,opening=true,events={}}
    P.view=2
    P.cfg.separateAnnouncements=true
    check(true,true,false)
    P.nav[12].action()
    click(P.window.ui,"Battlegrounds • Battle Alerts")
    check(true,false,false)
    P.cfg.separateAnnouncements=false
    P.objectives.report(P.d.live,"Farm 3 incoming","Scout")
    local function inline()
        for _,label in ipairs(P.hud.ui.pools.text) do
            if label.visible and label.text=="Battle Alerts" then return true end
        end
    end
    P.render()
    assert(not inline())
    click(P.window.ui,"Battlegrounds • Battle Alerts")
    assert(inline())
    click(P.window.ui,"Battlegrounds • Battle Alerts")
    assert(not inline())
    P.nav[13].action()
    click(P.window.ui,"Panel")
    click(P.window.ui,"Battlegrounds • Threat Tracker")
    -- Late join, no usable faction, and units with a different home faction
    -- from the side they are playing for in the current battleground.
    do
        local faction,hostile=UnitFactionGroup,UnitIsEnemy
        local oldMatch,oldRows=P.teamMatch,P.teamRows
        UnitFactionGroup=function() return nil end
        UnitIsEnemy=function(_,unit) return unit=="nameplate1" end
        emit("PLAYER_ENTERING_WORLD")
        P.teamMatch,P.teamRows=P.d.live,nil
        add(1)
        check(true,false,true)
        assert(label("Shadow Fang"))
        emit("PLAYER_ENTERING_WORLD")
        P.teamRows={
            {guid="Player-1",name="Shadow Fang",side=1},
            {guid="Player-2",name="Frostbite",side=0},
            {guid="Player-70",name="Ember Vale",side=0,class="MAGE"},
            {guid="Player-71",name="Other Enemy",side=0},
        }
        players.nameplate2="Player-2"
        add(1)
        local getGUID=UnitGUID
        UnitGUID=function(u) if u~="nameplate2" then return getGUID(u) end end
        add(2)
        UnitGUID=getGUID
        assert(not W.near["Player-1"] and W.near["Player-2"])
        emit("CHAT_MSG_PING","Threatening alert: Shadow Fang")
        assert(not W.near["Player-1"])
        emit("CHAT_MSG_PING","Threatening alert: Ember Vale")
        assert(label("Ember Vale") and W.near["Player-70"].ping.kit=="Threat")
        assert(not W.near["Player-71"])
        now=now+8
        scan()
        assert(not W.near["Player-70"])
        -- Reload in Warsong with a nameplate already on screen, no add
        -- event, no selected enemy, and no group target to mask a missed scan.
        local oldPlayers,oldPlates,oldMap=players,plates,P.d.live.map
        P.d.live.map="Warsong Gulch"
        players={nameplate2="Player-2"}
        plates={{GetUnit=function() return "nameplate2" end}}
        emit("PLAYER_ENTERING_WORLD")
        scan()
        W.draw()
        assert(label("Frostbite") and W.units.nameplate2=="Player-2","WSG reload missed GetUnit plate")
        plates={{unitToken="nameplate2"},{GetUnit=function() error("unavailable") end}}
        now=now+16
        scan()
        assert(W.near["Player-2"].at==now,"WSG lost a visible nameplate")
        local output,previous=nil,print
        print=function(line) output=(output or "")..line end
        SlashCmdList.FOREVERPVPCONTROL("threats")
        print=previous
        assert(output:find("Enemy plates 1") and output:find("Rows 1") and not output:find("Frostbite"))
        emit("PLAYER_ENTERING_WORLD")
        plates={}
        players.nameplate2=nil
        add(2)
        assert(not W.near["Player-2"])
        players.nameplate2="Player-2"
        scan()
        assert(W.units.nameplate2=="Player-2")
        remove(2)
        scan()
        assert(not W.units.nameplate2 and W.plateStats.units==0)
        -- Five plates, four restricted identities. Only two of those
        -- four are hostile players. Nothing may bind to a recycled token.
        do
            local guid,player,hostile,name,rawName=UnitGUID,UnitIsPlayer,UnitIsEnemy,UnitName,UnitNameUnmodified
            players={nameplate1="Player-1",nameplate2="Player-5",nameplate3="Player-6",
                nameplate4="Player-7",nameplate5="Player-8"}
            for i=1,5 do plates[i]={unitToken="nameplate"..i} end
            UnitGUID=function(u) if u=="nameplate1" then return guid(u) elseif players[u] then return secret end end
            UnitIsPlayer=function(u) return players[u]~=nil and u~="nameplate5" end
            UnitIsEnemy=function(_,u) return u~="nameplate4" end
            local oldFriend=UnitIsFriend
            UnitIsFriend=function(_,u) return u=="nameplate4" end
            UnitNameUnmodified=function() return secret end
            local isSecret=issecretvalue
            issecretvalue=function(v) return v=="Display Only" or isSecret(v) end
            UnitName=function(u) if u=="nameplate2" then return "Silver","Wind" end return "Display Only" end
            emit("PLAYER_ENTERING_WORLD")
            local contacts=scan()
            assert(#contacts==2,"restricted WSG enemy plates missing")
            assert(not next(W.near) and W.plateStats.temporary==2)
            W.draw()
            assert(label("Silver Wind") and label("Display Only") and b:IsShown())
            assert(b:GetAttribute("ping-receiver") and b:GetIsPingable())
            assert(b:GetTargetInfo().guid==secret)
            b.scripts.PreClick(b,"LeftButton",false)
            assert(b:GetAttribute("macrotext1")=="/ping 5")
            b.scripts.PostClick(b,"LeftButton",false)
            locked=true
            W.draw()
            b.scripts.PreClick(b,"LeftButton",false)
            assert(b:GetAttribute("macrotext1")=="/ping 1")
            b.scripts.PostClick(b,"LeftButton",false)
            remove(2)
            assert(not b:GetIsPingable() and not b:GetTargetInfo().guid)
            add(2)
            W.draw()
            assert(b:GetIsPingable() and b:GetTargetInfo().guid==secret)
            locked=false
            assert(W.temporary.nameplate3.name=="Enemy player")
            -- A plate can expose a different token spelling and have an
            -- unreadable GUID or player test during battleground combat.
            local human,attack=UnitIsHumanPlayer,UnitCanAttack
            players.NAMEPLATE6="Player-9"
            plates[6]={unitToken="NAMEPLATE6"}
            UnitIsPlayer=function(u) if u=="NAMEPLATE6" then return secret end return players[u]~=nil and u~="nameplate5" end
            UnitIsHumanPlayer=function(u) return u=="NAMEPLATE6" end
            UnitIsEnemy=function(_,u) return u=="nameplate3" end
            UnitIsFriend=function(_,u) return u=="nameplate4" end
            UnitCanAttack=function(_,u) return u=="nameplate2" end
            assert(#scan()==3 and W.temporary.NAMEPLATE6 and W.temporary.nameplate2)
            locked=true
            W.draw()
            local fallback
            for _,hit in ipairs(W.panel.ui.pools.hits) do
                if hit.visible and hit.pingEnemy==W.temporary.NAMEPLATE6 then fallback=hit end
            end
            assert(fallback and fallback:GetIsPingable() and fallback:GetTargetInfo().guid==secret)
            assert(fallback.tip:find("ping key") and not W.targets[3]:IsShown())
            locked=false
            assert(not W.temporary.nameplate4 and not W.temporary.nameplate5)
            assert(W.plateStats.noID==5 and W.plateStats.npc==1 and W.plateStats.friendly==1)
            local treat,npc=UnitTreatAsPlayerForDisplay,UnitIsNPCAsPlayer
            UnitIsHumanPlayer=function() return secret end
            UnitTreatAsPlayerForDisplay=function() return true end
            UnitIsNPCAsPlayer=function() return false end
            assert(#scan()==3)
            UnitIsNPCAsPlayer=function() return true end
            assert(#scan()==2 and W.plateStats.unknownPlayer==1)
            UnitTreatAsPlayerForDisplay,UnitIsNPCAsPlayer=treat,npc
            players.target="Player-5"
            emit("PLAYER_TARGET_CHANGED")
            assert(W.temporary.target and #W.rows()==2)
            local all=plates
            remove(2)
            plates={}
            assert(#scan()==1 and W.rows()[1].plate=="target")
            players.target=nil
            emit("PLAYER_TARGET_CHANGED")
            assert(#W.rows()==0)
            plates=all
            plates[6],players.NAMEPLATE6=nil,nil
            assert(#scan()==2)
            UnitIsFriend,UnitIsHumanPlayer,UnitCanAttack=oldFriend,human,attack
            issecretvalue=isSecret
            P.cfg.onlyKos=true
            assert(#W.rows()==0)
            P.cfg.onlyKos=false
            remove(3)
            assert(#W.rows()==1)
            plates[3]=nil
            UnitGUID,UnitIsPlayer,UnitIsEnemy,UnitName,UnitNameUnmodified=guid,player,hostile,name,rawName
            players.nameplate2="Player-2"
            players.nameplate4,players.nameplate5=nil,nil
            assert(#scan()==1 and W.near["Player-2"] and not next(W.temporary))
            W.draw()
            assert(not b:GetAttribute("ping-receiver") and b:GetAttribute("macrotext1")=="/targetexact Frostbite")
            emit("PLAYER_ENTERING_WORLD")
        end
        players,plates,P.d.live.map=oldPlayers,oldPlates,oldMap
        P.teamMatch={}
        emit("CHAT_MSG_PING","Threatening alert: Ember Vale")
        assert(not W.near["Player-70"])
        P.teamMatch,P.teamRows=oldMatch,oldRows
        UnitFactionGroup,UnitIsEnemy=faction,hostile
        emit("PLAYER_ENTERING_WORLD")
    end
    add(1)
    check(true,false,true)
    emit("PARTY_KILL",P.guid,"Player-1")
    assert(#log==2)
    P.cfg.separateAnnouncements=false
    -- Enable every area using the individual panel pages.
    for i,name in ipairs({"Battle HUD","Battle Alerts","Threat Tracker"}) do
        P.nav[10+i].action()
        for _,area in ipairs(L.areas) do
            if not L.enabled(i,area[1]) then click(P.window.ui,area[2].." • "..name) end
        end
    end
    P.nav[11].action()
    click(P.window.ui,"Battlegrounds • Battle HUD")
    add(1)
    check(false,true,true)
    P.d.live=nil
    for _,v in ipairs({"party","raid","none"}) do
        kind=v
        add(1)
        check(true,true,true)
    end
    map=1453
    check(true,true,true)
    P.cfg.visibility=nil
    check(true,false,false)
    kind="raid"
    check(false,false,false)
end
