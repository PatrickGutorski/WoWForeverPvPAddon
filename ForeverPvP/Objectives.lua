local _,P=...
local O={}
local style=P.UI.hud
P.objectives=O
local read=P.read
local A,H="Alliance","Horde"
local maps={
    Basin={"Stables","Blacksmith","Lumber Mill","Gold Mine","Farm"},
    Isles={"Shipwreck Cove","Abandoned Tower","Camp","Ruins"},
    Frost={"Dun Baldar North","Dun Baldar South","Icewing Bunker","Stonehearth Bunker",
        "Iceblood Tower","Tower Point","East Frostwolf Tower","West Frostwolf Tower",
        "Stormpike Aid Station","Stormpike Graveyard","Stonehearth Graveyard","Snowfall Graveyard",
        "Iceblood Graveyard","Frostwolf Graveyard","Frostwolf Relief Hut"},
    Pines={"Alliance flag","Horde flag"}
}
-- Forever AV instance 30. Each contested marker has its own ID, even when
-- its description still names the previous owner. Pairs follow maps.Frost
-- in Alliance-attacking, Horde-attacking order. Verified against Capping AV.
local avSeconds=301
local avAssaults={}
for index,pair in ipairs({
    {1353,1354},{1356,1357},{1381,1382},{1390,1391},
    {1379,1378},{1407,1406},{1363,1364},{1530,1529},
    {1396,1397},{1399,1400},{1393,1394},{1388,1387},
    {1375,1376},{1369,1370},{1373,1372},
}) do
    for j,id in ipairs(pair) do
        avAssaults[id]={index=index,name=maps.Frost[index],side=j==1 and A or H}
    end
end
function O.avAssault(id) return avAssaults[id] end
local aliases={
    Basin={{"ställe","stallungen","stalle"},{"schmiede"},{"sägewerk","sagewerk"},{"goldmine"},{"hof","bauernhof"}},
    Isles={{"schiffswrack"},{"verlassene"},{"lager"},{"ruinen"}},
    Frost={{"north bunker","north dun baldar","dun baldar - north","nordbunker"},{"south bunker","south dun baldar","dun baldar - south","südbunker"},{"eisschwingenbunker"},{"steinbruchbunker"},
        {"eisblutturm"},{"turmstellung"},{"frostwolf tower - east","östliche"},{"frostwolf tower - west","westliche"},
        {"aid station","lazarett"},{"stormpike gy","friedhof der sturmlanzen"},{"stonehearth gy","steinbruchfriedhof"},
        {"snowfall","schneefall"},{"iceblood gy","eisblutfriedhof"},{"frostwolf gy","friedhof der frostwölfe"},{"relief hut","heilerhütte"}}
}
function O.scene(map)
    local s=map:lower()
    if s:find("alterac") then return "Frost" end
    if s:find("warsong") or s:find("kriegshymnen") then return "Pines" end
    if s:find("arathi") then return "Basin" end
    if s:find("darkspear") or s:find("dunkelspeer") then return "Isles" end
    return "Dusk"
end
local function contains(s,words)
    for _,word in ipairs(words or {}) do if s:find(word,1,true) then return true end end
end
local function identify(scene,text)
    if scene=="Basin" and text:find("%f[%a]mine%f[%A]") then return 4 end
    for i,name in ipairs(maps[scene] or {}) do
        if text:find(name:lower(),1,true) or contains(text,(aliases[scene] or {})[i]) then return i end
    end
end
local function initial(scene,i)
    if scene=="Pines" then return "Home" end
    if scene~="Frost" or i==12 then return "Neutral" end
    return (i<=4 or i>=9 and i<12) and A or H
end
local function prepare(m)
    local scene=O.scene(m.map)
    if not maps[scene] then return end
    if scene=="Basin" and not m.snapshotChecked then
        -- A reload can restore synthetic timers from the previous release.
        m.snapshotChecked=true
        if m.nodes then m.poiOffset=nil end
        for _,node in ipairs(m.nodes or {}) do
            if node.state=="Contested" and node.ends and node.announced~=node.changed then
                node.ends,node.span,node.changed=nil,nil,nil
            end
        end
    end
    -- The first duration read can be zero while an active match loads.
    -- Discard only opening guesses, retaining observations and announcements.
    if not m.joinedLate and not m.waiting and not m.startsAt and m.at
        and (m.duration or 0)>time()-m.at+5 then
        m.joinedLate,m.opening=true,nil
        if scene=="Pines" then
            if m.bars=="0 / 0" then m.bars=nil end
            m.flagCaptures=nil
        end
        for _,node in ipairs(m.nodes or {}) do
            if not node.changed and not node.avMapSeen then node.state="Unknown" end
        end
    end
    local opening=not m.joinedLate and (m.waiting or m.startsAt or m.opening)
    if not m.nodes or not m.nodes[1] or m.nodes[1].name~=maps[scene][1] then
        m.nodes={}
        for i,name in ipairs(maps[scene]) do
            m.nodes[i]={name=name,state=opening and initial(scene,i) or "Unknown"}
        end
        if scene=="Isles" then m.nodes[5]={name="Center flag",state=opening and "Home" or "Unknown"} end
    elseif opening and not m.opening then
        for i,node in ipairs(m.nodes) do
            if node.state=="Unknown" then
                node.state=scene=="Isles" and i==5 and "Home" or initial(scene,i)
            end
        end
    end
    if opening then m.opening=true end
    return scene
end
local function set(node,state,side,seconds)
    node.flagSnapshot,node.noMarkerSince=nil,nil
    node.avContestedSeen=nil
    node.state=state
    node.side=side
    node.span=seconds
    node.ends=seconds and time()+seconds or nil
    node.changed=time()
end
local function faction(s)
    if s:find("alliance") or s:find("allianz") then return A end
    if s:find("horde") then return H end
end
local function currentScores(m)
    if not m.bars then return end
    local a,b=m.bars:match("(%d+)%s*/%s*(%d+)")
    return tonumber(a),tonumber(b)
end
-- Widget refreshes and capture announcements can arrive in either order.
-- Keep independent totals so a single capture never counts twice.
local function flagTotals(m,a,b)
    local oldA,oldB=currentScores(m)
    if not oldA and not m.opening and not (a and b) then return end
    local captures=m.flagCaptures or {}
    a=math.max(oldA or 0,captures[A] or 0,a or 0)
    b=math.max(oldB or 0,captures[H] or 0,b or 0)
    m.bars=a.." / "..b
end
-- Observed capture-to-reset windows in Forever, in seconds. Only the
-- battleground message confirms when the flag actually becomes available.
local respawnWindows={Pines={10,14},Isles={20,25}}
local function respawnText(n,remaining)
    local window=n.name=="Center flag" and respawnWindows.Isles or respawnWindows.Pines
    local last=math.ceil(remaining)
    local first=math.max(0,last-window[2]+window[1])
    return "Respawn "..first.."–"..last.."s"
end
local function flag(m,scene,s,side)
    local i=scene=="Isles" and 5 or nil
    if not i then
        local owner=faction(s:match("([%a]+) flag") or s:match("flagge der (%a+)") or "")
        if not owner and side then owner=side==A and H or A end
        if owner then i=owner==A and 1 or 2 end
    end
    if scene=="Pines" and contains(s,{"placed at their bases","flags are now","flaggen sind"}) then
        for _,node in ipairs(m.nodes) do set(node,"Home") end
        return "Flags reset"
    elseif i then
        local node=m.nodes[i]
        if contains(s,{"dropped","fallen gelassen","fallengelassen"}) then set(node,"Dropped",nil,10); return node.name,"dropped"
        elseif contains(s,{"returned","reset","respawned","zurückgebracht"}) then set(node,"Home"); return node.name,"returned"
        elseif contains(s,{"captured","erobert"}) then
            if node.state=="Resetting" and node.ends and node.ends>time() then return node.name,"captured" end
            if scene=="Pines" and m.opening and not m.joinedLate and node.state~="Resetting" then
                local scorer=i==1 and H or A
                m.flagCaptures=m.flagCaptures or {}
                m.flagCaptures[scorer]=math.min(3,(m.flagCaptures[scorer] or 0)+1)
                flagTotals(m)
            end
            set(node,"Resetting",nil,respawnWindows[scene][2])
            return node.name,"captured"
        elseif contains(s,{"picked up","taken the flag","aufgenommen","genommen"}) then
            set(node,"Carried",side)
            return node.name,"picked up"
        end
    end
end
local function objectiveMessage(m,event,text)
    local s=text:lower()
    local scene=prepare(m)
    if not scene then return end
    local channel=event=="CHAT_MSG_BG_SYSTEM_ALLIANCE" and A or event=="CHAT_MSG_BG_SYSTEM_HORDE" and H or nil
    if scene=="Pines" or (scene=="Isles" and s:find("flag")) then
        local name,action=flag(m,scene,s,channel)
        if name then return name,action,channel end
        return
    end
    local i=identify(scene,s:match("has [a-z]+ the (.+)") or s:match("claims the (.+)") or s)
    if not i then return end
    local node=m.nodes[i]
    if scene=="Frost" and i<=8 and node.state=="Destroyed" then return end
    local side=faction(s:match("unchecked,(.*)") or s:match("unchallenged,(.*)") or s) or channel
    local action
    if contains(s,{"destroyed","zerstört"}) then
        set(node,"Destroyed")
        action="destroyed"
    elseif contains(s,{"assault","under attack","attacked","claims ","claimed ","unchallenged","angegriffen","beansprucht","unangefochten"}) then
        if not side and (node.state==A or node.state==H) then side=node.state==A and H or A end
        if node.state~="Contested" or (side and node.side and node.side~=side) or not node.ends then
            set(node,"Contested",side or node.side,scene=="Frost" and avSeconds or 60)
        elseif side then node.side=side end
        node.announced=time()
        action="under attack"
    elseif scene=="Frost" and contains(s,{"was saved","has been saved","is safe","was defended","has defended","has been defended","verteidigt"}) then
        local owner=i<=8 and initial(scene,i) or side or (node.side==A and H or node.side==H and A)
        if owner then set(node,owner); node.announced=time(); action="defended" end
    elseif contains(s,{"has taken","have taken","controls ","defended","was taken by","was defended by","captured","erobert","verteidigt","übernommen"}) then
        if not side and node.state=="Contested" then
            side=node.side
            if side and contains(s,{"defended","verteidigt"}) then side=side==A and H or A end
        end
        if side then
            set(node,side); node.announced=time()
            action=contains(s,{"defended","verteidigt"}) and "defended" or side.." control"
        end
    else return end
    if action then return node.name,action,node.side or node.state end
end
local function openingBase(m,node)
    if node.announced or m.joinedLate or (m.bars and m.bars:find("[1-9]")) then return false end
    return m.waiting or m.startsAt or (m.bars=="0 / 0" and (m.duration or 0)<60)
end
local function reconcile(node,state,side,scene,m)
    if scene=="Frost" then
        if node.state=="Destroyed" then return end
        -- A Herald assault often precedes the map change. A static home
        -- faction marker is not a defense. Accept a return to controlled
        -- only after the map itself showed the contest, or on confirmation.
        if node.state=="Contested" and node.ends and node.ends>time() and state~="Destroyed" then
            if state=="Contested" then
                node.avContestedSeen=true
                node.side=node.side or side
                return
            end
            if not node.avContestedSeen or state=="Neutral" then return end
        end
        if state=="Contested" and node.state~="Contested" then
            if node.announced and time()-node.announced<2 then return end
            -- A first snapshot on late entry cannot tell us when it began.
            local timed=node.avMapSeen and node.state~="Unknown"
            set(node,state,side,timed and avSeconds or nil)
            node.avMapSeen,node.avContestedSeen=true,true
            return
        end
        node.avMapSeen=true
    end
    if scene=="Basin" and openingBase(m,node) then
        if node.state~="Neutral" or node.side then set(node,"Neutral") end
        return
    end
    if scene=="Basin" or scene=="Isles" then
        -- A newly announced assault can arrive before the previous owner's
        -- icon disappears. A faction cannot assault its own controlled base.
        if node.announced and time()-node.announced<2 then
            if node.state=="Contested" and state~="Contested" and state~=node.side then return end
            if node.state~="Contested" and state=="Contested" then return end
        end
        if state=="Contested" and side and node.state==side then return end
        if state=="Neutral" and node.state~="Unknown" then return end
    end
    if state=="Contested" then
        if node.state~="Contested" or (side and node.side and side~=node.side) then
            -- A transition from a known state gives us a start time. A
            -- first snapshot on joining mid-battle does not.
            -- Opening placeholders and the first visible icon are not
            -- evidence that a capture started while we were watching.
            local timed=(node.state==A or node.state==H or node.ends~=nil)
                and (scene=="Basin" or scene=="Isles")
            set(node,state,side,timed and 60 or nil)
        elseif side then node.side=side end
    elseif node.state~=state then
        set(node,state)
    end
end

-- Never iterate a game-owned list directly. Access can change during combat.
local function element(list,i) return list[i] end
-- Read the same faction icon rows as the Blizzard scoreboard. Identify a
-- base by its tooltip rather than assuming a fixed order on either side.
function O.widget(m,id,seen)
    local scene=O.scene(m.map)
    if scene~="Basin" and scene~="Isles" then return end
    local row=read(C_UIWidgetManager and C_UIWidgetManager.GetDoubleStateIconRowVisualizationInfo,id)
    if not row or read(function() return row.shownState end)~=1 then return end
    prepare(m)
    local found=false
    for _,side in ipairs({A,H}) do
        local icons=read(function() if side==A then return row.leftIcons else return row.rightIcons end end)
        for index=1,16 do
            local icon=icons and read(element,icons,index)
            if not icon then break end
            local state,one,two=read(function() return icon.iconState,icon.state1Tooltip,icon.state2Tooltip end)
            if state==1 or state==2 then
                local tip=((state==1 and (one or "") or two) or ""):lower()
                local i=identify(scene,tip) or identify(scene,((one or "").." "..(two or "")):lower())
                if i then
                    local held=state==1
                    if contains(tip,{"controlled","controls ","has taken","kontrolliert"}) then held=true
                    elseif contains(tip,{"assault","contested","under attack","umkämpft"}) then held=false
                    elseif state==2 then
                        -- A bare icon can be ambiguous. Prefer a named
                        -- controlled map point for the same faction.
                        for _,point in ipairs(m.markers or {}) do
                            if point.state==side and identify(scene,point.name:lower())==i then
                                held=true
                                break
                            end
                        end
                    end
                    reconcile(m.nodes[i],held and side or "Contested",side,scene,m)
                    if seen then seen[i]=true end
                    found=true
                end
            end
        end
    end
    return found
end

function O.markers(m,seen)
    local scene=prepare(m)
    if not scene or scene=="Pines" then return end
    if scene=="Frost" then
        seen=seen or {}
        -- Process conflict IDs first so an old owner in the same snapshot
        -- cannot clear an assault. Keep the deadline across repeat scans.
        for _,p in ipairs(m.markers or {}) do
            local assault=avAssaults[p.conflictID]
            if assault then
                local node=m.nodes[assault.index]
                seen[assault.index]=true
                if node.state~="Destroyed" then
                    local ongoing=node.state=="Contested" and (not node.side or node.side==assault.side)
                    local known=node.avMapSeen or node.ends or (m.opening and not m.joinedLate)
                    if not ongoing then
                        set(node,"Contested",assault.side,known and avSeconds or nil)
                    end
                    node.side=assault.side
                    node.avMapSeen,node.avContestedSeen=true,true
                    if p.remaining and p.remaining>0 and p.remaining<=avSeconds then
                        node.span,node.ends=avSeconds,time()+math.ceil(p.remaining)
                    end
                end
            end
        end
    end
    for _,p in ipairs(m.markers or {}) do
        local i=p.state and not p.conflictID and identify(scene,p.name:lower())
        local node=i and m.nodes[i]
        -- Allow one refresh for POIs to catch up with an announcement.
        if node and not (seen and seen[i]) and
            (p.explicit or not node.changed or time()-node.changed>=2) then
            reconcile(node,p.state,p.side,scene,m)
        end
    end
end

-- Some Classic clients expose resource totals through world-state text.
local function resourceText(index)
    local _,_,_,text,_,_,tooltip,dynamic=GetWorldStateUIInfo(index)
    return text,tooltip,dynamic
end
local function worldScores(pattern)
    local scores={}
    for i=1,math.min(30,read(GetNumWorldStateUI) or 0) do
        local text,tip,dyn=read(resourceText,i)
        local line=(tostring(text or "").." "..tostring(tip or "").." "..tostring(dyn or "")):lower()
        local a=line:match(pattern)
        local who=faction(line)
        if a and who then scores[who]=tonumber(a) end
    end
    return scores[A],scores[H]
end
local function widgetPoints(label,goal)
    if type(label)~="string" then return end
    local text=label:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    text=text:gsub("(%d),(%d%d%d)","%1%2")
    local points=tonumber(text:match("(%d+)%s*/%s*"..goal.."%f[%D]") or text:match("^%s*(%d+)%s*$"))
    if points and points<=goal then return points end
end
function O.scores(m,widgetIDs)
    local scene=O.scene(m.map)
    local goal=scene=="Pines" and 3 or 2000
    local textScores=scene=="Pines" or scene=="Isles" or scene=="Basin"
    local pattern="(%d+)%s*/%s*"..goal.."%f[%D]"
    local w=C_UIWidgetManager or {}
    local id=read(w.GetTopCenterWidgetSetID)
    local scores={}
    -- A loading widget can still show 0 / 0 beside a current score. Prefer
    -- a more advanced complete pair without mixing two different snapshots.
    local bestA,bestH
    local function consider(l,r)
        if not l or not r or l<0 or r<0 or l>goal or r>goal then return end
        if not bestA or (l>=bestA and r>=bestH) then bestA,bestH=l,r end
    end
    local widgets=id and read(w.GetAllWidgetsBySetID,id)
    for index=1,64 do
        local v=widgets and read(element,widgets,index)
        if not v then break end
        local wid=read(function() return v.widgetID end)
        if widgetIDs and wid then widgetIDs[wid]=true end
        local bar=read(w.GetDoubleStatusBarWidgetVisualizationInfo,wid)
        if bar and read(function() return bar.shownState end)==1 then
            local l,r,limit=read(function() return bar.leftBarValue,bar.rightBarValue,bar.leftBarMax end)
            if scene=="Frost" and l and r then scores.left,scores.right=l,r
            elseif not limit or limit==goal then consider(l,r) end
        end
        if textScores then
            local pair=read(w.GetDoubleIconAndTextWidgetVisualizationInfo,wid)
            if pair then
                local shown,left,right,lt,rt=read(function()
                    return pair.shownState,pair.leftText,pair.rightText,pair.leftTooltip,pair.rightTooltip
                end)
                local a,b=widgetPoints(left,goal),widgetPoints(right,goal)
                if shown==1 and a and b then
                    if faction((lt or ""):lower())==H or faction((rt or ""):lower())==A then a,b=b,a end
                    consider(a,b)
                end
            end
        end
        local single=read(w.GetIconAndTextWidgetVisualizationInfo,wid)
        if single then
            local label,tooltip,shown=read(function() return single.text,single.tooltip,single.shownState end)
            if shown==1 and label then
                local who=faction((label.." "..(tooltip or "")):lower())
                local points
                if textScores then points=widgetPoints(label,goal)
                else points=label:match(pattern) end
                if who and points then scores[who]=tonumber(points) end
            end
        end
    end
    if scores.left then return scores.left,scores.right end
    consider(scores[A],scores[H])
    if not bestA or (bestA==0 and bestH==0) then consider(worldScores(pattern)) end
    return bestA,bestH
end

local function counts(m)
    local a,b,unknown=0,0,false
    for i=1,#maps[O.scene(m.map)] do
        local n=m.nodes[i]
        if n.state==A then a=a+1
        elseif n.state==H then b=b+1
        elseif n.state=="Unknown" or (n.state=="Contested" and (not n.ends or not n.side or n.ends<=time())) then
            unknown=true
        end
    end
    return a,b,unknown
end
-- Arathi scores independently on each side. Simulate rate changes at the
-- outstanding assault deadlines, assuming no further player interventions.
local rate={[0]=0,10/12,10/9,10/6,10/3,30}
local function finishIn(points,n,pending)
    local t=0
    table.sort(pending)
    for _,at in ipairs(pending) do
        local gain=(at-t)*rate[n]
        if points+gain>=2000 then break end
        points=points+gain
        n=n+1
        t=at
    end
    if n==0 then return math.huge end
    return t+(2000-points)/rate[n]
end
-- A deposit changes the real score but is not recurring income. Shift
-- both overlapping baselines by the jump without advancing the tick clock.
local function scoreTick(s,side,points,delta,now)
    if delta==0 then return end
    local first,base,tick="first"..side,"base"..side,"tick"..side
    if delta>40 then
        s[first]=s[first]+delta
        if s.nextAt then s["next"..side]=s["next"..side]+delta end
        return
    end
    -- Discard the partial interval at entry. Count distinct scoring
    -- seconds, not the number of widget callbacks in the same frame.
    if not s[base] then s[base],s[first]=now,points end
    if now~=s[tick] then
        s["ticks"..side]=(s["ticks"..side] or 0)+1
        s["interval"..side]=now-(s[tick] or s.last)
        s[tick]=now
    end
end
local function sample(m,a,b)
    local left,right,unknown=counts(m)
    local s=m.sample
    local now=time()
    if s then s.stale=nil end
    if s and left==s.left and right==s.right then
        local stalledA=(left>0 or unknown) and now-(s.tickA or s.last)>20
        local stalledB=(right>0 or unknown) and now-(s.tickB or s.last)>20
        if (stalledA and a==s.a) or (stalledB and b==s.b) then
            s.stalled=true
            return
        end
        if stalledA or stalledB or s.stalled then s=nil end
    end
    if not s or left~=s.left or right~=s.right or now-s.last>6
        or a<s.a or b<s.b then
        m.sample={at=now,last=now,a=a,b=b,left=left,right=right,firstA=a,firstB=b,tickA=now,tickB=now}
        return
    end
    scoreTick(s,"A",a,a-s.a,now)
    scoreTick(s,"B",b,b-s.b,now)
    s.a,s.b,s.last=a,b,now
    -- Overlap windows so retiring older points never restarts the warm-up.
    if s.nextAt and now-s.at>=75 then
        s.at,s.firstA,s.firstB=s.nextAt,s.nextA,s.nextB
        s.baseA,s.baseB=s.nextTickA,s.nextTickB
        s.nextAt=nil
    end
    if not s.nextAt and now-s.at>=35 then
        s.nextAt,s.nextA,s.nextB=now,a,b
        s.nextTickA,s.nextTickB=s.tickA,s.tickB
    end
end
-- Recover pickups that happened before our chat subscription. Only update
-- unknown or inferred rows. Once chat confirms a row it takes precedence.
local flagTextures={[137200]=A,[137201]=A,[137218]=H,[137219]=H,AllianceFlag=A,HordeFlag=H}
local function recoverFlags(m,scene,ids,freshMap)
    if not m.joinedLate then return end
    local wsg=scene=="Pines"
    local first,last=wsg and 1 or 5,wsg and 2 or 5
    local function pending(n)
        return n.state=="Unknown" or n.flagSnapshot or (not wsg and n.state=="Carried" and not n.side)
            or (n.state=="Resetting" and not n.ends)
    end
    if not pending(m.nodes[first]) and not pending(m.nodes[last]) then return end
    local carrying,home={},{}
    local function observe(name,description,side)
        local text=(name.." "..(description or "")):lower()
        if not text:find("flag") then return end
        local i=5
        if wsg then
            i=identify(scene,text)
            if not i and text:find("flagge der allianz") then i=1 end
            if not i and text:find("flagge der horde") then i=2 end
        end
        if not i then return end
        if contains(text,{"at base","at the base","at its base","returned","at home","in der basis"}) then
            home[i]=true
        elseif contains(text,{"carried","picked up","getragen","aufgenommen"}) then
            if wsg then carrying[i]=i==1 and H or A
            else carrying[i]=faction(text) or side end
        end
    end
    if freshMap then
        for _,point in ipairs(m.markers or {}) do
            observe(point.name,point.description,point.side)
        end
    end
    local widgets=C_UIWidgetManager or {}
    for id in pairs(ids) do
        local row=read(widgets.GetDoubleStateIconRowVisualizationInfo,id)
        if row and read(function() return row.shownState end)==1 then
            for _,side in ipairs({A,H}) do
                local icons=read(function() if side==A then return row.leftIcons else return row.rightIcons end end)
                for k=1,16 do
                    local icon=icons and read(element,icons,k)
                    if not icon then break end
                    local tip=read(function()
                        if icon.iconState==1 then return icon.state1Tooltip end
                        if icon.iconState==2 then return icon.state2Tooltip end
                    end)
                    if type(tip)=="string" then observe(tip,nil,side) end
                end
            end
        end
        local pair=read(widgets.GetDoubleIconAndTextWidgetVisualizationInfo,id)
        if pair and read(function() return pair.shownState end)==1 then
            local l,r=read(function() return pair.leftTooltip,pair.rightTooltip end)
            if type(l)=="string" then observe(l) end
            if type(r)=="string" then observe(r) end
        end
    end
    local count=read(GetNumBattlefieldFlagPositions)
    local map=read(C_Map and C_Map.GetBestMapForUnit,"player")
    local complete=map and type(count)=="number" and count>=0 and count<=last-first+1
    if complete then
        for k=1,count do
            local x,y,texture
            if C_PvP and C_PvP.GetBattlefieldFlagPosition then
                x,y,texture=read(C_PvP.GetBattlefieldFlagPosition,k,map)
            else x,y,texture=read(GetBattlefieldFlagPosition,k) end
            local team=flagTextures[texture]
            if not team or not x or not y then complete=false
            elseif wsg then carrying[team==A and 1 or 2]=team==A and H or A
            else carrying[5]=team end
        end
    end
    -- A carrier aura also works when the map hides the marker or uses a
    -- neutral texture. Limit group scans to the regular map refresh.
    local aura=C_UnitAuras and C_UnitAuras.GetUnitAuraBySpellID
    if freshMap and aura then
        local function check(unit)
            if wsg then
                if read(aura,unit,23335) then carrying[1]=H end -- Silverwing
                if read(aura,unit,23333) then carrying[2]=A end -- Warsong
            elseif read(aura,unit,1284560) then
                local team=read(UnitFactionGroup,unit)
                if team==A or team==H then carrying[5]=team end
            end
        end
        check("player")
        check("target")
        check("focus")
        check("arena1")
        check("arena2")
        for k=1,math.min(40,read(GetNumGroupMembers) or 0) do check("raid"..k) end
        local plates=read(C_NamePlate and C_NamePlate.GetNamePlates)
        for k=1,40 do
            if carrying[first] and carrying[last] then break end
            local plate=plates and read(element,plates,k)
            if not plate then break end
            local unit=P.plateUnit(plate)
            if unit then check(unit) end
        end
    end
    for i=first,last do
        local n=m.nodes[i]
        if pending(n) then
            local side=carrying[i]
            local state
            if side==A or side==H then state="Carried"
            elseif n.state=="Carried" and not n.flagSnapshot then n.noMarkerSince=nil
            elseif home[i] then state="Home"
            elseif freshMap and complete and m.bars then
                -- Wait out loading snapshots. An unavailable or unreadable
                -- flag feed is never equivalent to a count of zero.
                n.noMarkerSince=n.noMarkerSince or time()
                if time()-n.noMarkerSince>=5 then state="Home" end
            elseif freshMap then n.noMarkerSince=nil end
            if state then
                if state=="Carried" then n.noMarkerSince=nil else side=nil end
                if state~=n.state or side~=n.side then
                    set(n,state,side)
                    n.flagSnapshot=true
                end
            end
        end
    end
end
function O.update(m,freshMap,widgetIDs)
    local scene=prepare(m)
    if not scene then return end
    -- A missed confirmation must not leave a completed timer running.
    for _,node in ipairs(m.nodes) do
        if node.ends and time()>node.ends+5 then
            if node.state=="Contested" and (scene=="Basin" or scene=="Isles" or scene=="Frost") then
                set(node,"Contested",node.side)
            else set(node,"Unknown") end
        end
    end
    local resource=scene=="Isles" or scene=="Basin"
    local ids=(resource or (scene=="Pines" and m.joinedLate)) and (widgetIDs or {})
    local a,b=O.scores(m,ids)
    if scene=="Pines" then
        if a and b and a>=0 and b>=0 and a<=3 and b<=3 then flagTotals(m,a,b)
        else flagTotals(m) end
        recoverFlags(m,scene,ids,freshMap)
        return
    end
    if resource then
        local oldA,oldB=currentScores(m)
        if (m.joinedLate and a==0 and b==0)
            or not a or not b or a<0 or b<0 or a>2000 or b>2000 or (oldA and (a<oldA or b<oldB)) then
            a,b=nil,nil
        end
    end
    -- Apply scores before icons so the first nonzero score overrides an
    -- opening placeholder on the same refresh.
    if a and b then m.bars=a.." / "..b end
    if scene=="Isles" then recoverFlags(m,scene,ids,freshMap) end
    local seen={}
    if ids then
        for id in pairs(ids) do O.widget(m,id,seen) end
    end
    if freshMap then O.markers(m,seen) end
    if resource and not a then
        if scene=="Basin" then m.scoreTimes={stale=true}
        elseif m.sample then m.sample.stale=true end
        return
    end
    if scene=="Basin" and a==0 and b==0 then
        for _,node in ipairs(m.nodes) do
            if openingBase(m,node) and (node.state~="Neutral" or node.side) then set(node,"Neutral") end
        end
    end
    if not a or not b then m.bars=nil; m.scoreTimes=nil; return end
    if scene=="Basin" then
        local prev=m.scoreTimes or {}
        local left,right=counts(m)
        m.scoreTimes={a=a,b=b,left=left,right=right,
            atA=a==prev.a and left==prev.left and prev.atA or time(),
            atH=b==prev.b and right==prev.right and prev.atH or time()}
    elseif scene=="Isles" then sample(m,a,b) end
end
local function paceETA(points,first,base,tick,interval,now)
    if points<=first or tick<=base then return math.huge end
    -- Count down between score ticks, but stop extrapolating if a tick is late.
    local age=math.min(now-tick,math.max(0,(interval or 1)-1))
    return math.max(0,(2000-points)*(tick-base)/(points-first)-age)
end
function O.forecast(m,a,b)
    if not a or not b or a>=2000 or b>=2000 then return end
    local scene=O.scene(m.map)
    local left,right,unknown=counts(m)
    local ta,tb,reason,needed
    if m.joinedLate and a==0 and b==0 then return end
    if scene=="Basin" and not unknown then
        local pending={[A]={},[H]={}}
        for _,node in ipairs(m.nodes) do
            if node.ends then table.insert(pending[node.side],node.ends-time()) end
        end
        local last=m.scoreTimes
        if last then
            if last.stale then return end
            -- Estimate progress between ticks. Stop if the score feed stalls.
            local ageA=time()-last.atA
            local ageH=time()-last.atH
            if (left>0 and ageA>20) or (right>0 and ageH>20) then return end
            if left==last.left then a=math.min(1999,a+ageA*rate[left]) end
            if right==last.right then b=math.min(1999,b+ageH*rate[right]) end
        end
        local ours=(m.team or P.team)==1
        local ownScore,otherScore=ours and a or b,ours and b or a
        for held=1,5 do
            if finishIn(ownScore,held,{})<finishIn(otherScore,5-held,{}) then
                needed=held
                break
            end
        end
        ta=finishIn(a,left,pending[A])
        tb=finishIn(b,right,pending[H])
        reason="Current bases hold and active captures finish uncontested. Server ticks can shift the result."
    elseif scene=="Isles" and m.sample then
        local s=m.sample
        if s.stale or s.stalled or s.left~=left or s.right~=right then return end
        -- Fast ticks need less warm-up. Keep the longer observation window
        -- for sparse updates, including offset ticks after a late join.
        local elapsed=s.last-s.at
        if elapsed<25 then
            if elapsed<8 then return end
            if (left>0 or unknown or a>s.firstA) and (s.ticksA or 0)<3 then return end
            if (right>0 or unknown or b>s.firstB) and (s.ticksB or 0)<3 then return end
        end
        ta=paceETA(a,s.firstA,s.baseA or s.at,s.tickA or s.last,s.intervalA,s.last)
        tb=paceETA(b,s.firstB,s.baseB or s.at,s.tickB or s.last,s.intervalB,s.last)
        -- A flat score is evidence of no income only with confirmed zero bases.
        if (ta==math.huge and (left>0 or unknown)) or (tb==math.huge and (right>0 or unknown)) then return end
        -- Approximate a four-base split assuming equal income per base, without flag deposits.
        local alliance=(m.team or P.team)==1
        local own,other=alliance and a or b,alliance and b or a
        for held=1,4 do
            if (2000-own)*(4-held)<(2000-other)*held then needed=held; break end
        end
        reason="Recent resource pace only. Future flag deliveries and base changes are unpredictable."
    else return end
    if math.min(ta,tb)==math.huge then return end
    if math.abs(ta-tb)<12 then return "Too close",math.min(ta,tb),reason,needed end
    local win=(ta<tb)==((m.team or P.team)==1)
    return win and "Win" or "Loss",math.min(ta,tb),reason,needed
end

local function clock(sec)
    sec=math.max(0,math.ceil(sec))
    return string.format("%02d:%02d",math.floor(sec/60),sec%60)
end
local colors={[A]="blue",[H]="red",Neutral="sub",Contested="gold",Destroyed="dim",Home="mint"}
local symbols={
    Basin={"Stable","Smith","Mill","Mine","Farm"},
    Isles={"Ship","Tower","Camp","Ruins","Season"},
    Pines={"Season","Season"}
}
local function symbol(scene,index)
    if scene=="Frost" then return index<=4 and "Bunker" or index<=8 and "Tower" or "Graveyard" end
    return symbols[scene][index]
end

-- Key confirmations by objective for timers and by match for estimates.
local calls=setmetatable({},{__mode="k"})
local reportFeedback=setmetatable({},{__mode="k"})
local function confirmReport(key,text)
    local report=reportFeedback[key]
    if report and report.message==text and GetTime()-report.at<5 then
        report.message=nil
        report.checkedUntil=GetTime()+2
        return true
    end
end
-- Only mark a call confirmed when the client's own instance message arrives.
-- Never resend automatically on a missing echo (it can be filtered).
function O.echo(m,text,guid)
    if not text or not guid or guid~=P.guid then return end
    if confirmReport(m,text) then return true end
    for _,node in ipairs(m.nodes or {}) do
        if confirmReport(node,text) then return true end
        local pending=calls[node]
        if pending and pending.message==text and not pending.confirmed then
            pending.confirmed=true
            P.metrics.chatEchoes=P.metrics.chatEchoes+1
            return
        end
    end
end
-- Secure buttons are independent of the frequently redrawn HUD. Never
-- anchor protected frames to it or change their attributes in combat.
local slots,used={},0
local reportLayer,reportButtons,reportCount=nil,{},0
local function background(f,r,g,b)
    local t=f:CreateTexture(nil,"BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(r,g,b,1)
    return t
end
local function makeWheel(toggle,attack)
    local prefix="ForeverPvPCall"..used..(attack and "Attack" or "Defense")
    local menu=CreateFrame("Frame",nil,toggle,"SecureHandlerShowHideTemplate")
    P.UI.hudLayer(menu,5)
    menu:SetSize(182,182)
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    menu:Hide()
    local function layer(asset,size,r,g,b,level)
        local t=menu:CreateTexture(nil,"ARTWORK",nil,level)
        t:SetTexture("Interface\\AddOns\\ForeverPvP\\Media\\"..asset..".tga")
        t:SetSize(size,size)
        t:SetPoint("CENTER")
        t:SetVertexColor(r,g,b)
        return t
    end
    layer("WheelDisc",182,.03,.06,.11,-5)
    layer("WheelDisc",176,.26,.35,.45,-4)
    layer("WheelDisc",174,.04,.07,.13,-3)
    layer("WheelDisc",76,.21,.29,.4,-2)
    layer("WheelDisc",73,.04,.07,.13,-1)
    local function text(frame,size,y)
        local l=frame:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        l:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size,"")
        l:SetPoint("CENTER",0,y)
        return l
    end
    local title,detail=text(menu,17,15),text(menu,11,-1)
    title:SetWidth(69)
    title:SetWordWrap(false)
    detail:SetTextColor(1,.82,.5)
    local slot={menu=menu,title=title,detail=detail,choices={}}
    menu:SetPoint("CENTER",toggle,"CENTER",0,0)
    -- Keep secure click regions separate. The center has no macro.
    local positions={{-54,-31},{-54,31},{0,62},{54,31},{54,-31},{0,-62},{0,0}}
    for i,caption in ipairs({"1","2","3","4","5+","Clear","Cancel"}) do
        local b=CreateFrame("Button",prefix..i,menu,"SecureActionButtonTemplate")
        local x,y=unpack(positions[i])
        if i==7 then b:SetSize(58,62)
        elseif x==0 then b:SetSize(60,46)
        else b:SetSize(48,58) end
        b:SetPoint("CENTER",x,y)
        b:RegisterForClicks("LeftButtonDown","LeftButtonUp")
        if i<7 then
            local wedge=layer("Wheel"..i,182,1,1,1,0)
            local label=text(b,i==6 and 12 or 19,i==6 and 5 or 0)
            local key=text(b,10,-10)
            b.caption,b.shortcut=label,key
            key:SetText(i==6 and "C" or "")
            label:SetText(attack and i==6 and "Attack" or caption)
            local function reset()
                if key then key:SetTextColor(.77,.85,.96) end
                if i==6 then
                    if attack then wedge:SetVertexColor(.43,.16,.12) else wedge:SetVertexColor(.07,.25,.24) end
                    if attack then label:SetTextColor(1,.82,.5) else label:SetTextColor(.38,.91,.76) end
                else
                    wedge:SetVertexColor(.11,.18,.28)
                    label:SetTextColor(.95,.96,1)
                end
                detail:SetText(slot.direction or "")
            end
            reset()
            b:SetScript("OnEnter",function()
                wedge:SetVertexColor(1,.82,.5)
                label:SetTextColor(.04,.07,.13)
                if key then key:SetTextColor(.04,.07,.13) end
                detail:SetText(slot.direction or attack and (i==6 and "Attack" or caption.." def") or (i==6 and "Clear" or caption.." inc"))
            end)
            b:SetScript("OnLeave",reset)
            b:SetAttribute("type1","macro")
            SecureHandlerWrapScript(b,"OnClick",menu,"return button, true",[[if not down then control:Hide() end]])
        else
            -- Keep Cancel visible alongside route directions and call previews.
            local cancel=text(b,12,-16)
            b.caption=cancel
            cancel:SetText(caption)
            local function normal() cancel:SetTextColor(1,.64,.58) end
            normal()
            b:SetScript("OnEnter",function() cancel:SetTextColor(1,1,1) end)
            b:SetScript("OnLeave",normal)
            b:RegisterForClicks("LeftButtonUp","RightButtonUp")
            SecureHandlerWrapScript(b,"OnClick",menu,[[
                control:Hide()
                if button=="RightButton" then control:GetFrameRef("alternate"):Show() end
            ]])
        end
        slot.choices[i]=b
    end
    -- Bind only while visible, including in combat. Use the same secure
    -- buttons for mouse and keyboard.
    menu:SetAttribute("prefix",prefix)
    menu:SetAttribute("_onshow",[[
        self:RegisterAutoHide(0.4)
        self:AddToAutoHide(self:GetFrameRef("row"))
        if self:GetAttribute("mouseOnly") then return end
        local prefix=self:GetAttribute("prefix")
        for i=1,6 do
            self:SetBindingClick(true,i==6 and "C" or ""..i,prefix..i,"LeftButton")
        end
    ]])
    menu:SetAttribute("_onhide",[[
        self:ClearBindings()
        self:UnregisterAutoHide()
    ]])
    return slot
end
local function makeSlot()
    local toggle=CreateFrame("Button",nil,UIParent,"SecureHandlerClickTemplate")
    P.UI.hudLayer(toggle,3)
    local backing=background(toggle,.11,.18,.27)
    local glyph=toggle:CreateTexture(nil,"ARTWORK")
    glyph:SetSize(19,19)
    glyph:SetPoint("CENTER")
    toggle:RegisterForClicks("LeftButtonUp","RightButtonUp")
    -- Only the action icon opens on hover. The rest of the row shares
    -- its secure click handler, without triggering wheels as the mouse passes.
    local row=CreateFrame("Button",nil,toggle,"SecureHandlerBaseTemplate")
    P.UI.hudLayer(row,3)
    row:RegisterForClicks("LeftButtonUp","RightButtonUp")
    row:SetPoint("RIGHT",toggle,"LEFT",0,0)
    for _,button in ipairs({toggle,row}) do
        local glow=button:CreateTexture(nil,"HIGHLIGHT")
        glow:SetPoint("TOPLEFT",row,"TOPLEFT",0,0)
        glow:SetPoint("BOTTOMRIGHT",toggle,"BOTTOMRIGHT",0,0)
        glow:SetColorTexture(.5,.8,1,.15)
    end
    local slot={backing=backing,glyph=glyph,toggle=toggle,defense=makeWheel(toggle,false),attack=makeWheel(toggle,true)}
    slot.row=row
    slot.attack.menu:SetFrameRef("row",row)
    slot.defense.menu:SetFrameRef("row",row)
    slot.hint=toggle:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    slot.hint:SetPoint("TOPLEFT",1,0)
    slot.hint:SetTextColor(1,.82,.5)
    slot.hint:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",9,"OUTLINE")
    toggle:SetFrameRef("defense",slot.defense.menu)
    toggle:SetFrameRef("attack",slot.attack.menu)
    slot.attack.menu:SetFrameRef("alternate",slot.defense.menu)
    slot.defense.menu:SetFrameRef("alternate",slot.attack.menu)
    -- Auto-hide only counts down after the cursor leaves a tracked region.
    -- Use a cancellable dwell instead, and never show a protected menu from
    -- an ordinary timer during combat lockdown.
    local pending
    local function cancelHover() pending=nil end
    toggle:SetScript("OnLeave",cancelHover)
    toggle:SetScript("OnHide",cancelHover)
    toggle:SetScript("OnMouseDown",cancelHover)
    toggle:SetScript("OnEnter",function(self,motion)
        if not motion or P.cfg.ringHover~=true or InCombatLockdown() then return end
        local ticket={}
        pending=ticket
        C_Timer.After(.5,function()
            if pending~=ticket then return end
            pending=nil
            if P.cfg.ringHover~=true or InCombatLockdown() or not self:IsVisible() or not self:IsMouseOver() then return end
            if slot.attack.menu:IsShown() or slot.defense.menu:IsShown() then return end
            local wheel=slot.enemy and slot.attack or slot.defense
            wheel.menu:Show()
        end)
    end)
    -- Only a secure input handler can open the wheel in combat.
    SecureHandlerWrapScript(toggle,"OnEnter",toggle,[[
        if PlayerInCombat() and self:GetAttribute("ringHover") then
            local attack=self:GetAttribute("enemy")
            self:GetFrameRef(attack and "attack" or "defense"):Show()
        end
    ]])
    local clickWheel=[[
        local attack=self:GetAttribute("enemy")
        if button=="RightButton" then attack=not attack end
        local menu=self:GetFrameRef(attack and "attack" or "defense")
        self:GetFrameRef(attack and "defense" or "attack"):Hide()
        if menu:IsShown() then menu:Hide() else menu:Show() end
    ]]
    toggle:SetAttribute("_onclick",clickWheel)
    SecureHandlerWrapScript(row,"OnClick",toggle,"local self=control; "..clickWheel)
    return slot
end
function O.callsActive()
    return slots[1] and slots[1].active
end
function O.beginCalls() used,reportCount=0,0 end
function O.endCalls()
    if InCombatLockdown and InCombatLockdown() then return end
    for i=reportCount+1,#reportButtons do
        local b=reportButtons[i]
        if b.buildReport then
            b:Hide()
            b.buildReport,b.tip,b.reportKey,b.tipAnchor=nil,nil,nil,nil
            b:SetAttribute("macrotext1",nil)
        end
    end
    for i=used+1,#slots do
        local s=slots[i]
        if s.active then s.attack.menu:Hide(); s.defense.menu:Hide(); s.toggle:Hide(); s.active=false; s.match=nil end
    end
end
-- Only abbreviate outbound chat. Keep the picker and HUD names intact.
local shortNames={
    ["Stables"]="ST", ["Blacksmith"]="BS", ["Lumber Mill"]="LM", ["Gold Mine"]="GM",
    ["Shipwreck Cove"]="Ship", ["Abandoned Tower"]="Tower", ["Center flag"]="Mid flag",
    ["Alliance flag"]="A flag", ["Horde flag"]="H flag",
    ["Dun Baldar North"]="DB North", ["Dun Baldar South"]="DB South",
    ["Icewing Bunker"]="IWB", ["Stonehearth Bunker"]="SHB",
    ["Iceblood Tower"]="IBT", ["Tower Point"]="TP",
    ["East Frostwolf Tower"]="East FW", ["West Frostwolf Tower"]="West FW",
    ["Stormpike Aid Station"]="Aid Station", ["Stormpike Graveyard"]="SPGY",
    ["Stonehearth Graveyard"]="SHGY", ["Snowfall Graveyard"]="SFGY",
    ["Iceblood Graveyard"]="IBGY", ["Frostwolf Graveyard"]="FWGY",
    ["Frostwolf Relief Hut"]="Relief Hut",
}
-- Keep player chat out of saved match data. Refreshed calls move to the end.
local lifetime=5
local reports=setmetatable({},{__mode="k"})
local function normalize(s)
    return s:lower():gsub("[^%w+]+"," "):match("^%s*(.-)%s*$")
end
local function activeReports(m,now)
    local list=reports[m]
    if list then
        while list[1] and list[1].expires<=now do table.remove(list,1) end
    end
    return list
end
function O.hasReports(m)
    local list=activeReports(m,GetTime and GetTime() or time())
    return list and #list>0
end
-- Match whole calls only. A source in "(from Lumber Mill)" is never the target.
local reportNames={}
for scene,names in pairs(maps) do
    reportNames[scene]={}
    for i,name in ipairs(names) do
        local tokens={normalize(name)}
        if shortNames[name] then tokens[#tokens+1]=normalize(shortNames[name]) end
        for _,alias in ipairs((aliases[scene] or {})[i] or {}) do tokens[#tokens+1]=normalize(alias) end
        if name=="Gold Mine" then tokens[#tokens+1]="mine" end
        -- Recognize calls from older versions in incoming chat.
        if name=="Shipwreck Cove" then tokens[#tokens+1]="sc" end
        if name=="Abandoned Tower" then tokens[#tokens+1]="at" end
        reportNames[scene][name]=tokens
    end
end
local prefixes={"bg defender","bgdefender","bgd","incoming bg","incbgs","incaller","inccaller","reporter"}
local function reportText(text)
    local s=normalize(text:gsub("{[%w]+}"," "):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""))
    for _,prefix in ipairs(prefixes) do
        if s:sub(1,#prefix+1)==prefix.." " then s=s:sub(#prefix+2); break end
    end
    if s:match("^e?fc ") then return s:gsub(" at "," ") end
    return s:gsub(" from .+$",""):gsub(" at "," "):gsub(" to "," "):gsub("^on my way ","omw ")
        :gsub(" is safe$"," safe"):gsub(" is clear$"," clear"):gsub("all clear","clear")
        :gsub("need help","help"):gsub("enemies incoming","incoming"):gsub("enemy incoming","incoming")
        :gsub("more than 5","5+")
end
local function reportTag(rest)
    if rest=="clear" or rest=="safe" then return "Clear","mint" end
    if rest=="help" then return "Help" end
    if rest=="omw" then return "On my way","blue" end
    if rest=="attack" then return "Attack","red" end
    local defenders=rest:match("^attack (%d%d?%+?) defenders?$")
    if defenders then return "ATK "..defenders,"red" end
    if rest=="inc" or rest=="incoming" then return "Incoming" end
    local count=rest:match("^(%d%d?%+?) inc$") or rest:match("^(%d%d?%+?) incoming$")
        or rest:match("^inc (%d%d?%+?)$") or rest:match("^incoming (%d%d?%+?)$")
        or rest:match("^([1-9]%+?)$")
    if count then return count.." Incoming" end
end
local lanes={mid="Mid",ramp="Ramp",gy="GY",graveyard="GY",tunnel="Tun",tun="Tun",fr="FR",roof="Roof"}
local sides={our="our",their="their",enemy="their",ally="Ally",alliance="Ally",horde="Horde"}
local directions={out=true,up=true,["in"]=true,from=true,to=true}
local function flagReport(m,s)
    local carrier,route=s:match("^(e?fc) (.+)$")
    local team=m.team or P.team
    if not carrier or (team~=0 and team~=1) then return end
    route=route:gsub(" side$",""):gsub("flag room$","fr")
    local first,rest=route:match("^(%a+) (.+)$")
    local label=carrier:upper()
    if directions[first] then label=label.." "..first; route=rest end
    local side,lane=route:match("^(%a+) (%a+)$")
    if side and not sides[side] then return end
    if side then label=label.." "..sides[side] end
    if not lanes[lane or route] then return end
    label=label.." "..lanes[lane or route]
    -- Their carrier holds our flag, and our carrier holds theirs.
    local alliance=(carrier=="efc")==(team==1)
    return m.nodes[alliance and 1 or 2],label
end
local function announcementsEnabled(m)
    return (m.layout or P.cfg).showAnnouncements~=false or m.debugAnnouncements
end
local function addReport(m,row,age)
    -- Audio can be enabled independently of the visible panel. Keep its
    -- five-second duplicate window without exposing hidden calls on re-enable.
    local enabled=announcementsEnabled(m)
    if not enabled and (row.game or not P.cfg.playerPing) then return end
    local now=GetTime and GetTime() or time()
    local list=activeReports(m,now) or {}
    row.hidden=not enabled
    -- Herald yells and battleground channels can echo the same event.
    if row.game then
        for i=#list,1,-1 do
            local prior=list[i]
            if prior.expires<now+lifetime-2 then break end
            if prior.game and prior.name==row.name and prior.tag==row.tag then return false end
        end
    end
    local merged=false
    if not row.game then
        -- Reinsert repeats as the newest row with a fresh timer. Changed
        -- incoming counts and Clear replace the old warning and can ping.
        local warning=row.incoming or row.tag=="Clear"
        for i=#list,1,-1 do
            local prior=list[i]
            if not prior.game and prior.name==row.name then
                if prior.tag==row.tag then
                    table.remove(list,i)
                    merged=true
                    row.pending=row.pending or prior.pending
                elseif warning and (prior.incoming or prior.tag=="Clear") then
                    table.remove(list,i)
                end
            end
        end
    end
    row.expires=now+lifetime-(age or 0)
    list[#list+1]=row
    if #list>4 then table.remove(list,1) end
    reports[m]=list
    return not merged
end
local function gameReport(m,text,summary,side,age,name)
    local tag=(summary or text):gsub("^%l",string.upper)
    return addReport(m,{game=true,name=name,tag=tag,tint=colors[side] or "mint"},age)
end
function O.message(m,event,text,summary)
    local name,action,side=objectiveMessage(m,event,text)
    if name then
        summary=action or name
    elseif not summary and not event:find("CHAT_MSG_BG_SYSTEM",1,true) then
        return
    end
    local duplicate=gameReport(m,text,summary,side,nil,action and name)==false
    if not duplicate then P.ping(m,"gamePing") end
    return true
end
function O.report(m,text,_,sampleAge,source)
    if (not announcementsEnabled(m) and not P.cfg.playerPing) or type(text)~="string" or (not m.nodes and not prepare(m)) then return end
    local scene=O.scene(m.map)
    local names=reportNames[scene]
    if not names then return end
    if source=="echo" then
        for _,row in ipairs(activeReports(m,GetTime()) or {}) do
            if row.pending==text then
                row.pending=nil
                return true
            end
        end
    end
    local s=reportText(text)
    local function record(node,tag,tint)
        local fresh=addReport(m,{name=node and node.name,tag=tag,tint=tint or "gold",
            incoming=tag:match("Incoming$")~=nil,
            pending=source=="preview" and text or nil},sampleAge)
        if fresh~=false and not sampleAge and not source then P.ping(m,"playerPing") end
        return true
    end
    -- Match the score, estimate and timer macros as well as wheel messages.
    local eta,outcome=text:match("^Estimated (%d+:%d%d) left %(([%a ]+)%)%.")
    if eta and (outcome=="Win" or outcome=="Loss" or outcome=="Too close") then
        return record(nil,"Estimate • "..outcome.." "..eta,"mint")
    end
    local a,b=text:match("^Alliance (%d) %- Horde (%d)%. We need ")
    if a and scene=="Pines" then return record(nil,"Alliance "..a.." • Horde "..b,"blue") end
    local bunkers,towers=s:match("^fortifications remaining alliance (%d%+?) bunkers horde (%d%+?) towers$")
    if bunkers and scene=="Frost" then return record(nil,bunkers.." bunkers • "..towers.." towers","blue") end
    if scene=="Pines" then
        local node,tag=flagReport(m,s)
        if node then return record(node,tag) end
    end
    for _,node in ipairs(m.nodes) do
        local detail=text:match("^"..node.name.." (.+)$")
        if detail then
            local timer=detail:match(" (%d+:%d%d) remaining$")
            if timer and (detail:find("^contested ") or detail:find("^dropped ") or detail:find("^resetting ")) then
                return record(node,timer)
            end
            local reset=detail:match("^%- Respawn (%d+–%d+s) %(estimated%)$")
            if reset then return record(node,reset) end
        end
        for _,token in ipairs(names[node.name] or {}) do
            local rest=s:match("^"..token.." (.+)$") or s:match("^(.+) "..token.."$")
            local count=s:match("^inc "..token.." (%d%d?%+?)$") or s:match("^incoming "..token.." (%d%d?%+?)$")
                or s:match("^(%d%d?%+?) "..token.." inc$") or s:match("^(%d%d?%+?) "..token.." incoming$")
            if count then rest=count.." inc" end
            local defenders=s:match("^attack "..token.." (%d%d?%+? defenders?)$")
            if defenders then rest="attack "..defenders end
            if rest then
                local tag,tint=reportTag(rest)
                if tag then return record(node,tag,tint) end
            end
        end
    end
end
local function enemyHeld(m,node)
    local team=m.team or P.team
    -- Each WSG row always refers to the player who can carry that flag.
    if O.scene(m.map)=="Pines" then return (node.name=="Alliance flag")==(team==1) end
    local owner=node.state
    if owner=="Carried" then owner=node.side end
    return (team==1 and owner==H) or (team==0 and owner==A) or false
end
local function callText(node,count,attack)
    local name=shortNames[node.name] or node.name
    if attack then return "Attack "..name..(count and " - "..count.." defender"..(count==1 and "" or "s") or "") end
    return name..(count and " - "..count.." incoming" or " clear")
end
local function modeIcon(enemy)
    return enemy and "Battle" or "Gear", enemy and "gold" or "mint"
end
local function showMode(slot,enemy)
    local asset=modeIcon(enemy)
    slot.glyph:SetTexture("Interface\\AddOns\\ForeverPvP\\Media\\"..asset..".tga")
    if enemy then slot.glyph:SetVertexColor(1,.82,.5)
    else slot.glyph:SetVertexColor(.38,.91,.76) end
end
local routeNames={"Tun","Ramp","GY","FR","Roof","Mid"}
local function routeCall(enemy,outbound,i)
    local carrier=enemy and "EFC" or "FC"
    local side=enemy==outbound and "our" or "their"
    if i==6 then return carrier.." mid" end
    local verb=i>=4 and "at" or outbound and "out" or "up"
    return carrier.." "..verb.." "..side.." "..routeNames[i]
end
local function secureCall(m,node,x,y,w,h,rowLeft)
    if m~=P.d.live or m.ended or not SecureHandlerWrapScript then return end
    local enemy=enemyHeld(m,node)
    if InCombatLockdown() then
        local old=slots[used+1]
        used=used+1
        if old and old.active and old.match==m and old.reversed~=(old.enemy~=enemy) then
            old.reversed=old.enemy~=enemy
            old.hint:SetText(old.reversed and "R" or "")
            showMode(old,enemy)
        end
        return
    end
    local hud=P.hud
    local left,top=hud:GetLeft(),hud:GetTop()
    if not left or not top then return end
    used=used+1
    local s=slots[used] or makeSlot()
    slots[used]=s
    if s.reversed then
        s.hint:SetText("")
        showMode(s,enemy)
        s.reversed=false
    end
    local hover=P.cfg.ringHover==true
    if s.hover~=hover then
        s.toggle:SetAttribute("ringHover",hover)
        s.hover=hover
    end
    local mouseOnly=P.cfg.wheelMouseOnly==true
    if s.mouseOnly~=mouseOnly then
        for _,wheel in ipairs({s.defense,s.attack}) do
            wheel.menu:Hide()
            wheel.menu:SetAttribute("mouseOnly",mouseOnly)
        end
        s.mouseOnly=mouseOnly
        s.active=false
    end
    local changed=s.enemy~=enemy
    if changed then
        showMode(s,enemy)
        s.enemy=enemy
        s.toggle:SetAttribute("enemy",enemy)
        s.attack.menu:Hide()
        s.defense.menu:Hide()
    end
    local scale=hud:GetEffectiveScale()/UIParent:GetEffectiveScale()
    if not changed and s.active and s.name==node.name and s.rowLeft==rowLeft and s.rowWidth==x-rowLeft and s.x==left+x and s.y==top-y and s.scale==scale and s.match==m then return end
    s.active,s.name,s.x,s.y,s.scale,s.match=true,node.name,left+x,top-y,scale,m
    s.toggle:SetScale(scale)
    s.toggle:ClearAllPoints()
    s.toggle:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",s.x,s.y)
    s.toggle:SetSize(w,h)
    s.rowLeft,s.rowWidth=rowLeft,x-rowLeft
    s.row:SetSize(s.rowWidth,h)
    local inset=2
    s.backing:ClearAllPoints()
    s.backing:SetPoint("CENTER")
    s.backing:SetSize(w-2*inset,h-2*inset)
    s.glyph:SetSize(14,14)
    s.glyph:ClearAllPoints()
    s.glyph:SetPoint("CENTER",0,0)
    local wsg=O.scene(m.map)=="Pines"
    for _,wheel in ipairs({s.defense,s.attack}) do
        local attack=wheel==s.attack
        wheel.menu:Hide()
        local name=shortNames[node.name] or node.name
        local outbound=attack==enemy
        wheel.direction=wsg and (outbound and "Going out" or "Going in") or nil
        wheel.detail:SetText(wheel.direction or "")
        if wsg then name=enemy and "EFC" or "FC" end
        wheel.title:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",#name>6 and 10 or #name>3 and 13 or 18,"")
        wheel.title:SetText(name)
        for i=1,6 do
            local text=wsg and routeCall(enemy,outbound,i) or callText(node,i<6 and (i==5 and "5+" or i) or nil,attack)
            local choice=wheel.choices[i]
            local label=choice.caption
            label:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",wsg and 11 or i==6 and 12 or 19,"")
            label:ClearAllPoints()
            label:SetPoint("CENTER",0,(wsg or i==6) and 5 or 0)
            label:SetText(wsg and routeNames[i] or i==6 and (attack and "Attack" or "Clear") or i==5 and "5+" or i)
            choice.shortcut:SetText(mouseOnly and "" or i==6 and "C" or wsg and tostring(i) or "")
            choice:SetScript("PostClick",function(_,button,down)
                if down or button~="LeftButton" then return end
                if P.d.live~=m then return end
                P.metrics.chatAttempts=P.metrics.chatAttempts+1
                P.previewCall(m,text)
                calls[node]={message=text,at=GetTime(),attempted=GetTime(),count=not wsg and i<6 and i or nil}
            end)
            choice:SetAttribute("type1","macro")
            choice:SetAttribute("macrotext1","/i "..text)
        end
    end
    s.toggle:Show()
end
local function deliver(m,pending)
    if m~=P.d.live or m.ended then return end
    local open=(ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
    if open and pcall(open,"/i "..pending.message) then return end
    P.metrics.chatFailures=P.metrics.chatFailures+1
    print("Forever PvP • /i "..pending.message)
end
local function call(m,node,button)
    local now=GetTime()
    local previous=calls[node]
    local manual=IsShiftKeyDown and IsShiftKeyDown()
    local clear=button=="RightButton"
    local count=1
    if previous and previous.count and now-previous.at<5 then
        count=previous.count+(manual and 0 or 1)
    end
    local pending={at=now}
    if not clear then pending.count=count end
    pending.message=callText(node,pending.count,enemyHeld(m,node))
    calls[node]=pending
    deliver(m,pending)
    P.render()
end
local function unclaimed(m,node)
    if node.ends then return false end
    local scene=O.scene(m.map)
    if scene~="Basin" and scene~="Isles" then return false end
    if node.state=="Neutral" then return true end
    if node.state~="Contested" and node.state~="Unknown" then return false end
    if m.joinedLate or (m.bars and m.bars:find("[1-9]")) then return false end
    return m.waiting or m.startsAt or (m.opening and (m.duration or 0)<60)
end
local function stateLabel(node)
    return node.state=="Carried" and "Flag taken" or node.state
end
local function callButton(c,m,node,x,y,w,rowLeft)
    local active=calls[node]
    if active and GetTime()-active.at>=5 then calls[node]=nil; active=nil end
    local missing=active and not active.confirmed and (active.failed or
        (active.attempted and GetTime()-active.attempted>=1.5))
    local color=active and (active.confirmed and "mint" or missing and "red" or "gold") or "sub"
    local h=w
    local inset=2
    c:card(x+inset,y+inset,w-2*inset,h-2*inset,active and "active" or "raised")
    if active then
        c:label(x,y,w,h,missing and "!" or active.count or "OK",style.body,color,"CENTER")
    else
        local asset,tint=modeIcon(enemyHeld(m,node))
        c:icon(asset,x+(w-14)/2,y+(h-14)/2,14,tint)
    end
    if c.readOnly then return end
    secureCall(m,node,x,y,w,h,rowLeft)
    x,w=rowLeft,x+w-rowLeft
    if O.scene(m.map)=="Pines" then
        local enemy=enemyHeld(m,node)
        c:hit(x,y,w,h,function(btn) deliver(m,{message=routeCall(enemy,btn~="RightButton",1)}) end,
            "Tunnel draft • Left for out, right for in")
        return
    end
    local prefix="Manual /i draft"
    local action=enemyHeld(m,node) and "Left-click per defender. Right-click for Attack." or "Left-click per attacker. Right-click for Clear."
    c:hit(x,y,w,h,function(btn) call(m,node,btn) end,
        prefix.." • "..node.name..(unclaimed(m,node) and "" or " ("..stateLabel(node)..")").."|n"..action.."|nPress Enter to send a draft.")
end

local function objectiveIcon(c,asset,x,y,tint,contested)
    c:icon(asset,x,y,15,tint)
    if contested then c:icon("Clock",x+11,y-3,9,"gold") end
end
O.hudWidth=368
local panelInset,rowInset=style.inset,6
local function columns(c)
    local inner=c.panelWidth-2*panelInset
    local width=math.floor((inner-20)/2)
    return width,c.panelWidth-panelInset-width,inner
end
local rowStep,barTop,buttonSize,buttonGap=style.step,style.row-4,style.row,6
local barHeight=P.UI.objectiveBarHeight
-- Group by home territory, so a change of control never moves a button.
local homeRows={[A]={1,2,3,4,9,10,11},[H]={5,6,7,8,13,14,15}}
local avNames={"DB North","DB South","Icewing","Stonehearth","Iceblood","Tower Point","East Frostwolf","West Frostwolf",
    "Aid Station","Stormpike","Stonehearth","Snowfall Graveyard","Iceblood","Frostwolf","Relief Hut"}
local narrowAV={[1]="DB N",[2]="DB S",[7]="E FW",[8]="W FW",[9]="Aid",[15]="Hut"}
local function remainingForts(m,side)
    local remaining,unknown=0,0
    for j=1,4 do
        local state=m.nodes[homeRows[side][j]].state
        if state=="Unknown" then unknown=unknown+1
        elseif state~="Destroyed" then remaining=remaining+1 end
    end
    if unknown==4 then return "—",0 end
    return tostring(remaining)..(unknown>0 and "+" or ""),remaining/4
end
local function factionSides(m)
    if (m.team or P.team)==1 then return A,H end
    return H,A
end
local function factionScore(c,x,y,side,value,progress)
    local width=columns(c)
    c:label(x,y,width-60,22,side,style.value,colors[side])
    c:label(x+width-60,y,60,22,value or "—",style.score,"text","RIGHT")
    c:bar(x,y+24,width,barHeight,progress,colors[side])
end
-- Configure the native action during rendering, just like wheel choices.
-- Refresh only if the timer or match changed between the draw and click.
local function updateReport(b)
    local text=b.buildReport and b.buildReport()
    local macro=text and "/i "..text or nil
    if b:GetAttribute("macrotext1")~=macro then b:SetAttribute("macrotext1",macro) end
end
local function makeReportButton()
    if not reportLayer then
        reportLayer=CreateFrame("Frame",nil,UIParent,"SecureHandlerStateTemplate")
        reportLayer:SetAllPoints(UIParent)
        P.UI.hudLayer(reportLayer,2)
        -- Never leave a frozen countdown clickable during combat.
        RegisterStateDriver(reportLayer,"visibility","[combat] hide; show")
    end
    local b=CreateFrame("Button",nil,reportLayer,"SecureActionButtonTemplate")
    b.reportGlow=P.UI.highlight(b)
    b:RegisterForClicks("LeftButtonDown","LeftButtonUp")
    P.UI.hudLayer(b,4)
    b:SetAttribute("type1","macro")
    b:SetScript("PreClick",function(self,button,down)
        if button=="LeftButton" and not InCombatLockdown() then
            updateReport(self)
            local macro=self:GetAttribute("macrotext1")
            if macro and not down then P.previewCall(P.d.live,macro:sub(4)) end
            if self.reportKey and macro then
                reportFeedback[self.reportKey]={message=macro:sub(4),at=GetTime()}
            end
        end
    end)
    return b
end
local function reportHit(c,m,x,y,w,h,build,tip,reportKey)
    if c.readOnly then return end
    if not build then return c:hit(x,y,w,h,nil,tip) end
    local function current()
        if m==P.d.live and not m.ended and not m.result then return build(m) end
    end
    -- A normal HUD click must never open or submit a tainted chat draft.
    if not RegisterStateDriver or m~=P.d.live then return end
    if InCombatLockdown() then
        c:hit(x,y,w,h,nil,"Live reports unavailable during combat.|nUse the callout wheel for announcements.")
        return true -- Keep the timer icon and spacing while the secure action is hidden.
    end
    local hud=P.hud
    local left,top=hud:GetLeft(),hud:GetTop()
    if not left or not top then return end
    reportCount=reportCount+1
    local b=reportButtons[reportCount] or makeReportButton()
    reportButtons[reportCount]=b
    b.buildReport,b.tip,b.reportKey=current,tip,reportKey
    b.tipAnchor=reportKey and "ANCHOR_TOP" or nil
    updateReport(b)
    local scale=hud:GetEffectiveScale()/UIParent:GetEffectiveScale()
    if b.reportX~=left+x or b.reportY~=top-y or b.reportScale~=scale then
        b.reportX,b.reportY,b.reportScale=left+x,top-y,scale
        b:SetScale(scale)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left+x,top-y)
    end
    b:SetSize(w,h)
    b.reportGlow:ClearAllPoints()
    b.reportGlow:SetAllPoints(b)
    b:Show()
    return true,b
end
local function objectiveHit(c,m,n,x,y,width,tip,height)
    local active=n.ends and n.ends>time() and not m.ended and not m.result
    if c.readOnly then return active end
    local state=n.state
    if not active then
        c:hit(x,y,width,height or buttonSize,nil,tip)
        return
    end
    return reportHit(c,m,x,y,width,height or buttonSize,function()
        if n.state~=state or not n.ends then return end
        local remaining=n.ends-time()
        if remaining<=0 then return end
        if state=="Resetting" then return n.name.." - "..respawnText(n,remaining).." (estimated)" end
        local side=state=="Contested" and n.side and (" by "..n.side) or ""
        return n.name.." "..state:lower()..side.." - "..clock(remaining).." remaining"
    end,state=="Resetting" and "Click to announce estimated flag respawn in instance chat" or "Click to announce timer in instance chat",n)
end

local timerWidth,respawnWidth=59,130
local timeTextWidth=timerWidth-18
local function rowBackground(c,x,y,width,index)
    c:art("Strip",x,y,width,buttonSize,index%2==1 and "card" or "nav",-5):SetTexCoord(.25,.75,.25,.75)
end
-- Reserve just the chat bubble for a direct timer report. The countdown,
-- progress bar and name all open the objective wheel.
local function rowTimer(c,m,n,x,y,width,right)
    if not n.ends or n.ends<=time() or m.ended or m.result then return end
    local bubble=right-(n.state=="Resetting" and respawnWidth or timerWidth)
    local show,b=objectiveHit(c,m,n,bubble,y,19,nil,21)
    if b then
        b.reportGlow:ClearAllPoints()
        b.reportGlow:SetPoint("TOPLEFT",b,"TOPLEFT",x-bubble,0)
        b.reportGlow:SetSize(width,buttonSize)
    end
    return show
end
local function reportIcon(c,key,x,y)
    local report=reportFeedback[key]
    local checked=report and report.checkedUntil and report.checkedUntil>GetTime()
    c:icon(checked and "Check" or "Chat",x,y,13,checked and "mint" or "timerGold")
end
local function chatTimer(c,n,right,y,height,text)
    local width=n.state=="Resetting" and respawnWidth or timerWidth
    local x,top=right-width,y+math.floor((height-19)/2)
    reportIcon(c,n,x+4,top+3)
    c:label(x+18,top,width-18,19,text,style.body,"timerGold","RIGHT")
end
local function fortReport(m)
    return "Fortifications remaining: Alliance "..remainingForts(m,A).." bunkers, Horde "..remainingForts(m,H).." towers"
end
local function flagScore(m)
    local a,b=currentScores(m)
    if not a or not b or a>=3 or b>=3 then return end
    local need=3-((m.team or P.team)==1 and a or b)
    return "Alliance "..a.." - Horde "..b..". We need "..need..(need==1 and " capture" or " captures").." to win."
end
local function scoreHeader(c,m,scene,y,a,b)
    local columnWidth,rightColumn=columns(c)
    local left,right=A,H
    if scene=="Frost" then left,right=factionSides(m) end
    for col,side in ipairs({left,right}) do
        local x=col==1 and panelInset or rightColumn
        local points=side==A and a or b
        local tint=colors[side]
        if scene=="Frost" then
            local count,progress=remainingForts(m,side)
            factionScore(c,x,y,side,count=="—" and count or count.."/4",progress)
            reportHit(c,m,x,y,columnWidth,28,fortReport,"Announce|n"..side..(col==1 and " • You" or " • Enemy").."|nFortifications remaining. + means some are unknown.")
            for j=1,4 do
                local index=homeRows[side][j]
                local node=m.nodes[index]
                local pos=x+(j-1)*26
                local destroyed=node.state=="Destroyed"
                local color=(destroyed or node.state=="Unknown") and "dim" or tint
                objectiveIcon(c,destroyed and "Close" or symbol(scene,index),pos,y+35,color,node.state=="Contested")
                objectiveHit(c,m,node,pos,y+31,22,node.name.." • "..node.state..(node.side and " • "..node.side or ""),23)
            end
        elseif scene=="Pines" then
            factionScore(c,x,y,side,points and points.."/3",points and points/3 or 0)
            if a and b and a<3 and b<3 then
                reportHit(c,m,x,y,columnWidth,28,flagScore,"Announce|nFlag score and captures needed")
            end
            for i=1,3 do
                local pos=x+(i-1)*26
                local captured=points and i<=points
                objectiveIcon(c,captured and "CapturedFlag" or "Season",pos,y+35,captured and tint or "dim")
                c:hit(pos,y+31,22,23,nil,side.." • "..(points and points.." of 3 flags captured" or "Waiting for score"))
            end
        else
            factionScore(c,x,y,side,points,points and points/2000 or 0)
            local k=0
            for i=1,#maps[scene] do
                local node=m.nodes[i]
                local contested=node.state=="Contested" and node.side==side and not unclaimed(m,node)
                if node.state==side or contested then
                    local pos=x+k*26
                    objectiveIcon(c,symbol(scene,i),pos,y+35,tint,contested)
                    objectiveHit(c,m,node,pos,y+31,22,node.name.." • "..side..(contested and " assaulting" or " controls"),23)
                    k=k+1
                end
            end
            if k==0 then c:label(x,y+30,columnWidth,23,"—",style.body,"dim") end
        end
    end
    return y+54
end
local function ownerColor(n)
    if n.state==A or n.state==H then return colors[n.state] end
end
local function nodeRow(c,m,n,y,icon,flagHome,centerFlag,index)
    local rowLeft,width=panelInset,c.panelWidth-2*panelInset
    rowBackground(c,rowLeft,y,width,index)
    local side=n.side or n.state
    local tint=colors[side] or "sub"
    local owner=ownerColor(n)
    local status=owner and "" or n.state
    if (flagHome or centerFlag) and n.state=="Carried" then
        local own,enemy=factionSides(m)
        if flagHome==enemy or (centerFlag and n.side==own) then icon="CapturedFlag" end
    end
    if flagHome then
        -- The name and icon identify the flag even while the other side carries it.
        owner=colors[flagHome]
        if n.state=="Home" then tint=owner
        elseif n.state=="Carried" then tint=colors[flagHome==A and H or A] end
    elseif centerFlag and n.state=="Carried" and (n.side==A or n.side==H) then
        owner=colors[n.side]
    end
    local fill=1
    if unclaimed(m,n) then
        status,tint,fill="","dim",0
    elseif n.ends then
        local remaining=n.ends-time()
        fill=math.min(1,math.max(0,1-remaining/n.span))
        status=remaining>0 and clock(remaining) or "Confirming"
        if n.state=="Resetting" and remaining>0 then status=respawnText(n,remaining) end
        if remaining<=0 then tint="gold" end
    elseif n.state=="Contested" then
        status="Contested"
        fill=0
    elseif n.state=="Carried" then status=stateLabel(n)
    elseif n.state=="Unknown" or n.state=="Neutral" then fill=0 end
    objectiveIcon(c,icon,rowLeft+rowInset,y+3,flagHome and owner or tint,n.state=="Contested" and status~="")
    local left,right=rowLeft+rowInset+24,rowLeft+width-buttonSize-buttonGap
    local split=math.min(math.floor(c.panelWidth/2)+9,right-(n.state=="Resetting" and respawnWidth or 92))
    c:label(left,y,split-left,21,n.name,style.body,owner or "white")
    local showChat=rowTimer(c,m,n,rowLeft,y,width,right)
    if showChat then chatTimer(c,n,right,y,21,status)
    else c:label(split,y,right-split,21,status,style.body,n.ends and "timerGold" or tint,"RIGHT") end
    local isFlag=flagHome or centerFlag
    local atHome=isFlag and n.state=="Home"
    c:bar(left,y+barTop,right-left,barHeight,fill,atHome and "white" or tint,nil,atHome and .5 or 1)
    if isFlag and n.state=="Carried" then c:flagSweep(left,y+barTop,right-left) end
    callButton(c,m,n,right+buttonGap,y,buttonSize,rowLeft)
    return y+rowStep
end
function O.avHeader(c,m)
    prepare(m)
    local own,enemy=factionSides(m)
    c:label(panelInset,style.header,170,style.strip,remainingForts(m,own).." / "..remainingForts(m,enemy),style.body,"gold")
    reportHit(c,m,panelInset,style.header,125,style.strip,fortReport,"Announce|nFortifications remaining • "..own.." / "..enemy.."|nContested buildings still count. + means some are unknown.")
end
-- Keep call targets stationary when a timer appears.
local function avRow(c,m,index,rowLeft,y,w,stripe)
    rowBackground(c,rowLeft,y,w,stripe)
    local x=rowLeft+rowInset
    local n=m.nodes[index]
    local destroyed=n.state=="Destroyed"
    local contested=n.state=="Contested"
    local tint=colors[n.side or n.state] or "dim"
    local timer=contested and (n.ends and clock(n.ends-time()) or "…")
    local width=w-rowInset-buttonSize-buttonGap
    local showChat=timer and rowTimer(c,m,n,rowLeft,y,w,x+width)
    local nameWidth=width-(showChat and timerWidth+3 or timer and timeTextWidth or 0)
    -- Contested bars show the attacker. Only confirmed control colors the name.
    local owner=ownerColor(n)
    local label=c:label(x,y,nameWidth,buttonSize,avNames[index],style.body,destroyed and "dim" or owner or "white")
    local short=shortNames[n.name]
    if nameWidth<54 then
        -- Leave the clock and its report button intact on narrow AV columns.
        short=narrowAV[index] or short
    end
    P.UI.fitHudText(label,style.body,short)
    if timer and showChat then chatTimer(c,n,x+width,y,buttonSize,timer)
    elseif timer then c:label(x+width-timeTextWidth,y,timeTextWidth,buttonSize,timer,style.body,"timerGold","RIGHT") end
    if contested and n.ends then
        c:bar(x,y+barTop,width,barHeight,math.max(0,math.min(1,1-(n.ends-time())/n.span)),tint)
    end
    local bx=rowLeft+w-buttonSize
    if destroyed then c:icon("Close",bx+6,y+6,14,"dim")
    else callButton(c,m,n,bx,y,buttonSize,rowLeft) end
end
local function valley(c,m,y)
    local own,enemy=factionSides(m)
    local width,rightColumn,innerWidth=columns(c)
    local first=y+22
    local snowfall=first+8*rowStep
    for col=0,1 do
        local side=col==0 and own or enemy
        local x=col==0 and panelInset or rightColumn
        for j,index in ipairs(homeRows[side]) do
            local top=first-22+(j>4 and j or j-1)*rowStep
            if j==1 or j==5 then
                c:icon(symbol("Frost",index),x,top+3,13,"sub")
                c:label(x+18,top,width-18,18,j==5 and "Graveyards" or side==A and "Bunkers" or "Towers",style.body,"sub")
            end
            avRow(c,m,index,x,top+22,width,j)
        end
    end
    -- Snowfall belongs to neither home column. Use the same plain row.
    avRow(c,m,12,panelInset,snowfall,innerWidth,8)
    return snowfall+rowStep
end
O.announcementWidth=272
O.announcementHeaderHeight=P.UI.panelHeaderHeight
function O.announcementHeader(c,y,compact,count)
    local height=style.header
    local x=compact and panelInset or panelInset+rowInset
    local muted=P.announcementsMuted()
    if compact then
        c:panelHeader(y,c.panelWidth,P.UI.panelIcons[2],"Battle Alerts",count or 0,muted)
    else
        if c.readOnly then c.inlineTop=y end
        c:card(panelInset,y,c.panelWidth-2*panelInset,height,"raised",-4)
        c:icon(P.UI.panelIcons[2],x,y+(height-style.icon)/2,style.icon,muted and "dim" or "mint")
        c:label(40,y,c.panelWidth-56,height,"Battle Alerts",style.title,"white")
    end
    if muted then c:icon("Close",x+8,y+height/2,9,"red") end
    if not c.readOnly then
        c:hit(x-5,y,24,height,function()
            P.toggleAnnouncementAudio()
            if P.window:IsShown() then P.refresh() end
            P.render()
        end,muted and "Unmute alert pings" or "Mute alert pings")
    end
end
-- Match the estimate value, shrinking longer calls to fit the available column.
local function announcementText(c,x,y,width,r)
    local label=c:label(x,y,width,style.row,r.tag,style.value,r.tint)
    local short=r.incoming and r.tag:gsub("Incoming","Inc")
    P.UI.fitHudText(label,style.value,short)
end
function O.designAlertHeader(c,y,compact,count)
    local inset=compact and 0 or panelInset
    if not compact and c.readOnly then c.inlineTop=y end
    local function toggle()
        P.toggleAnnouncementAudio()
        if P.window:IsShown() then P.refresh() end
        P.render()
    end
    return P.design.panel(c,{title="Battle Alerts",count=count,x=inset,y=y,w=c.panelWidth-2*inset,
        muted=P.announcementsMuted(),toggle=not c.readOnly and toggle or nil})
end
function O.drawAnnouncements(c,m,y,compact)
    if not announcementsEnabled(m) then return y end
    local now=GetTime and GetTime() or time()
    local list=activeReports(m,now)
    -- Only the dedicated debug view repeats. Live calls expire normally.
    if m.debugAnnouncements and (not list or #list==0) then
        O.previewAnnouncements(m)
        list=reports[m]
    end
    if list then
        for i=#list,1,-1 do if list[i].hidden then table.remove(list,i) end end
    end
    if P.design then
        local count=list and #list or 0
        if count==0 and (compact or m.layout or P.cfg.alertHideEmpty) then return y end
        local inset=compact and 0 or panelInset
        y=y+O.designAlertHeader(c,y,compact,count)
        for i=count,1,-1 do
            local r=list[i]
            local remaining=r.expires-now
            local name=r.name and not r.tag:match("^E?FC ") and (shortNames[r.name] or r.name) or ""
            y=y+P.design.alert(c,{x=inset,y=y,w=c.panelWidth-2*inset,name=name,message=r.tag,tint=r.tint,
                seconds=math.ceil(remaining),pct=remaining/lifetime,tip=r.name and r.name.." • "..r.tag or r.tag})
        end
        return y+(compact and 0 or 6)
    end
    if not list or #list==0 then
        -- The editor supplies its own sample when this state has no reports.
        if compact or m.layout or P.cfg.alertHideEmpty then return y end
        O.announcementHeader(c,y,false)
        return y+style.header
    end
    local width=c.panelWidth
    local messageX=math.floor(width*.44)+(compact and -3 or 1)
    local messageEnd=compact and width-49 or width-80
    local inset=compact and 0 or panelInset
    local textX=inset+14
    local headerHeight=style.header+style.gap
    c:card(inset,y,width-2*inset,headerHeight+#list*style.step)
    O.announcementHeader(c,y,compact,#list)
    y=y+headerHeight
    for i=#list,1,-1 do
        local r=list[i]
        local remaining=r.expires-now
        c:rowIndicator(inset,y,style.row,r.tint)
        if not r.name or r.tag:match("^E?FC ") then
            announcementText(c,textX,y,messageEnd-textX-4,r)
        else
            local name=#r.name>(compact and 12 or 17) and shortNames[r.name] or r.name
            local label=c:label(textX,y,messageX-textX-6,style.row,name,style.body,"white")
            P.UI.fitHudText(label,style.body,shortNames[r.name])
            announcementText(c,messageX,y,messageEnd-messageX-4,r)
        end
        if not compact then c:bar(width-80,y+(style.row-style.bar)/2,30,style.bar,remaining/lifetime,r.tint) end
        c:label(width-49,y,29,style.row,math.ceil(remaining).."s",style.detail,"sub","RIGHT")
        local tip=r.name and r.name.." • "..r.tag or r.tag
        c:hit(inset,y,width-2*inset,style.row,nil,tip)
        y=y+style.step
    end
    return y+(compact and 0 or 6)
end

-- Measure from the visible content so bars and text get the same clearance.
local announcementGap=7
function O.inlineAnnouncements(c,m,y,bottom)
    if (m.layout or P.cfg).separateAnnouncements or (not m.layout and not P.layout.visible(2)) then return y end
    local top=bottom+announcementGap
    local finish=O.drawAnnouncements(c,m,top)
    return finish==top and y or finish
end

local function estimate(c,m,scene,y,a,b,compact,scoreOnly)
    local innerWidth=c.panelWidth-2*panelInset
    local result,seconds,reason,needed=O.forecast(m,a,b)
    local tint=result=="Win" and "mint" or result=="Loss" and "red" or "gold"
    if compact then
        if result then c:label(math.floor(c.panelWidth/2)+1,y,math.ceil(c.panelWidth/2)-13,style.strip,"Est. "..clock(seconds).." left",style.body,tint,"RIGHT") end
        return
    end
    -- Only reserve a second line when there is guidance. Protected objective
    -- buttons cannot move in combat, so retain their layout until combat ends.
    local twoLines=not not needed
    if not scoreOnly and not c.readOnly and O.callsActive() and slots[1].match==m and InCombatLockdown() then
        twoLines=slots[1].guidance
    end
    local title="Estimate"
    if twoLines and not needed then y=y+12 end
    local inline=needed and not twoLines
    if inline then
        title=title.." • "..(scene=="Isles" and "~" or "")..needed..(needed==1 and " base" or " bases")
    end
    local text=not a and "Waiting for score" or scene=="Isles" and "Measuring pace" or "Awaiting control"
    if scene=="Isles" and a and m.sample then
        local s=m.sample
        if s.stale then text="Waiting for score update"
        elseif s.stalled then text="Waiting for points"
        elseif a==0 and b==0 then text="Waiting for first points" end
    end
    if result then text=result.."  "..clock(seconds) end
    c:card(panelInset,y+3,innerWidth,style.row,"raised",-4)
    c:icon("Clock",18,y+3+(style.row-style.icon)/2,style.icon,tint)
    local canReport=result and not m.ended and not m.result
    local start=inline and math.min(215,c.panelWidth-148) or 125
    local caption=c:label(40,y+3,start-42,style.row,title,style.body,"sub")
    P.UI.fitHudText(caption,style.body)
    local value=c:label(start,y+3,c.panelWidth-(canReport and 41 or 20)-start,style.row,text,style.value,tint,"RIGHT")
    P.UI.fitHudText(value,style.value)
    if canReport then reportIcon(c,m,c.panelWidth-33,y+3+math.floor((style.row-13)/2)) end
    local share
    if canReport and not c.readOnly then
        share=function()
            local outcome,eta=O.forecast(m,currentScores(m))
            if not outcome then return end
            return "Estimated "..clock(eta).." left ("..outcome..")."
        end
    end
    local tip=share and "Click to announce estimate in instance chat|n"..reason
        or reason or "A forecast needs both scores and enough information about the battle."
    reportHit(c,m,panelInset,y+3,innerWidth,style.row,share,tip,m)
    y=y+style.row+5
    if needed and twoLines then
        local own=(m.team or P.team)==1 and select(1,counts(m)) or select(2,counts(m))
        local action=scene=="Isles" and "Aim for about " or own>=needed and "Hold " or "Aim for "
        c:label(12,y,innerWidth,22,action..needed..(needed==1 and " base" or " bases").." to win at this score",style.body,"sub")
        local tip=scene=="Isles" and "Approximate target assuming equal income per base and no flag deliveries."
            or "Minimum if you held those bases from now on and the enemy held all others. Capture delays can change the target."
        reportHit(c,m,12,y,innerWidth,22,share,"Announce|n"..tip,m)
        y=y+24
    elseif twoLines then
        y=y+12
    end
    return y,twoLines
end

function O.smallEstimate(c,m,y)
    local scene=O.scene(m.map)
    if scene~="Basin" and scene~="Isles" then return end
    prepare(m)
    local a,b=currentScores(m)
    estimate(c,m,scene,y,a,b,true)
end

function O.draw(c,m,y,scoreOnly)
    local innerWidth=c.panelWidth-2*panelInset
    local scene=prepare(m)
    if not scene then return y end
    local resource=scene=="Basin" or scene=="Isles"
    local a,b=currentScores(m)
    y=scoreHeader(c,m,scene,y,a,b)
    local guidance
    if resource then y,guidance=estimate(c,m,scene,y,a,b,false,scoreOnly) end
    if scoreOnly then return y end
    -- Match the gap on both sides of the divider to the visible content.
    local gap=7
    local trailing=resource and (guidance and 7 or 2) or 4
    local divider=y-trailing+gap
    c:art("Strip",panelInset,divider,innerWidth,1,"track",-2,.85)
    y=divider+1+gap
    if scene=="Frost" then
        y=valley(c,m,y)
        return O.inlineAnnouncements(c,m,y,y-rowStep+buttonSize)
    end
    for i,n in ipairs(m.nodes) do
        local flagHome=scene=="Pines" and (i==1 and A or i==2 and H)
        local centerFlag=scene=="Isles" and i==5
        y=nodeRow(c,m,n,y,symbol(scene,i),flagHome,centerFlag,i)
    end
    if resource and not c.readOnly and O.callsActive() and slots[1].match==m then
        slots[1].guidance=guidance
    end
    local bottom=y-rowStep+buttonSize
    if scene=="Pines" and a and b and math.max(a,b)==2 then
        c:label(12,y,innerWidth,20,"Next capture wins for "..(a==b and "either team" or a==2 and A or H),style.body,"gold")
        reportHit(c,m,12,y,innerWidth,20,flagScore,"Announce|nFlag score and captures needed")
        bottom=y+(20+style.body)/2
        y=y+24
    end
    return O.inlineAnnouncements(c,m,y,bottom)
end

-- Seed once, oldest first, using the normal countdown and expiry.
function O.previewAnnouncements(m)
    reports[m]=nil
    local samples={
        Basin={"Attack Farm","OMW ST","ST 3 incoming"},
        Frost={"Attack TP","OMW IWB","IWB 3 incoming"},
        Isles={"Attack Ship","OMW Tower","Tower 3 incoming"},
        Pines={"FC mid","EFC out our Tun","FC up our Ramp"},
    }
    local calls=samples[O.scene(m.map)]
    if not calls then return end
    gameReport(m,"The battle has begun!","Battle started",nil,4)
    O.report(m,calls[1],nil,3)
    O.report(m,calls[2],nil,2)
    O.report(m,calls[3],nil,0)
end

function O.preview(m,flagCarried)
    m.opening=true
    local scene=prepare(m)
    m.team=1
    local n=m.nodes
    if scene=="Basin" then
        set(n[1],A); set(n[2],A); set(n[3],"Contested",H,60)
        n[3].ends=time()+28
        set(n[4],A); set(n[5],H)
    elseif scene=="Isles" then
        set(n[1],H); set(n[2],A); set(n[3],A); set(n[4],"Contested",H,60)
        if flagCarried then set(n[5],"Carried",A) else set(n[5],"Home") end
        m.bars="1100 / 980"
        local now=time()
        m.sample={at=now-30,last=now,a=1100,b=980,firstA=1040,firstB=950,left=2,right=1}
    elseif scene=="Pines" then
        if flagCarried then
            set(n[1],"Carried",H); set(n[2],"Carried",A)
        else
            set(n[1],"Home"); set(n[2],"Dropped",nil,10)
        end
    elseif scene=="Frost" then
        set(n[2],"Destroyed"); set(n[7],"Destroyed")
        set(n[6],"Contested",A,avSeconds); n[6].ends=time()+42
        set(n[3],"Contested",H,avSeconds); n[3].ends=time()+83
        set(n[12],"Contested",A,avSeconds)
    end
end

-- Supply facts and secure interactions separately from the geometry. A renderer
-- chooses its own score layout and assigns a rectangle to each objective.
function O.describe(c,m,h)
    local scene=prepare(m)
    local a,b=currentScores(m)
    h.nodes,h.scores={},{}
    local report
    if scene=="Frost" then report=fortReport
    elseif scene=="Pines" and a and b and a<3 and b<3 then report=flagScore end
    for i,side in ipairs({A,H}) do
        local n=({a,b})[i]
        local value,pct=n and tostring(n) or "—",0
        if scene=="Frost" then
            value,pct=remainingForts(m,side)
            if value~="—" then value=value.."/4" end
        elseif n then
            pct=math.min(1,n/(scene=="Pines" and 3 or 2000))
            if scene=="Pines" then value=value.."/3" end
        end
        h.scores[i]={label=side,value=value,pct=pct,color=colors[side]}
    end
    h.scoreHit=function(x,y,w,height)
        reportHit(c,m,x,y,w,height,report,report and "Announce battle score" or "Battleground score")
    end
    local outcome,seconds,reason,needed
    if scene=="Basin" or scene=="Isles" then
        outcome,seconds,reason,needed=O.forecast(m,a,b)
        h.estimate=outcome and outcome.." "..clock(seconds) or not a and "Waiting for score" or "Measuring pace"
        if needed then
            h.estimate=h.estimate.." • "..(scene=="Isles" and "~" or "")..needed..(needed==1 and " base" or " bases").." to win"
        end
    elseif scene=="Pines" and a and b and math.max(a,b)==2 then
        h.estimate="Next capture wins for "..(a==b and "either team" or a==2 and A or H)
    end
    h.estimateHit=function(x,y,w,height)
        local function share()
            local result,eta=O.forecast(m,currentScores(m))
            if result then return "Estimated "..clock(eta).." left ("..result..")." end
        end
        reportHit(c,m,x,y,w,height,outcome and share or scene=="Pines" and report or nil,
            reason or h.estimate or "Waiting for scores",m)
    end
    if not scene or h.mode~="Objectives" then return end
    for i,node in ipairs(m.nodes) do
        local state=node.state
        local left=node.ends and node.ends-time()
        local pct=(state=="Unknown" or state=="Neutral" or state=="Contested") and 0 or 1
        local timer=left and left>0
        local status=stateLabel(node)
        local color=colors[node.side or state] or "sub"
        local icon=symbol(scene,i)
        if unclaimed(m,node) then status,color,pct="Neutral","dim",0
        elseif left then
            status=timer and (state=="Resetting" and respawnText(node,left) or clock(left)) or "Confirming"
            pct=math.min(1,math.max(0,1-left/(node.span or 1)))
        elseif state=="Carried" then
            local own,enemy=factionSides(m)
            local flag=scene=="Pines" and (i==1 and A or H)
            if flag==enemy or not flag and node.side==own then icon="CapturedFlag" end
            if flag then color=colors[flag==A and H or A] end
        end
        h.nodes[i]={name=node.name,short=shortNames[node.name] or avNames[scene=="Frost" and i or 0] or node.name,
            icon=icon,color=color,status=status,pct=pct,timer=not not timer,
            bind=function(x,y,w,height)
                local size=math.min(24,height)
                local top=y+math.floor((height-size)/2)
                if state=="Destroyed" then
                    c:icon("Close",x+w-18,top+4,14,"dim")
                    return
                end
                callButton(c,m,node,x+w-size,top,size,x)
                if timer and objectiveHit(c,m,node,x+w-44,top,19,nil,size) then
                    reportIcon(c,node,x+w-41,top+math.floor((size-13)/2))
                end
            end}
    end
end
