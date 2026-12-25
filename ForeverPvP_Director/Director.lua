local addon,D=...
D.title,D.caption,D.icon="Director","Adaptive workspace","Play"
D.contextual,D.cityShopping,D.sessionRecap,D.light=true,true,true,true
D.width,D.height=1220,714
D.font="Fonts\\ARIALN.TTF"
D.palette={
    bg="F4F0E7",nav="E9E4D8",card="FFFCF5",raised="E3DFD3",track="D3D0C6",active="DBE9E2",hover="D9E4DA",
    text="102E2E",sub="435855",dim="546965",dark="062A29",accent="B43E12",orange="FF7946",paper="FFF6E5",
    gold="925012",red="B83525",mint="116D59",violet="675497",blue="14638B",ocean="0F4B47",muted="BDD2C9"
}
local ui,pages={},{}
D.ui,D.pages=ui,pages
local floor,min=math.floor,math.min
local function mid(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 16,color,"CENTER")
end
local function right(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 16,color,"RIGHT")
end
local function line(c,x,y,w)
    c:rect(x,y,w,1,"track",-1)
end
local function icon(c,x,y,file,fn,tip,color)
    c:icon(file,x+9,y+9,16,color or (fn and "text" or "track"))
    if fn then c:hit(x,y,34,34,fn,tip) end
end
local function button(c,x,y,w,t,fn,hot,tip,h)
    h=h or 35
    c:rect(x,y,w,h,hot and "orange" or "raised",-2)
    mid(c,x+3,y,w-6,h,t,h>40 and 18 or 16,"dark")
    if fn then c:hit(x,y,w,h,fn,tip) end
end
local function tabs(c,x,y,w,labels,on,fn)
    local step=floor(w/#labels)
    for i,t in ipairs(labels) do
        local left=x+(i-1)*step
        c:rect(left,y,step-2,36,i==on and "ocean" or "raised")
        mid(c,left,y,step-2,36,t,16,i==on and "white" or "text")
        c:hit(left,y,step-2,36,function() fn(i) end)
    end
end
local function pager(c,x,y,n,a,b,prev,nextPage)
    icon(c,x,y,"Left",prev,"Previous page")
    mid(c,x+34,y,107,34,n>0 and a.." - "..b.."   /   "..n or "0",15,"dim")
    icon(c,x+141,y,"Right",nextPage,"Next page")
end
local function picture(c,e,x,y,w,h)
    if e then
        local span=w/(h*4)
        local left,top=math.max(.02,.985-span),math.max(.02,.5-.47/span)
        c:art(e.scene,x,y,w,h,"white",-6):SetTexCoord(left,.985,top,1-top)
    else
        local t=c:rect(x,y,w,h,"white",-6)
        t:SetTexture("Interface\\AddOns\\"..addon.."\\Valley.tga")
        t:SetTexCoord(0,1,0,1)
    end
end
local function shade(c,x,y,w,h)
    c:art("MapFade",x,y,w,h,"001D1E",-5,.96):SetTexCoord(1,0,0,1)
end
local function mapOf(v,m)
    for _,e in ipairs(v.maps) do if m and m.map==e.name then return e end end
end
local function result(m)
    if m.result=="Win" then return "Victory","mint" end
    if m.result=="Loss" then return "Defeat","red" end
    return m.result or "Partial","dim"
end
local function stat(c,x,y,w,caption,t,color)
    c:label(x,y,w-4,22,caption,15,"dim")
    c:label(x,y+22,w-4,37,t,25,color)
end
local function rank(c,v,x,y,w)
    c:label(x,y,w-124,27,"RANK "..(v.rank or "—"),16,"accent")
    right(c,x+w-124,y,124,27,v.digits(v.rp).." RP",17)
    c:label(x,y+31,w,32,v.goal.progress,22)
    c:bar(x,y+77,w,6,v.rank==14 and 1 or v.threshold and v.threshold>0 and v.step and v.step/v.threshold,"ocean")
    c:label(x,y+94,w,25,v.goal.estimate or v.goal.reward or "",16,"dim")
    c:hit(x,y,w,119,function() v.records() end,v.rankTip)
end
ui.mid,ui.right,ui.line,ui.icon,ui.button=mid,right,line,icon,button
ui.tabs,ui.pager,ui.picture,ui.shade=tabs,pager,picture,shade
ui.mapOf,ui.result,ui.stat,ui.rank=mapOf,result,stat,rank
local modes={field="Out in the field",city="Capital city",queue="In queue",live="Live battle",result="Battle complete"}
local links={{"home","Now","Play"},{"history","Matches","History"},{"maps","Maps","Maps"},
    {"gear","Rewards","Gear"},{"quests","Quests","Field"},{"world","World PvP","ThreatTracker"},{"settings","Settings","Settings"}}
local function frame(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    c:rect(0,0,v.w,64,"dark",-7)
    c:rect(22,16,32,32,"orange",-2)
    c:icon("Play",30,24,16,"dark")
    c:label(67,0,109,64,"DIRECTOR",22,"paper")
    c:hit(12,5,170,54,function() v.go("home") end,"Return to Now")
    c:rect(185,19,1,26,"ocean")
    c:art("Disc",205,27,10,10,"orange")
    c:label(226,0,238,64,v.offline and "Saved profile" or modes[v.context.kind],17,"paper")
    local active=({match="history",records="home",characters="home",designs="settings"})[v.page] or v.page
    if v.page~="home" then icon(c,470,15,"Left",v.back,"Back","paper") end
    c:label(626,0,72,64,"PERIOD",13,"muted")
    icon(c,697,15,"Left",function() v.setPeriod(1+(v.period-2)%#v.periods) end,"Previous period","paper")
    mid(c,731,0,85,64,v.periods[v.period],17,"paper")
    icon(c,816,15,"Right",function() v.setPeriod(1+v.period%#v.periods) end,"Next period","paper")
    c:rect(874,19,1,26,"ocean")
    c:icon("Characters",900,24,17,"muted")
    c:label(929,0,168,64,v.name,17,"paper")
    c:hit(887,6,212,51,function() v.go("characters") end,"Change character")
    icon(c,1118,15,"Overview",function() v.go("designs") end,"Interfaces","paper")
    icon(c,1170,15,"Close",v.close,"Close","paper")
    c:rect(0,650,v.w,64,"nav",-7)
    line(c,0,650,v.w)
    for i,link in ipairs(links) do
        local x=9+(i-1)*152
        local on=active==link[1]
        if on then c:rect(x+5,650,138,4,"accent") end
        c:icon(link[3],x+21,674,17,on and "accent" or "sub")
        c:label(x+49,651,100,62,link[2],18,on and "accent" or "sub")
        c:hit(x,651,150,62,function() v.go(link[1]) end)
    end
    button(c,1081,664,116,"Edit HUD",function() v.edit(1) end)
end

local function nextMoves(c,v)
    c:rect(801,88,395,537,"card",-7)
    c:label(825,102,319,41,"Up next",26)
    c:icon("Right",1156,115,16,"accent")
    c:hit(813,94,371,56,function() v.records() end,"Player progress")
    line(c,825,154,346)
    rank(c,v,825,173,345)
    line(c,825,311,346)
    local current
    for _,q in ipairs(v.quests) do if q.current then current=q end end
    c:label(825,329,339,24,current and "QUEST   /   WEEK "..current.week or "WEEKLY QUESTS",15,"accent")
    c:label(825,360,346,32,current and current.title or v.questSummary,19)
    c:label(825,393,343,25,current and current.status.."    •    "..current.reward or "Open quest schedule",16,"dim")
    c:hit(817,319,356,112,function() v.go("quests") end,current and current.title or v.questSummary)
    line(c,825,441,346)
    c:label(825,462,344,24,"BEST HONOR PACE",15,"accent")
    c:label(825,495,346,33,v.bestHonor,20)
    c:label(825,529,345,24,(v.queued and "Including queues" or "Battle time only").."    •    "..v.periods[v.period],15,"dim")
    button(c,825,570,345,"Compare battlegrounds",function() v.map() end)
end

local modesHome={}
function modesHome.field(c,v)
    local session=v.session
    local has=session and session.n>0
    local s=has and session or v.s
    local m=s.matches[1]
    picture(c,nil,24,88,753,352)
    shade(c,24,88,476,352)
    c:label(59,127,455,26,has and "THIS SESSION" or v.periods[v.period]:upper(),16,"orange")
    c:label(57,159,553,64,has and "Session recap" or "Field report",47,"paper")
    c:label(60,234,448,33,s.w.." W    /    "..s.l.." L     •     "..s.rate.." win rate",22,"paper")
    c:label(60,271,431,27,v.digits(s.k).." final blows    •    "..v.digits(s.hk).." honor kills",17,"muted")
    button(c,60,345,201,m and "Review last match" or "Explore battlegrounds",function()
        if m then v.match(m) else v.map() end
    end,true,nil,46)
    c:label(25,449,353,52,"Recent battles",24)
    right(c,569,449,202,52,"See all matches  >",16,"accent")
    c:hit(556,448,220,52,function() v.history() end)
    if not m then
        mid(c,24,510,753,77,"Complete a battleground to start your history.",18,"dim")
    end
    for i=1,min(#s.matches,3) do
        local battle,x=s.matches[i],24+(i-1)*255
        local label,tint=result(battle)
        c:rect(x,504,242,121,"card",-6)
        c:rect(x,504,242,4,tint,-3)
        c:label(x+15,515,215,32,battle.map,19)
        c:label(x+15,548,111,25,label,17,tint)
        right(c,x+131,548,95,25,v.clock(battle.duration),16,"dim")
        c:label(x+15,581,214,24,v.honorText(battle).." honor    •    "..v.digits(battle.rp).." RP",16,"sub")
        c:hit(x,504,242,121,function() v.match(battle) end,v.stamp(battle.ended))
    end
    nextMoves(c,v)
end
function modesHome.city(c,v)
    c:label(25,81,646,52,"Prepare your loadout",32)
    c:label(26,136,704,28,"Rank rewards you can afford and unlock with your current standing",17,"sub")
    stat(c,27,185,158,"Honor",v.digits(v.honor),"gold")
    for i,e in ipairs(v.maps) do
        local x=181+(i-1)*153
        stat(c,x,185,153,e.name,v.digits(e.marks))
        c:hit(x,180,147,72,function() v.rewards("maps",e) end,"Browse faction rewards")
    end
    local rows={}
    for _,item in ipairs(v.items) do
        if not item.owned then
            if item.gain then table.insert(rows,1,item) else rows[#rows+1]=item end
        end
    end
    for i=1,min(4,#rows) do
        local item,y=rows[i],265+(i-1)*68
        line(c,25,y,745)
        c:item(28,y+11,45,item.id)
        c:label(87,y+6,334,28,item.name,17)
        c:label(87,y+34,334,24,item.gain or item.requirement,15,item.gain and "mint" or "dim")
        right(c,423,y,246,67,item.price,16,"gold")
        c:hit(82,y,599,67,nil,item.tip)
        icon(c,719,y+16,item.saved and "Check" or "Plus",item.favorite,"Toggle shopping list")
    end
    if #rows==0 then mid(c,25,332,747,51,"No new rank purchases available. Browse honor gear below.",18,"dim") end
    button(c,25,554,230,"Available rank gear",function() v.rewards("ranks",nil,true) end,true,nil,44)
    button(c,273,554,230,"Honor gear",function() v.rewards("honor") end,false,nil,44)
    button(c,521,554,250,"Shopping list",function() v.rewards("favorites") end,false,v.favoriteTip,44)
    nextMoves(c,v)
end
function modesHome.queue(c,v)
    local ctx=v.context
    local e,q=ctx.map,ctx.queue
    picture(c,e,24,88,752,319)
    shade(c,24,88,613,319)
    c:label(56,121,453,27,q.ready and "INVITATION READY" or "QUEUED",16,"orange")
    c:label(54,158,657,53,q.map,40,"paper")
    c:label(55,222,462,31,"Waited   "..v.clock(q.wait).."      Estimated   "..v.clock(q.estimate),19,"paper")
    local m=e and e.summary.matches[1]
    button(c,56,308,216,m and "Review last battle" or "Browse battlegrounds",function()
        if m then v.match(m,e) else v.map(e) end
    end,true,nil,45)
    if e then
        stat(c,26,435,182,"Win rate",e.rate)
        stat(c,210,435,182,"Recorded queue",e.queue)
        stat(c,394,435,182,"Honor / hour",v.digits(e.rates.hour))
        stat(c,578,435,191,"RP / hour",v.digits(e.rates.rpHour))
        c:label(27,519,730,32,e.objectives,17,"sub")
        c:hit(27,519,730,32,nil,e.objectives)
    end
    button(c,26,575,209,"Map information",function() v.map(e) end)
    button(c,250,575,233,"Review your HUD",function() v.edit(1) end)
    c:rect(803,88,392,537,"card",-7)
    c:label(828,108,334,44,"Queue status",25)
    for i,item in ipairs(ctx.queues) do
        local y=167+(i-1)*62
        if i<=4 then
            line(c,827,y,340)
            c:label(828,y+5,338,26,item.map,17)
            c:label(828,y+31,338,24,item.ready and "Accept in the game prompt" or "Waited   "..v.clock(item.wait),15,item.ready and "accent" or "dim")
        end
    end
    line(c,827,437,340)
    rank(c,v,828,465,337)
end
function modesHome.live(c,v)
    local ctx=v.context
    local m=ctx.battle
    c:label(24,87,693,48,m.map,31)
    right(c,744,87,450,48,v.clock(m.duration).." elapsed",22,"accent")
    c:rect(24,150,1172,103,"dark",-6)
    for i,s in ipairs(ctx.scores) do
        local x=i==1 and 44 or 916
        c:label(x,174,142,54,s.label,21,"paper")
        right(c,x+145,166,115,66,s.value,34,"white")
        c:bar(x,232,260,5,s.pct,i==1 and "77CEFF" or "orange")
    end
    mid(c,326,167,569,63,ctx.estimate or "Objective control",24,"paper")
    local slots=#ctx.nodes>10 and 3 or 2
    local dx=floor(1171/slots)
    for i,node in ipairs(ctx.nodes) do
        local x,y=26+(i-1)%slots*dx,279+floor((i-1)/slots)*47
        local tint=node.color=="white" and "sub" or node.color
        c:rect(x,y,dx-16,42,"card")
        c:icon(node.icon,x+10,y+13,16,"text")
        c:label(x+39,y,dx-207,42,node.name,16)
        right(c,x+dx-167,y,138,42,node.status,15,"sub")
        c:rect(x,y+5,4,32,tint)
        if node.timer then c:bar(x,y+39,dx-16,3,node.pct,tint) end
    end
    if #ctx.nodes<=8 then
        line(c,25,472,1168)
        for i,k in ipairs(ctx.stats) do stat(c,28+(i-1)*166,492,162,k.label,k.value) end
        stat(c,858,492,162,"Honor",v.digits(ctx.honor),"gold")
        stat(c,1024,492,162,"RP",v.digits(ctx.rp),"mint")
    end
    button(c,25,583,213,"View teams",ctx.teams,true,nil,44)
    button(c,253,583,212,"Return to battle",v.close,false,nil,44)
    right(c,503,585,683,41,"Use the battle HUD to send objective calls.",16,"dim")
end
function modesHome.result(c,v)
    local m=v.context.battle
    local e=v.context.map
    local label=result(m)
    picture(c,e,24,88,1172,265)
    shade(c,24,88,882,265)
    c:label(60,126,644,31,m.map,21,"paper")
    c:label(57,159,665,74,label,56,"white")
    c:label(59,241,702,34,v.clock(m.duration).." elapsed     •     "..v.honorText(m).." honor     •     "..v.digits(m.rp).." RP",20,"paper")
    local stats={{"Final blows",m.killingBlows},{"Honor kills",m.honorableKills},{"Deaths",m.deaths},
        {"Damage",m.damageDone},{"Healing",m.healingDone},{"Reputation",m.repGained}}
    for i,data in ipairs(stats) do stat(c,31+(i-1)*195,390,193,data[1],v.digits(data[2])) end
    line(c,25,481,1168)
    c:label(28,505,698,38,v.goal.progress.."    "..(v.goal.estimate or ""),20)
    button(c,28,569,233,"Open scoreboard",function() v.match(m,e) end,true,nil,48)
    button(c,280,569,219,m.bookmarked and "Remove bookmark" or "Bookmark match",function() v.toggleBookmark(m) end,false,nil,48)
    button(c,519,569,211,"View records",function() v.records(e) end,false,nil,48)
end
function pages.home(c,v) modesHome[v.context.kind](c,v) end
function D.draw(c,v)
    frame(c,v)
    local page=pages[v.page] or pages.home
    page(c,v)
end
