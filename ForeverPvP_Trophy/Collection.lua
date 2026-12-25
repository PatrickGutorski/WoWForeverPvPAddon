local _,D=...
local U,pages=D.ui,D.pages
local right,button=U.right,U.button
local kinds={"Bronze","Silver","Gold","Platinum"}
local colors={"bronze","silver","gold","platinum"}

-- Each threshold is credited to the first qualifying saved report within
-- the chosen period and map. Never infer unlocks from account-wide totals.
local goals={
    {"Victory march","wins",1,5,15,50},
    {"Finisher","killingBlows",1,5,15,30},
    {"In the fray","honorableKills",10,25,50,100},
    {"Siege breaker","damageDone",10000,50000,150000,300000},
    {"Lifeline","healingDone",1000,10000,50000,150000},
    {"Standard bearer","honorGained",100,500,1000,2000},
}
local cache=setmetatable({},{__mode="k"})
local function collection(s)
    if cache[s] then return cache[s] end
    local book={earned=0,counts={0,0,0,0},reports={}}
    for j,g in ipairs(goals) do
        local row={value=0}
        book[j]=row
        for i=#s.matches,1,-1 do
            local m=s.matches[i]
            if j==1 then
                if m.result=="Win" then row.value=row.value+1 end
            elseif m.result=="Win" or m.result=="Loss" then
                row.value=math.max(row.value,m[g[2]] or 0)
            end
            for tier=1,4 do
                if not row[tier] and row.value>=g[tier+2] then
                    row[tier]=m
                    book.earned=book.earned+1
                    book.counts[tier]=book.counts[tier]+1
                    local awards=book.reports[m] or {}
                    book.reports[m]=awards
                    awards[#awards+1]={name=g[1],tier=tier}
                end
            end
            if row[4] then break end
        end
        if j==1 then row.value=s.w end
    end
    cache[s]=book
    return book
end
U.collection,U.kinds=collection,kinds

local function rail(c,v,sel)
    local x=65
    local function choose(i)
        if i==sel then
            if i==0 then v.records() elseif i==5 then v.go("quests") else v.map(v.maps[i]) end
        else v.view.pick=i; v.refresh() end
    end
    v.wheel(function(delta) choose((sel+(delta>0 and -1 or 1))%6) end)
    for i=0,5 do
        local e,on=v.maps[i],sel==i
        local y,size=on and 111 or 121,on and 110 or 80
        if on then
            c:card(x-6,y-6,size+12,size+12,"white",-6)
            c:card(x-3,y-3,size+6,size+6,"dark",-5)
        end
        if e then
            local f=.54+(i-1)*.025
            c:art(e.scene,x,y,size,size,"white",-4):SetTexCoord(f,f+.24,.02,.98)
            c:rect(x,y,size,size,"bg",-3,on and .08 or .31)
            c:icon(({"Tower","Mill","CapturedFlag","Ship"})[i],x+12,y+size-31,20,"white")
        else
            c:card(x,y,size,size,i==0 and "active" or "raised",-4)
            if i==0 then U.trophy(c,x+3,y+3,size-6,4)
            else c:icon("Season",x+22,y+22,36,"text") end
        end
        local label=e and e.name or i==0 and "My trophies" or "Weekly quests"
        c:hit(x,y,size,size,function(b)
            if b=="RightButton" and e then v.history(e) else choose(i) end
        end,label..(e and "|nRight-click for matches" or ""))
        x=x+size+18
    end
end
function pages.home(c,v)
    local pick=v.view.pick or 0
    local e=v.maps[pick]
    local book=collection(e and e.summary or v.s)
    if e then
        U.scene(c,e.scene,0,77,v.w,691,.94)
        c:art("MapFade",0,77,980,691,"bg",-5,.98):SetTexCoord(1,0,0,1)
    end
    rail(c,v,pick)
    local title,subtitle,detail,action,open,second,other,tip
    if e then
        title,subtitle=e.name,e.lifetime and "LIFETIME RECORD" or "BATTLEGROUND"
        detail=e.games.." games     •     "..e.rate.." win rate     •     "..v.digits(e.marks).." marks"
        action,open="Explore map",function() v.map(e) end
        second,other="Match history",function() v.history(e) end
        tip=e.detail
    elseif pick==5 then
        title,subtitle,detail="Weekly quests","FIELD OF HONOR",v.questSummary
        action,open="All quests",function() v.go("quests") end
        second,other="Quest giver",v.questMap
    else
        local latest=v.matches[1]
        title,subtitle="Forever PvP","RANK "..(v.rank or "—").."     /     "..v.digits(v.honor).." HONOR"
        detail=v.goal.progress..(v.goal.estimate and "    •    "..v.goal.estimate or "")
        action,open="View trophies",function() v.records() end
        second,other=latest and "Latest match" or "Rank gear",function()
            if latest then v.match(latest,U.map(v,latest)) else v.rewards("ranks") end
        end
        tip=v.rankTip
    end
    c:label(66,269,634,29,subtitle,17,"blue","LEFT",true)
    c:label(61,299,718,83,title,64,"white","LEFT",true)
    c:label(66,389,695,33,detail,21,"sub","LEFT",true)
    c:hit(64,268,670,156,open,tip)
    button(c,65,451,202,action,open,true,nil,51)
    button(c,282,451,184,second,other,false,nil,51)
    c:rect(0,551,v.w,217,"dark",-4,.66)
    c:label(65,565,270,40,"Trophy collection",25)
    right(c,909,565,386,40,book.earned.." of "..(#goals*4).." earned     •     "..v.periods[v.period],17,"sub")
    c:hit(65,563,1230,44,function() v.records(e) end,"View milestones and personal bests")
    for i,label in ipairs(kinds) do
        local x=65+(i-1)*311
        local count=book.counts[i]
        c:card(x,617,296,119,"nav",-3)
        U.trophy(c,x+6,623,107,i)
        c:label(x+125,639,155,27,label,20,colors[i])
        c:label(x+125,668,142,27,count.." / "..#goals,19)
        c:bar(x+125,706,143,4,count/#goals,colors[i])
        c:hit(x,617,296,119,function()
            v.records(e,{tier=i})
        end,label.." trophies")
    end
end
local function performance(c,v,e,s)
    local n,w,l,rate,lifetime=v.record(s,e and e.scene or "All")
    local ratio=s.d>0 and string.format("%.2f",s.k/s.d) or "—"
    local fields={{lifetime and "Lifetime games" or "Games",n},{"Wins",w},{"Losses",l},{"Win rate",rate},
        {"Final blows",s.k},{"Honor kills",s.hk},{"Deaths",s.d},{"Final blows per death",ratio},
        {"Saved matches",s.n},{"Complete scoreboards",s.played},{"Reputation earned",s.repGained},{"Timed RP",s.rpN>0 and s.rp or "—"}}
    for i,field in ipairs(fields) do
        local x,y=66+(i-1)%4*311,196+math.floor((i-1)/4)*99
        c:label(x,y,288,26,field[1],17,"sub")
        c:label(x,y+30,288,46,type(field[2])=="number" and v.digits(field[2]) or field[2],30)
    end
    c:hit(64,196,1232,280,nil,e and e.objectives or v.performanceTip)
    c:label(66,521,704,46,"Personal records",25)
    for i,b in ipairs(e and e.bests or v.bests) do
        local x=65+(i-1)*248
        c:card(x,579,235,124,"nav",-3)
        c:label(x+18,590,202,26,b.label,17,"dim")
        c:label(x+18,620,202,36,b.value,24)
        if b.match then
            c:label(x+18,659,202,26,b.match.map,16,"blue")
            c:hit(x,579,235,124,function() v.match(b.match,e) end,"Open report • "..v.stamp(b.match.ended))
        end
    end
end
function pages.records(c,v)
    local e=v.focus
    local s=e and e.summary or v.s
    local book=collection(s)
    local tier=v.view.tier or 1
    local tint=colors[tier]
    U.title(c,v.view.details and "Performance" or "Trophies")
    button(c,852,103,206,v.view.details and "Trophies" or "Performance",function()
        v.view.details=not v.view.details
        v.refresh()
    end)
    U.mapFilter(c,v,1075,103,221)
    if v.view.details then return performance(c,v,e,s) end
    U.tabs(c,64,168,786,kinds,tier,function(i) v.view.tier=i; v.refresh() end)
    local bests=e and e.bests or v.bests
    for j,g in ipairs(goals) do
        local y=230+(j-1)*84
        local row,limit=book[j],g[tier+2]
        local m=row[tier]
        local b=bests[j-1]
        local target=v.digits(limit).." "..(b and b.label:lower().." in a match" or (limit==1 and "win" or "wins"))
        local hint=m and "Earned in "..m.map.." • "..v.stamp(m.ended) or "No qualifying match yet"
        c:rect(64,y,783,1,"track",-2,.6)
        U.trophy(c,64,y+8,67,tier,m and 1 or .27)
        c:label(145,y+9,258,32,g[1],20,m and "white" or "sub")
        c:label(145,y+42,292,27,target,16,"dim")
        c:label(439,y+12,200,27,m and v.stamp(m.ended) or "In progress",16,m and tint or "dim")
        c:bar(439,y+52,180,4,row.value/limit,tint)
        right(c,641,y+11,201,28,b and b.value or v.digits(s.w),19)
        right(c,641,y+41,201,24,b and "Personal best" or "Victories",15,"dim")
        c:hit(64,y,572,83,m and function() v.match(m,e) end or function() v.history(e) end,
            target.."|n"..hint.."|nPartial matches and estimated honor are excluded.|n"..(m and "Open milestone report" or "View matches"))
        c:hit(641,y,206,83,b and b.match and function() v.match(b.match,e) end or function() v.history(e) end,
            b and b.match and "Open best report • "..b.match.map or "View matches")
    end
    U.trophy(c,960,145,250,tier)
    U.center(c,881,387,415,50,book.counts[tier].." / "..#goals.."   "..kinds[tier],30,tint)
    U.center(c,881,440,415,35,book.earned.." trophies from "..s.n.." saved matches",18,"sub")
    c:label(907,500,190,36,"Rank "..(v.rank or "—"),22)
    right(c,1098,500,172,36,v.digits(v.honor).." honor",17,"gold")
    local pct=v.rank==14 and 1 or v.threshold and v.threshold>0 and v.step and v.step/v.threshold
    c:bar(907,546,363,5,pct,"blue")
    c:label(907,561,364,27,v.goal.progress,17,"sub")
    c:label(907,593,364,27,"Weekly RP    "..(v.weekly or "—"),16,"sub")
    c:hit(900,490,373,134,nil,v.rankTip)
    button(c,901,655,177,"Rank gear",function() v.rewards("ranks") end,true)
    button(c,1088,655,188,"Weekly quests",function() v.go("quests") end)
end
