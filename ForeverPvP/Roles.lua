local _,P=...
local read=P.read
local R={}
P.roles=R
local roles={HEALER=1,TANK=2,DAMAGER=3,DPS=3,[128]=1,[64]=2,[512]=3}
-- Prefer explicit assignments. Never identify tanks from damage totals.
local pure={MAGE=true,HUNTER=true,ROGUE=true,WARLOCK=true}
local hybrid={DRUID=true,SHAMAN=true,PALADIN=true,PRIEST=true}
local specRoles={
    PRIEST={Holy=1,Discipline=1,Shadow=3},
    PALADIN={Holy=1,Protection=2,Retribution=3},
    WARRIOR={Protection=2,Arms=3,Fury=3},
    SHAMAN={Restoration=1,Enhancement=3,Elemental=3},
    DRUID={Restoration=1,Balance=3,Guardian=2},
}
local labels={"Healer","Tank","DPS","Unknown"}
local match,states,initialized
local maxAge=7*86400
local function initSpecs()
    if initialized then return end
    initialized=true
    local api=C_SpecializationInfo or {}
    local count=api.GetNumSpecializationsForClassID or GetNumSpecializationsForClassID
    local info=api.GetSpecializationInfoForClassID or GetSpecializationInfoForClassID
    if not count or not info then return end
    for id=1,math.min(20,read(GetNumClasses) or 11) do
        local _,key=read(GetClassInfo,id)
        if key then
            local specs=specRoles[key] or {}
            specRoles[key]=specs
            for i=1,math.min(6,read(count,id) or 0) do
                for gender=2,3 do
                    local _,name,_,_,role=read(info,id,i,gender)
                    if name and name~="" and roles[role] then specs[name]=roles[role] end
                end
            end
        end
    end
end

-- Keep only short-lived totals in memory. A scoreboard refresh is not a new
-- observation unless the totals actually changed.
local function sample(s,p,now)
    local d,h=p.damage,p.healing
    if type(d)~="number" or type(h)~="number" then return end
    local q=s.samples
    local last=q[#q]
    if last and (d<last.d or h<last.h) then
        q={}; s.samples=q
        s.candidate,s.stable,s.trusted=nil,nil,nil
    end
    while q[1] and now-q[1].at>60 do table.remove(q,1) end
    local base=q[1]
    if base then
        p.recentD,p.recentH=d-base.d,h-base.h
        p.span=now-base.at
    end
    if not q[1] or now-last.at>=5 then q[#q+1]={at=now,d=d,h=h} end
end

local function infer(p,peak)
    local d,h=p.damage,p.healing
    if type(d)~="number" or type(h)~="number" then return end
    local r,x=p.recentH,p.recentD
    local recent=p.span and p.span>=15
    if hybrid[p.class] then
        if recent and r>=3000 and r>=2*x then return 1,"Recent healing",true end
        if recent and x>=6000 and x>=4*r then return 3,"Recent damage",true end
        if h>=3000 and h>=2*d then return 1,"Healing dominates",h>=8000 end
        if h>=6000 and h>=peak*.65 and h>=1.25*d then return 1,"Leading team healing",false end
    end
    if (hybrid[p.class] or p.class=="WARRIOR") and d>=3000 and d>=3*h then
        return 3,"Damage dominates",d>=8000
    end
end

local function decide(s,p,peak,now)
    local specs=specRoles[p.class]
    local spec=specs and specs[p.spec]
    local assigned=roles[p.unitRole] or roles[p.role]
    local direct=spec or assigned or (pure[p.class] and 3)
    if direct then
        s.direct=direct
        s.source=spec and "Specialization" or assigned and "Assigned role" or "Damage class"
        s.trusted=direct
        return direct,s.source,"Confirmed"
    end
    if s.direct then return s.direct,s.source.." (cached)","High" end
    local guess,why,strong=infer(p,peak)
    if guess then
        if guess~=s.candidate then
            s.candidate,s.since,s.firstD,s.firstH=guess,now,p.damage,p.healing
        end
        local sustained=now-s.since>=15 and
            ((guess==1 and p.healing>s.firstH) or (guess==3 and p.damage>s.firstD))
        if not s.stable or s.stable==guess or sustained then
            s.stable,s.reason=guess,why
            if strong and sustained then s.trusted=guess end
        end
    else
        s.candidate=nil
    end
    if s.stable then
        return s.stable,s.reason,s.trusted==s.stable and "High" or "Medium",true
    end
    if s.prior then return s.prior,s.fromName and "Two previous matches (name match)" or "Previous battleground","Low",true end
    return 4,"Insufficient evidence","Unknown"
end

local function historyKey(p)
    -- Avoid matching short names across realms.
    if not p.class then return end
    if p.guid then return p.class..":"..p.guid end
    if p.name:find("%S%-%S") then return p.class..":name:"..p.name end
end
-- Old saved scoreboards have no GUIDs. Require two different completed
-- games with matching full name, class, side and strong healing evidence.
local previous={}
local function fullKey(name,class,side)
    if type(name)=="string" and name:find("%S[ %-]%S") and hybrid[class] and (side==0 or side==1) then
        return class..":"..side..":"..name
    end
end
local function indexPrevious(now)
    previous={}
    local games=P.d.matches or {}
    for i=#games,math.max(1,#games-99),-1 do
        local game=games[i]
        if game.ended and now-game.ended>=maxAge then break end
        if game.ended and game.result~="Partial" then
            for _,r in ipairs(game.rows or {}) do
                local key=fullKey(r.name,r.classToken,r.faction)
                local d,h=r.damageDone,r.healingDone
                if key and type(h)=="number" and type(d)=="number" and previous[key]~=false then
                    if h>=8000 and h>=2*d then
                        if not previous[key] then previous[key]=i
                        elseif previous[key]~=i then previous[key]=true end
                    elseif d>=8000 and d>=2*h and previous[key]~=true then
                        previous[key]=false
                    end
                end
            end
        end
    end
end
local function logChange(s,p,now)
    local signature=table.concat({tostring(p.role),tostring(p.unitRole),tostring(p.spec),
        p.detected,p.roleSource,p.confidence},"/")
    if s.signature==signature then return end
    s.signature=signature
    local log=P.d.roleLog
    if #log>=240 then table.remove(log,1) end
    log[#log+1]=table.concat({date("%m-%d %H:%M:%S",now),match.map or "-",p.name,p.class or "-",
        tostring(p.role),tostring(p.unitRole),tostring(p.spec),p.damage or "-",p.healing or "-",
        p.recentD or "-",p.recentH or "-",labels[p.detected],p.confidence,p.roleSource},"  ")
end

function R.update(m,rows)
    initSpecs()
    local now=time()
    if match~=m then match,states=m,{}; indexPrevious(now) end
    P.d.roleLog=P.d.roleLog or {}
    local history=P.d.roleHistory or {}
    local units,byName,peak={},{},{[0]=0,[1]=0}
    for _,p in ipairs(rows) do
        if type(p.healing)=="number" then peak[p.side]=math.max(peak[p.side],p.healing) end
    end
    for i=0,math.min(40,read(GetNumGroupMembers) or 0) do
        local unit=i==0 and "player" or "raid"..i
        local guid=read(UnitGUID,unit)
        if guid then units[guid]=unit end
        local name=read(UnitNameUnmodified,unit) or read(UnitName,unit)
        if name then byName[name]=byName[name]==nil and unit or false end
    end
    for i,p in ipairs(rows) do
        local unit=p.own and "player" or units[p.guid]
        if not unit and p.side==P.team then unit=byName[p.name:match("^[^-]+")] end
        p.unitRole=unit and read(UnitGroupRolesAssigned,unit) or nil
        local key=historyKey(p)
        local id=key or (p.side..":"..(p.class or "?")..":"..(p.name=="—" and i or p.name))
        local s=states[id]
        if not s then
            local old=history[key]
            s={samples={},key=key,prior=old and now-old.at<maxAge and old.role}
            if not s.prior and previous[fullKey(p.name,p.class,p.side)]==true then
                s.prior,s.fromName=1,true
            end
            states[id]=s
        end
        sample(s,p,now)
        p.detected,p.roleSource,p.confidence,p.estimated=decide(s,p,peak[p.side],now)
        logChange(s,p,now)
    end
end

function R.finish(m,abandoned)
    if m~=match then return end
    if not abandoned then
        local now=time()
        local history=P.d.roleHistory or {}
        P.d.roleHistory=history
        for _,s in pairs(states) do
            if s.key and s.trusted and (not s.stable or s.stable==s.trusted) then
                history[s.key]={at=now,role=s.trusted}
            elseif s.key and s.stable and s.stable~=s.prior then
                history[s.key]=nil
            end
        end
        local keys={}
        for key,v in pairs(history) do
            if now-v.at>=maxAge then history[key]=nil else keys[#keys+1]=key end
        end
        if #keys>1000 then
            table.sort(keys,function(a,b) return history[a].at>history[b].at end)
            for i=1001,#keys do history[keys[i]]=nil end
        end
    end
    match,states,previous=nil,nil,{}
end
R.labels=labels
