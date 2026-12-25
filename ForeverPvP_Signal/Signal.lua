local addon,D=...
D.title,D.caption,D.icon="Signal","PvP analytics","Scoreboard"
D.width,D.height=1184,710
D.font="Fonts\\ARIALN.TTF"
D.palette={
    bg="121213",nav="0C0C0D",card="18181A",raised="242426",hover="2E2E31",
    track="313135",active="292A2E",text="F2F2F3",sub="B9BABF",dim="96989F",
    blue="8CB4FF",mint="70D9AC",gold="F1BF77",red="FF888A",violet="C2A0FF",dark="0F0F10",
}
local floor,min,max=math.floor,math.min,math.max
local X,W=276,884
local pages={}
local colors={"blue","violet","mint","gold"}
local mapIcon={Frost="Tower",Basin="Mill",Pines="Season",Isles="Ship"}
local function center(c,x,y,w,h,t,size,tint)
    return c:label(x,y,w,h,t,size or 14,tint or "text","CENTER")
end
local function right(c,x,y,w,h,t,size,tint)
    return c:label(x,y,w,h,t,size or 14,tint or "sub","RIGHT")
end
local function line(c,x,y,w)
    c:rect(x,y,w,1,"2C2C2F",-2)
end
local function dot(c,x,y,r,tint)
    c:art("Disc",x-r,y-r,2*r,2*r,tint,3)
end
local function logo(c,x,y)
    for i,h in ipairs({7,14,21,12}) do
        c:rect(x+(i-1)*5,y+21-h,3,h,i==3 and "blue" or "text",2)
    end
end
local function panel(c,x,y,w,h)
    c:card(x,y,w,h,"2D2D30",-7)
    c:card(x+1,y+1,w-2,h-2,"card",-6)
end
local function btn(c,x,y,w,h,title,fn,selected,tip,icon)
    c:card(x,y,w,h,selected and "DCE8FF" or "raised",-3)
    local tint=selected and "101B30" or fn and "text" or "dim"
    if icon then c:icon(icon,x+10,y+floor((h-14)/2),14,tint) end
    local pad=icon and 23 or 0
    center(c,x+pad+2,y,w-pad-4,h,title,14,tint)
    if fn or tip then c:hit(x,y,w,h,fn,tip) end
end
local function iconBtn(c,x,y,w,h,icon,fn,tip,active)
    if active then c:card(x,y,w,h,"active",-3) end
    c:icon(icon,x+floor((w-16)/2),y+floor((h-16)/2),16,active and "white" or fn and "sub" or "54555B")
    if fn then c:hit(x,y,w,h,fn,tip) end
end
local function segments(c,x,y,w,choices,current,selectOne)
    local step=w/#choices
    c:card(x,y,w,32,"1C1C1E",-5)
    for i,t in ipairs(choices) do
        local l=x+floor((i-1)*step)
        local width=x+floor(i*step)-l
        if current==i then c:card(l+2,y+2,width-4,28,"36363A",-3) end
        center(c,l+2,y+2,width-4,28,t,14,current==i and "white" or "sub")
        c:hit(l,y,width,32,function() selectOne(i) end)
    end
end
local function pager(c,x,y,rows,first,last,prev,nextPage)
    right(c,x,y,112,30,#rows==0 and "0" or first.." – "..last.."  /  "..#rows,13)
    iconBtn(c,x+118,y,28,30,"Left",prev,"Previous page")
    iconBtn(c,x+146,y,28,30,"Right",nextPage,"Next page")
end
local function paginate(c,v,rows,n,key,x,y)
    local a,b,prev,nextPage=v.slice(key,rows,n)
    pager(c,x,y,rows,a,b,prev,nextPage)
    return a,b
end
local function empty(c,x,y,w,title,hint)
    center(c,x,y,w,30,title,17)
    if hint then center(c,x,y+31,w,24,hint,14,"dim") end
end
local function meter(c,x,y,w,ratio,tint)
    c:rect(x,y,w,5,"track",-3)
    if ratio and ratio>0 then c:rect(x,y,max(1,floor(w*min(1,ratio))),5,tint or "blue",-1) end
end
local function result(outcome)
    return outcome=="Win" and "mint" or outcome=="Loss" and "red" or "dim"
end
D.ui={center=center,right=right,line=line,panel=panel,btn=btn,iconBtn=iconBtn,segments=segments,
    meter=meter,dot=dot,logo=logo,pager=pager,result=result,empty=empty}

-- The rail always changes tools. The adjacent pane changes the scope within a tool.
local links={
    {"home","Overview","Overview"},{"maps","Battlegrounds","Maps"},{"history","Match log","History"},
    {"gear","Rewards","Gear"},{"quests","Weekly quests","Field"},{"world","World PvP","Players"},
    {"records","Personal bests","Ranks"},{"settings","Settings","Settings"},{"designs","Interfaces","Ledger"},
}
local names={match="Scoreboard",characters="Characters",find="Find"}
for _,link in ipairs(links) do names[link[1]]=link[2] end
local function side(c,y,title,fn,icon,active,extra,tint)
    if active then c:card(59,y,184,32,"active",-3) end
    if icon then c:icon(icon,70,y+9,14,active and "text" or "sub")
    else dot(c,77,y+16,3,tint or "dim") end
    c:label(95,y,extra and 102 or 140,32,title,15,active and "white" or "sub")
    if extra then right(c,198,y,36,32,extra,13,tint) end
    c:hit(59,y,184,32,fn,title)
end
local function section(c,y,title)
    c:label(70,y,172,26,title,13,"dim")
end
local function sidebar(c,v)
    local page=v.page
    local selected=page=="match" and "history" or page
    c:rect(0,0,D.width,43,"nav",-8)
    c:rect(0,43,50,667,"nav",-8)
    c:rect(50,43,201,667,"101011",-8)
    c:rect(251,43,1,667,"252528",-7)
    line(c,0,42,D.width)
    logo(c,16,10)
    c:label(49,0,71,42,"Signal",19)
    c:hit(0,0,120,42,function() v.go("home") end,"Dashboard")
    iconBtn(c,125,5,32,32,"Left",v.back,"Back")
    c:card(166,5,180,32,"212123",-4)
    c:label(181,5,153,32,names[page] or "Overview",15)
    c:card(782,6,171,30,"raised",-3)
    dot(c,800,19,6,"sub")
    c:art("Disc",796,15,8,8,"raised",4)
    for i=0,4 do c:rect(803+i,22+i,2,2,"sub",5) end
    center(c,808,6,142,30,"Find in workspace")
    c:hit(782,6,171,30,function() v.go("find") end,"Find tools, maps and matches")
    dot(c,978,21,4,v.offline and "gold" or "mint")
    c:label(991,0,110,42,v.name,15)
    c:icon("Characters",1114,14,14,"sub")
    c:hit(963,3,179,36,function() v.go("characters") end,v.offline and "Viewing saved character" or "Switch character")
    iconBtn(c,1145,4,34,34,"Close",v.close,"Close")
    for i,item in ipairs(links) do
        local y=i<=7 and 55+(i-1)*43 or i==8 and 658 or 615
        iconBtn(c,7,y,36,36,item[3],function() v.go(item[1]) end,item[2],item[1]==selected)
    end
    c:label(70,56,169,32,"Forever PvP",19)
    if page=="settings" then
        section(c,101,"Preferences")
        for i,g in ipairs(v.groups) do
            side(c,132+(i-1)*35,g.title,function() v.settings(i) end,g.icon,i==v.group)
        end
        section(c,430,"Layout")
        for i,t in ipairs({"Battle HUD","Battle alerts","Threat tracker"}) do
            side(c,457+(i-1)*35,t,function() v.edit(i) end,"MoveCursor")
        end
    elseif page=="gear" then
        section(c,101,"Collections")
        for i,scope in ipairs({"ranks","honor","sets","favorites"}) do
            local title=({"Rank gear","Honor gear","Epic sets","Favorites"})[i]
            side(c,132+(i-1)*35,title,function() v.rewards(scope) end,({"Ranks","Honor","Gear","Check"})[i],v.scope==scope)
        end
        section(c,291,"Faction vendors")
        for i,m in ipairs(v.maps) do
            side(c,324+(i-1)*35,m.name,function() v.rewards("maps",m) end,
                mapIcon[m.scene],v.filters[1].value==m.name)
        end
    else
        section(c,99,"Analytics")
        for i,k in ipairs({1,2,3,7}) do
            local item=links[k]
            side(c,130+(i-1)*34,item[2],function() v.go(item[1]) end,item[3],item[1]==selected and not v.focus)
        end
        section(c,280,"Battlegrounds")
        for i,m in ipairs(v.maps) do
            side(c,310+(i-1)*34,m.name,function()
                if selected=="history" then v.history(m) elseif page=="records" then v.records(m) else v.map(m) end
            end,nil,m==v.focus,tostring(m.summary.n),colors[i])
        end
        section(c,461,"Player")
        for i=4,6 do
            local item=links[i]
            side(c,491+(i-4)*34,item[2],function() v.go(item[1]) end,item[3],item[1]==selected)
        end
    end
    line(c,68,609,165)
    c:label(69,620,92,25,v.rank and "Rank "..v.rank or "Unranked",15)
    right(c,162,620,72,25,v.offline and "Saved" or "Live",13,v.offline and "gold" or "mint")
    meter(c,69,652,165,v.rank==14 and 1 or v.threshold and v.threshold>0 and v.step and v.step/v.threshold,"blue")
    c:label(69,663,166,26,v.digits(v.honor).." honor",14,"sub")
    local goal=v.goal
    local tip=v.rankTip.."|n"..v.digits(v.rp).." RP"
    if goal.reward then
        tip=tip.."|n|n"..goal.title.."  •  "..goal.reward.."|n"..goal.progress
        if goal.estimate then tip=tip.."|n"..v.periods[v.period].."  •  "..goal.estimate end
    end
    c:hit(62,613,180,84,function() v.rewards("ranks") end,tip)
end
local function title(c,v,text,range)
    c:label(X,56,range and 415 or 544,43,text,26)
    if range then segments(c,710,62,450,v.periods,v.period,v.setPeriod) end
end
local function queue(c,v,x,y)
    btn(c,x,y,151,28,v.queued and "Including queues" or "Play time only",v.toggleQueue,false,
        "Click to change how hourly rates are calculated. Queue rates require a known wait.",v.queued and "Check" or "Clock")
end

-- The texture carries one narrow stroke and a fading fill below it. Sampling
-- it between two heights draws a segment in one pooled texture. A missing
-- sample breaks the line instead of suggesting a measured value of zero.
local seriesPath="Interface\\AddOns\\"..addon.."\\Series.tga"
local function segment(c,x,y,width,height,a,b,tint)
    local t=c:rect(x,y,width,height,tint,0)
    t:SetTexture(seriesPath)
    local l,r=.5-a/320,.5-b/320
    t:SetTexCoord(.25,l,.25,l+height/320,.75,r,.75,r+height/320)
end
local metric=1
local measures={
    {"Honor / hour","hour","Honor","Honor per hour"},
    {"RP / hour","rpHour","Ranks","Rank points per hour"},
    {"Win rate","winPct","Battle","Win rate over the last 5 matches"},
    {"Avg. queue","wait","Clock","Queue time per match"},
}
local function format(v,i,n)
    if n==nil then return "—" end
    if i==3 then return string.format("%.0f%%",n) end
    if i==4 then return v.clock(n) end
    return v.digits(floor(n+.5))
end
local function kpis(c,v,s)
    local rates=v.queued and s.farm or s
    local qty=rates.honorN or rates.timed
    local values={rates.hour,rates.rpHour,s.winPct,s.q>0 and s.wait/s.q or nil}
    local notes={v.digits(v.queued and rates.honor or s.h).." honor  /  "..qty.." timed",
        v.digits(rates.rp).." RP  /  "..rates.rpN.." timed",s.w.." wins  /  "..s.l.." losses",s.q.." known waits"}
    for i,desc in ipairs(measures) do
        local x=X+(i-1)*224
        local active=metric==i
        c:card(x,113,212,97,active and colors[i] or "303033",-7)
        c:card(x+1,114,210,95,active and "212329" or "card",-6)
        c:icon(desc[3],x+16,127,14,colors[i])
        c:label(x+39,122,165,24,desc[1],15,active and "text" or "sub")
        c:label(x+16,147,184,34,format(v,i,values[i]),29)
        c:label(x+16,182,188,21,notes[i],13,"dim")
        c:hit(x,113,212,97,function() metric=i; v.refresh() end,
            "Chart "..desc[4]:lower().."|n"..notes[i].."|nRecorded matches only")
    end
end
local function chart(c,v,s)
    panel(c,X,224,W,225)
    local points=v.series(s,v.queued)
    local key,tint=measures[metric][2],colors[metric]
    dot(c,X+21,247,4,tint)
    c:label(X+35,232,374,30,measures[metric][4],17)
    right(c,702,232,280,30,#points>0 and ("Latest "..#points.."  /  "..s.n.." recorded") or "No matches",14)
    queue(c,v,994,233)
    local high,count=0,0
    for _,p in ipairs(points) do
        if p[key] then high=max(high,p[key]); count=count+1 end
    end
    if count==0 then
        empty(c,X,309,W,s.n>0 and "No measured values for this metric" or "No recorded matches",
            s.n>0 and v.queued and metric<3 and "Try play time only to include matches without a recorded queue." or "Choose another metric or time range.")
        return
    end
    local scale=metric==3 and 100 or metric==4 and max(60,math.ceil(high/60)*60)
        or max(4,math.ceil(high/(high>1600 and 400 or 40))*(high>1600 and 400 or 40))
    local top,height=280,124
    local left,span=352,772
    for i=0,4 do
        local y=top+height*i/4
        right(c,X+4,y-10,52,20,format(v,metric,scale*(4-i)/4),12,"dim")
        c:rect(left-8,y,span+16,1,i==4 and "424246" or "2B2B2F",-4)
    end
    local step=span/max(1,#points-1)
    local previous,prior
    for i,p in ipairs(points) do
        local m=p.match
        local x=left+(#points==1 and span/2 or floor(step*(i-1)))
        local n=p[key]
        local y=n and height*(1-n/scale)
        if previous and y then segment(c,prior,top-3,x-prior,height+6,previous+3,y+3,tint) end
        if y then
            dot(c,x,top+y,4,tint)
            c:art("Disc",x-2,top+y-2,4,4,"card",4)
        else
            c:rect(x-3,top+height-1,6,2,"dim",1)
        end
        local a=i==1 and left-9 or left+floor((i-1.5)*step)
        local b=i==#points and left+span+9 or left+floor((i-.5)*step)
        local stamp=v.stamp(m.ended)
        c:hit(a,270,b-a,141,function() v.match(m) end,
            m.map.."  •  "..(m.result or "Unknown").."|n"..stamp.."|n"..measures[metric][4].."  "..format(v,metric,n)
                .."|n"..v.honorText(m).." honor  /  "..v.digits(m.rp).." RP|nOpen scoreboard")
        if #points==1 then center(c,x-75,415,150,22,stamp,13,"dim")
        elseif i==1 then c:label(left-8,415,151,22,stamp,13,"dim")
        elseif i==#points then right(c,x-143,415,151,22,stamp,13,"dim") end
        previous,prior=y,x
    end
    if #points>1 then center(c,X+259,415,366,22,"Select a point to inspect the match",13,"dim") end
end

local function recordRows(c,v,rows,x,y,w,step)
    for i,row in ipairs(rows) do
        local top=y+(i-1)*step
        local m=row.match
        c:label(x,top,w-138,step,row.label,15,"sub")
        right(c,x+w-134,top,111,step,row.value,16,"text")
        if m then
            c:icon("Right",x+w-13,top+(step-12)/2,12,"dim")
            c:hit(x,top,w,step,function() v.match(m) end,m.map.."|n"..v.stamp(m.ended))
        end
        if i<#rows then line(c,x,top+step-1,w) end
    end
end
local function recent(c,v,s,m)
    local x=755
    panel(c,x,463,405,223)
    c:label(x+16,471,200,30,"Recent matches",17)
    right(c,x+230,471,157,30,"View all  >",14,"blue")
    c:hit(x,463,405,43,function() v.history(m) end,"Open match log")
    if s.n==0 then empty(c,x,546,405,"No matches yet") end
    for i=1,min(s.n,4) do
        local row,y=s.matches[i],506+(i-1)*43
        line(c,x+16,y,373)
        dot(c,x+22,y+21,4,result(row.result))
        c:label(x+36,y,147,43,row.map,15)
        c:label(x+184,y,79,43,row.result,14,result(row.result))
        right(c,x+265,y,119,43,v.honorText(row).." honor",14)
        c:hit(x+6,y,393,43,function() v.match(row) end,v.stamp(row.ended).."|nOpen scoreboard")
    end
end
local function overview(c,v)
    local m=v.focus
    local s=m and m.summary or v.s
    title(c,v,m and m.name or "Performance",true)
    kpis(c,v,s)
    chart(c,v,s)
    panel(c,X,463,465,223)
    if m then
        c:label(X+16,471,213,30,"Battleground details",17)
        btn(c,X+287,470,162,28,"Faction rewards",function() v.rewards("maps",m) end,false,nil,"Gear")
        c:item(X+16,516,28,m.id)
        c:label(X+53,513,153,32,v.digits(m.marks).." marks",16)
        right(c,X+207,513,240,32,m.tier,15,"mint")
        meter(c,X+16,553,431,m.rep,"mint")
        c:label(X+16,562,431,26,m.amount,14,"sub")
        c:hit(X+48,504,400,86,nil,m.detail)
        c:label(X+16,591,431,33,m.objectives,14)
        c:hit(X+16,591,431,34,nil,m.objectives)
        btn(c,X+16,637,204,32,"Personal bests",function() v.records(m) end,false,nil,"Ranks")
        btn(c,X+230,637,218,32,"Compare battlegrounds",function() v.map(nil) end,false,nil,"Maps")
    else
        c:label(X+16,471,221,30,"Battlegrounds",17)
        right(c,X+240,471,207,30,"Win rate   /   Matches",13)
        c:hit(X,463,465,43,function() v.map(nil) end,"Compare battlegrounds")
        for i,map in ipairs(v.maps) do
            local a,y=map.summary,506+(i-1)*43
            line(c,X+16,y,431)
            c:icon(mapIcon[map.scene],X+18,y+13,17,colors[i])
            c:label(X+47,y,149,43,map.name,15)
            meter(c,X+200,y+19,128,a.winPct and a.winPct/100,colors[i])
            right(c,X+333,y,59,43,a.rate,15,"text")
            right(c,X+396,y,51,43,tostring(a.n),15)
            c:hit(X+6,y,453,43,function() v.map(map) end,map.name.."|n"..a.w.." wins, "..a.l.." losses|nOpen dashboard")
        end
    end
    recent(c,v,s,m)
end
pages.home=overview

function pages.maps(c,v)
    if v.focus then return overview(c,v) end
    title(c,v,"Battlegrounds",true)
    panel(c,X,114,W,103)
    c:label(X+16,125,337,23,"Highest honor / hour",14,"dim")
    c:label(X+16,151,337,42,v.bestHonor,19)
    c:label(X+366,125,332,23,"Highest RP / hour",14,"dim")
    c:label(X+366,151,332,42,v.bestRP,19)
    queue(c,v,990,151)
    for i,col in ipairs({"Map","Reputation","Marks","Win rate","Avg. queue","Honor / h","RP / h"}) do
        c:label(X+({16,203,387,471,552,653,768})[i],235,({184,170,75,80,95,101,92})[i],27,col,14,"dim")
    end
    for i,m in ipairs(v.maps) do
        local y=266+(i-1)*104
        local a=m.summary
        line(c,X,y,W)
        c:icon(mapIcon[m.scene],X+15,y+25,20,colors[i])
        c:label(X+42,y+19,160,29,m.name,16)
        c:label(X+16,y+50,184,27,m.games.." "..(m.lifetime and "lifetime games" or "games"),14,"sub")
        c:label(X+203,y+18,172,26,m.tier,15)
        meter(c,X+203,y+49,147,m.rep,colors[i])
        c:label(X+203,y+58,175,25,m.amount,13,"sub")
        c:item(X+383,y+34,28,m.id)
        c:label(X+414,y,52,103,v.digits(m.marks),15)
        c:label(X+471,y,80,103,m.rate,16)
        c:label(X+552,y,93,103,m.queue,16)
        for j,key in ipairs({"hour","rpHour"}) do
            local x=X+653+(j-1)*115
            local n=j==1 and m.rates.honorN or m.rates.rpN
            c:label(x,y+21,94,32,v.digits(m.rates[key]),18,j==1 and "blue" or "violet")
            c:label(x,y+54,94,24,n.." timed",13,"dim")
        end
        c:icon("Right",X+866,y+44,14,"dim")
        c:hit(X,y,377,103,function() v.map(m) end,m.detail or "View dashboard")
        c:hit(X+414,y,470,103,function() v.map(m) end,a.n.." recorded matches|nView dashboard")
    end
end

function pages.records(c,v)
    local m=v.focus
    local s=m and m.summary or v.s
    title(c,v,m and m.name.."  /  Records" or "Personal bests",true)
    panel(c,X,114,445,375)
    c:label(X+18,125,392,30,"Open the match behind a record",17)
    recordRows(c,v,m and m.bests or v.bests,X+18,163,409,61)
    panel(c,737,114,423,375)
    c:label(756,125,368,30,"Period summary",17)
    local elapsed=string.format("%dh %02dm",floor(s.sec/3600),floor(s.sec/60)%60)
    local stats={
        {"Recorded matches",s.n},{"Time with known honor",s.timed>0 and elapsed or "—"},{"Honor in timed matches",v.digits(s.h)},
        {"RP in timed matches",v.digits(s.rp)},{"Reputation",v.digits(s.repGained)},
        {"Final blows",s.k},{"Honorable kills",s.hk},{"Deaths",s.d},
    }
    for i,r in ipairs(stats) do
        local y=163+(i-1)*38
        c:label(756,y,218,37,r[1],15,"sub")
        right(c,977,y,162,37,r[2],16,"text")
        if i<#stats then line(c,756,y+37,383) end
    end
    panel(c,X,505,W,179)
    local src=m or v
    c:label(X+18,519,577,32,src.lifetime and "Lifetime record from the game" or "Record for this period",17)
    btn(c,971,519,169,32,"Match log",function() v.history(m) end,false,nil,"History")
    local details={{"Games",src.games},{"Wins",src.wins,"mint"},{"Losses",src.losses,"red"},{"Win rate",src.rate,"blue"}}
    for i,r in ipairs(details) do
        local x=X+18+(i-1)*211
        c:label(x,569,192,25,r[1],14,"dim")
        c:label(x,595,192,35,r[2],24,r[3])
    end
    local note=m and m.objectives or "Hover for combat totals from complete scoreboards."
    c:label(X+18,641,843,25,note,14,"sub")
    c:hit(X+10,636,W-20,39,nil,m and note or v.performanceTip)
end

local function stamp(v,m) return m.ended and v.stamp(m.ended) or "—" end
local function summary(c,x,y,w,items)
    local pitch=floor(w/#items)
    for i,r in ipairs(items) do
        local a=x+(i-1)*pitch
        if i>1 then c:rect(a,y+6,1,44,"track",-1) end
        center(c,a+2,y,pitch-4,23,r[1],13,"dim")
        center(c,a+2,y+24,pitch-4,30,r[2],18,r[3])
    end
end
local inspect,matchMode
function pages.history(c,v)
    title(c,v,v.focus and v.focus.name.."  /  Log" or "Match log",true)
    local matches=v.matches
    segments(c,X,113,283,v.results,v.result,v.setResult)
    if v.focus then btn(c,572,113,171,32,"All battlegrounds",function() v.history(nil) end,false,nil,"Left") end
    local a,b=paginate(c,v,matches,9,"log",986,114)
    if #matches==0 then empty(c,X,310,W,"No matches found","Try a different result, time range or battleground."); return end
    local cursor=a
    for i=a,b do if matches[i].ended==inspect then cursor=i end end
    panel(c,X,159,394,528)
    c:label(X+15,166,225,30,"Battle",14,"dim")
    right(c,X+244,166,133,30,"Honor",14)
    for i=a,b do
        local row,y=matches[i],199+(i-a)*53
        if i==cursor then c:card(X+6,y,382,51,"active",-3) end
        dot(c,X+22,y+17,4,result(row.result))
        c:label(X+36,y+3,222,25,row.map,16)
        c:label(X+36,y+28,222,19,stamp(v,row),13,"dim")
        right(c,X+260,y+3,116,25,v.honorText(row),16,"text")
        right(c,X+260,y+28,116,19,row.result,13,result(row.result))
        c:hit(X+6,y,382,51,function(button)
            if button=="RightButton" then v.match(row) else inspect=row.ended; v.refresh() end
        end,"Inspect match|nRight-click for scoreboard")
    end
    local m=matches[cursor]
    panel(c,684,159,476,528)
    c:label(705,177,315,38,m.map,23)
    right(c,1024,177,114,38,m.result,17,result(m.result))
    c:label(705,217,423,26,stamp(v,m)..(m.joinedLate and "    •    Late join" or ""),14,"sub")
    line(c,704,263,436)
    summary(c,704,280,436,{{"Duration",v.clock(m.duration)},{"Queue",v.clock(m.wait)},{"Honor",v.honorText(m),"blue"},{"RP",v.digits(m.rp),"violet"}})
    local fields={{"Final blows",m.killingBlows},{"Honorable kills",m.honorableKills},{"Deaths",m.deaths},
        {"Damage",m.damageDone},{"Healing",m.healingDone},{"Reputation",m.repGained}}
    for j,f in ipairs(fields) do
        local y=360+(j-1)*41
        line(c,704,y,436)
        c:label(705,y,213,40,f[1],15,"sub")
        right(c,920,y,219,40,v.digits(f[2]),16,"text")
    end
    btn(c,704,632,211,36,"Scoreboard",function() matchMode=1; v.match(m) end,true,nil,"Scoreboard")
    btn(c,925,632,215,36,"Timeline",function() matchMode=2; v.match(m) end,false,nil,"Clock")
end

function pages.match(c,v)
    local m=v.m
    if not m then empty(c,X,300,W,"No saved match"); return end
    title(c,v,m.map)
    btn(c,979,61,181,32,"Back to report",v.back,false,nil,"Left")
    c:label(X,102,859,25,(m.result or "Unknown").."    /    "..stamp(v,m).."    /    "..v.clock(m.duration).." elapsed    /    "..v.clock(m.wait).." queue"..(m.joinedLate and "    /    Late join" or ""),15,result(m.result))
    panel(c,X,141,W,78)
    summary(c,X+7,152,W-14,{{"Final blows",m.killingBlows},{"HK",m.honorableKills},{"Deaths",m.deaths},
        {"Damage",v.digits(m.damageDone)},{"Healing",v.digits(m.healingDone)},{"Honor",v.honorText(m),"blue"},
        {"RP",v.digits(m.rp),"violet"},{"Rep",v.digits(m.repGained)}})
    c:hit(X,141,W,78,nil,v.matchTip)
    local tab=matchMode or 1
    segments(c,X,235,272,{"Scoreboard","Timeline"},tab,function(i) matchMode=i; v.refresh() end)
    if tab==1 then segments(c,563,235,254,v.teams,v.team,v.setTeam) end
    local rows=tab==1 and v.roster or v.timeline
    local a,b=paginate(c,v,rows,9,"detail"..tab,986,236)
    local function cells(y,r)
        local labels={"Player","KB","HK","Deaths","Damage","Healing","Honor"}
        local values=r and {r.name,r.killingBlows,r.honorableKills,r.deaths,v.digits(r.damageDone),v.digits(r.healingDone),v.digits(r.honorGained)} or labels
        local tint=r and (r.faction==1 and "blue" or r.faction==0 and "red" or "text") or "dim"
        c:label(X+4,y,249,31,values[1],15,tint)
        for i=2,7 do right(c,X+256+(i-2)*104,y,100,31,values[i],14,r and "text" or "dim") end
    end
    if tab==1 then cells(280)
    else c:label(X+4,280,860,31,"Time                 Event",14,"dim") end
    if #rows==0 then empty(c,X,419,W,tab==1 and "No roster recorded" or "No events recorded") end
    for i=a,b do
        local r,y=rows[i],312+(i-a)*32
        line(c,X,y,W)
        if tab==1 then cells(y,r)
        else
            c:label(X+4,y,93,31,r.when,14,"sub")
            c:label(X+99,y,W-103,31,r.text,14)
        end
        c:hit(X,y,W,31,nil,r.tip or r.text)
    end
    line(c,X,611,W)
    c:label(X,628,118,39,"Entry gear",15,"sub")
    if #v.loadout==0 then c:label(X+125,628,439,39,"No equipment recorded",14,"dim") end
    for i,id in ipairs(v.loadout) do c:item(X+117+(i-1)*31,633,29,id) end
    btn(c,996,630,164,34,"Rewards & objectives",nil,false,v.matchTip)
end

function pages.quests(c,v)
    title(c,v,"Weekly quests")
    btn(c,932,61,228,32,"Find Wizzik Dustfizz",v.questMap,true,"Gadgetzan • Tanaris 51.8, 27.2","Maps")
    c:label(X,107,W,30,v.questSummary.."    /    Level 60    /    Gadgetzan, Tanaris",15,"sub")
    local a,b=paginate(c,v,v.quests,10,"quests",986,146)
    c:label(X+12,146,682,30,"Field of Honor",17)
    for i=a,b do
        local q,y=v.quests[i],184+49*(i-a)
        if q.current then c:card(X,y,W,48,"active",-3) else line(c,X,y,W) end
        dot(c,X+18,y+24,4,q.color)
        c:label(X+35,y,74,48,"Week "..q.week,14,"sub")
        c:label(X+113,y,431,48,q.title,15)
        right(c,X+546,y,136,48,q.reward,15,"violet")
        right(c,X+688,y,180,48,q.status,15,q.color)
        c:hit(X,y,W,48,v.questMap,q.title.."|n"..q.status.."|nShow quest giver")
    end
end

function pages.gear(c,v)
    title(c,v,"Rewards")
    v.search(796,60,243,32)
    btn(c,1051,60,109,32,"Reset filters",v.resetFilters,false)
    for i,filter in ipairs(v.filters) do
        local x,y=X+((i-1)%4)*224,113+floor((i-1)/4)*58
        c:card(x,y,212,52,"raised",-4)
        c:label(x+12,y+4,177,19,filter.label,13,"dim")
        c:label(x+12,y+23,177,25,filter.value,15)
        c:icon("Right",x+189,y+20,12,"dim")
        c:hit(x,y,212,52,filter.change,filter.tip)
    end
    c:label(X,233,699,32,v.favoriteCost,15,"blue")
    c:hit(X,233,699,32,function() v.rewards("favorites") end,v.favoriteTip)
    local a,b=paginate(c,v,v.items,7,"rewards",986,234)
    for i,t in ipairs({"Item","Requirement","Cost","Parts","Save"}) do
        c:label(X+({51,307,513,747,836})[i],274,({251,199,230,85,46})[i],25,t,14,"dim")
    end
    if #v.items==0 then empty(c,X,424,W,"No items in this view","Change collections or reset the filters.") end
    for i=a,b do
        local item,y=v.items[i],302+55*(i-a)
        line(c,X,y,W)
        c:item(X+2,y+7,41,item.id)
        for j,r in ipairs({{51,252,item.name,item.slot},{307,201,item.requirement,item.gain,"mint"},{513,229,item.price,item.short,"red"}}) do
            c:label(X+r[1],y+3,r[2],25,r[3],15)
            c:label(X+r[1],y+28,r[2],22,r[4] or "",13,r[5] or "dim")
        end
        c:hit(X+48,y,695,54,nil,item.tip)
        for j,id in ipairs(item.components) do c:item(X+746+(j-1)*35,y+11,31,id) end
        iconBtn(c,1108,y+10,40,34,item.saved and "Check" or "Plus",item.favorite,
            item.saved and "Remove favorite" or "Save favorite",item.saved)
    end
end

local marking
local function reasons(c,v,e)
    c:label(X,163,851,31,e.name,22,e.color)
    c:label(X,197,851,32,e.identity.."    /    "..e.zone,15,"sub")
    c:label(X,265,851,33,"Choose a Kill on Sight reason",18)
    local function apply(reason)
        marking=nil
        e.mark(reason)
    end
    for i,r in ipairs(v.reasons) do
        btn(c,X+448*((i-1)%2),310+floor((i-1)/2)*54,436,45,r,function() apply(r) end,e.reason==r)
    end
    if e.reason then btn(c,X,604,168,34,"Remove mark",function() apply(nil) end,false,nil,"Minus") end
    btn(c,1028,604,132,34,"Cancel",function() marking=nil; v.refresh() end)
end
function pages.world(c,v)
    title(c,v,"World PvP")
    segments(c,X,112,434,v.worldTabs,v.worldTab,function(i) marking=nil; v.world(i) end)
    if marking then
        for _,e in ipairs(v.enemies) do if e.guid==marking then return reasons(c,v,e) end end
        marking=nil
    end
    v.search(882,60,278,32)
    if v.filtered then btn(c,727,112,161,32,"Clear player filter",function() v.world(1) end) end
    local a,b=paginate(c,v,v.enemies,9,"world",986,113)
    if #v.enemies==0 then empty(c,X,339,W,"No players found","Check your search or try another list.") end
    for i=a,b do
        local e,y=v.enemies[i],163+(i-a)*58
        line(c,X,y,W)
        dot(c,X+8,y+28,4,e.reason and "red" or "dim")
        c:label(X+23,y+4,181,24,e.name,16,e.color)
        c:label(X+23,y+28,181,24,e.identity,13,"dim")
        c:label(X+209,y+4,261,24,e.zone,15)
        c:label(X+209,y+28,261,24,e.when,13,"dim")
        local status=e.total and (e.total.." fights    /    "..e.wins.." wins    /    "..e.deaths.." deaths") or e.result
        c:label(X+479,y+4,254,24,status,15)
        c:label(X+479,y+28,254,24,e.reason or "",14,"red")
        c:hit(X,y,740,57,e.encounters,e.tip.."|nView all encounters")
        btn(c,1028,y+11,132,35,e.reason and "Edit mark" or "Mark player",function() marking=e.guid; v.refresh() end)
    end
end
function pages.settings(c,v)
    title(c,v,v.groups[v.group].title)
    local a,b=paginate(c,v,v.options,9,"options"..v.group,986,61)
    c:label(X,106,W,28,"Select a setting to change it. Right-click to cycle back.",14,"dim")
    for i=a,b do
        local r,y=v.options[i],148+(i-a)*59
        line(c,X,y,W)
        c:label(X+6,y+4,564,25,r.label,16)
        c:label(X+6,y+29,564,23,r.detail,14,"sub")
        local edge=r.play and 1107 or 1158
        if r.on~=nil then
            local x=edge-58
            c:art("Strip",x,y+19,48,21,r.on and "blue" or "track",-3)
            dot(c,x+(r.on and 37 or 11),y+29,8,r.on and "dark" or "sub")
            right(c,860,y,x-871,58,r.value,15,r.on and "blue" or "dim")
        else right(c,855,y,edge-863,58,r.value,15,r.change and "blue" or "dim") end
        c:hit(X,y,edge-X,58,r.change,r.label.."|n"..r.detail)
        if r.play then iconBtn(c,1118,y+11,40,36,"Play",r.play,"Play sample",true) end
    end
end
function pages.designs(c,v)
    title(c,v,"Interface suites")
    c:label(X,103,W,32,"Switch outside combat. Your matches, favorites and settings carry over.",15,"sub")
    local a,b=paginate(c,v,v.designs,6,"designs",986,62)
    for i=a,b do
        local d,y=v.designs[i],157+(i-a)*85
        panel(c,X,y,W,74)
        c:icon(d.icon,X+21,y+24,26,d.active and "blue" or "sub")
        c:label(X+70,y+8,511,31,d.title,19)
        c:label(X+70,y+39,511,25,d.caption,14,"sub")
        right(c,X+590,y,268,74,d.active and "Selected" or "Switch  >",15,d.active and "mint" or "text")
        c:hit(X,y,W,74,d.choose)
    end
end
function pages.characters(c,v)
    title(c,v,"Characters")
    local a,b=paginate(c,v,v.characters,10,"characters",986,62)
    for i=a,b do
        local entry,y=v.characters[i],119+(i-a)*56
        line(c,X,y,W)
        dot(c,X+13,y+27,4,entry.team==1 and "blue" or "red")
        c:label(X+36,y,436,55,entry.name,17)
        right(c,X+482,y,376,55,entry.selected and "Viewing  •  Back" or "Open dashboard  >",15,entry.selected and "blue" or "sub")
        c:hit(X,y,W,55,entry.selected and v.back or entry.choose)
    end
end
function pages.find(c,v)
    title(c,v,"Find in workspace")
    v.search(793,60,367,32,"Search tools, maps and matches")
    local q=v.query:lower()
    local rows={}
    local function add(text,kind,icon,fn)
        if (text.." "..kind):lower():find(q,1,true) then rows[#rows+1]={text,kind,icon,fn} end
    end
    for _,link in ipairs(links) do add(link[2],"Tool",link[3],function() v.go(link[1]) end) end
    add("Edit HUD","Layout","MoveCursor",function() v.edit(1) end)
    add("Switch character","Account","Characters",function() v.go("characters") end)
    for _,m in ipairs(v.maps) do add(m.name,"Dashboard","Maps",function() v.map(m) end) end
    for _,m in ipairs(v.s.matches) do
        add(m.map.."    /    "..(m.result or "Unknown").."    /    "..stamp(v,m),"Match","History",function() v.match(m) end)
    end
    c:label(X,107,680,30,v.periods[v.period].."    /    "..v.name,15,"dim")
    local a,b=paginate(c,v,rows,11,"find",986,107)
    if #rows==0 then empty(c,X,325,W,"Nothing found","Try a battleground, result or date.") end
    for i=a,b do
        local r,y=rows[i],149+(i-a)*48
        line(c,X,y,W)
        c:icon(r[3],X+11,y+15,17,"dim")
        c:label(X+46,y,620,47,r[1],16)
        right(c,X+676,y,187,47,r[2],14,"dim")
        c:hit(X,y,W,47,r[4])
    end
end
function D.draw(c,v)
    if v.page~="world" then marking=nil end
    if v.page~="match" then matchMode=nil end
    sidebar(c,v)
    return (pages[v.page] or pages.home)(c,v)
end
