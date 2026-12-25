local _,D=...
local ui,pages=D.ui,D.pages
local text,right,mid=ui.text,ui.right,ui.mid
local button,icon,line=ui.button,ui.icon,ui.line
local X,W=ui.X,ui.W

local function rates(c,v)
    button(c,X,68,181,v.queued and "Including queues" or "Play time only",v.toggleQueue,false,
        "Click to change hourly rates. Queue rates require known waits.",v.queued and "Check" or "Clock")
end
local function summary(c,v,map)
    local r=map or v
    local s=map and map.summary or v.s
    local pace=v.queued and s.farm or s
    local fields={
        {r.lifetime and "Lifetime wins" or "Wins",r.wins,"mint"},{r.lifetime and "Lifetime losses" or "Losses",r.losses,"red"},
        {r.lifetime and "Lifetime win rate" or "Win rate",r.rate},{"Honor / hour",v.digits(pace.hour),"accent"},
        {"RP / hour",v.digits(pace.rpHour),"accent"},{"Avg. queue",v.clock(s.q>0 and s.wait/s.q or nil)},
    }
    for i,f in ipairs(fields) do
        local x=X+(i-1)*164
        if i>1 then c:rect(x-9,137,1,55,"edge",-1) end
        text(c,x+10,129,140,25,f[1],14,"dim")
        text(c,x+10,157,140,38,f[2],24,f[3])
    end
    line(c,X,212,W)
    text(c,X+6,222,482,32,"Personal bests",18)
    text(c,X+515,222,451,32,map and "Battleground" or "Rank progress",18)
    for i,b in ipairs(map and map.bests or v.bests) do
        local m,y=b.match,265+(i-1)*59
        line(c,X,y,461)
        text(c,X+6,y,162,58,b.label,15)
        if m then
            text(c,X+172,y+4,168,26,m.map,15)
            text(c,X+172,y+31,168,23,v.stamp(m.ended),13,"dim")
            c:icon("Right",X+441,y+23,12,"dim")
            c:hit(X,y,461,58,function() v.match(m) end,"Open scoreboard")
        end
        right(c,X+344,y,88,58,b.value,16,m and "accent" or "dim")
    end
    local x=X+515
    ui.outline(c,x,265,462,295,"faint")
    if map then
        c:item(x+17,280,36,map.id)
        text(c,x+66,280,176,35,v.digits(map.marks).." marks",19)
        right(c,x+246,280,195,35,map.tier,15,"mint")
        ui.meter(c,x+19,329,422,map.rep,"mint")
        text(c,x+19,349,420,29,map.amount,15,"sub")
        c:hit(x+59,272,387,109,nil,map.detail)
        text(c,x+19,396,420,27,"Objectives",14,"dim")
        text(c,x+19,424,420,29,map.objectives,15)
        c:hit(x+16,395,428,60,nil,map.objectives)
        button(c,x+19,500,199,"Faction rewards",function() v.rewards("maps",map) end,false,nil,"Gear")
        button(c,x+232,500,210,"Compare maps",function() v.map(nil) end,true)
    else
        local g=v.goal
        text(c,x+19,280,222,35,"Rank "..(v.rank or "—"),21)
        right(c,x+246,280,196,35,v.digits(v.rp).." RP",16,"accent")
        ui.meter(c,x+19,329,422,v.rank==14 and 1 or v.threshold and v.threshold>0 and v.step and v.step/v.threshold)
        text(c,x+19,345,422,28,g.progress,16,"sub")
        text(c,x+19,375,422,28,g.reward or g.title,16)
        text(c,x+19,405,422,28,g.estimate or "",15,"dim")
        text(c,x+19,448,180,28,v.digits(v.honor).." honor",15)
        right(c,x+201,448,240,28,"Weekly RP   "..(v.weekly or "—"),15)
        c:hit(x+8,273,446,212,nil,v.rankTip)
        button(c,x+19,500,197,"Weekly quests",function() v.go("quests") end,false,nil,"Field")
        button(c,x+229,500,213,"Rank rewards",function() v.rewards("ranks") end,true)
    end
    local stats={{"Recorded",s.n},{"Final blows",s.k},{"Honorable kills",s.hk},{"Deaths",s.d},{"Reputation",s.repGained}}
    line(c,X,586,W)
    for i,f in ipairs(stats) do
        local u=X+6+(i-1)*195
        text(c,u,598,170,23,f[1],14,"dim")
        text(c,u,624,170,25,v.digits(f[2]),17)
    end
    c:hit(X,587,W,65,nil,map and s.played.." complete scoreboards" or v.performanceTip)
    text(c,X,666,697,30,r.games.." games   •   "..s.timed.." with timed honor   •   "..s.rpN.." with timed RP",14,"dim")
    button(c,1020,666,198,"View battles",function() v.history(map) end,false,nil,"History")
end
function pages.progress(c,v)
    ui.header(c,"Progress")
    rates(c,v)
    button(c,433,68,179,"Compare maps",function() v.map(nil) end,false,nil,"Maps")
    ui.period(c,v)
    ui.divider(c)
    summary(c,v)
end
function pages.maps(c,v)
    ui.header(c,v.focus and v.focus.name or "Battlegrounds")
    ui.period(c,v)
    rates(c,v)
    ui.divider(c)
    if v.focus then return summary(c,v,v.focus) end
    text(c,X,130,474,24,"Best honor / hour",14,"dim")
    text(c,X,158,474,33,v.bestHonor,19)
    text(c,744,130,470,24,"Best rank points / hour",14,"dim")
    text(c,744,158,470,33,v.bestRP,19)
    local columns={{"Battleground",0,214},{"Reputation",218,174},{"Marks",397,95},{"Win rate",497,101},
        {"Avg. queue",603,110},{"Honor / h",719,112},{"RP / h",839,105}}
    c:rect(220,215,1019,39,"raised",-2)
    for _,f in ipairs(columns) do text(c,X+f[2],215,f[3],39,f[1],14,"dim") end
    for i,map in ipairs(v.maps) do
        local y=254+(i-1)*100
        ui.mapIcon(c,X,y+23,map)
        text(c,X+31,y+16,178,34,map.name,17)
        text(c,X+31,y+50,178,25,map.games..(map.lifetime and " lifetime games" or " games"),14,"dim")
        text(c,X+218,y+16,174,27,map.tier,15)
        ui.meter(c,X+218,y+47,147,map.rep,"mint")
        text(c,X+218,y+53,174,25,map.amount,13,"dim")
        c:item(X+397,y+32,30,map.id)
        text(c,X+432,y,61,99,v.digits(map.marks),15)
        text(c,X+497,y,101,99,map.rate,16)
        text(c,X+603,y,110,99,map.queue,16)
        for j,key in ipairs({"hour","rpHour"}) do
            local x=X+columns[j+5][2]
            text(c,x,y+18,108,32,v.digits(map.rates[key]),18,"accent")
            text(c,x,y+50,108,25,(j==1 and map.rates.honorN or map.rates.rpN).." timed",13,"dim")
        end
        c:icon("Right",1192,y+41,15,"dim")
        line(c,X,y+99,W)
        local function open() v.map(map) end
        c:hit(X,y,390,98,open,map.detail)
        c:hit(X+430,y,550,98,open,"Open "..map.name)
    end
end

function pages.quests(c,v)
    ui.header(c,"Weekly quests",v.questSummary)
    text(c,X,66,720,34,"Field of Honor     /     Level 60     /     Gadgetzan, Tanaris",15,"dim")
    button(c,1011,68,206,"Show quest giver",v.questMap,true,"Wizzik Dustfizz • 51.8, 27.2","Maps")
    ui.divider(c)
    local a,b=ui.slice(c,v,"weekly",v.quests,10)
    for i=a,b do
        local q,y=v.quests[i],122+(i-a)*53
        if q.current then c:rect(220,y,1019,53,"purple",-3) end
        ui.dot(c,X+10,y+26,5,q.color)
        text(c,X+31,y,96,53,"Week "..q.week,14,"dim")
        text(c,X+131,y,454,53,q.title,16)
        right(c,X+590,y,140,53,q.reward,15,"accent")
        right(c,X+736,y,236,53,q.status,15,q.color)
        line(c,X,y+52,W)
        c:hit(X,y,W,52,v.questMap,q.title.."|n"..q.status.."|nShow quest giver")
    end
end

function pages.gear(c,v)
    ui.header(c,v.scope=="favorites" and "Favorites" or "Rewards")
    ui.search(c,v,873,16,311,32)
    ui.tabs(c,X,68,579,{"Rank","Honor","Epic sets","Favorites","Faction"},({ranks=1,honor=2,sets=3,favorites=4,maps=5})[v.scope],
        function(i) v.rewards(({"ranks","honor","sets","favorites","maps"})[i]) end)
    button(c,1088,68,130,"Reset filters",v.resetFilters)
    ui.divider(c)
    for i,f in ipairs(v.filters) do
        local x,y=X+((i-1)%4)*247,124+math.floor((i-1)/4)*58
        ui.outline(c,x,y,237,51,"faint")
        text(c,x+12,y+4,194,18,f.label,12,"dim")
        text(c,x+12,y+23,203,24,f.value,15)
        c:icon("Right",x+213,y+20,12,"dim")
        c:hit(x,y,237,51,f.change,f.tip)
    end
    text(c,X,245,702,30,v.favoriteCost,15,"accent")
    c:hit(X,245,702,30,function() v.rewards("favorites") end,v.favoriteTip)
    local a,b=ui.slice(c,v,"items",v.items,7,1047,246)
    c:rect(220,287,1019,35,"raised",-2)
    for _,f in ipairs({{"Item",52,283},{"Requirement",341,196},{"Price",549,276},{"Parts",828,93},{"Save",929,50}}) do
        text(c,X+f[2],287,f[3],35,f[1],14,"dim")
    end
    if #v.items==0 then ui.empty(c,X,437,W,"No items in this view","Change collections or reset the filters.") end
    for i=a,b do
        local item,y=v.items[i],322+(i-a)*55
        c:item(X,y+7,41,item.id)
        for _,f in ipairs({{52,282,item.name,item.slot},{341,199,item.requirement,item.gain,"mint"},{549,270,item.price,item.short,"red"}}) do
            text(c,X+f[1],y+3,f[2],25,f[3],15)
            text(c,X+f[1],y+28,f[2],23,f[4] or "",14,f[5] or "dim")
        end
        c:hit(X+49,y,773,54,nil,item.tip)
        for j,id in ipairs(item.components) do c:item(X+829+(j-1)*39,y+10,35,id) end
        if item.saved then c:card(1164,y+11,37,33,"active",-2) end
        c:icon(item.saved and "Check" or "Plus",1174,y+19,17,item.saved and "accent" or "sub")
        c:hit(1161,y+7,44,41,item.favorite,item.saved and "Remove favorite" or "Save favorite")
        line(c,X,y+54,W)
    end
end

local function mark(c,v,e)
    ui.header(c,"World PvP    /    Kill on Sight")
    icon(c,1158,18,"Left",function() v.view.mark=nil; v.refresh() end,"Back to players")
    text(c,X+27,98,866,38,e.name,25)
    text(c,X+27,139,870,28,e.identity.."   /   "..e.zone,15,"dim")
    text(c,X+27,198,880,32,"Select a reason to mark this player",17)
    local function apply(reason)
        v.view.mark=nil
        e.mark(reason)
    end
    for i,reason in ipairs(v.reasons) do
        local x,y=X+27+460*((i-1)%2),251+math.floor((i-1)/2)*57
        button(c,x,y,446,reason,function() apply(reason) end,e.reason==reason)
    end
    if e.reason then button(c,X+27,529,160,"Remove mark",function() apply(nil) end,false,nil,"Minus") end
    button(c,1025,529,147,"Cancel",function() v.view.mark=nil; v.refresh() end)
end
function pages.world(c,v)
    if v.view.mark then
        for _,e in ipairs(v.enemies) do if e.guid==v.view.mark then return mark(c,v,e) end end
        v.view.mark=nil
    end
    ui.header(c,"World PvP")
    ui.search(c,v,873,16,311,32)
    ui.tabs(c,X,68,424,v.worldTabs,v.worldTab,v.world)
    if v.filtered then button(c,686,68,168,"All players",function() v.world(1) end,false,nil,"Left") end
    local a,b=ui.slice(c,v,"players",v.enemies,10,1047,69)
    ui.divider(c)
    if #v.enemies==0 then ui.empty(c,X,320,W,"No players found","Check your search or change lists.") end
    for i=a,b do
        local e,y=v.enemies[i],117+58*(i-a)
        c:rect(X+4,y+12,4,34,e.color,-1)
        text(c,X+21,y+4,200,26,e.name,16,e.reason and "red" or "text")
        text(c,X+21,y+30,200,22,e.identity,14,"dim")
        text(c,X+225,y+4,309,26,e.zone,15)
        text(c,X+225,y+30,309,22,e.when,14,"dim")
        text(c,X+542,y+4,274,26,e.total and (e.total.." fights    "..e.wins.." wins    "..e.deaths.." deaths") or e.result,15)
        text(c,X+542,y+30,274,22,e.reason or "",14,"red")
        c:hit(X,y,824,57,e.encounters,e.tip.."|nView all encounters")
        button(c,1081,y+13,135,e.reason and "Edit mark" or "Mark player",function() v.view.mark=e.guid; v.refresh() end)
        line(c,X,y+57,W)
    end
end

function pages.settings(c,v)
    ui.header(c,"Settings   /   "..v.groups[v.group].title)
    text(c,X,66,680,33,"Click an option to change it. Right-click to cycle back.",14,"dim")
    button(c,1077,68,140,"Edit HUD",function() v.edit(v.group==2 and 2 or v.group==4 and 3 or 1) end,true,nil,"MoveCursor")
    ui.divider(c)
    c:rect(448,110,1,595,"edge",-1)
    for i,g in ipairs(v.groups) do
        local y=130+(i-1)*41
        if i==v.group then c:card(X,y,191,37,"active",-2) end
        c:icon(g.icon,X+12,y+11,15,i==v.group and "accent" or "dim")
        text(c,X+38,y,148,37,g.title,15,i==v.group and "accent" or "sub")
        c:hit(X,y,191,37,function() v.settings(i) end)
    end
    for i,t in ipairs({"Battle HUD","Battle alerts","Threat tracker"}) do
        button(c,X,507+(i-1)*42,191,"Edit "..t,function() v.edit(i) end)
    end
    local a,b=ui.slice(c,v,"options",v.options,9)
    for i=a,b do
        local r,y=v.options[i],124+(i-a)*59
        local edge=r.play and 1173 or 1218
        text(c,472,y+4,474,25,r.label,16)
        text(c,472,y+30,474,22,r.detail,14,"dim")
        if r.on~=nil then
            c:art("Card",edge-48,y+18,43,22,r.on and "accent" or "C9CDD6",-2)
            ui.dot(c,edge-(r.on and 17 or 37),y+29,8,"white")
            right(c,949,y,edge-1009,58,r.value,14,r.on and "accent" or "dim")
        else right(c,949,y,edge-956,58,r.value,15,r.change and "accent" or "sub") end
        c:hit(469,y,edge-469,58,r.change,r.label.."|n"..r.detail.."|n"..r.value)
        if r.play then icon(c,1181,y+15,"Play",r.play,"Play sample") end
        line(c,472,y+58,747)
    end
end
function pages.designs(c,v)
    ui.header(c,"Interfaces","Switch outside combat")
    text(c,X,77,W,26,"All designs use the same matches, favorites and settings.",15,"dim")
    local a,b=ui.slice(c,v,"designs",v.designs,6)
    for i=a,b do
        local d,y=v.designs[i],131+(i-a)*84
        if d.active then c:card(X,y,W,81,"purple",-2) else line(c,X,y,W) end
        c:icon(d.icon,X+21,y+28,25,d.active and "accent" or "dim")
        text(c,X+68,y+10,616,32,d.title,18)
        text(c,X+68,y+43,616,27,d.caption,15,"sub")
        right(c,X+713,y,238,81,d.active and "Current interface" or "Switch  >",15,d.active and "accent" or "sub")
        c:hit(X,y,W,81,d.choose)
    end
end
function pages.characters(c,v)
    ui.header(c,"Characters")
    text(c,X,68,716,31,"Choose a character to view their saved battles.",15,"dim")
    local a,b=ui.slice(c,v,"profiles",v.characters,10,1047,69)
    ui.divider(c)
    for i=a,b do
        local entry,y=v.characters[i],126+56*(i-a)
        local tint=entry.team==1 and "blue" or "red"
        ui.dot(c,X+16,y+27,5,tint)
        text(c,X+41,y,505,55,entry.name,16)
        text(c,X+549,y,159,55,entry.team==1 and "Alliance" or "Horde",15,tint)
        right(c,X+727,y,229,55,entry.selected and "Viewing  •  Back" or "View battles  >",15,entry.selected and "accent" or "dim")
        c:hit(X,y,W,55,entry.selected and v.back or entry.choose)
        line(c,X,y+55,W)
    end
end
