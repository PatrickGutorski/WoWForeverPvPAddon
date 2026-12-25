local _,D=...
local U,pages=D.ui,D.pages
local mid,right,button,icon,tabs=U.mid,U.right,U.button,U.icon,U.tabs
local rule,frame,metric,cover=U.rule,U.frame,U.metric,U.cover
local floor=math.floor

local function rates(c,v)
    button(c,1099,88,201,v.queued and "Including queues" or "Battle time only",v.toggleQueue,false,
        "Click to switch hourly rates. Queue rates require known wait times.")
end
local function details(c,v,e)
    local s=e and e.summary or v.s
    local stats=e or v
    local pace=v.queued and s.farm or s
    local title=e and e.name or v.name.."    /    Rank "..(v.rank or "—")
    c:label(236,80,540,48,title,25)
    button(c,908,88,174,"Match library",function() v.history(e) end)
    rates(c,v)
    U.landscape(c,e,236,147,686,244,10)
    local ink=e and "white" or "text"
    if e then
        c:label(260,169,409,34,e.faction or "Reputation",20,ink)
        c:label(260,205,381,36,e.tier or "Standing unavailable",25,ink)
        c:bar(260,256,295,5,e.rep,"soft")
        c:label(260,270,397,28,(e.amount or "").."    •    "..v.digits(e.marks).." marks",16,"white")
        c:hit(243,156,650,151,nil,e.detail)
        button(c,260,321,155,"Faction rewards",function() v.rewards("maps",e) end,true)
        button(c,427,321,141,"All maps",function() v.map() end)
    else
        c:label(260,169,400,34,v.goal.progress,22)
        c:label(260,209,397,31,v.goal.estimate or v.goal.reward or "",17,"sub")
        c:bar(260,256,295,5,U.pct(v),"accent")
        c:label(260,270,406,28,v.digits(v.honor).." honor    •    "..v.digits(v.rp).." RP",16)
        c:hit(243,156,650,151,nil,v.rankTip)
        button(c,260,321,146,"Rank gear",function() v.rewards("ranks") end,true)
        button(c,418,321,144,"Weekly quests",function() v.go("quests") end)
    end
    frame(c,941,147,359,244,"faint")
    for i,k in ipairs({{stats.lifetime and "Lifetime games" or "Battles",stats.games},{"Win rate",stats.rate},
        {"Wins",stats.wins,"mint"},{"Losses",stats.losses,"red"},{"Honor / hour",v.digits(pace.hour)},{"RP / hour",v.digits(pace.rpHour)}}) do
        metric(c,965+(i-1)%2*164,165+floor((i-1)/2)*73,150,k[1],k[2],k[3])
    end
    c:label(236,409,614,41,"Personal bests",21)
    for i,b in ipairs(e and e.bests or v.bests) do
        local y,m=456+(i-1)*57,b.match
        rule(c,236,y,660)
        c:label(238,y,162,56,b.label,16,"sub")
        if m then
            cover(c,U.map(v,m),403,y+11,54,34,5)
            c:label(472,y,173,56,m.map,16)
            c:label(646,y,123,56,v.stamp(m.ended),14,"dim")
            c:hit(236,y,660,56,function() v.match(m,e) end,"Open report")
        end
        right(c,775,y,115,56,b.value,17,"accent")
    end
    c:label(944,409,348,41,"Recorded activity",21)
    for i,p in ipairs({{"Matches",s.n},{"Final blows",s.k},{"Honor kills",s.hk},{"Deaths",s.d},
        {"Average queue",v.clock(s.q>0 and s.wait/s.q)},{"Reputation",v.digits(s.repGained)},{"Weekly RP",v.weekly or "—"}}) do
        local y=456+(i-1)*40
        rule(c,942,y,358)
        c:label(944,y,164,39,p[1],16,"sub")
        right(c,1111,y,182,39,p[2],16)
    end
    c:hit(942,454,358,285,nil,e and e.objectives or v.performanceTip)
end
function pages.records(c,v) details(c,v,v.focus) end
function pages.maps(c,v)
    if v.focus then return details(c,v,v.focus) end
    c:label(236,78,694,48,"Compare battlegrounds",23)
    rates(c,v)
    for i,e in ipairs(v.maps) do
        local x=236+(i-1)*270
        cover(c,e,x,150,254,307,10,nil,true)
        c:hit(x,150,254,307,function(b)
            if b=="RightButton" then v.history(e) else v.map(e) end
        end,"Map details • Right-click for history")
        for j,k in ipairs({{"Win rate",e.rate},{"Honor / hour",v.digits(e.rates.hour)},{"RP / hour",v.digits(e.rates.rpHour)},
            {"Average queue",e.queue},{"Marks",v.digits(e.marks)},{"Reputation",e.tier or "—"}}) do
            local y=469+(j-1)*36
            c:label(x+2,y,141,35,k[1],15,"dim")
            right(c,x+144,y,108,35,k[2],16,j==2 and "accent" or "text")
            rule(c,x,y+35,254)
        end
        button(c,x,710,122,"Reports",function() v.history(e) end)
        button(c,x+132,710,122,"Map details",function() v.map(e) end,true,e.detail)
    end
end
function pages.quests(c,v)
    c:label(236,82,815,43,"Field of Honor     /     "..v.questSummary,21)
    button(c,1094,87,206,"Show quest giver",v.questMap,true,"Wizzik Dustfizz • Gadgetzan, Tanaris")
    local a,b=U.slice(c,v,"quests",v.quests,10)
    for i=a,b do
        local q,y=v.quests[i],144+(i-a)*55
        if q.current then c:card(236,y,1064,53,"paper",-5) end
        c:art("Disc",252,y+23,9,9,q.color)
        c:label(277,y,105,54,"Week "..q.week,15,q.current and "accent" or "dim")
        c:label(388,y,506,54,q.title,17)
        right(c,896,y,158,54,q.reward,16,"accent")
        right(c,1063,y,220,54,q.status,15,q.color)
        c:hit(236,y,1064,54,v.questMap,q.title.."|n"..q.status.."|nShow quest giver")
        rule(c,236,y+54,1064)
    end
end

function pages.gear(c,v)
    tabs(c,236,86,578,{"Rank","Honor","Epic sets","Wishlist","Faction"},({ranks=1,honor=2,sets=3,favorites=4,maps=5})[v.scope],
        function(i) v.rewards(({"ranks","honor","sets","favorites","maps"})[i]) end)
    button(c,1141,86,159,"Reset filters",v.resetFilters)
    rule(c,236,139,1064)
    for i,f in ipairs(v.filters) do
        local y=156+(i-1)*60
        c:label(239,y,191,21,f.label,14,"dim")
        c:label(239,y+21,167,30,f.value,16)
        c:icon("Right",420,y+29,12,"dim")
        rule(c,238,y+55,202)
        c:hit(237,y,206,55,f.change,f.tip)
    end
    button(c,236,696,204,"View wishlist",function() v.rewards("favorites") end,false,v.favoriteTip)
    c:rect(462,140,1,607,"line")
    c:label(486,155,790,39,v.favoriteCost,18,"accent")
    c:hit(486,155,790,39,nil,v.favoriteTip)
    local a,b=U.slice(c,v,"gear",v.items,7)
    for i=a,b do
        local item,y=v.items[i],202+(i-a)*72
        rule(c,486,y,814)
        c:item(486,y+12,47,item.id)
        c:label(547,y+7,338,28,item.name,17)
        c:label(547,y+35,338,27,item.requirement..(item.gain and "   •   "..item.gain or ""),14,"dim")
        c:label(887,y+7,267,28,item.price,16)
        c:label(887,y+35,267,27,item.short or item.slot or "",14,item.short and "red" or "dim")
        c:hit(542,y,617,71,nil,item.tip)
        for j,id in ipairs(item.components) do c:item(1164+(j-1)*42,y+17,37,id) end
        icon(c,1261,y+20,item.saved and "Check" or "Plus",item.favorite,item.saved and "Remove from wishlist" or "Add to wishlist",item.saved and "accent" or "sub")
    end
    if b<a then U.empty(c,491,378,801,"No items in this view","Change the filters or save items using the plus button.") end
end
function pages.world(c,v)
    tabs(c,236,87,475,v.worldTabs,v.worldTab,v.world)
    if v.filtered then button(c,736,87,153,"All players",function() v.world(1) end) end
    local a,b=U.slice(c,v,"world",v.enemies,9)
    local pick
    for i=a,b do
        local r=v.enemies[i]
        if v.view.enemy==r.guid and v.view.at==r.at then pick=r; break end
    end
    pick=pick or v.enemies[a]
    for i=a,b do
        local e,y=v.enemies[i],148+(i-a)*61
        if e==pick then c:card(236,y,680,59,"paper",-5) end
        c:rect(247,y+13,3,33,e.color,-2)
        c:label(263,y+6,200,25,e.name,16,e.reason and "red" or "text")
        c:label(263,y+31,200,22,e.identity,14,"dim")
        c:label(470,y+6,284,25,e.zone,15)
        c:label(470,y+31,284,22,e.when,14,"dim")
        right(c,759,y+3,141,51,e.total and e.total.." encounters" or e.result,16,"sub")
        c:hit(236,y,680,59,function() v.view.enemy,v.view.at=e.guid,e.at; v.refresh() end,e.tip)
        rule(c,236,y+60,680)
    end
    if not pick then return U.empty(c,236,370,1064,"No players found","Check your search or switch lists.") end
    frame(c,942,148,358,546,"faint")
    c:label(962,165,310,36,pick.name,22)
    c:label(962,207,310,26,pick.total and pick.wins.." wins   /   "..pick.deaths.." deaths" or pick.identity,16,"dim")
    button(c,962,254,317,"View encounters",pick.encounters,true)
    c:label(962,311,317,31,"Kill on Sight",19)
    for i,t in ipairs(v.reasons) do
        local y=348+(i-1)*33
        button(c,962,y,317,t,function() pick.mark(t) end,pick.reason==t,t,30)
    end
    if pick.reason then button(c,962,619,317,"Remove mark",function() pick.mark(nil) end) end
end
function pages.settings(c,v)
    c:label(236,85,719,38,"Choose a setting to change it. Right-click to cycle back.",16,"dim")
    button(c,1108,87,192,"Edit HUD",function() v.edit(v.group==2 and 2 or v.group==4 and 3 or 1) end,true)
    rule(c,236,140,1064)
    for i,g in ipairs(v.groups) do
        local y=157+(i-1)*45
        if i==v.group then c:card(236,y,206,41,"active",-6) end
        c:icon(g.icon,249,y+13,15,i==v.group and "accent" or "dim")
        c:label(278,y,160,40,g.title,16,i==v.group and "accent" or "text")
        c:hit(236,y,206,41,function() v.settings(i) end)
    end
    for i,t in ipairs({"Battle HUD","Battle alerts","Threat tracker"}) do
        button(c,236,550+(i-1)*46,207,"Edit "..t,function() v.edit(i) end)
    end
    local a,b=U.slice(c,v,"settings",v.options,9)
    for i=a,b do
        local r,y=v.options[i],153+(i-a)*61
        c:label(482,y+4,506,27,r.label,16)
        c:label(482,y+31,506,23,r.detail,14,"dim")
        local edge=r.play and 1248 or 1300
        if r.on~=nil then
            c:art("Card",edge-43,y+20,42,21,r.on and "accent" or "BEC4D6",-2)
            c:art("Disc",edge-(r.on and 19 or 40),y+23,15,15,"white")
        end
        right(c,992,y,edge-992-(r.on~=nil and 57 or 4),60,r.value,15,r.change and "accent" or "sub")
        c:hit(477,y,edge-477,60,r.change,r.label.."|n"..r.detail.."|n"..r.value)
        if r.play then icon(c,1265,y+14,"Play",r.play,"Play sample") end
        rule(c,480,y+60,820)
    end
end

local function selection(c,v)
    local profiles=v.page=="characters"
    local rows=profiles and v.characters or v.designs
    c:label(236,83,1064,40,profiles and "View the battles and rewards of a saved character." or "Switch outside combat. Matches and settings are shared.",16,"dim")
    local a,b=U.slice(c,v,"selection",rows,15)
    for i=a,b do
        local p,x,y=rows[i],236+(i-a)%3*360,147+floor((i-a)/3)*112
        local on=p.active or p.selected
        frame(c,x,y,344,97,on and "paper" or "white",on and "soft" or "track")
        c:icon(p.icon or "Characters",x+19,y+36,23,on and "accent" or "sub")
        c:label(x+58,y+15,232,34,p.name or p.title,19)
        c:label(x+58,y+49,274,29,p.caption or (on and "Viewing profile" or "Switch character"),15,"dim")
        c:icon(on and "Check" or "Right",x+307,y+24,14,"accent")
        c:hit(x,y,344,97,p.choose)
    end
end
pages.characters,pages.designs=selection,selection
