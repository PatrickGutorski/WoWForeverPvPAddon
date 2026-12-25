local addon,D=...
D.title,D.caption,D.icon="Launcher","Battleground library","Play"
D.width,D.height,D.mapFavorites=1280,742,true
D.font="Fonts\\ARIALN.TTF"
D.palette={
    bg="14161B",nav="0F1014",card="212329",raised="30333B",track="3B3E47",dark="0B1018",
    text="F6F7F9",sub="C3C7CF",dim="969EAC",gold="FFCA65",mint="78D871",red="FF777A",
    blue="53B5FF",accent="0074E0",active="163C64",violet="C59AFF",hover="363B46",
}
local ui,pages={},{}
D.ui,D.pages=ui,pages
local floor,min=math.floor,math.min
local function mid(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 15,color,"CENTER")
end
local function right(c,x,y,w,h,t,size,color)
    return c:label(x,y,w,h,t,size or 15,color,"RIGHT")
end
local function badge(c,scene,x,y,size)
    local file=scene and scene~="Dusk" and scene.."Badge" or "Wings"
    local t=c:rect(x,y,size,size,"white",2)
    t:SetTexture("Interface\\AddOns\\"..addon.."\\"..file..".tga")
    t:SetTexCoord(0,1,0,1)
end
local function icon(c,x,y,name,fn,tip,tint)
    c:icon(name,x+8,y+8,16,tint or "sub")
    if fn then c:hit(x,y,32,32,fn,tip) end
end
local function button(c,x,y,w,t,fn,primary,tip,h)
    h=h or 34
    c:card(x,y,w,h,primary and "accent" or "raised",-2)
    mid(c,x+3,y,w-6,h,t,h>40 and 20 or 16)
    if fn then c:hit(x,y,w,h,fn,tip) end
end
local focus={Frost=.69,Basin=.76,Pines=.86,Isles=.76,Dusk=.71}
local function banner(c,scene,x,y,w,h,left)
    -- Avoid stretching the rounded edges of the shared 4:1 illustrations.
    local u,r,top,bottom=left or .02,.985,.02,.98
    local span=w/(4*h)
    if span<.40 then
        local center=focus[scene] or .71
        u=math.min(.985-span,center-span/2)
        r=u+span
    elseif span>1 then
        local height=(r-u)/span
        top,bottom=.5-height/2,.5+height/2
    end
    c:art(scene or "Dusk",x,y,w,h,"white",-6):SetTexCoord(u,r,top,bottom)
end
local function shade(c,x,y,w,h)
    c:art("MapFade",x,y,w,h,"090D17",-4,.98):SetTexCoord(1,0,0,1)
end
local function dot(c,x,y,color)
    c:art("Disc",x-2,y-2,15,15,"bg",3)
    c:art("Disc",x,y,11,11,color,4)
end
local function tabs(c,x,y,w,labels,selected,change)
    local dx=floor(w/#labels)
    for i,label in ipairs(labels) do
        local left=x+(i-1)*dx
        if i==selected then c:rect(left,y+33,dx,3,"accent",-2) end
        mid(c,left,y,dx,33,label,16,i==selected and "text" or "sub")
        c:hit(left,y,dx,36,function() change(i) end)
    end
end
local function pager(c,x,y,n,a,b,prev,nextPage)
    mid(c,x+32,y,104,32,n==0 and "0" or a.." - "..b.."  /  "..n,14,"sub")
    icon(c,x,y,"Left",prev,"Previous page",prev and "text" or "track")
    icon(c,x+136,y,"Right",nextPage,"Next page",nextPage and "text" or "track")
end
local function findMap(v,m)
    if m then
        for _,e in ipairs(v.maps) do if e.name==m.map then return e end end
    end
end
local function outcome(m)
    if m.result=="Win" then return "Victory","mint" end
    if m.result=="Loss" then return "Defeat","red" end
    return m.result or "Partial","dim"
end
local function rankPct(v)
    return v.rank==14 and 1 or (v.threshold and v.threshold>0 and v.step and v.step/v.threshold)
end
ui.mid,ui.right,ui.icon,ui.button,ui.badge,ui.dot=mid,right,icon,button,badge,dot
ui.banner,ui.shade,ui.tabs,ui.pager=banner,shade,tabs,pager
ui.findMap,ui.outcome,ui.rankPct=findMap,outcome,rankPct

local nav={
    {"home","HOME",84},{"maps","BATTLEGROUNDS",162},{"history","HISTORY",100},
    {"gear","ARMORY",100},{"quests","QUESTS",94},{"world","WORLD PvP",116},
}
local function header(c,v)
    c:rect(0,0,v.w,58,"nav",-7)
    badge(c,nil,17,8,42)
    c:hit(8,3,59,52,function() v.go("home") end,"Forever PvP")
    icon(c,74,13,"Left",v.page~="home" and v.back,"Back",v.page=="home" and "track" or "text")
    local x=117
    local current=({match="history",records=v.focus and "maps" or "home"})[v.page] or v.page
    for _,tab in ipairs(nav) do
        local key,title,width=unpack(tab)
        if current==key then c:rect(x+12,55,width-24,3,"accent",-1) end
        mid(c,x,0,width,56,title,17,current==key and "text" or "sub")
        c:hit(x,0,width,58,function() v.go(key) end)
        x=x+width
    end
    icon(c,913,13,"Overview",function() v.go("designs") end,"Switch interface")
    icon(c,959,13,"Settings",function() v.settings(1) end,"Settings")
    c:rect(1008,17,1,24,"track")
    c:art("Disc",1031,9,40,40,"active")
    c:icon("Characters",1042,20,18,"blue")
    dot(c,1059,37,v.offline and "dim" or "mint")
    c:label(1082,7,130,24,v.name,17)
    c:label(1082,31,130,19,v.offline and "Saved profile" or "Online",13,v.offline and "dim" or "mint")
    c:hit(1020,3,200,52,function() v.go("characters") end,"Switch character")
    icon(c,1235,13,"Close",v.close,"Close")
end

local function shortcuts(c,v)
    c:rect(0,58,v.w,60,"card",-7)
    c:label(21,58,98,60,"LAST PLAYED",14,"dim")
    local x=121
    -- Per-map summaries are newest first. Only the most recent report from
    -- each map belongs in this strip, even after several consecutive games.
    local recent={}
    for _,e in ipairs(v.maps) do
        if e.summary.matches[1] then recent[#recent+1]=e end
    end
    table.sort(recent,function(a,b) return a.summary.matches[1].ended>b.summary.matches[1].ended end)
    for i=1,min(#recent,3) do
        local e=recent[i]
        local m=e.summary.matches[1]
        badge(c,e.scene,x,70,36)
        c:hit(x-4,63,44,50,function() v.map(e) end,e.name)
        c:card(x+43,75,26,26,"accent",-1)
        c:icon("Play",x+50,82,12,"white")
        c:hit(x+40,70,33,36,function() v.match(m,e) end,"Open report • "..e.name.."|n"..v.stamp(m.ended))
        x=x+91
    end
    if #recent==0 then
        c:label(x,58,144,60,"No recent games",15,"sub")
        x=x+150
    end
    c:rect(x,72,1,32,"track")
    c:label(x+24,58,85,60,"FAVORITES",14,"dim")
    x=x+112
    for _,e in ipairs(v.maps) do
        if e.pinned then
            badge(c,e.scene,x,69,38)
            if v.focus==e then c:rect(x-1,115,40,3,"accent") end
            c:hit(x-7,61,52,54,function(b)
                if b=="RightButton" then e.togglePin() else v.map(e) end
            end,e.name.."|nRight-click to remove from Favorites")
            x=x+59
        end
    end
    icon(c,x,72,"Plus",function() v.map() end,"Manage battleground favorites")
    c:icon("Honor",844,80,16,"gold")
    c:label(868,58,86,60,v.digits(v.honor),17,"gold")
    c:icon("Ranks",951,80,16,"blue")
    c:label(976,58,91,60,v.digits(v.rp).." RP",17,"text")
    c:hit(832,65,112,46,function() v.rewards("honor") end,"Honor gear")
    c:hit(944,65,125,46,function() v.records() end,v.rankTip)
    icon(c,1080,72,"Left",function() v.setPeriod(1+(v.period-2)%#v.periods) end,"Previous period")
    mid(c,1113,58,102,60,v.periods[v.period],17)
    icon(c,1216,72,"Right",function() v.setPeriod(1+v.period%#v.periods) end,"Next period")
end

local function dock(c,v)
    c:rect(1038,118,242,624,"1B1D23",-7)
    c:label(1056,128,157,40,"Recent battles",19)
    icon(c,1231,132,"History",function() v.history() end,"View all battles")
    for i=1,min(5,#v.s.matches) do
        local m=v.s.matches[i]
        local e,y=findMap(v,m),173+(i-1)*59
        local label,tint=outcome(m)
        c:art("Disc",1056,y+5,42,42,"raised")
        badge(c,e and e.scene,1061,y+10,32)
        dot(c,1087,y+35,tint)
        c:label(1110,y+3,163,24,m.map,16)
        c:label(1110,y+27,163,20,label.."   •   "..v.clock(m.duration),14,"dim")
        c:hit(1046,y,226,52,function(b)
            if b=="RightButton" and e then v.map(e) else v.match(m,e) end
        end,v.stamp(m.ended).."|n"..v.honorText(m).." honor   •   "..v.digits(m.rp).." RP")
    end
    if v.s.n==0 then mid(c,1048,204,222,40,"No battles in this period",16,"dim") end
    c:rect(1056,478,206,1,"track")
    c:label(1056,490,156,38,"My characters",19)
    icon(c,1231,493,"Players",function() v.go("characters") end,"All characters")
    for i=1,min(2,#v.characters) do
        local p,y=v.characters[i],539+(i-1)*57
        c:art("Disc",1056,y+2,40,40,"raised")
        c:icon("Characters",1066,y+12,20,p.team==0 and "red" or "blue")
        dot(c,1084,y+30,p.selected and not v.offline and "mint" or "dim")
        c:label(1110,y,157,24,p.name,16)
        c:label(1110,y+24,157,19,p.selected and "Viewing profile" or "Switch character",14,"dim")
        c:hit(1046,y,226,46,p.choose)
    end
    c:rect(1038,679,242,63,"card",-5)
    c:icon("ThreatTracker",1060,701,19,"blue")
    c:label(1091,679,133,63,"Rivals",17)
    c:hit(1038,679,173,63,function() v.world(3) end,"World PvP rivals")
    icon(c,1231,695,"BattleHUD",function() v.edit(1) end,"Edit HUD")
end
ui.dock=dock

local function feature(c,v)
    local m=v.s.matches[1]
    local e=findMap(v,m)
    local q
    for _,row in ipairs(v.quests) do if row.current then q=row end end
    local slides={
        {"Dusk","PLAYER PROGRESSION","Forever PvP",v.goal.progress,v.goal.estimate or v.goal.reward,
            "View Progress",function() v.records() end,v.rankTip},
        {e and e.scene or "Frost",m and "LAST BATTLE" or "BATTLEGROUNDS",m and m.map or "Choose a map",
            m and outcome(m).."   •   "..v.clock(m.duration) or "Compare battlegrounds and rewards",
            m and v.honorText(m).." honor   •   "..v.digits(m.rp).." RP" or nil,
            m and "View Report" or "Browse Maps",function() if m then v.match(m,e) else v.map() end end},
        {"Basin","WEEKLY QUESTS",q and "Week "..q.week or "PvP Quests",q and q.title or v.questSummary,
            q and q.status.."   •   "..q.reward or nil,"View Quests",function() v.go("quests") end},
    }
    local current=v.view.slide or 1
    local s=slides[current]
    banner(c,s[1],22,140,682,308,s[1]=="Dusk" and .29 or .38)
    shade(c,22,140,475,308)
    c:label(54,182,368,24,s[2],15,"blue")
    c:label(52,206,580,60,s[3],47,"white","LEFT",true)
    c:label(54,274,429,26,s[4],19,"white","LEFT",true)
    c:label(54,302,425,24,s[5] or "",16,"sub","LEFT",true)
    c:hit(22,140,682,200,s[7],s[8] or s[4])
    button(c,54,352,180,s[6],s[7],true,s[8],46)
    for i=1,#slides do
        local x=302+(i-1)*41
        c:rect(x,428,32,4,current==i and "white" or "dim",-1)
        c:hit(x-4,414,40,31,function() v.view.slide=i; v.refresh() end,slides[i][3])
    end
    local features={
        {"Frost","BATTLEGROUNDS","Compare honor and RP",function() v.map() end},
        {"Basin","WEEKLY QUESTS",q and "Week "..q.week.."   •   "..q.status or v.questSummary,function() v.go("quests") end},
        {"Isles","ARMORY","Saved rewards",function() v.rewards("favorites") end},
    }
    for i,f in ipairs(features) do
        local y=140+(i-1)*108
        c:rect(720,y,296,92,"card",-7)
        banner(c,f[1],720,y,98,92,.61)
        c:label(833,y+16,175,25,f[2],13,"blue")
        c:label(833,y+41,175,32,f[3],17)
        c:hit(720,y,296,92,f[4],f[3])
    end
end

function pages.home(c,v)
    dock(c,v)
    feature(c,v)
    c:label(22,457,395,56,"Battlegrounds",24)
    right(c,798,457,197,56,"View all",16,"blue")
    c:icon("Right",1004,479,12,"blue")
    c:hit(914,462,104,45,function() v.map() end)
    for i,e in ipairs(v.maps) do
        local x=22+(i-1)*252
        c:rect(x,514,238,206,"card",-7)
        banner(c,e.scene,x,514,238,126,.46)
        badge(c,e.scene,x+14,623,48)
        c:label(x+15,670,213,24,e.name,19)
        c:label(x+15,694,213,21,e.games==0 and "View battleground" or e.games.." played   •   "..e.rate.." win rate",15,"sub")
        c:hit(x,514,238,206,function(b)
            if b=="RightButton" then v.history(e) else v.map(e) end
        end,e.name.."|nRight-click for match history")
    end
end
function D.draw(c,v)
    c:rect(0,0,v.w,v.h,"bg",-8)
    header(c,v)
    shortcuts(c,v)
    local draw=pages[v.page] or pages.home
    draw(c,v)
end
