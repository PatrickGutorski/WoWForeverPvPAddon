local _,D=...
local U,pages=D.ui,D.pages
local mid,right,key=U.mid,U.endText,U.key
local floor=math.floor

function pages.quests(c,v)
    U.title(c,"Weekly assignments")
    right(c,608,78,433,44,v.questSummary,18,"sub")
    key(c,1063,82,237,"Locate quest giver",v.questMap,true)
    local targets={[2]=3,[3]=3,[4]=2,[5]=2,[6]=4,[7]=4,[9]=1}
    for i,q in ipairs(v.quests) do
        local y,e=138+(i-1)*58,v.maps[targets[q.week]]
        c:rect(20,y,1280,54,q.current and "active" or "nav",-7)
        c:label(41,y,85,54,"WEEK "..q.week,15,q.current and "mint" or "dim")
        c:label(128,y,557,54,q.title,18)
        c:label(693,y,220,54,q.status,17,q.color)
        right(c,917,y,126,54,q.reward,18,"gold")
        c:hit(20,y,1040,54,v.questMap,q.title.."|n"..q.status.." • Show quest giver")
        if e then key(c,1081,y+9,205,e.name,function() v.map(e) end) end
    end
end

function pages.gear(c,v)
    U.title(c,"Armory")
    U.search(c,v,520,81,240,"Item name or ID")
    local a,b=U.slice(c,v,v.items,6,780,81)
    U.tabs(c,20,139,934,{"Rank","Honor","Epic sets","Faction","Saved"},
        ({ranks=1,honor=2,sets=3,maps=4,favorites=5})[v.scope],
        function(i) v.rewards(({"ranks","honor","sets","maps","favorites"})[i]) end)
    U.section(c,979,81,321,"FILTERS")
    for i,f in ipairs(v.filters) do
        local y=121+(i-1)*65
        c:rect(979,y,321,60,"nav")
        c:label(993,y+4,252,22,f.label,14,"dim")
        c:label(993,y+26,255,30,f.value,18)
        c:icon("Right",1269,y+22,15,"mint")
        c:hit(979,y,321,60,f.change,f.tip)
    end
    key(c,979,584,321,"Clear filters",v.resetFilters)
    U.section(c,979,639,321,"SAVED GEAR")
    c:label(982,676,316,39,v.favoriteCost,16,"gold")
    c:hit(979,634,321,80,function() v.rewards("favorites") end,v.favoriteTip)
    for i=a,b do
        local y,r=192+(i-a)*88,v.items[i]
        c:rect(20,y,932,83,"nav")
        c:item(35,y+11,58,r.id)
        c:label(110,y+3,348,30,r.name,18)
        c:label(110,y+33,348,23,r.requirement,15,"sub")
        c:label(110,y+56,348,23,(r.slot or "").."    "..(r.gain or ""),15,r.gain and "mint" or "dim")
        c:label(470,y+4,419,25,r.price,16,"gold")
        c:label(470,y+29,419,22,r.short or "",15,"red")
        c:hit(106,y,359,83,nil,r.tip)
        c:hit(465,y,425,52,nil,r.tip)
        for j,id in ipairs(r.components) do c:item(470+(j-1)*30,y+53,26,id) end
        c:rect(903,y+23,36,36,r.saved and "active" or "raised",-4)
        U.icon(c,903,y+23,r.saved and "Check" or "Plus",r.favorite,r.saved and "Remove from saved" or "Save item",r.saved and "mint" or "text")
    end
end

local function mark(c,v,e)
    U.title(c,"Kill on Sight   /   "..e.name)
    c:label(25,135,1123,39,e.identity.."   /   "..e.zone,19,e.color)
    U.section(c,20,199,1280,"REASON FOR MARK")
    for i,s in ipairs(v.reasons) do
        key(c,20+(i-1)%2*645,255+floor((i-1)/2)*82,635,s,function()
            v.view.guid=nil; e.mark(s)
        end,s==e.reason,nil,70)
    end
    if e.reason then key(c,20,605,259,"Remove mark",function() v.view.guid=nil; e.mark(nil) end) end
    key(c,1040,605,260,"Cancel",function() v.view.guid=nil; v.refresh() end)
end
function pages.world(c,v)
    if v.view.guid then
        for _,e in ipairs(v.enemies) do if e.guid==v.view.guid then return mark(c,v,e) end end
        v.view.guid=nil
    end
    U.title(c,"World PvP intelligence")
    U.search(c,v,763,81,332,"Search by player")
    U.tabs(c,20,137,756,v.worldTabs,v.worldTab,v.world)
    if v.filtered then key(c,1051,137,249,"All encounters",function() v.world(1) end) end
    local a,b=U.slice(c,v,v.enemies,8)
    for i=a,b do
        local r,y=v.enemies[i],191+(i-a)*66
        c:rect(20,y,1280,62,"nav")
        c:rect(20,y,4,62,r.color,-4)
        c:label(40,y+4,244,28,r.name,19,r.reason and "red" or "text")
        c:label(40,y+32,244,24,r.identity,15,r.color)
        c:label(290,y+4,480,28,r.zone,17)
        c:label(290,y+32,480,24,r.when,15,"dim")
        c:label(776,y+4,303,28,r.total and r.total.." fights   /   "..r.wins.." W   /   "..r.deaths.." deaths" or r.result,17)
        c:label(776,y+32,303,24,r.reason or "",15,"red")
        c:hit(20,y,1068,62,r.encounters,r.tip.."|nView encounters")
        key(c,1100,y+13,186,r.reason and "Edit mark" or "Mark player",function() v.view.guid=r.guid; v.refresh() end)
    end
end
function pages.settings(c,v)
    U.title(c,"Settings   /   "..v.groups[v.group].title)
    right(c,670,81,431,36,"Left-click for next   /   Right-click for previous",16,"dim")
    local a,b=U.slice(c,v,v.options,8)
    for i,g in ipairs(v.groups) do
        local y=141+(i-1)*61
        local on=v.group==i
        c:rect(20,y,280,56,on and "active" or "card")
        c:icon(g.icon,37,y+19,18,on and "mint" or "dim")
        c:label(75,y,213,56,g.title,18,on and "mint" or "text")
        c:hit(20,y,280,56,function() v.settings(i) end)
    end
    key(c,20,658,280,"Edit layout",function() v.edit(v.group==2 and 2 or v.group==4 and 3 or 1) end,true)
    for i=a,b do
        local r,y=v.options[i],141+(i-a)*72
        c:rect(319,y,981,68,"nav")
        c:label(338,y+5,644,29,r.label,18)
        c:label(338,y+34,644,26,r.detail,15,"dim")
        c:hit(320,y,675,68,r.change,r.detail)
        key(c,1003,y+16,r.play and 222 or 281,r.value,r.change,r.on,r.detail)
        if r.play then U.icon(c,1243,y+16,"Play",r.play,"Play sample") end
    end
end
local function choose(c,v,profiles)
    U.title(c,profiles and "Character profiles" or "Interfaces")
    local choices=profiles and v.characters or v.designs
    local a,b=U.slice(c,v,choices,12)
    for i=a,b do
        local p=choices[i]
        local x,y=20+(i-a)%3*430,142+floor((i-a)/3)*143
        local on=p.active or p.selected
        c:rect(x,y,420,131,on and "active" or "nav",-7)
        U.asset(c,"Target",x+19,y+32,67,67,-3,on and "mint" or "track")
        c:icon(p.icon or "Characters",x+40,y+53,25,profiles and (p.team==1 and "blue" or "red") or "text")
        c:label(x+102,y+26,262,42,profiles and p.name or p.title,23,on and "mint" or "text")
        c:label(x+102,y+68,303,31,profiles and (on and "Viewing profile" or "Switch character") or p.caption,16,"sub")
        c:icon(on and "Check" or "Right",x+381,y+38,16,on and "mint" or "dim")
        c:hit(x,y,420,131,p.choose)
    end
end
function pages.designs(c,v) choose(c,v,false) end
function pages.characters(c,v) choose(c,v,true) end
