local addon,D=...
local ui=D.ui
local text,right,mid=ui.text,ui.right,ui.mid
local icon,button,line=ui.icon,ui.button,ui.line
local floor,min,max=math.floor,math.min,math.max

local function balance(c,h,y)
    local w=h.w
    text(c,13,y,80,28,h.rank,16)
    right(c,94,y,w-108,28,h.progress,14)
    ui.meter(c,13,y+30,w-26,h.rankPct)
    if not h.preview then c:hit(10,y,w-20,36,nil,h.rankTip) end
    text(c,13,y+40,93,35,h.honor.." honor",14,"gold")
    local step=floor((w-111)/4)
    for i,mark in ipairs(h.marks) do
        local x=106+(i-1)*step
        if h.preview then c:icon("Honor",x+2,y+50,16,"gold")
        else
            c:item(x,y+47,21,mark.id)
            c:hit(x+21,y+41,step-21,33,nil,mark.tip)
        end
        mid(c,x+21,y+41,step-21,33,mark.value,13)
    end
    y=y+76
    for _,q in ipairs(h.queues) do
        ui.dot(c,17,y+14,4,q.ready and "mint" or "accent")
        text(c,29,y,w-164,28,q.name,14)
        right(c,w-134,y,120,28,q.time,14,q.ready and "mint" or "dim")
        y=y+28
    end
    return y
end

-- Keep the protected call buttons in the same row for the full match.
local function field(c,h,y)
    local w=h.w
    local left,rightTeam=h.scores[1],h.scores[2]
    local half=floor(w/2)
    text(c,12,y,half-75,32,left.label,15,left.color)
    right(c,half-62,y,50,32,left.value,19,left.color)
    text(c,half+12,y,50,32,rightTeam.value,19,rightTeam.color)
    right(c,half+64,y,w-half-76,32,rightTeam.label,15,rightTeam.color)
    c:rect(half-1,y+8,1,16,"edge",-1)
    local span=half-14
    ui.meter(c,12,y+33,span,left.pct,left.color)
    c:rect(half+2,y+33,span,4,"track",-2)
    if rightTeam.pct>0 then
        local n=span*min(1,rightTeam.pct)
        c:rect(half+2+span-n,y+33,n,4,rightTeam.color,-1)
    end
    if not h.preview then h.scoreHit(0,y,w,40) end
    y=y+45
    local columns=#h.nodes>8 and 2 or 1
    local rows=math.ceil(#h.nodes/columns)
    local width=floor((w-16)/columns)
    for i,node in ipairs(h.nodes) do
        local x=8+floor((i-1)/rows)*width
        local top=y+((i-1)%rows)*34
        local tint=node.color=="white" and "text" or node.color
        line(c,x,top,width-3)
        if columns==2 then
            c:rect(x+3,top+7,2,22,tint,-1)
            text(c,x+10,top+1,width-58,16,width<207 and node.short or node.name,13)
            text(c,x+10,top+17,width-58,16,node.status,12,tint)
        else
            c:icon(node.icon,x+6,top+9,16,tint)
            local split=floor(width*.50)
            text(c,x+31,top,split-31,33,node.name,15)
            right(c,x+split+2,top,width-split-52,33,node.status,14,tint)
        end
        if node.timer then ui.meter(c,x+5,top+30,width-54,node.pct,tint) end
        if not h.preview then node.bind(x,top,width-1,33) end
    end
    y=y+34*rows
    if h.estimate then
        c:rect(0,y,w,28,"purple",-4)
        mid(c,5,y,w-10,28,h.estimate,14,"violet")
        if not h.preview then h.estimateHit(0,y,w,28) end
        y=y+30
    end
    return y
end

function D.hud(c,h)
    local w,idle=h.w,h.kind=="idle"
    local live=h.kind=="live"
    local edge=w-(idle and 8 or 65)
    c:rect(0,0,w,40,"white",-6)
    ui.logo(c,10,8)
    text(c,42,0,edge-133,40,h.title,15)
    right(c,edge-90,0,85,40,h.timer,14,h.tint)
    if not h.preview then c:hit(0,0,edge,40,h.open,"Open battle board") end
    if not idle then
        icon(c,w-62,6,h.small and "Plus" or "Minus",not h.preview and h.cycle,"Change view")
        icon(c,w-32,6,live and "Players" or "Close",not h.preview and (live and h.teams or h.dismiss),live and "Teams" or "Dismiss")
    end
    line(c,0,39,w)
    local y=42
    if idle then y=balance(c,h,y)
    elseif live then y=field(c,h,y)
    else
        ui.status(c,22,y+17,h.result)
        text(c,40,y,w-50,34,h.result,18)
        y=y+36
    end
    if not idle and not h.small then
        local dx=floor((w-12)/5)
        for i,s in ipairs(h.stats) do
            local x=6+(i-1)*dx
            mid(c,x,y,dx,20,s.label,12,"dim")
            mid(c,x,y+20,dx,23,s.value,15)
        end
        y=y+47
    end
    for i,g in ipairs(h.gains) do
        c:rect(0,y,w,29,"white",-6)
        line(c,0,y,w)
        c:icon(i==1 and "Honor" or "Ranks",13,y+8,14,i==1 and "gold" or "accent")
        text(c,35,y,77,29,g.label,14,"sub")
        right(c,112,y,w-233,29,g.value,15,"text")
        right(c,w-114,y,100,29,g.rate,14,"dim")
        if not h.preview then c:hit(0,y,w,29,nil,g.tip) end
        y=y+29
    end
    if h.rep then
        local r=h.rep
        text(c,12,y,96,26,r.label,14)
        mid(c,110,y,w-185,26,r.value,13,"sub")
        right(c,w-75,y,63,26,r.gain,14,"mint")
        ui.meter(c,12,y+27,w-24,r.pct,"mint")
        if not h.preview then c:hit(0,y,w,33,nil,r.tip) end
        y=y+35
    end
    return h.alerts(y)+4
end

function D.panel(c,p)
    local x,y,w=p.x,p.y,p.w
    c:rect(x,y,w,32,"nav",-5)
    c:icon(p.toggle and "Chat" or "ThreatTracker",x+10,y+9,14,"sub")
    text(c,x+32,y,w-123,32,p.title,15)
    right(c,x+w-90,y,29,32,p.count,13,"dim")
    if p.toggle then
        mid(c,x+w-58,y,57,32,p.muted and "Muted" or "Sound",13,"accent")
        c:hit(x+w-58,y,57,32,p.toggle,"Toggle ping audio")
    end
    return 32
end
function D.alert(c,a)
    local x,y,w=a.x,a.y,a.w
    c:rect(x,y,w,30,"white",-5)
    line(c,x,y,w)
    local tint=a.tint=="white" and "sub" or a.tint
    ui.dot(c,x+13,y+14,4,tint)
    text(c,x+26,y,w-67,29,(a.name~="" and a.name.."    " or "")..a.message,14)
    right(c,x+w-41,y,31,29,a.seconds.."s",13,"dim")
    c:rect(x,y+28,max(1,w*a.pct),2,tint,-1)
    c:hit(x,y,w,30,nil,a.tip)
    return 30
end
function D.threat(c,t)
    local x,y,w=t.x,t.y,t.w
    c:rect(x,y,w,42,t.selected and "active" or "white",-5)
    line(c,x,y,w)
    c:rect(x+6,y+9,4,24,t.color,-1)
    local half=floor(w/2)
    local name=text(c,x+18,y+1,half-18,22,t.name,15,t.reason and "red" or "text")
    text(c,x+18,y+23,half-18,18,t.level.."    "..(t.class or ""),13,t.danger and "red" or "dim")
    right(c,x+half,y+1,w-half-11,22,t.warning or t.ping or t.reason or (t.active and "Nearby" or t.age.."s ago"),14,t.warning and "violet" or "sub")
    right(c,x+half,y+23,w-half-11,18,t.targeting and "Targets you" or (t.warning or t.ping) and t.reason or "",13,"red")
    return 42,name
end

D.teamWidth,D.teamHeight=1016,605
D.compactWidth,D.compactHeight=356,495
function D.teams(c,v)
    local w=v.w
    c:rect(0,0,w,v.h or (v.compact and D.compactHeight or D.teamHeight),"white",-7)
    text(c,14,0,w-164,48,v.map,17)
    button(c,w-146,9,101,v.compact and "See roster" or "Summary",v.toggle)
    icon(c,w-37,10,"Close",v.close,"Close")
    line(c,0,48,w)
    local cx=math.floor((w-316)/2)
    for i,s in ipairs(v.sides) do
        local x=cx+(i-1)*164
        text(c,x+5,65,112,26,s.label,16,s.tint)
        right(c,x+117,65,33,26,s.total,16,"text")
        text(c,x+5,91,145,22,"Avg. rank   "..s.average,14,"dim")
        if not v.compact then
            local left=i==1 and 14 or 683
            local a,b,prev,nextPage=v.slice(i,14)
            text(c,left+5,66,136,28,s.label,16,s.tint)
            ui.pager(c,left+143,66,#s.rows,a,b,prev,nextPage)
            for j=a,b do
                local row,y=s.rows[j],105+(j-a)*34
                if row.heading then c:card(left,y,319,34,"raised",-4)
                else line(c,left,y,319) end
                c:rect(left+8,y+10,4,14,row.color,-1)
                text(c,left+19,y,235,34,row.name,14,row.own and "accent" or "text")
                right(c,left+257,y,53,34,row.heading and (row.folded and "+" or "–") or (row.rank and "R"..row.rank or "—"),14)
                c:hit(left,y,319,34,row.toggle,row.tip)
            end
            if #s.rows==0 then mid(c,left,204,318,32,"No matching players",15,"dim") end
        end
    end
    local y0=v.compact and 130 or 148
    for i,k in ipairs(v.classes) do
        local y=y0+(i-1)*(v.compact and 38 or 41)
        if k.selected then c:card(cx,y,316,37,"active",-3) else line(c,cx,y,316) end
        mid(c,cx,y,44,37,k.left,15,"blue")
        mid(c,cx+44,y,228,37,k.label,15)
        mid(c,cx+272,y,44,37,k.right,15,"red")
        c:hit(cx,y,316,37,k.choose,k.selected and "Clear filter" or "Show "..k.label)
    end
    if not v.compact then
        button(c,cx,550,150,"Expand all",function() v.foldAll(false) end)
        button(c,cx+166,550,150,"Collapse all",function() v.foldAll(true) end)
    end
end

D.editorWidth,D.editorHeight=488,466
function D.editor(c,v)
    c:rect(0,0,v.w,v.h,"white",-7)
    text(c,18,0,392,46,"Edit HUD",19)
    icon(c,449,10,"Close",v.cancel,"Cancel")
    ui.tabs(c,17,50,454,{"Battle HUD","Battle alerts","Threat tracker"},v.selected,v.select)
    line(c,0,92,v.w)
    text(c,19,104,101,30,"Preview",14,"dim")
    button(c,123,104,170,v.map,v.nextMap,false,"Right-click for previous map")
    button(c,301,104,168,v.state,v.nextState,false,"Right-click for previous state")
    text(c,19,143,280,30,"Drag a panel to reposition it",14,"dim")
    button(c,333,143,136,"Snap to grid",v.toggleGrid,v.grid,nil,v.grid and "Check" or "Overview")
    for i,f in ipairs(v.fields) do
        local y=185+(i-1)*42
        line(c,18,y,450)
        text(c,19,y,195,41,f.label,15)
        c:hit(17,y,198,41,nil,f.tip)
        if f.change then
            icon(c,221,y+7,f.edit and "Minus" or "Left",function() f.change("RightButton") end,f.tip)
            icon(c,439,y+7,f.edit and "Plus" or "Right",function() f.change("LeftButton") end,f.tip)
        end
        mid(c,252,y+6,183,30,f.value,15,f.edit and "accent" or "text")
        c:hit(252,y+6,183,30,f.edit and function() f.edit(252,y+6,183,30) end or f.change,f.tip)
    end
    line(c,0,403,v.w)
    button(c,18,420,122,"Reset layout",v.reset)
    button(c,252,420,99,"Cancel",v.cancel)
    button(c,359,420,108,"Save",v.save,true)
end

if ForeverPvP_RegisterDesign then ForeverPvP_RegisterDesign(addon,D)
else print(addon.." requires the matching Forever PvP core.") end
