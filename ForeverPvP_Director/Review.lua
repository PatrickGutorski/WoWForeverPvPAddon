local _,D=...
local ui,pages=D.ui,D.pages
local mid,right,button,line,tabs,pager=ui.mid,ui.right,ui.button,ui.line,ui.tabs,ui.pager
local picture,stat,result,mapOf=ui.picture,ui.stat,ui.result,ui.mapOf
local floor=math.floor

local function heading(c,t)
    c:label(26,79,484,52,t,30)
end
ui.heading=heading

-- Keep the selected frame when returning from the full report. Filtering
-- or paging switches to the first visible frame when the old one disappears.
function pages.history(c,v)
    heading(c,"Match reel")
    tabs(c,528,86,362,v.results,v.result,v.setResult)
    local idx=1
    local names={"All maps"}
    for i,e in ipairs(v.maps) do
        names[i+1]=e.name
        if e==v.focus then idx=i+1 end
    end
    button(c,909,86,286,names[idx].."    >",function(b)
        v.filterMap(v.maps[(idx-1+(b=="RightButton" and -1 or 1))%#names])
    end,false,"Click for next map, right-click for previous")
    local items=v.matches
    if v.view.saved then
        items={}
        for _,m in ipairs(v.matches) do
            if m.bookmarked then items[#items+1]=m end
        end
    end
    local a,b,prev,nextPage=v.slice(v.view.saved and "bookmarks" or "reel",items,6)
    local pick=v.view.frame
    if not pick or pick<a or pick>b then pick=a end
    c:rect(25,151,1170,233,"dark",-7)
    for i=0,64 do
        local x=33+i*18
        c:rect(x,160,8,5,"muted",-4)
        c:rect(x,370,8,5,"muted",-4)
    end
    local m=items[pick]
    if not m then mid(c,37,232,1146,72,"No matches in this selection",24,"paper") end
    for i=a,b do
        local x,battle=40+(i-a)*192,items[i]
        local selected=pick==i
        local label=result(battle)
        if selected then c:rect(x-4,176,186,183,"orange",-7) end
        picture(c,mapOf(v,battle),x,180,178,101)
        c:rect(x,281,178,74,selected and "orange" or "ocean",-5)
        c:label(x+9,286,161,22,battle.map,16,selected and "dark" or "white")
        c:label(x+9,311,88,18,label,14,selected and "dark" or "paper")
        right(c,x+97,311,72,18,v.clock(battle.duration),14,selected and "dark" or "muted")
        c:label(x+9,331,162,20,v.stamp(battle.ended),13,selected and "dark" or "muted")
        c:hit(x,180,178,175,function(btn)
            if selected or btn=="RightButton" then v.match(battle,v.focus)
            else v.view.frame=i; v.refresh() end
        end,"Select to preview • right-click for full report")
    end
    pager(c,1018,395,#items,a,b,prev,nextPage)
    if m then
        local label,tint=result(m)
        c:label(27,395,124,39,label,23,tint)
        c:label(156,395,756,39,m.map.."    /    "..v.stamp(m.ended),20)
        local stats={{"Final blows",m.killingBlows},{"Honor kills",m.honorableKills},{"Deaths",m.deaths},
            {"Damage",m.damageDone},{"Healing",m.healingDone},{"Honor",v.honorText(m)},{"RP",m.rp}}
        for i,k in ipairs(stats) do stat(c,28+(i-1)*166,460,160,k[1],i==6 and k[2] or v.digits(k[2])) end
        button(c,27,565,217,"Open report",function() v.match(m,v.focus) end,true,nil,46)
        button(c,261,565,203,m.bookmarked and "Remove bookmark" or "Bookmark",function() v.toggleBookmark(m) end,false,nil,46)
        button(c,481,565,208,"Map details",function() v.map(mapOf(v,m)) end,false,nil,46)
    end
    button(c,706,565,267,v.view.saved and "Show all matches" or "Bookmarks only",function()
        v.view.saved=not v.view.saved
        v.view.frame=nil
        v.refresh()
    end,v.view.saved,nil,46)
    button(c,990,565,204,"Export all matches",function() v.run("export") end,false,nil,46)
end

local function scoreboard(c,v)
    tabs(c,28,277,366,v.teams,v.team,v.setTeam)
    local a,b,prev,nextPage=v.slice("roster",v.roster,8)
    pager(c,1019,278,#v.roster,a,b,prev,nextPage)
    local function row(y,r)
        c:label(37,y,250,30,r and r.name or "Player",16,r and (r.faction==1 and "blue" or "red") or "dim")
        for i,key in ipairs({"killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained"}) do
            local name=({"Final blows","Honor kills","Deaths","Damage","Healing","Honor"})[i]
            right(c,291+(i-1)*150,y,143,30,r and v.digits(r[key]) or name,16,r and "text" or "dim")
        end
    end
    row(328)
    for i=a,b do
        local y,r=361+(i-a)*33,v.roster[i]
        if i%2==1 then c:rect(26,y,1168,32,"card") end
        row(y,r)
        c:hit(26,y,1168,32,nil,r.tip)
    end
    if b<a then mid(c,29,442,1162,49,"No scoreboard saved for this team",18,"dim") end
end

function pages.match(c,v)
    local m=v.m
    if not m then return pages.history(c,v) end
    local label,tint=result(m)
    picture(c,mapOf(v,m),26,84,219,106)
    c:label(268,85,489,42,m.map,27)
    c:label(268,127,154,29,label,19,tint)
    c:label(424,127,512,29,v.stamp(m.ended).."   •   "..v.clock(m.duration).." elapsed   •   "..v.clock(m.wait).." queue",16,"dim")
    c:label(268,158,667,29,v.honorText(m).." honor     •     "..v.digits(m.rp).." RP     •     "..v.digits(m.repGained).." reputation",17)
    c:hit(26,84,910,108,nil,v.matchTip)
    button(c,960,103,233,"Back to reel",function() v.history(v.focus) end,true)
    button(c,960,148,233,m.bookmarked and "Remove bookmark" or "Bookmark",function() v.toggleBookmark(m) end)
    local tab=v.view.tab or 1
    tabs(c,26,218,1169,{"Scoreboard","Event log","My equipment","My numbers"},tab,function(i) v.view.tab=i; v.refresh() end)
    if tab==1 then return scoreboard(c,v) end
    if tab==2 then
        local a,b,prev,nextPage=v.slice("events",v.timeline,8)
        pager(c,1016,268,#v.timeline,a,b,prev,nextPage)
        if b<a then mid(c,25,412,1170,51,"No events recorded",18,"dim") end
        for i=a,b do
            local y,event=310+(i-a)*39,v.timeline[i]
            line(c,27,y,1166)
            c:label(38,y,109,38,event.when,17,"accent")
            c:label(157,y,1029,38,event.text,16)
            c:hit(27,y,1166,38,nil,event.text)
        end
    elseif tab==3 then
        if #v.loadout==0 then mid(c,25,398,1170,55,"No equipment saved",19,"dim") end
        for i,id in ipairs(v.loadout) do c:item(52+(i-1)%10*114,315+floor((i-1)/10)*139,88,id) end
    else
        local fields={{"Final blows",m.killingBlows},{"Honor kills",m.honorableKills},{"Deaths",m.deaths},
            {"Damage",m.damageDone},{"Healing",m.healingDone},{"Reputation",m.repGained}}
        for i,k in ipairs(fields) do
            local x,y=27+(i-1)%3*393,285+floor((i-1)/3)*137
            c:rect(x,y,377,120,"card")
            stat(c,x+22,y+23,330,k[1],v.digits(k[2]))
        end
        c:label(27,574,1165,34,"Hover over the battle title to see objectives, rewards and entry details.",16,"dim")
    end
end

local function records(c,v,e)
    c:label(27,387,719,38,"Personal bests",22)
    for i,r in ipairs(e and e.bests or v.bests) do
        local m,x=r.match,26+(i-1)*237
        c:rect(x,442,221,167,"card")
        stat(c,x+14,460,194,r.label,r.value)
        c:label(x+14,536,193,25,m and m.map or "No record",17)
        c:label(x+14,566,193,23,m and v.stamp(m.ended) or "",15,"dim")
        if m then c:hit(x,442,221,167,function() v.match(m,e) end,"Open report") end
    end
end
function pages.records(c,v)
    local e=v.focus
    local s=e and e.summary or v.s
    local n,w,l,rate,life=v.record(s,e and e.scene or "All")
    heading(c,e and e.name or "Your progress")
    button(c,782,87,201,"Rank gear",function() v.rewards("ranks") end)
    button(c,997,87,196,"Match reel",function() v.history(e) end,true)
    ui.rank(c,v,26,146,449)
    stat(c,531,149,360,v.goal.title,v.goal.reward or "—")
    stat(c,922,149,262,"Weekly RP",v.weekly or "—")
    c:label(532,222,645,33,s.played.." complete scoreboards   •   "..s.timed.." timed honor rewards   •   "..s.rpN.." timed RP rewards",16,"sub")
    line(c,26,282,1168)
    for i,k in ipairs({{life and "Lifetime games" or "Recorded",n},{"Wins",w},{"Losses",l},{"Win rate",rate},
        {"Final blows",s.k},{"Honor kills",s.hk},{"Deaths",s.d},{"Reputation",v.digits(s.repGained)}}) do
        stat(c,28+(i-1)*147,302,141,k[1],k[2])
    end
    c:hit(25,299,1168,70,nil,e and e.objectives or v.performanceTip)
    records(c,v,e)
end

function pages.maps(c,v)
    local e=v.focus
    heading(c,e and e.name or "Battlegrounds")
    button(c,977,87,217,v.queued and "Including queues" or "Battle time only",v.toggleQueue,false,
        "Click to switch hourly rates.|nIncluding queues needs a completed battle with a measured wait and reward.")
    if e then
        button(c,788,87,176,"All maps",function() v.map() end)
        picture(c,e,25,149,559,218)
        ui.shade(c,25,149,426,218)
        c:label(44,179,340,39,e.rate.." win rate",27,"white")
        c:label(45,221,393,31,e.games.." played    •    "..e.wins.." W    /    "..e.losses.." L",18,"paper")
        button(c,45,297,159,"Match reel",function() v.history(e) end,true)
        button(c,217,297,168,"Rewards",function() v.rewards("maps",e) end)
        stat(c,607,154,152,"Honor / hour",v.digits(e.rates.hour))
        stat(c,761,154,143,"RP / hour",v.digits(e.rates.rpHour))
        stat(c,905,154,144,"Avg. queue",e.queue)
        stat(c,1051,154,143,"Marks",v.digits(e.marks))
        c:label(607,232,313,28,e.tier or "Standing unavailable",17)
        right(c,924,232,265,28,e.amount or "",16,"dim")
        c:bar(607,269,582,6,e.rep,"mint")
        c:hit(607,227,582,58,nil,e.detail)
        c:label(608,303,578,37,e.objectives,17)
        c:hit(608,299,578,53,nil,e.objectives)
        records(c,v,e)
        return
    end
    for i,map in ipairs(v.maps) do
        local x=26+(i-1)*296
        picture(c,map,x,149,279,135)
        c:rect(x,284,279,217,"card")
        c:label(x+15,293,251,31,map.name,21)
        c:label(x+15,328,251,24,map.games.." played   •   "..map.rate.." win rate",16,"dim")
        c:hit(x,149,279,208,function() v.map(map) end,"Open map")
        for j,k in ipairs({{"Honor / hour",v.digits(map.rates.hour),map.rates.honorN.." timed rewards"},
            {"RP / hour",v.digits(map.rates.rpHour),map.rates.rpN.." timed rewards"},{"Avg. queue",map.queue,map.summary.q.." recorded waits"}}) do
            local y=362+j*32-32
            c:label(x+15,y,128,31,k[1],16,"dim")
            right(c,x+144,y,120,31,k[2],17)
            c:hit(x+15,y,249,31,nil,k[3])
        end
        button(c,x+14,464,249,"Compare records",function() v.records(map) end)
    end
    c:label(28,534,1106,35,"Best honor pace     /     "..v.bestHonor,19)
    c:label(28,574,1106,35,"Best RP pace          /     "..v.bestRP,19)
end
