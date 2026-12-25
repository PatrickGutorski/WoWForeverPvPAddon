local addon,D=...
D.title,D.caption,D.icon="Linear","Light battle board","Overview"
D.width,D.height=1248,728
D.light=true
D.font="Fonts\\ARIALN.TTF"
D.palette={
    bg="F5F6F8",nav="F0F1F4",card="FFFFFF",raised="F4F5F7",hover="EBEBF2",track="E2E4E9",
    text="20232B",sub="494F5C",dim="636A79",active="E8E9FC",dark="303440",gold="8B5805",
    mint="167554",red="B63442",blue="285AB1",violet="5544B3",timerGold="825205",
    accent="5454CF",edge="DFE1E7",rule="E9EBF0",faint="F8F9FB",purple="EDEDFE",
}
local floor,min,max=math.floor,math.min,math.max
local ui,pages={},{}
D.ui,D.pages=ui,pages
local X,W=240,980
ui.X,ui.W=X,W
ui.maps={
    Frost={"Tower","AV","5269C3","E5EAFB"},Basin={"Mill","AB","A45C2B","FBECDE"},
    Pines={"Season","WG","16856E","DCF4EB"},Isles={"Ship","DI","8354B7","F1E6FA"},
}
function ui.text(c,x,y,w,h,t,size,color,align)
    return c:label(x,y,w,h,t,size or 15,color or "text",align)
end
function ui.mid(c,x,y,w,h,t,size,color)
    return ui.text(c,x,y,w,h,t,size,color,"CENTER")
end
function ui.right(c,x,y,w,h,t,size,color)
    return ui.text(c,x,y,w,h,t,size or 14,color or "sub","RIGHT")
end
function ui.line(c,x,y,w)
    c:rect(x,y,w,1,"rule",-2)
end
function ui.outline(c,x,y,w,h,fill,border,z)
    z=z or -4
    c:card(x,y,w,h,border or "edge",z)
    c:card(x+1,y+1,w-2,h-2,fill or "white",z+1)
end
function ui.dot(c,x,y,r,tint)
    c:art("Disc",x-r,y-r,2*r,2*r,tint,2)
end
function ui.meter(c,x,y,w,pct,tint)
    c:rect(x,y,w,4,"track",-2)
    if pct and pct>0 then c:rect(x,y,max(1,w*min(1,pct)),4,tint or "accent",-1) end
end
function ui.icon(c,x,y,icon,fn,tip)
    c:icon(icon,x+7,y+7,14,fn and "sub" or "B4B7C2")
    if fn then c:hit(x,y,28,28,fn,tip) end
end
function ui.button(c,x,y,w,t,fn,primary,tip,icon)
    if primary then c:card(x,y,w,30,"accent",-2)
    else ui.outline(c,x,y,w,30) end
    local tint=primary and "white" or fn and "text" or "dim"
    if icon then c:icon(icon,x+10,y+8,14,tint) end
    local pad=icon and 20 or 0
    ui.mid(c,x+pad+2,y,w-pad-4,30,t,14,tint)
    if fn or tip then c:hit(x,y,w,30,fn,tip) end
end
function ui.tabs(c,x,y,w,entries,selected,change)
    for i,t in ipairs(entries) do
        local a,b=floor(w*(i-1)/#entries),floor(w*i/#entries)
        if i==selected then c:card(x+a,y,b-a-3,30,"hover",-2) end
        ui.mid(c,x+a+1,y,b-a-5,30,t,14,i==selected and "text" or "dim")
        c:hit(x+a,y,b-a-3,30,function() change(i) end)
    end
end
function ui.pager(c,x,y,total,a,b,prev,nextPage)
    ui.right(c,x,y,112,28,total>0 and a.." – "..b.."  of  "..total or "0 results",14,"dim")
    ui.icon(c,x+117,y,"Left",prev,"Previous page")
    ui.icon(c,x+145,y,"Right",nextPage,"Next page")
end
function ui.slice(c,v,key,rows,n,x,y)
    local a,b,prev,nextPage=v.slice(key,rows,n)
    ui.pager(c,x or 1047,y or 672,#rows,a,b,prev,nextPage)
    return a,b
end
function ui.empty(c,x,y,w,t,hint)
    ui.mid(c,x,y,w,30,t,18)
    ui.mid(c,x,y+34,w,26,hint,15,"dim")
end
function ui.search(c,v,x,y,w,h,hint)
    ui.outline(c,x,y,w,h,"faint")
    v.search(x,y,w,h,hint)
end
function ui.period(c,v)
    ui.tabs(c,813,68,407,v.periods,v.period,v.setPeriod)
end
function ui.mapIcon(c,x,y,m)
    local art=ui.maps[m.scene]
    c:art("Tile",x,y,22,22,art[4],0)
    c:icon(art[1],x+4,y+4,14,art[3])
end
function ui.status(c,x,y,s)
    local win,loss=s=="Win",s=="Loss"
    local tint=win and "238860" or loss and "CD4D5C" or "8B91A1"
    ui.dot(c,x,y,7,tint)
    c:art(win and "Check" or loss and "Close" or "Minus",x-6,y-6,12,12,"white",3)
end
function ui.logo(c,x,y)
    c:art("Tile",x,y,24,24,"accent",-1)
    for i=0,2 do c:rect(x+5+i*2,y+6+i*5,14-i*2,2,"white",1) end
end

local text,right,icon=ui.text,ui.right,ui.icon
local function nav(c,y,label,image,fn,active,count)
    if active then c:card(10,y,198,33,"E6E7ED",-3) end
    if type(image)=="table" then ui.mapIcon(c,18,y+5,image)
    else c:icon(image,22,y+9,15,active and "text" or "dim") end
    text(c,48,y,count and 118 or 152,33,label,15,active and "text" or "sub")
    if count then right(c,166,y,32,33,count,13,"dim") end
    c:hit(10,y,198,33,fn,label)
end
local function workspace(c,v)
    local p=v.page
    ui.logo(c,17,19)
    text(c,50,12,149,38,"Forever PvP",18)
    c:hit(12,10,189,42,function() v.go("home") end,"Battle board")
    ui.outline(c,14,65,191,32)
    ui.dot(c,32,79,6,"dim")
    c:art("Disc",28,75,8,8,"white",3)
    for i=0,4 do c:rect(35+i,82+i,2,2,"dim",4) end
    text(c,50,65,149,32,"Search",15,"dim")
    c:hit(14,65,191,32,function() v.go("find") end,"Search battles and actions")
    nav(c,111,"My battles","Battle",function() v.go("home") end,
        (p=="home" or p=="history" or p=="match") and not v.focus,v.s.n)
    nav(c,146,"Progress","Ranks",function() v.go("progress") end,p=="progress")
    nav(c,181,"Weekly quests","Field",function() v.go("quests") end,p=="quests")
    nav(c,216,"World PvP","Players",function() v.world(1) end,p=="world")
    text(c,21,266,138,26,"Battlegrounds",14,"dim")
    icon(c,173,265,"Maps",function() v.map(nil) end,"Compare battlegrounds")
    for i,m in ipairs(v.maps) do
        nav(c,298+(i-1)*35,m.name,m,function() v.map(m) end,v.focus==m,m.summary.n)
    end
    text(c,21,451,164,26,"Equipment",14,"dim")
    nav(c,482,"Rewards","Gear",function() v.rewards("ranks") end,p=="gear" and v.scope~="favorites")
    nav(c,517,"Favorites","Check",function() v.rewards("favorites") end,v.scope=="favorites")
    nav(c,570,"Edit HUD","MoveCursor",function() v.edit(1) end)
    nav(c,604,"Settings","Settings",function() v.settings(1) end,p=="settings")
    nav(c,638,"Interfaces","Ledger",function() v.go("designs") end,p=="designs")
    c:rect(14,675,189,1,"edge",-1)
    ui.dot(c,32,702,15,"DCDFF6")
    c:art("Characters",21,691,22,22,"accent",3)
    text(c,55,679,129,23,v.name,15)
    text(c,55,702,135,20,(v.offline and "Saved  •  " or "").."Rank "..(v.rank or "—"),13,"dim")
    c:icon("Right",186,695,12,"dim")
    c:hit(13,678,193,48,function() v.go("characters") end,v.rankTip.."|nSwitch character")
    ui.outline(c,219,8,1021,712,"white","edge",-8)
    ui.line(c,220,56,1019)
    icon(c,230,18,"Left",v.back,"Back")
    icon(c,1200,18,"Close",v.close,"Close")
end
function ui.header(c,name,crumb)
    text(c,267,11,460,42,name,17)
    if crumb then right(c,734,11,455,42,crumb,14,"dim") end
end
function ui.divider(c)
    ui.line(c,220,109,1019)
end
function D.draw(c,v)
    workspace(c,v)
    pages[v.page](c,v)
end
