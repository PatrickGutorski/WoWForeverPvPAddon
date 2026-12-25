local addon,D=...
D.title,D.displayTitle,D.icon,D.caption="WarRoom","War Room","Battle","Tactical maps and field reports"
D.width,D.height=1320,784
D.font,D.contextual,D.plainSearch="Fonts\\ARIALN.TTF",true,true
D.palette={
    bg="0D1517",nav="121F21",card="18282A",raised="243739",hover="335048",track="324A49",dark="081011",
    text="F2F7F1",sub="BED1C9",dim="93AEA5",mint="AEF981",accent="AEF981",active="2D432E",blue="71C9FF",
    red="FF8777",gold="FFCA67",violet="CBAFFF",
}
local U,pages={},{}
D.ui,D.pages=U,pages
local media="Interface\\AddOns\\"..addon.."\\"
local floor=math.floor

function U.asset(c,file,x,y,w,h,layer,tint,alpha)
    local t=c:rect(x,y,w,h,tint or "white",layer,alpha)
    t:SetTexture(media..file..".tga")
    t:SetTexCoord(0,1,0,1)
    return t
end
function U.mid(c,x,y,w,h,s,size,color)
    return c:label(x,y,w,h,s,size or 16,color,"CENTER")
end
function U.endText(c,x,y,w,h,s,size,color)
    return c:label(x,y,w,h,s,size or 16,color,"RIGHT")
end
function U.icon(c,x,y,name,action,tip,color)
    c:icon(name,x+10,y+10,16,color or (action and "text" or "track"))
    if action then c:hit(x,y,36,36,action,tip) end
end
function U.key(c,x,y,w,title,action,on,tip,h)
    h=h or 36
    c:rect(x,y,w,h,on and "mint" or "raised",-3)
    U.mid(c,x+3,y,w-6,h,title,16,on and "dark" or "text")
    if action then c:hit(x,y,w,h,action,tip) end
end
function U.tabs(c,x,y,w,list,active,select)
    local dx=floor(w/#list)
    for i,title in ipairs(list) do
        local left,on=x+(i-1)*dx,active==i
        c:rect(left,y,dx-2,36,on and "active" or "card",-4)
        if on then c:rect(left,y+34,dx-2,2,"mint",-3) end
        U.mid(c,left+4,y,dx-10,36,title,16,on and "mint" or "sub")
        c:hit(left,y,dx-2,36,function() select(i) end)
    end
end
function U.section(c,x,y,w,name,detail)
    c:rect(x,y,w,34,"card",-5)
    c:rect(x,y,3,34,"mint",-4)
    c:label(x+14,y,detail and w*.54-14 or w-21,34,name,15,"mint")
    if detail then U.endText(c,x+w*.54,y,w*.46-12,34,detail,14,"dim") end
end
function U.pager(c,x,y,n,a,b,prev,nextPage)
    U.icon(c,x,y,"Left",prev,"Previous page")
    U.mid(c,x+36,y,100,36,n>0 and a.." - "..b.." / "..n or "0",15,"sub")
    U.icon(c,x+136,y,"Right",nextPage,"Next page")
end
function U.slice(c,v,list,cap,x,y,id)
    local a,b,prev,nextPage=v.slice(id or v.page,list,cap)
    U.pager(c,x or 1128,y or 81,#list,a,b,prev,nextPage)
    if a>b then U.mid(c,23,357,910,60,"No entries in this selection",20,"dim") end
    return a,b
end
function U.search(c,v,x,y,w,prompt)
    c:rect(x,y,w,36,"card")
    c:rect(x,y+35,w,1,"dim",-3)
    v.search(x+6,y,w-12,36,prompt)
end
function U.map(v,m)
    if m then
        for _,e in ipairs(v.maps) do if e.name==m.map then return e end end
    end
end
function U.result(m)
    return m.result=="Win" and "mint" or m.result=="Loss" and "red" or "sub"
end
function U.title(c,t)
    c:label(23,73,420,52,t,30)
end
function U.metric(c,x,y,w,label,value,tint)
    c:label(x,y,w,22,label,14,"dim")
    c:label(x,y+22,w,32,value,22,tint)
end
local nav={{"home","TACTICAL MAP"},{"history","AFTER ACTION"},{"records","RECORDS"},{"quests","QUESTS"},{"gear","ARMORY"},{"world","WORLD PVP"}}
local function header(c,v)
    c:rect(0,0,v.w,62,"nav",-7)
    c:rect(0,61,v.w,1,"track",-6)
    U.asset(c,"Target",13,9,44,44,0,"mint")
    c:icon("Battle",27,23,16,"mint")
    c:label(65,0,109,62,"WAR ROOM",21,"text")
    c:hit(12,4,155,55,function() v.go("home") end)
    local current=({maps="home",match="history"})[v.page] or v.page
    for i,r in ipairs(nav) do
        local x,on=174+(i-1)*117,current==r[1]
        if on then
            c:rect(x,0,117,60,"active",-6)
            c:rect(x,59,117,3,"mint",-4)
        end
        U.mid(c,x,0,117,60,r[2],16,on and "mint" or "sub")
        c:hit(x,0,117,62,function() v.go(r[1]) end)
    end
    U.icon(c,891,13,"Left",function() v.setPeriod(1+(v.period-2)%#v.periods) end,"Previous period","dim")
    U.mid(c,927,0,70,62,v.periods[v.period],17)
    U.icon(c,997,13,"Right",function() v.setPeriod(1+v.period%#v.periods) end,"Next period","dim")
    c:rect(1041,16,1,30,"track")
    c:icon("Characters",1062,23,16,v.offline and "gold" or "mint")
    c:label(1090,0,123,62,v.name,17)
    c:hit(1049,9,170,44,function() v.go("characters") end,v.offline and "Saved profile" or "Switch character")
    U.icon(c,1222,13,"Settings",function() v.settings(1) end,"Settings")
    U.icon(c,1271,13,"Close",v.close,"Close")
end
local function footer(c,v)
    c:rect(0,733,v.w,51,"nav",-7)
    c:rect(0,733,v.w,1,"track",-6)
    local back=v.page~="home"
    c:icon(back and "Left" or "Clock",22,751,15,"mint")
    c:label(47,734,115,49,back and "BACK" or "SESSION",15,"mint")
    c:hit(14,737,146,42,back and v.back or function() v.setPeriod(1) end,back and "Back" or "Show current session")
    c:icon("Ranks",185,750,17,"dim")
    c:label(212,734,80,49,"Rank "..(v.rank or "—"),17)
    local pct=v.rank==14 and 1 or v.threshold and v.threshold>0 and v.step and v.step/v.threshold
    c:bar(292,756,142,5,pct,"mint")
    c:label(447,734,214,49,v.goal.progress,15,"sub")
    c:hit(178,737,490,42,function() v.records() end,v.rankTip)
    c:icon("Honor",686,750,17,"gold")
    c:label(715,734,156,49,v.digits(v.honor).." honor",17,"gold")
    c:hit(685,737,187,42,function() v.rewards("honor") end)
    U.endText(c,872,734,151,49,v.games.." battles  /  "..v.rate,15,"sub")
    c:hit(875,737,151,42,function() v.history() end,v.performanceTip)
    U.key(c,1051,741,120,"Interfaces",function() v.go("designs") end)
    U.key(c,1181,741,119,"Edit HUD",function() v.edit() end)
end
function D.draw(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    header(c,v)
    footer(c,v)
    local page=pages[v.page] or pages.home
    page(c,v)
end
