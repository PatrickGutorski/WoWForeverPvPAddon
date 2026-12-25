local name=...
if not ForeverPvP_RegisterDesign then
    print(name.." • Update ForeverPvP from the same download to use this design.")
    return
end
local Guide={
    title="Guide",icon="Clock",caption="Plan your next queue",
    palette={
        bg="121417",nav="191c20",dark="15181c",card="21252a",raised="30363d",
        active="143d50",hover="36424b",track="3e4853",text="f2f5f8",sub="bec9d3",
        dim="94a4b2",mint="51ccff",blue="87abff",gold="ffd16d",timerGold="ffd16d",
        red="ff8580",violet="c9a4ff",
    },
}

local function fill(c,x,y,w,h,tint,layer,alpha)
    local t=c:art("Strip",x,y,w,h,tint,layer or -5,alpha)
    t:SetTexCoord(.25,.75,.25,.75)
    return t
end

-- Keep all the panel headings at the shared height. Call, mute and target
-- buttons are anchored by the core and must stay in their original positions.
local function heading(c,y,w,tint)
    fill(c,0,y,w,28,"raised",-4)
    fill(c,0,y,w,1,tint,-3)
    fill(c,0,y+1,3,26,tint,-3)
    fill(c,0,y+27,w,1,"08090b",-3)
end

function Guide.setup(P)
    local UI=P.UI
    UI.font="Fonts\\ARIALN.TTF"
    function UI:card(x,y,w,h,tint,layer)
        tint,layer=tint or "card",layer or -5
        if w<18 or h<18 or layer<=-8 then return fill(self,x,y,w,h,tint,layer) end
        fill(self,x,y,w,h,tint=="active" and "mint" or "08090b",layer-1)
        return fill(self,x+1,y+1,w-2,h-2,tint,layer)
    end
    function UI:button(x,y,w,h,title,fn,primary)
        self:card(x,y,w,h,primary and "active" or "raised",-2)
        self:label(x,y,w,h,title,14,primary and "mint" or "text","CENTER")
        return self:hit(x,y,w,h,fn)
    end
    function UI:panelHeader(y,w,icon,title,count,muted)
        local tint=muted and "dim" or icon==UI.panelIcons[3] and "red" or "gold"
        heading(self,y,w,tint)
        self:icon(icon,12,y+6,16,tint)
        self:label(34,y,w-100,28,title,14)
        self:label(w-60,y,42,28,count,14,tint,"RIGHT")
        return y+UI.panelHeaderHeight+UI.hud.gap
    end
end

local tactics={
    Frost="Protect your forts and take enemy graveyards.",
    Pines="Return your flag before scoring a capture.",
    Basin="Hold bases to earn resources over time.",
    Isles="Bring the center flag to a base you hold.",
}
function Guide.hud(c,m,mode,cfg,h)
    local tint=m and m.result=="Loss" and "red" or m and m.result=="Win" and "gold" or "mint"
    fill(c,0,0,c.panelWidth,h,"nav",-7)
    heading(c,0,c.panelWidth,tint)
end

function Guide.live(c,scene)
    local tip=tactics[scene]
    if tip then
        c:icon("Maps",12,34,13,"gold")
        c:label(34,29,c.panelWidth-46,23,tip,13,"sub")
    end
end

function Guide.banner(c,x,y,w,h,scene,title,note,reserved)
    local width=w-(reserved or 0)-40
    c:card(x,y,w,h,"card",-7)
    c:art(scene or "Dusk",x+w-320,y+1,319,h-2,"white",-6,.44)
    c:art("MapFade",x+w-320,y+1,240,h-2,"card",-5):SetTexCoord(1,0,0,1)
    fill(c,x,y,3,h,"mint")
    c:label(x+18,y+16,width,32,title,22)
    c:label(x+18,y+49,width,26,note,15,"sub")
end

function Guide.header(c,v)
    fill(c,0,0,1196,72,"nav",-7)
    fill(c,0,71,1196,1,"08090b")
    for _,x in ipairs({203,480,676,892,1144}) do fill(c,x,12,1,47,"track") end
    v.portrait(c,14,17,36)
    c:label(58,12,119,24,v.name,16,v.classColor or "text")
    c:label(58,36,119,19,v.profile and "Saved profile" or "Playing now",12,v.profile and "dim" or "mint")
    c:icon("Right",179,29,12,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
    v.character(c,6,6,190,58)

    c:label(220,9,80,24,"Rank "..(v.r.rank or "—"),16)
    if v.weekly then c:label(300,9,164,24,"Weekly RP   "..v.weekly,13,"sub","RIGHT") end
    v.rankBar(c,220,38,244)
    local function balance(x,icon,key,value,tint)
        c:icon(icon,x,14,14,tint)
        c:label(x+19,10,68,21,key,12,"sub")
        c:label(x,32,85,27,v.digits(value),17,tint)
    end
    balance(495,"Honor","Honor",v.d.honor,"gold")
    balance(588,"Ranks","Rank points",v.d.rp,"mint")
    v.quests(c,677,214)
    for i,map in ipairs(v.maps) do
        local x=908+((i-1)%2)*117
        local y=i<=2 and 11 or 39
        c:item(x,y,21,map.id,nil,false,true)
        c:label(x+25,y,81,21,v.digits(map.marks),14)
        c:hit(x+22,y,85,21,function() v.rewards("maps",map.scene) end,map.name.." marks|nBrowse rewards")
    end
    c:icon("Close",1161,26,18,"sub")
    c:hit(1151,17,38,36,v.close,"Close")
end

function Guide.nav(c,v)
    fill(c,203,0,1,642,"08090b")
    local y=11
    local function section(label)
        c:label(18,y,108,27,label,12,"dim")
        fill(c,126,y+13,64,1,"track")
        y=y+27
    end
    local function item(title,icon,selected,action,tip,more)
        local tint=selected and "mint" or "sub"
        if selected then
            fill(c,10,y,184,29,"active")
            fill(c,10,y,3,29,"mint",-4)
        end
        c:icon(icon,22,y+7,15,tint)
        c:label(46,y,more and 121 or 144,29,title,15,selected and "text" or "sub")
        if more then
            local arrow=c:icon("Right",172,y+9,11,tint)
            if selected then arrow:SetTexCoord(0,1,1,1,0,0,1,0) end
        end
        c:hit(10,y,184,29,action,tip)
        y=y+30
    end
    local function page(index,icon,title)
        item(title or v.pages[index],icon,v.page==index or index==3 and v.page==4,function() v.show(index) end)
    end
    page(0,"Maps","Queue guide")
    section("PROGRESSION")
    page(9,"Ledger")
    local favorites=v.gear and v.gear.scope=="favorites"
    item("Gear","Gear",v.page==8 and not favorites,function() v.show(8) end)
    item("Favorites","Honor",favorites,function() v.rewards("favorites") end)
    section("REPORTS")
    page(1,"Overview")
    page(2,"Season")
    page(3,"History")
    item("World PvP","Battle",v.page==6,function(button)
        if button=="RightButton" then v.world(2) else v.world(1) end
    end,"Open encounters|nRight-click for Kill on Sight")
    section("SETTINGS")
    for i,group in ipairs(v.groups) do
        local selected=v.page==11 and v.view.settings==group
        item(group.name,group.icon,selected,function(button)
            if button=="RightButton" and group.panel then v.edit(group.panel)
            else v.settings(i) end
        end,group.name..(group.panel and "|nRight-click to edit this panel" or ""),group.sections)
        if selected and group.sections then
            for j,part in ipairs(group.sections) do
                local active=v.section==part
                fill(c,29,y,1,24,"track")
                if active then fill(c,28,y+4,3,16,"mint",-4) end
                c:label(46,y,144,24,part.name,14,active and "mint" or "sub")
                c:hit(36,y,158,24,function() v.settings(i,j) end,part.name)
                y=y+24
            end
        end
    end
    fill(c,12,580,179,1,"track")
    c:button(12,594,179,34,"Edit HUD",function()
        v.edit(v.page==11 and v.view.settings.panel or 1)
    end,true).tip="Edit HUD"
end

-- The goal belongs to this view. The period and queue preference are shared
-- with Battlegrounds, including its rules for zero rewards and late joins.
local goal="rpHour"

local function timing(c,v,queued)
    c:card(867,58,311,146)
    c:label(881,65,283,24,"REWARD",12,"sub")
    for i,choice in ipairs({{"rpHour","Rank points"},{"hour","Honor"}}) do
        c:button(880+(i-1)*145,90,140,31,choice[2],function()
            goal=choice[1]
            v.refresh()
        end,goal==choice[1])
    end
    c:label(881,131,283,24,"TIME INCLUDED",12,"sub")
    for i,title in ipairs({"Battle only","With queue"}) do
        c:button(880+(i-1)*145,156,140,31,title,function()
            v.P.cfg.farmQueue=i==2
            v.refresh()
        end,queued==(i==2)).tip=i==2 and "Count completed battles with known wait and reward." or "Exclude time waiting in queue."
    end
end

local function recommendation(c,v,queued,best,peak,ties,tint)
    local A=v.P.analytics
    local scene=best and v.P.objectives.scene(best) or "Dusk"
    local title,subtitle,note,action
    if best then
        local reward=goal=="hour" and " honor/h" or " RP/h"
        title=ties>1 and ties.." battlegrounds tied" or best
        subtitle=v.digits(peak)..reward.."   •   "..(queued and "Including queues" or "Battle time only")
        note="Compare sample sizes below. A single battle can lead."
        action=function() v.show(2) end
    else
        title=goal=="hour" and "No positive honor rate yet" or "No positive rank point rate yet"
        if queued and A.bestFarm(v.s,goal,false) then
            subtitle="There are rewards on record without a matching queue time."
            note="Show battle time only"
            action=function() v.P.cfg.farmQueue=false; v.refresh() end
        else
            subtitle=queued and "Complete a battle with a recorded wait and reward." or "Complete a timed battle to record your rewards."
            note="Review match history"
            action=function() v.show(3) end
        end
    end
    c:card(222,58,633,146,"nav",-7)
    c:art(scene,330,59,524,144,"white",-6,.72)
    c:art("MapFade",330,59,440,144,"nav",-5):SetTexCoord(1,0,0,1)
    fill(c,222,58,3,146,tint,-3)
    c:icon(goal=="hour" and "Honor" or "Ranks",242,76,15,tint)
    c:label(266,71,510,24,best and "BEST RECORDED PACE" or "GET STARTED",13,tint)
    c:label(241,96,558,36,title,27,"text","LEFT",true)
    c:label(242,133,557,23,subtitle,16,best and tint or "text","LEFT",true)
    c:label(242,164,558,23,note,14,best and "sub" or "mint","LEFT",true)
    c:icon("Right",817,122,16,"text")
    c:hit(222,58,633,146,action,best and "Compare both rewards in Battlegrounds" or note)
end

local function mapRows(c,v,queued,peak,tint)
    c:label(233,216,278,27,"BATTLEGROUND",12,"sub")
    c:label(518,216,91,27,"WIN RATE",12,"sub","RIGHT")
    c:label(619,216,124,27,"RATE SAMPLE",12,"sub","RIGHT")
    c:label(773,216,241,27,"PACE VS. BEST",12,"sub")
    c:label(1020,216,120,27,goal=="hour" and "HONOR / HOUR" or "RP / HOUR",12,"sub","RIGHT")
    for i,map in ipairs(v.maps) do
        local rates=queued and map.summary.farm or map.summary
        local count=goal=="hour" and (rates.honorN or rates.timed) or rates.rpN
        local value=rates[goal]
        local top=peak and value==peak
        local y=245+(i-1)*48
        c:card(222,y,956,45,top and "active" or "card")
        c:art(map.scene,228,y+5,95,35,"white",-4,.9)
        c:label(337,y,177,45,map.name,16)
        c:label(518,y,91,45,map.rate,15,"text","RIGHT")
        c:label(619,y,124,45,count..(count==1 and " battle" or " battles"),14,count>0 and "sub" or "dim","RIGHT")
        c:bar(773,y+18,230,9,peak and value and value/peak,tint,1,top and 1 or .62)
        c:label(1020,y,120,45,v.digits(value),17,top and tint or "text","RIGHT")
        c:icon("Right",1151,y+16,13,top and "text" or "dim")
        c:hit(222,y,956,45,function(button) v.map(map,button=="RightButton" and 2 or 1) end,
            map.name.."|n"..(map.lifetime and "Lifetime" or "Recorded").." win rate   •   "..map.rate..
            "|nSample counts battles with a known reward and "..(queued and "queue time." or "duration.")..
            "|nOpen statistics  /  Right-click for history")
    end
end

local function nextSteps(c,v)
    c:label(223,444,470,30,"Next steps",17)
    local function step(i,title,detail,icon,action)
        local y=478+(i-1)*51
        c:card(222,y,472,49)
        c:icon(icon,237,y+15,19,"mint")
        c:label(269,y+4,394,21,title,15)
        c:label(269,y+25,394,19,detail,13,"sub")
        c:icon("Right",669,y+18,13,"dim")
        c:hit(222,y,472,49,action,title)
    end
    local g=v.goal
    step(1,g.reward and (g.title.."   •   "..g.reward) or g.title,
        g.progress..(g.estimate and "   •   "..g.estimate or ""),"Ranks",function() v.rewards("ranks") end)
    step(2,"Field of Honor",v.profile and "View the weekly objectives" or "Check weekly quests and find the turn-in on the map",
        "Ledger",function() v.show(9) end)
    local saved=#(v.d.favorites or {})
    step(3,saved>0 and "Review favorite items" or "Choose a gear target",
        saved>0 and "Check the currencies you still need" or "Star items in Gear to compare costs here",
        "Gear",function() v.rewards(saved>0 and "favorites" or "honor") end)
end

local function recent(c,v)
    c:label(707,444,282,30,"Recent battles",17)
    c:label(1000,444,151,30,"All history",14,"mint","RIGHT")
    c:icon("Right",1158,453,12,"mint")
    c:hit(1000,444,178,30,function() v.show(3) end,"Open match history")
    if v.s.n==0 then
        c:card(706,478,472,151)
        c:icon("History",927,502,30,"dim")
        c:label(720,544,444,25,"No battles in this time range",16,"text","CENTER")
        c:label(720,569,444,25,"Your latest scoreboards will appear here.",14,"sub","CENTER")
    end
    for i=1,math.min(3,v.s.n) do
        local m=v.s.matches[i]
        local y=478+(i-1)*51
        local resultColor=m.result=="Win" and "mint" or m.result=="Loss" and "red" or "sub"
        c:card(706,y,472,49)
        fill(c,707,y+1,3,47,resultColor,-4)
        c:label(721,y+4,235,21,m.map,15)
        c:label(721,y+25,235,19,v.stamp(m.ended).."   •   "..v.clock(m.duration),13,"sub")
        c:label(966,y,99,49,m.result,14,resultColor,"RIGHT")
        local honor=v.P.analytics.honor(m)
        local gain=goal=="hour" and ((honor and not m.honorGained and "~" or "")..v.digits(honor)) or v.digits(m.rp)
        c:icon(goal=="hour" and "Honor" or "Ranks",1082,y+18,14,goal=="hour" and "gold" or "mint")
        c:label(1101,y,65,49,gain,15,"text","RIGHT")
        c:hit(706,y,472,49,function() v.match(m) end,"Open scoreboard|n"..v.P.analytics.honorTip(m))
    end
end

function Guide.home(c,v)
    c:icon("BattleHUD",225,18,23,"mint")
    c:label(258,10,395,39,"Where should I queue?",23)
    for i,label in ipairs(v.periods) do
        c:button(682+(i-1)*100,15,96,30,label,function() v.setPeriod(i) end,i==v.period)
    end
    local queued=v.P.cfg.farmQueue~=false
    local best,peak,ties=v.P.analytics.bestFarm(v.s,goal,queued)
    local tint=goal=="hour" and "gold" or "mint"
    timing(c,v,queued)
    recommendation(c,v,queued,best,peak,ties,tint)
    mapRows(c,v,queued,peak,tint)
    nextSteps(c,v)
    recent(c,v)
end

ForeverPvP_RegisterDesign(name,Guide)
