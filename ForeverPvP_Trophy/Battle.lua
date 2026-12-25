local addon,D=...
local U=D.ui
local floor=math.floor
local center,right,icon,button=U.center,U.right,U.icon,U.button

local function session(c,h,y)
    local w=h.w
    c:label(14,y,92,34,h.rank,18)
    right(c,109,y,w-123,34,h.progress,16,"sub")
    c:bar(14,y+35,w-28,4,h.rankPct,"blue")
    if not h.preview then c:hit(12,y,w-24,41,nil,h.rankTip) end
    c:label(14,y+47,86,30,h.honor.." honor",15,"gold")
    local step=floor((w-103)/4)
    for i,r in ipairs(h.marks) do
        local x=99+(i-1)*step
        if h.preview then c:icon("Honor",x+3,y+55,14,"sub")
        else c:item(x,y+52,21,r.id); c:hit(x+22,y+47,step-22,30,nil,r.tip) end
        center(c,x+22,y+47,step-22,30,r.value,13)
    end
    y=y+82
    for _,q in ipairs(h.queues) do
        c:art("Disc",14,y+11,8,8,q.ready and "mint" or "sub")
        c:label(33,y,w-161,30,q.name,15)
        right(c,w-126,y,113,30,q.time,14,q.ready and "mint" or "sub")
        y=y+30
    end
    return y
end

local function battle(c,h,y)
    local w,half=h.w,floor(h.w/2)
    for i,r in ipairs(h.scores) do
        local x=(i-1)*half
        center(c,x,y,half,21,r.label,15,"sub")
        center(c,x,y+21,half,34,r.value,25,r.color)
        c:bar(x+11,y+59,half-22,4,r.pct,r.color)
    end
    c:icon("Battle",half-9,y+20,18,"text")
    if not h.preview then h.scoreHit(0,y,w,65) end
    y=y+69
    if h.estimate then
        center(c,5,y,w-10,30,h.estimate,15,"blue")
        if not h.preview then h.estimateHit(5,y,w-10,30) end
        y=y+31
    end
    local cols=#h.nodes>8 and 2 or 1
    local count=math.ceil(#h.nodes/cols)
    local width=floor((w-12)/cols)
    -- Reserve a pair of fixed callout slots on every node, even while
    -- ownership, timers and available reports change in combat.
    for i,n in ipairs(h.nodes) do
        local x,top=6+floor((i-1)/count)*width,y+(i-1)%count*38
        if cols==1 then
            local split=floor(width*.52)
            c:art("Disc",x+5,top+4,30,30,"raised",-2)
            c:icon(n.icon,x+13,top+12,14,n.color)
            c:label(x+45,top,split-46,37,n.name,16)
            right(c,x+split,top,width-split-52,37,n.status,14,n.color)
        else
            c:art("Disc",x+5,top+14,9,9,n.color)
            c:label(x+21,top,width-69,18,width<203 and n.short or n.name,13)
            c:label(x+21,top+18,width-69,17,n.status,12,n.color)
        end
        if n.timer then c:bar(x+7,top+35,width-60,2,n.pct,n.color) end
        if not h.preview then n.bind(x,top,width-3,37) end
    end
    return y+count*38
end
function D.hud(c,h)
    local w=h.w
    local idle,live=h.kind=="idle",h.kind=="live"
    U.scene(c,h.scene,0,0,w,64)
    c:rect(0,0,w,64,"dark",-4,.58)
    if idle then U.trophy(c,5,5,53,4)
    else c:art("Disc",13,13,38,38,"nav",-1); c:icon("Battle",23,23,18,"blue") end
    local edge=idle and w or w-84
    c:label(62,6,edge-63,26,h.title,18,"white","LEFT",true)
    c:label(62,32,edge-63,24,h.timer.."    "..(idle and "Session" or live and h.mode or "Final"),14,h.tint,"LEFT",true)
    if not h.preview then c:hit(0,0,edge,64,h.open,"Open Play") end
    if not idle then
        icon(c,w-82,13,h.small and "Plus" or "Minus",not h.preview and h.cycle,"Change view","white")
        icon(c,w-42,13,live and "Players" or "Close",not h.preview and (live and h.teams or h.dismiss),live and "Teams" or "Dismiss","white")
    end
    local y=70
    if idle then y=session(c,h,y)
    elseif live then y=battle(c,h,y)
    else
        local label,color=U.result(h)
        center(c,8,y,w-16,43,label,25,color)
        y=y+44
    end
    if not idle and not h.small then
        local step=floor((w-12)/5)
        for i,s in ipairs(h.stats) do
            local x=6+(i-1)*step
            center(c,x,y+6,step,19,s.label,13,"dim")
            center(c,x,y+25,step,26,s.value,15)
        end
        y=y+56
    end
    local step=floor((w-18)/2)
    for i,r in ipairs(h.gains) do
        local x=6+(i-1)*(step+6)
        c:rect(x,y,step,52,"card",-4)
        c:label(x+9,y+1,47,25,r.label,14,"sub")
        right(c,x+56,y+1,step-65,25,r.value,17,i==1 and "gold" or "blue")
        right(c,x+7,y+26,step-16,23,r.rate,14,"dim")
        if not h.preview then c:hit(x,y,step,52,nil,r.tip) end
    end
    y=y+58
    local r=h.rep
    if r then
        c:label(12,y,92,28,r.label,14)
        center(c,104,y,w-180,28,r.value,14,"sub")
        right(c,w-76,y,64,28,r.gain,14,"mint")
        c:bar(12,y+30,w-24,4,r.pct,"mint")
        if not h.preview then c:hit(0,y,w,36,nil,r.tip) end
        y=y+40
    end
    return h.alerts(y)+3
end
function D.panel(c,p)
    local x,y,w=p.x,p.y,p.w
    c:rect(x,y,w,39,"nav")
    c:icon(p.title=="Battle Alerts" and "BattleAlerts" or "ThreatTracker",x+10,y+12,15,"blue")
    c:label(x+34,y,w-132,39,p.title,15)
    right(c,x+w-97,y,25,39,p.count,14,"sub")
    if p.toggle then
        center(c,x+w-69,y,66,39,p.muted and "Muted" or "Sound",14,p.muted and "dim" or "blue")
        c:hit(x+w-69,y,66,39,p.toggle,"Toggle ping audio")
    end
    return 40
end
function D.alert(c,a)
    local x,y,w=a.x,a.y,a.w
    c:art("Disc",x+11,y+12,9,9,a.tint)
    c:label(x+31,y,w-80,32,(a.name~="" and a.name.."   " or "")..a.message,14)
    right(c,x+w-49,y,39,32,a.seconds.."s",14,"sub")
    c:bar(x+10,y+32,w-20,2,a.pct,a.tint,.4)
    c:hit(x,y,w,35,nil,a.tip)
    return 36
end
function D.threat(c,t)
    local x,y,w=t.x,t.y,t.w
    local split=floor(w*.54)
    if t.selected then U.pill(c,x+4,y,w-8,43,"raised",-3) end
    c:art("Disc",x+13,y+16,11,11,t.color)
    local name=c:label(x+34,y,split-34,22,t.name,15,t.reason and "red" or "text")
    c:label(x+34,y+22,split-34,20,t.level.."    "..(t.class or ""),13,t.danger and "red" or "dim")
    right(c,x+split,y,w-split-14,22,t.warning or t.ping or (t.active and "Nearby" or t.age.."s ago"),14,t.warning and "gold" or "sub")
    right(c,x+split,y+22,w-split-14,20,t.targeting and "Targets you" or t.reason or "",13,"red")
    return 45,name
end

D.compactWidth,D.compactHeight=340,504
D.teamWidth,D.teamHeight=1060,573
function D.teams(c,v)
    local x=(v.w-340)/2
    c:rect(0,0,v.w,v.h,"bg",-8)
    U.sky(c,v.w,v.h,.16)
    c:rect(x,0,340,v.h,"nav",-6,.84)
    c:label(x+18,11,225,42,v.map,21)
    icon(c,x+254,13,v.compact and "Plus" or "Minus",v.toggle,v.compact and "Full roster" or "Summary")
    icon(c,x+296,13,"Close",v.close,"Close")
    for i,s in ipairs(v.sides) do
        local start=x+10+(i-1)*160
        center(c,start,75,160,29,s.label.."   "..s.total,19,s.tint)
        center(c,start,108,160,22,"Avg. rank   "..s.average,15,"dim")
        if not v.compact then
            local left=12+(i-1)*700
            c:label(left+6,13,137,38,s.label,20,s.tint)
            local a,b,prev,more=v.slice(i,14)
            U.pager(c,left+145,13,#s.rows,a,b,prev,more)
            for j=a,b do
                local y,r=67+(j-a)*35,s.rows[j]
                if r.heading then U.pill(c,left,y,335,33,"raised",-1) end
                c:art("Disc",left+12,y+12,9,9,r.color)
                c:label(left+32,y,241,33,r.name,16,r.own and "blue" or "text")
                right(c,left+277,y,46,33,r.heading and (r.folded and "+" or "–") or (r.rank and "R"..r.rank or "—"),15)
                c:hit(left,y,335,33,r.toggle,r.tip)
            end
        end
    end
    for i,k in ipairs(v.classes) do
        local y=145+(i-1)*38
        if k.selected then U.pill(c,x+10,y,320,36,"active",-2) end
        center(c,x+16,y,59,36,k.left,16,"blue")
        center(c,x+76,y,188,36,k.label,17,k.color)
        center(c,x+265,y,59,36,k.right,16,"red")
        c:hit(x+10,y,320,36,k.choose,k.selected and "Clear filter" or "Filter by class")
    end
    if not v.compact then
        button(c,x+12,513,153,"Expand all",function() v.foldAll(false) end)
        button(c,x+175,513,153,"Collapse all",function() v.foldAll(true) end)
    end
end
D.editorWidth,D.editorHeight=556,504
function D.editor(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    U.sky(c,v.w,v.h,.2)
    c:label(19,11,311,42,"Edit HUD",25)
    icon(c,503,13,"Close",v.cancel,"Cancel")
    U.tabs(c,17,68,526,{"Battle HUD","Battle alerts","Threat tracker"},v.selected,v.select)
    button(c,18,125,190,v.map,v.nextMap,false,"Right-click for previous map")
    button(c,219,125,179,v.state,v.nextState,false,"Right-click for previous state")
    button(c,410,125,127,v.grid and "Grid on" or "Grid off",v.toggleGrid,v.grid)
    c:label(21,179,518,24,"Drag to reposition panels. Shift-click to adjust by 10.",15,"dim")
    for i,r in ipairs(v.fields) do
        local y=211+(i-1)*44
        c:label(21,y,206,42,r.label,17)
        c:hit(21,y,206,42,nil,r.tip)
        if r.change then
            icon(c,238,y+2,r.edit and "Minus" or "Left",function() r.change("RightButton") end,r.tip)
            icon(c,496,y+2,r.edit and "Plus" or "Right",function() r.change("LeftButton") end,r.tip)
        end
        center(c,280,y,211,42,r.value,17,r.edit and "blue" or "text")
        c:hit(280,y,211,42,r.edit and function() r.edit(280,y,211,42) end or r.change,r.tip)
    end
    button(c,18,445,161,"Reset layout",v.reset)
    button(c,258,445,133,"Cancel",v.cancel)
    button(c,403,445,133,"Save",v.save,true)
end

if ForeverPvP_RegisterDesign then ForeverPvP_RegisterDesign(addon,D)
else print(addon.." requires the matching Forever PvP core.") end
