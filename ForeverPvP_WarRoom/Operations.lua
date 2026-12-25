local _,D=...
-- Schematic positions in chart units, ordered by the core's objective IDs.
-- Never use these points for player positions or world map waypoints.
local charts={
    Basin={
        {211,135,"Stable","Stables"}, {500,230,"Smith","Blacksmith"},
        {242,351,"Mill","Lumber Mill"}, {748,100,"Mine","Gold Mine"}, {787,340,"Farm","Farm"},
        focus=2, mission="Hold bases to reach 2,000 resources.",
    },
    Isles={
        {210,119,"Ship","Shipwreck Cove"}, {766,119,"Tower","Abandoned Tower"},
        {796,343,"Camp","Camp"}, {234,347,"Ruins","Ruins"}, {500,232,"Season","Center flag"},
        focus=5, mission="Hold bases and deliver the center flag.",
    },
    Pines={
        {276,137,"Season","Alliance flag"}, {717,328,"Season","Horde flag"},
        focus=1, mission="Return your flag and capture theirs.",
    },
    Frost={
        {84,115,"Bunker","Dun Baldar North","DB North"}, {108,259,"Bunker","Dun Baldar South","DB South"},
        {260,137,"Bunker","Icewing Bunker","Icewing"}, {380,275,"Bunker","Stonehearth Bunker","SH Bunker"},
        {610,166,"Tower","Iceblood Tower","IB Tower"}, {673,319,"Tower","Tower Point"},
        {854,258,"Tower","East Frostwolf Tower","East FW"}, {909,391,"Tower","West Frostwolf Tower","West FW"},
        {113,382,"Graveyard","Stormpike Aid Station","Aid Station"}, {240,305,"Graveyard","Stormpike Graveyard","SP Graveyard"},
        {399,109,"Graveyard","Stonehearth Graveyard","SH Graveyard"}, {502,366,"Graveyard","Snowfall Graveyard","Snowfall"},
        {523,250,"Graveyard","Iceblood Graveyard","IB Graveyard"}, {777,111,"Graveyard","Frostwolf Graveyard","FW Graveyard"},
        {916,129,"Graveyard","Frostwolf Relief Hut","Relief Hut"},
        focus=12, mission="Destroy forts and hold graveyards.",
    },
}
D.charts=charts

local orders={
    Basin={
        "Watch the roads to the mill and smithy.",
        "Check both bridges before rotating.",
        "Scout approaches from high ground.",
        "Report incoming riders before they descend.",
        "Keep a defender near the banner.",
    },
    Isles={
        "Call incoming pressure at the cove.",
        "Watch the route to the center flag.",
        "Cover the carrier on the approach.",
        "Keep watch for a counterattack.",
        "Escort the carrier to a friendly base.",
    },
    Pines={
        "Track the Alliance flag carrier's route.",
        "Track the Horde flag carrier's route.",
    },
}
local function order(scene,i)
    if orders[scene] then return orders[scene][i] end
    return i<=8 and "Guard the banner until the timer ends." or "Control the nearest resurrection point."
end
-- Search only recent dispatches. For a live battle never substitute a
-- historical event in an empty feed.
local function mentions(e,ctx,name)
    local list=e.summary.matches
    local live=ctx and ctx.kind=="live"
    local needle=name:lower()
    for j=1,live and 1 or math.min(20,#list) do
        local m=live and ctx.battle or (not live and list[j])
        local events=m and m.events
        local hits={}
        for i=#(events or {}),1,-1 do
            local msg=events[i].text or ""
            if msg:lower():find(needle,1,true) then hits[#hits+1]=msg end
        end
        if #hits>0 then return hits,m end
    end
    return {}
end
local U,pages=D.ui,D.pages
local floor=math.floor
local mid,right,key=U.mid,U.endText,U.key
local function bracket(c,x,y,dx,dy)
    c:rect(x+math.min(0,dx),y,math.abs(dx),1,"mint",3)
    c:rect(x,y+math.min(0,dy),1,math.abs(dy),"mint",3)
end
local function grid(c,e)
    U.asset(c,e.scene,20,146,944,514,-7)
    for i=0,10 do
        local x=20+floor(i*94.3)
        c:rect(x,146,1,514,"sub",-6,.13)
        if i<10 then mid(c,x+35,147,24,23,string.char(65+i),13,"sub") end
        c:rect(x,146,1,8,"dim",-4)
        c:rect(x,652,1,8,"dim",-4)
    end
    for i=0,6 do
        local y=146+floor(i*85.5)
        c:rect(20,y,944,1,"sub",-6,.13)
        if i<6 then mid(c,20,y+33,20,19,i+1,13,"sub") end
    end
    bracket(c,20,146,15,15)
    bracket(c,963,146,-15,15)
    bracket(c,20,659,15,-15)
    bracket(c,963,659,-15,-15)
end

-- Selection lives on the back stack. A location can open the dispatches
-- naming it, or jump straight to that sector's match history on right click.
local function marker(c,v,e,i,p,n,chosen)
    local dense=e.scene=="Frost"
    local x,y=20+floor(.944*p[1]),146+floor(1.028*p[2])
    local r=dense and 18 or 25
    local color=n and (n.timer and "gold" or n.color) or
        (e.scene=="Pines" and (i==1 and "blue" or "red") or "text")
    local w=dense and 114 or 166
    local name=p[5] or p[4]
    local h=dense and 21 or 27
    if chosen then
        local width=r+13
        U.asset(c,"Target",x-width,y-width,2*width,2*width,0,"mint")
    end
    if n and (n.color=="blue" or n.color=="red") then
        c:art("Disc",x-2*r,y-2*r,4*r,4*r,n.color,-3,.29)
    end
    c:art("Disc",x-r,y-r,2*r,2*r,color,-2)
    c:art("Disc",x-r+2,y-r+2,2*r-4,2*r-4,"dark",-1)
    c:icon(n and n.icon or p[3],x-r*.5,y-r*.5,r,color)
    local top=y+r+5
    c:rect(x-w/2,top,w,h,chosen and "mint" or "dark",1,.97)
    mid(c,x-w/2+2,top,w-4,h,name,dense and 14 or 17,chosen and "bg" or "text")
    if n then
        c:rect(x-w/2,top+h,w,19,"dark",1,.96)
        mid(c,x-w/2,top+h,w,19,n.status,14,color)
        if n.timer then c:rect(x-w/2,top+h+17,math.max(1,w*(n.pct or 0)),2,color,2) end
    end
    c:hit(x-w/2,y-r-4,w,2*r+h+9+(n and 19 or 0),function(b)
        if b=="RightButton" then v.history(e)
        else v.view.node=i; v.view.dispatch=nil; v.refresh() end
    end,p[4]..(n and "  •  "..n.status or "").."|nInspect objective • Right-click for map history")
end
local function intel(c,v,e,ctx,chart,selected)
    local p=chart[selected]
    local live=ctx and ctx.kind=="live"
    local node=live and ctx.nodes and ctx.nodes[selected]
    local state=ctx and ({live="LIVE",queue="QUEUED",result="FINAL"})[ctx.kind] or "BRIEFING"
    local y=78
    c:rect(979,78,321,639,"nav",-7)
    U.section(c,979,y,321,"FIELD INTELLIGENCE",state)
    c:label(994,120,295,36,e.name,25)
    c:label(994,157,295,23,chart.mission,16,"sub")
    if live then
        for i,s in ipairs(ctx.scores or {}) do
            U.metric(c,994+(i-1)*150,192,145,s.label,s.value,s.color)
        end
        c:label(994,250,292,30,ctx.estimate or "Inspect the current roster",16,"gold")
        if ctx.teams then c:hit(992,184,294,95,ctx.teams,"Compare teams") end
    else
        U.metric(c,994,189,90,e.lifetime and "Lifetime" or "Battles",e.games)
        U.metric(c,1092,189,95,"Win rate",e.rate,"mint")
        U.metric(c,1194,189,96,"Avg. queue",e.queue)
        c:label(994,246,294,31,e.wins.." wins    /    "..e.losses.." losses",16,"sub")
        c:hit(989,185,300,93,function() v.records(e) end,e.objectives)
    end
    local coord=string.char(65+floor(p[1]/100))..(floor(p[2]*6/500)+1)
    U.section(c,979,288,321,"OBJECTIVE",coord)
    c:icon(p[3],996,343,23,node and node.color or "mint")
    c:label(1032,329,258,47,p[4],21)
    local matches=e.summary.matches
    local reports,battle=mentions(e,ctx,p[4])
    local idx=v.view.dispatch or 1
    if idx>#reports then idx=1 end
    c:label(995,376,290,24,node and node.status or order(e.scene,selected),16,node and node.color or "sub")
    local info=reports[idx] or (live and "No field reports yet" or "No recent reports for this objective")
    c:label(995,403,290,27,info,15,#reports>0 and "text" or "dim")
    if #reports>0 then c:hit(992,401,296,29,function()
        v.view.dispatch=1+idx%#reports; v.refresh()
    end,info.."|n"..idx.." of "..#reports.." • Next report") end
    U.section(c,979,447,321,"FACTION",v.digits(e.marks).." marks")
    c:label(994,486,289,26,e.faction or "Reputation unavailable",17)
    c:label(994,512,110,24,e.tier or "—",15,"sub")
    right(c,1104,512,181,24,e.amount or "",15,"sub")
    c:bar(994,541,290,4,e.rep,"mint")
    c:hit(986,483,308,70,function() v.rewards("maps",e) end,e.detail)
    local last=ctx and ctx.kind=="result" and ctx.battle or matches[1]
    key(c,994,566,291,last and "Latest report     /     "..v.stamp(last.ended) or "Open battle history",function()
        if last then v.match(last,e) else v.history(e) end
    end,true,nil,43)
    key(c,994,620,291,"Faction rewards",function() v.rewards("maps",e) end)
    if live and ctx.teams then key(c,994,666,291,"Compare teams",ctx.teams)
    elseif not live and battle then
        key(c,994,666,291,"Objective report",function() v.match(battle,e) end,false,v.stamp(battle.ended).." • "..p[4])
    else
        key(c,994,666,291,"Weekly assignments",function() v.go("quests") end)
    end
end
function pages.home(c,v)
    local ctx=not v.offline and v.context
    local e=v.focus or ctx and ctx.map or U.map(v,v.s.matches[1]) or v.maps[2]
    local chart=charts[e.scene]
    if v.view.scene~=e.scene then v.view.node,v.view.scene,v.view.dispatch=nil,e.scene,nil end
    if ctx and ctx.map~=e then ctx=nil end
    local live=ctx and ctx.kind=="live"
    for i,m in ipairs(v.maps) do
        local x=20+(i-1)*237
        local on=m==e
        c:rect(x,78,233,54,on and "active" or "nav",-7)
        c:label(x+13,78,38,53,"0"..i,19,on and "mint" or "dim")
        c:rect(x+45,94,1,21,on and "mint" or "track",-3)
        c:label(x+57,78,174,53,m.name,19,on and "mint" or "sub")
        if on then c:rect(x,130,233,2,"mint") end
        c:hit(x,78,233,54,function(b)
            if b=="RightButton" then v.history(m) else v.map(m) end
        end,"Inspect "..m.name.."|nRight-click for battle history")
    end
    grid(c,e)
    local selected=v.view.node or chart.focus
    for i,p in ipairs(chart) do marker(c,v,e,i,p,live and ctx.nodes and ctx.nodes[i],selected==i) end
    local caption=live and "LIVE OBJECTIVES" or "TACTICAL SCHEMATIC"
    c:rect(38,615,212,31,"dark",-4,.9)
    c:icon("Maps",50,623,15,"mint")
    c:label(79,615,163,31,caption,15,"mint")
    if live then
        for i,t in ipairs({{"Alliance","blue"},{"Horde","red"},{"Timer","gold"}}) do
            local x=666+(i-1)*95
            c:art("Disc",x,626,9,9,t[2])
            c:label(x+16,615,78,31,t[1],15,t[2])
        end
    end
    c:label(20,674,420,42,live and "Use HUD controls for calls" or "Select a point for intel   /   Right-click for history",16,"sub")
    key(c,478,674,150,"Map history",function() v.history(e) end)
    key(c,638,674,151,"Records",function() v.records(e) end)
    key(c,799,674,165,"Compare maps",function() v.map() end)
    intel(c,v,e,ctx,chart,selected)
end
function pages.maps(c,v)
    if v.focus then return pages.home(c,v) end
    U.title(c,"Battleground comparison")
    key(c,1063,82,237,v.queued and "Including queue time" or "Battle time only",v.toggleQueue)
    U.section(c,20,142,1280,"SELECT A MAP",v.periods[v.period])
    for i,e in ipairs(v.maps) do
        local y=185+(i-1)*114
        c:rect(20,y,1280,107,"nav",-7)
        U.asset(c,e.scene,20,y,193,107,-5)
        c:label(233,y+14,260,42,e.name,22)
        c:label(233,y+56,260,31,e.wins.." W     "..e.losses.." L     /     "..e.rate,17,"sub")
        for j,r in ipairs({{"Honor / h",v.digits(e.rates.hour)},{"RP / h",v.digits(e.rates.rpHour)},{"Queue",e.queue},{"Marks",v.digits(e.marks)}}) do
            U.metric(c,505+(j-1)*130,y+23,123,r[1],r[2],j==1 and "gold" or "text")
        end
        c:hit(20,y,1000,107,function() v.map(e) end,e.detail)
        key(c,1030,y+35,116,"Records",function() v.records(e) end)
        key(c,1157,y+35,128,"Reports",function() v.history(e) end)
    end
    c:label(24,651,634,47,"Best honor   /   "..v.bestHonor,19,"gold")
    c:label(666,651,630,47,"Best RP   /   "..v.bestRP,19,"mint")
end
