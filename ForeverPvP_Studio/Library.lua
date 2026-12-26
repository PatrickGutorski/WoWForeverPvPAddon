local _,D=...
local U,pages=D.ui,D.pages
local mid,right,icon,button,tabs=U.mid,U.right,U.icon,U.button,U.tabs
local frame,rule,cover,save=U.frame,U.rule,U.cover,U.save
local floor,min,max=math.floor,math.min,math.max

-- An ID refers to a position in the complete character log. Never assign
-- new IDs when the user narrows a period, searches or changes the sort.
local source,ids
local function code(v,m)
    if source~=v.s then
        source,ids=v.s,{}
        local prefix={}
        for _,e in ipairs(v.maps) do prefix[e.name]=U.prefix(e) end
        for i,k in ipairs(v.s.matches) do ids[k]=(prefix[k.map] or "BG").."-"..(v.matchCount+1-i) end
    end
    return ids[m] or "—"
end
local function hint(v,m)
    return code(v,m).."    •    "..v.stamp(m.ended).."|n"..v.clock(m.wait).." queue    •    "..v.clock(m.duration).." elapsed|nOpen battle report"
end
function U.row(c,v,y,m,open)
    rule(c,236,y,1064)
    cover(c,U.map(v,m),239,y+7,40,29,5)
    c:label(295,y,181,43,m.map,16)
    c:label(479,y,86,43,code(v,m),14,"dim")
    U.outcome(c,576,y+9,m)
    right(c,671,y,109,43,v.digits(m.killingBlows).." KB",15,"sub")
    right(c,788,y,127,43,v.honorText(m).." honor",16)
    right(c,921,y,98,43,v.digits(m.rp).." RP",15,"accent")
    right(c,1027,y,94,43,v.clock(m.duration),15,"sub")
    right(c,1124,y,123,43,v.stamp(m.ended),15,"dim")
    c:hit(236,y,1024,43,open,hint(v,m))
    save(c,v,1267,y+6,m)
end

local function filtered(v)
    local query,view=v.query:lower(),v.view
    local order=view.sort or 1
    if not view.saved and order==1 and query=="" then return v.matches end
    local rows={}
    for _,m in ipairs(v.matches) do
        if not view.saved or m.bookmarked then
            local outcome=m.result=="Win" and "win victory" or m.result=="Loss" and "loss defeat" or m.result or "partial"
            if query=="" or (code(v,m).." "..m.map.." "..outcome.." "..v.stamp(m.ended)):lower():find(query,1,true) then
                rows[#rows+1]=m
            end
        end
    end
    if order>1 then
        table.sort(rows,function(a,b)
            if order==2 then return a.ended<b.ended end
            local x,y=a.duration,b.duration
            if order==4 then x,y=a.honorGained or a.matchHonor,b.honorGained or b.matchHonor end
            if x==y then return a.ended>b.ended end
            return (x or -1)>(y or -1)
        end)
    end
    return rows
end

local function open(v,rows,i)
    return function()
        -- Keep just references for report navigation, including cross-map
        -- results from a filtered collection. Back restores the library.
        v.match(rows[i],v.focus,{sequence=rows,at=i,saved=v.view.saved})
    end
end
local function covers(c,v,rows)
    local a,b=U.slice(c,v,"covers",rows,8)
    for i=a,b do
        local m=rows[i]
        local x,y=236+(i-a)%4*270,152+floor((i-a)/4)*278
        local e=U.map(v,m)
        frame(c,x,y,254,262)
        cover(c,e,x+1,y+1,252,151,9)
        c:label(x+14,y+160,188,30,m.map,18)
        save(c,v,x+211,y+160,m)
        c:label(x+14,y+191,133,23,v.stamp(m.ended),14,"dim")
        right(c,x+151,y+191,87,23,code(v,m),14,"dim")
        U.outcome(c,x+13,y+223,m)
        right(c,x+91,y+222,148,27,v.honorText(m)..(c.palette.shade and " honor  •  " or " honor    •    ")..v.clock(m.duration),15,"sub")
        local fn=open(v,rows,i)
        c:hit(x,y,254,157,fn,hint(v,m))
        c:hit(x,y+157,208,37,fn,hint(v,m))
        c:hit(x,y+194,254,68,fn,hint(v,m))
    end
end
local function list(c,v,rows)
    local a,b=U.slice(c,v,"list",rows,12)
    c:rect(236,151,1064,36,"nav")
    c:label(249,151,208,36,"Battleground",14,"dim")
    c:label(479,151,89,36,"ID",14,"dim")
    c:label(590,151,94,36,"Result",14,"dim")
    for _,col in ipairs({{780,"Final blows"},{915,"Honor"},{1019,"RP"},{1121,"Duration"},{1247,"Played"}}) do
        right(c,col[1]-86,151,86,36,col[2],14,"dim")
    end
    for i=a,b do U.row(c,v,187+(i-a)*43,rows[i],open(v,rows,i)) end
end

-- Map columns are independent. In a single battleground view, regroup
-- by outcome instead so the other three columns never sit unused.
local function board(c,v,rows)
    local groups,index={},{}
    local function group(name,key,e)
        local lane={name=name,rows={},map=e}
        groups[#groups+1],index[key]=lane,lane
    end
    if v.focus then
        group("Victories","Win"); group("Defeats","Loss"); group("Other","Other")
    else
        for _,e in ipairs(v.maps) do group(e.name,e.name,e) end
    end
    for _,m in ipairs(rows) do
        local g
        if v.focus then g=index[m.result] or index.Other else g=index[m.map] end
        if g then g.rows[#g.rows+1]=m end
    end
    local step=1080/#groups
    local w=step-16
    local view=v.view
    local filter=table.concat({v.period,v.result,v.focus and v.focus.scene or "",v.query,view.sort or 1},"/")
    if filter~=view.filter then view.filter,view.offsets=filter,{} end
    local offsets=view.offsets
    local function turn(i,delta)
        local last=max(0,math.ceil(#groups[i].rows/4)-1)
        offsets[i]=min(last,max(0,(offsets[i] or 0)+delta))
    end
    v.wheel(function(delta)
        for i=1,#groups do turn(i,delta>0 and -1 or 1) end
        v.refresh()
    end)
    c:rect(208,136,1120,574,"nav",-8)
    for i,g in ipairs(groups) do
        local x=236+(i-1)*step
        local n=#g.rows
        turn(i,0)
        local a=offsets[i]*4+1
        local b=min(a+3,n)
        if g.map then
            cover(c,g.map,x,155,32,28,5,"nav")
            c:hit(x,146,w,44,function() v.map(g.map) end,"Open map")
        end
        c:label(x+(g.map and 42 or 0),146,w-84,45,g.name,17)
        right(c,x+w-41,146,40,45,n,15,"dim")
        for j=a,b do
            local m,y=g.rows[j],196+(j-a)*115
            frame(c,x,y,w,104)
            c:label(x+14,y+8,w-158,25,code(v,m),15,"dim")
            right(c,x+w-139,y+8,92,25,v.stamp(m.ended),13,"dim")
            save(c,v,x+w-38,y+6,m)
            c:label(x+14,y+35,w-101,28,v.honorText(m).." honor",20)
            right(c,x+w-85,y+35,71,28,v.digits(m.rp).." RP",16,"accent")
            U.outcome(c,x+13,y+68,m)
            right(c,x+91,y+67,w-105,27,v.digits(m.killingBlows).." KB     •     "..v.clock(m.duration),14,"sub")
            local fn=open(v,g.rows,j)
            c:hit(x,y,w-40,36,fn,hint(v,m))
            c:hit(x,y+36,w,68,fn,hint(v,m))
        end
        if n==0 then mid(c,x,211,w,64,"No matches",16,"dim") end
        U.pager(c,x+w-183,662,n,a,b,
            a>1 and function() turn(i,-1); v.refresh() end,
            b<n and function() turn(i,1); v.refresh() end)
    end
end

function pages.history(c,v)
    local view=v.view
    local mode=view.mode or 1
    tabs(c,236,84,245,{"Covers","List","Board"},mode,function(i) view.mode=i; v.refresh() end)
    tabs(c,508,84,227,v.results,v.result,v.setResult)
    local idx=0
    for i,e in ipairs(v.maps) do if e==v.focus then idx=i end end
    button(c,762,84,208,v.focus and v.focus.name or "All battlegrounds",function(b)
        v.filterMap(v.maps[(idx+(b=="RightButton" and -1 or 1))%(#v.maps+1)])
    end,false,"Click for next map • Right-click for previous")
    local orders={"Newest first","Oldest first","Longest first","Highest honor"}
    button(c,982,84,155,orders[view.sort or 1],function(b)
        view.sort=1+((view.sort or 1)-1+(b=="RightButton" and -1 or 1))%#orders
        v.resetPages()
    end,false,"Click to change sort order • Right-click to go back")
    button(c,1149,84,151,"Reset filters",function() v.history(nil,{saved=view.saved,mode=mode}) end)
    rule(c,208,135,1120)
    local rows=filtered(v)
    if #rows==0 then
        U.empty(c,236,342,1064,view.saved and "No bookmarks in this view" or "No matches in this view",
            view.saved and "Use the bookmark beside any match to save it." or "Try another search, period or result.")
    else
        local draw=({covers,list,board})[mode]
        draw(c,v,rows)
    end
    rule(c,208,710,1120)
    button(c,236,726,148,"Export CSV",function() v.run("export") end,false,"Export all recorded matches")
    c:label(404,721,669,40,#rows.." matching   /   "..v.periods[v.period].."     •     "..(mode==3 and "Scroll to page all columns" or "Select a match for the full report"),15,"dim")
end

local function roster(c,v)
    tabs(c,238,285,300,v.teams,v.team,v.setTeam)
    local a,b,prev,more=v.slice("roster",v.roster,10)
    U.pager(c,790,287,#v.roster,a,b,prev,more)
    local function row(y,r)
        c:label(248,y,194,33,r and r.name or "Player",15,r and (r.faction==1 and "blue" or "red") or "dim")
        for i,key in ipairs({"killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained"}) do
            local label=({"KB","HK","Deaths","Damage","Healing","Honor"})[i]
            right(c,444+(i-1)*87,y,82,33,r and v.digits(r[key]) or label,15,r and "text" or "dim")
        end
    end
    row(338)
    for i=a,b do
        local y,r=372+(i-a)*36,v.roster[i]
        rule(c,236,y,738)
        row(y,r)
        c:hit(236,y,738,36,nil,r.tip)
    end
    if #v.roster==0 then mid(c,236,436,738,60,"No scoreboard saved for this team",18,"dim") end
end
function pages.match(c,v)
    local m=v.m
    if not m then return U.empty(c,236,352,1064,"No report selected","Open a battle from the library.") end
    local view=v.view
    local e=U.map(v,m)
    local seq=view.sequence or v.matches
    local at=view.at
    if not at then for i,r in ipairs(seq) do if m==r then at=i; break end end end
    local function jump(delta)
        local i=at and at+delta
        if not i or not seq[i] then return end
        return function() v.match(seq[i],v.focus,{sequence=seq,at=i,tab=view.tab,saved=view.saved}) end
    end
    cover(c,e,236,90,160,103,10)
    c:label(421,91,456,46,m.map,29)
    c:label(422,142,517,32,code(v,m).."     /     "..v.stamp(m.ended).."     /     "..v.clock(m.duration).." elapsed",16,"dim")
    U.outcome(c,890,110,m)
    tabs(c,236,219,480,{"Scoreboard","Timeline","Equipment"},view.tab or 1,function(i) view.tab=i; v.refresh() end)
    icon(c,893,220,"Left",jump(-1),"Previous match")
    icon(c,939,220,"Right",jump(1),"Next match")
    rule(c,236,267,737)
    if view.tab==2 then
        local a,b,prev,more=v.slice("events",v.timeline,10)
        U.pager(c,790,287,#v.timeline,a,b,prev,more)
        for i=a,b do
            local r,y=v.timeline[i],334+(i-a)*40
            c:label(248,y,88,39,r.when,16,"accent")
            c:label(344,y,624,39,r.text,16)
            rule(c,236,y+39,737)
            c:hit(236,y,736,39,nil,r.text)
        end
        if b<a then mid(c,236,431,737,50,"No events recorded",18,"dim") end
    elseif view.tab==3 then
        c:label(238,291,723,38,#v.loadout>0 and "Equipped at entry" or "No equipment saved",19)
        for i,id in ipairs(v.loadout) do c:item(245+(i-1)%7*105,360+floor((i-1)/7)*111,83,id) end
    else roster(c,v) end
    frame(c,996,89,304,653,"faint")
    c:label(1016,107,180,35,"Properties",20)
    save(c,v,1249,109,m)
    local fields={{"Result",m.result},{"Duration",v.clock(m.duration)},{"Queue",v.clock(m.wait)},
        {"Final blows",m.killingBlows},{"Honor kills",m.honorableKills},{"Deaths",m.deaths},
        {"Damage",m.damageDone},{"Healing",m.healingDone},{"Honor",v.honorText(m)},{"Rank points",m.rp},{"Reputation",m.repGained}}
    for i,p in ipairs(fields) do
        local y=161+(i-1)*38
        if i==4 or i==9 then rule(c,1016,y,261) end
        c:label(1016,y,129,38,p[1],15,"dim")
        right(c,1147,y,130,38,type(p[2])=="number" and v.digits(p[2]) or p[2],16,i==9 and "accent" or "text")
    end
    c:label(1016,586,261,27,"Hover for rewards and objectives",14,"dim")
    c:hit(1011,154,274,463,nil,v.matchTip)
    button(c,1016,632,262,"Map details",function() v.map(e) end)
    button(c,1016,682,262,"Back to previous view",v.back,true)
end
