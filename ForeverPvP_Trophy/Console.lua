local addon,D=...
D.title,D.caption,D.icon="Trophy","Personal trophy collection","Ranks"
D.width,D.height=1360,768
D.font,D.plainSearch="Fonts\\ARIALN.TTF",true
D.palette={
    bg="060D21",dark="03091A",nav="0F1E3D",card="152848",raised="263F68",hover="385583",track="425B80",
    text="F7FAFF",sub="CFDCF0",dim="A7BDD9",mint="76EFD6",gold="FFDA83",blue="8ADBFF",violet="CBAFFF",
    red="FF9AAB",active="225AB0",bronze="FFAE7F",silver="D3DFF7",platinum="83E5FF",
}
local U,pages={},{}
D.ui,D.pages=U,pages
local media="Interface\\AddOns\\"..addon.."\\"
local floor=math.floor

function U.center(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 17,color,"CENTER")
end
function U.right(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 17,color,"RIGHT")
end
function U.trophy(c,x,y,size,tier,alpha)
    local tx,ty=((tier-1)%2)/2,floor((tier-1)/2)/2
    local t=c:rect(x,y,size,size,"white",1,alpha)
    t:SetTexture(media.."Medals.tga")
    t:SetTexCoord(tx+.002,tx+.498,ty+.002,ty+.498)
end
function U.sky(c,w,h,alpha)
    local t=c:rect(0,0,w,h,"white",-7,alpha)
    t:SetTexture(media.."Backdrop.tga")
    t:SetTexCoord(0,1,0,1)
end
function U.scene(c,scene,x,y,w,h,alpha)
    local half=math.min(.48,w/(h*8))
    local cx=math.min(1-half,.67)
    c:art(scene,x,y,w,h,"white",-6,alpha):SetTexCoord(cx-half,cx+half,.02,.98)
end
-- Assemble a capsule from two half-discs. Everything stays on the core's
-- pooled canvas, including buttons in the narrow combat display.
function U.pill(c,x,y,w,h,tint,layer,alpha)
    local r=h/2
    c:art("Disc",x,y,r,h,tint,layer,alpha):SetTexCoord(0,.5,0,1)
    if w>h then c:rect(x+r,y,w-h,h,tint,layer,alpha) end
    c:art("Disc",x+w-r,y,r,h,tint,layer,alpha):SetTexCoord(.5,1,0,1)
end
function U.button(c,x,y,w,text,fn,primary,tip,h)
    h=h or 40
    U.pill(c,x,y,w,h,primary and "white" or "raised",-2,primary and 1 or .84)
    U.center(c,x+6,y,w-12,h,text,h>45 and 20 or 17,primary and "bg" or "text")
    if fn then c:hit(x,y,w,h,fn,tip) end
end
function U.icon(c,x,y,name,fn,tip,color)
    c:icon(name,x+10,y+10,18,color or (fn and "white" or "track"))
    if fn then c:hit(x,y,38,38,fn,tip) end
end
function U.tabs(c,x,y,w,labels,index,choose)
    local step=floor(w/#labels)
    for i,label in ipairs(labels) do
        local left=x+(i-1)*step
        if i==index then U.pill(c,left,y,step-4,38,"white",-1) end
        U.center(c,left,y,step-4,38,label,17,i==index and "bg" or "sub")
        c:hit(left,y,step-4,38,function() choose(i) end)
    end
end
function U.pager(c,x,y,n,a,b,prev,more)
    U.icon(c,x,y,"Left",prev,"Previous page")
    U.center(c,x+38,y,116,38,n==0 and "0" or a.." – "..b.."  /  "..n,16,"sub")
    U.icon(c,x+154,y,"Right",more,"Next page")
end
function U.slice(c,v,list,cap,x,y)
    local a,b,prev,more=v.slice(v.page,list,cap)
    U.pager(c,x or 1104,y or 105,#list,a,b,prev,more)
    return a,b
end
function U.search(c,v,x,y,w,hint)
    U.pill(c,x,y,w,40,"raised",-2,.8)
    c:label(x+19,y,37,40,"Find",16,"blue")
    c:rect(x+58,y+10,1,20,"dim",-1,.6)
    v.search(x+63,y,w-76,40,hint)
end
function U.title(c,title)
    c:label(64,90,680,61,title,38)
end
function U.result(m)
    if m.result=="Win" then return "Victory","mint" end
    if m.result=="Loss" then return "Defeat","red" end
    return m.result or "Partial","sub"
end
function U.map(v,m)
    for _,e in ipairs(v.maps) do if e.name==m.map then return e end end
end
function U.cycle(i,n,b) return 1+(i-1+(b=="RightButton" and -1 or 1))%n end
function U.mapFilter(c,v,x,y,w)
    local at=1
    for i,e in ipairs(v.maps) do if v.focus==e then at=i+1 end end
    U.button(c,x,y,w,v.focus and v.focus.name or "All battlegrounds",function(b)
        v.filterMap(v.maps[U.cycle(at,#v.maps+1,b)-1])
    end,false,"Next battleground • Right-click for previous")
end
local nav={{"home","Play",88},{"records","Trophies",130},{"history","Matches",121},{"maps","Battlegrounds",175},
    {"gear","Armory",108},{"world","World PvP",130}}
local function header(c,v)
    c:rect(0,0,v.w,77,"dark",-5,v.page=="home" and .36 or .5)
    if v.page=="home" then c:icon("Battle",33,28,21,"blue")
    else U.icon(c,24,20,"Left",v.back,"Back") end
    local active=({match="history",quests="home"})[v.page] or v.page
    local x=69
    for _,pair in ipairs(nav) do
        local page,label,w=unpack(pair)
        local on=active==page
        U.center(c,x,11,w,54,label,23,on and "white" or "sub")
        if on then U.pill(c,x+w/2-14,64,28,3,"white",1) end
        c:hit(x,10,w,59,function() v.go(page) end)
        x=x+w
    end
    U.icon(c,855,20,"Left",function() v.setPeriod(U.cycle(v.period,#v.periods,"RightButton")) end,"Earlier period","dim")
    U.center(c,893,18,79,42,v.periods[v.period],17)
    U.icon(c,972,20,"Right",function() v.setPeriod(U.cycle(v.period,#v.periods)) end,"Next period","dim")
    c:art("Disc",1036,20,38,38,"raised",-1)
    c:icon("Characters",1046,30,18,"text")
    c:art("Disc",1064,48,10,10,v.offline and "dim" or "mint",2)
    c:label(1086,18,111,42,v.name,18)
    c:hit(1028,14,169,50,function() v.go("characters") end,v.offline and "Saved profile" or "Switch character")
    U.icon(c,1204,20,"BattleHUD",function() v.go("designs") end,"Interfaces")
    U.icon(c,1252,20,"Settings",function() v.settings(1) end,"Settings")
    U.icon(c,1300,20,"Close",v.close,"Close")
end
function D.draw(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    U.sky(c,v.w,v.h,v.page=="home" and 1 or .23)
    header(c,v)
    local page=pages[v.page] or pages.home
    page(c,v)
end
