local addon,D=...
D.title,D.caption,D.icon="Studio","Adaptive battle library","Play"
D.width,D.height,D.font=1328,778,"Fonts\\ARIALN.TTF"
D.light,D.contextual,D.cityShopping,D.sessionRecap=true,true,true,true
D.palette={
    bg="FFFFFF",card="FFFFFF",nav="F5F6FA",raised="EFF1F6",track="E0E3EF",hover="EEF0FB",
    text="191D35",sub="424962",dim="626B81",accent="5452DB",active="E6E7FF",dark="131832",
    violet="4540AB",blue="235BAF",red="B73050",mint="077355",gold="915813",timerGold="925401",
    line="E7E9F0",faint="F8F9FC",paper="F1F1FF",soft="CDCFFA",sky="DCE5FB",
    primary="5452DB",tab="FFFFFF",inactive="BCC1D1",winFill="DFF5ED",lossFill="FCE6EA",
}
local U,pages={},{}
D.ui,D.pages=U,pages
local floor,min,max=math.floor,math.min,math.max
local media="Interface\\AddOns\\"..addon.."\\"
local function mid(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 15,color,"CENTER")
end
local function right(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 15,color,"RIGHT")
end
local function rule(c,x,y,w)
    c:rect(x,y,w,1,"line",-2)
end
local function frame(c,x,y,w,h,fill,border)
    c:card(x,y,w,h,border or "track",-7)
    c:card(x+1,y+1,w-2,h-2,fill or "card",-6)
end
local function art(c,file,x,y,w,h,tint,z)
    local t=c:rect(x,y,w,h,tint or "white",z or -5)
    t:SetTexture(media..file..".tga")
    t:SetTexCoord(0,1,0,1)
    return t
end
local function corners(c,x,y,w,h,r,bg)
    for i=0,3 do
        local a,b=i%2,floor(i/2)
        art(c,"Corner",x+(w-r)*a,y+(h-r)*b,r,r,bg or "bg",-1):SetTexCoord(a,1-a,b,1-b)
    end
end
local crops={Frost={0,0,.194,"AV"},Basin={.5,0,.221,"AB"},Pines={0,.5,.255,"WG"},Isles={.5,.5,.198,"DI"}}
-- The portraits have a 2:3 aspect ratio in the source atlas. Keep the
-- lettering for full-height covers and frame the subject for landscape art.
local function cover(c,e,x,y,w,h,r,bg,full)
    local uv=e and crops[e.scene]
    if uv then
        local dx=full and .494 or min(.494,.252*1.5*w/h)
        local dy=full and min(.494,.33*h/w) or dx*h/(1.5*w)
        local l,t=uv[1]+.25-dx/2,uv[2]+(full and .002 or max(.126,min(.496-dy,uv[3]-dy/2)))
        art(c,"Covers",x,y,w,h):SetTexCoord(l,l+dx,t,t+dy)
    else art(c,"Dawn",x,y,w,h):SetTexCoord(.59,.99,.1,.9) end
    if r then corners(c,x,y,w,h,r,bg) end
end
local function landscape(c,e,x,y,w,h,r,bg)
    if e then
        local span=min(.95,w/(4*h))
        local dy=min(.97,4*span*h/w)
        c:art(e.scene,x,y,w,h,"white",-6):SetTexCoord(.98-span,.98,.5-dy/2,.5+dy/2)
        c:art("MapFade",x,y,w*.84,h,"0B1230",-5,.98):SetTexCoord(1,0,0,1)
    else
        art(c,"Dawn",x,y,w,h,nil,-6)
        if c.palette.shade then
            c:rect(x,y,w,h,"shade",-5,.26)
            c:art("MapFade",x,y,w*.88,h,"shade",-4):SetTexCoord(1,0,0,1)
            c:art("MapFade",x,y,w*.7,h,"shade",-3,.85):SetTexCoord(1,0,0,1)
        else
            c:art("MapFade",x,y,w*.57,h,"ECECFF",-5,.88):SetTexCoord(1,0,0,1)
        end
    end
    if r then corners(c,x,y,w,h,r,bg) end
end
local function icon(c,x,y,file,fn,tip,color)
    c:icon(file,x+8,y+8,15,color or (fn and "sub" or "inactive"))
    if fn then c:hit(x,y,31,31,fn,tip) end
end
local function button(c,x,y,w,t,fn,primary,tip,h)
    h=h or 33
    if primary then c:card(x,y,w,h,"primary",-2)
    else
        c:card(x,y,w,h,"track",-3)
        c:card(x+1,y+1,w-2,h-2,"card",-2)
    end
    mid(c,x+3,y,w-6,h,t,h>36 and 17 or 15,primary and "white" or "text")
    c:hit(x,y,w,h,fn,tip)
end
local function tabs(c,x,y,w,values,sel,onSelect)
    c:card(x,y,w,34,"raised",-5)
    for i,t in ipairs(values) do
        local l=x+floor((i-1)*w/#values)
        local width=x+floor(i*w/#values)-l
        if sel==i then c:card(l+3,y+3,width-6,28,"tab",-3) end
        mid(c,l+2,y,width-4,34,t,15,i==sel and "accent" or "sub")
        c:hit(l,y,width,34,function() onSelect(i) end)
    end
end
local function pager(c,x,y,n,a,b,back,more)
    right(c,x,y,116,31,n>0 and a.." – "..b.."  of  "..n or "0 results",14,"dim")
    icon(c,x+121,y,"Left",back,"Previous page")
    icon(c,x+152,y,"Right",more,"Next page")
end
function U.slice(c,v,key,rows,capacity,y)
    local a,b,prev,more=v.slice(key,rows,capacity)
    pager(c,1117,y or 720,#rows,a,b,prev,more)
    return a,b
end
function U.outcome(c,x,y,m)
    local won,lost=m.result=="Win",m.result=="Loss"
    c:card(x,y,73,25,won and "winFill" or lost and "lossFill" or "raised",-2)
    mid(c,x,y,73,25,won and "Victory" or lost and "Defeat" or m.result or "Partial",14,won and "mint" or lost and "red" or "sub")
end
function U.save(c,v,x,y,m)
    if m.bookmarked then c:art("Tile",x,y,30,30,"active",-2); c:icon("Check",x+8,y+8,14,"accent")
    else art(c,"Bookmark",x+8,y+7,15,16,"dim",1) end
    c:hit(x,y,30,30,function() v.toggleBookmark(m) end,m.bookmarked and "Remove bookmark" or "Bookmark match")
end
function U.map(v,m)
    for _,e in ipairs(v.maps) do if m and m.map==e.name then return e end end
end
function U.prefix(e) return e and crops[e.scene][4] or "BG" end
function U.metric(c,x,y,w,k,val,tint)
    c:label(x,y,w,24,k,15,"dim")
    c:label(x,y+24,w,36,val,23,tint)
end
function U.pct(v) return v.rank==14 and 1 or v.threshold and v.threshold>0 and v.step and v.step/v.threshold end
function U.empty(c,x,y,w,label,hint)
    mid(c,x,y,w,33,label,20)
    mid(c,x,y+34,w,26,hint,15,"dim")
end
U.mid,U.right,U.rule,U.frame=mid,right,rule,frame
U.art,U.corners,U.cover,U.landscape=art,corners,cover,landscape
U.icon,U.button,U.tabs,U.pager=icon,button,tabs,pager

local function sidebar(c,v)
    local p=v.page
    c:rect(0,0,208,v.h,"nav",-8)
    c:rect(207,0,1,v.h,"line",-7)
    c:art("Tile",19,17,30,30,"primary",-3)
    c:icon("Play",27,24,16,"white")
    c:label(61,11,138,41,"PvP Studio",22)
    c:hit(12,6,181,50,function() v.go("home") end,"Open Now")
    local function nav(y,t,file,fn,on,count)
        local color=on and "accent" or "sub"
        if on then c:card(11,y,185,35,"active",-5) end
        if file=="Bookmark" then art(c,file,24,y+10,14,15,color,1)
        else c:icon(file,24,y+10,15,color) end
        c:label(51,y,109,35,t,16,color)
        if count then right(c,162,y,24,35,count,14,on and "accent" or "dim") end
        c:hit(11,y,185,35,fn)
    end
    local library=p=="history" or p=="match"
    nav(73,"Now","Overview",function() v.go("home") end,p=="home")
    nav(111,"Library","Ledger",function() v.history(nil,{}) end,library and not v.view.saved,v.s.n)
    nav(149,"Bookmarks","Bookmark",function() v.history(nil,{saved=true}) end,library and v.view.saved)
    nav(187,"Progress","Ranks",function() v.records() end,p=="records")
    nav(225,"Weekly quests","Field",function() v.go("quests") end,p=="quests")
    nav(263,"World PvP","Players",function() v.world(1) end,p=="world")
    rule(c,19,315,168)
    c:label(23,328,128,28,"QUICK LAUNCH",13,"dim")
    icon(c,159,326,"Maps",function() v.map() end,"Compare battlegrounds")
    for i,e in ipairs(v.maps) do
        local y=365+(i-1)*42
        local recent=e.summary.matches[1]
        local on=v.focus==e
        if on then c:card(11,y,185,38,"active",-6) end
        cover(c,e,22,y+6,26,26,5,on and "active" or "nav")
        c:label(58,y,134,38,e.name,15,on and "accent" or "sub")
        c:hit(11,y,185,38,function(b)
            if recent and b~="RightButton" then v.match(recent,e) else v.map(e) end
        end,recent and "Latest match • "..v.stamp(recent.ended).."|nRight-click for map details" or "Map details")
    end
    rule(c,19,543,168)
    nav(560,"Rewards","Gear",function() v.rewards("ranks") end,p=="gear" and v.scope~="favorites")
    nav(598,"Wishlist","Check",function() v.rewards("favorites") end,v.scope=="favorites")
    nav(662,"Settings","Settings",function() v.settings(1) end,p=="settings")
    rule(c,19,706,168)
    c:art("Disc",20,724,35,35,"active")
    c:icon("Characters",29,733,17,"accent"):SetDrawLayer("ARTWORK",2)
    c:label(66,716,106,26,v.name,16)
    c:label(66,742,124,21,(v.offline and "Saved  •  " or "").."Rank "..(v.rank or "—"),14,"dim")
    c:icon("Right",176,734,13,"dim")
    c:hit(11,707,186,66,function() v.go("characters") end,v.rankTip.."|nSwitch character")
end
local titles={home="Now",maps="Battlegrounds",history="Match library",match="Battle report",records="Progress",
    gear="Rewards",quests="Weekly quests",world="World PvP",settings="Settings",designs="Interfaces",characters="Characters"}
local areas={city="In the capital",field="In the field",queue="In queue",live="Live battle",result="Battle complete"}
local function header(c,v)
    local p=v.page
    local title=p=="history" and v.view.saved and "Bookmarks" or v.scope=="favorites" and "Wishlist" or titles[p]
    if p~="home" then icon(c,226,16,"Left",v.back,"Back") end
    c:label(p=="home" and 236 or 270,8,p=="home" and 70 or 207,47,title,23)
    local x=p=="home" and 310 or 492
    c:art("Disc",x,28,8,8,v.offline and "dim" or v.context.kind=="live" and "red" or "mint")
    c:label(x+16,12,164,39,v.offline and "Saved profile" or areas[v.context.kind],15,"dim")
    local hint=({history="Find map, date, result or ID",gear="Search items or ID",world="Search players"})[p]
    frame(c,720,15,257,34,"faint")
    art(c,"Search",733,24,15,15,"dim",1)
    if hint then v.search(749,15,225,34,hint)
    else
        c:label(759,15,200,34,"Search matches",15,"dim")
        c:hit(720,15,257,34,function() v.go("history",true) end)
    end
    icon(c,996,16,"Left",function() v.setPeriod(1+(v.period-2)%#v.periods) end,"Previous period")
    mid(c,1027,15,79,34,v.periods[v.period],16)
    icon(c,1106,16,"Right",function() v.setPeriod(1+v.period%#v.periods) end,"Next period")
    c:rect(1155,20,1,24,"track")
    icon(c,1174,16,"MoveCursor",function() v.edit(1) end,"Edit HUD")
    icon(c,1221,16,"BattleHUD",function() v.go("designs") end,"Change interface")
    icon(c,1275,16,"Close",v.close,"Close")
    rule(c,208,63,1120)
end
function D.draw(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    sidebar(c,v)
    header(c,v)
    pages[v.page](c,v)
end
