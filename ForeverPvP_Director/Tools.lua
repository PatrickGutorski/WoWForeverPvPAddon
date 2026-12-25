local _,D=...
local ui,pages=D.ui,D.pages
local mid,right,button,line,tabs,icon=ui.mid,ui.right,ui.button,ui.line,ui.tabs,ui.icon
local floor=math.floor

local function search(c,v,hint)
    c:rect(803,86,390,36,"card",-4)
    v.search(808,86,380,36,hint)
end
local function rows(c,v,key,items,capacity,y)
    local a,b,prev,nextPage=v.slice(key,items,capacity)
    ui.pager(c,1018,y,#items,a,b,prev,nextPage)
    return a,b
end
function pages.quests(c,v)
    ui.heading(c,"Weekly schedule")
    right(c,548,85,372,38,v.questSummary,17,"dim")
    button(c,938,85,255,"Locate quest giver",v.questMap,true,"Wizzik Dustfizz • 51.8, 27.2")
    for i,q in ipairs(v.quests) do
        local y=144+(i-1)*49
        if q.current then c:rect(25,y,1170,47,"active") else line(c,25,y,1169) end
        c:label(41,y,115,47,"Week "..q.week,17,q.current and "mint" or "sub")
        c:label(158,y,588,47,q.title,17)
        c:label(752,y,263,47,q.status,16,q.color)
        right(c,1017,y,159,47,q.reward,16,"gold")
        c:hit(25,y,1170,47,v.questMap,q.title.."|n"..q.status.."|nShow quest giver")
    end
end

function pages.gear(c,v)
    ui.heading(c,"Rewards")
    search(c,v,"Search by item or ID")
    tabs(c,25,142,794,{"Rank","Honor","Epic sets","Shopping list","Faction"},
        ({ranks=1,honor=2,sets=3,favorites=4,maps=5})[v.scope],
        function(i) v.rewards(({"ranks","honor","sets","favorites","maps"})[i]) end)
    button(c,841,142,137,"Clear filters",v.resetFilters)
    local a,b=rows(c,v,"gear",v.items,6,142)
    for i,f in ipairs(v.filters) do
        local y=193+(i-1)*62
        c:rect(25,y,230,57,"card")
        c:label(37,y+4,188,21,f.label,14,"dim")
        c:label(37,y+25,188,25,f.value,17)
        c:icon("Right",229,y+22,13,"sub")
        c:hit(25,y,230,57,f.change,f.tip)
    end
    c:label(277,188,906,33,v.favoriteCost,16,"mint")
    c:hit(277,188,906,33,function() v.rewards("favorites") end,v.favoriteTip)
    if a>b then mid(c,282,360,899,61,"No matching rewards",18,"dim") end
    for i=a,b do
        local e,y=v.items[i],231+(i-a)*68
        line(c,277,y,918)
        c:item(279,y+10,46,e.id)
        c:label(339,y+4,334,28,e.name,17)
        c:label(339,y+32,334,24,e.requirement,15,"sub")
        c:label(682,y+4,363,28,e.price,16,"gold")
        c:label(682,y+32,363,24,(e.gain or "").."    "..(e.short or e.slot or ""),14,e.short and "red" or "sub")
        c:hit(331,y,714,67,nil,e.tip)
        for j,id in ipairs(e.components) do c:item(1050+(j-1)*38,y+16,33,id) end
        icon(c,1148,y+16,e.saved and "Check" or "Plus",e.favorite,e.saved and "Remove from list" or "Add to shopping list",e.saved and "mint" or "text")
    end
end
local function mark(c,v,e)
    ui.heading(c,e.name)
    button(c,982,86,210,"Cancel",function() v.view.guid=nil; v.refresh() end)
    c:label(26,158,1155,35,e.identity.."   /   "..e.zone,19,"dim")
    c:label(26,210,1155,35,"Why mark this player for Kill on Sight?",21)
    for i,reason in ipairs(v.reasons) do
        local x,y=26+(i-1)%2*591,265+floor((i-1)/2)*62
        button(c,x,y,572,reason,function() v.view.guid=nil; e.mark(reason) end,e.reason==reason,nil,48)
    end
    if e.reason then button(c,26,552,211,"Remove mark",function() v.view.guid=nil; e.mark(nil) end) end
end
function pages.world(c,v)
    if v.view.guid then
        for _,e in ipairs(v.enemies) do if e.guid==v.view.guid then return mark(c,v,e) end end
        v.view.guid=nil
    end
    ui.heading(c,"World PvP")
    search(c,v,"Search players")
    tabs(c,26,144,574,v.worldTabs,v.worldTab,v.world)
    if v.filtered then button(c,622,144,164,"All players",function() v.world(1) end) end
    local a,b=rows(c,v,"world",v.enemies,7,145)
    if a>b then mid(c,26,353,1166,50,"No encounters found",18,"dim") end
    for i=a,b do
        local e,y=v.enemies[i],199+(i-a)*62
        line(c,26,y,1167)
        c:rect(26,y+10,5,41,e.color)
        c:label(46,y+6,203,26,e.name,17,e.reason and "red" or "text")
        c:label(46,y+32,203,24,e.identity,15,"dim")
        c:label(256,y+6,380,26,e.zone,16)
        c:label(256,y+32,380,24,e.when,15,"dim")
        c:label(643,y+6,323,26,e.total and (e.total.." fights    "..e.wins.." wins    "..e.deaths.." deaths") or e.result,16)
        c:label(643,y+32,323,24,e.reason or "",15,"red")
        c:hit(26,y,947,61,e.encounters,e.tip.."|nView all encounters")
        button(c,989,y+13,204,e.reason and "Edit mark" or "Mark player",function() v.view.guid=e.guid; v.refresh() end)
    end
end
function pages.settings(c,v)
    ui.heading(c,"Settings")
    c:label(545,85,458,36,"Click to change an option. Right-click to cycle back.",16,"dim")
    local a,b=rows(c,v,"settings",v.options,8,86)
    for i,g in ipairs(v.groups) do
        local y=145+(i-1)*50
        local on=i==v.group
        c:rect(26,y,241,46,on and "ocean" or "nav")
        c:icon(g.icon,41,y+14,17,on and "white" or "sub")
        c:label(74,y,181,46,g.title,17,on and "white" or "text")
        c:hit(26,y,241,46,function() v.settings(i) end)
    end
    button(c,26,570,241,"Position this panel",function() v.edit(v.group==2 and 2 or v.group==4 and 3 or 1) end,true,nil,43)
    for i=a,b do
        local r,y=v.options[i],145+(i-a)*60
        line(c,289,y,904)
        c:label(300,y+4,569,26,r.label,17)
        c:label(300,y+30,569,25,r.detail,15,"sub")
        c:hit(289,y,583,59,r.change,r.detail)
        button(c,879,y+12,r.play and 255 or 310,r.value,r.change,r.on,r.detail)
        if r.play then icon(c,1151,y+12,"Play",r.play,"Play sample") end
    end
end

local function chooser(c,v,profiles)
    ui.heading(c,profiles and "Your characters" or "Interfaces")
    local list=profiles and v.characters or v.designs
    local a,b=rows(c,v,"choose",list,12,86)
    for i=a,b do
        local p,x,y=list[i],26+(i-a)%3*393,149+floor((i-a)/3)*120
        local on=p.selected or p.active
        c:rect(x,y,377,104,on and "active" or "card")
        c:icon(p.icon or "Characters",x+19,y+37,29,on and "mint" or "dim")
        c:label(x+63,y+15,260,37,profiles and p.name or p.title,22)
        c:label(x+63,y+52,293,33,profiles and (on and "Viewing profile" or "Switch character") or p.caption,16,"dim")
        c:icon(on and "Check" or "Right",x+342,y+23,15,on and "mint" or "dim")
        c:hit(x,y,377,104,p.choose)
    end
end
function pages.characters(c,v) chooser(c,v,true) end
function pages.designs(c,v) chooser(c,v,false) end
