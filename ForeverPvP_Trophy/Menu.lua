local _,D=...
local U,pages=D.ui,D.pages
local button,right=U.button,U.right
local floor=math.floor

function pages.quests(c,v)
    U.title(c,"Weekly quests")
    c:label(66,151,750,31,v.questSummary,18,"blue")
    button(c,1063,111,233,"Find quest giver",v.questMap,true)
    for i,r in ipairs(v.quests) do
        local y=206+(i-1)*53
        if r.current then U.pill(c,64,y,1232,49,"active",-2) end
        c:art("Disc",77,y+7,35,35,r.current and "white" or "raised",-1)
        U.center(c,77,y+7,35,35,r.week,17,r.current and "bg" or "sub")
        c:label(138,y,656,49,r.title,18)
        c:label(807,y,300,49,r.status,17,r.color)
        right(c,1110,y,165,49,r.reward,17,"gold")
        c:hit(64,y,1232,49,v.questMap,r.title.."|n"..r.status.."|nFind quest giver")
    end
end
function pages.gear(c,v)
    U.title(c,"Armory")
    U.search(c,v,762,103,299,"Item or ID")
    local a,b=U.slice(c,v,v.items,6)
    U.tabs(c,64,166,738,{"Ranks","Honor","Epic sets","Faction","Saved"},
        ({ranks=1,honor=2,sets=3,maps=4,favorites=5})[v.scope],
        function(i) v.rewards(({"ranks","honor","sets","maps","favorites"})[i]) end)
    right(c,810,166,483,38,v.favoriteCost,17,"blue")
    c:hit(815,166,481,38,function() v.rewards("favorites") end,v.favoriteTip)
    for i,f in ipairs(v.filters) do
        local y=231+(i-1)*57
        c:label(67,y,240,21,f.label,14,"dim")
        c:label(67,y+21,223,29,f.value,18)
        c:icon("Right",292,y+25,14,"sub")
        c:hit(64,y,251,53,f.change,f.tip)
    end
    button(c,65,694,249,"Clear filters",v.resetFilters)
    if a>b then U.center(c,342,440,927,47,"No matching items",21,"sub") end
    for i=a,b do
        local y,e=233+(i-a)*84,v.items[i]
        c:rect(345,y,951,1,"track",-2,.56)
        c:item(354,y+12,61,e.id)
        c:label(435,y+6,375,28,e.name,18)
        c:label(435,y+34,375,21,e.requirement,15,"sub")
        c:label(435,y+55,375,23,(e.slot or "").."    "..(e.gain or ""),15,e.gain and "mint" or "dim")
        c:hit(426,y+1,388,81,nil,e.tip)
        c:label(823,y+7,374,24,e.price,17,"gold")
        c:label(823,y+31,374,21,e.short or "",15,"red")
        c:hit(818,y+1,381,51,nil,e.tip)
        for j,id in ipairs(e.components) do c:item(823+(j-1)*34,y+53,27,id) end
        c:art("Disc",1225,y+22,38,38,e.saved and "white" or "raised",-1)
        U.icon(c,1225,y+22,e.saved and "Check" or "Plus",e.favorite,e.saved and "Remove from saved" or "Save item",e.saved and "bg" or "white")
    end
end

local function mark(c,v,e)
    U.title(c,e.name)
    c:label(66,159,1138,34,e.identity.."   •   "..e.zone,19,"sub")
    c:label(66,219,982,42,"Mark for Kill on Sight",25)
    local function choose(reason) v.view.mark=nil; e.mark(reason) end
    for i,r in ipairs(v.reasons) do
        button(c,65+(i-1)%2*479,290+floor((i-1)/2)*73,454,r,function() choose(r) end,e.reason==r,nil,52)
    end
    if e.reason then button(c,65,651,220,"Remove mark",function() choose(nil) end) end
    button(c,1068,105,227,"Cancel",function() v.view.mark=nil; v.refresh() end)
end
function pages.world(c,v)
    if v.view.mark then
        for _,e in ipairs(v.enemies) do if e.guid==v.view.mark then return mark(c,v,e) end end
        v.view.mark=nil
    end
    U.title(c,"World PvP")
    U.search(c,v,764,103,280,"Player name")
    local a,b=U.slice(c,v,v.enemies,7)
    U.tabs(c,64,169,518,v.worldTabs,v.worldTab,v.world)
    if v.filtered then button(c,1072,169,224,"All players",function() v.world(1) end) end
    if a>b then U.center(c,64,437,1232,45,"No players found",22,"dim") end
    for i=a,b do
        local e,y=v.enemies[i],236+(i-a)*71
        c:rect(66,y,1228,1,"track",-2,.6)
        c:art("Disc",73,y+13,45,45,"raised",-2)
        c:icon("Players",85,y+25,21,e.color)
        c:label(139,y+7,236,30,e.name,19,e.reason and "red" or "text")
        c:label(139,y+38,236,23,e.identity,15,"dim")
        c:label(383,y+7,373,30,e.zone,18)
        c:label(383,y+38,373,23,e.when,15,"dim")
        c:label(764,y+7,330,30,e.total and e.total.." fights    "..e.wins.." wins    "..e.deaths.." deaths" or e.result,17)
        c:label(764,y+38,330,23,e.reason or "",16,"red")
        c:hit(65,y,1029,69,e.encounters,e.tip.."|nShow encounters")
        button(c,1104,y+15,192,e.reason and "Change mark" or "Mark player",function() v.view.mark=e.guid; v.refresh() end)
    end
end
function pages.settings(c,v)
    U.title(c,"Settings")
    local a,b=U.slice(c,v,v.options,7)
    button(c,870,104,197,"Edit HUD",function() v.edit(v.group==2 and 2 or v.group==4 and 3 or 1) end,true)
    local names={}
    for i,g in ipairs(v.groups) do names[i]=g.title end
    U.tabs(c,64,169,1232,names,v.group,v.settings)
    for i=a,b do
        local r,y=v.options[i],237+(i-a)*70
        c:rect(65,y,1230,1,"track",-2,.56)
        c:label(80,y+7,849,27,r.label,19)
        c:label(80,y+36,849,24,r.detail,16,"dim")
        c:hit(65,y,873,68,r.change,r.detail)
        button(c,950,y+15,279,r.value,r.change,r.on,r.detail.."|nRight-click to cycle back")
        if r.play then U.icon(c,1246,y+16,"Play",r.play,"Play sample") end
    end
end
local function selection(c,v,profiles)
    U.title(c,profiles and "Characters" or "Interfaces")
    local list=profiles and v.characters or v.designs
    local a,b=U.slice(c,v,list,12)
    for i=a,b do
        local p=list[i]
        local x,y=64+(i-a)%4*312,185+floor((i-a)/4)*179
        local on=p.active or p.selected
        c:art("Disc",x+98,y,91,91,on and "white" or "raised",-2)
        c:icon(p.icon or "Characters",x+122,y+24,43,on and "bg" or profiles and p.team==0 and "red" or "blue")
        if on then c:art("Disc",x+162,y+63,29,29,"active",-1); c:icon("Check",x+169,y+70,15,"text") end
        U.center(c,x,y+98,287,32,profiles and p.name or p.title,21)
        U.center(c,x,y+131,287,24,profiles and (on and "Viewing profile" or "Switch character") or p.caption,16,"sub")
        c:hit(x,y,287,155,p.choose)
    end
end
function pages.characters(c,v) selection(c,v,true) end
function pages.designs(c,v) selection(c,v,false) end
