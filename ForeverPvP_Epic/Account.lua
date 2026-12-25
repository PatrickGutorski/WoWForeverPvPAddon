local _,D=...
local ui,pages=D.ui,D.pages
local mid,right,button,icon,cover=ui.mid,ui.right,ui.button,ui.icon,ui.cover
local floor=math.floor

local function title(c,t)
    c:label(234,86,785,52,t,32)
end
local function rows(c,v,key,items,capacity)
    local a,b,prev,nextPage=v.slice(key,items,capacity)
    ui.pager(c,1146,95,#items,a,b,prev,nextPage)
    return a,b
end

function pages.quests(c,v)
    title(c,"Weekly quests")
    button(c,1088,96,224,"Find quest giver",v.questMap,true,"Wizzik Dustfizz • 51.8, 27.2")
    c:label(235,143,947,31,v.questSummary,18,"dim")
    for i,q in ipairs(v.quests) do
        local y=193+(i-1)*59
        if q.current then c:card(231,y,1081,55,"raised")
        else c:rect(234,y,1078,1,"card") end
        c:art("Disc",248,y+10,35,35,q.current and "white" or "card",-1)
        mid(c,248,y+10,35,35,q.week,16,q.current and "ink" or "sub")
        c:label(302,y,566,55,q.title,18)
        c:label(886,y,254,55,q.status,16,q.color)
        right(c,1144,y,152,55,q.reward,17,"gold")
        c:hit(233,y,1079,55,v.questMap,q.title.."|n"..q.status.."|nShow quest giver")
    end
end

function pages.gear(c,v)
    title(c,v.scope=="favorites" and "Wishlist" or "Armory")
    local a,b=rows(c,v,"items",v.items,6)
    ui.tabs(c,228,151,729,{"Rank","Honor","Epic sets","Faction","Wishlist"},
        ({ranks=1,honor=2,sets=3,maps=4,favorites=5})[v.scope],
        function(i) v.rewards(({"ranks","honor","sets","maps","favorites"})[i]) end)
    c:label(1053,151,147,36,"Filters",19)
    right(c,1206,151,101,36,"Reset",16,"dim")
    c:hit(1211,151,99,36,v.resetFilters)
    for i,f in ipairs(v.filters) do
        local y=203+(i-1)*74
        c:rect(1053,y,256,1,"track")
        c:label(1055,y+7,221,24,f.label,14,"dim")
        c:label(1055,y+31,221,31,f.value,18)
        c:icon("Right",1288,y+32,14,"sub")
        c:hit(1046,y,265,73,f.change,f.tip)
    end
    c:label(234,205,779,37,v.favoriteCost,17,"blue")
    c:hit(234,205,779,37,function() v.rewards("favorites") end,v.favoriteTip)
    if a>b then mid(c,235,425,765,48,"No items in this selection",20,"dim") end
    for i=a,b do
        local y,e=254+(i-a)*88,v.items[i]
        c:rect(234,y,785,1,"card")
        c:item(237,y+13,60,e.id)
        c:label(314,y+7,304,27,e.name,18)
        c:label(314,y+34,304,23,e.requirement,15,"sub")
        c:label(314,y+57,304,22,(e.slot or "").."    "..(e.gain or ""),14,e.gain and "mint" or "dim")
        c:label(627,y+8,321,25,e.price,16,"gold")
        c:label(627,y+33,321,23,e.short or "",14,"red")
        c:hit(308,y+3,312,80,nil,e.tip)
        c:hit(621,y+3,327,52,nil,e.tip)
        for j,id in ipairs(e.components) do c:item(627+(j-1)*30,y+56,26,id) end
        c:art("Disc",965,y+25,34,34,e.saved and "active" or "raised",-1)
        icon(c,965,y+25,e.saved and "Check" or "Plus",e.favorite,e.saved and "Remove from Wishlist" or "Add to Wishlist",e.saved and "blue" or "text")
    end
end

local function mark(c,v,e)
    title(c,"Kill on Sight")
    button(c,1163,94,149,"Cancel",function() v.view.guid=nil; v.refresh() end)
    c:label(235,181,933,49,e.name,28,e.color)
    c:label(235,230,975,34,e.identity.."   •   "..e.zone,17,"dim")
    c:label(235,289,988,37,"Choose a reason to mark this player",19)
    for i,reason in ipairs(v.reasons) do
        local x,y=235+(i-1)%2*545,344+floor((i-1)/2)*70
        button(c,x,y,528,reason,function() v.view.guid=nil; e.mark(reason) end,e.reason==reason,nil,55)
    end
    if e.reason then button(c,235,672,214,"Remove mark",function() v.view.guid=nil; e.mark(nil) end) end
end
function pages.world(c,v)
    if v.view.guid then
        for _,e in ipairs(v.enemies) do if e.guid==v.view.guid then return mark(c,v,e) end end
        v.view.guid=nil
    end
    title(c,"World PvP")
    local a,b=rows(c,v,"enemies",v.enemies,8)
    ui.tabs(c,227,150,505,v.worldTabs,v.worldTab,v.world)
    if v.filtered then button(c,1072,152,239,"Show all players",function() v.world(1) end) end
    if b<a then mid(c,234,405,1078,45,"No players found",19,"dim") end
    for i=a,b do
        local e,y=v.enemies[i],213+(i-a)*71
        c:rect(234,y,1078,1,"card")
        c:art("Disc",235,y+13,45,45,"raised")
        c:icon("Characters",247,y+25,21,e.color)
        c:label(294,y+8,205,28,e.name,18,e.reason and "red" or "text")
        c:label(294,y+36,205,24,e.identity,15,"dim")
        c:label(512,y+8,334,28,e.zone,17)
        c:label(512,y+36,334,24,e.when,15,"dim")
        c:label(858,y+8,270,28,e.total and (e.total.." fights    "..e.wins.." wins    "..e.deaths.." deaths") or e.result,16)
        c:label(858,y+36,270,24,e.reason or "",15,"red")
        c:hit(234,y,898,70,e.encounters,e.tip.."|nView all encounters")
        button(c,1148,y+18,164,e.reason and "Edit mark" or "Mark player",function() v.view.guid=e.guid; v.refresh() end)
    end
end

function pages.settings(c,v)
    title(c,"Settings")
    local a,b=rows(c,v,"options",v.options,8)
    c:label(233,148,1072,33,"Select an option to change it. Right-click to cycle back.",16,"dim")
    for i,g in ipairs(v.groups) do
        local y=210+(i-1)*55
        if i==v.group then c:card(231,y,237,50,"raised") end
        c:icon(g.icon,249,y+16,18,i==v.group and "white" or "dim")
        c:label(283,y,180,50,g.title,18,i==v.group and "white" or "sub")
        c:hit(231,y,237,50,function() v.settings(i) end)
    end
    button(c,232,703,236,"Edit HUD",function() v.edit(v.group==2 and 2 or v.group==4 and 3 or 1) end,true,nil,46)
    for i=a,b do
        local y,r=206+(i-a)*70,v.options[i]
        c:rect(501,y,811,1,"card")
        c:label(503,y+8,526,27,r.label,18)
        c:label(503,y+35,526,25,r.detail,15,"dim")
        c:hit(501,y,534,69,r.change,r.detail)
        local edge=r.play and 1264 or 1312
        if r.on~=nil then
            right(c,1040,y,edge-1095,69,r.value,16,"sub")
            c:card(edge-37,y+21,26,26,r.on and "white" or "raised",-1)
            if r.on then c:icon("Check",edge-31,y+27,14,"ink") end
            c:hit(1040,y,edge-1040,69,r.change,r.detail)
        else button(c,1040,y+17,edge-1040,r.value,r.change,false,r.detail) end
        if r.play then icon(c,1275,y+17,"Play",r.play,"Play sample") end
    end
end
local function choose(c,v,profiles)
    title(c,profiles and "Characters" or "Interfaces")
    local list=profiles and v.characters or v.designs
    local a,b=rows(c,v,"choices",list,12)
    for i=a,b do
        local x,y=234+(i-a)%3*364,175+floor((i-a)/3)*149
        local p=list[i]
        local on=p.active or p.selected
        c:card(x,y,348,130,on and "raised" or "card",-6)
        c:icon(p.icon or "Characters",x+22,y+45,34,profiles and (p.team==0 and "red" or "blue") or "text")
        c:label(x+74,y+27,227,39,profiles and p.name or p.title,22)
        c:label(x+74,y+67,225,31,profiles and (on and "Viewing profile" or "Switch character") or p.caption,16,"sub")
        c:icon(on and "Check" or "Right",x+311,y+57,16,on and "text" or "dim")
        c:hit(x,y,348,130,p.choose)
    end
end
function pages.characters(c,v) choose(c,v,true) end
function pages.designs(c,v) choose(c,v,false) end
