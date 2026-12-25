local _,D=...
local ui,pages=D.ui,D.pages
local mid,right,button,icon=ui.mid,ui.right,ui.button,ui.icon
local banner,shade,pager,tabs=ui.banner,ui.shade,ui.pager,ui.tabs
local floor=math.floor

local function search(c,v,x,y,w)
    c:card(x,y,w,36,"raised",-2)
    v.search(x+8,y,w-16,36)
end

function pages.quests(c,v)
    banner(c,"Basin",0,118,v.w,134,.03)
    shade(c,0,118,903,134)
    c:label(30,144,510,48,"Weekly Quests",33)
    c:label(32,192,545,29,v.questSummary,18,"sub")
    button(c,1021,182,218,"Find quest giver",v.questMap,true,"Wizzik Dustfizz • 51.8, 27.2",46)
    for i,q in ipairs(v.quests) do
        local x,y=25+floor((i-1)/5)*623,276+(i-1)%5*90
        c:rect(x,y,605,81,q.current and "active" or "card",-6)
        c:art("Disc",x+17,y+15,50,50,q.current and "accent" or "raised",-2)
        mid(c,x+17,y+15,50,50,q.week,22)
        c:label(x+82,y+9,403,34,q.title,18)
        c:label(x+82,y+43,399,27,q.status,16,q.color)
        right(c,x+487,y+21,97,39,q.reward,17,"gold")
        c:hit(x,y,605,81,v.questMap,q.title.."|n"..q.status.."|nShow quest giver")
    end
end

function pages.gear(c,v)
    c:label(24,128,160,52,"Armory",29)
    tabs(c,197,137,625,{"Rank","Honor","Epic sets","Saved","Faction"},
        ({ranks=1,honor=2,sets=3,favorites=4,maps=5})[v.scope],
        function(i) v.rewards(({"ranks","honor","sets","favorites","maps"})[i]) end)
    search(c,v,917,137,339)
    c:rect(0,193,248,549,"nav",-7)
    for i,f in ipairs(v.filters) do
        local y=201+(i-1)*64
        c:rect(15,y,216,57,"card")
        c:label(27,y+4,176,21,f.label,14,"dim")
        c:label(27,y+25,176,27,f.value,16)
        c:icon("Right",207,y+23,12,"dim")
        c:hit(15,y,216,57,f.change,f.tip)
    end
    button(c,15,675,216,"Reset filters",v.resetFilters)
    c:label(274,191,765,40,v.favoriteCost,17,"blue")
    c:hit(272,191,765,40,function() v.rewards("favorites") end,v.favoriteTip)
    local a,b,prev,nextPage=v.slice("items",v.items,8)
    pager(c,1092,196,#v.items,a,b,prev,nextPage)
    if a>b then mid(c,266,407,989,46,"No rewards match your filters",19,"dim") end
    for i=a,b do
        local e=v.items[i]
        local x,y=268+(i-a)%2*501,244+floor((i-a)/2)*121
        c:rect(x,y,487,110,"card",-7)
        c:item(x+12,y+12,49,e.id)
        c:label(x+74,y+7,347,27,e.name,18)
        c:label(x+74,y+34,398,21,(e.slot or "").."    "..e.requirement,14,"sub")
        c:label(x+74,y+56,398,23,e.price,16,"gold")
        c:label(x+74,y+80,395,22,(e.gain or "")..(e.gain and "   " or "")..(e.short or ""),14,e.short and "red" or "mint")
        c:hit(x+70,y+4,349,97,nil,e.tip)
        for j,id in ipairs(e.components) do c:item(x+9+(j-1)*29,y+72,25,id) end
        c:card(x+437,y+9,34,32,e.saved and "active" or "raised",-2)
        icon(c,x+438,y+9,e.saved and "Check" or "Plus",e.favorite,e.saved and "Remove from saved rewards" or "Save reward",e.saved and "blue" or "text")
    end
end

local function reasons(c,v,e)
    local function apply(reason)
        v.view.mark=nil
        e.mark(reason)
    end
    c:label(28,139,836,48,"Kill on Sight   /   "..e.name,27)
    button(c,1099,144,152,"Cancel",function() v.view.mark=nil; v.refresh() end)
    banner(c,"Pines",26,212,1228,150,.03)
    shade(c,26,212,830,150)
    c:label(56,240,920,42,"Choose a reason",25)
    c:label(56,288,800,33,e.reason or e.zone,17,"sub")
    for i,reason in ipairs(v.reasons) do
        local x,y=28+(i-1)%2*620,388+floor((i-1)/2)*60
        button(c,x,y,599,reason,function() apply(reason) end,e.reason==reason,nil,48)
    end
    if e.reason then button(c,28,668,226,"Remove mark",function() apply(nil) end) end
end
function pages.world(c,v)
    if v.view.mark then
        for _,e in ipairs(v.enemies) do if e.guid==v.view.mark then return reasons(c,v,e) end end
        v.view.mark=nil
    end
    c:label(26,129,197,51,"World PvP",28)
    tabs(c,229,136,480,v.worldTabs,v.worldTab,v.world)
    if v.filtered then button(c,741,137,153,"All players",function() v.world(1) end) end
    search(c,v,920,136,334)
    local a,b,prev,nextPage=v.slice("players",v.enemies,8)
    pager(c,1088,189,#v.enemies,a,b,prev,nextPage)
    c:label(37,185,305,39,"PLAYER",14,"dim")
    c:label(356,185,355,39,"LAST SEEN",14,"dim")
    c:label(777,185,250,39,"ACTIVITY",14,"dim")
    if a>b then mid(c,23,403,1234,46,"No players found",19,"dim") end
    for i=a,b do
        local e,y=v.enemies[i],233+(i-a)*62
        c:rect(25,y,1229,57,"card",-7)
        c:art("Disc",39,y+8,40,40,"raised")
        c:icon("Characters",49,y+18,20,e.color)
        c:label(96,y+3,249,26,e.name,17,e.reason and "red" or "text")
        c:label(96,y+29,249,24,e.identity,15,"sub")
        c:label(356,y+3,405,26,e.zone,17)
        c:label(356,y+29,405,24,e.when,15,"sub")
        c:label(777,y+3,295,26,e.total and (e.total.." fights    "..e.wins.." wins    "..e.deaths.." deaths") or e.result,16)
        c:label(777,y+29,295,24,e.reason or "",15,"red")
        c:hit(25,y,1047,57,e.encounters,e.tip.."|nView all encounters")
        button(c,1088,y+11,151,e.reason and "Edit mark" or "Mark player",function() v.view.mark=e.guid; v.refresh() end)
    end
end

function pages.settings(c,v)
    c:rect(0,118,272,624,"nav",-7)
    c:label(27,136,233,54,"Settings",29)
    for i,g in ipairs(v.groups) do
        local y=208+(i-1)*49
        if i==v.group then
            c:rect(0,y,272,47,"active")
            c:rect(0,y,4,47,"blue")
        end
        c:icon(g.icon,28,y+15,17,i==v.group and "blue" or "sub")
        c:label(59,y,204,47,g.title,17)
        c:hit(0,y,272,47,function() v.settings(i) end)
    end
    button(c,21,667,228,"Switch interface",function() v.go("designs") end)
    c:label(300,138,471,48,v.groups[v.group].title,26)
    button(c,1051,141,197,"Edit HUD",function() v.edit(v.group==2 and 2 or v.group==4 and 3 or 1) end,true,nil,43)
    c:label(301,190,688,33,"Click to change an option. Right-click to cycle back.",15,"dim")
    local a,b,prev,nextPage=v.slice("options",v.options,8)
    pager(c,1085,192,#v.options,a,b,prev,nextPage)
    for i=a,b do
        local row,y=v.options[i],237+(i-a)*60
        c:rect(295,y,959,57,"card",-6)
        c:label(311,y+3,598,26,row.label,17)
        c:label(311,y+29,598,24,row.detail,15,"dim")
        local x=row.play and 926 or 975
        if row.on~=nil then
            right(c,x,y,193,57,row.value,16,row.on and "blue" or "sub")
            c:card(x+205,y+17,47,23,row.on and "accent" or "track",-3)
            c:art("Disc",x+(row.on and 232 or 208),y+20,17,17,"white")
            c:hit(x,y,264,57,row.change,row.detail)
        else
            button(c,x,y+11,264,row.value,row.change,false,row.detail)
        end
        c:hit(296,y,x-298,57,row.change,row.detail)
        if row.play then icon(c,1206,y+12,"Play",row.play,"Play sample") end
    end
end

local function collection(c,v,profiles)
    local list=profiles and v.characters or v.designs
    c:label(26,132,664,52,profiles and "My Characters" or "Interfaces",29)
    local a,b,prev,nextPage=v.slice("account",list,12)
    pager(c,1091,142,#list,a,b,prev,nextPage)
    for i=a,b do
        local p,x,y=list[i],26+(i-a)%3*415,205+floor((i-a)/3)*129
        local active=p.active or p.selected
        c:rect(x,y,398,113,active and "active" or "card",-7)
        if profiles then
            c:art("Disc",x+20,y+24,65,65,"raised")
            c:icon("Characters",x+37,y+41,31,p.team==0 and "red" or "blue")
        else
            c:icon(p.icon,x+31,y+36,41,active and "blue" or "sub")
        end
        c:label(x+106,y+20,248,38,profiles and p.name or p.title,21)
        c:label(x+106,y+58,248,31,profiles and (active and "Viewing profile" or "Switch character") or p.caption,16,"sub")
        c:icon(active and "Check" or "Right",x+359,y+47,18,active and "blue" or "dim")
        c:hit(x,y,398,113,p.choose)
    end
end
function pages.characters(c,v) collection(c,v,true) end
function pages.designs(c,v) collection(c,v,false) end
