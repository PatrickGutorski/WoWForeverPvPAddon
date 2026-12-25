local addon,D=...
local ui=D.ui
local mid,right,line,icon,button=ui.mid,ui.right,ui.line,ui.icon,ui.button
local floor,max=math.floor,math.max

local function live(c,h,y)
    local half=floor(h.w/2)
    for i,s in ipairs(h.scores) do
        local x=(i-1)*half
        c:label(x+10,y,half-76,35,s.label,16,"sub")
        right(c,x+half-66,y,55,35,s.value,21,i==1 and "blue" or "red")
        c:bar(x+2,y+36,half-4,4,s.pct,i==1 and "blue" or "red")
    end
    if not h.preview then h.scoreHit(0,y,h.w,41) end
    y=y+44
    local cols=#h.nodes>8 and 2 or 1
    local dx=floor((h.w-10)/cols)
    -- Call buttons are positioned from the slot index, never the timer or owner.
    for i,n in ipairs(h.nodes) do
        local x=5+(i-1)%cols*dx
        local top=y+floor((i-1)/cols)*34
        local color=n.color=="white" and "sub" or n.color
        if cols==1 then
            local split=floor(dx*.5)
            c:icon(n.icon,x+7,top+9,15,"text")
            c:label(x+30,top,split-32,32,n.name,15)
            right(c,x+split,top,dx-split-52,32,n.status,14,"text")
        else
            c:label(x+9,top,dx-60,16,dx<210 and n.short or n.name,13)
            c:label(x+9,top+16,dx-60,16,n.status,12,"dim")
        end
        c:rect(x+1,top+5,3,23,color,-2)
        if n.timer then c:bar(x+5,top+30,dx-55,2,n.pct,color) end
        if not h.preview then n.bind(x,top,dx-3,33) end
    end
    y=y+math.ceil(#h.nodes/cols)*34
    if h.estimate then
        c:rect(0,y,h.w,27,"active")
        mid(c,3,y,h.w-6,27,h.estimate,15,"mint")
        if not h.preview then h.estimateHit(0,y,h.w,27) end
        y=y+28
    end
    return y
end
local function idle(c,h,y)
    local w=h.w
    for _,q in ipairs(h.queues) do
        c:rect(0,y,w,31,q.ready and "orange" or "active")
        c:label(10,y,w-148,31,q.name,15)
        right(c,w-131,y,120,31,q.time,14)
        y=y+32
    end
    c:label(10,y,98,30,h.rank,16)
    right(c,110,y,w-121,30,h.progress,15,"sub")
    c:bar(10,y+32,w-20,4,h.rankPct,"ocean")
    if not h.preview then c:hit(8,y,w-16,38,nil,h.rankTip) end
    c:label(10,y+42,87,33,h.honor.." honor",14,"gold")
    local dx=floor((w-103)/4)
    for i,m in ipairs(h.marks) do
        local x=98+(i-1)*dx
        if h.preview then c:icon("Honor",x+3,y+50,16,"gold")
        else
            c:item(x,y+48,21,m.id)
            c:hit(x+22,y+42,dx-22,33,nil,m.tip)
        end
        mid(c,x+22,y+42,dx-22,33,m.value,13)
    end
    return y+79
end
function D.hud(c,h)
    local w=h.w
    local playing=h.kind=="live"
    local edge=h.kind=="idle" and w or w-71
    local title=h.title
    if title=="Forever PvP" then
        title=({city="Gear and rewards",field="Session recap",queue="Queue status"})[h.activity] or title
    end
    c:rect(0,0,w,41,"dark")
    c:art("Disc",10,16,9,9,"orange")
    c:label(28,0,edge-121,41,title,16,"paper")
    right(c,edge-92,0,85,41,h.timer,14,h.tint=="red" and "orange" or "paper")
    if not h.preview then c:hit(0,0,edge,41,h.open,"Open Director") end
    if h.kind~="idle" then
        icon(c,w-70,3,h.small and "Plus" or "Minus",not h.preview and h.cycle,"Change view","paper")
        icon(c,w-36,3,playing and "Players" or "Close",not h.preview and (playing and h.teams or h.dismiss),playing and "Teams" or "Dismiss","paper")
    end
    local y=41
    if playing then y=live(c,h,y)
    elseif h.kind=="idle" then y=idle(c,h,y)
    else
        local label,tint=ui.result(h)
        ui.picture(c,{scene=h.scene},0,y,w,71)
        ui.shade(c,0,y,w,71)
        c:label(12,y+5,w-22,34,label,23,"paper")
        c:label(12,y+39,w-22,25,"Open battle summary   >",14,"paper")
        if not h.preview then c:hit(0,y,w,71,h.open) end
        y=y+75
    end
    if h.kind~="idle" and not h.small then
        local dx=floor((w-8)/5)
        for i,k in ipairs(h.stats) do
            local x=4+(i-1)*dx
            mid(c,x,y,dx,22,k.label,12,"dim")
            mid(c,x,y+22,dx,23,k.value,16)
        end
        y=y+49
    end
    local dx=floor(w/2)
    for i,g in ipairs(h.gains) do
        local x=(i-1)*dx
        c:rect(x,y,dx-1,47,"nav")
        c:label(x+10,y,57,25,g.label,14,"sub")
        right(c,x+67,y,dx-77,25,g.value,15,i==1 and "gold" or "mint")
        right(c,x+9,y+25,dx-19,19,g.rate,14,"dim")
        if not h.preview then c:hit(x,y,dx,47,nil,g.tip) end
    end
    y=y+48
    if h.rep then
        local r=h.rep
        c:label(10,y,85,28,r.label,14)
        mid(c,96,y,w-170,28,r.value,13,"sub")
        right(c,w-73,y,62,28,r.gain,14,"mint")
        c:bar(10,y+28,w-20,4,r.pct,"mint")
        if not h.preview then c:hit(0,y,w,34,nil,r.tip) end
        y=y+38
    end
    return h.alerts(y)+3
end
function D.panel(c,p)
    local x,y,w=p.x,p.y,p.w
    c:rect(x,y,w,33,"dark")
    c:label(x+9,y,w-111,33,p.title,15,"paper")
    right(c,x+w-99,y,27,33,p.count,14,"muted")
    if p.toggle then
        mid(c,x+w-69,y,66,33,p.muted and "Muted" or "Sound",14,"orange")
        c:hit(x+w-69,y,66,33,p.toggle,"Toggle ping audio")
    end
    return 33
end
function D.alert(c,a)
    local x,y,w=a.x,a.y,a.w
    c:rect(x,y,w,31,"card")
    c:rect(x,y+2,4,26,a.tint)
    c:label(x+12,y,w-52,30,(a.name~="" and a.name.."    " or "")..a.message,14)
    right(c,x+w-39,y,30,30,a.seconds.."s",13,"dim")
    c:rect(x,y+29,max(1,w*a.pct),2,a.tint,-2)
    c:hit(x,y,w,31,nil,a.tip)
    return 32
end
function D.threat(c,t)
    local x,y,w=t.x,t.y,t.w
    local half=floor(w/2)
    c:rect(x,y,w,41,t.selected and "active" or "card")
    c:rect(x+3,y+4,4,33,t.color)
    local name=c:label(x+15,y,half-15,22,t.name,15,t.reason and "red" or "text")
    c:label(x+15,y+22,half-15,18,t.level.."    "..(t.class or ""),13,t.danger and "red" or "dim")
    right(c,x+half,y,w-half-9,22,t.warning or t.ping or t.reason or (t.active and "Nearby" or t.age.."s ago"),14,t.warning and "violet" or "sub")
    right(c,x+half,y+22,w-half-9,18,t.targeting and "Targets you" or (t.warning or t.ping) and t.reason or "",13,"red")
    return 42,name
end

D.teamWidth,D.teamHeight=990,570
D.compactWidth,D.compactHeight=348,489
function D.teams(c,v)
    local w=v.w
    c:rect(0,0,w,v.h,"bg",-8)
    c:rect(0,0,w,54,"dark")
    c:label(12,0,w-172,54,v.map,18,"paper")
    button(c,w-156,10,109,v.compact and "Full roster" or "Summary",v.toggle,true)
    icon(c,w-40,10,"Close",v.close,"Close","paper")
    local center=floor((w-302)/2)
    for i,s in ipairs(v.sides) do
        local x=center+(i-1)*154
        c:label(x,67,103,26,s.label,16,i==1 and "blue" or "red")
        right(c,x+105,67,39,26,s.total,17)
        c:label(x,93,145,22,"Avg. rank   "..s.average,15,"sub")
        if not v.compact then
            local left=i==1 and 12 or 662
            local a,b,prev,nextPage=v.slice(i,13)
            c:label(left+2,69,126,34,s.label,17,i==1 and "blue" or "red")
            ui.pager(c,left+134,69,#s.rows,a,b,prev,nextPage)
            for j=a,b do
                local y,r=114+(j-a)*34,s.rows[j]
                if r.heading then c:rect(left,y,314,33,"raised") else line(c,left,y,314) end
                c:rect(left+6,y+7,4,19,r.color)
                c:label(left+19,y,232,33,r.name,15,r.own and "accent" or "text")
                right(c,left+252,y,52,33,r.heading and (r.folded and "+" or "–") or (r.rank and "R"..r.rank or "—"),15)
                c:hit(left,y,314,33,r.toggle,r.tip)
            end
            if a>b then mid(c,left,201,304,42,"No matching players",16,"dim") end
        end
    end
    for i,k in ipairs(v.classes) do
        local y=131+(i-1)*38
        c:rect(center,y,302,35,k.selected and "active" or "card")
        mid(c,center,y,45,35,k.left,15,"blue")
        mid(c,center+46,y,210,35,k.label,15)
        mid(c,center+257,y,45,35,k.right,15,"red")
        c:hit(center,y,302,35,k.choose,k.selected and "Clear filter" or "Filter by class")
    end
    if not v.compact then
        button(c,center,502,146,"Expand all",function() v.foldAll(false) end)
        button(c,center+157,502,145,"Collapse all",function() v.foldAll(true) end)
    end
end

D.editorWidth,D.editorHeight=488,460
function D.editor(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    c:rect(0,0,v.w,47,"dark")
    c:label(17,0,388,47,"Director   /   Edit HUD",19,"paper")
    icon(c,445,6,"Close",v.cancel,"Cancel","paper")
    ui.tabs(c,14,57,461,{"Battle HUD","Battle alerts","Threat tracker"},v.selected,v.select)
    button(c,14,109,166,v.map,v.nextMap,false,"Right-click for previous map")
    button(c,187,109,163,v.state,v.nextState,false,"Right-click for previous state")
    button(c,358,109,116,v.grid and "Grid on" or "Grid off",v.toggleGrid,v.grid)
    c:label(16,147,454,32,"Drag a panel to move it. Shift-click to adjust by 10.",15,"dim")
    for i,f in ipairs(v.fields) do
        local y=180+(i-1)*42
        line(c,14,y,460)
        c:label(18,y,184,41,f.label,16)
        c:hit(15,y,188,41,nil,f.tip)
        if f.change then
            icon(c,208,y+3,f.edit and "Minus" or "Left",function() f.change("RightButton") end,f.tip)
            icon(c,439,y+3,f.edit and "Plus" or "Right",function() f.change("LeftButton") end,f.tip)
        end
        mid(c,244,y+3,193,35,f.value,16,f.edit and "accent" or "text")
        c:hit(244,y+3,193,35,f.edit and function() f.edit(244,y+3,193,35) end or f.change,f.tip)
    end
    button(c,14,408,122,"Reset layout",v.reset)
    button(c,247,408,104,"Cancel",v.cancel)
    button(c,360,408,114,"Save",v.save,true)
end
if ForeverPvP_RegisterDesign then ForeverPvP_RegisterDesign(addon,D)
else print(addon.." requires the matching Forever PvP core.") end
