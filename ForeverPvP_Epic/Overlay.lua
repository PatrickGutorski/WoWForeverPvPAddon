local addon,D=...
local ui=D.ui
local mid,right,icon,button=ui.mid,ui.right,ui.icon,ui.button
local floor,max=math.floor,math.max

local function account(c,h,y)
    local w=h.w
    c:label(14,y,85,32,h.rank,17)
    right(c,100,y,w-114,32,h.progress,16,"sub")
    c:bar(14,y+32,w-28,4,h.rankPct,"white")
    if not h.preview then c:hit(12,y,w-24,38,nil,h.rankTip) end
    c:label(14,y+44,86,32,h.honor.." honor",15,"gold")
    local dx=floor((w-105)/4)
    for i,m in ipairs(h.marks) do
        local x=101+(i-1)*dx
        if h.preview then c:icon("Honor",x+2,y+52,15,"sub")
        else
            c:item(x,y+50,21,m.id)
            c:hit(x+22,y+44,dx-22,32,nil,m.tip)
        end
        mid(c,x+22,y+44,dx-22,32,m.value,13)
    end
    y=y+82
    for _,q in ipairs(h.queues) do
        c:art("Disc",14,y+11,8,8,q.ready and "mint" or "sub")
        c:label(34,y,w-169,30,q.name,15)
        right(c,w-135,y,121,30,q.time,14,q.ready and "mint" or "sub")
        y=y+30
    end
    return y
end

local function objectives(c,h,y)
    local w=h.w
    local half=floor(w/2)
    local left,rightSide=h.scores[1],h.scores[2]
    c:label(13,y,half-77,43,left.label,16,"sub")
    right(c,half-63,y,53,43,left.value,22,left.color)
    c:rect(half,y+11,1,21,"track")
    c:label(half+11,y,54,43,rightSide.value,22,rightSide.color)
    right(c,half+66,y,w-half-79,43,rightSide.label,16,"sub")
    c:bar(0,y+43,half-1,3,left.pct,left.color)
    c:bar(half+1,y+43,half-1,3,rightSide.pct,rightSide.color)
    if not h.preview then h.scoreHit(0,y,w,46) end
    y=y+51
    -- Every slot keeps exactly the same geometry after a capture, including
    -- the reserved width for the two secure controls on its right edge.
    local cols=#h.nodes>8 and 2 or 1
    local count=math.ceil(#h.nodes/cols)
    local width=floor((w-12)/cols)
    for i,n in ipairs(h.nodes) do
        local x=6+floor((i-1)/count)*width
        local top=y+((i-1)%count)*37
        if cols==1 then
            local split=floor(width*.54)
            c:art("Disc",x+3,top+5,27,27,"raised",-2)
            c:icon(n.icon,x+10,top+12,13,n.color)
            c:label(x+39,top,split-39,36,n.name,15)
            right(c,x+split,top,width-split-52,36,n.status,14,n.color)
        else
            c:art("Disc",x+2,top+13,8,8,n.color)
            c:label(x+16,top,width-65,17,width<205 and n.short or n.name,13)
            c:label(x+16,top+17,width-65,16,n.status,12,"sub")
        end
        if n.timer then c:bar(x+11,top+34,width-63,2,n.pct,n.color) end
        if not h.preview then n.bind(x,top,width-3,36) end
    end
    y=y+count*37
    if h.estimate then
        c:card(9,y+3,w-18,29,"raised",-4)
        mid(c,10,y+3,w-20,29,h.estimate,15)
        if not h.preview then h.estimateHit(9,y+3,w-18,29) end
        y=y+38
    end
    return y
end
function D.hud(c,h)
    local w=h.w
    local idle,live=h.kind=="idle",h.kind=="live"
    c:rect(0,0,w,64,"nav",-7)
    if idle then ui.glyph(c,"Mark",10,12,39,"white")
    else ui.cover(c,{scene=h.scene},11,8,36,48,nil,true) end
    local edge=idle and w or w-74
    c:label(59,7,edge-63,26,h.title,17)
    c:label(59,33,edge-63,23,h.timer.."    •    "..(idle and "Session" or live and h.mode or "Completed"),14,h.tint)
    if not h.preview then c:hit(0,0,edge,64,h.open,"Discover") end
    if not idle then
        icon(c,w-72,15,h.small and "Plus" or "Minus",not h.preview and h.cycle,"Change view","sub")
        icon(c,w-38,15,live and "Players" or "Close",not h.preview and (live and h.teams or h.dismiss),live and "Teams" or "Dismiss","sub")
    end
    local y=64
    if idle then y=account(c,h,y)
    elseif live then y=objectives(c,h,y)
    else
        local label,tint=ui.result(h)
        mid(c,10,y,w-20,42,label,23,tint)
        y=y+42
    end
    if not idle and not h.small then
        local dx=floor((w-10)/5)
        for i,s in ipairs(h.stats) do
            local x=5+(i-1)*dx
            mid(c,x,y,dx,22,s.label,13,"dim")
            mid(c,x,y+22,dx,24,s.value,16)
        end
        y=y+53
    end
    local width=floor(w/2)
    for i,g in ipairs(h.gains) do
        local x=(i-1)*width
        c:rect(x+1,y,width-2,52,"card",-5)
        c:label(x+11,y+3,57,24,g.label,14,"sub")
        right(c,x+69,y+3,width-79,24,g.value,16,i==1 and "gold" or "blue")
        right(c,x+11,y+27,width-21,21,g.rate,14,"dim")
        if not h.preview then c:hit(x,y,width,52,nil,g.tip) end
    end
    y=y+55
    local r=h.rep
    if r then
        c:label(12,y,84,28,r.label,14)
        mid(c,96,y,w-175,28,r.value,14,"sub")
        right(c,w-78,y,65,28,r.gain,14,"mint")
        c:bar(12,y+30,w-24,4,r.pct,"mint")
        if not h.preview then c:hit(0,y,w,36,nil,r.tip) end
        y=y+40
    end
    return h.alerts(y)+3
end
function D.panel(c,p)
    local x,y,w=p.x,p.y,p.w
    c:rect(x,y,w,36,"nav")
    c:label(x+12,y,w-116,36,p.title,16)
    right(c,x+w-104,y,32,36,p.count,14,"dim")
    if p.toggle then
        mid(c,x+w-69,y,66,36,p.muted and "Muted" or "Sound",14,p.muted and "dim" or "blue")
        c:hit(x+w-69,y,66,36,p.toggle,"Toggle ping audio")
    end
    return 36
end
function D.alert(c,a)
    local x,y,w=a.x,a.y,a.w
    c:rect(x,y,w,31,"card")
    c:rect(x+4,y+6,3,19,a.tint)
    c:label(x+16,y,w-60,31,(a.name~="" and a.name.."    " or "")..a.message,14)
    right(c,x+w-44,y,34,31,a.seconds.."s",13,"dim")
    c:rect(x,y+30,max(1,w*a.pct),1,a.tint,-2)
    c:hit(x,y,w,31,nil,a.tip)
    return 32
end
function D.threat(c,t)
    local x,y,w=t.x,t.y,t.w
    local split=floor(w*.54)
    c:rect(x,y,w,44,t.selected and "raised" or "nav")
    c:art("Disc",x+8,y+16,10,10,t.color)
    local name=c:label(x+27,y,split-27,24,t.name,15,t.reason and "red" or "text")
    c:label(x+27,y+24,split-27,18,t.level.."   "..(t.class or ""),13,t.danger and "red" or "dim")
    right(c,x+split,y,w-split-10,24,t.warning or t.ping or t.reason or (t.active and "Nearby" or t.age.."s ago"),14,t.warning and "gold" or "sub")
    right(c,x+split,y+24,w-split-10,18,t.targeting and "Targets you" or (t.warning or t.ping) and t.reason or "",13,"red")
    return 45,name
end

D.teamWidth,D.teamHeight=993,560
D.compactWidth,D.compactHeight=348,506
function D.teams(c,v)
    local w=v.w
    c:rect(0,0,w,v.h,"bg",-8)
    c:rect(0,0,348,v.h,"nav",-7)
    ui.cover(c,{scene=v.scene},13,10,40,52,"nav",true)
    c:label(67,9,180,28,v.map,17)
    c:label(67,37,177,23,"Team comparison",14,"dim")
    icon(c,257,17,v.compact and "Plus" or "Minus",v.toggle,v.compact and "Show roster" or "Summary")
    icon(c,305,17,"Close",v.close,"Close")
    for i,s in ipairs(v.sides) do
        local x=14+(i-1)*165
        c:label(x,78,100,26,s.label,17,s.tint)
        right(c,x+101,78,48,26,s.total,17)
        c:label(x,104,151,23,"Avg. rank   "..s.average,15,"dim")
        if not v.compact then
            local left=362+(i-1)*316
            c:label(left,14,123,36,s.label,18,s.tint)
            local a,b,prev,nextPage=v.slice(i,14)
            ui.pager(c,left+134,15,#s.rows,a,b,prev,nextPage)
            for j=a,b do
                local y,r=66+(j-a)*34,s.rows[j]
                if r.heading then c:card(left,y,303,33,"raised") end
                c:art("Disc",left+9,y+12,9,9,r.color)
                c:label(left+26,y,222,33,r.name,15,r.own and "blue" or "text")
                right(c,left+249,y,43,33,r.heading and (r.folded and "+" or "–") or (r.rank and "R"..r.rank or "—"),15)
                c:hit(left,y,303,33,r.toggle,r.tip)
            end
            if a>b then mid(c,left,196,302,40,"No matching players",16,"dim") end
        end
    end
    for i,k in ipairs(v.classes) do
        local y=141+(i-1)*39
        if k.selected then c:card(13,y,321,36,"raised") end
        mid(c,14,y,55,36,k.left,16,"blue")
        mid(c,70,y,204,36,k.label,16,k.color)
        mid(c,275,y,55,36,k.right,16,"red")
        c:hit(13,y,321,36,k.choose,k.selected and "Clear filter" or "Filter by class")
    end
    if not v.compact then
        button(c,14,507,154,"Expand all",function() v.foldAll(false) end)
        button(c,180,507,154,"Collapse all",function() v.foldAll(true) end)
    end
end

D.editorWidth,D.editorHeight=526,488
function D.editor(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    ui.cover(c,{scene=v.scene},17,13,39,50,"bg",true)
    c:label(72,10,323,31,"Edit HUD",22)
    c:label(72,41,390,25,"Drag a panel to reposition it. Shift-click to adjust by 10.",15,"dim")
    icon(c,479,14,"Close",v.cancel,"Cancel")
    ui.tabs(c,12,76,502,{"Battle HUD","Battle alerts","Threat tracker"},v.selected,v.select)
    button(c,17,133,173,v.map,v.nextMap,false,"Right-click for previous map")
    button(c,197,133,166,v.state,v.nextState,false,"Right-click for previous state")
    button(c,370,133,138,v.grid and "Grid on" or "Grid off",v.toggleGrid,v.grid)
    for i,f in ipairs(v.fields) do
        local y=191+(i-1)*44
        c:rect(17,y,492,1,"card")
        c:label(19,y,201,43,f.label,16)
        c:hit(17,y,204,43,nil,f.tip)
        if f.change then
            icon(c,240,y+5,f.edit and "Minus" or "Left",function() f.change("RightButton") end,f.tip)
            icon(c,473,y+5,f.edit and "Plus" or "Right",function() f.change("LeftButton") end,f.tip)
        end
        mid(c,275,y+4,197,35,f.value,17,f.edit and "blue" or "text")
        c:hit(275,y+4,197,35,f.edit and function() f.edit(275,y+4,197,35) end or f.change,f.tip)
    end
    button(c,17,428,132,"Reset layout",v.reset)
    button(c,248,428,123,"Cancel",v.cancel)
    button(c,382,428,127,"Save",v.save,true)
end

if ForeverPvP_RegisterDesign then ForeverPvP_RegisterDesign(addon,D)
else print(addon.." requires the matching Forever PvP core.") end
