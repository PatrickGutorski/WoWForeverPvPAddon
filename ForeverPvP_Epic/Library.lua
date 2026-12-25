local _,D=...
local ui,pages=D.ui,D.pages
local mid,right,icon,button,cover=ui.mid,ui.right,ui.icon,ui.button,ui.cover
local tabs,pager,findMap,result=ui.tabs,ui.pager,ui.findMap,ui.result
local floor=math.floor

local function compact(c,v,m,e,y)
    local label,color=result(m)
    cover(c,e,241,y+5,45,51,"bg",true)
    c:label(301,y,190,61,m.map,18)
    c:label(491,y,147,61,v.stamp(m.ended),15,"dim")
    c:label(643,y,112,61,label,16,color)
    right(c,757,y,116,61,v.honorText(m).." honor",16)
    right(c,874,y,94,61,v.clock(m.duration),16,"sub")
    c:hit(234,y,748,61,function() v.match(m,v.focus) end,"Open report")
    ui.bookmark(c,v,m,989,y+13)
end
local function poster(c,v,m,e,x,y)
    local label,color=result(m)
    cover(c,e,x,y,181,185,"bg",true)
    c:label(x,y+193,98,23,label,17,color)
    right(c,x+99,y+193,82,23,v.clock(m.duration),15,"sub")
    c:label(x,y+216,183,25,m.map,18)
    c:label(x,y+241,184,21,v.stamp(m.ended),15,"dim")
    local function open() v.match(m,v.focus) end
    c:hit(x,y,139,47,open)
    ui.bookmark(c,v,m,x+140,y+6)
    c:hit(x,y+47,181,217,open,v.honorText(m).." honor   •   "..v.digits(m.rp).." RP|nOpen report")
end
function pages.history(c,v)
    local view=v.view
    local collection=view.saved
    local order=view.order or 1
    local list=view.list
    local reset=v.resetPages
    c:label(234,84,290,56,"Library",34)
    tabs(c,228,147,299,{"All matches","Saved"},collection and 2 or 1,function(i) view.saved=i==2; reset() end)
    local orders={"Most recent","Oldest first","Longest first"}
    button(c,663,147,166,orders[order],function(b)
        view.order=1+(order-1+(b=="RightButton" and -1 or 1))%#orders
        reset()
    end,false,"Sort battles • Click to cycle, right-click to go back")
    icon(c,855,148,"Overview",function() view.list=false; reset() end,"Grid view",list and "dim" or "white")
    icon(c,898,148,"Scoreboard",function() view.list=true; reset() end,"List view",list and "white" or "dim")
    c:rect(234,194,1078,1,"card")
    local matches,q=v.matches,v.query:lower()
    -- The common path uses the core's newest-first array. Never sort it in place.
    if collection or q~="" or order~=1 then
        matches={}
        for _,m in ipairs(v.matches) do
            if not collection or m.bookmarked then
                if q=="" or (m.map.." "..result(m).." "..(m.result or "").." "..v.stamp(m.ended)):lower():find(q,1,true) then
                    matches[#matches+1]=m
                end
            end
        end
    end
    if order~=1 then
        table.sort(matches,function(a,b)
            if order==2 then return a.ended<b.ended end
            if a.duration==b.duration then return a.ended>b.ended end
            return (a.duration or -1)>(b.duration or -1)
        end)
    end
    local a,b,prev,nextPage=v.slice("library",matches,list and 9 or 8)
    pager(c,865,94,#matches,a,b,prev,nextPage)
    if a>b then
        mid(c,235,395,787,42,collection and "No saved matches in this selection" or "No matches found",23)
        mid(c,235,442,787,32,collection and "Use the bookmark on a report to save it here." or "Try another period or change the filters.",17,"dim")
    end
    for i=a,b do
        local m=matches[i]
        local e=findMap(v,m)
        if list then compact(c,v,m,e,212+(i-a)*64)
        else poster(c,v,m,e,234+(i-a)%4*204,218+floor((i-a)/4)*285) end
    end
    c:label(1067,148,131,36,"Filters",20)
    right(c,1200,148,110,36,"Reset",15,"dim")
    c:hit(1220,147,90,37,function() v.history() end,"Clear filters and search")
    c:label(1067,208,240,28,"RESULT",14,"dim")
    for i,title in ipairs(v.results) do
        local y=243+(i-1)*38
        c:art("Disc",1067,y+11,15,15,v.result==i and "white" or "track")
        if v.result==i then c:art("Disc",1071,y+15,7,7,"ink",2) end
        c:label(1098,y,208,37,title,17)
        c:hit(1060,y,252,37,function() v.setResult(i) end)
    end
    c:rect(1067,369,246,1,"track")
    c:label(1067,378,243,38,"BATTLEGROUND",14,"dim")
    for i=0,4 do
        local e,y=v.maps[i],421+i*46
        local on=v.focus==e
        if on then c:card(1057,y,255,42,"raised") end
        if e then cover(c,e,1068,y+5,28,32,on and "raised" or "bg",true)
        else ui.glyph(c,"Maps",1073,y+12,18,"sub") end
        c:label(1109,y,198,42,e and e.name or "All maps",17,on and "white" or "sub")
        c:hit(1057,y,255,42,function() v.filterMap(e) end)
    end
    button(c,1063,734,246,"Export CSV",function() v.run("export") end,false,"Export all recorded matches")
end


local function metrics(c,stats,x,y,w)
    local width=floor(w/#stats)
    for i,stat in ipairs(stats) do
        local left=x+(i-1)*width
        c:label(left,y,width-6,23,stat[1],15,"dim")
        c:label(left,y+23,width-6,37,stat[2],23,stat[3])
        if stat[4] then c:hit(left,y,width,60,nil,stat[4]) end
    end
end
local function records(c,v,e,y)
    c:label(234,y,579,43,"Personal records",23)
    for i,b in ipairs(e and e.bests or v.bests) do
        local x=234+(i-1)*218
        local m=b.match
        local map=findMap(v,m)
        if m then cover(c,map,x,y+57,64,76,"bg",true)
        else c:card(x,y+57,64,76,"card"); c:icon("Ranks",x+21,y+84,22,"dim") end
        c:label(x+76,y+61,123,24,b.label,16,"sub")
        c:label(x+76,y+86,123,36,b.value,22)
        if m then c:hit(x,y+51,210,91,function() v.match(m,e) end,m.map.." • "..v.stamp(m.ended)) end
    end
end
function pages.records(c,v)
    local e=v.focus
    local s=e and e.summary or v.s
    local n,w,l,rate,lifetime=v.record(s,e and e.scene or "All")
    c:label(234,87,877,57,e and e.name or "Player progress",34)
    button(c,1141,96,171,"Library",function() v.history(e) end)
    c:card(234,164,1078,199,"card",-7)
    cover(c,e,255,183,121,161,"card")
    c:label(405,184,564,42,"Rank "..(v.rank or "—"),28)
    c:label(405,228,551,30,v.goal.progress.."    "..(v.goal.estimate or ""),18,"sub")
    local pct=v.rank==14 and 1 or v.threshold and v.threshold>0 and v.step and v.step/v.threshold
    c:bar(405,273,476,6,pct,"white")
    c:label(405,294,565,30,"Weekly RP    "..(v.weekly or "—").."       •       "..v.digits(v.honor).." honor",17,"sub")
    c:hit(389,177,554,171,nil,v.rankTip)
    mid(c,971,200,312,29,v.goal.title,16,"dim")
    mid(c,971,230,312,36,v.goal.reward or v.goal.progress,20)
    button(c,999,290,256,"View rank gear",function() v.rewards("ranks") end,true)
    metrics(c,{{lifetime and "Lifetime games" or "Battles",n},{"Wins",w},{"Losses",l},{"Win rate",rate},
        {"Final blows",s.k},{"Honor kills",s.hk},{"Deaths",s.d},{"Reputation",v.digits(s.repGained)}},238,397,1073)
    c:label(236,486,1050,32,s.played.." complete scoreboards   •   "..s.timed.." timed honor rewards   •   "..s.rpN.." timed RP rewards",16,"dim")
    c:hit(233,391,1078,130,nil,e and e.objectives or v.performanceTip)
    records(c,v,e,538)
    button(c,234,723,211,"Compare maps",function() v.map() end)
    button(c,462,723,211,"Weekly quests",function() v.go("quests") end)
end

local function pace(c,v)
    button(c,1084,99,228,v.queued and "Including queue time" or "Battle time only",v.toggleQueue,false,
        "Click to switch hourly rates.|nIncluding queues requires completed battles with recorded queue times and rewards.")
end
local function detail(c,v,e)
    c:label(234,86,720,54,e.name,33)
    pace(c,v)
    ui.scene(c,e,234,163,693,291,"bg")
    c:label(265,204,437,28,e.lifetime and "LIFETIME RECORD" or "SAVED BATTLES",14,"sub")
    c:label(265,235,512,48,e.rate.." win rate",32)
    c:label(265,285,515,32,e.wins.." W     "..e.losses.." L     •     "..e.games.." played",18)
    button(c,265,366,195,"View matches",function() v.history(e) end,true,nil,46)
    c:label(955,167,355,36,e.faction or "Reputation",22)
    c:label(955,208,171,31,e.tier or "Unavailable",17,"sub")
    right(c,1129,208,181,31,e.amount or "",16,"sub")
    c:bar(955,249,354,5,e.rep,"white")
    c:hit(950,161,361,112,nil,e.detail)
    c:item(955,285,35,e.id)
    c:label(1003,283,305,39,v.digits(e.marks).." marks",18)
    button(c,955,345,355,"Browse faction rewards",function() v.rewards("maps",e) end,true,nil,48)
    button(c,955,403,355,"View progress",function() v.records(e) end,false,nil,46)
    local r=e.rates
    metrics(c,{{"Honor / hour",v.digits(r.hour),"gold",r.honorN.." timed rewards"},
        {"RP / hour",v.digits(r.rpHour),"blue",r.rpN.." timed rewards"},{"Avg. queue",e.queue},{"Recorded",e.summary.n}},235,484,828)
    c:label(1068,485,241,24,"Objectives",15,"dim")
    c:label(1068,509,241,35,e.objectives,16)
    c:hit(1063,485,247,60,nil,e.objectives)
    records(c,v,e,587)
end
function pages.maps(c,v)
    if v.focus then return detail(c,v,v.focus) end
    c:label(234,85,612,59,"Browse battlegrounds",33)
    pace(c,v)
    for i,e in ipairs(v.maps) do
        local x=234+(i-1)*275
        cover(c,e,x,167,251,303,"bg")
        c:label(x,479,251,36,e.name,22)
        c:label(x,515,251,25,e.games.." played   •   "..e.rate.." win rate",16,"dim")
        c:hit(x,167,251,374,function() v.map(e) end,"View battleground")
        for j,row in ipairs({{"Honor / hour",v.digits(e.rates.hour),"gold",e.rates.honorN.." timed rewards"},
            {"RP / hour",v.digits(e.rates.rpHour),"blue",e.rates.rpN.." timed rewards"},{"Avg. queue",e.queue,"text",e.summary.q.." recorded waits"}}) do
            local y=548+(j-1)*33
            c:label(x,y,128,31,row[1],16,"sub")
            right(c,x+129,y,121,31,row[2],18,row[3])
            c:hit(x,y,251,31,nil,row[4])
        end
        button(c,x,670,251,"View matches",function() v.history(e) end)
    end
    c:label(234,731,530,43,"Best honor   •   "..v.bestHonor,17,"sub")
    c:label(784,731,528,43,"Best RP   •   "..v.bestRP,17,"sub")
end

local function roster(c,v)
    tabs(c,227,290,377,v.teams,v.team,v.setTeam)
    local a,b,prev,nextPage=v.slice("team",v.roster,11)
    pager(c,813,291,#v.roster,a,b,prev,nextPage)
    local columns={"KB","HK","Deaths","Damage","Healing","Honor"}
    local function row(y,r)
        c:label(241,y,188,33,r and r.name or "Player",16,r and (r.faction==1 and "blue" or "red") or "dim")
        for i,k in ipairs({"killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained"}) do
            right(c,429+(i-1)*90,y,86,33,r and v.digits(r[k]) or columns[i],15,r and "text" or "dim")
        end
    end
    row(343)
    for i=a,b do
        local r,y=v.roster[i],379+(i-a)*35
        c:rect(234,y,745,1,"card")
        row(y+1,r)
        c:hit(234,y,745,35,nil,r.tip)
    end
    if b<a then mid(c,234,456,736,48,"No scoreboard saved for this team",19,"dim") end
end
function pages.match(c,v)
    local m=v.m
    if not m then return pages.history(c,v) end
    local e,label,color=findMap(v,m),result(m)
    c:label(234,86,751,62,m.map,36)
    c:label(234,156,111,32,label,20,color)
    c:label(349,156,611,32,v.stamp(m.ended).."    •    "..v.clock(m.duration).." elapsed    •    "..v.clock(m.wait).." queue",18,"sub")
    c:hit(234,87,755,114,nil,v.matchTip)
    cover(c,e,1020,102,292,304,"bg")
    button(c,1020,427,292,m.bookmarked and "Remove from saved" or "Save to collection",function() v.toggleBookmark(m) end,true,nil,46)
    button(c,1020,485,292,"Open library",function() v.history(v.focus) end)
    for i,r in ipairs({{"Honor",v.honorText(m)},{"Rank points",v.digits(m.rp)},{"Reputation",v.digits(m.repGained)}}) do
        local y=545+(i-1)*45
        c:label(1020,y,147,44,r[1],17,"dim")
        right(c,1170,y,140,44,r[2],18)
        c:rect(1020,y+44,292,1,"card")
    end
    c:hit(1020,540,292,146,nil,v.matchTip)
    if e then button(c,1020,715,292,"Battleground details",function() v.map(e) end) end
    local tab=v.view.tab or 1
    tabs(c,226,223,727,{"Scoreboard","Timeline","Equipment","My stats"},tab,function(i) v.view.tab=i; v.refresh() end)
    if tab==1 then return roster(c,v) end
    if tab==2 then
        local a,b,prev,nextPage=v.slice("timeline",v.timeline,10)
        pager(c,813,287,#v.timeline,a,b,prev,nextPage)
        if a>b then mid(c,235,421,743,49,"No events recorded",18,"dim") end
        for i=a,b do
            local row,y=v.timeline[i],335+(i-a)*42
            c:label(235,y,110,40,row.when,17,"dim")
            c:label(345,y,629,40,row.text,17)
            c:hit(235,y,741,41,nil,row.text)
        end
    elseif tab==3 then
        if #v.loadout==0 then mid(c,235,421,743,49,"No equipment saved",18,"dim") end
        for i,id in ipairs(v.loadout) do
            c:item(240+(i-1)%7*106,323+floor((i-1)/7)*111,88,id)
        end
    else
        local stats={{"Final blows",m.killingBlows},{"Honor kills",m.honorableKills},{"Deaths",m.deaths},
            {"Damage",m.damageDone},{"Healing",m.healingDone},{"Honor",v.honorText(m)}}
        for i,s in ipairs(stats) do
            local y=302+(i-1)*59
            c:rect(234,y,733,1,"card")
            c:label(238,y,345,58,s[1],19,"sub")
            right(c,584,y,373,58,i==6 and s[2] or v.digits(s[2]),21)
        end
        c:label(234,701,741,32,"Hover over the title for objectives, rewards and entry details.",16,"dim")
    end
end
