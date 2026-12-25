local name=...
if not ForeverPvP_RegisterDesign then
    print(name.." • Update ForeverPvP from the same download to use this design.")
    return
end
local chartPath="Interface\\AddOns\\"..name.."\\Chart.tga"
local atlas={
    title="Atlas",icon="Maps",caption="Explore the campaign map",
    palette={
        bg="102528",dark="0b1c20",nav="142e30",card="1c393a",raised="284846",
        hover="395d58",track="53695e",active="59462e",text="fff3d8",sub="d8d1b6",
        dim="a9b5a6",mint="83e3c9",gold="ffd182",timerGold="ffd798",
        blue="91ceff",red="ff9790",violet="d7beff",brass="b88b4c",ink="382814",
    }
}

-- Pins on the illustrated chart, in its 588 x 408 display coordinates.
local pins={
    Frost={x=402,y=70,icon="Tower",short="AV",objective="Towers and graveyards"},
    Basin={x=454,y=228,icon="Mill",short="AB",objective="Control the five bases"},
    Pines={x=130,y=141,icon="Season",short="WSG",objective="Capture the flag"},
    Isles={x=189,y=311,icon="Ship",short="DI",objective="Bases and the center flag"},
}
-- Keep the same destination when comparing periods or characters.
local destination,legend="Frost",1

local function fill(c,x,y,w,h,tint,layer,alpha)
    local t=c:art("Strip",x,y,w,h,tint,layer,alpha)
    t:SetTexCoord(.25,.75,.25,.75)
    return t
end

local function chart(c,x,y,w,h,top,bottom,alpha)
    local t=c:art("Strip",x,y,w,h,"white",-8,alpha)
    t:SetTexture(chartPath)
    t:SetTexCoord(0,1,top or 0,bottom or 1)
end

local function medallion(c,x,y,r,icon,selected)
    c:art("Disc",x-r-2,y-r-2,r*2+4,r*2+4,"dark",-3)
    c:art("Disc",x-r,y-r,2*r,2*r,selected and "gold" or "brass",-2)
    if not selected then c:art("Disc",x-r+2,y-r+2,2*r-4,2*r-4,"nav",-1) end
    c:icon(icon,x-r*.55,y-r*.55,r*1.1,selected and "ink" or "gold")
end

local function panelBand(c,y,w,h)
    chart(c,0,y,w,h,.38,.38+h/w,.42)
    fill(c,0,y,w,h,"dark",-7,.58)
    fill(c,0,y,3,h,"brass",0)
    fill(c,0,y+h-1,w,1,"brass",0,.62)
end

function atlas.setup(P)
    local UI=P.UI
    function UI:card(x,y,w,h,color,layer)
        local base=fill(self,x,y,w,h,color or "card",layer or -5)
        if w>=96 and h>=42 then
            fill(self,x,y,w,1,"brass",(layer or -5)+1,.4)
        end
        return base
    end
    function UI:button(x,y,w,h,title,action,primary)
        fill(self,x,y,w,h,primary and "gold" or "raised",-3)
        fill(self,x,y+h-2,w,2,primary and "brass" or "track",-2)
        self:label(x,y,w,h,title,13,primary and "ink" or "text","CENTER")
        return self:hit(x,y,w,h,action)
    end
    function UI:panelHeader(y,w,icon,title,count,muted)
        local h=UI.panelHeaderHeight
        panelBand(self,y,w,h)
        self:icon(icon,12,y+6,16,muted and "dim" or "gold")
        self:label(34,y,w-100,h,title,14,"text")
        self:label(w-60,y,42,h,count,13,"gold","RIGHT")
        return y+h+UI.hud.gap
    end
end

function atlas.hud(c,m,mode,cfg,h)
    local w=c.panelWidth
    panelBand(c,0,w,h)
    if m then
        c:art("MapFade",0,0,w,h,"dark",-6,.72):SetTexCoord(1,0,0,1)
    end
    fill(c,3,28,w-3,1,"brass",-1,.48)
end

function atlas.live(c,scene,m,value,P)
    local pin=pins[scene]
    if not pin then return end
    c:icon(pin.icon,12,34,14,"gold")
    c:label(34,29,c.panelWidth-134,23,pin.objective,12,"sub")
    c:label(c.panelWidth-96,29,81,23,"Open atlas",12,"gold","RIGHT")
    if not c.readOnly then
        c:hit(c.panelWidth-100,29,94,23,function()
            destination=scene
            P.openHome()
        end,"View "..m.map.." records and rewards")
    end
end

function atlas.banner(c,x,y,w,h,scene,title,note,reserved)
    chart(c,x,y,w,h,.20,.40,.65)
    c:art(scene or "Dusk",x+w-350,y,350,h,"white",-7,.85)
    fill(c,x,y,w-350,h,"dark",-6,.68)
    c:art("MapFade",x+w-350,y,230,h,"dark",-6,.86):SetTexCoord(1,0,0,1)
    fill(c,x,y,4,h,"brass",-3)
    fill(c,x,y+h-1,w,1,"brass",-3)
    local space=w-(reserved or 0)-40
    c:label(x+20,y+16,space,32,title,22,"gold","LEFT",true)
    c:label(x+20,y+50,space,24,note,13,"text","LEFT",true)
end

function atlas.header(c,v)
    fill(c,0,0,1196,72,"dark",-8)
    fill(c,0,70,1196,2,"brass",-5)
    for _,x in ipairs({204,454,640,872,1148}) do
        fill(c,x,11,1,48,"brass",-3,.52)
    end
    c:art("Disc",12,13,44,44,"brass",-3)
    c:art("Disc",14,15,40,40,"bg",-2)
    v.portrait(c,17,18,34)
    c:label(63,11,114,25,v.name,14,v.classColor or "text")
    c:label(63,36,118,20,v.profile and "Saved character" or "Playing now",11,v.profile and "sub" or "mint")
    c:icon("Right",180,28,14,"gold")
    v.character(c,6,6,190,58)

    c:label(220,9,74,25,"Rank "..(v.r.rank or "—"),15,"gold")
    if v.weekly then c:label(294,9,144,25,"Week "..v.weekly,11,"sub","RIGHT") end
    v.rankBar(c,220,38,218)
    for i,stat in ipairs({{"Honor","Honor",v.d.honor,"gold"},{"Ranks","Rank points",v.d.rp,"mint"}}) do
        local x=466+(i-1)*86
        c:icon(stat[1],x,15,13,stat[4])
        c:label(x+17,10,68,22,stat[2],11,"sub")
        c:label(x,32,82,27,v.digits(stat[3]),16,stat[4])
    end
    v.quests(c,640,232)
    -- Item icons keep their native tooltip and shift-click. The mark balances
    -- act as bookmarks back into the atlas from any page.
    for i,map in ipairs(v.maps) do
        local x=886+(i-1)%2*130
        local y=7+math.floor((i-1)/2)*29
        c:item(x,y+2,21,map.id,nil,false,true)
        c:label(x+27,y,36,25,pins[map.scene].short,12,"dim")
        c:label(x+64,y,51,25,v.digits(map.marks),13,"text","RIGHT")
        c:hit(x+22,y,98,25,function()
            destination=map.scene
            v.show(0)
        end,map.name.." marks|nShow on the campaign map")
    end
    c:icon("Close",1163,26,18,"gold")
    c:hit(1153,16,38,38,v.close,"Close")
end

local function chapter(c,y,title)
    c:label(21,y,133,22,title,11,"gold")
    fill(c,154,y+11,31,1,"brass",-3,.68)
end

local function tab(c,y,title,icon,active,click,tip)
    if active then
        fill(c,9,y,194,36,"active",-6)
        fill(c,200,y,3,36,"gold",-4)
    end
    c:icon(icon,22,y+10,16,active and "gold" or "dim")
    c:label(49,y,145,36,title,14,active and "text" or "sub")
    c:hit(9,y,194,36,click,tip or title)
end

local function settings(c,v)
    tab(c,76,"Campaign map","Left",false,function() v.show(0) end)
    chapter(c,124,"SETTINGS")
    local y=152
    for i,group in ipairs(v.groups) do
        local selected=v.view.settings==group
        tab(c,y,group.name,group.icon,selected,function() v.settings(i) end)
        y=y+36
        if group.sections then
            fill(c,30,y,1,28*#group.sections,"brass",-4,.58)
            for j,section in ipairs(group.sections) do
                local active=selected and section==v.section
                if active then c:art("Disc",27,y+11,7,7,"gold") end
                c:label(49,y,145,28,section.name,13,active and "gold" or "sub")
                c:hit(39,y,160,28,function() v.settings(i,j) end,section.name)
                y=y+28
            end
        end
    end
    c:button(17,582,170,38,"Edit HUD",function() v.edit(v.view.settings.panel or 1) end,true).tip="Edit HUD"
end

function atlas.nav(c,v)
    fill(c,0,0,204,642,"nav",-8)
    fill(c,203,0,1,642,"brass",-7,.7)
    medallion(c,36,34,19,"Maps",false)
    c:label(66,10,132,18,"FOREVER PVP",11,"dim")
    c:label(66,28,132,30,"War Atlas",21,"gold")
    c:hit(8,4,187,59,function() v.show(0) end,"Open the campaign map")
    fill(c,16,68,171,1,"brass",-4,.55)
    if v.page==11 then return settings(c,v) end

    local function page(y,title,icon,index,active)
        tab(c,y,title,icon,active or v.page==index,function() v.show(index) end)
    end
    chapter(c,83,"CAMPAIGN")
    page(108,"Campaign map","Maps",0)
    page(144,"Overview","Overview",1)
    page(180,"Battlegrounds","Battle",2)
    page(216,"Match history","History",3,v.page==4)
    page(252,"World PvP","Field",6)
    chapter(c,302,"SUPPLIES")
    local saved=v.gear and v.gear.scope=="favorites"
    tab(c,327,"Gear","Gear",v.page==8 and not saved,function() v.show(8) end)
    tab(c,363,"Favorites","Ledger",saved,function() v.rewards("favorites") end)
    page(399,"PvP Quests","Season",9)
    chapter(c,449,"OPTIONS")
    page(474,"Settings","Settings",11)
    tab(c,510,"Edit HUD","BattleHUD",false,function() v.edit(1) end)

    -- The next reward is also a shortcut to the full rank catalog.
    fill(c,12,559,179,68,"dark",-6)
    fill(c,12,559,179,1,"brass",-4)
    c:label(21,565,160,20,v.goal.reward or v.goal.title,13,"gold")
    c:label(21,588,160,26,v.goal.progress,11,"sub")
    local tip=v.goal.progress..(v.goal.estimate and "|n"..v.goal.estimate or "")
    c:hit(12,559,179,68,function() v.rewards("ranks") end,tip.."|nBrowse rank rewards")
end

local function selector(c,x,y,width,options,selected,change)
    local step=width/#options
    for i,title in ipairs(options) do
        local left=x+(i-1)*step
        local active=i==selected
        fill(c,left,y,step-2,32,active and "active" or "nav",-3)
        if active then fill(c,left,y+30,step-2,2,"gold",-2) end
        c:label(left,y,step-2,30,title,13,active and "gold" or "sub","CENTER")
        c:hit(left,y,step-2,32,function() change(i) end,title)
    end
end

local function pin(c,v,map)
    local p,active=pins[map.scene],map.scene==destination
    local x,y=224+p.x,83+p.y
    local tint=active and "gold" or "brass"
    medallion(c,x,y,active and 22 or 18,p.icon,active)
    fill(c,x-85,y+21,170,44,tint,-3)
    fill(c,x-84,y+22,168,42,"dark",-2)
    c:label(x-82,y+23,164,21,map.name,14,active and "gold" or "text","CENTER")
    local value=map.tier or "Standing unknown"
    if legend==2 then value=v.digits(map.marks).." marks"
    elseif legend==3 then value=map.rate.." wins" end
    c:label(x-82,y+44,164,18,value,12,active and "mint" or "sub","CENTER")
    c:hit(x-85,y-23,170,88,function(button)
        destination=map.scene
        if button=="RightButton" then v.map(map,2) else v.refresh() end
    end,map.name.."|nSelect destination|nRight-click for match history")
end

local function dossier(c,v,map)
    local x,w=828,348
    local a=map.summary
    fill(c,x,83,w,449,"nav",-8)
    c:art(map.scene,x,83,w,99,"white",-7)
    fill(c,x,83,w,99,"dark",-6,.26)
    fill(c,x,181,w,2,"brass",-3)
    c:label(x+18,108,w-36,32,map.name,21,"text","LEFT",true)
    c:label(x+18,142,w-36,21,pins[map.scene].objective,13,"gold","LEFT",true)
    c:hit(x,83,w,99,function() v.map(map,1) end,"Open "..map.name.." statistics")

    c:label(x+18,195,132,22,"REPUTATION",11,"gold")
    c:label(x+150,195,180,22,map.tier or "Unavailable",14,"text","RIGHT")
    c:bar(x+18,222,w-36,6,map.rep,"mint")
    local amount=map.rep and (map.amount or "Maximum standing") or "No standing recorded"
    c:label(x+18,231,189,22,amount,12,"sub")
    if a.repGained then
        c:label(x+207,231,123,22,"+"..v.digits(a.repGained).." rep",12,"mint","RIGHT")
    end
    c:hit(x+18,195,w-36,58,nil,(map.detail or amount).."|nReputation gain • "..v.periods[v.period])
    c:item(x+17,265,30,map.id)
    c:label(x+56,264,111,32,v.digits(map.marks).." marks",14,"text")
    c:button(x+174,262,156,35,"Map rewards",function() v.rewards("maps",map.scene) end,true).tip="Browse "..map.name.." rewards"

    fill(c,x+18,311,w-36,1,"track",-3)
    c:label(x+18,320,154,21,"BATTLE RECORD",11,"gold")
    c:label(x+172,320,158,21,map.lifetime and "Lifetime" or v.periods[v.period],12,"sub","RIGHT")
    local function figure(i,y,title,value,tint)
        local left=x+18+i*106
        c:label(left,y,100,18,title,11,"dim")
        c:label(left,y+18,100,26,value,16,tint)
    end
    figure(0,346,"Games",v.digits(map.games),"text")
    figure(1,346,"Wins / losses",map.wins.." / "..map.losses,"text")
    figure(2,346,"Win rate",map.rate,"mint")
    c:hit(x+18,320,w-36,71,function() v.map(map,1) end,map.lifetime and "Lifetime record from WoW Statistics" or "Recorded battles • "..v.periods[v.period])
    fill(c,x+18,401,w-36,61,"dark",-6)
    for i,rate in ipairs({{"Honor per hour",a.hour,"gold"},{"RP per hour",a.rpHour,"mint"}}) do
        local left=x+31+(i-1)*156
        c:label(left,405,132,22,rate[1],12,"sub")
        c:label(left,427,132,26,v.digits(rate[2]),17,rate[3])
    end
    c:hit(x+18,401,w-36,61,function() v.show(2) end,"Timed battles • "..v.periods[v.period].."|nExcludes queues. Click to compare all maps.")
    c:button(x+18,477,152,36,"Statistics",function() v.map(map,1) end).tip="Statistics"
    c:button(x+178,477,152,36,"Match history",function() v.map(map,2) end).tip=map.name.." history"
end

local function recent(c,v)
    local s=v.s
    c:label(224,539,616,25,"Recent battles",16,"gold")
    c:label(956,539,220,25,"All match history  ›",13,"mint","RIGHT")
    c:hit(956,539,220,25,function() v.show(3) end,"All match history")
    if s.n==0 then
        fill(c,224,569,952,57,"card",-5)
        c:icon("History",240,588,18,"gold")
        c:label(271,569,630,57,"No recorded battles for this period. Explore a destination or check your PvP quests.",13,"sub")
        c:button(990,580,172,35,"PvP Quests",function() v.show(9) end)
        return
    end
    for i=1,math.min(s.n,3) do
        local match=s.matches[i]
        local x=224+(i-1)*321
        local tint=match.result=="Win" and "mint" or match.result=="Loss" and "red" or "sub"
        fill(c,x,569,310,57,"card",-5)
        fill(c,x,569,3,57,tint,-4)
        c:label(x+14,574,206,23,match.map,14,"text")
        c:label(x+220,574,76,23,match.result,13,tint,"RIGHT")
        c:label(x+14,597,181,23,v.stamp(match.ended),12,"sub")
        c:label(x+195,597,101,23,v.clock(match.duration),12,"sub","RIGHT")
        c:hit(x,569,310,57,function() v.match(match) end,"Open "..match.map.." scoreboard")
    end
end

function atlas.home(c,v)
    c:label(224,12,470,34,"Campaign map",24,"gold")
    c:label(224,46,470,22,"Select a pin to explore its records and rewards.",13,"sub")
    selector(c,708,23,470,v.periods,v.period,v.setPeriod)
    chart(c,224,83,588,408)
    for _,map in ipairs(v.maps) do
        pin(c,v,map)
        if map.scene==destination then dossier(c,v,map) end
    end
    c:label(224,500,130,32,"PIN LABELS",11,"gold")
    selector(c,364,500,450,{"Reputation","Marks","Win rate"},legend,function(i)
        legend=i
        v.refresh()
    end)
    recent(c,v)
end

ForeverPvP_RegisterDesign(name,atlas)
