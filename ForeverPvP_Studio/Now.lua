local _,D=...
local U,pages=D.ui,D.pages
local right,mid,rule,frame,button=U.right,U.mid,U.rule,U.frame,U.button
local min,floor=math.min,math.floor

local function nextUp(c,v)
    frame(c,977,84,323,279)
    c:label(998,96,230,33,"Up next",21)
    U.icon(c,1254,97,"Right",function() v.records() end,"Review progress")
    local function step(y,image,t,detail,fn,tip)
        c:art("Tile",997,y+5,33,33,"paper",-2)
        c:icon(image,1006,y+14,15,"accent")
        c:label(1044,y,238,23,t,16)
        c:label(1044,y+24,238,20,detail,14,"dim")
        c:hit(990,y-4,294,57,fn,tip)
    end
    step(139,"Ranks",v.goal.progress,v.goal.estimate or v.goal.reward or "View rank rewards",function() v.records() end,v.rankTip)
    c:bar(1044,192,232,4,U.pct(v),"accent")
    rule(c,998,209,279)
    local current
    for _,q in ipairs(v.quests) do if q.current then current=q end end
    step(221,"Season",current and current.title or "Weekly quests",
        current and current.status.."    •    "..current.reward or v.questSummary,function() v.go("quests") end,v.questSummary)
    rule(c,998,281,279)
    step(295,"Bolt","Best honor per hour",v.bestHonor,function() v.map() end,
        v.periods[v.period].." • "..(v.queued and "Including queues" or "Play time only"))
end

local function banner(c,e,tag,title,headline,sub,primary,action,secondary,other)
    local ink=e and "white" or "text"
    U.landscape(c,e,236,84,723,279,13)
    c:label(268,112,416,24,tag,14,e and "sky" or "violet")
    c:label(266,139,494,55,title,40,ink)
    c:label(268,201,420,32,headline,19,ink)
    c:label(268,235,414,26,sub,16,e and "sky" or "sub")
    button(c,268,292,160,primary,action,true,nil,40)
    button(c,440,292,143,secondary,other,false,nil,40)
end
local function focusMap(c,v,e)
    local latest=e.summary.matches[1]
    banner(c,e,"BATTLEGROUND",e.name,e.games.." battles     •     "..e.rate.." win rate",
        v.digits(e.marks).." marks     •     "..(e.tier or "Standing unavailable"),
        "Map details",function() v.map(e) end,latest and "Latest match" or "Rewards",
        function() if latest then v.match(latest,e) else v.rewards("maps",e) end end)
    frame(c,977,84,323,279)
    c:label(998,95,238,37,"Map activity",21)
    U.icon(c,1256,98,"Close",function() v.view.pick=nil; v.refresh() end,"Return to Now")
    for i,k in ipairs({{"Honor / hour",v.digits(e.rates.hour)},{"RP / hour",v.digits(e.rates.rpHour)},{"Average queue",e.queue}}) do
        local y=147+(i-1)*47
        rule(c,998,y,280)
        c:label(998,y,155,47,k[1],16,"sub")
        right(c,1158,y,120,47,k[2],19)
    end
    button(c,998,303,280,"Open map library",function() v.history(e) end)
end

local modes={}
function modes.field(c,v)
    local session=v.session and v.session.n>0
    local s=session and v.session or v.s
    local m=s.matches[1]
    local first=v.matchCount==0
    banner(c,nil,session and "THIS SESSION" or v.periods[v.period]:upper(),first and "Ready for battle" or session and "Session recap" or "Field report",
        first and "Explore your battlegrounds" or s.w.." wins     /     "..s.l.." losses     •     "..s.rate.." win rate",
        first and "Your first completed match starts the library." or v.digits(s.k).." final blows     •     "..v.digits(s.hk).." honor kills",
        m and "Latest report" or "Compare maps",function() if m then v.match(m) else v.map() end end,
        "View progress",function() v.records() end)
    nextUp(c,v)
end
function modes.city(c,v)
    banner(c,nil,"CAPITAL CITY","Plan your loadout","Rank "..(v.rank or "—").."     •     "..v.digits(v.honor).." honor",
        v.favoriteCost,"Available gear",function() v.rewards("ranks",nil,true) end,"Wishlist",function() v.rewards("favorites") end)
    frame(c,977,84,323,279)
    c:label(997,95,268,36,"Ready to buy",21)
    c:label(998,132,279,25,"Unlocked rank rewards you can afford",15,"dim")
    local count=0
    for _,item in ipairs(v.items) do
        if not item.owned then
            local y=164+count*61
            rule(c,998,y,278)
            c:item(998,y+13,35,item.id)
            c:label(1045,y+5,196,25,item.name,16)
            c:label(1045,y+30,196,22,item.price,14,"dim")
            c:hit(1041,y,202,59,nil,item.tip)
            U.icon(c,1249,y+15,item.saved and "Check" or "Plus",item.favorite,"Toggle wishlist","accent")
            count=count+1
            if count==3 then break end
        end
    end
    if count==0 then
        mid(c,996,197,285,45,"No new rank purchases available.",16,"sub")
        button(c,997,283,282,"Browse honor gear",function() v.rewards("honor") end)
    end
end
function modes.queue(c,v)
    local ctx=v.context
    local q,e=ctx.queue,ctx.map
    local m=e and e.summary.matches[1]
    banner(c,e,q.ready and "INVITATION READY" or "IN QUEUE",ctx.title,
        q.ready and "Accept using the game prompt" or "Waited  "..v.clock(q.wait).."     •     Estimate  "..v.clock(q.estimate),
        e and e.rate.." won     •     "..e.queue.." average queue" or "Waiting for map information",
        m and "Review last battle" or "Compare maps",function() if m then v.match(m,e) else v.map() end end,
        "Edit HUD",function() v.edit(1) end)
    frame(c,977,84,323,279)
    c:label(998,96,272,32,"Active queues",21)
    c:label(998,130,279,25,"Waited   /   Estimated",14,"dim")
    for i,item in ipairs(ctx.queues) do
        if i>4 then break end
        local y=159+(i-1)*48
        rule(c,998,y,281)
        c:label(998,y,152,47,item.map,15)
        right(c,1152,y,126,47,item.ready and "Ready" or v.clock(item.wait).."   /   "..v.clock(item.estimate),15,item.ready and "mint" or "accent")
        c:hit(990,y,293,47,function() v.map(U.map(v,item)) end,"Map details")
    end
end
function modes.result(c,v)
    local ctx=v.context
    local m=ctx.battle
    banner(c,ctx.map,"BATTLE COMPLETE",m.result=="Win" and "Victory" or m.result=="Loss" and "Defeat" or m.result or "Battle report",
        m.map.."    •    "..v.clock(m.duration),v.honorText(m).." honor    •    "..v.digits(m.rp).." RP",
        "Open scoreboard",function() v.match(m,ctx.map) end,m.bookmarked and "Remove bookmark" or "Bookmark",function() v.toggleBookmark(m) end)
    nextUp(c,v)
end
local function live(c,v)
    local ctx=v.context
    local m=ctx.battle
    banner(c,ctx.map,"LIVE    /    "..v.clock(m.duration),m.map,
        ctx.scores[1].label.."  "..ctx.scores[1].value.."     /     "..ctx.scores[2].label.."  "..ctx.scores[2].value,
        ctx.estimate or "Objective control","Compare teams",ctx.teams,"Back to battle",v.close)
    frame(c,977,84,323,279)
    c:label(997,97,276,36,"Your performance",21)
    for i,s in ipairs(ctx.stats) do
        local y=141+(i-1)*33
        c:label(998,y,168,33,s.label,16,"dim")
        right(c,1167,y,111,33,s.value,17)
    end
    rule(c,998,311,280)
    c:label(998,313,282,41,v.digits(ctx.honor).." honor     •     "..v.digits(ctx.rp).." RP",17,"accent")
    c:label(236,379,574,47,"Live objectives",22)
    right(c,870,379,430,47,"Send objective calls from the battle HUD",15,"dim")
    local columns=#ctx.nodes>10 and 3 or 2
    local step=floor(1080/columns)
    for i,n in ipairs(ctx.nodes) do
        local x,y=236+(i-1)%columns*step,436+floor((i-1)/columns)*62
        local tint=n.color=="white" and "sub" or n.color
        frame(c,x,y,step-16,52)
        c:icon(n.icon,x+15,y+17,18,tint)
        c:label(x+45,y,step-186,52,n.name,16)
        right(c,x+step-141,y,108,52,n.status,15,tint)
        if n.timer then c:bar(x+6,y+48,step-29,3,n.pct,tint) end
    end
    if #ctx.nodes==0 then U.empty(c,236,529,1064,"Waiting for objectives","The battle HUD will update as scores arrive.") end
end

function pages.home(c,v)
    local kind=v.context.kind
    if v.view.activity~=kind then v.view.pick,v.view.activity=nil,kind end
    if kind=="live" then return live(c,v) end
    local chosen=v.maps[v.view.pick]
    if chosen then focusMap(c,v,chosen) else modes[kind](c,v) end
    c:label(236,375,467,44,"Battlegrounds",21)
    right(c,999,375,276,44,"Compare maps",15,"accent")
    c:icon("Right",1286,391,12,"accent")
    c:hit(1110,378,190,39,function() v.map() end)
    for i,e in ipairs(v.maps) do
        local x=236+(i-1)*270
        local on=chosen==e
        U.cover(c,e,x,424,254,118,10)
        if on then c:rect(x+5,539,244,3,"accent",-1) end
        c:label(x,547,166,32,e.name,17,on and "accent" or "text")
        right(c,x+166,547,87,32,e.summary.n>0 and e.summary.rate.." won" or "Explore",14,"dim")
        c:hit(x,424,254,155,function(b)
            if b=="RightButton" then v.history(e)
            elseif on then v.map(e)
            else v.view.pick=i; v.refresh() end
        end,"Feature "..e.name.."|nSelect again for details • Right-click for history")
    end
    local matches=chosen and chosen.summary.matches or v.s.matches
    c:label(236,584,735,45,chosen and chosen.name.."    /    Recent matches" or "Recent matches",21)
    right(c,1088,584,187,45,"Open library",15,"accent")
    c:icon("Right",1286,601,12,"accent")
    c:hit(1100,586,200,40,function() v.history(chosen) end)
    if #matches==0 then
        U.empty(c,236,659,1064,"No matches here yet","Complete a battle or choose a different period.")
    end
    for i=1,min(3,#matches) do
        local m=matches[i]
        U.row(c,v,630+(i-1)*43,m,function() v.match(m,chosen) end)
    end
end
