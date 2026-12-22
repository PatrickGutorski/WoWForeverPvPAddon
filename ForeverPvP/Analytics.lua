local _,P=...
-- Derived data stays outside SavedVariables. Each period owns one summary
-- and references the original records instead of copying scoreboards.
local A={records={"killingBlows","honorableKills","damageDone","healingDone","honorGained"}}
P.analytics=A
local summaries,logs={},{}
local windows={[3]=604800,[4]=2592000}
local function bounds(period,now)
    if period==1 then return P.start end
    if period==2 then
        local d=date("*t",now)
        d.hour,d.min,d.sec,d.isdst=0,0,0,nil
        local start=time(d)
        d.day=d.day+1
        d.isdst=nil
        return start,time(d)
    end
    if windows[period] then return now-windows[period] end
    return 0
end
local function fresh(cache,now)
    return cache and now>=cache.at and (not cache.expires or now<cache.expires)
end
local function totals()
    return {w=0,l=0,n=0,h=0,sec=0,timed=0,rp=0,rpSec=0,k=0,hk=0,d=0,played=0,wait=0,q=0,matches={}}
end
local function add(s,m)
    s.n=s.n+1
    s.matches[s.n]=m
    if m.result=="Win" then s.w=s.w+1 elseif m.result=="Loss" then s.l=s.l+1 end
    if m.honorGained and m.duration and m.duration>0 then
        s.timed=s.timed+1
        s.h=s.h+m.honorGained; s.sec=s.sec+m.duration
    end
    -- Rank points are awarded on completion. Include zero rewards, but
    -- exclude partial matches and records with no readable reward.
    if m.result~="Partial" and m.rp and m.duration and m.duration>0 then
        s.rp=s.rp+m.rp
        s.rpSec=s.rpSec+m.duration
    end
    if m.wait and m.wait>0 then s.wait=s.wait+m.wait; s.q=s.q+1 end
    if m.killingBlows and m.honorableKills and m.deaths then
        s.k=s.k+m.killingBlows; s.hk=s.hk+m.honorableKills; s.d=s.d+m.deaths; s.played=s.played+1
    end
end
local function finish(s)
    s.rate=s.w+s.l>0 and string.format("%.0f%%",100*s.w/(s.w+s.l)) or "—"
    s.rpHour=s.rpSec>0 and math.floor(3600*s.rp/s.rpSec) or nil
    s.hour=s.sec>0 and math.floor(3600*s.h/s.sec) or nil
    return s
end
A.empty=finish(totals())
local alt,altSummaries,altLogs
local function cacheFor(profile,live)
    if not profile then return live end
    if profile~=alt then alt,altSummaries,altLogs=profile,{},{} end
    return live==summaries and altSummaries or altLogs
end
function A.summary(period,profile)
    local summaries=cacheFor(profile,summaries)
    local matches=(profile or P.d).matches
    local now=time()
    if fresh(summaries[period],now) then return summaries[period] end
    local start,expires=bounds(period,now)
    if profile and period==1 then start=profile.sessionStart or math.huge end
    local s=totals()
    s.at,s.expires,s.byMap,s.best=now,expires,{},{}
    for i=#matches,1,-1 do
        local m=matches[i]
        if m.ended<start or (period==1 and m==P.previousMatch) then break end
        local map=s.byMap[m.map]
        if not map then map=totals(); s.byMap[m.map]=map end
        add(s,m)
        add(map,m)
        for _,k in ipairs(A.records) do
            if m[k] and (not s.best[k] or m[k]>=s.best[k][k]) then s.best[k]=m end
        end
    end
    for _,map in pairs(s.byMap) do finish(map) end
    if windows[period] and s.n>0 then s.expires=s.matches[s.n].ended+windows[period]+1 end
    summaries[period]=finish(s)
    P.metrics.summaries=P.metrics.summaries+1
    return s
end
function A.maps(s)
    if s.maps then return s.maps end
    local names,seen={},{}
    local scene=P.objectives.scene
    for name in pairs(s.byMap) do names[#names+1]=name; seen[scene(name)]=true end
    for _,name in ipairs({"Warsong Gulch","Arathi Basin","Alterac Valley","Darkspear Islands"}) do
        if not seen[scene(name)] then names[#names+1]=name; s.byMap[name]=A.empty end
    end
    local order={Frost=1,Basin=2,Pines=3,Isles=4}
    table.sort(names,function(a,b)
        local x,y=order[scene(a)] or 5,order[scene(b)] or 5
        return x<y or x==y and a<b
    end)
    s.maps=names
    return names
end
function A.log(period,profile)
    local logs=cacheFor(profile,logs)
    local d=profile or P.d
    local data=d.log
    local key=period
    local cache,now=logs[key],time()
    if fresh(cache,now) and cache.last==data[#data] then return cache end
    local start,expires=bounds(period,now)
    if profile and period==1 then start=profile.sessionStart or math.huge end
    local n=0
    for i=#data,1,-1 do
        local e=data[i]
        if e.at<start then break end
        n=n+1
    end
    if windows[period] and n>0 then expires=data[#data-n+1].at+windows[period]+1 end
    logs[key]={at=now,expires=expires,n=n,last=data[#data]}
    return logs[key]
end
function A.session()
    summaries[1],logs[1]=nil,nil
end
-- Final rewards and the roster can arrive after the match is saved.
local fields={"result","duration","honorGained","rp","killingBlows","honorableKills","deaths","damageDone","healingDone","team","wait"}
local last={}
local function samePlayers(a,b)
    if a==b then return true end
    if not a or not b or #a~=#b then return false end
    for i,r in ipairs(a) do
        if r.name~=b[i].name or r.faction~=b[i].faction then return false end
    end
    return true
end
function A.changed(m)
    local changed=last.match~=m
    for _,key in ipairs(fields) do
        if m[key]~=last[key] then changed=true; last[key]=m[key] end
    end
    if changed then summaries={}
    elseif not samePlayers(last.rows,m.rows) then
        for _,s in pairs(summaries) do
            s.players=nil
            local map=s.byMap[m.map]
            if map then map.players=nil end
        end
    end
    last.match,last.rows=m,m.rows
    A.detailRevision=(A.detailRevision or 0)+1
end

function A.players(s)
    if s.players then return s.players end
    local people,all={},{}
    for _,m in ipairs(s.matches) do
        for _,r in ipairs(m.rows or {}) do if r.name then
            local a=people[r.name]
            if not a then
                a={name=r.name,n=0,ally=0,enemy=0}
                people[r.name]=a; all[#all+1]=a
            end
            a.n=a.n+1
            if r.faction and m.team then
                if r.faction==m.team then a.ally=a.ally+1 else a.enemy=a.enemy+1 end
            end
        end end
    end
    table.sort(all,function(a,b) return a.n>b.n or a.n==b.n and a.name<b.name end)
    s.players=all
    return all
end
-- Resolve the client's statistic IDs once, then read only two counters per map.
-- Lifetime counters overlap our saved matches. Never add the two sources.
local statisticIDs,retry={},0
local statLabels={["battlegrounds played"]={"All","games"},["battlegrounds won"]={"All","wins"}}
for scene,name in pairs({Frost="Alterac Valley",Basin="Arathi Basin",Pines="Warsong Gulch",Isles="Darkspear Islands"}) do
    for key,suffix in pairs({games=" battles",wins=" victories"}) do
        statLabels[(name..suffix):lower()]={scene,key}
    end
end
statLabels["darkspear island victories"]=statLabels["darkspear islands victories"]
local function indexStatistics()
    if time()<retry or not GetStatisticsCategoryList or not GetAchievementInfo or not GetStatistic then return end
    retry=time()+60
    local categories=P.read(GetStatisticsCategoryList)
    if type(categories)~="table" then return end
    local count=0
    for _,category in ipairs(categories) do
        for i=1,P.read(GetCategoryNumAchievements,category) or 0 do
            local id,name=P.read(GetAchievementInfo,category,i)
            local target=type(name)=="string" and statLabels[name:lower()]
            if target and id then
                local scene,key=unpack(target)
                statisticIDs[scene]=statisticIDs[scene] or {}
                statisticIDs[scene][key]=id
                count=count+1
            end
        end
    end
    if count>=10 or count==0 and #categories>0 and GetLocale and GetLocale()~="enUS" and GetLocale()~="enGB" then retry=math.huge end
end
local function counter(id)
    local value=id and P.read(GetStatistic,id)
    if type(value)=="number" then return value end
    if type(value)=="string" and value:match("^%d[%d,%.%s]*$") then return tonumber((value:gsub("%D",""))) end
end
function A.mapTotals(scene)
    indexStatistics()
    local ids=statisticIDs[scene]
    if ids then return counter(ids.games),counter(ids.wins) end
end
