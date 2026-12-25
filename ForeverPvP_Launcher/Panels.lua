local addon,D=...
local ui=D.ui
local mid,right,button,icon,badge=ui.mid,ui.right,ui.button,ui.icon,ui.badge
local floor,max=math.floor,math.max

local function idle(c,h,y)
    local w=h.w
    c:label(11,y,88,31,h.rank,16)
    right(c,101,y,w-114,31,h.progress,15,"blue")
    c:bar(10,y+32,w-20,5,h.rankPct,"accent")
    if not h.preview then c:hit(7,y,w-14,37,nil,h.rankTip) end
    c:icon("Honor",11,y+54,15,"gold")
    c:label(33,y+41,66,40,h.honor,16,"gold")
    local dx=floor((w-105)/4)
    for i,m in ipairs(h.marks) do
        local x=99+(i-1)*dx
        if h.preview then c:icon("Ranks",x+3,y+54,15,"sub")
        else
            c:item(x,y+51,21,m.id)
            c:hit(x+22,y+41,dx-22,40,nil,m.tip)
        end
        mid(c,x+22,y+41,dx-22,40,m.value,13)
    end
    y=y+83
    for _,q in ipairs(h.queues) do
        c:rect(0,y,w,31,"card")
        ui.dot(c,10,y+10,q.ready and "mint" or "blue")
        c:label(29,y,w-159,31,q.name,15)
        right(c,w-130,y,118,31,q.time,14,q.ready and "mint" or "sub")
        y=y+32
    end
    return y
end
local function live(c,h,y)
    local w=h.w
    local half=floor(w/2)
    for i,s in ipairs(h.scores) do
        local x=(i-1)*half
        c:rect(x,y,half,42,s.color,-5,.12)
        c:label(x+11,y,half-77,38,s.label,16,s.color)
        right(c,x+half-66,y,55,38,s.value,21)
        c:bar(x+2,y+38,half-4,4,s.pct,s.color)
    end
    if not h.preview then h.scoreHit(0,y,w,42) end
    y=y+47
    -- Fixed rows keep secure callout anchors stable through ownership changes.
    local columns=#h.nodes>8 and 2 or 1
    local n=math.ceil(#h.nodes/columns)
    local dx=floor((w-10)/columns)
    for i,node in ipairs(h.nodes) do
        local x=5+floor((i-1)/n)*dx
        local top=y+((i-1)%n)*36
        local color=node.color
        c:rect(x+1,top,dx-2,33,"card",-5)
        c:rect(x+1,top,3,33,color,-2)
        if columns==1 then
            local split=floor(dx*.50)
            c:icon(node.icon,x+12,top+9,15,color)
            c:label(x+36,top,split-36,33,node.name,15)
            right(c,x+split,top,dx-split-52,33,node.status,15,color)
        else
            c:label(x+9,top,dx-57,16,dx<202 and node.short or node.name,13)
            c:label(x+9,top+16,dx-57,16,node.status,13,color)
        end
        if node.timer then c:bar(x+4,top+32,dx-52,2,node.pct,color) end
        if not h.preview then node.bind(x,top,dx-4,33) end
    end
    y=y+n*36
    if h.estimate then
        c:rect(0,y,w,28,"active")
        mid(c,5,y,w-10,28,h.estimate,15)
        if not h.preview then h.estimateHit(0,y,w,28) end
        y=y+30
    end
    return y
end

function D.hud(c,h)
    local w=h.w
    local edge=h.kind=="idle" and w or w-69
    ui.banner(c,h.scene,0,0,w,50,.15)
    c:rect(0,0,w,50,"dark",-4,.61)
    badge(c,h.kind~="idle" and h.scene or nil,9,10,30)
    c:label(47,0,edge-133,50,h.title,16)
    right(c,edge-86,0,79,50,h.timer,14,h.tint)
    if not h.preview then c:hit(0,0,edge,50,h.open,"Open Launcher") end
    if h.kind~="idle" then
        local playing=h.kind=="live"
        icon(c,w-68,9,h.small and "Plus" or "Minus",not h.preview and h.cycle,"Change view","white")
        icon(c,w-35,9,playing and "Players" or "Close",not h.preview and (playing and h.teams or h.dismiss),playing and "Teams" or "Dismiss","white")
    end
    local y=50
    if h.kind=="idle" then y=idle(c,h,y)
    elseif h.kind=="live" then y=live(c,h,y)
    else
        local label,color=ui.outcome(h)
        c:rect(0,y,w,35,color,-5,.12)
        mid(c,0,y,w,35,label,20,color)
        y=y+36
    end
    if not h.small then
        local step=floor(w/5)
        for i,s in ipairs(h.stats) do
            local x=(i-1)*step
            mid(c,x,y,step,25,s.value,16)
            mid(c,x,y+25,step,18,s.label,12,"dim")
        end
        y=y+48
    end
    for i,g in ipairs(h.gains) do
        local tint=i==1 and "gold" or "blue"
        c:rect(0,y,w,27,"card")
        c:icon(i==1 and "Honor" or "Ranks",12,y+7,13,tint)
        c:label(34,y,67,27,g.label,14,"sub")
        right(c,102,y,w-227,27,g.value,15,tint)
        right(c,w-119,y,106,27,g.rate,14,"sub")
        if not h.preview then c:hit(0,y,w,27,nil,g.tip) end
        y=y+28
    end
    local r=h.rep
    if r then
        c:label(11,y,84,29,r.label,14)
        mid(c,96,y,w-172,29,r.value,14,"sub")
        right(c,w-75,y,63,29,r.gain,14,"mint")
        c:bar(10,y+29,w-20,4,r.pct,"mint")
        if not h.preview then c:hit(0,y,w,33,nil,r.tip) end
        y=y+39
    end
    return h.alerts(y)+3
end
function D.panel(c,p)
    local x,y,w=p.x,p.y,p.w
    c:rect(x,y,w,34,"nav")
    c:icon(p.toggle and "Chat" or "ThreatTracker",x+9,y+10,14,"blue")
    c:label(x+32,y,w-126,34,p.title,15)
    right(c,x+w-93,y,28,34,p.count,14,"sub")
    if p.toggle then
        mid(c,x+w-62,y,60,34,p.muted and "Muted" or "Sound",14,p.muted and "dim" or "blue")
        c:hit(x+w-62,y,60,34,p.toggle,"Toggle ping audio")
    end
    return 34
end
function D.alert(c,a)
    local x,y,w=a.x,a.y,a.w
    c:rect(x,y,w,31,"card")
    ui.dot(c,x+9,y+10,a.tint)
    c:label(x+27,y,w-72,30,(a.name~="" and a.name.."   " or "")..a.message,14)
    right(c,x+w-45,y,35,30,a.seconds.."s",13,"sub")
    c:rect(x,y+29,max(1,w*a.pct),2,a.tint,-2)
    c:hit(x,y,w,31,nil,a.tip)
    return 32
end
function D.threat(c,t)
    local x,y,w=t.x,t.y,t.w
    local half=floor(w*.54)
    c:rect(x,y,w,44,t.selected and "active" or "card")
    c:art("Disc",x+5,y+7,30,30,"raised")
    c:icon("Characters",x+13,y+15,14,t.color)
    local name=c:label(x+42,y,half-42,24,t.name,15,t.reason and "red" or "text")
    c:label(x+42,y+24,half-42,18,t.level.."   "..(t.class or ""),13,t.danger and "red" or "sub")
    right(c,x+half,y,w-half-9,24,t.warning or t.ping or t.reason or (t.active and "Nearby" or t.age.."s ago"),14,t.warning and "gold" or "sub")
    right(c,x+half,y+24,w-half-9,18,t.targeting and "Targets you" or (t.warning or t.ping) and t.reason or "",13,"red")
    return 45,name
end

D.teamWidth,D.teamHeight=1008,598
D.compactWidth,D.compactHeight=360,488
function D.teams(c,v)
    local w=v.w
    c:rect(0,0,w,v.h,"bg",-8)
    ui.banner(c,v.scene,0,0,w,58,.12)
    c:rect(0,0,w,58,"dark",-4,.58)
    c:label(14,0,w-172,58,v.map,18)
    button(c,w-151,12,105,v.compact and "Full roster" or "Summary",v.toggle,true)
    icon(c,w-38,13,"Close",v.close,"Close")
    local center=floor((w-320)/2)
    for i,s in ipairs(v.sides) do
        local x=center+(i-1)*162
        c:label(x+8,68,103,26,s.label,17,s.tint)
        right(c,x+111,68,39,26,s.total,17)
        c:label(x+8,94,142,24,"Avg. rank   "..s.average,15,"sub")
        if not v.compact then
            local left=i==1 and 14 or 676
            local a,b,prev,nextPage=v.slice(i,14)
            c:label(left+6,72,131,32,s.label,17,s.tint)
            ui.pager(c,left+145,72,#s.rows,a,b,prev,nextPage)
            for j=a,b do
                local y,r=116+(j-a)*33,s.rows[j]
                c:rect(left,y,318,32,r.heading and "raised" or "card")
                ui.dot(c,left+9,y+10,r.color)
                c:label(left+32,y,231,32,r.name,15,r.own and "blue" or "text")
                right(c,left+265,y,44,32,r.heading and (r.folded and "+" or "–") or (r.rank and "R"..r.rank or "—"),15)
                c:hit(left,y,318,32,r.toggle,r.tip)
            end
            if a>b then mid(c,left,218,318,33,"No matching players",16,"dim") end
        end
    end
    for i,k in ipairs(v.classes) do
        local y=128+(i-1)*(v.compact and 38 or 43)
        c:rect(center,y,320,35,k.selected and "active" or "card")
        mid(c,center,y,50,35,k.left,16,"blue")
        mid(c,center+50,y,220,35,k.label,16,k.color)
        mid(c,center+270,y,50,35,k.right,16,"red")
        c:hit(center,y,320,35,k.choose,k.selected and "Clear filter" or "Show "..k.label)
    end
    if not v.compact then
        button(c,center,537,154,"Expand all",function() v.foldAll(false) end)
        button(c,center+166,537,154,"Collapse all",function() v.foldAll(true) end)
    end
end

D.editorWidth,D.editorHeight=496,470
function D.editor(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    ui.banner(c,v.scene,0,0,v.w,58,.20)
    ui.shade(c,0,0,302,58)
    c:label(19,0,368,58,"HUD Layout",21)
    icon(c,453,12,"Close",v.cancel,"Cancel")
    ui.tabs(c,12,63,472,{"Battle HUD","Battle alerts","Threat tracker"},v.selected,v.select)
    button(c,16,114,166,v.map,v.nextMap,false,"Right-click for previous map")
    button(c,190,114,160,v.state,v.nextState,false,"Right-click for previous state")
    button(c,358,114,122,v.grid and "Grid on" or "Grid off",v.toggleGrid,v.grid)
    c:label(20,152,453,34,"Drag a panel to move it. Shift-click a stepper to adjust by 10.",15,"dim")
    for i,f in ipairs(v.fields) do
        local y=189+(i-1)*41
        c:rect(15,y,466,38,"card")
        c:label(26,y,186,38,f.label,16)
        c:hit(16,y,198,38,nil,f.tip)
        if f.change then
            icon(c,222,y+3,f.edit and "Minus" or "Left",function() f.change("RightButton") end,f.tip)
            icon(c,442,y+3,f.edit and "Plus" or "Right",function() f.change("LeftButton") end,f.tip)
        end
        mid(c,255,y,186,38,f.value,16,f.edit and "blue" or "text")
        c:hit(255,y+3,186,32,f.edit and function() f.edit(255,y+3,186,32) end or f.change,f.tip)
    end
    button(c,16,417,144,"Reset layout",v.reset)
    button(c,244,417,105,"Cancel",v.cancel)
    button(c,358,417,122,"Save",v.save,true)
end

if ForeverPvP_RegisterDesign then ForeverPvP_RegisterDesign(addon,D)
else print(addon.." requires the matching Forever PvP core.") end
