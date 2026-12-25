local _,D=...
local ui,pages=D.ui,D.pages
local mid,right,button,tabs=ui.mid,ui.right,ui.button,ui.tabs
local floor,min,max=math.floor,math.min,math.max
local function slot(c,v,x,y,key,label,m,other)
    local view=v.view
    local on=view[key]==m
    local color=key=="left" and "blue" or "violet"
    c:card(x,y,33,40,on and color or "dark",-1)
    mid(c,x,y,33,40,label,18,on and "dark" or color)
    c:hit(x,y,33,40,function()
        if view[other]==m then view[other]=view[key] end
        view[key]=m
        v.refresh()
    end,"Compare as battle "..label)
end
function ui.battle(c,v,m,x,y,profile)
    local label,color,fill,stripe=ui.result(m)
    local w=profile and 856 or 794
    c:card(x,y,w,80,fill,-6)
    c:rect(x,y+3,5,74,stripe,-4)
    ui.scene(c,ui.map(v,m),x+18,y+12,63,56)
    c:label(x+96,y+9,188,30,m.map,19)
    c:label(x+96,y+40,189,28,v.stamp(m.ended),15,"dim")
    c:label(x+285,y+9,80,30,label,18,color)
    c:label(x+285,y+40,80,28,v.clock(m.duration),15,"sub")
    local step=profile and 108 or 84
    local values={{"KB / D",v.digits(m.killingBlows).." / "..v.digits(m.deaths)},{"Damage",v.digits(m.damageDone)},
        {"Honor",v.honorText(m),"gold"},{"RP",v.digits(m.rp),"violet"}}
    for i,p in ipairs(values) do
        local left=x+365+(i-1)*step
        mid(c,left,y+12,step,29,p[2],18,p[3])
        mid(c,left,y+42,step,24,p[1],14,"dim")
    end
    if profile then c:icon("Right",x+w-34,y+33,14,color)
    else
        slot(c,v,x+719,y+20,"left","A",m,"right")
        slot(c,v,x+757,y+20,"right","B",m,"left")
    end
    local function open(b)
        if b=="RightButton" then v.toggleBookmark(m) else v.match(m) end
    end
    if m.bookmarked then c:icon("Check",x+7,y+6,16,"gold") end
    c:hit(x,y,profile and w or 719,80,open,"View battle • Right-click to "..(m.bookmarked and "unsave" or "save"))
end

local function compare(c,v)
    local view=v.view
    c:card(832,139,408,609)
    c:label(852,147,260,43,"Head to head",22)
    button(c,1141,151,82,"Reset",function() view.left,view.right=nil,nil; v.refresh() end)
    c:label(852,190,375,25,"Choose A and B on any two battle rows.",15,"dim")
    for i,key in ipairs({"left","right"}) do
        local x=850+(i-1)*190
        local m=view[key]
        local tint=i==1 and "blue" or "violet"
        c:rect(x,231,182,79,"raised",-3)
        c:rect(x,231,182,3,tint,-1)
        mid(c,x,238,182,23,m and m.map or "Select battle "..(i==1 and "A" or "B"),17,tint)
        if m then
            local result,color=ui.result(m)
            mid(c,x,261,182,21,result,15,color)
            mid(c,x,282,182,21,v.stamp(m.ended),14,"sub")
            c:hit(x,231,182,79,function() v.match(m,ui.map(v,m)) end,"Open battle report")
        end
    end
    local left,rightMatch=view.left,view.right
    local function val(m,key)
        if not m then return end
        if key=="honorGained" then return m.honorGained or m.matchHonor end
        return m[key]
    end
    local fields={{"Final blows","killingBlows"},{"Honor kills","honorableKills"},{"Deaths","deaths"},
        {"Damage","damageDone"},{"Healing","healingDone"},{"Honor","honorGained"},
        {"Rank points","rp"},{"Reputation","repGained"},{"Duration","duration"},{"Queue","wait"}}
    for i,row in ipairs(fields) do
        local key,y=row[2],320+(i-1)*42
        local a,b=val(left,key),val(rightMatch,key)
        local fmt=i>=9 and v.clock or v.digits
        c:label(853,y,110,29,i==6 and left and v.honorText(left) or fmt(a),17,"blue")
        mid(c,966,y,140,29,row[1],15,"sub")
        right(c,1111,y,108,29,i==6 and rightMatch and v.honorText(rightMatch) or fmt(b),17,"violet")
        c:rect(853,y+30,366,4,"track",-3)
        if a and b and min(a,b)>=0 and a+b>0 then
            local split=floor(366*a/(a+b))
            if split>0 then c:rect(853,y+30,split,4,"blue",-2) end
            if split<366 then c:rect(853+split,y+30,366-split,4,"violet",-2) end
        end
    end
end

function pages.history(c,v)
    ui.heading(c,"Battles")
    local view=v.view
    tabs(c,225,80,255,v.results,v.result,v.setResult)
    button(c,485,80,95,"Saved",function() view.saved=not view.saved; v.resetPages() end,view.saved,"Only show saved battles")
    ui.search(c,v,598,79,218,"Map, date or result")
    button(c,832,80,161,"Export matches",function() v.run("export") end,false,"All recorded battles as CSV")
    local entries,active={"All maps"},1
    for i,e in ipairs(v.maps) do
        entries[i+1]=e.name
        if v.focus==e then active=i+1 end
    end
    tabs(c,24,139,796,entries,active,function(i) v.filterMap(v.maps[i-1]) end)
    local rows=v.matches
    if view.saved or v.query~="" then
        local query=v.query:lower()
        rows={}
        for _,m in ipairs(v.matches) do
            local text=m.map.." "..v.stamp(m.ended).." "..ui.result(m).." "..(m.result or "")
            if (not view.saved or m.bookmarked) and text:lower():find(query,1,true) then rows[#rows+1]=m end
        end
    end
    -- Keep comparisons when filtering the other side. Discard selections
    -- from a previous period, so a report always belongs to this period.
    if view.period~=v.period then view.period,view.left,view.right=v.period,nil,nil end
    if not view.left then view.left=rows[1]~=view.right and rows[1] or rows[2] end
    if not view.right then view.right=rows[1]~=view.left and rows[1] or rows[2] end
    local a,b=ui.rows(c,v,"battles",rows,6)
    for i=a,b do ui.battle(c,v,rows[i],24,190+(i-a)*88) end
    if a>b then mid(c,24,370,790,42,"No battles match these filters",21,"sub") end
    c:label(26,720,750,31,"Click a battle for the report. Right-click to save or remove it.",16,"dim")
    compare(c,v)
end
local function board(c,v)
    tabs(c,424,262,330,v.teams,v.team,v.setTeam)
    local a,b=ui.rows(c,v,"roster",v.roster,10,1060,262)
    local fields={{"KB","killingBlows"},{"HK","honorableKills"},{"Deaths","deaths"},
        {"Damage","damageDone"},{"Healing","healingDone"},{"Honor","honorGained"}}
    c:label(426,310,198,29,"Player",15,"dim")
    for j,k in ipairs(fields) do right(c,628+(j-1)*98,310,94,29,k[1],15,"dim") end
    for i=a,b do
        local r,y=v.roster[i],342+(i-a)*39
        c:rect(424,y,792,1,"track")
        c:label(426,y,198,38,r.name,17,r.faction==1 and "blue" or "red")
        for j,k in ipairs(fields) do right(c,628+(j-1)*98,y,94,38,v.digits(r[k[2]]),16) end
        c:hit(424,y,792,38,nil,r.tip)
    end
    if b<a then mid(c,416,420,812,45,"No scoreboard for this team",19,"sub") end
end
function pages.match(c,v)
    local m=v.m
    if not m then return pages.history(c,v) end
    local e,label,color,fill=ui.map(v,m),ui.result(m)
    c:card(24,78,1216,98,fill,-6)
    ui.scene(c,e,40,90,120,74)
    c:label(182,89,405,41,m.map,28)
    c:label(182,130,471,31,v.stamp(m.ended).."    •    "..v.clock(m.duration).." elapsed    •    "..v.clock(m.wait).." queue",16,"sub")
    mid(c,677,87,180,79,label,25,color)
    c:hit(24,78,860,98,nil,v.matchTip)
    button(c,905,109,141,m.bookmarked and "Saved" or "Save battle",function() v.toggleBookmark(m) end,m.bookmarked)
    button(c,1060,109,155,"Back",v.back)
    c:card(24,194,365,554)
    c:label(44,207,288,43,v.name,24)
    local rows={{"Final blows",m.killingBlows},{"Honor kills",m.honorableKills},{"Deaths",m.deaths},
        {"Damage",m.damageDone},{"Healing",m.healingDone},{"Honor",v.honorText(m)},{"RP",m.rp},{"Reputation",m.repGained}}
    for i,s in ipairs(rows) do
        local y=267+(i-1)*44
        c:label(44,y,170,42,s[1],17,"sub")
        right(c,221,y,145,42,i==6 and s[2] or v.digits(s[2]),18)
        c:rect(44,y+42,322,1,"track")
    end
    c:label(44,627,322,40,"Hover for rewards and objectives",16,"dim")
    c:hit(24,194,365,470,nil,v.matchTip)
    button(c,44,689,322,"Battleground stats",function() v.map(e) end,true)
    c:card(405,194,835,554)
    local tab=v.view.tab or 1
    tabs(c,424,209,538,{"Scoreboard","Timeline","Equipment"},tab,function(i) v.view.tab=i; v.refresh() end)
    if tab==1 then board(c,v)
    elseif tab==2 then
        local a,b=ui.rows(c,v,"events",v.timeline,10,1060,208)
        for i=a,b do
            local ev,y=v.timeline[i],267+(i-a)*46
            c:label(432,y,103,43,ev.when,16,"blue")
            c:label(538,y,675,43,ev.text,17)
            c:hit(432,y,781,43,nil,ev.text)
        end
        if a>b then mid(c,415,413,811,52,"No events recorded",18,"sub") end
    else
        for i,id in ipairs(v.loadout) do c:item(444+(i-1)%7*109,289+floor((i-1)/7)*117,85,id) end
        if #v.loadout==0 then mid(c,415,413,811,54,"No equipment recorded",18,"sub") end
    end
end

local function records(c,v,e)
    c:label(26,520,491,49,"Personal bests",22)
    for i,b in ipairs(e and e.bests or v.bests) do
        local x=24+(i-1)*246
        local m=b.match
        c:card(x,579,232,169,"card",-6)
        c:label(x+16,591,199,28,b.label,17,"sub")
        c:label(x+16,620,207,39,b.value,28,i==5 and "gold" or "text")
        if m then
            ui.scene(c,ui.map(v,m),x+16,673,47,51)
            c:label(x+73,671,153,29,m.map,16,"blue")
            c:label(x+73,700,153,26,v.stamp(m.ended),15,"dim")
            c:hit(x,579,232,169,function() v.match(m,e) end,"Open record battle")
        end
    end
end
local function pace(c,v)
    button(c,1016,80,224,v.queued and "Including queue time" or "Battle time only",v.toggleQueue,true,
        "Change how hourly rates are calculated. Including queue requires recorded waits and completed battles.")
end
function pages.maps(c,v)
    ui.heading(c,"Maps")
    pace(c,v)
    if not v.focus then
        c:label(243,79,726,36,"Select a map for faction rewards, objectives and records.",17,"dim")
        for i,e in ipairs(v.maps) do
            local y=142+(i-1)*131
            c:card(24,y,1216,118,"card",-7)
            ui.scene(c,e,38,y+12,168,94)
            c:label(227,y+13,236,36,e.name,21)
            c:label(227,y+50,232,23,e.wins.."W     "..e.losses.."L    •    "..e.rate,16,"sub")
            ui.form(c,227,y+86,210,e.wins,e.losses)
            c:hit(24,y,444,118,function() v.map(e) end,e.lifetime and "Lifetime record" or "Recorded battles")
            local r=e.rates
            for j,t in ipairs({{"Honor / hour",v.digits(r.hour),"gold",r.honorN.." timed rewards"},
                {"RP / hour",v.digits(r.rpHour),"violet",r.rpN.." timed rewards"},
                {"Avg. queue",e.queue,"text",e.summary.q.." recorded waits"},{"Standing",e.tier,"mint",e.detail}}) do
                local x=480+(j-1)*141
                mid(c,x,y+23,139,27,t[1],16,"dim")
                mid(c,x,y+51,139,42,t[2],21,t[3])
                c:hit(x,y,139,118,function() v.map(e) end,t[4])
            end
            button(c,1063,y+19,158,"View battles",function() v.history(e) end)
            button(c,1063,y+65,158,"View stats",function() v.map(e) end,true)
        end
        c:card(24,667,1216,81)
        mid(c,41,682,570,51,"Best honor     "..v.bestHonor,19,"gold")
        mid(c,621,682,590,51,"Best RP     "..v.bestRP,19,"violet")
        return
    end
    local e=v.focus
    button(c,240,80,189,"Compare maps",function() v.map() end)
    c:card(24,138,770,353,"card",-7)
    ui.scene(c,e,24,138,770,150)
    c:label(47,303,397,39,e.name,26)
    right(c,448,303,315,39,e.rate.." win rate",21,"blue")
    c:label(48,348,713,29,e.wins.."W    "..e.losses.."L    •    "..(e.lifetime and "Lifetime" or "Recorded").."      /      "..
        v.digits(e.rates.hour).." honor per hour      /      "..v.digits(e.rates.rpHour).." RP per hour",17,"sub")
    c:label(48,383,713,29,e.objectives,16,"dim")
    c:hit(48,383,713,29,nil,e.objectives)
    button(c,48,432,339,"View battles",function() v.history(e) end,true)
    button(c,401,432,359,"Player records",function() v.records(e) end)
    c:card(810,138,430,353)
    c:label(832,159,388,45,e.faction or "Reputation",22)
    c:label(832,224,166,32,e.tier,18,"mint")
    right(c,1003,224,210,32,e.amount,16,"sub")
    c:bar(832,273,383,6,e.rep,"mint")
    c:hit(832,159,383,140,nil,e.detail)
    c:item(832,320,58,e.id)
    c:label(909,320,292,58,v.digits(e.marks).." marks",20)
    button(c,832,432,383,"View faction rewards",function() v.rewards("maps",e) end,true)
    records(c,v,e)
end
function pages.records(c,v)
    local e=v.focus
    local s=e and e.summary or v.s
    ui.heading(c,"Records")
    c:label(230,81,590,34,e and e.name or v.name,19,"blue")
    if e then button(c,850,80,165,"All maps",function() v.records() end) end
    button(c,1030,80,210,"View battles",function() v.history(e) end)
    c:card(24,136,1216,146)
    ui.glyph(c,"Crest",45,149,118)
    ui.rank(c,v,181,168,351)
    c:label(589,160,343,37,v.goal.title,18,"sub")
    c:label(589,200,343,42,v.goal.reward or v.goal.progress,19)
    button(c,1013,190,195,"Browse rank gear",function() v.rewards("ranks") end,true)
    c:card(24,298,1216,202)
    local games,w,l,rate,lifetime=v.record(s,e and e.scene or "All")
    local stats={{lifetime and "Lifetime" or "Battles",games},{"Wins",w,"blue"},{"Losses",l,"red"},{"Win rate",rate},
        {"Final blows",s.k},{"Honor kills",s.hk},{"Deaths",s.d},{"Reputation",v.digits(s.repGained)}}
    for i,t in ipairs(stats) do
        local x=34+(i-1)*150
        mid(c,x,322,150,29,t[1],17,"dim")
        mid(c,x,354,150,40,t[2],24,t[3])
    end
    c:rect(50,413,1164,1,"track")
    mid(c,49,421,1164,66,s.played.." complete scoreboards      /      "..s.timed.." timed honor rewards      /      "..s.rpN..
        " timed RP rewards      /      Weekly RP    "..(v.weekly or "—"),17,"sub")
    c:hit(24,298,1216,202,nil,e and e.objectives or v.performanceTip)
    records(c,v,e)
end
