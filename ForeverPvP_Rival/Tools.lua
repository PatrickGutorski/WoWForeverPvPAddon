local _,D=...
local ui,pages=D.ui,D.pages
local button,mid,right,tabs=ui.button,ui.mid,ui.right,ui.tabs
local floor=math.floor

function pages.quests(c,v)
    ui.heading(c,"Quests")
    c:label(229,77,724,41,v.questSummary,18,"sub")
    button(c,1010,80,229,"Find quest giver",v.questMap,true,"Wizzik Dustfizz • 51.8, 27.2")
    for i,q in ipairs(v.quests) do
        local y=136+(i-1)*61
        c:card(24,y,1216,55,q.current and "active" or "card")
        c:label(46,y,119,55,"Week "..q.week,17,q.current and "text" or "dim")
        c:label(172,y,606,55,q.title,18)
        c:label(790,y,260,55,q.status,17,q.color)
        right(c,1054,y,161,55,q.reward,18,"gold")
        c:hit(24,y,1216,55,v.questMap,q.title.."|n"..q.status.."|nFind quest giver")
    end
end
function pages.gear(c,v)
    ui.heading(c,"Gear")
    local keys={"ranks","honor","sets","maps","favorites"}
    local active
    for i,k in ipairs(keys) do if v.scope==k then active=i end end
    tabs(c,225,80,565,{"Rank","Honor","Epic sets","Faction","Saved"},active,function(i) v.rewards(keys[i]) end)
    ui.search(c,v,807,79,246,"Item name or ID")
    local a,b=ui.rows(c,v,"gear",v.items,7)
    c:card(24,139,257,609)
    c:label(44,150,124,36,"Filters",20)
    button(c,174,151,90,"Reset",v.resetFilters)
    for i,f in ipairs(v.filters) do
        local y=199+(i-1)*67
        c:rect(43,y,220,1,"track")
        c:label(43,y+4,209,24,f.label,14,"dim")
        c:label(43,y+28,192,33,f.value,17)
        c:icon("Right",248,y+34,12,"dim")
        c:hit(37,y,229,66,f.change,f.tip)
    end
    c:label(306,137,905,47,v.favoriteCost,18,"blue")
    c:hit(306,137,905,47,function() v.rewards("favorites") end,v.favoriteTip)
    for i=a,b do
        local item,y=v.items[i],190+(i-a)*80
        c:card(297,y,943,75)
        c:item(309,y+9,57,item.id)
        c:label(381,y+7,332,30,item.name,18)
        c:label(381,y+38,332,29,item.requirement,15,"sub")
        c:label(720,y+7,113,30,item.slot or "",15,"dim")
        c:label(720,y+38,113,29,item.gain or "",16,"mint")
        c:hit(371,y,460,75,nil,item.tip)
        c:label(836,y+7,254,30,item.price,16,"gold")
        c:label(836,y+38,254,29,item.short or "",15,"red")
        c:hit(836,y,254,75,nil,item.tip)
        for j,id in ipairs(item.components) do c:item(1091+(j-1)*35,y+21,33,id) end
        c:card(1171,y+9,55,57,item.saved and "accent" or "raised",-2)
        c:icon(item.saved and "Check" or "Plus",1189,y+28,18,"white")
        c:hit(1171,y+9,55,57,item.favorite,item.saved and "Remove from saved" or "Save item")
    end
    if a>b then mid(c,303,405,920,54,"No items match these filters",21,"dim") end
end

local function opponent(c,v,e)
    c:card(788,139,452,609)
    if not e then return mid(c,800,400,428,34,"Select an opponent",19,"dim") end
    c:art("Disc",811,164,72,72,"raised",-2)
    c:icon("ThreatTracker",830,183,34,e.color)
    c:label(904,161,310,42,e.name,26,e.color)
    c:label(904,204,310,29,e.identity,17,"sub")
    c:label(812,256,404,30,e.zone,18)
    c:label(812,287,404,28,e.when.."   •   "..e.result,16,"dim")
    c:hit(800,145,427,172,nil,e.tip)
    if e.total then
        ui.form(c,812,333,404,e.wins,e.deaths)
        c:label(812,351,403,28,e.total.." encounters      /      "..e.wins.." wins      /      "..e.deaths.." deaths",17,"sub")
    else
        c:label(812,333,404,44,e.reason or "No active mark",18,e.reason and "red" or "dim")
    end
    button(c,812,398,404,"View encounters",e.encounters,true)
    c:label(812,444,236,39,"Kill on Sight",20)
    if e.reason then button(c,1061,448,155,"Remove mark",function() e.mark(nil) end) end
    for i,r in ipairs(v.reasons) do
        local x,y=812+(i-1)%2*206,499+floor((i-1)/2)*57
        button(c,x,y,198,r,function() e.mark(r) end,e.reason==r,"Mark "..e.name.." • "..r,47)
    end
end
function pages.world(c,v)
    ui.heading(c,"Enemies")
    tabs(c,233,80,408,v.worldTabs,v.worldTab,v.world)
    ui.search(c,v,658,79,274,"Search opponents")
    local a,b=ui.rows(c,v,"enemies",v.enemies,8)
    if v.filtered then button(c,946,80,115,"Show all",function() v.world(1) end) end
    local current
    for i=a,b do
        local r=v.enemies[i]
        if r.guid==v.view.guid and (v.worldTab~=1 or v.view.at==r.at) then current=r end
    end
    current=current or v.enemies[a]
    for i=a,b do
        local e,y=v.enemies[i],139+(i-a)*77
        c:card(24,y,748,70,current==e and "win" or "card")
        c:rect(24,y+4,4,62,current==e and "victory" or e.color,-2)
        c:label(45,y+6,200,28,e.name,18,e.color)
        c:label(45,y+35,200,27,e.identity,15,"dim")
        c:label(249,y+6,300,28,e.zone,17)
        c:label(249,y+35,300,27,e.when,15,"dim")
        right(c,556,y+6,193,28,e.total and e.total.." encounters" or e.result,17)
        right(c,556,y+35,193,27,e.reason or "",15,"red")
        c:hit(24,y,748,70,function() v.view.guid,v.view.at=e.guid,e.at; v.refresh() end,e.tip)
    end
    if a>b then mid(c,24,380,745,54,"No opponents found",20,"dim") end
    opponent(c,v,current)
end
function pages.settings(c,v)
    ui.heading(c,"Settings")
    c:label(231,78,739,39,"Click a value to change it. Right-click cycles backward.",17,"dim")
    local a,b=ui.rows(c,v,"options",v.options,9)
    c:card(24,139,271,609)
    for i,g in ipairs(v.groups) do
        local y=156+(i-1)*59
        if i==v.group then c:card(39,y,241,50,"active") end
        c:icon(g.icon,56,y+16,18,i==v.group and "text" or "dim")
        c:label(88,y,186,50,g.title,18,i==v.group and "text" or "sub")
        c:hit(39,y,241,50,function() v.settings(i) end)
    end
    button(c,39,676,241,"Edit HUD",function() v.edit(v.group==2 and 2 or v.group==4 and 3 or 1) end,true,nil,46)
    for i=a,b do
        local r,y=v.options[i],139+(i-a)*68
        c:card(312,y,928,62)
        c:label(330,y+4,577,28,r.label,17)
        c:label(330,y+32,577,26,r.detail,15,"dim")
        c:hit(312,y,600,62,r.change,r.detail)
        button(c,923,y+14,r.play and 241 or 299,r.value,r.change,r.on,r.detail)
        if r.play then ui.icon(c,1181,y+14,"Play",r.play,"Play sample") end
    end
end
local function options(c,v,players)
    ui.heading(c,players and "Characters" or "Interfaces")
    local rows=players and v.characters or v.designs
    local a,b=ui.rows(c,v,"choices",rows,12)
    for i=a,b do
        local e=rows[i]
        local x,y=24+(i-a)%2*617,139+floor((i-a)/2)*103
        local on=e.selected or e.active
        c:card(x,y,598,94,on and "active" or "card")
        c:icon(e.icon or "Characters",x+24,y+32,30,players and (e.team==1 and "blue" or "red") or "text")
        c:label(x+78,y+13,437,37,players and e.name or e.title,22)
        c:label(x+78,y+51,437,29,players and (on and "Viewing profile" or "Switch character") or e.caption,16,"sub")
        c:icon(on and "Check" or "Right",x+551,y+37,19,"sub")
        c:hit(x,y,598,94,e.choose)
    end
end
function pages.characters(c,v) options(c,v,true) end
function pages.designs(c,v) options(c,v,false) end
