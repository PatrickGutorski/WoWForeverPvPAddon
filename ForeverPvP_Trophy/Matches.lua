local _,D=...
local U,pages=D.ui,D.pages
local button,right,center=U.button,U.right,U.center

local function facts(c,x,y,width,fields)
    local step=math.floor(width/#fields)
    for i,f in ipairs(fields) do
        local left=x+(i-1)*step
        c:label(left,y,step-4,24,f[1],16,"dim")
        c:label(left,y+24,step-4,36,f[2],23,f[3])
        if f[4] then c:hit(left,y,step,60,nil,f[4]) end
    end
end
local function bookmark(c,v,m,x,y)
    local on=m.bookmarked
    c:art("Disc",x,y,38,38,on and "white" or "raised",-1)
    U.icon(c,x,y,on and "Check" or "Plus",function() v.toggleBookmark(m) end,on and "Remove from saved" or "Save match",on and "bg" or "text")
end
local function spotlight(c,v,m,book)
    local e=U.map(v,m)
    local result,color=U.result(m)
    U.scene(c,e and e.scene or "Dusk",838,242,458,198)
    c:rect(838,372,458,68,"dark",-3,.7)
    c:label(856,374,297,60,m.map,27,"text","LEFT",true)
    right(c,1154,374,119,60,result,19,color)
    c:hit(838,242,458,198,function() v.match(m,v.focus) end,"Open report")
    facts(c,841,468,457,{{"Final blows",v.digits(m.killingBlows)},{"Honor kills",v.digits(m.honorableKills)},{"Rank points",v.digits(m.rp)}})
    local medals=book.reports[m] or {}
    if #medals>0 then
        local names={}
        for i,r in ipairs(medals) do
            names[i]=U.kinds[r.tier].." • "..r.name
            if i<=5 then U.trophy(c,837+(i-1)*57,560,54,r.tier) end
        end
        right(c,1124,560,170,54,#medals==1 and "1 trophy" or #medals.." trophies",18,"sub")
        c:hit(838,551,458,72,function() v.records(v.focus) end,table.concat(names,"|n"))
    else
        c:label(842,554,454,29,v.stamp(m.ended).."   •   "..v.clock(m.duration).." elapsed",19)
        c:label(842,586,454,30,"No trophies earned in this match",16,"dim")
    end
    button(c,838,659,224,"Open report",function() v.match(m,v.focus) end,true,nil,48)
    button(c,1075,659,221,"Trophies",function() v.records(v.focus) end,false,nil,48)
end
function pages.history(c,v)
    local view=v.view
    local book=U.collection(v.focus and v.focus.summary or v.s)
    U.title(c,"Matches")
    U.search(c,v,833,102,255,"Map or date")
    button(c,1099,102,197,"Export CSV",function() v.run("export") end,false,"Export all recorded matches")
    local list={}
    local q=v.query:lower()
    for _,m in ipairs(v.matches) do
        if (view.group~=2 or m.bookmarked) and (view.group~=3 or book.reports[m])
            and (q=="" or (m.map.." "..v.stamp(m.ended)):lower():find(q,1,true)) then list[#list+1]=m end
    end
    U.tabs(c,64,170,339,{"All","Saved","Trophies"},view.group or 1,function(i) view.group=i; v.resetPages() end)
    U.mapFilter(c,v,427,169,216)
    U.tabs(c,681,170,305,v.results,v.result,v.setResult)
    local a,b=U.slice(c,v,list,6,1104,170)
    if a>b then
        center(c,64,375,1232,45,"No matches found",27)
        center(c,64,424,1232,34,"Change the period or filters to see more matches.",18,"sub")
        return
    end
    local focus=list[a]
    for i=a,b do if list[i]==view.preview then focus=list[i] end end
    for i=a,b do
        local y,m=242+(i-a)*80,list[i]
        local e=U.map(v,m)
        local result,color=U.result(m)
        if focus==m then c:card(63,y-3,728,75,"raised",-6) end
        U.scene(c,e and e.scene or "Dusk",72,y+3,91,63)
        c:label(181,y+4,226,32,m.map,20)
        c:label(181,y+36,212,25,v.stamp(m.ended),15,"dim")
        c:label(410,y,101,69,result,18,color)
        right(c,515,y+6,115,29,v.honorText(m).." honor",17)
        right(c,515,y+35,115,25,v.clock(m.duration),16,"dim")
        local function preview() view.preview=m; v.refresh() end
        c:hit(64,y,583,69,function(b)
            if b=="RightButton" then preview() else v.match(m,v.focus) end
        end,"Open report • Right-click for preview")
        bookmark(c,v,m,664,y+15)
        U.icon(c,734,y+15,"Right",preview,"Preview match",focus==m and "blue" or "sub")
    end
    spotlight(c,v,focus,book)
end

local function scoreboard(c,v)
    U.tabs(c,64,290,419,v.teams,v.team,v.setTeam)
    local a,b,prev,more=v.slice("players",v.roster,10)
    U.pager(c,1099,290,#v.roster,a,b,prev,more)
    local names={"Final blows","Honor kills","Deaths","Damage","Healing","Honor"}
    local function line(y,r)
        c:label(75,y,278,33,r and r.name or "Player",17,r and (r.faction==1 and "blue" or "red") or "dim")
        for i,k in ipairs({"killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained"}) do
            right(c,359+(i-1)*155,y,145,33,r and v.digits(r[k]) or names[i],16,r and "text" or "dim")
        end
    end
    line(348)
    for i=a,b do
        local r,y=v.roster[i],385+(i-a)*35
        c:rect(66,y,1227,1,"track",-2,.55)
        line(y+1,r)
        c:hit(66,y,1227,35,nil,r.tip)
    end
    if a>b then center(c,64,475,1232,50,"No scoreboard saved for this team",21,"dim") end
end
function pages.match(c,v)
    local m=v.m
    if not m then return pages.history(c,v) end
    local result,color=U.result(m)
    U.title(c,m.map)
    c:label(66,153,129,34,result,22,color)
    c:label(197,153,640,34,v.stamp(m.ended).."     •     "..v.clock(m.duration).." elapsed     •     "..v.clock(m.wait).." queue",18,"sub")
    c:hit(64,90,724,100,nil,v.matchTip)
    button(c,848,110,184,"All matches",function() v.history(v.focus) end)
    button(c,1048,110,184,"Battleground",function() v.map(U.map(v,m)) end)
    bookmark(c,v,m,1256,111)
    local tab=v.view.tab or 1
    U.tabs(c,64,217,730,{"Scoreboard","Highlights","Equipment","My stats"},tab,function(i) v.view.tab=i; v.refresh() end)
    right(c,811,217,485,38,v.honorText(m).." honor    •    "..v.digits(m.rp).." RP    •    "..v.digits(m.repGained).." reputation",18,"sub")
    c:hit(811,217,485,38,nil,v.matchTip)
    if tab==1 then return scoreboard(c,v) end
    if tab==2 then
        local a,b,prev,more=v.slice("events",v.timeline,9)
        U.pager(c,1104,290,#v.timeline,a,b,prev,more)
        c:label(69,289,380,40,"Match timeline",22)
        if a>b then center(c,64,460,1232,44,"No events recorded",20,"dim") end
        for i=a,b do
            local row,y=v.timeline[i],347+(i-a)*43
            c:art("Disc",78,y+17,9,9,"blue")
            c:label(112,y,128,42,row.when,17,"dim")
            c:label(240,y,1055,42,row.text,18)
            c:hit(64,y,1232,42,nil,row.text)
        end
    elseif tab==3 then
        if #v.loadout==0 then center(c,64,460,1232,44,"No equipment saved",20,"dim") end
        for i,id in ipairs(v.loadout) do c:item(84+(i-1)%10*121,342+math.floor((i-1)/10)*147,94,id) end
    else
        facts(c,66,331,1227,{{"Final blows",v.digits(m.killingBlows)},{"Honor kills",v.digits(m.honorableKills)},
            {"Deaths",v.digits(m.deaths)},{"Damage",v.digits(m.damageDone)},{"Healing",v.digits(m.healingDone)}})
        c:label(66,455,570,35,"Trophies earned",25)
        local medals=U.collection(v.focus and v.focus.summary or v.s).reports[m] or {}
        if #medals==0 then c:label(66,515,710,38,"No trophies in the current selection.",18,"sub") end
        local a,b,prev,more=v.slice("earned",medals,8)
        if #medals>8 then U.pager(c,1104,455,#medals,a,b,prev,more) end
        for i=a,b do
            local x,y=64+(i-a)%4*307,513+math.floor((i-a)/4)*99
            local r=medals[i]
            U.trophy(c,x,y,83,r.tier)
            c:label(x+96,y+9,202,34,r.name,20)
            c:label(x+96,y+44,202,27,U.kinds[r.tier],17,"sub")
            c:hit(x,y,300,88,function() v.records(v.focus,{tier=r.tier}) end)
        end
    end
end

function pages.maps(c,v)
    local e=v.focus
    U.title(c,e and e.name or "Battlegrounds")
    button(c,1044,104,252,v.queued and "Including queues" or "Battle time only",v.toggleQueue,false,"Change how hourly rates are calculated")
    if e then
        button(c,849,104,181,"All maps",function() v.map() end)
        U.scene(c,e.scene,64,181,761,294)
        c:rect(64,369,761,106,"dark",-3,.77)
        facts(c,88,393,722,{{e.lifetime and "Lifetime games" or "Games",e.games},{"Wins",e.wins},{"Losses",e.losses},{"Win rate",e.rate}})
        c:label(870,176,422,39,e.faction or "Reputation",25)
        c:label(870,224,177,30,e.tier or "Unavailable",18,"sub")
        right(c,1047,224,246,30,e.amount or "",18)
        c:bar(870,272,424,5,e.rep,"blue")
        c:hit(864,174,430,119,nil,e.detail)
        c:item(872,306,39,e.id)
        c:label(929,304,360,43,v.digits(e.marks).." marks",20)
        c:label(870,361,424,32,e.objectives,17,"sub")
        c:hit(870,361,424,32,nil,e.objectives)
        button(c,870,425,424,"Faction rewards",function() v.rewards("maps",e) end,true,nil,48)
        local r=e.rates
        facts(c,65,521,1230,{{"Avg. queue",e.queue},{"Honor / hour",v.digits(r.hour),"gold",r.honorN.." timed rewards"},
            {"RP / hour",v.digits(r.rpHour),"blue",r.rpN.." timed rewards"},{"Saved matches",e.summary.n},{"Trophies",U.collection(e.summary).earned}})
        button(c,65,650,218,"Matches",function() v.history(e) end,true,nil,48)
        button(c,301,650,218,"Trophies",function() v.records(e) end,false,nil,48)
        return
    end
    for i,map in ipairs(v.maps) do
        local x=65+(i-1)*312
        U.scene(c,map.scene,x,181,294,212)
        c:label(x,410,294,44,map.name,25)
        c:label(x,458,294,34,map.games.." games    •    "..map.rate.." win rate",17,"sub")
        c:hit(x,181,294,311,function() v.map(map) end,"Battleground details and faction rewards")
        local r=map.rates
        facts(c,x,512,294,{{"Honor / hour",v.digits(r.hour),"gold",r.honorN.." timed rewards"},{"RP / hour",v.digits(r.rpHour),"blue",r.rpN.." timed rewards"}})
        button(c,x,606,294,"Explore",function() v.map(map) end)
    end
    c:label(66,687,606,35,"Best honor     "..v.bestHonor,18,"sub")
    c:label(693,687,595,35,"Best RP     "..v.bestRP,18,"sub")
end
