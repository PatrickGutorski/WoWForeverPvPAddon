local addon,D=...
local ui=D.ui
local mid,right,button,icon=ui.mid,ui.right,ui.button,ui.icon
local floor,min,max=math.floor,math.min,math.max

local function session(c,h,y)
    local w=h.w
    ui.glyph(c,"Crest",12,y+5,57)
    c:label(80,y+7,83,27,h.rank,18)
    right(c,164,y+7,w-179,27,h.progress,16,"sub")
    c:bar(80,y+41,w-95,6,h.rankPct,"victory")
    if not h.preview then c:hit(0,y,w,64,nil,h.rankTip) end
    c:label(12,y+65,95,31,h.honor.." honor",15,"gold")
    local step=floor((w-111)/4)
    for i,m in ipairs(h.marks) do
        local x=108+(i-1)*step
        if h.preview then c:icon("Honor",x+2,y+72,16,"sub")
        else
            c:item(x,y+69,22,m.id)
            c:hit(x+22,y+65,step-22,31,nil,m.tip)
        end
        mid(c,x+22,y+65,step-22,31,m.value,13)
    end
    y=y+103
    for _,q in ipairs(h.queues) do
        c:rect(0,y,w,30,q.ready and "active" or "card")
        c:label(10,y,w-154,30,q.name,15)
        right(c,w-139,y,129,30,q.time,15,q.ready and "mint" or "sub")
        y=y+32
    end
    return y
end

local function arena(c,h,y)
    local w=h.w
    local half=floor(w/2)
    for i,s in ipairs(h.scores) do
        local x=(i-1)*half
        c:rect(x,y,half,43,i==1 and "win" or "loss")
        c:label(x+11,y,half-81,43,s.label,16,"sub")
        right(c,x+half-68,y,56,43,s.value,21,s.color)
        c:bar(x,y+43,half,4,s.pct,s.color)
    end
    if not h.preview then h.scoreHit(0,y,w,47) end
    y=y+52
    -- Callout anchors are stable for the whole match. Reserve two controls on
    -- every row even when no objective timer is visible.
    local columns=#h.nodes>8 and 2 or 1
    local rows=math.ceil(#h.nodes/columns)
    local width=floor((w-12)/columns)
    for i,n in ipairs(h.nodes) do
        local x=6+floor((i-1)/rows)*width
        local top=y+((i-1)%rows)*39
        c:rect(x,top,width-3,36,"card",-6)
        c:rect(x,top,3,36,n.color,-3)
        if columns==1 then
            c:icon(n.icon,x+13,top+9,17,n.color)
            c:label(x+41,top,width-199,34,width<350 and n.short or n.name,15)
            right(c,x+width-156,top,99,34,n.status,14,n.color)
        else
            c:label(x+10,top,width-65,18,width<220 and n.short or n.name,14)
            c:label(x+10,top+18,width-65,16,n.status,13,n.color)
        end
        if n.timer then c:bar(x+4,top+34,width-58,2,n.pct,n.color) end
        if not h.preview then n.bind(x,top,width-5,36) end
    end
    y=y+rows*39
    if h.estimate then
        mid(c,5,y,w-10,32,h.estimate,15,"sub")
        if not h.preview then h.estimateHit(0,y,w,32) end
        y=y+35
    end
    return y
end
function D.hud(c,h)
    local w=h.w
    local live,idle=h.kind=="live",h.kind=="idle"
    local edge=idle and w or w-74
    c:rect(0,0,w,44,"accent")
    ui.glyph(c,"Rival",10,8,28)
    local timerWidth=min(132,max(63,#h.timer*8))
    c:label(49,0,edge-timerWidth-58,44,h.title,17)
    right(c,edge-timerWidth-6,0,timerWidth,44,h.timer,16,h.tint=="red" and "gold" or "text")
    if not h.preview then c:hit(0,0,edge,44,h.open,"Open profile") end
    if not idle then
        icon(c,w-72,5,h.small and "Plus" or "Minus",not h.preview and h.cycle,"Change view","pale")
        icon(c,w-37,5,live and "Players" or "Close",not h.preview and (live and h.teams or h.dismiss),live and "Teams" or "Dismiss","pale")
    end
    local y=44
    if live then y=arena(c,h,y)
    elseif idle then y=session(c,h,y)
    else
        local title,color,fill=ui.result(h)
        c:rect(0,y,w,44,fill)
        mid(c,0,y,w,44,title,24,color)
        y=y+48
    end
    if not idle and not h.small then
        local step=floor(w/5)
        for i,s in ipairs(h.stats) do
            local x=(i-1)*step
            mid(c,x,y,step,25,s.value,16,s.color)
            mid(c,x,y+25,step,19,s.label,13,"dim")
        end
        y=y+51
    end
    local width=floor(w/2)
    for i,g in ipairs(h.gains) do
        local x=(i-1)*width
        c:rect(x+1,y,width-2,48,"card")
        c:label(x+10,y+1,60,24,g.label,15,"sub")
        right(c,x+72,y+1,width-82,24,g.value,17,i==1 and "gold" or "violet")
        right(c,x+10,y+25,width-20,21,g.rate,14,"dim")
        if not h.preview then c:hit(x,y,width,48,nil,g.tip) end
    end
    y=y+50
    local r=h.rep
    if r then
        c:label(12,y,84,29,r.label,14,"mint")
        mid(c,97,y,w-175,29,r.value,14,"sub")
        right(c,w-77,y,64,29,r.gain,14)
        c:bar(12,y+30,w-24,4,r.pct,"mint")
        if not h.preview then c:hit(0,y,w,35,nil,r.tip) end
        y=y+41
    end
    return h.alerts(y)+2
end
function D.panel(c,p)
    local x,y,w=p.x,p.y,p.w
    c:rect(x,y,w,34,"raised")
    c:icon(p.title=="Battle Alerts" and "BattleAlerts" or "ThreatTracker",x+10,y+9,16,"blue")
    c:label(x+36,y,w-139,34,p.title,16)
    right(c,x+w-102,y,30,34,p.count,15,"sub")
    if p.toggle then
        mid(c,x+w-67,y,67,34,p.muted and "Muted" or "Sound",14,p.muted and "dim" or "mint")
        c:hit(x+w-67,y,67,34,p.toggle,"Toggle ping audio")
    end
    return 35
end
function D.alert(c,a)
    local x,y,w=a.x,a.y,a.w
    c:rect(x,y,w,31,"nav")
    c:rect(x+5,y+5,4,20,a.tint,-2)
    c:label(x+18,y,w-71,30,(a.name~="" and a.name.."   " or "")..a.message,15)
    right(c,x+w-49,y,39,30,a.seconds.."s",14,a.tint)
    c:rect(x,y+30,max(1,w*a.pct),2,a.tint,-1)
    c:hit(x,y,w,32,nil,a.tip)
    return 34
end
function D.threat(c,t)
    local x,y,w=t.x,t.y,t.w
    local split=floor(w*.53)
    c:rect(x,y,w,43,t.selected and "active" or t.reason and "loss" or "card")
    c:rect(x,y,4,43,t.color,-1)
    local label=c:label(x+13,y,split-14,24,t.name,16,t.color)
    c:label(x+13,y+24,split-14,18,t.level.."   "..(t.class or ""),13,t.danger and "red" or "sub")
    right(c,x+split,y,w-split-10,24,t.warning or t.ping or (t.active and "Nearby" or t.age.."s ago"),14,t.warning and "gold" or "sub")
    right(c,x+split,y+24,w-split-10,18,t.targeting and "Targets you" or t.reason or "",13,"red")
    return 45,label
end

D.compactWidth,D.compactHeight=370,509
D.teamWidth,D.teamHeight=1050,572
local function roster(c,v,i,s)
    local x=i==1 and 14 or 713
    c:card(x,64,323,492,"nav")
    c:label(x+11,71,120,34,s.label,18,s.tint)
    local a,b,prev,nextPage=v.slice(i,13)
    ui.pager(c,x+151,71,#s.rows,a,b,prev,nextPage)
    for j=a,b do
        local r,y=s.rows[j],114+(j-a)*33
        if r.heading then c:card(x+5,y,313,32,i==1 and "win" or "loss") end
        c:rect(x+14,y+8,3,16,r.color)
        c:label(x+27,y,226,32,r.name,15,r.own and "gold" or r.heading and r.color or "text")
        right(c,x+259,y,47,32,r.heading and (r.folded and "+" or "–") or r.rank and "R"..r.rank or "—",15,"sub")
        c:hit(x+5,y,313,32,r.toggle,r.tip)
    end
    if a>b then mid(c,x,268,323,44,"No matching players",17,"dim") end
end
function D.teams(c,v)
    local w=v.w
    local center=floor(w/2)
    c:rect(0,0,w,v.h,"bg",-8)
    c:rect(0,0,w,50,"accent")
    ui.glyph(c,"Rival",12,10,30)
    c:label(52,0,w-153,50,v.map,18)
    icon(c,w-90,8,v.compact and "Plus" or "Minus",v.toggle,v.compact and "Expand roster" or "Summary")
    icon(c,w-44,8,"Close",v.close,"Close")
    for i,s in ipairs(v.sides) do
        local x=center-172+(i-1)*177
        c:card(x,65,167,66,i==1 and "win" or "loss")
        mid(c,x,69,167,31,s.label.."   "..s.total,18,s.tint)
        mid(c,x,102,167,23,"Avg. rank   "..s.average,15,"sub")
        if not v.compact then roster(c,v,i,s) end
    end
    for i,k in ipairs(v.classes) do
        local y=140+(i-1)*40
        if k.selected then c:card(center-172,y,344,39,"raised") end
        mid(c,center-171,y,42,37,k.left,17,"blue")
        mid(c,center-80,y,160,37,k.label,16,k.color)
        mid(c,center+129,y,42,37,k.right,17,"red")
        local peak=max(tonumber(k.left) or 0,tonumber(k.right) or 0,1)
        for j,key in ipairs({"left","right"}) do
            local n=tonumber(k[key])
            if n and n>0 then
                local len=floor(51*n/peak)
                c:rect(j==1 and center-80-len or center+80,y+16,len,5,j==1 and "victory" or "defeat")
            end
        end
        c:hit(center-172,y,344,39,k.choose,k.selected and "Clear filter" or "Filter by class")
    end
    if not v.compact then
        button(c,center-172,518,167,"Expand all",function() v.foldAll(false) end)
        button(c,center+5,518,167,"Collapse all",function() v.foldAll(true) end)
    end
end

D.editorWidth,D.editorHeight=512,480
function D.editor(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    c:rect(0,0,v.w,48,"accent")
    ui.glyph(c,"Rival",13,9,30)
    c:label(57,0,352,48,"HUD layout",20)
    icon(c,465,7,"Close",v.cancel,"Cancel")
    ui.tabs(c,14,63,489,{"Battle HUD","Battle alerts","Threat tracker"},v.selected,v.select)
    button(c,14,111,178,v.map,v.nextMap,false,"Preview map • Right-click for previous")
    button(c,197,111,182,v.state,v.nextState,false,"Preview state • Right-click for previous")
    button(c,384,111,114,v.grid and "Grid on" or "Grid off",v.toggleGrid,v.grid)
    for i,f in ipairs(v.fields) do
        local y=159+(i-1)*44
        c:rect(14,y,484,1,"track")
        c:label(21,y,165,42,f.label,16)
        c:hit(14,y,170,42,nil,f.tip)
        if f.change then
            icon(c,193,y+4,f.edit and "Minus" or "Left",function() f.change("RightButton") end,f.tip)
            icon(c,461,y+4,f.edit and "Plus" or "Right",function() f.change("LeftButton") end,f.tip)
        end
        mid(c,230,y+4,228,34,f.value,17,f.edit and "blue" or "text")
        c:hit(230,y+4,228,34,f.edit and function() f.edit(230,y+4,228,34) end or f.change,f.tip)
    end
    mid(c,15,384,482,37,"Drag panels to position them. Shift-click to adjust by 10.",15,"dim")
    button(c,14,429,150,"Reset layout",v.reset)
    button(c,247,429,120,"Cancel",v.cancel)
    button(c,377,429,121,"Save",v.save,true)
end

if ForeverPvP_RegisterDesign then ForeverPvP_RegisterDesign(addon,D)
else print(addon.." requires the matching Forever PvP core.") end
