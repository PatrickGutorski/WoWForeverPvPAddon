local addon,D=...
D.title,D.caption,D.icon="Epic","Discover and collect","Ledger"
D.width,D.height=1344,806
D.font,D.plainSearch="Fonts\\ARIALN.TTF",true
D.palette={
    bg="101014",nav="18181C",card="202024",raised="303034",hover="36363B",track="414146",dark="08080C",
    text="F6F6F7",sub="C7C7CA",dim="A0A0A5",accent="26B8F4",blue="62C6FF",active="143F57",
    gold="FFCD74",violet="CBA7FF",red="FF8586",mint="83DEA4",ink="151519",
}
local ui,pages={},{}
D.ui,D.pages=ui,pages
local floor,min,max=math.floor,math.min,math.max
local media="Interface\\AddOns\\"..addon.."\\"
local function mid(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 16,color,"CENTER")
end
local function right(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 16,color,"RIGHT")
end
local function asset(c,file,x,y,w,h,tint,layer)
    local t=c:rect(x,y,w,h,tint or "white",layer or 1)
    t:SetTexture(media..file..".tga")
    t:SetTexCoord(0,1,0,1)
    return t
end
local function corners(c,x,y,w,h,r,bg)
    for i=0,3 do
        local dx,dy=i%2,floor(i/2)
        asset(c,"Corner",x+dx*(w-r),y+dy*(h-r),r,r,bg or "bg",-2):SetTexCoord(dx,1-dx,dy,1-dy)
    end
end
local function glyph(c,name,x,y,size,color)
    if name=="Bookmark" or name=="Search" or name=="Mark" then
        asset(c,name,x,y,size,size,color or "sub")
    else c:icon(name,x,y,size,color or "sub") end
end
local function icon(c,x,y,name,fn,tip,color)
    glyph(c,name,x+9,y+9,16,color or (fn and "text" or "track"))
    if fn then c:hit(x,y,34,34,fn,tip) end
end
local function button(c,x,y,w,title,fn,primary,tip,h)
    h=h or 36
    c:card(x,y,w,h,primary and "white" or "raised",-1)
    mid(c,x+3,y,w-6,h,title,h>=44 and 18 or 16,primary and "ink" or "text")
    if fn then c:hit(x,y,w,h,fn,tip) end
end
local function tabs(c,x,y,w,names,current,change)
    local step=floor(w/#names)
    for i,name in ipairs(names) do
        local left=x+(i-1)*step
        if i==current then c:rect(left+8,y+36,step-16,2,"white",-1) end
        mid(c,left,y,step,36,name,17,i==current and "text" or "dim")
        c:hit(left,y,step,38,function() change(i) end)
    end
end
local function pager(c,x,y,count,a,b,prev,nextPage)
    icon(c,x,y,"Left",prev,"Previous page")
    mid(c,x+34,y,98,34,count>0 and a.." - "..b.." of "..count or "0",15,"sub")
    icon(c,x+132,y,"Right",nextPage,"Next page")
end
local function search(c,v,x,y,w,hint)
    c:card(x,y,w,40,"card",-4)
    glyph(c,"Search",x+14,y+13,15,"dim")
    if hint then v.search(x+32,y,w-40,40,hint)
    else
        c:label(x+41,y,w-51,40,"Search library",16,"dim")
        c:hit(x,y,w,40,function() v.go("history",true) end)
    end
end
local function findMap(v,m)
    if m then
        for _,e in ipairs(v.maps) do if e.name==m.map then return e end end
    end
end
local function result(m)
    if m.result=="Win" then return "Victory","mint" end
    if m.result=="Loss" then return "Defeat","red" end
    return m.result or "Partial","sub"
end
local function bookmark(c,v,m,x,y)
    local saved=m.bookmarked
    c:art("Disc",x+1,y+1,32,32,"dark",1,.94)
    if saved then c:icon("Check",x+10,y+10,14,"accent"):SetDrawLayer("ARTWORK",2)
    else asset(c,"Bookmark",x+10,y+10,14,14,"white",2) end
    c:hit(x,y,34,34,function() v.toggleBookmark(m) end,saved and "Remove from collection" or "Save to collection")
end

-- One 2x2 poster texture. Square avatars use the illustrated area below each wordmark.
local uv={Frost={0,0,.39},Basin={1,0,.47},Pines={0,1,.54},Isles={1,1,.46}}
local function cover(c,e,x,y,w,h,bg,portrait)
    local part=e and uv[e.scene]
    if part then
        local left,top=part[1]*.5,part[2]*.5
        local span=portrait and .262 or min(.494,h/w*.33)
        local dy=portrait and max(.134,.5*part[3]-span*.5) or .003
        local dx=portrait and max(.003,.25-span*.75*w/h) or .003
        asset(c,"Covers",x,y,w,h,nil,-5):SetTexCoord(left+dx,left+.5-dx,top+dy,top+dy+span)
    else
        asset(c,"Feature",x,y,w,h,nil,-5):SetTexCoord(.57,.936,0,.995)
    end
    if bg then corners(c,x,y,w,h,w>=100 and 8 or 4,bg) end
end
local function scene(c,e,x,y,w,h,bg)
    if e and uv[e.scene] then
        local span=w/(h*4)
        local top,bottom=.02,.98
        local left=max(.02,.985-span)
        if span>1 then top,bottom=.5-.48/span,.5+.48/span end
        c:art(e.scene,x,y,w,h,"white",-6):SetTexCoord(left,.985,top,bottom)
        c:art("MapFade",x,y,w*.76,h,"0B0B12",-4,.96):SetTexCoord(1,0,0,1)
    else asset(c,"Feature",x,y,w,h,nil,-6) end
    if bg then corners(c,x,y,w,h,12,bg) end
end
ui.mid,ui.right,ui.asset,ui.glyph,ui.icon=mid,right,asset,glyph,icon
ui.button,ui.tabs,ui.pager,ui.search=button,tabs,pager,search
ui.findMap,ui.result,ui.bookmark,ui.cover,ui.scene=findMap,result,bookmark,cover,scene

local questMaps={[2]=3,[3]=3,[4]=2,[5]=2,[6]=4,[7]=4,[9]=1}
local function sidebar(c,v)
    c:rect(0,0,202,v.h,"nav",-7)
    glyph(c,"Mark",23,20,37,"white")
    c:label(70,17,125,44,"Forever PvP",21)
    c:hit(14,11,175,55,function() v.go("home") end)
    local section=({maps="home",quests="home",records="home",match="history"})[v.page] or v.page
    local function link(y,key,name,symbol)
        local active=section==key
        if active then c:card(12,y,178,47,"raised",-6) end
        glyph(c,symbol,28,y+15,17,active and "white" or "sub")
        c:label(63,y,123,47,name,18,active and "white" or "sub")
        c:hit(12,y,178,47,function() v.go(key) end)
    end
    link(85,"home","Store","Overview")
    link(137,"history","Library","Ledger")
    link(189,"gear","Armory","Gear")
    c:label(27,259,155,28,"QUICK LAUNCH",13,"dim")
    for i,e in ipairs(v.maps) do
        local y=295+(i-1)*66
        local last=e.summary.matches[1]
        local on=v.focus==e
        if on then c:card(12,y,178,60,"raised",-6) end
        cover(c,e,25,y+8,31,44,on and "raised" or "nav",true)
        c:label(68,y+6,127,26,e.name,16)
        c:label(68,y+32,124,19,last and "Latest report" or "View details",14,"dim")
        c:hit(12,y,178,60,function(b)
            if last and b~="RightButton" then v.match(last,e) else v.map(e) end
        end,last and "Open latest report|nRight-click for battleground" or e.name)
    end
    link(615,"world","World PvP","Players")
    link(664,"designs","Interfaces","BattleHUD")
    link(713,"settings","Settings","Settings")
    c:label(28,765,153,24,"Edit HUD",15,"dim")
    c:hit(12,763,178,29,function() v.edit(1) end,"Edit HUD layout")
end
local function header(c,v)
    icon(c,222,24,"Left",v.page~="home" and v.back,"Back")
    local hint=({history="Search map, result or date",gear="Search items or ID",world="Search players"})[v.page]
    search(c,v,265,21,254,hint)
    for i,link in ipairs({{"home","Discover"},{"maps","Browse"},{"quests","Quests"}}) do
        local x=532+(i-1)*95
        mid(c,x,20,95,42,link[2],17,v.page==link[1] and "white" or "dim")
        c:hit(x,20,95,42,function() v.go(link[1]) end)
    end
    right(c,838,21,105,40,"Wishlist",16,v.scope=="favorites" and "white" or "sub")
    c:hit(853,21,102,40,function() v.rewards("favorites") end,"Saved gear")
    c:rect(966,31,1,20,"track")
    icon(c,975,24,"Left",function() v.setPeriod(1+(v.period-2)%#v.periods) end,"Previous period","dim")
    mid(c,1009,23,71,36,v.periods[v.period],16)
    icon(c,1081,24,"Right",function() v.setPeriod(1+v.period%#v.periods) end,"Next period","dim")
    c:art("Disc",1134,21,40,40,"raised")
    glyph(c,"Characters",1145,32,18,"text")
    c:art("Disc",1164,50,10,10,v.offline and "dim" or "mint",2)
    c:label(1184,21,103,40,v.name,16)
    c:hit(1127,14,161,53,function() v.go("characters") end,v.offline and "Saved profile" or "Switch character")
    icon(c,1295,24,"Close",v.close,"Close")
end

local function feature(c,v)
    local pick=v.view.pick or 0
    local e=v.maps[pick]
    scene(c,e,234,84,776,387,"bg")
    if e then
        c:label(282,148,460,32,"BATTLEGROUND",15,"sub")
        c:label(280,186,602,61,e.name,46,"white","LEFT",true)
        c:label(282,255,425,29,e.games.." played    •    "..e.rate.." win rate",19)
        c:label(282,286,430,27,v.digits(e.marks).." marks    •    "..(e.tier or "Standing unavailable"),18,"sub")
        button(c,282,374,176,"View details",function() v.map(e) end,true,nil,48)
        glyph(c,"History",482,390,16,"text")
        c:label(510,374,118,48,"History",17)
        c:hit(471,374,156,48,function() v.history(e) end)
        c:hit(234,84,776,274,function() v.map(e) end,e.detail)
    else
        mid(c,269,290,319,30,v.goal.progress,21,"white")
        mid(c,269,320,319,25,v.goal.estimate or v.goal.reward or "",17,"sub")
        c:hit(234,84,776,279,function() v.records() end,v.rankTip)
        button(c,297,376,160,"View progress",function() v.records() end,true,nil,47)
        c:art("Strip",467,376,138,47,"dark",-1,.65)
        glyph(c,"Ranks",480,391,16,"white")
        c:label(506,376,102,47,"Rank gear",17)
        c:hit(467,376,138,47,function() v.rewards("ranks") end)
    end
    for i=0,4 do
        local m,y=v.maps[i],84+i*78
        if pick==i then c:card(1026,y,286,75,"raised",-7) end
        cover(c,m,1039,y+10,41,55,pick==i and "raised" or "bg",not m)
        c:label(1098,y,201,75,m and m.name or "Forever PvP",18)
        c:hit(1026,y,286,75,function()
            if pick~=i then v.view.pick=i; v.refresh()
            elseif m then v.map(m) else v.records() end
        end)
    end
end

function pages.home(c,v)
    feature(c,v)
    c:label(234,487,144,44,"Battlegrounds",23)
    glyph(c,"Right",375,503,12,"text")
    c:hit(229,487,181,44,function() v.map() end,"Browse maps")
    for i,e in ipairs(v.maps) do
        local x=234+(i-1)*177
        cover(c,e,x,542,160,197,"bg")
        c:label(x,746,163,24,e.name,17)
        c:label(x,770,163,21,e.summary.n>0 and e.summary.n.." played   •   "..e.summary.rate or "View details",15,"dim")
        c:hit(x,542,160,250,function(b)
            if b=="RightButton" then v.history(e) else v.map(e) end
        end,e.name.."|nRight-click for match history")
    end
    c:label(965,487,151,44,"Weekly quests",23)
    glyph(c,"Right",1109,503,12,"text")
    c:hit(959,487,330,44,function() v.go("quests") end,v.questSummary)
    local current=1
    for i,q in ipairs(v.quests) do if q.current then current=i end end
    local first=max(1,min(current,#v.quests-2))
    for j=0,2 do
        local q,y=v.quests[first+j],540+j*82
        if q then
            local e=v.maps[questMaps[q.week]]
            cover(c,e,965,y+7,53,60,"bg",true)
            c:label(1032,y+4,153,21,"Week "..q.week,14,"dim")
            right(c,1185,y+4,124,21,q.reward,14,"sub")
            c:label(1032,y+25,280,25,q.title,16)
            c:label(1032,y+50,279,20,q.status,14,q.current and "blue" or q.color)
            c:hit(959,y,353,74,function() v.go("quests") end,q.title.."|n"..q.status)
        end
    end
end
function D.draw(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    sidebar(c,v)
    header(c,v)
    local page=pages[v.page] or pages.home
    page(c,v)
end
