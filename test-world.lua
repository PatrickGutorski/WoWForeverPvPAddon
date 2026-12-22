-- End-of-suite Forever client fixtures. Exercise the same handlers as live events.
local P=...
local W=P.world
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
P.preview,P.d.live,P.duel,P.d.encounters=nil,nil,nil,nil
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
assert(#W.tick()==0)
inside=false
P.cfg.sound_enemy,P.cfg.sound_stealth,P.cfg.sound_kos=true,true,true
add(1)
add(2)
assert(#W.tick()==2 and not P.d.encounters)
emit("UNIT_SPELLCAST_SUCCEEDED","nameplate1",nil,1856)
delayed()
assert(#played==1 and played[1]==8959)
assert(W.tick()[1].warning=="Vanish")
W.draw()
assert(W.panel:IsShown())
W.mark(P.d,W.near["Player-2"],W.reasons[2])
assert(W.tick()[1].guid=="Player-2")
assert(not next(W.list({team=0})))
assert(not next(W.list({team=1,realm="Another"})))
P.cfg.onlyKos=true
assert(#W.tick()==2)
now=now+15
assert(#W.tick()==1)
P.cfg.onlyKos=false
inCombat=true
emit("PLAYER_REGEN_DISABLED")
W.tick()
W.tick()
assert(#P.d.encounters==1 and P.d.encounters[1].result=="Encounter")
emit("PARTY_KILL","Player-other","Player-2")
assert(#P.d.encounters==1)
emit("PARTY_KILL",P.guid,"Player-1")
assert(#P.d.encounters==1 and P.d.encounters[1].result=="Victory")
inCombat=false
emit("PLAYER_REGEN_ENABLED")
now=now+4
C_DeathRecap={GetRecapEvents=function() return {
    {sourceGUID="Creature-1",sourceFlags=64,timestamp=now,overkill=42},
    {sourceGUID="Player-2",sourceFlags=64,timestamp=now,overkill=0},
    {sourceGUID="Player-4",sourceFlags=64,timestamp=now,sourceName="Second",overkill=-1},
    {sourceGUID="Player-5",sourceFlags=64,timestamp=now-80,sourceName="Stale",overkill=1}
} end}
emit("PLAYER_DEAD")
delayed()
assert(#P.d.encounters==3 and P.d.encounters[2].result=="Death" and P.d.encounters[3].result=="Encounter")
emit("PLAYER_ENTERING_WORLD")
now=now+5
add(1)
remove(1)
now=now+1
add(1)
now=now+2
assert(not W.tick()[1].warning)
remove(1)
now=now+2
assert(W.tick()[1].warning=="Possible stealth")
add(1)
assert(not W.tick()[1].warning)
close=false
W.tick()
remove(1)
now=now+2
assert(not W.tick()[1].warning)
now=now+14
assert(#W.tick()==0)
W.navigate(2)
W.navigate(3)
assert(W.search:IsShown())
W.search:SetText("Enemy")
W.searchChanged()
W.mark(P.d,P.d.encounters[2],nil)
assert(not next(W.list(P.d)))
W.preview=now+15
W.draw()
assert(W.panel:IsShown() and #P.d.encounters==3 and not next(W.list(P.d)))
now=now+16
W.draw()
assert(not W.panel:IsShown())
local function click(ui,tip)
    for _,h in ipairs(ui.pools.hits) do
        if h.visible and h.tip==tip then h.action(); return end
    end
    error("Missing "..tip)
end
SlashCmdList.FOREVERPVPCONTROL("settings")
click(P.window.ui,"World PvP")
P.window.scripts.OnMouseWheel(P.window,-6)
W.navigate(2)
click(P.window.ui,"Battlegrounds")
click(P.window.ui,"World PvP")
W.navigate(2,false,"Player-2")
W.edit={owner=P.d,player=P.d.encounters[2]}
W.navigate(3,true)
W.navigate(3)
-- Restricted identity, crowd removals, aura access and logging preferences.
emit("PLAYER_ENTERING_WORLD")
now=now+5
local secret={}
issecretvalue=function(v) return v==secret end
players.nameplate1=secret
add(1)
assert(#W.tick()==0)
players.nameplate1="Player-1"
close=true
add(1)
add(2)
remove(1)
remove(2)
remove(3)
now=now+2
for _,e in ipairs(W.tick()) do assert(not e.warning) end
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
