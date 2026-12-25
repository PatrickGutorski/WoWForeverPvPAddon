local _,P=...
-- Derived data stays outside SavedVariables. Each period owns one summary
-- and references the original records instead of copying scoreboards.
local A={records={"killingBlows","honorableKills","damageDone","healingDone","honorGained"}}
P.analytics=A
local summaries={}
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
-- Full scoreboard time includes play before a late arrival. Old records
-- without a reliable entry timestamp cannot establish late-join pace.
function A.playTime(m)
    if not m.duration or m.duration<=0 then return end
    if m.joinedLate then
        if not m.at or not m.ended or m.ended<=m.at then return end
        return math.min(m.duration,m.ended-m.at)
    end
    return m.duration
end
function A.honor(m)
    return m.honorGained or m.matchHonor
end
function A.stat(m,key)
    if key=="honorGained" then return A.honor(m) end
    return m[key]
end
function A.honorTip(m)
    if m.honorGained==nil then
        return m.matchHonor and "Estimated honor from observed gains. Scoreboard unavailable." or "Honor unavailable"
    end
    local text="Scoreboard honor: "..m.honorGained
    if m.observedHonor and m.observedHonor~=m.honorGained then
        text=text.."|nObserved honor: "..m.observedHonor.." (may include other gains)"
    end
    return text
end
local function totals()
    return {w=0,l=0,n=0,h=0,sec=0,timed=0,rp=0,rpSec=0,rpN=0,k=0,hk=0,d=0,played=0,wait=0,q=0,matches={},best={},objectives={},
        farm={honor=0,honorSec=0,honorN=0,rp=0,rpSec=0,rpN=0}}
end
local function add(s,m)
    s.n=s.n+1
    s.matches[s.n]=m
    if m.result=="Win" then s.w=s.w+1 elseif m.result=="Loss" then s.l=s.l+1 end
    local seconds,honor=A.playTime(m),A.honor(m)
    if seconds and honor then
        s.timed=s.timed+1
        s.h=s.h+honor; s.sec=s.sec+seconds
    end
    -- Rank points are awarded on completion. Include zero rewards, but
    -- exclude partial matches and records with no readable reward.
    if m.result~="Partial" and seconds then
        if m.rp then
            s.rpN=s.rpN+1
            s.rp=s.rp+m.rp
            s.rpSec=s.rpSec+seconds
        end
        -- Each reward needs its own matched sample. Unknown waits and
        -- missing payouts are not zeroes.
        if m.wait and m.wait>0 then
            local f,t=s.farm,seconds+m.wait
            if honor then f.honor,f.honorSec,f.honorN=f.honor+honor,f.honorSec+t,f.honorN+1 end
            if m.rp then f.rp,f.rpSec,f.rpN=f.rp+m.rp,f.rpSec+t,f.rpN+1 end
        end
    end
    if m.repGained then s.repGained=(s.repGained or 0)+m.repGained end
    if m.wait and m.wait>0 then s.wait=s.wait+m.wait; s.q=s.q+1 end
    if m.killingBlows and m.honorableKills and m.deaths then
        s.k=s.k+m.killingBlows; s.hk=s.hk+m.honorableKills; s.d=s.d+m.deaths; s.played=s.played+1
    end
end
local function finish(s)
    local f=s.farm
    f.hour=f.honorSec>0 and math.floor(3600*f.honor/f.honorSec) or nil
    f.rpHour=f.rpSec>0 and math.floor(3600*f.rp/f.rpSec) or nil
    s.winPct=s.w+s.l>0 and 100*s.w/(s.w+s.l) or nil
    s.rate=s.winPct and string.format("%.0f%%",s.winPct) or "—"
    s.rpHour=s.rpSec>0 and math.floor(3600*s.rp/s.rpSec) or nil
    s.hour=s.sec>0 and math.floor(3600*s.h/s.sec) or nil
    return s
end
A.empty=finish(totals())

-- Build the displayed history only on request. Rates use the same eligibility
-- and time denominators as the summary, including late arrivals and unknown waits.
-- Each win percentage covers up to five recent matches ending at that point.
function A.series(s,includeQueue)
    local key=includeQueue and "queueSeries" or "playSeries"
    if s[key] then return s[key] end
    local points={}
    for i=math.min(s.n,20),1,-1 do
        local m=s.matches[i]
        local sample=totals()
        add(sample,m)
        finish(sample)
        local pace=includeQueue and sample.farm or sample
        local rolling=totals()
        for j=i,math.min(i+4,s.n) do add(rolling,s.matches[j]) end
        points[#points+1]={match=m,hour=pace.hour,rpHour=pace.rpHour,
            winPct=finish(rolling).winPct,wait=sample.q>0 and sample.wait or nil}
    end
    s[key]=points
    return points
end
local alt,altSummaries
function A.summary(period,profile)
    local cache=summaries
    if profile then
        if profile~=alt then alt,altSummaries=profile,{} end
        cache=altSummaries
    end
    local matches=(profile or P.d).matches
    local now=time()
    if fresh(cache[period],now) then return cache[period] end
    local start,expires=bounds(period,now)
    if profile and period==1 then start=profile.sessionStart or math.huge end
    local s=totals()
    s.at,s.expires,s.byMap=now,expires,{}
    for i=#matches,1,-1 do
        local m=matches[i]
        if m.ended<start or (period==1 and m==P.previousMatch) then break end
        local map=s.byMap[m.map]
        if not map then map=totals(); s.byMap[m.map]=map end
        add(s,m)
        add(map,m)
        for name,value in pairs(m.objectives or {}) do
            map.objectives[name]=(map.objectives[name] or 0)+value
        end
        for _,k in ipairs(A.records) do
            local value=A.stat(m,k)
            local prior=s.best[k]
            if value and (not prior or value>=A.stat(prior,k)) then s.best[k]=m end
            local record=map.best[k]
            if value and (not record or value>=A.stat(record,k)) then map.best[k]=m end
        end
    end
    for _,map in pairs(s.byMap) do finish(map) end
    if windows[period] and s.n>0 then s.expires=s.matches[s.n].ended+windows[period]+1 end
    cache[period]=finish(s)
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
function A.bestFarm(summary,key,includeQueue)
    local winner,rate,ties
    for _,name in ipairs(A.maps(summary)) do
        local map=summary.byMap[name]
        local value=(includeQueue and map.farm or map)[key]
        if value and value>0 then
            if not rate or value>rate then winner,rate,ties=name,value,1
            elseif value==rate then ties=ties+1 end
        end
    end
    return winner,rate,ties
end
function A.session()
    summaries[1]=nil
end
-- Final rewards and the roster can arrive after the match is saved.
local fields={"result","duration","joinedLate","at","matchHonor","honorGained","repGained","rp","killingBlows","honorableKills","deaths","damageDone","healingDone","wait"}
local last={}
function A.changed(m)
    local changed=last.match~=m
    for _,key in ipairs(fields) do
        if m[key]~=last[key] then changed=true; last[key]=m[key] end
    end
    -- Score updates can add personal objective credit in place after the match.
    if last.match~=m then last.objectives={} end
    for key,value in pairs(m.objectives or {}) do
        if value~=last.objectives[key] then changed=true; last.objectives[key]=value end
    end
    if changed then summaries={} end
    last.match=m
    A.detailRevision=(A.detailRevision or 0)+1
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
