local name=...
if not ForeverPvP_RegisterDesign then
    print(name.." • Update ForeverPvP from the same download to use this design.")
    return
end
local N={title="Nova",icon="Play",caption="Browse the highlight reel"}
N.palette={
    bg="100b21",nav="1b1131",dark="160e2b",card="281b44",raised="3c285f",
    hover="55327f",track="594679",text="fffaff",sub="d8cdef",dim="b9a7d6",
    active="184652",mint="63ffe2",gold="ffd059",timerGold="ffe696",
    red="ff7788",blue="73bfff",violet="ce9bff",pink="ff66bc",coral="ff9069",
}

-- The same sunset appears on the console, the match stage and the live HUD.
-- Crop each band from the original circle, leaving gaps for the scenery.
local bands={
    {0,.26,"gold"},{.26,.41,"ffb65c"},{.42,.54,"coral"},{.56,.66,"ff747e"},
    {.69,.77,"ff649d"},{.81,.87,"pink"},{.92,.96,"violet"},
}
local function sun(c,x,y,size,layer)
    for _,band in ipairs(bands) do
        local first,last=band[1],band[2]
        c:art("Disc",x,y+size*first,size,size*(last-first),band[3],layer):SetTexCoord(0,1,first,last)
    end
end
local function rect(c,x,y,w,h,tint,layer,alpha)
    local t=c:art("Strip",x,y,w,h,tint or "card",layer or -5,alpha)
    t:SetTexCoord(.25,.75,.25,.75)
    return t
end
local function spectrum(c,x,y,w)
    local step=w/4
    for i,tint in ipairs({"mint","violet","pink","gold"}) do
        rect(c,x+(i-1)*step,y,step,2,tint,2)
    end
end
local function input(c,x,y,w,h,label,fn,tint,tip)
    rect(c,x,y,w,h,tint or "raised",-3)
    rect(c,x,y+h-3,w,3,"bg",-2,.36)
    c:label(x,y,w,h-2,label,13,tint and "bg" or "text","CENTER")
    return c:hit(x,y,w,h,fn,tip)
end

local P
function N.setup(addon)
    P=addon
    local UI=P.UI
    UI.font="Fonts\\ARIALN.TTF"
    UI.card=rect
    function UI:button(x,y,w,h,title,fn,primary)
        return input(self,x,y,w,h,title,fn,primary and "mint")
    end
    function UI:badge(icon,x,y,size,tint)
        self:art("Disc",x,y,size,size,tint,-3,.18)
        self:icon(icon,x+size*.22,y+size*.22,size*.56,tint)
    end
    function UI:panelHeader(y,w,icon,title,count,muted)
        local h=UI.panelHeaderHeight
        local tint=muted and "dim" or icon==UI.panelIcons[3] and "pink" or "gold"
        rect(self,0,y,w,h,"nav")
        self:art("MapFade",0,y,w,h,"raised",-4):SetTexCoord(1,0,0,1)
        rect(self,0,y,4,h,tint,-3)
        self:icon(icon,12,y+6,16,tint)
        self:label(36,y,w-100,h,title,UI.hud.title)
        if count~="" then
            rect(self,w-50,y+4,42,h-8,tint,-2)
            self:label(w-50,y+4,42,h-8,count,UI.hud.value,"bg","CENTER")
        end
        return y+h+UI.hud.gap
    end
end

function N.hud(c,m,mode,cfg,h,idle)
    local w=c.panelWidth
    local scene=m and P.objectives.scene(m.map) or P.d.team==0 and "HordeSky" or "AllianceSky"
    c:art(scene,0,0,w,h,"violet",-7,.58)
    c:art("MapFade",0,0,w,h,"bg",-6,.92):SetTexCoord(1,0,0,1)
    if not idle then
        sun(c,w-106,4,36,-5)
        if not c.readOnly and not P.layout.draft then
            c:hit(8,3,24,24,function(key)
                if key=="RightButton" then
                    P.openBattleSettings()
                else P.openHome() end
            end,"Open the match reel|nRight-click for Battle HUD settings")
        end
    end
    local tint=m and m.result=="Loss" and "red" or m and m.result=="Win" and "mint" or "pink"
    rect(c,0,0,4,h,tint,1)
    rect(c,0,0,w,2,tint,1)
end

local liveStats={{"KB","killingBlows","coral"},{"HK","honorableKills","mint"},{"Deaths","deaths","red"}}
function N.live(c,scene,m,value)
    local width=(c.panelWidth-24)/3
    rect(c,0,29,c.panelWidth,24,"dark",-3,.85)
    for i,stat in ipairs(liveStats) do
        local key,x=stat[2],12+(i-1)*width
        local n=value(m[key],key)
        c:label(x,29,45,24,stat[1],12,"sub")
        c:label(x+45,29,width-57,24,n,15,stat[3],"RIGHT")
    end
end

function N.banner(c,x,y,w,h,scene,title,note,reserved)
    c:art(scene or "Dusk",x,y,w,h,"violet",-7,.75)
    c:art("MapFade",x,y,w,h,"bg",-6):SetTexCoord(1,0,0,1)
    sun(c,x+w-108,y+8,78,-5)
    rect(c,x,y,w,h,"bg",-4,reserved and .62 or .34)
    local textWidth=w-(reserved or 90)-38
    c:label(x+18,y+12,textWidth,34,title,23,"text","LEFT",true)
    c:label(x+18,y+46,textWidth,34,note,14,"text","LEFT",true)
    spectrum(c,x,y+h-2,w)
end

function N.header(c,v)
    rect(c,0,0,1196,72,"dark")
    sun(c,15,12,48,-4)
    c:label(74,7,118,34,"N O V A",25)
    c:label(75,41,117,19,"FOREVER PVP",12,"pink")
    c:hit(8,4,186,62,function() v.show(0) end,"Open the match reel")
    rect(c,204,8,183,54,"card")
    v.portrait(c,213,18,34)
    local title=c:label(255,13,111,24,v.name,15,v.classColor)
    P.UI.fitHudText(title,15)
    c:label(255,37,111,21,v.profile and "Saved profile" or "Playing now",12,v.profile and "sub" or "mint")
    c:icon("Right",366,29,12,"sub")
    v.character(c,204,8,183,54)
    c:label(404,9,65,24,"Rank "..(v.r.rank or "—"),15)
    if v.weekly then c:label(469,9,147,24,"Week  "..v.weekly,12,"gold","RIGHT") end
    v.rankBar(c,404,39,212)
    for i,stat in ipairs({{"Honor",v.d.honor,"gold","honor"},{"Rank points",v.d.rp,"mint","ranks"}}) do
        local x=632+(i-1)*76
        c:label(x,9,76,23,stat[1],12,"sub","CENTER")
        c:label(x,32,76,28,v.digits(stat[2]),17,stat[3],"CENTER")
        c:hit(x,6,76,59,function() v.rewards(stat[4]) end,"Browse "..stat[1]:lower().." rewards")
    end
    v.quests(c,790,208)
    for i,map in ipairs(v.maps) do
        local x,y=1007+((i-1)%2)*72,i<=2 and 11 or 38
        c:item(x,y,21,map.id,nil,false,true)
        c:label(x+25,y,44,21,v.digits(map.marks),13)
        c:hit(x+22,y,48,21,function() v.rewards("maps",map.scene) end,map.name.." marks • Browse rewards")
    end
    c:icon("Close",1161,26,18,"sub")
    c:hit(1152,17,36,36,v.close,"Close")
    spectrum(c,0,70,1196)
end

local channels={
    {0,"Play","Match reel"},{1,"Overview"},{2,"Season"},{3,"History","Match history"},
    {6,"Battle"},{8,"Gear"},{9,"Field"},
}
local padColors={"gold","violet","pink","mint"}
local function presets(c,v)
    local pads
    local maps=v.page==2 or v.page==3 or v.page==4
    if maps then
        pads={}
        for i,map in ipairs(v.maps) do
            pads[i]={map.name,map.scene,function() v.map(map,v.page==2 and 1 or 2) end}
        end
    elseif v.page==8 then
        pads={
            {"Favorites","Ledger",function() v.rewards("favorites") end},
            {"Epic sets","Gear",function() v.rewards("sets") end},
            {"Rank gear","Ranks",function() v.rewards("ranks") end},
            {"Honor gear","Honor",function() v.rewards("honor") end},
        }
    else
        pads={
            {"Favorites","Ledger",function() v.rewards("favorites") end},
            {"Rivals","Players",function() v.world(3) end},
            {"Kill on Sight","ThreatTracker",function() v.world(2) end},
            {"Ping sounds","BattleAlerts",function() v.settings(2,2) end},
        }
    end
    for i,pad in ipairs(pads) do
        local y=338+(i-1)*53
        local tint=padColors[i]
        rect(c,12,y,180,46,"card")
        if maps then
            c:art(pad[2],12,y,180,46,"white",-4,.58)
            c:art("MapFade",12,y,180,46,"bg",-3,.9):SetTexCoord(1,0,0,1)
            c:label(26,y,140,46,pad[1],14,"text","LEFT",true)
        else
            c:badge(pad[2],22,y+7,32,tint)
            c:label(63,y,106,46,pad[1],14)
        end
        c:icon("Right",171,y+17,12,tint)
        c:hit(12,y,180,46,pad[3],pad[1])
    end
end

function N.nav(c,v)
    c:label(20,6,168,28,"CHANNELS",12,"dim")
    for i,row in ipairs(channels) do
        local page,y=row[1],36+(i-1)*36
        local active=v.page==page or page==3 and v.page==4
        local title=row[3] or v.pages[page]
        if active then rect(c,12,y,180,33,"mint") end
        c:icon(row[2],23,y+8,17,active and "bg" or "mint")
        c:label(51,y,114,33,title,15,active and "bg" or "text")
        c:label(165,y,18,33,"0"..i,11,active and "bg" or "dim","RIGHT")
        c:hit(12,y,180,33,function() v.show(page) end,title)
    end
    rect(c,12,298,180,1,"track")
    c:label(20,302,168,32,v.page==11 and "SETTINGS" or "QUICK SELECT",12,"dim")
    if v.page==11 then
        local y=334
        for i,group in ipairs(v.groups) do
            local active=group==v.view.settings
            if active then rect(c,12,y,180,30,"raised") end
            c:icon(group.icon,22,y+8,14,active and "gold" or "sub")
            c:label(47,y,140,30,group.name,14,active and "gold" or "text")
            c:hit(12,y,180,30,function() v.settings(i) end,group.name)
            y=y+30
            if active then
                for j,section in ipairs(group.sections or {}) do
                    local tint=v.section==section and "mint" or "sub"
                    rect(c,32,y+4,2,16,tint)
                    c:label(47,y,140,24,section.name,13,tint)
                    c:hit(22,y,170,24,function() v.settings(i,j) end,section.name)
                    y=y+24
                end
            end
        end
    else presets(c,v) end
    input(c,12,573,87,47,"Settings",function() v.show(11) end,v.page==11 and "gold","Settings")
    input(c,105,573,87,47,"Edit HUD",function() v.edit() end,"mint","Edit HUD")
end

-- Only the reel's position is local. The selected character, time filters,
-- records, estimates and match references all come from the shared journal.
local cursor,head,period=1
local X,W=224,952
local records={
    {"killingBlows","Killing blows","Battle","coral"},
    {"honorableKills","Honorable kills","Players","mint"},
    {"damageDone","Damage","Bolt","pink"},
    {"healingDone","Healing","Plus","blue"},
    {"honorGained","Honor","Honor","gold"},
}
local rankPoints={"rp","Rank points","Ranks","mint"}
local function stat(v,m,key)
    local n=P.analytics.stat(m,key)
    if n and key=="honorGained" and m.honorGained==nil then return "~"..v.digits(n) end
    return v.digits(n)
end
local function resultTint(m)
    return m.result=="Win" and "mint" or m.result=="Loss" and "red" or "sub"
end

local function stage(c,v,m)
    local scene=m and P.objectives.scene(m.map) or "Dusk"
    c:art(scene,X,64,W,208,"violet",-7,.88)
    c:art("MapFade",X,64,550,208,"bg",-6):SetTexCoord(1,0,0,1)
    c:art("MapFade",X+470,64,W-470,208,"bg",-6)
    sun(c,X+412,88,164,-5)
    rect(c,X+606,76,334,184,"bg",-4,.89)

    if not m then
        local goal=v.goal
        c:label(X+24,89,372,45,"No saved battles",30,"text","LEFT",true)
        c:label(X+24,138,372,32,v.period==5 and "Finish a battleground to start your reel." or
            "Try a longer time range to find matches.",15,"text","LEFT",true)
        if v.period==5 then
            input(c,X+24,198,154,42,"Edit HUD",function() v.edit() end,"mint")
        else
            input(c,X+24,198,154,42,"Show all time",function() v.setPeriod(5) end,"mint")
        end
        c:label(X+626,88,294,24,goal.title,15,"gold")
        c:label(X+626,113,294,36,goal.reward or goal.progress,20)
        if goal.reward then c:label(X+626,150,294,26,goal.progress,14,"sub") end
        input(c,X+626,198,164,42,"Browse rank gear",function() v.rewards("ranks") end)
        return
    end

    local tint=resultTint(m)
    rect(c,X+24,86,84,26,tint,-3)
    c:label(X+24,86,84,26,(m.result or "Unknown"):upper(),14,"bg","CENTER")
    c:label(X+120,86,264,26,v.stamp(m.ended),15,"text","LEFT",true)
    local title=c:label(X+24,118,378,44,m.map,32,"text","LEFT",true)
    P.UI.fitHudText(title,32)
    c:label(X+24,163,372,25,v.clock(m.duration).."  •  "..(m.joinedLate and "Late join" or "Battle duration"),14,"sub","LEFT",true)
    input(c,X+24,205,170,42,"Open scoreboard",function() v.match(m) end,"mint","Open scoreboard")
    input(c,X+204,205,156,42,"Match history",function() v.show(3) end)
    for i=1,#records+1 do
        local key,label,_,color=unpack(records[i] or rankPoints)
        local x,y=X+626+(i-1)%2*154,86+math.floor((i-1)/2)*56
        c:label(x,y,140,21,label,13,"sub")
        c:label(x,y+21,140,30,stat(v,m,key),21,color)
        if key=="honorGained" then c:hit(x,y,140,51,nil,P.analytics.honorTip(m)) end
    end
end

local abbreviations={Frost="AV",Basin="AB",Pines="WSG",Isles="DI"}
local function reel(c,v)
    local matches,n=v.s.matches,v.s.n
    local start=math.floor((cursor-1)/8)*8+1
    local last=math.min(n,start+7)
    c:label(X,280,150,32,"Saved matches",17)
    c:label(X+154,280,346,32,start.."–"..last.." of "..v.digits(n).."   •   Newest first",13,"sub")
    local function seek(index)
        return function() cursor=index; v.refresh() end
    end
    if start>1 then
        input(c,X+682,280,84,32,"Newest",seek(1))
        input(c,X+774,280,84,32,"Newer",seek(start-8))
    end
    if last<n then input(c,X+866,280,86,32,"Older",seek(last+1)) end
    for i=start,last do
        local m,x=matches[i],X+(i-start)*120
        local scene=P.objectives.scene(m.map)
        local tint,active=resultTint(m),i==cursor
        rect(c,x,320,112,86,active and "text" or "card")
        c:art(scene,x+2,322,108,52,"white",-4,.92):SetTexCoord(.18,.82,0,1)
        rect(c,x+2,322,108,52,"bg",-3,.50)
        c:label(x+7,325,98,22,abbreviations[scene] or m.map,15,"text","CENTER",true)
        c:label(x+4,347,104,23,m.result or "Unknown",14,tint,"CENTER",true)
        c:label(x+4,374,104,30,v.stamp(m.ended),12,active and "bg" or "sub","CENTER")
        c:hit(x,320,112,86,function(key)
            if key=="RightButton" then v.match(m) else cursor=i; v.refresh() end
        end,m.map.." • "..v.stamp(m.ended).."|nClick to preview|nRight-click for scoreboard")
    end
end

local function bests(c,v,current)
    c:label(X,417,150,32,"Personal bests",17)
    c:label(X+154,417,450,32,"Select a record to find its match",13,"sub")
    for i,field in ipairs(records) do
        local key,title,icon,tint=unpack(field)
        local m,x=v.s.best[key],X+(i-1)*192
        local selected=m and m==current
        rect(c,x,454,184,106,selected and "raised" or "card")
        if selected then rect(c,x,454,184,3,tint,-3) end
        c:icon(icon,x+12,469,16,tint)
        c:label(x+36,463,140,27,title,14,"text")
        c:label(x+12,490,160,36,m and stat(v,m,key) or "—",24,tint)
        c:label(x+12,527,160,24,m and m.map or "No score saved",13,"sub")
        if m then
            c:hit(x,454,184,106,function(button)
                if button=="RightButton" then v.match(m); return end
                for index,battle in ipairs(v.s.matches) do
                    if m==battle then cursor=index; v.refresh(); return end
                end
            end,m.map.." • "..v.stamp(m.ended).."|nClick to preview|nRight-click for scoreboard")
        end
    end
end

local function firstSteps(c,v)
    c:label(X,283,W,34,"Explore battlegrounds",17)
    for i,map in ipairs(v.maps) do
        local x=X+(i-1)*240
        c:art(map.scene,x,322,232,96,"white",-5,.7)
        rect(c,x,322,232,96,"bg",-4,.42)
        c:label(x+14,337,204,30,map.name,17,"text","LEFT",true)
        c:label(x+14,369,204,26,map.tier or "Map statistics",14,"text","LEFT",true)
        c:hit(x,322,232,96,function() v.map(map,1) end,map.detail or map.name)
    end
    c:label(X,428,W,30,"Before you queue",17)
    for i,option in ipairs({
        {"BattleHUD","Choose your HUD view","Set the score and objective layouts",function() v.settings(1) end},
        {"BattleAlerts","Set up battle alerts","Choose sounds for incoming calls",function() v.settings(2,2) end},
        {"Field","Find a PvP quest","Track weekly Field of Honor progress",function() v.show(9) end},
    }) do
        local x=X+(i-1)*320
        rect(c,x,466,312,94,"card")
        c:icon(option[1],x+18,488,20,"mint")
        c:label(x+50,482,250,32,option[2],16)
        c:label(x+18,516,276,24,option[3],14,"sub")
        c:hit(x,466,312,94,option[4],option[2])
    end
end

function N.home(c,v)
    if period~=v.period or head~=v.s.matches[1] or cursor>v.s.n then
        cursor,period,head=1,v.period,v.s.matches[1]
    end
    c:icon("Play",X,21,20,"pink")
    c:label(X+33,10,360,42,"HIGHLIGHT REEL",23)
    for i,title in ipairs(v.periods) do
        input(c,X+480+(i-1)*96,14,88,36,title,function() v.setPeriod(i) end,i==v.period and "gold",title)
    end
    local m=v.s.matches[cursor]
    stage(c,v,m)
    if m then reel(c,v); bests(c,v,m) else firstSteps(c,v) end
    local wins,losses,rate,_,lifetime=v.record(v.s,"All")
    rect(c,X,576,W,50,"nav")
    c:label(X+18,576,142,50,lifetime and "Lifetime record" or v.periods[v.period],14,"sub")
    c:label(X+160,576,216,50,v.digits(wins).."W   "..v.digits(losses).."L    "..rate,16,"mint")
    c:label(X+382,576,202,50,v.digits(v.s.hour).." honor / h",15,"gold")
    c:label(X+584,576,185,50,v.digits(v.s.rpHour).." RP / h",15,"mint")
    c:hit(X,576,778,50,function() v.show(2) end,"Compare battlegrounds • Hourly rates exclude queues")
    input(c,X+790,583,154,36,"Full overview",function() v.show(1) end)
end

ForeverPvP_RegisterDesign(name,N)
