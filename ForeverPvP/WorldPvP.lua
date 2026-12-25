local _,P=...
local read=P.read
local W={revision=0,reasons={"Ganking","Corpse camping","Low-level killing","Griefing",
    "Attacked while fighting mobs","Outnumbered","Rival","Revenge"}}
P.world=W
local function field(t,k) return t[k] end
local function safe(t,k) return read(field,t,k) end
local function allowed()
    return P.d and not P.d.live and not P.duel and read(IsInInstance)==false
end
-- Instance contacts can populate the panel without becoming world encounters.
local function tracking()
    if not P.d or P.duel then return false end
    if P.cfg.worldLog~=false and allowed() then return true end
    return P.cfg.nearby~=false and P.layout.visible(3) and (P.d.live or read(IsInInstance)~=nil)
end
local function reset()
    P.encounter=nil
    W.near,W.units,W.fight,W.alert,W.ended={}, {}, {},nil,nil
    W.pending,W.removedAt,W.removed,W.massRemoval=nil,0,0,nil
    W.nextGroup=nil
    W.group={}
    W.plates={}
    W.temporary={}
    W.plateStats=nil
    W.generation=(W.generation or 0)+1
end
reset()
function W.list(d)
    local key=(d.realm or GetRealmName())..":"..tostring(d.team)
    P.db.watch=P.db.watch or {}
    P.db.watch[key]=P.db.watch[key] or {}
    return P.db.watch[key]
end
-- Derive records from the selected character's retained fights, not the
-- account-wide watch list. An encounter alone never counts as a death.
function W.rivals(d)
    local byID,rows={},{}
    for _,e in ipairs(d.encounters or {}) do
        if e.guid and e.name then
            local r=byID[e.guid]
            if not r then
                r={last=e,total=0,wins=0,deaths=0}
                byID[e.guid]=r
                rows[#rows+1]=r
            end
            if e.at>=r.last.at then r.last=e end
            r.total=r.total+1
            if e.result=="Victory" then r.wins=r.wins+1
            elseif e.result=="Death" then r.deaths=r.deaths+1 end
        end
    end
    table.sort(rows,function(a,b)
        if a.total~=b.total then return a.total>b.total end
        if a.last.at~=b.last.at then return a.last.at>b.last.at end
        return a.last.guid<b.last.guid
    end)
    return rows
end
local function snapshot(e)
    return {guid=e.guid,name=e.name,class=e.class,level=e.level,guild=e.guild,zone=e.zone,at=e.at}
end
function W.mark(d,e,reason)
    local list=W.list(d)
    local v=list[e.guid] or snapshot(W.near[e.guid] or e)
    v.reason=reason
    if reason then list[e.guid]=v else list[e.guid]=nil end
    W.revision=W.revision+1
end
-- Only persist metadata at encounter time, never per nameplate update.
local function location()
    local map=read(C_Map and C_Map.GetBestMapForUnit,"player")
    local pos=map and read(C_Map.GetPlayerMapPosition,map,"player")
    local x,y
    if pos then x,y=read(pos.GetXY,pos) end
    return {at=time(),zone=read(GetRealZoneText),subzone=read(GetSubZoneText),map=map,x=x,y=y}
end
local function record(e,result,where,spell,fight)
    if not e or not e.name or P.cfg.worldLog==false then return end
    if not fight and W.ended and time()-W.ended>2 then W.fight={}; W.ended=nil end
    fight=fight or W.fight
    local row=fight[e.guid]
    if row and (row.result==result or result=="Encounter") then return true end
    if not row then
        local log=P.d.encounters or {}
        P.d.encounters=log
        row=snapshot(e)
        if #log>=500 then table.remove(log,1) end
        log[#log+1]=row
        fight[e.guid]=row
    end
    where=where or location()
    row.at,row.zone,row.subzone=where.at,where.zone,where.subzone
    row.map,row.x,row.y=where.map,where.x,where.y
    row.result,row.spell=result,spell
    W.revision=W.revision+1
    return true
end

-- GetPlayerInfoByGUID has seven returns. Read each through the secret-value guard.
local teams={Human=1,Dwarf=1,Gnome=1,NightElf=1,Draenei=1,Orc=0,Troll=0,Tauren=0,Scourge=0,Undead=0,BloodElf=0}
local function resolve(guid)
    if type(guid)~="string" or not guid:match("^Player%-") then return end
    local known=W.near[guid] or W.list(P.d)[guid] or W.fight[guid]
    if known then return known end
    if not GetPlayerInfoByGUID then return end
    local info={pcall(GetPlayerInfoByGUID,guid)}
    if not info[1] then return end
    local faction=teams[safe(info,5)]
    local name=safe(info,7)
    if faction==nil or faction==P.team or not name or name=="" then return end
    return {guid=guid,name=name,class=safe(info,3)}
end

-- Compare the hit sequence, not just the killer, across consecutive deaths.
local function recap(where,fight,final)
    local hits=read(C_DeathRecap.GetRecapEvents)
    if type(hits)~="table" or #hits==0 then return end
    local signature,players={},{}
    local fatal=false
    for i=1,#hits do
        local hit=safe(hits,i)
        local guid,flags,stamp=safe(hit,"sourceGUID"),safe(hit,"sourceFlags"),safe(hit,"timestamp")
        local over=safe(hit,"overkill")
        signature[i]=table.concat({guid or "",stamp or "",safe(hit,"amount") or "",over or ""},":")
        if guid and guid:match("^Player%-") and flags and bit.band(flags,64)~=0
            and stamp and stamp>=where.at-30 and stamp<=where.at+2 then
            local e=W.near[guid] or {guid=guid,name=safe(hit,"sourceName")}
            if not e.name then e=resolve(guid) end
            if e then
                local kill=over and over>=0 and stamp>=where.at-3
                if kill then fatal=true end
                players[#players+1]={enemy=e,fatal=kill,spell=kill and safe(hit,"spellName") or nil}
            end
        end
    end
    local key=table.concat(signature,"|")
    if key==W.lastRecap then
        -- Retry a stale recap from an earlier death, but ignore duplicate notifications.
        return where.at==W.lastDeath
    end
    if not fatal and not final then return end
    W.lastRecap,W.lastDeath=key,where.at
    for _,hit in ipairs(players) do
        record(hit.enemy,hit.fatal and "Death" or "Encounter",where,hit.spell,fight)
    end
    return fatal
end
function W.onDeath()
    P.encounter=nil
    if not allowed() or not C_DeathRecap or P.cfg.worldLog==false then return end
    if W.deathPending then return end
    local where,gen=location(),W.generation
    local fight=W.ended and where.at-W.ended>2 and {} or W.fight
    W.deathPending=true
    local function attempt(final)
        local valid=gen==W.generation and allowed() and P.cfg.worldLog~=false
        local credited=valid and recap(where,fight,final)
        if valid and not credited and not final then
            C_Timer.After(.75,function() attempt(true) end)
            return
        end
        W.deathPending=nil
    end
    C_Timer.After(.5,function() attempt(false) end)
end

-- Map ping, ready check and raid warning.
local sounds={enemy=3175,kos=8960,stealth=8959}
function W.play(kind)
    read(PlaySound,sounds[kind],"SFX")
end
local function notify(e,kind)
    if P.cfg.nearby==false or not P.cfg["sound_"..kind] or W.pending=="stealth" or not P.layout.visible(3) then return end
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
            if W.pending and tracking() and P.layout.visible(3) then W.play(W.pending) end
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
-- Forever returns the surname separately. Keep the same full name for
-- the label and /targetexact even if a later scan only exposes a first name.
local function enemyName(u,known)
    local first,last=read(UnitNameUnmodified,u)
    if not first or first=="" then first,last=read(UnitName,u) end
    if type(first)~="string" or first=="" then return end
    if first:find(" ",1,true) then return first end
    if type(last)=="string" and last~="" then return first.." "..last end
    local full=read(GetUnitName,u,false)
    if type(full)=="string" and full:sub(1,#first+1)==first.." " then return full end
    if known and known.name and known.name:sub(1,#first+1)==first.." " then return known.name end
    return first
end
-- Only use the current match's roster to identify an observed unit. A
-- scoreboard entry alone is not evidence that the player is nearby.
local cachedRows,byGUID,byName=nil,{},{}
local function roster()
    local rows=P.d.live and P.teamMatch==P.d.live and P.teamRows
    if rows~=cachedRows then
        cachedRows,byGUID,byName=rows,{},{}
        for _,r in ipairs(rows or {}) do
            if r.guid then byGUID[r.guid]=r end
            if r.name and r.name~="—" and r.name~="" then
                if byName[r.name]==nil then byName[r.name]=r else byName[r.name]=false end
            end
        end
    end
    return rows
end
local function opponent(r)
    local m=P.d.live
    return not r.own and r.side~=(m.faction or m.team or P.team)
end
-- A visible battleground player can be temporarily unattackable (e.g.
-- immunity). Team membership is stronger evidence than attackability.
local function battlePlayer(u)
    local player=read(UnitIsPlayer,u)
    if player or read(UnitIsHumanPlayer,u) then return true end
    if player==nil and read(UnitTreatAsPlayerForDisplay,u) and read(UnitIsNPCAsPlayer,u)==false then
        return true
    end
    return player
end
local function battleEnemy(u)
    local player=battlePlayer(u)
    if player==nil then return false,"unknownPlayer" end
    if not player then return false,"npc" end
    local friend=read(UnitIsFriend,"player",u)
    if friend or read(UnitIsUnit,u,"player") then return false,"friendly" end
    if read(UnitIsEnemy,"player",u) or read(UnitCanAttack,"player",u) or friend==false then return true end
    local side=read(UnitFactionGroup,u)
    if side=="Alliance" or side=="Horde" then
        local m=P.d.live
        local team=m and (m.faction or m.team) or P.team
        if side==(team==1 and "Horde" or "Alliance") then return true end
        return false,"friendly"
    end
    return false,"unknownTeam"
end
local function observedEnemy(u,id)
    if P.d.live then
        local r=roster() and byGUID[id]
        if r then return opponent(r),r end
        local hostile,reason=battleEnemy(u)
        return hostile,nil,reason
    end
    if not read(UnitIsPlayer,u) then return false end
    return read(UnitFactionGroup,u)==(P.team==1 and "Horde" or "Alliance")
end
-- Use the source of the unit, not the spelling of its token. Keep
-- display-only contacts separate from saved identities and secure actions.
local function temporaryPlate(u,previous,name,reason,plate)
    if not plate and u~="target" then return nil,reason end
    if not (P.d.live or P.layout.area()=="pvp") then return nil,reason end
    local hostile,why=battleEnemy(u)
    if not hostile then return nil,why end
    if read(UnitIsDeadOrGhost,u) then return nil,"dead" end
    local now=time()
    local e=previous or {plate=u,firstSeen=now,priority=-1}
    e.at,e.name=now,name or "Enemy player"
    e.class=select(2,read(UnitClass,u))
    e.level=read(UnitLevel,u)
    e.targeting=read(UnitIsUnit,u.."target","player")
    W.temporary[u]=e
    return e
end
local function observe(u,plate,stats)
    local previous=W.temporary[u]
    W.temporary[u]=nil
    W.units[u]=nil
    if read(UnitIsVisible,u)==false then return nil,"hidden" end
    local id=read(UnitGUID,u)
    if not id then
        if stats then stats.noID=stats.noID+1 end
        local name=P.d.live and enemyName(u)
        local entry=name and roster() and byName[name]
        if entry and not opponent(entry) then return nil,"other" end
        id=entry and battlePlayer(u) and entry.guid
        if not id then return temporaryPlate(u,previous,name,"noID",plate) end
    end
    if id==P.guid then return nil,"other" end
    local enemy,r,why=observedEnemy(u,id)
    if not enemy then return nil,why or "other" end
    local watch=W.list(P.d)[id]
    local name=enemyName(u,W.near[id] or watch)
    if not name and r and r.name~="—" then name=r.name end
    if not name then return temporaryPlate(u,previous,nil,"noName",plate) end
    local now=time()
    local e=W.near[id] or {guid=id}
    local fresh=not e.at or now-e.at>=15
    -- Targeting and mouseover refresh e.at independently of the scan.
    -- Sort by the start of this sighting so the row stays under the cursor.
    if fresh then e.firstSeen=now end
    W.units[u],W.near[id]=id,e
    e.pingOnly=nil
    e.at,e.name,e.zone=now,name,read(GetRealZoneText)
    e.class=select(2,read(UnitClass,u)) or (r and r.class) or e.class
    e.level=read(UnitLevel,u) or e.level
    e.dead=read(UnitIsDeadOrGhost,u)
    e.targeting=read(UnitIsUnit,u.."target","player")
    if not e.guild then e.guild=read(GetGuildInfo,u) end
    if e.possible or e.dead or fresh then e.warning,e.possible,e.aura=nil,nil,nil end
    e.lost=nil
    if u:match("^nameplate") and (e.class=="ROGUE" or e.class=="DRUID") then
        e.close=read(CheckInteractDistance,u,3) and now or nil
    end
    if watch then
        watch.guild=e.guild or watch.guild
        watch.at,watch.zone,watch.name,watch.level,watch.class=now,e.zone,name,e.level,e.class
    end
    if fresh and not e.dead then
        notify(e,watch and "kos" or "enemy")
        aura(u,e)
    end
    -- A sighting or targeting alone is never evidence of a fight.
    if not e.dead and not W.fight[id] and read(UnitAffectingCombat,"player") and read(UnitAffectingCombat,u)
        and e.targeting and read(UnitCanAttack,"player",u) and allowed() then
        P.encounter=P.encounter or now
        record(e,"Encounter")
    end
    return e
end
-- CHAT_MSG_PING supplies formatted sender text separately. Only the body
-- can identify a target. Never infer one from the sender or current target.
local kits={attack="Attack",warning="Warning",threatening="Threat",assist="Assist",onmyway="OnMyWay",
    nonthreat="NonThreat",threat="Threat"}
local function chatPing(text)
    if type(text)~="string" or text=="" then return end
    local kit
    for atlas in text:gmatch("|A:?([^:|]+)") do
        local key=atlas:lower():match("ping.-[_%-]([%a]+)$")
        kit=kit or kits[key]
    end
    local body=text:gsub("|H.-|h",""):gsub("|h",""):gsub("|A.-|a"," "):gsub("|T.-|t"," ")
        :gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|cn.-:",""):gsub("|r",""):gsub("%s+"," "):lower()
    local target,first,last
    local function match(enemy)
        if not enemy.name or enemy.name=="" or enemy.name=="—" then return end
        local name=enemy.name:lower():gsub("(%W)","%%%1")
        local from,to=body:find("%f[%w'\128-\255]"..name.."%f[^%w'\128-\255]")
        if not from then return end
        if target and target.guid~=enemy.guid then return true end
        target,first,last=enemy,from,to
    end
    for _,enemy in pairs(W.near) do if match(enemy) then return end end
    for _,r in ipairs(roster() or {}) do
        if match(r) then return end
    end
    if not target or not target.guid then return end
    local id=target.guid
    local r=P.d.live and byGUID[id]
    if r and not opponent(r) then return end
    target=W.near[id]
    if not target then
        if not r then return end
        target={guid=id,name=r.name,class=r.class,at=time(),firstSeen=time(),pingOnly=true}
        W.near[id]=target
    elseif target.dead then return end
    if not kit then
        body=body:sub(1,first-1).." "..body:sub(last+1)
        local words=" "..body:gsub("[^%a]+"," ").." "
        if words:find(" on my way ",1,true) then kit="OnMyWay"
        else
            for word in words:gmatch("%a+") do
                if kits[word] then kit=kits[word]; break end
            end
        end
    end
    target.ping={kit=kit or "Unknown",expires=time()+8}
    W.draw()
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
    if not tracking() then return end
    if event=="CHAT_MSG_PING" then chatPing(a); return end
    if tokens[event] then
        observe(tokens[event])
        if event=="PLAYER_TARGET_CHANGED" then W.draw() end
    elseif event=="NAME_PLATE_UNIT_ADDED" then
        W.plates[a]=true
        observe(a,true)
    elseif event=="NAME_PLATE_UNIT_REMOVED" then
        W.temporary[a]=nil
        W.plates[a]=nil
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
        W.draw()
    elseif event=="PARTY_KILL" then
        local e=W.near[b]
        if e then e.dead,e.warning=true,nil end
        if a and (a==P.guid or a==read(UnitGUID,"pet")) and P.cfg.worldLog~=false and allowed() then
            record(e or resolve(b),"Victory")
        end
    elseif W.units[a] then
        local e=W.near[W.units[a]]
        if not e or read(UnitGUID,a)~=e.guid then observe(a); return end
        if event=="UNIT_SPELLCAST_SUCCEEDED" then warn(e,spells[c])
        elseif event=="UNIT_AURA" then aura(a,e)
        elseif event=="UNIT_TARGET" or event=="UNIT_FLAGS" then observe(a) end
    end
end
-- Recover missed plate events without tying API scans to HUD repaints.
local function scanPlates()
    local plates=read(C_NamePlate and C_NamePlate.GetNamePlates)
    local seen={}
    local stats={frames=0,units=0,hidden=0,noID=0,other=0,noName=0,enemies=0,temporary=0,
        unknownPlayer=0,unknownTeam=0,npc=0,friendly=0,dead=0}
    if plates then
        for _,plate in pairs(plates) do
            stats.frames=stats.frames+1
            local unit=P.plateUnit(plate)
            if unit then seen[unit]=true end
        end
    end
    -- The add event may precede the GUID/name becoming readable. Keep its
    -- token until removal even if a frame temporarily has no accessible unit.
    for u in pairs(W.plates) do seen[u]=true end
    for u in pairs(W.units) do
        if u:match("^nameplate") and not seen[u] then W.units[u]=nil end
    end
    for u in pairs(W.temporary) do
        if u~="target" and not seen[u] then W.temporary[u]=nil end
    end
    for u in pairs(seen) do
        local enemy,reason=observe(u,true,stats)
        if enemy and enemy.plate then stats.temporary=stats.temporary+1 end
        stats.units=stats.units+1
        local key=enemy and "enemies" or reason
        if key~="noID" then stats[key]=stats[key]+1 end
    end
    W.plateStats=stats
end
local function scanGroup()
    for u in pairs(W.group) do W.units[u]=nil end
    W.group={}
    local raid=read(IsInRaid)
    local count=read(raid and GetNumGroupMembers or GetNumSubgroupMembers) or 0
    for i=1,math.min(count,raid and 40 or 4) do
        local unit=(raid and "raid" or "party")..i.."target"
        if read(UnitIsVisible,unit) and observe(unit) then W.group[unit]=true end
    end
end
function W.nameplatesOff()
    local value=read(C_CVar and C_CVar.GetCVar or GetCVar,"nameplateShowEnemies")
    return value=="0" or value==0
end
function W.scan()
    if not tracking() then
        if P.encounter or W.plateStats or next(W.plates) or next(W.near) or next(W.fight) or next(W.temporary) then reset() end
        return
    end
    local now=time()
    scanPlates()
    for _,u in pairs(tokens) do observe(u) end
    if not W.nextGroup or now>=W.nextGroup then
        W.nextGroup=now+3
        scanGroup()
    else
        -- Refresh known contacts between discovery passes. A recycled group
        -- target token must never extend the old player's sighting.
        for u in pairs(W.group) do
            if W.units[u] and read(UnitGUID,u)==W.units[u] and read(UnitIsVisible,u) then observe(u)
            else W.group[u],W.units[u]=nil,nil end
        end
    end
    for guid,e in pairs(W.near) do
        if e.lost and now-e.lost>=2 then
            if P.cfg.infer==true and not e.warning and (W.massRemoval or 0)<e.lost then
                warn(e,e.class=="DRUID" and "Possible prowl" or "Possible stealth",true)
            end
            e.lost=nil
        end
        if e.warning and (now-e.warned>=15 or P.cfg.stealth==false or e.possible and P.cfg.infer~=true) then e.warning=nil end
        if e.ping and now>=e.ping.expires then e.ping=nil end
        if not e.ping and (e.pingOnly or (now-e.at>=60 and not e.warning)) then W.near[guid]=nil end
    end
end
function W.rows()
    if not tracking() then return {} end
    local now=time()
    local rows={}
    local list=W.list(P.d)
    local current=roster()
    for guid,e in pairs(W.near) do
        local member=current and byGUID[guid]
        local ping=e.ping and e.ping.expires>now
        if not e.dead and (not member or opponent(member)) and ((not e.pingOnly and now-e.at<15) or e.warning or ping) then
            e.reason=list[guid] and list[guid].reason
            if e.reason or e.warning or not P.cfg.onlyKos then
                e.priority=(e.reason and 2 or 0)+(e.warning and 1 or 0)
                rows[#rows+1]=e
            end
        end
    end
    if not P.cfg.onlyKos and (P.d.live or P.layout.area()=="pvp") then
        for unit,e in pairs(W.temporary) do
            if unit~="target" then rows[#rows+1]=e end
        end
        -- A restricted target can also have a plate. Without a readable ID
        -- show it only as a last resort so the same enemy never counts twice.
        if #rows==0 and W.temporary.target then rows[1]=W.temporary.target end
    end
    table.sort(rows,function(a,b)
        if a.priority~=b.priority then return a.priority>b.priority end
        if a.firstSeen~=b.firstSeen then return a.firstSeen>b.firstSeen end
        return (a.guid or a.plate)<(b.guid or b.plate)
    end)
    return rows
end
function W.diagnose()
    local s=W.plateStats
    if not tracking() then print("Threat Tracker • Scanning disabled in this area"); return end
    if not s then print("Threat Tracker • Waiting for first scan"); return end
    print(("Threat Tracker • %s • Plates %d • Units %d • No ID %d • Enemy plates %d • Rows %d • Temporary %d"):format(
        P.layout.area(),s.frames,s.units,s.noID,s.enemies,#W.rows(),s.temporary))
    print(("Skipped • Hidden %d • No name %d • Player unknown %d • Team unknown %d • Friendly %d • NPC %d • Dead %d • Other %d"):format(
        s.hidden,s.noName,s.unknownPlayer,s.unknownTeam,s.friendly,s.npc,s.dead,s.other))
end
function W.start()
    P.d.realm=GetRealmName()
    local frame=CreateFrame("Frame")
    for event in pairs(tokens) do pcall(frame.RegisterEvent,frame,event) end
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","ZONE_CHANGED_NEW_AREA",
        "CHAT_MSG_PING","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED",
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
