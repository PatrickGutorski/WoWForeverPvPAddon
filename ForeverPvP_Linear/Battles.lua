local _,D=...
local ui,pages=D.ui,D.pages
local text,right,mid=ui.text,ui.right,ui.mid
local button,icon,line=ui.button,ui.icon,ui.line
local X,W=ui.X,ui.W

-- References stay in the shared history. Numbers are positions in the
-- character's complete log, so a period or outcome filter keeps the same ID.
local source,number,scenes
local function index(v)
    if source==v.s then return end
    source,number,scenes=v.s,{},{}
    for _,m in ipairs(v.maps) do scenes[m.name]=m.scene end
    for i,m in ipairs(v.s.matches) do number[m]=v.matchCount+1-i end
end
local function code(m)
    local art=ui.maps[scenes[m.map]]
    return (art and art[2] or "BG").."-"..(number[m] or "—")
end
local function tip(v,m)
    return m.map.."  •  "..v.stamp(m.ended).."|n"..v.clock(m.wait).." queue    "..v.clock(m.duration).." elapsed"
        .."|n"..v.honorText(m).." honor    "..v.digits(m.rp).." RP|nOpen battle report"
end
local function viewSwitch(c,v,board)
    ui.outline(c,1022,17,166,31,"faint")
    for i,t in ipairs({"List","Board"}) do
        local x=1024+81*(i-1)
        local on=(i==2)==board
        if on then ui.outline(c,x,19,81,27) end
        local color=on and "text" or "dim"
        for j=0,2 do
            if i==1 then c:rect(x+11,27+j*4,13,2,color,0)
            else c:rect(x+11+j*5,26,3,12-j*2,color,0) end
        end
        text(c,x+31,19,49,27,t,14,color)
        c:hit(x,19,81,27,function() v.view.mode=t; v.refresh() end)
    end
end
local function ticket(c,v,x,y,m,map)
    c:card(x,y+2,236,114,"ECEEF3",-5)
    ui.outline(c,x,y,236,114)
    ui.status(c,x+20,y+21,m.result)
    text(c,x+35,y+7,80,28,code(m),14,"dim")
    right(c,x+116,y+7,105,28,v.stamp(m.ended),13,"dim")
    text(c,x+14,y+35,108,32,v.honorText(m).." honor",19)
    right(c,x+122,y+35,99,32,v.digits(m.rp).." RP",16,"accent")
    local win,loss=m.result=="Win",m.result=="Loss"
    c:card(x+13,y+77,62,23,win and "E4F5EF" or loss and "FCE9EA" or "raised",-1)
    mid(c,x+14,y+77,60,23,m.result or "Unknown",13,win and "mint" or loss and "red" or "dim")
    text(c,x+84,y+77,63,23,v.digits(m.killingBlows).." KB",13,"sub")
    c:icon("Clock",x+159,y+82,13,"dim")
    right(c,x+174,y+77,47,23,v.clock(m.duration),13)
    c:hit(x,y,236,114,function() v.match(m,map) end,tip(v,m))
end
-- Each column or result group has arrows of its own. A wheel step updates
-- every scrollable group together and redraws only once.
local function lanes(v)
    local state=v.view
    if state.range~=v.period or state.result~=v.result then
        state.range,state.result,state.offsets=v.period,v.result,{}
    end
    local offsets,limits=state.offsets,{}
    v.wheel(function(delta)
        for key,last in pairs(limits) do
            offsets[key]=math.max(0,math.min(last,offsets[key]+(delta>0 and -1 or 1)))
        end
        v.refresh()
    end)
    return function(key,n,capacity)
        local last=math.max(0,math.ceil(n/capacity)-1)
        local current=math.min(offsets[key] or 0,last)
        limits[key],offsets[key]=last,current
        local function step(i)
            return function() offsets[key]=current+i; v.refresh() end
        end
        return current*capacity+1,math.min(n,(current+1)*capacity),
            current>0 and step(-1) or nil,current<last and step(1) or nil
    end
end
local function board(c,v)
    local page=lanes(v)
    c:rect(220,110,1019,548,"F6F7F9",-6)
    for i,map in ipairs(v.maps) do
        local x=X+(i-1)*248
        local rows=map.summary.matches
        if v.result~=1 then
            local filtered={}
            for _,m in ipairs(rows) do
                if m.result==(v.result==2 and "Win" or "Loss") then filtered[#filtered+1]=m end
            end
            rows=filtered
        end
        ui.mapIcon(c,x+4,126,map)
        text(c,x+34,117,166,40,map.name,16)
        right(c,x+201,117,27,40,#rows,14,"dim")
        c:hit(x,115,236,44,function() v.map(map) end,"Open "..map.name)
        local a,b,back,more=page("column"..i,#rows,4)
        for j=a,b do ticket(c,v,x,163+(j-a)*123,rows[j],map) end
        if #rows==0 then
            ui.outline(c,x,163,236,88,"faint")
            mid(c,x+4,174,228,27,"No matches",15,"dim")
            mid(c,x+4,201,228,28,"Check the period or result",13,"dim")
        end
        text(c,x+4,670,56,30,map.summary.rate.." won",14,"sub")
        if #rows>4 then ui.pager(c,x+61,671,#rows,a,b,back,more)
        else right(c,x+84,670,145,30,map.queue.." avg. queue",14,"dim") end
    end
    line(c,220,658,1019)
end

local columns={
    {"Duration",304,93},{"Queue",405,93},{"KB",506,85},
    {"Honor",599,107},{"RP",714,109},{"Played",831,141},
}
local function matchRow(c,v,y,m)
    text(c,X+4,y,75,39,code(m),14,"dim")
    local art=ui.maps[scenes[m.map]]
    if art then c:icon(art[1],X+79,y+12,15,art[3]) end
    text(c,X+106,y,195,39,m.map,16)
    local values={v.clock(m.duration),v.clock(m.wait),v.digits(m.killingBlows),
        v.honorText(m),v.digits(m.rp),v.stamp(m.ended)}
    for k,col in ipairs(columns) do
        right(c,X+col[2],y,col[3],39,values[k],15,k==4 and "text" or k==5 and "accent" or "sub")
    end
    line(c,X,y+38,W)
    c:hit(X,y,W,39,function() v.match(m) end,tip(v,m))
end
local function list(c,v)
    local page=lanes(v)
    local folded=v.view.folded or {}
    v.view.folded=folded
    local groups={{"Won","Win",{}},{"Lost","Loss",{}},{"Other","Partial",{}}}
    for _,m in ipairs(v.matches) do
        local g=groups[m.result=="Win" and 1 or m.result=="Loss" and 2 or 3]
        table.insert(g[3],m)
    end
    -- Share the available height evenly, giving spare rows to larger groups.
    local remaining=546
    for _,g in ipairs(groups) do
        g.capacity=0
        if #g[3]>0 then remaining=remaining-34 end
    end
    while remaining>=39 do
        local before=remaining
        for i,g in ipairs(groups) do
            if remaining>=39 and not folded[i] and #g[3]>g.capacity then
                g.capacity=g.capacity+1
                remaining=remaining-39
            end
        end
        if before==remaining then break end
    end
    local y=113
    for i,g in ipairs(groups) do
        local count=#g[3]
        if count>0 then
            c:rect(220,y,1019,34,"raised",-2)
            c:icon(folded[i] and "Plus" or "Minus",X+3,y+10,14,"dim")
            ui.status(c,X+39,y+17,g[2])
            text(c,X+56,y,63,34,g[1],15)
            c:hit(220,y,141,34,function() folded[i]=not folded[i]; v.refresh() end,folded[i] and "Expand" or "Collapse")
            if folded[i] then
                text(c,X+125,y,134,34,count.." hidden",14,"dim")
                y=y+34
            else
                local a,b,prev,more=page(g[1]..g.capacity,count,g.capacity)
                ui.pager(c,X+122,y+3,count,a,b,prev,more)
                for _,col in ipairs(columns) do right(c,X+col[2],y,col[3],34,col[1],13,"dim") end
                y=y+34
                for j=a,b do matchRow(c,v,y,g[3][j]); y=y+39 end
            end
        end
    end
    text(c,X,670,684,30,"Select a battle for its scoreboard, gear and timeline.",14,"dim")
    right(c,949,670,269,30,#v.matches.." matching battles",14,"dim")
end

local function battles(c,v)
    index(v)
    local asBoard=not v.focus and (v.view.mode or (v.page=="home" and "Board" or "List"))=="Board"
    ui.header(c,v.focus and v.focus.name.."   /   Battles" or "My battles")
    if v.focus then button(c,1025,17,158,"All battlegrounds",function() v.history(nil) end,false,nil,"Maps")
    else viewSwitch(c,v,asBoard) end
    ui.tabs(c,X,68,263,{"All battles","Wins","Losses"},v.result,v.setResult)
    ui.period(c,v)
    ui.divider(c)
    if #v.matches==0 then
        local first=v.matchCount==0
        local explanation=first and "Completed battlegrounds will appear here with their results and rewards."
            or v.focus and "Try another battleground or check the selected period and result."
            or "Check the selected period and result or return to all recorded battles."
        if v.focus then ui.mapIcon(c,718,281,v.focus) else ui.logo(c,718,281) end
        ui.empty(c,X,319,W,first and "No recorded battles yet" or "No battles in this view",explanation)
        button(c,536,410,179,"View progress",function() v.go("progress") end,false,nil,"Ranks")
        if first then
            button(c,733,410,179,"Weekly quests",function() v.go("quests") end,true,nil,"Field")
        else
            button(c,733,410,179,"All battles",function()
                v.setPeriod(5)
                v.go("home")
            end,true)
        end
        return
    end
    if asBoard then board(c,v) else list(c,v) end
end
pages.home,pages.history=battles,battles

local function properties(c,v,m)
    c:rect(944,57,1,651,"edge",-1)
    text(c,968,79,240,30,"Properties",17)
    local fields={
        {"Outcome",m.result},{"Battleground",m.map},{"Played",v.stamp(m.ended)},{"Duration",v.clock(m.duration)},
        {"Queue",v.clock(m.wait)},{"Final blows",m.killingBlows},{"Honorable kills",m.honorableKills},{"Deaths",m.deaths},
        {"Damage",v.digits(m.damageDone)},{"Healing",v.digits(m.healingDone)},{"Honor",v.honorText(m)},
        {"Rank points",v.digits(m.rp)},{"Reputation",v.digits(m.repGained)}}
    for i,r in ipairs(fields) do
        local y=117+(i-1)*34
        text(c,968,y,100,34,r[1],14,"dim")
        right(c,1070,y,146,34,r[2],15,i==11 and "accent" or "text")
        if i==5 or i==10 then line(c,968,y+33,248) end
    end
    c:hit(962,116,260,445,nil,v.matchTip)
    c:icon("Honor",976,600,15,"accent")
    text(c,1003,592,210,31,"Hover for rewards and objectives",14,"dim")
    c:hit(967,592,250,31,nil,v.matchTip)
    button(c,967,638,250,"Back to previous view",v.back,false,nil,"Left")
end
function pages.match(c,v)
    index(v)
    local m=v.m
    if not m then ui.header(c,"Battle report"); ui.empty(c,X,325,W,"No battle to display","Choose another battle."); return end
    ui.header(c,"My battles    /    "..code(m))
    local older,newer
    for i,row in ipairs(v.matches) do
        if m==row then older,newer=v.matches[i+1],v.matches[i-1]; break end
    end
    icon(c,1119,18,"Left",older and function() v.match(older) end,"Older battle")
    icon(c,1154,18,"Right",newer and function() v.match(newer) end,"Newer battle")
    properties(c,v,m)
    ui.status(c,263,104,m.result)
    text(c,285,79,633,50,m.map,27)
    text(c,257,134,666,25,v.stamp(m.ended).."    /    "..(m.result or "Unknown")..(m.joinedLate and "    /    Late join" or ""),15,"dim")
    local tab=v.view.tab or 1
    ui.tabs(c,255,183,226,{"Scoreboard","Timeline"},tab,function(i) v.view.tab=i; v.refresh() end)
    if tab==1 then ui.tabs(c,637,183,274,v.teams,v.team,v.setTeam) end
    local rows=tab==1 and v.roster or v.timeline
    local a,b=ui.slice(c,v,"report"..tab,rows,9,736,574)
    local function row(y,r)
        local values=r and {r.name,r.killingBlows,r.honorableKills,r.deaths,v.digits(r.damageDone),v.digits(r.healingDone),v.digits(r.honorGained)}
            or {"Player","KB","HK","Deaths","Damage","Healing","Honor"}
        local tint=r and (r.faction==1 and "blue" or r.faction==0 and "red" or "text") or "dim"
        text(c,258,y,180,33,values[1],15,tint)
        for k=2,7 do right(c,441+(k-2)*78,y,76,33,values[k],14,r and "text" or "dim") end
    end
    if tab==1 then row(231)
    else text(c,258,231,613,33,"Time                  Event",14,"dim") end
    for i=a,b do
        local r,y=rows[i],264+(i-a)*34
        line(c,256,y,656)
        if tab==1 then row(y,r) else
            text(c,258,y,91,33,r.when,14,"dim")
            text(c,354,y,558,33,r.text,15)
        end
        c:hit(256,y,656,33,nil,r.tip or r.text)
    end
    if #rows==0 then ui.empty(c,258,349,652,tab==1 and "No scoreboard recorded" or "No events recorded","The available match details are on the right.") end
    line(c,255,613,658)
    text(c,256,621,647,27,"Entry equipment",15,"dim")
    for i,id in ipairs(v.loadout) do c:item(256+34*(i-1),654,32,id) end
    if #v.loadout==0 then text(c,256,654,647,30,"No equipment recorded",15,"sub") end
end

function pages.find(c,v)
    index(v)
    ui.header(c,"Search")
    ui.search(c,v,X,67,595,33,"Search actions, battlegrounds, results or battle IDs")
    ui.divider(c)
    local rows,q={},v.query:lower()
    local function add(label,group,image,fn)
        if (label.." "..group):lower():find(q,1,true) then rows[#rows+1]={label,group,image,fn} end
    end
    for _,a in ipairs({{"Battle board","home","Overview"},{"Match list","history","History"},{"Progress","progress","Ranks"},
        {"Compare battlegrounds","maps","Maps"},{"Weekly quests","quests","Field"},{"World PvP","world","Players"},
        {"Rewards","gear","Gear"},{"Settings","settings","Settings"},{"Interfaces","designs","Ledger"},{"Characters","characters","Characters"}}) do
        add(a[1],"Go to",a[3],function() v.go(a[2]) end)
    end
    add("Edit HUD","Layout","MoveCursor",function() v.edit(1) end)
    for _,m in ipairs(v.maps) do add(m.name,"Battleground",ui.maps[m.scene][1],function() v.map(m) end) end
    for _,m in ipairs(v.s.matches) do
        add(code(m).."    "..m.map.."    /    "..(m.result or "Unknown").."    /    "..v.stamp(m.ended),"Battle","Battle",function() v.match(m) end)
    end
    local a,b=ui.slice(c,v,"find",rows,12)
    text(c,X,669,600,33,"Searching "..v.name.."    /    "..v.periods[v.period],14,"dim")
    if #rows==0 then ui.empty(c,X,300,W,"No results","Try a battleground, a date or an action.") end
    for i=a,b do
        local r,y=rows[i],124+(i-a)*44
        c:icon(r[3],X+8,y+13,17,"dim")
        text(c,X+40,y,678,43,r[1],16)
        right(c,X+728,y,243,43,r[2],14,"dim")
        line(c,X,y+43,W)
        c:hit(X,y,W,43,r[4])
    end
end
