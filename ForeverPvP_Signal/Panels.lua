local addon,D=...
local ui=D.ui
local center,right,line,btn,iconBtn=ui.center,ui.right,ui.line,ui.btn,ui.iconBtn
local dot,meter,segments=ui.dot,ui.meter,ui.segments
local floor,min,max=math.floor,math.min,math.max

-- Keep the clock and score fixed. Changes in forecasts, rewards and
-- reputation are all below the protected callout controls.
local function score(c,h,y)
    local half=floor(h.w/2)
    for i,team in ipairs(h.scores) do
        local x=9+(i-1)*half
        local w=half-18
        c:label(x,y,w-52,30,team.label,14,team.color)
        right(c,x+w-52,y,52,30,team.value,17,"text")
        meter(c,x,y+31,w,team.pct,team.color)
    end
    if not h.preview then h.scoreHit(0,y,h.w,40) end
    return y+42
end
local function objectives(c,h,y)
    local count=#h.nodes
    if count==0 then return y end
    local columns=count>8 and 2 or 1
    local width=floor((h.w-16)/columns)
    local rows=math.ceil(count/columns)
    for i,n in ipairs(h.nodes) do
        local x=8+floor((i-1)/rows)*width
        local top=y+((i-1)%rows)*32
        c:rect(x,top,width-2,30,i%2==1 and "card" or "1D1D1F",-6)
        c:rect(x,top,2,30,n.color,-1)
        if columns>1 then
            local full=width>=210
            c:label(x+7,top+1,width-54,14,full and n.name or n.short,12)
            c:label(x+7,top+15,width-54,14,n.status,11,n.color)
        else
            c:icon(n.icon,x+10,top+7,16,n.color)
            local w=floor((width-87)*.53)
            c:label(x+34,top,w,30,n.name,14)
            right(c,x+35+w,top,width-86-w,30,n.status,14,n.color)
        end
        if n.pct>0 then c:rect(x+3,top+29,(width-8)*min(1,n.pct),1,n.color,1,.8) end
        if not h.preview then n.bind(x,top,width-2,30) end
    end
    return y+32*rows
end
local function income(c,h,y)
    local w=floor((h.w-18)/2)
    for i,g in ipairs(h.gains) do
        local x=8+(i-1)*(w+2)
        c:rect(x,y,w,46,"card",-5)
        c:label(x+8,y+1,w-16,18,g.label,12,"dim")
        local split=floor(w*.47)
        c:label(x+8,y+19,split-5,24,g.value,16,i==1 and "blue" or "violet")
        right(c,x+split+3,y+19,w-split-10,24,g.rate,13)
        if not h.preview then c:hit(x,y,w,46,nil,g.tip) end
    end
    return y+48
end
local function wallet(c,h,y)
    local w=h.w
    c:label(10,y,92,28,h.rank,16)
    right(c,103,y,w-114,28,h.progress,14)
    meter(c,10,y+30,w-20,h.rankPct,"blue")
    if not h.preview then c:hit(8,y,w-16,36,nil,h.rankTip) end
    c:label(10,y+39,90,36,h.honor.." honor",14,"gold")
    local step=floor((w-103)/4)
    for i,m in ipairs(h.marks) do
        local x=100+(i-1)*step
        if h.preview then c:icon("Honor",x,y+48,18,"gold")
        else
            c:item(x,y+47,21,m.id)
            c:hit(x+21,y+39,step-21,35,nil,m.tip)
        end
        center(c,x+21,y+39,step-21,36,m.value,13)
    end
    y=y+76
    for _,q in ipairs(h.queues) do
        dot(c,13,y+13,3,q.ready and "mint" or "dim")
        c:label(24,y,w-166,26,q.name,14)
        right(c,w-141,y,130,26,q.time,14,q.ready and "mint" or "sub")
        y=y+27
    end
    return y
end
function D.hud(c,h)
    local w,live=h.w,h.kind=="live"
    local idle=h.kind=="idle"
    local tools=idle and 6 or 70
    c:rect(0,0,w,36,"nav",-6)
    ui.logo(c,10,7)
    c:label(38,0,w-tools-134,36,h.title,15)
    right(c,w-tools-94,0,89,36,h.timer,14,h.tint)
    if not h.preview then c:hit(0,0,w-tools,36,h.open,"Open Signal") end
    if not idle then
        iconBtn(c,w-70,3,31,30,h.small and "Plus" or "Minus",not h.preview and h.cycle,"Change view",true)
        iconBtn(c,w-35,3,31,30,live and "Players" or "Close",not h.preview and (live and h.teams or h.dismiss),live and "Team composition" or "Dismiss result")
    end
    local y=38
    if idle then y=wallet(c,h,y)
    elseif live then
        y=score(c,h,y)
        if h.mode=="Objectives" then y=objectives(c,h,y) end
        if h.estimate then
            c:rect(8,y,w-16,27,"1D2736",-5)
            center(c,10,y,w-20,27,h.estimate,14,"blue")
            if not h.preview then h.estimateHit(8,y,w-16,27) end
            y=y+29
        end
    else
        center(c,8,y,w-16,32,h.result,18,ui.result(h.result))
        y=y+34
    end
    if not idle and not h.small then
        local pitch=floor((w-10)/5)
        for i,s in ipairs(h.stats) do
            local x=5+(i-1)*pitch
            center(c,x,y,pitch,19,s.label,12,"dim")
            center(c,x,y+19,pitch,23,s.value,14,s.color)
        end
        y=y+46
    end
    y=income(c,h,y)
    if h.rep then
        local r=h.rep
        c:label(10,y,103,23,r.label,13)
        center(c,115,y,w-192,23,r.value,13,"sub")
        right(c,w-75,y,65,23,r.gain,13,"mint")
        meter(c,10,y+25,w-20,r.pct,"mint")
        if not h.preview then c:hit(8,y,w-16,31,nil,r.tip) end
        y=y+34
    end
    if live then y=h.alerts(y) end
    return y+6
end
function D.panel(c,p)
    local x,y,w=p.x,p.y,p.w
    c:rect(x,y,w,30,"nav",-6)
    dot(c,x+11,y+15,3,p.count>0 and "blue" or "dim")
    c:label(x+23,y,w-115,30,p.title,14)
    right(c,x+w-91,y,30,30,p.count,13)
    if p.toggle then
        right(c,x+w-60,y,51,30,p.muted and "Muted" or "Sound",13,p.muted and "dim" or "mint")
        c:hit(x+w-60,y,60,30,p.toggle,"Toggle ping audio")
    end
    return 30
end
function D.alert(c,a)
    local x,y,w=a.x,a.y,a.w
    c:rect(x,y,w,27,"card",-5)
    local prefix=a.name~="" and a.name.."    " or ""
    c:label(x+9,y,w-50,25,prefix..a.message,14,a.tint)
    right(c,x+w-40,y,34,25,a.seconds.."s",13)
    c:rect(x,y+25,max(1,w*a.pct),2,a.tint,-2)
    c:hit(x,y,w,27,nil,a.tip)
    return 27
end
function D.threat(c,t)
    local x,y,w=t.x,t.y,t.w
    c:rect(x,y,w,38,t.selected and "active" or "card",-6)
    dot(c,x+10,y+18,3,t.reason and "red" or t.active and "mint" or "dim")
    local split=floor(.52*w)
    local name=c:label(x+21,y,split-22,20,t.name,15,t.color)
    c:label(x+21,y+20,split-22,17,t.level.."   "..(t.class or ""),12,t.danger and "red" or "dim")
    right(c,x+split,y,w-split-9,20,t.warning or t.reason or t.ping or (t.active and "Nearby" or t.age.."s ago"),13,
        (t.warning or t.reason) and "red" or "sub")
    local note=t.targeting and "Targeting you" or t.warning and (t.reason or t.ping) or t.reason and t.ping
    right(c,x+split,y+20,w-split-9,17,note or "",12,t.targeting and "gold" or "dim")
    return 38,name
end

-- Team counts stay visible when the roster is collapsed. Selecting a class
-- expands both sides at that class and uses the core's saved filter.
D.teamWidth,D.teamHeight=986,580
D.compactWidth,D.compactHeight=384,492
function D.teams(c,v)
    local w=v.w
    c:rect(0,0,w,47,"nav",-7)
    c:label(15,1,w-166,45,v.map,17)
    btn(c,w-146,8,98,30,v.compact and "Roster" or "Summary",v.toggle)
    iconBtn(c,w-39,7,32,32,"Close",v.close,"Close")
    for s,side in ipairs(v.sides) do
        local span=floor((w-36)/2)
        local x=12+(s-1)*(span+12)
        c:rect(x,58,span,53,"card",-6)
        c:label(x+9,60,span-60,26,side.label,16,side.tint)
        right(c,x+span-49,60,39,26,side.total,17,"text")
        c:label(x+9,86,span-17,21,"Avg. rank   "..side.average,13,"sub")
        if not v.compact then
            local left=s==1 and 12 or 672
            local a,b,prev,nextPage=v.slice(s,13)
            ui.pager(c,left+125,120,side.rows,a,b,prev,nextPage)
            c:label(left+8,120,114,30,side.label,15,side.tint)
            if #side.rows==0 then ui.empty(c,left,312,300,"No players to show") end
            for i=a,b do
                local r,y=side.rows[i],158+31*(i-a)
                if r.heading then c:rect(left,y,302,30,"raised",-4)
                else line(c,left,y,302) end
                c:label(left+10,y,222,30,r.name,14,r.heading and r.color or r.own and "gold" or "text")
                local rank=r.rank and "R"..r.rank or "—"
                right(c,left+237,y,54,30,r.heading and (r.folded and "+" or "–") or rank,14)
                c:hit(left,y,302,30,r.toggle,r.tip)
            end
        end
    end
    local x=math.floor(w/2)-155
    local y0=v.compact and 130 or 165
    if not v.compact then
        btn(c,x,120,150,30,"Expand all",function() v.foldAll(false) end)
        btn(c,x+160,120,150,30,"Collapse all",function() v.foldAll(true) end)
    end
    local peak=1
    for _,r in ipairs(v.classes) do peak=max(peak,tonumber(r.left) or 0,tonumber(r.right) or 0) end
    for i,r in ipairs(v.classes) do
        local y=y0+(i-1)*(v.compact and 38 or 43)
        if r.selected then c:card(x,y,310,36,"active",-5) end
        center(c,x,y,36,36,r.left,15,"blue")
        center(c,x+106,y,98,36,r.label,15,r.color)
        center(c,x+274,y,36,36,r.right,15,"red")
        local a,b=65*(tonumber(r.left) or 0)/peak,65*(tonumber(r.right) or 0)/peak
        if a>0 then c:rect(x+103-a,y+15,a,6,"blue") end
        if b>0 then c:rect(x+207,y+15,b,6,"red") end
        c:hit(x,y,310,36,r.choose,r.selected and "Clear class filter" or "Show "..r.label)
    end
end

D.editorWidth,D.editorHeight=428,474
function D.editor(c,v)
    c:rect(0,0,v.w,45,"nav",-7)
    ui.logo(c,14,11)
    c:label(45,0,254,45,"Panel layout",18)
    iconBtn(c,387,5,34,34,"Close",v.cancel,"Cancel")
    segments(c,15,58,398,{"Battle HUD","Alerts","Threats"},v.selected,v.select)
    btn(c,15,102,192,34,v.map,v.nextMap,false,"Preview map • Right-click for previous")
    btn(c,215,102,198,34,v.state,v.nextState,false,"Preview state • Right-click for previous")
    c:label(16,144,234,30,"Drag panels to reposition",14,"dim")
    btn(c,263,145,150,29,"Snap to grid",v.toggleGrid,v.grid,nil,v.grid and "Check" or "Overview")
    for i,r in ipairs(v.fields) do
        local y=187+(i-1)*42
        line(c,14,y,399)
        c:label(18,y,154,41,r.label,15,"sub")
        c:hit(16,y,157,41,nil,r.tip)
        if r.change then
            iconBtn(c,180,y+5,32,31,r.edit and "Minus" or "Left",function() r.change("RightButton") end,r.tip,true)
            iconBtn(c,379,y+5,32,31,r.edit and "Plus" or "Right",function() r.change("LeftButton") end,r.tip,true)
        end
        center(c,217,y+5,157,31,r.value,15,r.edit and "blue" or "text")
        c:hit(217,y+5,157,31,r.edit and function() r.edit(217,y+5,157,31) end or r.change,r.tip)
    end
    line(c,0,409,v.w)
    btn(c,15,425,126,33,"Reset layout",v.reset)
    btn(c,193,425,98,33,"Cancel",v.cancel)
    btn(c,301,425,112,33,"Save",v.save,true)
end

if ForeverPvP_RegisterDesign then ForeverPvP_RegisterDesign(addon,D)
else print(addon.." requires the matching Forever PvP core.") end
