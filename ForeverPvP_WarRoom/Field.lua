local addon,D=...
local U=D.ui
local key,right,mid=U.key,U.endText,U.mid
local floor,max=math.floor,math.max

local function account(c,h,y)
    local w=h.w
    c:label(10,y,85,31,h.rank,16)
    right(c,99,y,w-110,31,h.progress,16,"sub")
    c:bar(10,y+32,w-20,3,h.rankPct,"mint")
    if not h.preview then c:hit(9,y,w-18,38,nil,h.rankTip) end
    c:label(10,y+41,94,31,h.honor.." honor",15,"gold")
    local dx=floor((w-103)/4)
    for i,m in ipairs(h.marks) do
        local x=101+(i-1)*dx
        if h.preview then c:icon("Honor",x,y+49,14,"dim")
        else
            c:item(x,y+47,19,m.id)
            c:hit(x+20,y+41,dx-20,31,nil,m.tip)
        end
        mid(c,x+20,y+41,dx-20,31,m.value,13)
    end
    y=y+78
    for _,q in ipairs(h.queues) do
        c:rect(6,y,w-12,31,q.ready and "active" or "card")
        c:label(13,y,w-158,31,q.name,15)
        right(c,w-143,y,129,31,q.time,15,q.ready and "mint" or "sub")
        y=y+34
    end
    return y
end

local function field(c,h,y)
    local w=h.w
    local half=floor(w/2)
    for i,s in ipairs(h.scores) do
        local x=(i-1)*half
        c:rect(x+1,y,half-2,39,s.color,-5,.09)
        c:label(x+11,y,half-83,39,s.label,16,"sub")
        right(c,x+half-72,y,60,39,s.value,21,s.color)
        c:bar(x+2,y+39,half-4,3,s.pct,s.color)
    end
    if not h.preview then h.scoreHit(0,y,w,42) end
    y=y+47
    local dense=#h.nodes>5
    local count=math.ceil(#h.nodes/(dense and 2 or 1))
    local chart=D.charts[h.scene]
    local row=dense and 35 or 36
    -- The chart is read-only. Protected buttons stay on a fixed grid,
    -- with room for both the objective call and its timer report.
    local mapW=not dense and chart and #h.nodes>0 and floor(w*.35) or 0
    if mapW>0 then
        local height=count*row-2
        U.asset(c,h.scene,5,y,mapW-5,height,-6)
        for i,n in ipairs(h.nodes) do
            local p=chart[i]
            local x=5+floor((mapW-5)*p[1]/1000)
            local top=y+floor(height*p[2]/500)
            local tint=n.timer and "gold" or n.color
            c:art("Disc",x-12,top-12,24,24,tint,-3)
            c:art("Disc",x-11,top-11,22,22,"dark",-2)
            c:icon(n.icon,x-6,top-6,12,tint)
        end
    end
    local span=floor((w-mapW-10)/(dense and 2 or 1))
    for i,n in ipairs(h.nodes) do
        local x=5+mapW+floor((i-1)/count)*span
        local top=y+((i-1)%count)*row
        c:rect(x,top,span-3,row-2,"nav",-6)
        c:rect(x,top,3,row-2,n.color,-3)
        local title=n.name
        if #title*7>(span-80)*(span>252 and .59 or 1) then title=n.short end
        c:icon(n.icon,x+9,top+10,14,n.color)
        if span>252 then
            local label=floor((span-80)*.59)
            c:label(x+31,top,label,row-2,title,15)
            right(c,x+32+label,top,span-83-label,row-2,n.status,14,n.timer and "gold" or n.color)
        else
            c:label(x+29,top,span-78,17,title,14)
            c:label(x+29,top+17,span-78,17,n.status,13,n.timer and "gold" or n.color)
        end
        if n.timer then c:bar(x+6,top+row-4,span-57,2,n.pct,"gold") end
        if not h.preview and n.bind then n.bind(x,top,span-3,row-2) end
    end
    y=y+count*row
    if h.estimate then
        c:rect(5,y+2,w-10,30,"active")
        mid(c,10,y+2,w-20,30,h.estimate,15,"mint")
        if not h.preview then h.estimateHit(5,y+2,w-10,30) end
        y=y+36
    end
    return y
end
function D.hud(c,h)
    local w,idle,live=h.w,h.kind=="idle",h.kind=="live"
    c:rect(0,0,w,55,"nav",-7)
    U.asset(c,"Target",8,8,39,39,-3,h.tint)
    c:icon("Battle",21,21,13,h.tint)
    local edge=idle and w or w-74
    c:label(56,4,edge-61,24,h.title,17)
    c:label(56,28,edge-61,22,h.timer.."    /    "..(idle and "Session" or live and h.mode or "Final"),14,h.tint)
    if not h.preview then c:hit(0,0,edge,55,h.open,"War Room") end
    if not idle then
        U.icon(c,w-74,9,h.small and "Plus" or "Minus",not h.preview and h.cycle,"Change view","sub")
        U.icon(c,w-38,9,live and "Players" or "Close",not h.preview and (live and h.teams or h.dismiss),live and "Compare teams" or "Dismiss","mint")
    end
    local y=55
    if idle then y=account(c,h,y)
    elseif live then y=field(c,h,y)
    else
        mid(c,6,y,w-12,39,h.result,22,U.result(h))
        y=y+39
    end
    if not idle and not h.small then
        local step=floor(w/5)
        for i,s in ipairs(h.stats) do
            local x=step*(i-1)
            mid(c,x,y,step,20,s.label,13,"dim")
            mid(c,x,y+20,step,24,s.value,16,s.color)
        end
        y=y+47
    end
    for i,g in ipairs(h.gains) do
        local width=floor(w/2)
        local x=(i-1)*width
        c:rect(x+2,y,width-4,46,"card")
        c:label(x+11,y+2,46,23,g.label,14,"sub")
        right(c,x+58,y+2,width-69,23,g.value,16,i==1 and "gold" or "mint")
        right(c,x+8,y+25,width-19,19,g.rate,13,"dim")
        if not h.preview then c:hit(x,y,width,46,nil,g.tip) end
    end
    y=y+50
    local r=h.rep
    if r then
        c:label(10,y,77,27,r.label,14)
        mid(c,88,y,w-165,27,r.value,14,"sub")
        right(c,w-75,y,65,27,r.gain,14,"mint")
        c:bar(10,y+28,w-20,3,r.pct,"mint")
        if not h.preview then c:hit(0,y,w,34,nil,r.tip) end
        y=y+37
    end
    return h.alerts(y)+3
end
function D.panel(c,p)
    local x,y,w=p.x,p.y,p.w
    c:rect(x,y,w,34,"card")
    c:rect(x,y,3,34,"mint",-4)
    c:label(x+11,y,w-123,34,p.title:upper(),14,"mint")
    right(c,x+w-112,y,40,34,p.count,14,"sub")
    if p.toggle then
        mid(c,x+w-67,y,67,34,p.muted and "Muted" or "Sound",14,p.muted and "dim" or "mint")
        c:hit(x+w-67,y,67,34,p.toggle,"Toggle ping audio")
    end
    return 35
end
function D.alert(c,a)
    local x,y,w=a.x,a.y,a.w
    c:rect(x,y,w,32,"nav")
    c:label(x+10,y,w-56,31,(a.name~="" and a.name.."   " or "")..a.message,15,a.tint)
    right(c,x+w-45,y,35,31,a.seconds.."s",14,"sub")
    c:rect(x,y+30,max(1,w*a.pct),2,a.tint,-2)
    c:hit(x,y,w,32,nil,a.tip)
    return 34
end
function D.threat(c,t)
    local x,y,w=t.x,t.y,t.w
    local split=floor(w*.53)
    c:rect(x,y,w,44,t.selected and "active" or "nav")
    c:rect(x,y,4,44,t.color,-3)
    local name=c:label(x+13,y,split-14,24,t.name,16,t.reason and "red" or "text")
    c:label(x+13,y+24,split-14,19,t.level.."   "..(t.class or ""),13,t.danger and "red" or "dim")
    right(c,x+split,y,w-split-9,24,t.warning or t.ping or t.reason or (t.active and "Nearby" or t.age.."s ago"),14,t.warning and "gold" or "sub")
    right(c,x+split,y+24,w-split-9,19,t.targeting and "Targets you" or (t.warning or t.ping) and t.reason or "",13,"red")
    return 46,name
end

D.teamWidth,D.teamHeight=1032,578
D.compactWidth,D.compactHeight=348,514
function D.teams(c,v)
    local x0=v.compact and 0 or 342
    c:rect(0,0,v.w,v.h,"bg",-8)
    c:rect(x0,0,348,v.h,"nav",-7)
    c:label(x0+15,7,231,30,v.map,19)
    c:label(x0+15,37,231,25,"TEAM COMPARISON",14,"mint")
    U.icon(c,x0+258,14,v.compact and "Plus" or "Minus",v.toggle,v.compact and "Show roster" or "Summary")
    U.icon(c,x0+302,14,"Close",v.close,"Close")
    for i,s in ipairs(v.sides) do
        local x=x0+14+(i-1)*164
        c:rect(x,72,156,2,s.tint)
        c:label(x,78,100,26,s.label,17,s.tint)
        right(c,x+101,78,50,26,s.total,18)
        c:label(x,104,151,23,"Avg. rank   "..s.average,15,"dim")
        if not v.compact then
            local left=11+(i-1)*690
            local a,b,prev,nextPage=v.slice(i,14)
            U.pager(c,left+145,14,#s.rows,a,b,prev,nextPage)
            c:label(left+8,15,134,36,s.label,20,s.tint)
            for j=a,b do
                local y,r=64+(j-a)*36,s.rows[j]
                if r.heading then c:rect(left,y,319,34,"card") end
                c:rect(left+9,y+8,3,18,r.color)
                c:label(left+21,y,230,34,r.name,16,r.own and "mint" or "text")
                right(c,left+253,y,54,34,r.heading and (r.folded and "+" or "–") or (r.rank and "R"..r.rank or "—"),15)
                c:hit(left,y,319,34,r.toggle,r.tip)
            end
            if a>b then mid(c,left,181,319,48,"No matching players",17,"dim") end
        end
    end
    for i,k in ipairs(v.classes) do
        local y=142+(i-1)*40
        c:rect(x0+12,y,324,37,k.selected and "active" or "card")
        mid(c,x0+12,y,52,37,k.left,17,"blue")
        mid(c,x0+66,y,216,37,k.label,17,k.color)
        mid(c,x0+284,y,52,37,k.right,17,"red")
        c:hit(x0+12,y,324,37,k.choose,k.selected and "Clear filter" or "Filter by class")
    end
    if not v.compact then
        key(c,x0+12,521,156,"Expand all",function() v.foldAll(false) end)
        key(c,x0+180,521,156,"Collapse all",function() v.foldAll(true) end)
    end
end
D.editorWidth,D.editorHeight=538,506
function D.editor(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    U.asset(c,"Target",13,11,45,45,-3,"mint")
    c:icon("MoveCursor",28,26,15,"mint")
    c:label(66,4,383,32,"War Room   /   Layout",22)
    c:label(66,36,422,24,"Drag panels to move them. Shift-click to adjust by 10.",15,"dim")
    U.icon(c,490,15,"Close",v.cancel,"Cancel")
    U.tabs(c,16,76,508,{"Battle HUD","Battle alerts","Threat tracker"},v.selected,v.select)
    key(c,16,128,171,v.map,v.nextMap,false,"Right-click for previous map")
    key(c,197,128,178,v.state,v.nextState,false,"Right-click for previous state")
    key(c,385,128,136,v.grid and "Grid on" or "Grid off",v.toggleGrid,v.grid)
    for i,f in ipairs(v.fields) do
        local y=184+(i-1)*48
        c:rect(16,y,505,44,"nav")
        c:label(29,y,184,44,f.label,16,"sub")
        c:hit(17,y,202,44,nil,f.tip)
        if f.change then
            U.icon(c,222,y+4,f.edit and "Minus" or "Left",function() f.change("RightButton") end,f.tip)
            U.icon(c,481,y+4,f.edit and "Plus" or "Right",function() f.change("LeftButton") end,f.tip)
        end
        mid(c,260,y+4,218,36,f.value,17,f.edit and "mint" or "text")
        c:hit(260,y+4,218,36,f.edit and function() f.edit(260,y+4,218,36) end or f.change,f.tip)
    end
    key(c,16,451,147,"Reset layout",v.reset)
    key(c,250,451,118,"Cancel",v.cancel)
    key(c,378,451,143,"Save",v.save,true)
end

if ForeverPvP_RegisterDesign then ForeverPvP_RegisterDesign(addon,D)
else print(addon.." requires the matching Forever PvP core.") end
