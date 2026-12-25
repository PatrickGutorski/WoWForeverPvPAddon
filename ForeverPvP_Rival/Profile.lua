local addon,D=...
D.title,D.caption,D.icon="Rival","Battle comparisons","Scoreboard"
D.width,D.height,D.font,D.plainSearch=1264,768,"Fonts\\ARIALN.TTF",true
D.palette={
    bg="0D101C",nav="141929",card="1A2033",raised="252D46",hover="2F3954",track="333D58",dark="0F1425",
    text="F6F8FF",sub="CDD3E9",dim="9AA7C9",gold="FFCA75",violet="C69AFF",mint="4AD9B1",
    accent="4264EF",active="2E429A",blue="7FB6FF",red="FF808F",win="192D4B",loss="39202E",
    victory="4E94FF",defeat="F06078",pale="E1E9FF",
}
local ui,pages={},{}
D.ui,D.pages=ui,pages
local floor,min,max=math.floor,math.min,math.max
local media="Interface\\AddOns\\"..addon.."\\"
function ui.glyph(c,name,x,y,s)
    local t=c:rect(x,y,s,s,"white",1)
    t:SetTexture(media..name..".tga")
    t:SetTexCoord(0,1,0,1)
end
function ui.mid(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 16,color,"CENTER")
end
function ui.right(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 16,color,"RIGHT")
end
local mid,right=ui.mid,ui.right
function ui.icon(c,x,y,name,fn,tip,color)
    c:icon(name,x+9,y+9,16,fn and (color or "text") or "track")
    if fn then c:hit(x,y,34,34,fn,tip) end
end
function ui.button(c,x,y,w,t,fn,active,tip,h)
    h=h or 34
    c:card(x,y,w,h,active and "accent" or "raised",-2)
    mid(c,x+3,y,w-6,h,t,16,active and "white" or "sub")
    if fn then c:hit(x,y,w,h,fn,tip) end
end
function ui.tabs(c,x,y,w,labels,active,fn)
    local step=floor(w/#labels)
    for i,t in ipairs(labels) do
        ui.button(c,x+(i-1)*step,y,step-4,t,function() fn(i) end,i==active)
    end
end
function ui.pager(c,x,y,n,a,b,prev,nextPage)
    ui.icon(c,x,y,"Left",prev,"Previous page")
    mid(c,x+34,y,96,34,n==0 and "0" or a.."–"..b.." / "..n,15,"sub")
    ui.icon(c,x+130,y,"Right",nextPage,"Next page")
end
function ui.rows(c,v,key,rows,limit,x,y)
    local a,b,prev,nextPage=v.slice(key,rows,limit)
    ui.pager(c,x or 1076,y or 80,#rows,a,b,prev,nextPage)
    return a,b
end
function ui.heading(c,title)
    c:label(26,73,194,48,title,30)
end
function ui.search(c,v,x,y,w,hint)
    c:card(x,y,w,36,"raised",-4)
    v.search(x+2,y,w-4,36,hint)
end
function ui.map(v,m)
    for _,e in ipairs(v.maps) do if m.map==e.name then return e end end
end
function ui.scene(c,e,x,y,w,h)
    local span=min(.96,.24*w/h)
    local dy=max(.02,.5-1.92*h/w)
    c:art(e and e.scene or "Dusk",x,y,w,h,"white",-4):SetTexCoord(.96-span,.96,dy,1-dy)
end
function ui.result(m)
    if m.result=="Win" then return "Victory","blue","win","victory" end
    if m.result=="Loss" then return "Defeat","red","loss","defeat" end
    return m.result or "Partial","dim","card","track"
end
function ui.ratio(k,d)
    if not k or not d then return "—" end
    if d==0 then return k>0 and "Flawless" or "—" end
    return string.format("%.2f",k/d)
end
function ui.form(c,x,y,w,won,lost)
    local n=won+lost
    if n==0 then c:rect(x,y,w,7,"track"); return end
    local left=floor(w*won/n+.5)
    if won>0 then c:rect(x,y,max(1,left),7,"victory",-2) end
    if lost>0 then c:rect(x+min(w-1,left),y,max(1,w-left),7,"defeat",-2) end
end
function ui.rank(c,v,x,y,w)
    local pct=v.rank==14 and 1 or v.threshold and v.threshold>0 and v.step and v.step/v.threshold
    c:label(x,y,90,31,"Rank "..(v.rank or "—"),22)
    right(c,x+90,y,w-90,31,v.goal.progress,16,"sub")
    c:bar(x,y+39,w,7,pct,"victory")
    c:label(x,y+51,w,27,v.goal.estimate or v.goal.reward or v.goal.title,15,"dim")
    c:hit(x,y,w,78,function() v.records() end,v.rankTip)
end
local nav={{"home","Profile"},{"history","Battles"},{"maps","Maps"},{"records","Records"},
    {"quests","Quests"},{"gear","Gear"},{"world","Enemies"}}
local function header(c,v)
    c:rect(0,0,v.w,58,"accent",-7)
    ui.glyph(c,"Rival",22,10,38)
    c:label(66,0,84,58,"RIVAL",25,"white")
    c:hit(12,0,138,58,function() v.go("home") end,"Player profile")
    if v.page~="home" then ui.icon(c,150,12,"Left",v.back,"Back") end
    for i,p in ipairs(nav) do
        local x=185+(i-1)*93
        local on=p[1]==v.page or (p[1]=="history" and v.page=="match")
        if on then
            c:rect(x,0,93,58,"active",-6,.44)
            c:rect(x,55,93,3,"white")
        end
        mid(c,x,0,93,56,p[2],18,on and "white" or "pale")
        c:hit(x,0,93,58,function()
            if p[1]=="world" then v.world(3) else v.go(p[1]) end
        end)
    end
    ui.icon(c,867,12,"Left",function() v.setPeriod(1+(v.period-2)%#v.periods) end,"Previous period","pale")
    mid(c,901,10,72,38,v.periods[v.period],16)
    ui.icon(c,973,12,"Right",function() v.setPeriod(1+v.period%#v.periods) end,"Next period","pale")
    c:rect(1020,15,1,28,"white",-3,.32)
    ui.icon(c,1038,12,"Characters",function() v.go("characters") end,v.name.." • Switch character")
    ui.icon(c,1082,12,"BattleHUD",function() v.edit(1) end,"Edit HUD")
    ui.icon(c,1126,12,"Overview",function() v.go("designs") end,"Interfaces")
    ui.icon(c,1170,12,"Settings",function() v.settings(1) end,"Settings")
    ui.icon(c,1214,12,"Close",v.close,"Close")
end
local function player(c,v)
    c:rect(0,58,v.w,120,"nav",-7)
    c:art("Dusk",734,58,530,120,"white",-6,.68)
    c:art("MapFade",734,58,280,120,"nav",-5):SetTexCoord(1,0,0,1)
    ui.glyph(c,"Crest",24,65,108)
    c:label(149,79,244,45,v.name,34)
    c:art("Disc",151,137,9,9,v.offline and "dim" or "mint")
    c:label(169,127,215,29,v.offline and "Saved profile" or "Current character",16,"sub")
    c:hit(22,65,369,106,function() v.go("characters") end,"Switch character")
    c:rect(403,82,1,72,"track")
    ui.rank(c,v,435,80,280)
    c:label(758,87,159,23,"HONOR",14,"sub")
    c:label(758,113,159,35,v.digits(v.honor),24,"gold")
    c:hit(746,76,151,87,function() v.rewards("honor") end,"Browse honor gear")
end
local function maps(c,v)
    c:card(24,196,344,392)
    c:label(42,199,238,49,"Battlegrounds",21)
    ui.icon(c,322,207,"Right",function() v.map() end,"Compare battlegrounds","dim")
    for i,e in ipairs(v.maps) do
        local y=248+(i-1)*84
        c:rect(42,y,308,1,"track",-3,.6)
        ui.scene(c,e,42,y+15,54,54)
        c:label(110,y+8,176,28,e.name,17)
        right(c,286,y+8,64,28,e.rate,18,"text")
        ui.form(c,110,y+39,240,e.wins,e.losses)
        c:label(110,y+49,166,22,e.wins.."W   "..e.losses.."L",14,"sub")
        right(c,278,y+49,72,22,e.lifetime and "Lifetime" or e.games.." played",14,"dim")
        c:hit(32,y,328,84,function(b)
            if b=="RightButton" then v.history(e) else v.map(e) end
        end,e.name.."|nRight-click for match history")
    end
    c:card(24,604,344,144)
    c:icon("Season",44,622,18,"gold")
    c:label(75,612,230,38,"Weekly quests",19)
    c:icon("Right",333,624,13,"dim")
    c:label(43,652,308,29,v.questSummary,16,"sub")
    for i,q in ipairs(v.quests) do
        local x=43+(i-1)*31
        c:rect(x,694,26,4,q.current and "blue" or q.color or "track",-1)
        mid(c,x,705,26,24,q.week,14,q.current and "blue" or "dim")
    end
    c:hit(24,604,344,144,function() v.go("quests") end,v.questSummary)
end
local function performance(c,v)
    local s=v.s
    c:card(384,196,856,149)
    local won,lost=v.wins,v.losses
    local n=won+lost
    for i=0,31 do
        local angle=math.pi*(i/16-.5)
        local tint=n==0 and "track" or (i+.5)*n<32*won and "victory" or "defeat"
        c:art("Disc",464+49*math.cos(angle)-4,270+49*math.sin(angle)-4,8,8,tint)
    end
    mid(c,421,240,86,36,v.rate,26)
    mid(c,422,276,84,22,"Win rate",14,"dim")
    c:label(536,221,115,26,v.lifetime and "Lifetime record" or v.games.." battles",17,"sub")
    c:label(536,249,115,35,won.."W",24,"blue")
    c:label(536,284,115,32,lost.."L",22,"red")
    c:rect(656,222,1,95,"track")
    mid(c,670,222,154,26,"Final blows / death",16,"sub")
    mid(c,670,248,154,42,ui.ratio(s.k,s.d),29)
    mid(c,670,293,154,23,s.played>0 and s.k.." KB    /    "..s.d.." D" or "No scores yet",15,"dim")
    c:hit(394,206,439,127,function() v.records() end,v.performanceTip)
    c:rect(836,222,1,95,"track")
    local points=v.series(s,v.queued)
    local fields={{"damageDone","Damage"},{"healingDone","Healing"},{"hour","Honor / hour"},{"killingBlows","Final blows"}}
    local mode=v.view.metric or 1
    local key,label=unpack(fields[mode])
    local function value(p) return p[key] or p.match[key] end
    c:label(862,208,177,32,label,18)
    right(c,1041,208,146,32,"Last "..#points.." battles",15,"dim")
    ui.icon(c,1190,207,"Right",function() v.view.metric=mode%#fields+1; v.refresh() end,"Change metric","dim")
    local peak=1
    for _,p in ipairs(points) do peak=max(peak,value(p) or 0) end
    for i,p in ipairs(points) do
        local x=1219-(#points-i+1)*18
        local m,num=p.match,value(p)
        local _,_,_,tint=ui.result(m)
        local height=max(2,floor(75*(num or 0)/peak))
        c:rect(x,321-height,13,height,num and tint or "track",-1)
        c:hit(x-2,244,18,81,function() v.match(m) end,m.map.." • "..v.stamp(m.ended).."|n"..label.."   "..v.digits(num))
    end
    if #points==0 then mid(c,855,252,364,63,"Your first battle will appear here",16,"dim") end
end
function pages.home(c,v)
    player(c,v)
    maps(c,v)
    performance(c,v)
    c:label(386,350,240,54,"Recent battles",22)
    right(c,1005,354,197,47,"Compare battles",17,"blue")
    c:icon("Right",1213,371,13,"blue")
    c:hit(1005,354,233,47,function() v.history() end)
    for i=1,min(#v.matches,4) do ui.battle(c,v,v.matches[i],384,406+(i-1)*87,true) end
    if not v.matches[1] then
        mid(c,385,490,854,43,"No battles in this period",22)
        mid(c,385,536,854,34,"Finish a battleground or choose another period above.",17,"dim")
    end
end
function D.draw(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    header(c,v)
    local page=pages[v.page] or pages.home
    page(c,v)
end
