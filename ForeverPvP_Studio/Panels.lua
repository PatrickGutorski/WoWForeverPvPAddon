local addon,D=...
local U=D.ui
local mid,right,icon,button,rule=U.mid,U.right,U.icon,U.button,U.rule
local floor,max=math.floor,math.max
local function idle(c,h,y)
    local w=h.w
    for _,q in ipairs(h.queues) do
        c:art("Disc",12,y+11,8,8,q.ready and "mint" or "accent")
        c:label(30,y,w-172,31,q.name,15)
        right(c,w-141,y,130,31,q.time,15,q.ready and "mint" or "text")
        y=y+31
    end
    c:label(12,y,92,32,h.rank,16)
    right(c,108,y,w-121,32,h.progress,15,"sub")
    c:bar(12,y+33,w-24,4,h.rankPct,"accent")
    if not h.preview then c:hit(10,y,w-20,40,nil,h.rankTip) end
    c:label(12,y+43,95,34,h.honor.." honor",15,"gold")
    local dx=floor((w-113)/4)
    for i,m in ipairs(h.marks) do
        local x=108+(i-1)*dx
        if h.preview then c:icon("Honor",x,y+53,15,"gold")
        else
            c:item(x,y+50,21,m.id)
            c:hit(x+22,y+43,dx-22,34,nil,m.tip)
        end
        mid(c,x+22,y+43,dx-22,34,m.value,13)
    end
    return y+80
end

local function live(c,h,y)
    local w=h.w
    local span=floor(w/2)
    for i,s in ipairs(h.scores) do
        local x=span*(i-1)
        c:label(x+10,y,span-82,37,s.label,16,"sub")
        right(c,x+span-68,y,58,37,s.value,21,s.color)
        c:bar(x+5,y+37,span-10,4,s.pct,s.color)
    end
    if not h.preview then h.scoreHit(0,y,w,42) end
    y=y+50
    -- Stable by objective ID. Timers, flags and ownership changes never
    -- reflow the protected controls while the player is in combat.
    local columns=#h.nodes>8 and 2 or 1
    local dx=floor((w-12)/columns)
    for i,n in ipairs(h.nodes) do
        local x,top=6+(i-1)%columns*dx,y+floor((i-1)/columns)*36
        local tint=n.color=="white" and "sub" or n.color
        if floor((i-1)/columns)%2==0 then c:rect(x,top,dx-1,35,"nav") end
        if columns==1 then
            c:icon(n.icon,x+7,top+10,15,tint)
            local split=floor(dx*.5)
            c:label(x+29,top,split-32,35,n.name,15)
            right(c,x+split,top,dx-split-52,35,n.status,14,tint)
        else
            c:rect(x+3,top+5,3,26,tint)
            c:label(x+10,top,dx-59,18,dx<210 and n.short or n.name,13)
            c:label(x+10,top+18,dx-59,16,n.status,12,tint)
        end
        if n.timer then c:bar(x+5,top+32,dx-56,3,n.pct,tint) end
        if not h.preview then n.bind(x,top,dx-2,35) end
    end
    y=y+math.ceil(#h.nodes/columns)*36+4
    if h.estimate then
        c:card(7,y,w-14,29,"paper",-5)
        mid(c,10,y,w-20,29,h.estimate,15,"violet")
        if not h.preview then h.estimateHit(7,y,w-14,29) end
        y=y+33
    end
    return y
end
local activities={queue="Queue status",city="Prepare gear",field="Field report"}
function D.hud(c,h)
    local w=h.w
    local active=h.kind~="idle"
    local playing=h.kind=="live"
    local title=h.title=="Forever PvP" and activities[h.activity] or h.title
    local edge=w-(active and 66 or 6)
    if active then
        U.cover(c,{scene=h.scene},0,0,w,53)
        c:rect(0,0,w,53,"dark",-3,.69)
    else
        c:rect(0,0,w,53,"paper")
    end
    local color=active and "white" or "text"
    c:label(12,4,edge-100,26,title,17,color)
    c:label(12,30,edge-100,20,playing and h.mode or active and h.result or "PvP Studio",13,active and "sky" or "violet")
    right(c,edge-87,0,81,53,h.timer,15,active and (h.tint=="red" and "FFB1BE" or "white") or h.tint)
    if not h.preview then c:hit(0,0,edge,53,h.open,"Open Now") end
    if active then
        icon(c,w-65,11,h.small and "Plus" or "Minus",not h.preview and h.cycle,"Change view","white")
        icon(c,w-33,11,playing and "Players" or "Close",not h.preview and (playing and h.teams or h.dismiss),playing and "Compare teams" or "Dismiss","white")
    end
    local y=55
    if not active then y=idle(c,h,y)
    elseif playing then y=live(c,h,y) end
    if active and not h.small then
        local step=floor((w-10)/5)
        for i,k in ipairs(h.stats) do
            local x=5+(i-1)*step
            mid(c,x,y,step,22,k.label,13,"dim")
            mid(c,x,y+22,step,24,k.value,16)
        end
        y=y+51
    end
    local half=floor(w/2)
    for i,g in ipairs(h.gains) do
        local x=(i-1)*half
        c:rect(x,y,half-1,48,"nav")
        c:label(x+10,y+2,53,24,g.label,14,"sub")
        right(c,x+65,y+2,half-75,24,g.value,16,i==1 and "gold" or "accent")
        right(c,x+10,y+26,half-20,19,g.rate,13,"dim")
        if not h.preview then c:hit(x,y,half,48,nil,g.tip) end
    end
    y=y+50
    if h.rep then
        local r=h.rep
        c:label(11,y,83,27,r.label,14)
        mid(c,95,y,w-169,27,r.value,13,"sub")
        right(c,w-73,y,62,27,r.gain,14,"mint")
        c:bar(11,y+28,w-22,4,r.pct,"mint")
        if not h.preview then c:hit(11,y,w-22,32,nil,r.tip) end
        y=y+36
    end
    return h.alerts(y)+3
end
function D.panel(c,p)
    local x,y,w=p.x,p.y,p.w
    c:rect(x,y,w,34,"paper")
    c:icon(p.toggle and "Chat" or "ThreatTracker",x+10,y+10,14,"accent")
    c:label(x+34,y,w-131,34,p.title,15)
    right(c,x+w-97,y,32,34,p.count,14,"dim")
    if p.toggle then
        mid(c,x+w-60,y,57,34,p.muted and "Muted" or "Sound",14,"accent")
        c:hit(x+w-60,y,57,34,p.toggle,"Toggle ping audio")
    end
    return 34
end
function D.alert(c,a)
    local x,y,w=a.x,a.y,a.w
    local tint=a.tint=="white" and "dim" or a.tint
    c:rect(x,y,w,32,"white")
    c:art("Disc",x+11,y+12,8,8,tint)
    c:label(x+27,y,w-68,31,(a.name~="" and a.name.."    " or "")..a.message,15)
    right(c,x+w-40,y,31,31,a.seconds.."s",13,"dim")
    c:rect(x,y+30,max(1,w*a.pct),2,tint,-1)
    c:hit(x,y,w,32,nil,a.tip)
    return 32
end
function D.threat(c,t)
    local x,y,w=t.x,t.y,t.w
    local dx=floor(w*.49)
    c:rect(x,y,w,43,t.selected and "active" or "white")
    c:rect(x+5,y+6,3,31,t.color)
    local name=c:label(x+16,y+1,dx-16,22,t.name,15,t.reason and "red" or "text")
    c:label(x+16,y+23,dx-16,19,t.level.."   "..(t.class or ""),13,t.danger and "red" or "dim")
    right(c,x+dx,y+1,w-dx-11,22,t.warning or t.ping or t.reason or (t.active and "Nearby" or t.age.."s ago"),14,"violet")
    right(c,x+dx,y+23,w-dx-11,19,t.targeting and "Targets you" or (t.warning or t.ping) and t.reason or "",13,"red")
    return 43,name
end

D.teamWidth,D.teamHeight=1062,572
D.compactWidth,D.compactHeight=362,493
function D.teams(c,v)
    local w=v.w
    c:rect(0,0,w,v.h,"white",-8)
    c:rect(0,0,w,57,"nav")
    c:label(17,0,w-183,57,v.map,19)
    button(c,w-157,12,108,v.compact and "Full roster" or "Summary",v.toggle,true)
    icon(c,w-41,13,"Close",v.close,"Close")
    local center=floor((w-326)/2)
    for i,s in ipairs(v.sides) do
        local x=center+(i-1)*170
        c:label(x,72,108,27,s.label,17,s.tint)
        right(c,x+109,72,46,27,s.total,17)
        c:label(x,99,156,22,"Avg. rank   "..s.average,14,"dim")
        if not v.compact then
            local left=i==1 and 15 or 712
            local a,b,prev,more=v.slice(i,13)
            c:label(left+3,71,144,36,s.label,18,s.tint)
            U.pager(c,left+151,74,#s.rows,a,b,prev,more)
            for j=a,b do
                local y,r=114+(j-a)*34,s.rows[j]
                if r.heading then c:card(left,y,334,33,"raised",-5) else rule(c,left,y,334) end
                c:rect(left+8,y+7,4,20,r.color)
                c:label(left+21,y,247,33,r.name,15,r.own and "accent" or "text")
                right(c,left+270,y,54,33,r.heading and (r.folded and "+" or "–") or (r.rank and "R"..r.rank or "—"),15)
                c:hit(left,y,334,33,r.toggle,r.tip)
            end
            if b<a then mid(c,left,217,334,41,"No matching players",16,"dim") end
        end
    end
    for i,k in ipairs(v.classes) do
        local y=134+(i-1)*38
        if k.selected then c:card(center,y,326,36,"active",-5) else rule(c,center,y,326) end
        mid(c,center,y,51,36,k.left,16,"blue")
        mid(c,center+53,y,220,36,k.label,15)
        mid(c,center+275,y,51,36,k.right,16,"red")
        c:hit(center,y,326,36,k.choose,k.selected and "Clear class filter" or "Filter by class")
    end
    if not v.compact then
        button(c,center,508,157,"Expand all",function() v.foldAll(false) end)
        button(c,center+169,508,157,"Collapse all",function() v.foldAll(true) end)
    end
end

D.editorWidth,D.editorHeight=510,469
function D.editor(c,v)
    c:rect(0,0,v.w,v.h,"white",-8)
    c:label(18,3,413,46,"Studio   /   Edit HUD",20)
    icon(c,464,11,"Close",v.cancel,"Cancel")
    U.tabs(c,17,55,476,{"Battle HUD","Battle alerts","Threat tracker"},v.selected,v.select)
    button(c,17,106,173,v.map,v.nextMap,false,"Right-click for previous map")
    button(c,199,106,163,v.state,v.nextState,false,"Right-click for previous state")
    button(c,371,106,122,v.grid and "Grid on" or "Grid off",v.toggleGrid,v.grid)
    c:label(19,147,474,30,"Drag panels to reposition them. Shift-click to adjust by 10.",15,"dim")
    for i,f in ipairs(v.fields) do
        local y=183+(i-1)*43
        rule(c,17,y,476)
        c:label(20,y,196,42,f.label,16)
        c:hit(18,y,198,42,nil,f.tip)
        if f.change then
            icon(c,222,y+6,f.edit and "Minus" or "Left",function() f.change("RightButton") end,f.tip)
            icon(c,461,y+6,f.edit and "Plus" or "Right",function() f.change("LeftButton") end,f.tip)
        end
        mid(c,255,y+5,203,33,f.value,16,f.edit and "accent" or "text")
        c:hit(255,y+5,203,33,f.edit and function() f.edit(255,y+5,203,33) end or f.change,f.tip)
    end
    button(c,17,416,128,"Reset layout",v.reset)
    button(c,264,416,106,"Cancel",v.cancel)
    button(c,383,416,110,"Save",v.save,true)
end
if ForeverPvP_RegisterDesign then ForeverPvP_RegisterDesign(addon,D)
else print(addon.." requires the matching Forever PvP core.") end
