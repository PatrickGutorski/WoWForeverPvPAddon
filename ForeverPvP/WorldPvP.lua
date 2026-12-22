local _,P=...
local read=P.read
local W={revision=0,reasons={"Ganking","Corpse camping","Low-level killing","Griefing",
    "Attacked while fighting mobs","Outnumbered","Rival","Revenge"}}
P.world=W
local function field(t,k) return t[k] end
local function safe(t,k) return read(field,t,k) end
local function allowed()
    return P.d and not P.d.live and not P.preview and not P.duel and read(IsInInstance)==false
end
local function reset()
    P.encounter=nil
    W.near,W.units,W.fight,W.alert,W.ended={}, {}, {},nil,nil
    W.pending,W.removedAt,W.removed,W.massRemoval=nil,0,0,nil
    W.generation=(W.generation or 0)+1
end
reset()
function W.list(d)
    local key=(d.realm or GetRealmName())..":"..tostring(d.team)
    P.db.watch=P.db.watch or {}
    P.db.watch[key]=P.db.watch[key] or {}
    return P.db.watch[key]
end
local function snapshot(e)
    return {guid=e.guid,name=e.name,class=e.class,level=e.level,zone=e.zone,at=e.at}
end
function W.mark(d,e,reason)
    local list=W.list(d)
    local v=list[e.guid] or snapshot(W.near[e.guid] or e)
    v.reason=reason
    if reason then list[e.guid]=v else list[e.guid]=nil end
    W.revision=W.revision+1
end
local function record(e,result)
    if not e or not e.name then return end
    if P.cfg.worldLog==false then return end
    local now=time()
    if W.ended and now-W.ended>2 then W.fight={}; W.ended=nil end
    local row=W.fight[e.guid]
    if row and row.result==result then return true end
    if not row then
        local log=P.d.encounters or {}
        P.d.encounters=log
        row=snapshot(e)
        if #log>=500 then table.remove(log,1) end
        log[#log+1]=row
        W.fight[e.guid]=row
    end
    row.at,row.zone=now,read(GetRealZoneText)
    if result~="Encounter" or not row.result then row.result=result end
    W.revision=W.revision+1
    return true
end
local function recap(at,gen)
    if gen~=W.generation or not allowed() or not C_DeathRecap then return end
    local hits=read(C_DeathRecap.GetRecapEvents)
    if type(hits)~="table" then return end
    local attributed=false
    for i=1,#hits do
        local hit=safe(hits,i)
        local guid,flags,stamp=safe(hit,"sourceGUID"),safe(hit,"sourceFlags"),safe(hit,"timestamp")
        if guid and guid:match("^Player%-") and flags and bit.band(flags,64)~=0
            and stamp and stamp>=at-30 and stamp<=at+2 then
            local e=W.near[guid] or {guid=guid,name=safe(hit,"sourceName")}
            local fatal=(safe(hit,"overkill") or -1)>=0
            if record(e,fatal and "Death" or "Encounter") and fatal then attributed=true end
        end
    end
    return attributed
end
function W.onDeath(unattributed)
    P.encounter=nil
    if not allowed() or not C_DeathRecap or P.cfg.worldLog==false then return unattributed() end
    local at,gen=time(),W.generation
    C_Timer.After(.5,function()
        if not recap(at,gen) then unattributed() end
    end)
end

-- Map ping, ready check and raid warning.
local sounds={enemy=3175,kos=8960,stealth=8959}
function W.play(kind)
    read(PlaySound,sounds[kind],"SFX")
end
local function notify(e,kind)
    if P.cfg.nearby==false or not P.cfg["sound_"..kind] or W.pending=="stealth" then return end
    local now=time()
    if kind=="enemy" then
        if P.cfg.onlyKos or W.pending or now-(W.lastEnemy or -100)<15 then return end
        W.lastEnemy=now
    elseif kind=="kos" then
        if now-(e.lastKos or -100)<60 then return end
        e.lastKos=now
    end
    W.pending=kind
    if not W.queued then
        W.queued=true
        C_Timer.After(.15,function()
            if W.pending and allowed() then W.play(W.pending) end
            W.pending,W.queued=nil,nil
        end)
    end
end
local spells={[1784]="Stealth",[1785]="Stealth",[1786]="Stealth",[1787]="Stealth",
    [1856]="Vanish",[1857]="Vanish",[26889]="Vanish",[5215]="Prowl",[6783]="Prowl",
    [9913]="Prowl",[20580]="Shadowmeld"}
local function warn(e,label,possible)
    local now=time()
    if P.cfg.stealth==false or not label or e.dead then return end
    local cooling=now-(e.warned or -100)<10
    if cooling and (possible or not e.possible) then return end
    e.warning,e.possible,e.warned=label,possible,now
    W.alert=e
    if not cooling then notify(e,"stealth") end
end
local function aura(u,e)
    if not C_UnitAuras or not C_UnitAuras.GetAuraDataByIndex or P.cfg.stealth==false then return end
    for i=1,40 do
        local a=read(C_UnitAuras.GetAuraDataByIndex,u,i,"HELPFUL")
        if not a then break end
        local label=spells[safe(a,"spellId")]
        if label then
            if not e.aura then warn(e,label) end
            e.aura=label
            return
        end
    end
    if e.aura then e.aura,e.warning=nil,nil end
end
local function observe(u)
    W.units[u]=nil
    if not read(UnitIsPlayer,u) or read(UnitIsVisible,u)==false then return end
    local faction=read(UnitFactionGroup,u)
    if faction~=(P.team==1 and "Horde" or "Alliance") then return end
    local id=read(UnitGUID,u)
    local name=read(UnitNameUnmodified,u) or read(UnitName,u)
    if not id or not name then return end
    local now=time()
    local e=W.near[id] or {guid=id}
    local fresh=not e.at or now-e.at>=15
    W.units[u],W.near[id]=id,e
    e.at,e.name,e.zone=now,name,read(GetRealZoneText)
    e.class=select(2,read(UnitClass,u)) or e.class
    e.level=read(UnitLevel,u) or e.level
    e.dead=read(UnitIsDeadOrGhost,u)
    if e.possible or e.dead or fresh then e.warning,e.possible,e.aura=nil,nil,nil end
    e.lost=nil
    if u:match("^nameplate") and (e.class=="ROGUE" or e.class=="DRUID") then
        e.close=read(CheckInteractDistance,u,3) and now or nil
    end
    local watch=W.list(P.d)[id]
    if watch then
        watch.at,watch.zone,watch.name,watch.level,watch.class=now,e.zone,name,e.level,e.class
    end
    if fresh and not e.dead then
        notify(e,watch and "kos" or "enemy")
        aura(u,e)
    end
    -- A sighting or targeting alone is never evidence of a fight.
    if not e.dead and not W.fight[id] and read(UnitAffectingCombat,"player") and read(UnitAffectingCombat,u)
        and read(UnitIsUnit,u.."target","player") and read(UnitCanAttack,"player",u) then
        P.encounter=P.encounter or now
        record(e,"Encounter")
    end
    return e
end
local tokens={PLAYER_TARGET_CHANGED="target",PLAYER_FOCUS_CHANGED="focus",UPDATE_MOUSEOVER_UNIT="mouseover"}
function W.event(_,event,a,b,c)
    if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD" or event=="ZONE_CHANGED_NEW_AREA"
        or event=="DUEL_REQUESTED" or event=="DUEL_FINISHED" then
        reset()
        W.ready=time()+3
        return
    end
    if event:match("^UNIT_") and not W.units[a] then return end
    if not allowed() then return end
    if tokens[event] then observe(tokens[event])
    elseif event=="NAME_PLATE_UNIT_ADDED" then observe(a)
    elseif event=="NAME_PLATE_UNIT_REMOVED" then
        local e=W.near[W.units[a]]
        W.units[a]=nil
        if e and not e.dead and e.close and time()-e.close<=1 and time()>=(W.ready or 0) then
            e.lost=time()
        end
        local now=time()
        if now-W.removedAt>1 then W.removed=0 end
        W.removedAt,W.removed=now,W.removed+1
        if W.removed>=3 then W.massRemoval=now end
    elseif event=="PLAYER_REGEN_DISABLED" then
        W.fight,W.ended={},nil
        observe("target")
    elseif event=="PLAYER_REGEN_ENABLED" then
        W.ended=time()
        P.encounter=nil
    elseif event=="PARTY_KILL" then
        local e=W.near[b]
        if e then
            e.dead,e.warning=true,nil
            if a and (a==P.guid or a==read(UnitGUID,"pet")) then record(e,"Victory") end
        end
    elseif W.units[a] then
        local e=W.near[W.units[a]]
        if event=="UNIT_SPELLCAST_SUCCEEDED" then warn(e,spells[c])
        elseif event=="UNIT_AURA" then aura(a,e)
        elseif event=="UNIT_TARGET" or event=="UNIT_FLAGS" then observe(a) end
    end
end
function W.tick()
    if not allowed() then
        if P.encounter or next(W.near) or next(W.fight) then reset() end
        return {}
    end
    local now=time()
    -- Refresh active plates and recheck persistent target/focus after zone changes.
    for u in pairs(W.units) do
        if u:match("^nameplate") then observe(u) end
    end
    for _,u in pairs(tokens) do observe(u) end
    local rows={}
    local list=W.list(P.d)
    for guid,e in pairs(W.near) do
        if e.lost and now-e.lost>=2 then
            if P.cfg.infer~=false and not e.warning and (W.massRemoval or 0)<e.lost then
                warn(e,e.class=="DRUID" and "Possible prowl" or "Possible stealth",true)
            end
            e.lost=nil
        end
        if e.warning and (now-e.warned>=15 or P.cfg.stealth==false or e.possible and P.cfg.infer==false) then e.warning=nil end
        if now-e.at>=60 and not e.warning then W.near[guid]=nil
        elseif not e.dead and (now-e.at<15 or e.warning) then
            e.reason=list[guid] and list[guid].reason
            if e.reason or e.warning or not P.cfg.onlyKos then
                e.priority=(e.reason and 4 or 0)+(e.warning and 2 or 0)+(e.at==now and 1 or 0)
                rows[#rows+1]=e
            end
        end
    end
    table.sort(rows,function(a,b)
        if a.priority~=b.priority then return a.priority>b.priority end
        if a.at~=b.at then return a.at>b.at end
        return a.guid<b.guid
    end)
    return rows
end
function W.start()
    P.d.realm=GetRealmName()
    local frame=CreateFrame("Frame")
    for event in pairs(tokens) do pcall(frame.RegisterEvent,frame,event) end
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","ZONE_CHANGED_NEW_AREA",
        "NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED",
        "PARTY_KILL","UNIT_SPELLCAST_SUCCEEDED","UNIT_AURA","UNIT_FLAGS","UNIT_TARGET",
        "DUEL_REQUESTED","DUEL_FINISHED"}) do
        if not pcall(frame.RegisterEvent,frame,event) then table.insert(P.unavailable,event) end
    end
    frame:SetScript("OnEvent",function(self,event,a,b,c)
        if issecretvalue then
            if issecretvalue(a) then return end
            if issecretvalue(b) then b=nil end
            if issecretvalue(c) then c=nil end
        end
        W.event(self,event,a,b,c)
    end)
end
