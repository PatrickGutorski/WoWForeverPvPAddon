local _, P = ...
-- Only aggregate counts in the hot path. The current bucket is saved too.
local metrics
local function logMinute()
    local now=time()
    if metrics and now-metrics.at<60 then return end
    local log=P.d.performance or {}
    P.d.performance=log
    if #log>=60 then table.remove(log,1) end
    metrics={at=now,summaries=0,pages=0,events=0,widgets=0,pois=0,scores=0,batches=0,scans=0,rosters=0,
        renders=0,requests=0,restricted=0,chatFailures=0,chatAttempts=0,chatEchoes=0,chatReadable=0,chatHidden=0,chatMatched=0}
    log[#log+1]=metrics
    P.metrics=metrics
end
local function clean(x)
    if issecretvalue and issecretvalue(x) then return nil end
    if type(x)=="table" and canaccesstable and not canaccesstable(x) then
        if metrics then metrics.restricted=metrics.restricted+1 end
        return nil
    end
    return x
end
local function read(fn,...)
    if fn then
        local ok,a,b,c,d,e = pcall(fn,...)
        if ok then return clean(a),clean(b),clean(c),clean(d),clean(e) end
    end
    return nil
end
P.read=read
local function field(t,k)
    if type(t)=="table" and clean(t) then return clean(t[k]) end
end
-- Forever stores the plate's displayed unit in unitToken. Older clients
-- used namePlateUnitToken. A cleared or inaccessible plate has no unit.
function P.plateUnit(plate)
    if not plate then return end
    local get=read(field,plate,"GetUnit")
    local unit=read(get,plate) or read(field,plate,"unitToken") or read(field,plate,"namePlateUnitToken")
    if type(unit)=="string" and unit~="" then return unit end
end
local function bounded(t,v,n)
    t[#t+1]=v
    if #t>n then table.remove(t,1) end
end
local api=C_PvP or {}
local function currency(id)
    return read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo,id)
end
-- Keep session counters independent of the saved balances. Late API reads
-- establish a baseline and must never credit a previous login.
local function addBalance(key,now)
    local previous=P.sessionBalances[key]
    P.sessionBalances[key]=now
    local gain=previous and math.max(0,now-previous) or 0
    if key=="honor" then P.earned=(P.earned or 0)+gain
    else P.currencyGain=(P.currencyGain or 0)+gain end
end

local function rankGain()
    local level,step,limit=P.rank,P.step,P.threshold
    local prev=P.rankSample
    if level and step and limit and limit>0 then
        -- Use an offset from the initial bar instead of summing every
        -- refresh. The level and the bar may update on separate frames.
        local base=prev and prev.base or -step
        if prev and level~=prev.level then
            if level==prev.level+1 then
                base=base+prev.limit
            else
                -- Intermediate thresholds are unknown. Rebase without guessing.
                base=(P.earnedRP or 0)-step
            end
        end
        P.rankSample={level=level,base=base,limit=limit}
        P.progressGain=math.max(0,base+step)
    end
    -- The wallet can stay at zero while the rank bar moves. Both sources
    -- can also report the same gain at different times. Never add them.
    if P.progressGain or P.currencyGain then
        P.earnedRP=math.max(P.progressGain or 0,P.currencyGain or 0)
    end
end

local function wallet()
    local d=P.d
    for key,id in pairs({honor=1792,rp=3468}) do
        local info=currency(id)
        local now=field(info,"quantity")
        if key=="rp" then
            P.cap=field(info,"maxWeeklyQuantity")
            P.week=field(info,"quantityEarnedThisWeek")
        end
        if now then
            addBalance(key,now)
            d[key]=now
        end
    end
    local rank=read(C_MajorFactions and C_MajorFactions.GetMajorFactionData,2800)
    P.rank=field(rank,"renownLevel") or field(currency(3473),"quantity")
    P.step=field(rank,"renownReputationEarned")
    P.threshold=field(rank,"renownLevelThreshold")
    rankGain()
end

function P.startSession()
    P.analytics.session()
    P.start=time()
    P.previousMatch=P.d.matches[#P.d.matches]
    P.sessionBalances={}
    P.rankSample,P.progressGain,P.currencyGain=nil,nil,nil
    P.earned,P.earnedRP=nil,nil
    wallet()
end

local slots,invites={},{}
local function queue()
    local now=time()
    local previous=slots
    slots,P.queues={},{}
    for map,q in pairs(invites) do
        if now-q.at>=120 then invites[map]=nil end
    end
    for i=1,read(GetMaxBattlefieldID) or 3 do
        local status,name=read(GetBattlefieldStatus,i)
        if status=="queued" or status=="confirm" then
            local ready=status=="confirm"
            local q=previous[i]
            if not q or q.map~=name or (q.ready and not ready) then
                q={map=name or "Queue",started=now}
            end
            -- The client can clear the timer at confirmation. Freeze the
            -- elapsed wait on the first invite, excluding time spent deciding.
            if not q.ready then
                local waited=read(GetBattlefieldTimeWaited,i)
                if waited and waited>0 then
                    q.started=math.min(q.started,now-waited/1000)
                end
                local elapsed=now-q.started
                q.wait=elapsed>0 and elapsed or nil
                q.ready=ready
            end
            local estimate=read(GetBattlefieldEstimatedWaitTime,i)
            q.estimate=estimate and estimate>0 and estimate/1000 or nil
            slots[i]=q
            table.insert(P.queues,q)
            if ready then q.at=now; invites[q.map]=q
            else invites[q.map]=nil end
        end
    end
end

-- START_TIMER may arrive before the first world update. Keep its absolute
-- deadline so loading screens and slow frames do not extend the countdown.
local pendingStart
local timerType=Enum and Enum.StartTimerType and Enum.StartTimerType.PvPBeginTimer or 0
local states=Enum and Enum.PvPMatchState or {}
local function countdown(m,deadline,estimated)
    m.startsAt=deadline
    m.estimatedStart=estimated
    m.waiting,m.opening,m.duration=true,true,0
    m.engaged,m.startedAt,m.joinedLate=nil,nil,nil
    -- Target the server warning directly. The ordinary tick also covers
    -- reloads and reminders enabled partway through preparation.
    local delay=deadline-time()-10
    if not estimated and delay>=0 and P.cfg.buffReminder and not m.buffChecked then
        C_Timer.After(delay,function()
            if P.d.live~=m or m.startsAt~=deadline then return end
            local map,kind,_,_,_,_,_,id=GetInstanceInfo()
            if kind=="pvp" and map==m.map and id==m.instance then P.checkBuffs(m) end
        end)
    end
end
local function started(m)
    m.startsAt,m.estimatedStart,m.waiting=nil,nil,nil
    m.engaged=true
    m.duration=read(api.GetActiveMatchDuration) or 0
    m.startedAt=time()-m.duration
end
local function matchClock(m)
    local elapsed=read(api.GetActiveMatchDuration)
    local now=time()
    if not m.engaged or m.startsAt or not m.startedAt then
        local state=read(api.GetActiveMatchState)
        local active=read(api.HasMatchStarted)
        local prep=state and (state==states.StartUp or state==states.Waiting)
        local live=state and state==states.Engaged
        -- A server countdown takes precedence over preparation time reported
        -- as elapsed. A real start event or gate announcement ends it directly.
        if m.startsAt and not m.estimatedStart then
            if now<m.startsAt and not (elapsed and elapsed>120 and not prep and active~=false) then
                m.duration=0
                return
            end
            m.startedAt=math.min(now,m.startsAt)
            m.startsAt,m.waiting,m.engaged=nil,nil,true
        elseif not prep and active~=false and (live or active==true or (elapsed and elapsed>0)) then
            m.startsAt,m.estimatedStart,m.waiting,m.engaged=nil,nil,nil,true
            m.startedAt=now-(elapsed or 0)
        elseif not m.engaged then
            m.waiting=prep or active==false or elapsed==0
            if m.waiting then
                -- The initial warning can arrive a minute after the instance
                -- opens. Estimate once from its age, never from our join time.
                if not m.startsAt and not m.estimateExpired then
                    local age=read(GetBattlefieldInstanceRunTime)
                    if age and age>0 and age<120000 then
                        countdown(m,now+math.ceil(120-age/1000),true)
                    end
                elseif m.startsAt and now>=m.startsAt then
                    m.startsAt,m.estimatedStart,m.estimateExpired=nil,nil,true
                end
                m.duration=0
                return
            end
        end
    end
    m.duration=elapsed and elapsed>0 and elapsed or math.max(0,now-(m.startedAt or m.at))
end
local function announcement(m,message)
    local text=message:lower()
    if text:find("has begun") or text:find("hat begonnen") then
        if m then started(m) end
        pendingStart=nil
        return "Battle started"
    elseif text:find("until the battle") or text:find("will begin") or text:find("begins in")
        or text:find("beginnt in") or text:find("bis zum beginn") then
        local n=tonumber(text:match("(%d+)%s*minute")) or ((text:find("one minute") or text:find("einer minute")) and 1)
        local seconds=(n or 0)*60+(tonumber(text:match("(%d+)%s*sec") or text:match("(%d+)%s*sek")) or 0)
        if seconds>0 then
            if m then countdown(m,time()+seconds) else pendingStart=time()+seconds end
            return seconds.."s start warning"
        end
    end
end

P.reputationIDs={
    Frost={[0]=729,730}, Pines={[0]=889,890},
    Basin={[0]=510,509}, Isles={[0]=2798,2799},
}
function P.reputationInfo(scene)
    local factions=P.reputationIDs[scene]
    local id=factions and factions[P.team]
    if not id or not C_Reputation then return end
    return read(function()
        local info=C_Reputation.GetFactionDataByID(id)
        if not info then return end
        return info.name,info.reaction,info.currentReactionThreshold,
            info.nextReactionThreshold,info.currentStanding
    end)
end

-- Absolute standing continues across tier changes. Keep the baseline on the
-- live record so a UI reload or enabling the bar mid-match preserves it.
local function trackReputation(m)
    local _,tier,_,_,standing=P.reputationInfo(P.objectives.scene(m.map))
    -- Leave pre-Exalted gains intact, including during late scoreboard updates.
    if not tier or tier>=8 or not standing then return end
    m.startRep=m.startRep or standing
    m.repGained=math.max(0,standing-m.startRep)
end

-- The result panel can be dismissed before the currency event arrives.
local pendingReward
local function begin(map,id)
    pendingReward=nil
    local d=P.d
    local duration=read(api.GetActiveMatchDuration)
    local invite=invites[map]
    local m={map=map,instance=id,at=time(),gear={},level=UnitLevel("player"),
        group=GetNumGroupMembers(),startRP=d.rp,startHonor=d.honor,startGain=P.earnedRP,startEarned=P.earned,gainSession=P.start,observedDeaths=0,events={},
        entryRank=P.rank,entryStep=P.step,entryLimit=P.threshold,
        opening=duration==0,joinedLate=duration and duration>60 or nil}
    if invite and time()-invite.at<120 and invite.map==map then m.wait=invite.wait end
    invites[map]=nil
    m.links={}
    for i=1,19 do
        m.gear[i]=read(GetInventoryItemID,"player",i)
        m.links[i]=read(GetInventoryItemLink,"player",i)
    end
    if pendingStart and pendingStart>time() then countdown(m,pendingStart) end
    pendingStart=nil
    d.live=m
    P.summary=nil
    P.view=P.layout.viewFor(map)
end

local keys={"name","classToken","faction","killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained"}
local function snapshot(row,dest,personalMatch)
    if not row then return end
    for _,k in ipairs(keys) do dest[k]=field(row,k) or dest[k] end
    local stats=field(row,"stats")
    if stats then
        dest.stats=dest.stats or {}
        for i=1,10 do
            local stat=field(stats,i)
            if not stat then break end
            local value=field(stat,"pvpStatValue") or field(stat,"value")
            if value then dest.stats[i]=value end
            -- Match by the client's localized label. The two score APIs
            -- may return different column orders or hide individual fields.
            local name=personalMatch and field(stat,"name")
            if type(name)=="string" and name~="" and type(value)=="number" then
                local totals=personalMatch.objectives or {}
                totals[name]=math.max(totals[name] or 0,value)
                personalMatch.objectives=totals
            end
        end
    end
end
-- Reading the cached score does not cause a server refresh. Only the timer
-- requests data. The event handler must never request another update.
local function requestScores(m)
    local now=time()
    if m.requested and now-m.requested<5 then return end
    m.requested=now
    local fn=RequestBattlefieldScoreData or api.RequestBattlefieldScoreData
    if fn then metrics.requests=metrics.requests+1 end
    m.requestOK=fn and pcall(fn) or false
end

local function battlefield(m)
    metrics.scans=metrics.scans+1
    local poi=C_AreaPoiInfo
    if not poi then return end
    local scene=P.objectives.scene(m.map)
    local map=read(C_Map.GetBestMapForUnit,"player")
    local ids=map and read(poi.GetAreaPOIForMap,map)
    if not ids then return end
    local list={}
    local basin=scene=="Basin"
    local textures={}
    for i=1,100 do
        local id=field(ids,i)
        if not id then break end
        local assault=scene=="Frost" and P.objectives.avAssault(id)
        if assault then
            local remaining=read(poi.GetAreaPOISecondsLeft,id)
            list[#list+1]={name=assault.name,conflictID=id,side=assault.side,state="Contested",
                remaining=type(remaining)=="number" and remaining or nil}
        else
            local info=read(poi.GetAreaPOIInfo,map,id)
            local name,atlas=field(info,"name"),field(info,"atlasName")
            local desc=field(info,"description")
            local texture=field(info,"textureIndex")
            if name and (atlas or desc or texture) then
                local a=((desc or "").." "..(atlas or "")):lower()
                local owner=(a:find("alliance") or a:find("allianz")) and "Alliance" or a:find("horde") and "Horde"
                local side=owner
                if a:find("contested") or a:find("assault") or a:find("umkämpft") or a:find("under attack") then owner="Contested"
                elseif a:find("neutral") then owner="Neutral"
                elseif a:find("destroy") or a:find("zerstört") then owner="Destroyed" end
                -- Prefer the named owner to texture indexes, which vary by client.
                local explicit=owner~=nil
                -- Classic Arathi POIs have five groups of five textures.
                if not explicit and basin and type(texture)=="number" and texture>=15 and texture<=40 then
                    textures[#textures+1]={name=name,index=texture}
                end
                if (scene=="Pines" or scene=="Isles") and name:lower():find("flag") then
                    list[#list+1]={name=name,description=desc,side=side}
                elseif owner then list[#list+1]={name=name,state=owner,side=side,explicit=explicit} end
            end
        end
    end
    -- Decode the entire snapshot with one layout. Never infer the layout
    -- from a loading-screen duration of zero or a single assumed neutral.
    if #textures>0 then
        local heldCount,neutralCount=0,0
        for _,point in ipairs(textures) do
            local variant=(point.index-16)%5
            if variant==0 then neutralCount=neutralCount+1 end
            if variant==2 or variant==4 then heldCount=heldCount+1 end
            if point.index==15 then m.poiOffset=1 elseif point.index==40 then m.poiOffset=0 end
            if m.poiOffset==nil then
                for _,node in ipairs(m.nodes or {}) do
                    if node.name==point.name and node.announced and time()-node.announced>=2 then
                        local held=node.state=="Alliance" and 2 or node.state=="Horde" and 4
                        if held and (variant==held or variant==held-1) then m.poiOffset=held-variant end
                    end
                end
            end
        end
        -- Five neutral textures (16,21,26,31,36) identify the layout
        -- before the first assault, even when the match clock is loading.
        if neutralCount==5 or (m.poiOffset==nil and heldCount==5) then m.poiOffset=0 end
        for _,point in ipairs(textures) do
            local variant=(point.index-16+(m.poiOffset or 1))%5
            local side=variant>0 and (variant<=2 and "Alliance" or "Horde") or nil
            local owner=variant==0 and "Neutral" or variant%2==1 and "Contested" or side
            list[#list+1]={name=point.name,state=owner,side=side}
        end
    end
    m.markers=list
end
-- Keep the original account key stable. Forever can return a short
-- UnitName even when the personal scoreboard includes the surname.
local function fullName(first,name)
    if type(name)~="string" then return end
    name=name:match("^[^-]+")
    if name and name:sub(1,#first+1)==first.." " then return name end
end
local function characterName(first,d)
    if first:find(" ",1,true) then return first end
    local name=fullName(first,read(UnitNameUnmodified,"player"))
        or fullName(first,read(UnitFullName,"player"))
        or fullName(first,d.displayName)
        or fullName(first,d.live and d.live.name)
    if name then return name end
    for i=#d.matches,1,-1 do
        name=fullName(first,d.matches[i].name)
        if name then return name end
    end
    return first
end
local function personal(m,final,updated)
    metrics.rosters=metrics.rosters+1
    local guid=read(UnitGUID,"player") or P.guid
    local direct=guid and read(api.GetScoreInfoByPlayerGuid,guid)
    local player={}
    -- The initial cached scoreboard can belong to the previous battle.
    local collect=(final or updated or m.scoreEvent) and m
    snapshot(direct,player,collect)
    local rows,counts={},{}
    local roster=not final and {}
    local name=read(UnitName,"player")
    local full=name and name.."-"..(read(GetNormalizedRealmName) or GetRealmName())
    local count=read(GetNumBattlefieldScores)
    for i=1,math.min(100,count or 100) do
        local row=read(api.GetScoreInfo,i)
        if not row and not count then break end
        if row then
            local side=field(row,"faction")
            if side then counts[side]=(counts[side] or 0)+1 end
            local id,n=field(row,"guid"),field(row,"name")
            local own
            if guid and id then own=id==guid
            else own=n and (n==full or n==name) end
            if roster and (side==0 or side==1) then
                -- Forever's battleground scoreboard uses honorLevel as the PvP rank.
                local rank=field(row,"honorLevel") or field(row,"honorRank") or field(row,"pvpRank")
                if own and not rank then rank=field(direct,"honorLevel") or P.rank end
                if type(rank)~="number" or rank<1 or rank>14 or rank%1~=0 then rank=nil end
                roster[#roster+1]={side=side,guid=id,name=n or (own and name) or "—",own=own,
                    rank=rank,class=field(row,"classToken")}
            end
            if own or final then
                local r={}
                snapshot(row,r,own and collect)
                if final and next(r) then rows[#rows+1]=r end
                if own then
                    -- The two views of the scoreboard can refresh out of order.
                    for _,key in ipairs(keys) do
                        local v=r[key]
                        if v~=nil and (key=="honorGained" or player[key]==nil or (type(v)=="number" and key~="faction" and v>player[key])) then
                            player[key]=v
                        end
                    end
                    for k,v in pairs(r.stats or {}) do
                        player.stats=player.stats or {}
                        player.stats[k]=math.max(player.stats[k] or 0,v)
                    end
                end
            end
        end
    end
    if roster then P.teamMatch,P.teamRows=m,roster end
    if name then P.d.displayName=fullName(name,player.name) or P.d.displayName end
    if next(counts) then m.alliance,m.horde=counts[1],counts[0] end
    if #rows>0 then m.rows=rows end
    local changed=false
    for _,key in ipairs(keys) do
        local value=player[key]
        if value~=nil then
            local prev=m[key]
            if type(value)=="number" and key~="faction" and key~="honorGained" and prev then value=math.max(value,prev) end
            if prev~=value then changed=true end
            m[key]=value
        end
    end
    for k,v in pairs(player.stats or {}) do
        m.stats=m.stats or {}
        v=math.max(v,m.stats[k] or 0)
        if m.stats[k]~=v then changed=true end
        m.stats[k]=v
    end
    if updated then m.scoreEvent=time() end
    if changed then m.scoreChanged=time() end
    m.scoreUnavailable=player.damageDone==nil and player.healingDone==nil
    m.hiddenScores={}
    for _,key in ipairs(keys) do
        if player[key]==nil then m.hiddenScores[key]=true end
    end
    matchClock(m)
    m.team=m.faction or P.team
end
function P.matchRP(m)
    -- Prefer a match-specific payout when the client supplies one.
    local reward=m.rewards and m.rewards[3468]
    if reward and reward>0 then return reward end
    local gain=m.startRP and P.d.rp and P.d.rp-m.startRP
    if m.gainSession==P.start and m.startGain and P.earnedRP then
        gain=math.max(gain or 0,P.earnedRP-m.startGain)
    end
    -- Rank progress can move while the currency balance stays at zero.
    -- Compare with the entry bar, independently of earlier session gains.
    if m.entryRank and m.entryStep and P.step and P.rank then
        local delta
        if P.rank==m.entryRank then delta=P.step-m.entryStep
        elseif P.rank==m.entryRank+1 and m.entryLimit then
            delta=m.entryLimit-m.entryStep+P.step
        end
        if delta then gain=math.max(gain or 0,delta) end
    end
    return gain
end
local function refreshResultRP()
    local m=pendingReward
    if not m then return end
    if P.d.live or time()>m.ended+35 then pendingReward=nil; return end
    local gain=P.matchRP(m)
    if gain==nil or gain==m.rp then return end
    m.rp=gain
    P.analytics.changed(m)
    return true
end
function P.matchHonor(m)
    local observed
    if m.gainSession==P.start and m.startEarned and P.earned then
        observed=P.earned-m.startEarned
    elseif m.startHonor and P.d.honor then
        observed=P.d.honor-m.startHonor
    end
    -- Scoreboard rows can still belong to the previous instance on entry.
    -- Zero is a valid wallet delta even when the scoreboard is unavailable.
    if not m.ended and observed~=nil then return math.max(0,observed) end
    if m.ended and observed and observed>0 then m.observedHonor=observed end
    return m.honorGained or m.observedHonor
end
local function capture(m)
    personal(m,true)
    local rewards=read(api.GetPostMatchCurrencyRewards)
    if rewards then
        for i=1,32 do
            local reward=field(rewards,i)
            if not reward then break end
            local id=field(reward,"currencyType")
            local amount=field(reward,"quantityChanged")
            if id and amount then
                m.rewards=m.rewards or {}
                m.rewards[id]=amount
            end
        end
    end
    local loot=read(api.GetPostMatchItemRewards)
    if loot then
        local found={}
        for i=1,32 do
            local item=field(loot,i)
            if not item then break end
            local id=field(item,"itemID") or P.UI.itemID(field(item,"link"))
            if id then found[#found+1]={id=id,count=field(item,"quantity") or 1} end
        end
        if #found>0 then m.items=found end
    end
    m.winner=m.winner or read(api.GetActiveMatchWinner) or read(GetBattlefieldWinner)
    local team=m.faction or m.team
    if team and (m.winner==0 or m.winner==1) then m.result=team==m.winner and "Win" or "Loss" end
    m.rp=P.matchRP(m)
    m.matchHonor=P.matchHonor(m)
    if m.startHonor and P.d.honor then m.net=P.d.honor-m.startHonor end
    if m.elapsed then m.duration=m.elapsed end
end

local function finish(winner,elapsed,abandoned)
    local d=P.d
    local m=d.live
    if not m then return end
    trackReputation(m)
    m.ended=time()
    m.result=abandoned and "Partial" or "Unknown"
    if not abandoned then
        m.winner=clean(winner)
        m.elapsed=clean(elapsed)
        wallet()
        capture(m)
        P.completed,pendingReward=m,m
    end
    d.live=nil
    bounded(d.matches,m,2000)
    local older=d.matches[#d.matches-100]
    if older then older.rows=nil end
    m.nodes,m.sample,m.scoreTimes=nil,nil,nil
    P.analytics.changed(m)
    P.summary=m
    P.view=3
    P.expiry=time()+35
end
P.finish=finish

local function sync()
    local map,kind,_,_,_,_,_,id=GetInstanceInfo()
    local d=P.d
    if d.live and (kind~="pvp" or d.live.instance~=id or time()-(d.live.seen or d.live.at)>7200) then
        finish(nil,nil,true)
    end
    if kind~="pvp" then P.completed=nil; return end
    if P.completed and P.completed.instance~=id then P.completed=nil end
    if P.completed then
        if time()-P.completed.ended<6 then
            trackReputation(P.completed)
            capture(P.completed)
            P.analytics.changed(P.completed)
        end
        return
    end
    if not d.live then begin(map,id) end
    local m=d.live
    trackReputation(m)
    m.seen=time()
    requestScores(m)
    -- Most requests produce an event within five seconds. Keep polling
    -- for clients that miss the event or initially return stale rows.
    local fallback=m.scoreEvent and 7 or 3
    if not m.scoreRead or time()-m.scoreRead>=fallback then
        personal(m,false)
        m.scoreRead=time()
    else
        matchClock(m)
    end
    m.markers=nil
    battlefield(m)
    P.objectives.update(m,true)
    local winner=read(GetBattlefieldWinner)
    if winner==0 or winner==1 then finish(winner)
    else P.checkBuffs(m) end
end

local f=CreateFrame("Frame")
P.unavailable={}
-- Blizzard's popup omits the function name. Report each blocked action once per session.
local reported={}
if type(f.RegisterUnitEvent)=="function" then
    pcall(f.RegisterUnitEvent,f,"UNIT_SPELLCAST_SENT","player")
end
local groupChat={}
for _,channel in ipairs({"INSTANCE_CHAT","INSTANCE_CHAT_LEADER","RAID","RAID_LEADER","RAID_WARNING",
    "PARTY","PARTY_LEADER","BATTLEGROUND","BATTLEGROUND_LEADER"}) do
    local event="CHAT_MSG_"..channel
    if pcall(f.RegisterEvent,f,event) then groupChat[event]=true
    elseif not channel:find("^BATTLEGROUND") then table.insert(P.unavailable,event) end
end
for _,event in ipairs({"CHAT_MSG_ADDON","ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN","MERCHANT_SHOW","MERCHANT_UPDATE","PLAYER_STARTED_MOVING","PLAYER_STOPPED_MOVING","GLOBAL_MOUSE_DOWN","PLAYER_LOGIN","PLAYER_LOGOUT","PLAYER_ENTERING_WORLD","ITEM_DATA_LOAD_RESULT","AREA_POIS_UPDATED","UPDATE_UI_WIDGET","START_TIMER","PVP_MATCH_COMPLETE","PVP_MATCH_ACTIVE",
    "UPDATE_BATTLEFIELD_SCORE","PLAYER_DEAD","CURRENCY_DISPLAY_UPDATE","UPDATE_BATTLEFIELD_STATUS",
    "CHAT_MSG_MONSTER_YELL","CHAT_MSG_RAID_BOSS_EMOTE","CHAT_MSG_BG_SYSTEM_ALLIANCE","CHAT_MSG_BG_SYSTEM_HORDE","CHAT_MSG_BG_SYSTEM_NEUTRAL",
    "DUEL_INBOUNDS","DUEL_FINISHED","CHAT_MSG_SYSTEM","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do
    if not pcall(f.RegisterEvent,f,event) then table.insert(P.unavailable,event) end
end
-- Local estimate only. Keep activity out of saved match records.
local activityMatch,lastAction
local function active(m)
    activityMatch,lastAction=m,time()
    P.afkRemaining=nil
end
local function checkIdle(m)
    if m~=activityMatch then active(m) end
    P.inactiveRemaining=nil
    if not m then return end
    -- A reported player's Inactive debuff requires PvP combat. Movement
    -- cannot dismiss this warning while the client still shows the aura.
    local aura=read(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID,43681)
    local expiry=field(aura,"expirationTime")
    if expiry and expiry>0 and GetTime then
        P.inactiveRemaining=math.max(0,math.ceil(expiry-GetTime()))
    end
    if (read(GetUnitSpeed,"player") or 0)>0 then active(m) end
    local idle=time()-lastAction
    P.afkRemaining=idle>=60 and math.max(0,300-idle) or nil
end
function P.tick()
    if not P.d then return end
    logMinute()
    wallet()
    sync()
    if P.teamMatch~=P.d.live then P.teamMatch,P.teamRows=nil,nil end
    checkIdle(P.d.live)
    refreshResultRP()
    queue()
    if P.duel and time()-P.duel>900 then P.duel=nil end
    if P.expiry and time()>P.expiry then P.summary=nil end
    P.world.scan()
    P.render()
end
local function login()
    ForeverPvPDB=ForeverPvPDB or {version=1,characters={},settings={}}
    P.db=ForeverPvPDB
    P.cfg=P.db.settings
    if P.cfg.showReputation==nil then P.cfg.showReputation=false end
    if P.cfg.hideExalted==nil then P.cfg.hideExalted=true end
    P.cfg.reputationMaps=P.cfg.reputationMaps or {}
    P.initPings()
    if P.cfg.bgView==3 then P.cfg.bgView=2 end
    P.guid=read(UnitGUID,"player")
    P.key=UnitName("player").."-"..GetRealmName()
    local chars=P.db.characters
    -- Retire only the old Field Log, including for offline characters.
    for _,character in pairs(chars) do
        if type(character)=="table" then character.log=nil end
    end
    chars[P.key]=chars[P.key] or {matches={},favorites={}}
    P.d=chars[P.key]
    P.d.displayName=characterName(UnitName("player"),P.d)
    logMinute()
    P.team=UnitFactionGroup("player")=="Alliance" and 1 or 0
    P.d.team=P.team
    P.d.classToken=select(2,read(UnitClass,"player"))
    P.d.race=select(2,read(UnitRace,"player"))
    P.d.sex=read(UnitSex,"player")
    P.startSession()
    local last=P.d.matches[#P.d.matches]
    if last and last.result~="Partial" and time()-last.ended<120 and read(GetBattlefieldWinner) then P.completed=last end
    P.view=P.d.live and P.layout.viewFor(P.d.live.map) or 3
    P.setup()
    P.tick()
    C_Timer.NewTicker(1,P.tick)
end
-- A single frame can contain dozens of notifications for the same data.
-- Batch reads by match, keeping announcements themselves synchronous.
local pending
local widgetMap,widgetScene
local function flush()
    metrics.batches=metrics.batches+1
    local batch=pending
    pending=nil
    local m=batch.match
    if batch.final and P.completed==m and not P.d.live and time()-m.ended<=30 then
        local map,kind=GetInstanceInfo()
        if kind=="pvp" and map==m.map then
            local duration=m.duration
            personal(m,true,true)
            m.duration=duration
            if m.honorGained then m.matchHonor=m.honorGained end
            P.analytics.changed(m)
            P.render()
        end
        return
    end
    if P.d.live~=m or m.ended then return end
    if batch.score then
        personal(m,false,true)
        m.scoreRead=time()
    end
    local redraw=batch.score or batch.map or batch.chat
    if batch.map or (batch.score and P.objectives.scene(m.map)=="Frost") then
        m.markers=nil
        battlefield(m)
        P.objectives.update(m,true,batch.ids)
    elseif batch.widgetScores or batch.score then
        P.objectives.update(m,false,batch.ids)
        redraw=true
    end
    if redraw then P.render() end
end
local function schedule(m,key,id)
    local first=not pending
    if first or pending.match~=m then pending={match=m,ids={},n=0} end
    pending[key]=true
    if id and not pending.ids[id] and pending.n<16 then
        pending.ids[id]=true
        pending.n=pending.n+1
    end
    if first then C_Timer.After(.2,flush) end
end
function P.previewCall(m,text)
    if m and m==P.d.live and not m.ended and P.objectives.report(m,text,nil,nil,"preview") then
        schedule(m,"chat")
    end
end
f:SetScript("OnEvent",function(_,event,a,b,...)
    if event=="ADDON_ACTION_BLOCKED" or event=="ADDON_ACTION_FORBIDDEN" then
        if clean(a)=="ForeverPvP" then
            local name=clean(b) or "unknown action"
            if not reported[name] then
                reported[name]=true
                print("Forever PvP • "..event.." • "..name)
            end
        end
        return
    end
    if event=="PLAYER_LOGIN" then login(); return end
    if event=="PLAYER_LOGOUT" and P.d then P.saveProfile(); return end
    if not P.d then return end
    metrics.events=metrics.events+1
    local m=P.d.live
    if event=="PLAYER_STARTED_MOVING" or event=="PLAYER_STOPPED_MOVING" or event=="GLOBAL_MOUSE_DOWN"
        or (event=="UNIT_SPELLCAST_SENT" and clean(a)=="player") then
        if m then
            local warned=P.afkRemaining
            active(m)
            if warned then P.render() end
        end
        return
    end
    if event=="CHAT_MSG_ADDON" then
        P.buffMessage(m,clean(a),clean(b),clean(select(1,...)))
    elseif groupChat[event] then
        if m then
            local text,guid=clean(a),clean(select(10,...))
            if type(text)~="string" then metrics.chatHidden=metrics.chatHidden+1; return end
            metrics.chatReadable=metrics.chatReadable+1
            local sender=clean(b)
            if m.waiting and text:find("Missing buffs (players): ",1,true)==1 and event:find("^CHAT_MSG_INSTANCE_CHAT") then
                m.buffChecked=true
            end
            local own=guid and guid==P.guid or (not guid or guid=="") and sender and (sender==P.key or sender==UnitName("player"))
            local confirmed=P.objectives.echo(m,text,guid)
            local matched=P.objectives.report(m,text,sender,nil,own and "echo")
            if matched then metrics.chatMatched=metrics.chatMatched+1 end
            if matched or confirmed then schedule(m,"chat") end
        end
    elseif event=="START_TIMER" then
        local seconds=clean(b)
        if clean(a)==timerType and type(seconds)=="number" and seconds>0 then
            if not m then pendingStart=time()+seconds
            else
                countdown(m,time()+seconds)
                P.render()
            end
        end
    elseif event=="MERCHANT_SHOW" or event=="MERCHANT_UPDATE" then P.rewards.merchant()
    elseif event=="ITEM_DATA_LOAD_RESULT" then
        P.UI.itemLoaded(clean(a))
    elseif event=="AREA_POIS_UPDATED" and m then
        metrics.pois=metrics.pois+1
        schedule(m,"map")
    elseif event=="UPDATE_UI_WIDGET" and m then
        metrics.widgets=metrics.widgets+1
        local id=field(clean(a),"widgetID")
        if id then
            if widgetMap~=m.map then widgetMap,widgetScene=m.map,P.objectives.scene(m.map) end
            if widgetScene=="Pines" or widgetScene=="Isles" or widgetScene=="Basin" then
                schedule(m,"widgetScores",id)
            end
        end
    elseif event=="UPDATE_BATTLEFIELD_SCORE" then
        metrics.scores=metrics.scores+1
        if m then schedule(m,"score")
        elseif P.completed and time()-P.completed.ended<=30 then schedule(P.completed,"final") end
    elseif event=="PVP_MATCH_COMPLETE" then
        if not m and not P.completed then sync() end
        finish(a,b)
    elseif event=="PVP_MATCH_ACTIVE" then
        P.completed=nil
        pendingStart=nil
        sync()
        if P.d.live then started(P.d.live); P.render() end
    elseif event=="PLAYER_ENTERING_WORLD" then P.tick()
    elseif event=="CURRENCY_DISPLAY_UPDATE" then
        wallet()
        if refreshResultRP() then P.render() end
    elseif event=="UPDATE_BATTLEFIELD_STATUS" then queue()
    elseif event=="PLAYER_DEAD" then
        if m then m.observedDeaths=m.observedDeaths+1
        else P.world.onDeath() end
    elseif (event=="CHAT_MSG_MONSTER_YELL" or event=="CHAT_MSG_RAID_BOSS_EMOTE") and m and clean(a) and P.objectives.scene(m.map)=="Frost" then
        if P.objectives.message(m,event,a) then schedule(m,"chat") end
    elseif event:find("CHAT_MSG_BG_SYSTEM") and clean(a) then
        if not m then announcement(nil,a); return end
        bounded(m.events,{at=time(),text=a},40)
        local summary=announcement(m,a)
        P.objectives.message(m,event,a,summary)
        schedule(m,"chat")
    elseif (event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_REGEN_DISABLED") and m then P.render()
    elseif event=="DUEL_INBOUNDS" then P.duel=P.duel or time()
    elseif event=="DUEL_FINISHED" then P.duel=nil
    elseif event=="CHAT_MSG_SYSTEM" and m and clean(a) and (a:lower():find("battle") or a:lower():find("schlacht")) then
        local summary=announcement(m,a)
        if summary then P.objectives.message(m,event,a,summary); schedule(m,"chat") end
    end
end)
