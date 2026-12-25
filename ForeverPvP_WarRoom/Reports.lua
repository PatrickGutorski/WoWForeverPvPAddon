local _,D=...
local U,pages=D.ui,D.pages
local mid,right,key=U.mid,U.endText,U.key
local floor=math.floor

local function pin(c,v,x,y,m)
    local color=m.bookmarked and "mint" or "sub"
    c:rect(x,y,36,36,m.bookmarked and "active" or "raised")
    U.icon(c,x,y,m.bookmarked and "Check" or "Plus",function() v.toggleBookmark(m) end,
        m.bookmarked and "Unpin report" or "Pin report",color)
end
local function maps(c,v,y)
    U.section(c,979,y,321,"BATTLEGROUND")
    for i=0,#v.maps do
        local e,top=v.maps[i],y+43+i*64
        local active=e==v.focus
        c:rect(979,top,321,57,active and "active" or "nav",-7)
        if e then U.asset(c,e.scene,979,top,102,57,-5)
        else c:icon("Maps",1018,top+17,23,active and "mint" or "sub") end
        c:label(1094,top,197,57,e and e.name or "All battlegrounds",18,active and "mint" or "text")
        if active then c:rect(1297,top,3,57,"mint") end
        c:hit(979,top,321,57,function() v.filterMap(e) end)
    end
end

function pages.history(c,v)
    U.title(c,"After-action reports")
    U.search(c,v,505,81,277,"Search map, result or date")
    U.tabs(c,20,139,371,v.results,v.result,v.setResult)
    U.tabs(c,396,139,255,{"All reports","Pinned"},v.view.pinned and 2 or 1,function(i)
        v.view.pinned=i==2; v.resetPages()
    end)
    key(c,660,139,132,"Clear filters",function() v.history() end)
    key(c,801,139,150,"Export CSV",function() v.run("export") end,false,"Export all recorded battles")
    local list,q=v.matches,v.query:lower()
    if v.view.pinned or q~="" then
        list={}
        for _,m in ipairs(v.matches) do
            if (not v.view.pinned or m.bookmarked) and
                (m.map.." "..(m.result or "").." "..v.stamp(m.ended)):lower():find(q,1,true) then
                list[#list+1]=m
            end
        end
    end
    local a,b=U.slice(c,v,list,7,779,81)
    for i=a,b do
        local m,y=list[i],193+(i-a)*75
        local e,tint=U.map(v,m),U.result(m)
        c:rect(20,y,931,68,"nav",-7)
        if e then U.asset(c,e.scene,20,y,124,68,-6) end
        c:rect(20,y,3,68,tint,-3)
        c:label(161,y+6,203,30,m.map,19)
        c:label(161,y+36,207,24,v.stamp(m.ended),15,"dim")
        c:label(369,y,107,68,m.result or "Partial",19,tint)
        for j,t in ipairs({{"TIME",v.clock(m.duration)},{"KILLS",v.digits(m.killingBlows)},
            {"HONOR",v.honorText(m)},{"RP",v.digits(m.rp)}}) do
            local x=487+(j-1)*106
            c:label(x,y+9,105,18,t[1],13,"dim")
            c:label(x,y+27,105,32,t[2],18)
        end
        c:hit(20,y,870,68,function(button)
            if button=="RightButton" and e then v.map(e) else v.match(m,v.focus) end
        end,"Open report • Right-click for tactical map")
        pin(c,v,901,y+16,m)
    end
    maps(c,v,81)
    U.section(c,979,468,321,"RESULTS",#list.." reports")
    local first=math.min(24,#list)
    for i=1,first do
        local m,x=list[i],982+(i-1)%12*26
        local y=517+floor((i-1)/12)*36
        c:rect(x,y,21,30,U.result(m),-5,.2)
        mid(c,x,y,21,30,m.result=="Win" and "W" or m.result=="Loss" and "L" or "?",15,U.result(m))
        c:hit(x,y,21,30,function() v.match(m,v.focus) end,m.map.." • "..v.stamp(m.ended))
    end
    c:label(983,592,311,29,first>0 and "Newest first   /   Select a result to inspect" or "No matches found",16,"dim")
    if v.focus then key(c,979,640,321,"Open tactical map",function() v.map(v.focus) end,true) end
end

local function roster(c,v)
    U.tabs(c,20,200,451,v.teams,v.team,v.setTeam)
    local a,b=U.slice(c,v,v.roster,11,779,200)
    local stats={"killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained"}
    local function row(y,r)
        c:label(31,y,227,35,r and r.name or "PLAYER",17,r and (r.faction==1 and "blue" or "red") or "dim")
        for i,k in ipairs(stats) do
            right(c,261+(i-1)*114,y,106,35,r and v.digits(r[k]) or
                ({"KB","HK","DEATHS","DAMAGE","HEALING","HONOR"})[i],16,r and "text" or "dim")
        end
    end
    row(246)
    for i=a,b do
        local r,y=v.roster[i],285+(i-a)*39
        c:rect(20,y,931,35,i%2==0 and "nav" or "card")
        row(y,r)
        c:hit(20,y,931,35,nil,r.tip)
    end
end
function pages.match(c,v)
    local m=v.m
    if not m then return pages.history(c,v) end
    local e=U.map(v,m)
    U.title(c,m.map)
    c:label(456,79,115,41,m.result or "Partial",22,U.result(m))
    right(c,572,79,377,41,v.stamp(m.ended).."    /    "..v.clock(m.duration).." elapsed",17,"sub")
    c:hit(20,77,931,45,nil,v.matchTip)
    local tab=v.view.tab or 1
    U.tabs(c,20,141,933,{"Scoreboard","Timeline","Equipment","My stats"},tab,function(i)
        v.view.tab=i; v.refresh()
    end)
    if e then
        U.asset(c,e.scene,979,81,321,177,-5)
        U.asset(c,"Target",1103,133,73,73,1,"mint")
        c:hit(979,81,321,177,function() v.map(e) end,"Open tactical map")
    end
    U.section(c,979,268,321,"BATTLE SUMMARY")
    for i,t in ipairs({{"Queue",v.clock(m.wait)},{"Honor",v.honorText(m)},{"Rank points",v.digits(m.rp)},
        {"Reputation",v.digits(m.repGained)}}) do
        local y=309+(i-1)*46
        c:label(989,y,149,43,t[1],17,"sub")
        right(c,1139,y,150,43,t[2],19)
        c:rect(979,y+43,321,1,"track")
    end
    c:hit(979,304,321,190,nil,v.matchTip)
    key(c,979,522,321,m.bookmarked and "Unpin report" or "Pin report",function() v.toggleBookmark(m) end,m.bookmarked)
    key(c,979,568,321,"Battle history",function() v.history(v.focus) end)
    if e then key(c,979,614,321,"Tactical map",function() v.map(e) end) end
    c:label(982,666,312,44,"Hover over the summary for rewards.",16,"dim")
    if tab==1 then roster(c,v)
    elseif tab==2 then
        local a,b=U.slice(c,v,v.timeline,10,779,199,"timeline")
        for i=a,b do
            local item,y=v.timeline[i],248+(i-a)*47
            c:rect(20,y,931,44,"nav")
            c:label(33,y,100,44,item.when,16,"mint")
            c:label(139,y,802,44,item.text,17)
            c:hit(20,y,931,44,nil,item.text)
        end
    elseif tab==3 then
        if #v.loadout==0 then mid(c,20,365,930,45,"No equipment saved",19,"dim") end
        for i,item in ipairs(v.loadout) do
            c:item(28+(i-1)%7*133,238+floor((i-1)/7)*148,107,item)
        end
    else
        local stats={{"Final blows",m.killingBlows},{"Honor kills",m.honorableKills},{"Deaths",m.deaths},
            {"Damage",m.damageDone},{"Healing",m.healingDone},{"Honor",v.honorText(m)}}
        for i,t in ipairs(stats) do
            local y=209+(i-1)*75
            c:rect(20,y,931,69,"nav")
            c:label(37,y,554,69,t[1],19,"sub")
            right(c,591,y,342,69,i==6 and t[2] or v.digits(t[2]),24)
        end
    end
end

function pages.records(c,v)
    local e=v.focus
    local s=e and e.summary or v.s
    local n,w,l,rate,lifetime=v.record(s,e and e.scene or "All")
    U.title(c,e and e.name.."   /   Records" or "Personal records")
    key(c,767,81,183,"After-action reports",function() v.history(e) end)
    maps(c,v,81)
    c:rect(20,137,932,111,"nav")
    c:label(40,146,304,39,"Rank "..(v.rank or "—"),24)
    c:label(40,190,400,32,"Weekly RP   /   "..(v.weekly or "—"),17,"sub")
    c:label(452,148,487,36,v.goal.progress,21,"mint")
    c:label(452,190,487,32,v.goal.estimate or v.goal.reward or "",17,"sub")
    c:hit(20,137,932,111,nil,v.rankTip)
    for i,r in ipairs({{lifetime and "Lifetime" or "Battles",n},{"Wins",w},{"Losses",l},{"Win rate",rate},
        {"Final blows",s.k},{"Honor kills",s.hk},{"Deaths",s.d},{"Reputation",s.repGained}}) do
        U.metric(c,26+(i-1)*116,263,112,r[1],r[2])
    end
    c:hit(20,255,932,66,nil,e and e.objectives or v.performanceTip)
    U.section(c,20,340,932,"BEST PERFORMANCES",s.played.." complete scoreboards")
    for i,r in ipairs(e and e.bests or v.bests) do
        local m,y=r.match,382+(i-1)*66
        c:rect(20,y,932,61,"nav")
        c:label(41,y,236,61,r.label,19)
        c:label(283,y,198,61,r.value,21,"mint")
        if m then
            c:label(490,y,208,61,m.map,18,"sub")
            right(c,701,y,186,61,v.stamp(m.ended),16,"dim")
            c:icon("Right",919,y+23,15,"mint")
            c:hit(20,y,932,61,function() v.match(m,e) end,"Inspect report")
        end
    end
    U.section(c,979,467,321,"NEXT RANK")
    c:label(982,514,313,32,v.goal.title,19)
    c:label(982,550,313,29,v.goal.reward or v.goal.progress,17,"dim")
    key(c,979,601,321,"Rank gear",function() v.rewards("ranks") end,true)
    key(c,979,650,321,"Weekly quests",function() v.go("quests") end)
end
