local _,D=...
local ui,pages=D.ui,D.pages
local mid,right,button,icon,badge=ui.mid,ui.right,ui.button,ui.icon,ui.badge
local banner,shade,pager,tabs=ui.banner,ui.shade,ui.pager,ui.tabs
local floor=math.floor

local function results(e)
    local wins=e.wins..(e.wins==1 and " win" or " wins")
    local losses=e.losses..(e.losses==1 and " loss" or " losses")
    return wins.."   •   "..losses.."   •   "..e.rate
end
local function pin(c,e,x,y,w)
    button(c,x,y,w,e.pinned and "Remove from Favorites" or "Add to Favorites",e.togglePin,not e.pinned)
end
local function pace(c,v,x,y)
    button(c,x,y,185,v.queued and "Including queue time" or "Battle time only",v.toggleQueue,false,
        "Click to switch how hourly rates are calculated.|nQueue rates require a completed battle with a recorded wait and reward.")
end
local function facts(c,entries,x,y,width)
    local step=floor(width/#entries)
    for i,stat in ipairs(entries) do
        local left=x+(i-1)*step
        if i>1 then c:rect(left,y+8,1,44,"track") end
        mid(c,left,y,step,34,stat[2],23,stat[3])
        mid(c,left,y+34,step,23,stat[1],15,"sub")
        if stat[4] then c:hit(left,y,step,57,nil,stat[4]) end
    end
end
local function detail(c,v,e)
    ui.dock(c,v)
    local latest=e.summary.matches[1]
    banner(c,e.scene,0,118,1038,337,.20)
    shade(c,0,118,746,337)
    c:label(26,136,260,32,"<   All Battlegrounds",16,"sub")
    c:hit(19,136,232,32,function() v.map() end)
    badge(c,e.scene,29,186,78)
    c:label(28,263,650,55,e.name,46,"white","LEFT",true)
    c:label(30,320,546,30,e.games.." played    •    "..results(e).." win rate",18)
    button(c,30,375,207,latest and "Latest Report" or "Browse Rewards",function()
        if latest then v.match(latest,e) else v.rewards("maps",e) end
    end,true,latest and v.stamp(latest.ended),48)
    button(c,249,375,148,"History",function() v.history(e) end,false,nil,48)
    pin(c,e,801,139,216)
    c:rect(0,455,1038,94,"card",-7)
    local r=e.rates
    facts(c,{{"Honor / hour",v.digits(r.hour),"gold",r.honorN.." timed rewards"},
        {"RP / hour",v.digits(r.rpHour),"blue",r.rpN.." timed rewards"},{"Avg. queue",e.queue},{"Marks",v.digits(e.marks)}},12,473,798)
    pace(c,v,830,485)
    c:label(24,566,449,35,e.faction or "Reputation",22)
    c:label(24,607,196,26,e.tier or "Standing unavailable",16,"sub")
    right(c,225,607,238,26,e.amount or "",16,"sub")
    c:bar(24,642,439,7,e.rep,"blue")
    c:hit(24,565,439,90,nil,e.detail)
    button(c,24,671,206,"Browse rewards",function() v.rewards("maps",e) end)
    button(c,245,671,218,"Personal records",function() v.records(e) end)
    c:label(508,567,498,34,"Objectives",22)
    c:label(508,606,500,28,e.objectives,16,"sub")
    c:hit(508,602,500,41,nil,e.objectives)
    c:label(508,660,499,22,e.lifetime and "Lifetime record from the game client" or "Results from saved matches",15,"dim")
    c:label(508,684,499,22,e.summary.n..(e.summary.n==1 and " report" or " reports").." saved for this period",15,"dim")
end

function pages.maps(c,v)
    if v.focus then return detail(c,v,v.focus) end
    c:label(26,135,488,46,"All Battlegrounds",29)
    pace(c,v,1068,143)
    for i,e in ipairs(v.maps) do
        local x=26+(i-1)*311
        local r=e.rates
        c:rect(x,202,294,423,"card",-7)
        banner(c,e.scene,x,202,294,165,.48)
        badge(c,e.scene,x+15,339,56)
        c:label(x+18,396,260,34,e.name,23)
        c:label(x+18,430,260,28,results(e),16,"sub")
        c:hit(x,202,294,259,function() v.map(e) end,"Open "..e.name)
        for j,row in ipairs({{"Honor / hour",v.digits(r.hour),"gold",r.honorN.." timed rewards"},
            {"RP / hour",v.digits(r.rpHour),"blue",r.rpN.." timed rewards"},{"Average queue",e.queue,"text",e.summary.q.." recorded waits"}}) do
            local y=466+(j-1)*29
            c:label(x+18,y,132,27,row[1],16,"sub")
            right(c,x+150,y,125,27,row[2],18,row[3])
            c:hit(x+16,y,262,27,nil,row[4])
        end
        pin(c,e,x+17,573,260)
    end
    for i,row in ipairs({{"Best honor per hour",v.bestHonor,"gold"},{"Best RP per hour",v.bestRP,"blue"}}) do
        local x=26+(i-1)*622
        c:icon("Ranks",x+5,669,25,row[3])
        c:label(x+46,653,502,26,row[1],16,"sub")
        c:label(x+46,679,502,32,row[2],21)
    end
end

function pages.records(c,v)
    local e=v.focus
    local s=e and e.summary or v.s
    local games,w,l,rate,lifetime=v.record(s,e and e.scene or "All")
    banner(c,e and e.scene or "Dusk",0,118,v.w,175,.02)
    shade(c,0,118,917,175)
    c:label(32,141,790,45,e and e.name or "Rank "..(v.rank or "—"),33)
    c:label(33,191,692,30,v.goal.progress..(v.goal.reward and "    •    "..v.goal.reward or "")..(v.goal.estimate and "    •    "..v.goal.estimate or ""),18)
    c:bar(33,231,481,7,ui.rankPct(v),"accent")
    c:label(33,248,635,28,"Weekly RP    "..(v.weekly or "—"),16,"sub")
    c:hit(24,130,703,156,nil,v.rankTip)
    button(c,1048,225,206,"Rank rewards",function() v.rewards("ranks") end,true,nil,46)
    c:rect(0,293,v.w,90,"card",-7)
    facts(c,{{lifetime and "Lifetime battles" or "Recorded battles",games},{"Victories",w,"mint"},{"Defeats",l,"red"},
        {"Win rate",rate},{"Final blows",s.k},{"Honor kills",s.hk},{"Deaths",s.d},{"Reputation",v.digits(s.repGained)}},10,308,1260)
    c:hit(640,298,624,80,nil,e and e.objectives or v.performanceTip)
    c:label(26,393,534,48,"Personal records",24)
    button(c,1073,401,179,"Match history",function() v.history(e) end)
    for i,record in ipairs(e and e.bests or v.bests) do
        local m=record.match
        local x=26+(i-1)*249
        local map=ui.findMap(v,m)
        c:rect(x,455,231,251,"card",-7)
        banner(c,map and map.scene or "Frost",x,455,231,100,.42)
        c:label(x+16,562,199,26,record.label,16,"sub")
        c:label(x+16,588,199,46,record.value,32,"gold")
        c:label(x+16,640,199,26,m and m.map or "No record",17)
        c:label(x+16,667,199,25,m and v.stamp(m.ended) or "",15,"dim")
        if m then c:hit(x,455,231,251,function() v.match(m,e) end,"Open report") end
    end
end

function pages.history(c,v)
    c:label(26,133,400,44,"Match History",28)
    tabs(c,455,140,346,v.results,v.result,v.setResult)
    button(c,938,141,120,"Export CSV",function() v.run("export") end,false,"Export all saved battles")
    local a,b,prev,nextPage=v.slice("gallery",v.matches,12)
    pager(c,1092,141,#v.matches,a,b,prev,nextPage)
    c:rect(0,192,232,550,"nav",-7)
    c:label(23,202,197,35,"BATTLEGROUNDS",14,"dim")
    local function filter(e,y)
        local on=v.focus==e
        if on then
            c:rect(0,y,232,58,"active",-6)
            c:rect(0,y,4,58,"blue",-1)
        end
        badge(c,e and e.scene,19,y+13,32)
        c:label(64,y,166,58,e and e.name or "All battles",17,on and "white" or "sub")
        c:hit(0,y,232,58,function() v.history(e) end)
    end
    filter(nil,241)
    for i,e in ipairs(v.maps) do filter(e,241+i*58) end
    button(c,17,673,198,"View records",function() v.records(v.focus) end)
    if b<a then mid(c,249,409,1008,49,"No reports match these filters",20,"dim") end
    for i=a,b do
        local m=v.matches[i]
        local e=ui.findMap(v,m)
        local x,y=251+(i-a)%3*337,192+floor((i-a)/3)*134
        local title,tint=ui.outcome(m)
        c:rect(x,y,323,121,"card",-7)
        banner(c,e and e.scene,x,y,99,121,.63)
        badge(c,e and e.scene,x+30,y+68,40)
        c:label(x+112,y+9,203,26,m.map,19)
        c:label(x+112,y+35,95,24,title,16,tint)
        right(c,x+210,y+35,98,24,v.clock(m.duration),15,"sub")
        c:label(x+112,y+62,206,25,v.honorText(m).." honor   •   "..v.digits(m.rp).." RP",16)
        c:label(x+112,y+89,206,23,v.stamp(m.ended),14,"dim")
        c:hit(x,y,323,121,function(btn)
            if btn=="RightButton" and e then v.map(e) else v.match(m,v.focus) end
        end,"Open report|nRight-click for battleground")
    end
end

local function scoreboard(c,v)
    tabs(c,658,283,358,v.teams,v.team,v.setTeam)
    local a,b,prev,nextPage=v.slice("players",v.roster,10)
    pager(c,1088,285,#v.roster,a,b,prev,nextPage)
    local headers={"Final blows","Honor kills","Deaths","Damage","Healing","Honor"}
    local function row(y,r)
        c:label(38,y,284,32,r and r.name or "Player",16,r and (r.faction==1 and "blue" or "red") or "dim")
        for i,k in ipairs({"killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained"}) do
            right(c,328+(i-1)*154,y,144,32,r and v.digits(r[k]) or headers[i],16,r and "text" or "dim")
        end
    end
    row(337)
    for i=a,b do
        local y,r=373+(i-a)*34,v.roster[i]
        if i%2==1 then c:rect(24,y,1232,33,"card") end
        row(y,r)
        c:hit(24,y,1232,33,nil,r.tip)
    end
    if b<a then mid(c,23,455,1234,44,"No scoreboard saved for this team",18,"dim") end
end
function pages.match(c,v)
    local m=v.m
    if not m then return pages.history(c,v) end
    local e=ui.findMap(v,m)
    local title,tint=ui.outcome(m)
    banner(c,e and e.scene,0,118,v.w,144,.03)
    shade(c,0,118,833,144)
    badge(c,e and e.scene,27,149,76)
    c:label(123,135,490,40,m.map,29)
    c:label(123,175,125,29,title,20,tint)
    c:label(254,175,468,29,v.stamp(m.ended).."   •   "..v.clock(m.duration).." elapsed   •   "..v.clock(m.wait).." queue",16)
    c:label(123,206,735,31,v.honorText(m).." honor     "..v.digits(m.rp).." RP     "..v.digits(m.repGained).." reputation",18,"gold")
    c:hit(18,127,900,130,nil,v.matchTip)
    button(c,1051,190,195,"Match history",function() v.history(v.focus) end,true,nil,44)
    local tab=v.view.tab or 1
    tabs(c,25,283,572,{"Scoreboard","Timeline","Equipment","My stats"},tab,function(i) v.view.tab=i; v.refresh() end)
    if tab==1 then return scoreboard(c,v) end
    if tab==2 then
        local a,b,prev,nextPage=v.slice("events",v.timeline,10)
        pager(c,1088,285,#v.timeline,a,b,prev,nextPage)
        if b<a then mid(c,30,445,1220,42,"No events recorded",19,"dim") end
        for i=a,b do
            local event,y=v.timeline[i],346+(i-a)*37
            if i%2==1 then c:rect(25,y,1230,36,"card") end
            c:label(48,y,112,36,event.when,17,"blue")
            c:label(164,y,1073,36,event.text,17)
            c:hit(25,y,1230,36,nil,event.text)
        end
    elseif tab==3 then
        if #v.loadout==0 then mid(c,30,445,1220,42,"No equipment saved",19,"dim") end
        for i,id in ipairs(v.loadout) do
            c:item(67+(i-1)%10*118,392+floor((i-1)/10)*137,84,id)
        end
    else
        local stats={{"Final blows",m.killingBlows},{"Honor kills",m.honorableKills},{"Deaths",m.deaths},
            {"Damage",m.damageDone},{"Healing",m.healingDone},{"Rank points",m.rp}}
        for i,s in ipairs(stats) do
            local x,y=25+(i-1)%3*416,361+floor((i-1)/3)*155
            c:rect(x,y,399,137,"card")
            c:label(x+24,y+18,355,37,s[1],18,"sub")
            c:label(x+24,y+55,355,59,v.digits(s[2]),32)
        end
        mid(c,26,680,1228,35,"Hover over the battle banner for objectives, rewards and entry details",16,"sub")
    end
end
