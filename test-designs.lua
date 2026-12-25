-- luajit test-designs.lua [Atlas|Guide|Nova]
local P=assert(loadfile("test.lua"))("design-tests")
local cmd=SlashCmdList.FOREVERPVPCONTROL
local specific=...
local names=specific and {specific} or {"Nova","Guide","Atlas"}
local model
for _,title in ipairs(names) do
    local name="ForeverPvP_"..title
    local folder=name.."/"
    local namespace={}
    local dependency
    for line in io.lines(folder..name..".toc") do
        if line=="## Dependencies: ForeverPvP" then dependency=true end
        assert(not line:find("SavedVariables"),"The core owns all saves")
        if line:match("%.lua$") then assert(loadfile(folder..line))(name,namespace) end
    end
    local design=P.designs[#P.designs]
    assert(dependency and design.title==title)
    local nav=design.nav
    function design.nav(c,v)
        model=v
        nav(c,v)
    end
end
local baseCard=P.UI.card
local character={matches={},favorites={}}
local alt={displayName="Offline",team=0,matches={},favorites={},rank=14}
ForeverPvPDB={version=1,characters={["Player-Realm"]=character,Alt=alt},settings={}}
local tickers=0
C_Timer.NewTicker=function(delay,fn)
    if fn==P.tick then tickers=tickers+1 end
end
event("PLAYER_LOGIN")
assert(tickers==1 and P.d==character)
if specific then assert(P.design.title==specific) else assert(not P.design) end
local function press(ui,tip)
    for _,hit in ipairs(ui.pools.hits) do
        if hit.visible and hit.action and hit.tip==tip then hit.action("LeftButton"); return end
    end
    error("Control not found: "..tip)
end
local function home()
    P.openHome()
    assert(model.page==0 and P.window:IsShown())
end
-- Exercise buttons through their actual clickable rectangles, including the
-- overlapping text and artwork that share a single action.
local function click(label,button)
    local ui=P.window.ui
    for _,text in ipairs(ui.pools.text) do
        if text.visible and text.text==label then
            local x,y=text.x+text.width/2,text.y-text.height/2
            for _,hit in ipairs(ui.pools.hits) do
                if hit.visible and hit.action and hit.x<=x and x<hit.x+hit.width and hit.y>=y and y>hit.y-hit.height then
                    hit.scripts.OnClick(hit,button or "LeftButton")
                    return
                end
            end
        end
    end
    error("No action for "..label)
end
local function seen(ui,label)
    for _,text in ipairs(ui.pools.text) do
        if text.visible and text.text==label then return true end
    end
end
local function workflows(title)
    local ui=P.window.ui
    if title=="Guide" then
        click("Honor")
        click("Battle only")
        local _,high=P.analytics.bestFarm(model.s,"hour",false)
        assert(seen(ui,model.digits(high).." honor/h   •   Battle time only"))
        click("With queue")
        click("Rank points")
        click("World PvP","RightButton")
        assert(model.view.world==2)
        click("Queue guide")
        click("Arathi Basin","RightButton")
        assert(model.gear.scene=="Basin" and model.gear.tab==2)
        click("Back to Home")
        assert(model.page==0)
    elseif title=="Atlas" then
        click("Marks")
        press(ui,"Arathi Basin|nSelect destination|nRight-click for match history")
        press(ui,"Browse Arathi Basin rewards")
        assert(model.gear.scope=="maps" and model.gear.scene=="Basin")
        click("Campaign map")
        press(ui,"Arathi Basin history")
        assert(model.gear.tab==2 and model.gear.scene=="Basin")
        click("Map rewards")
        assert(model.gear.scope=="maps" and model.gear.scene=="Basin")
    elseif title=="Nova" then
        click("Older")
        assert(seen(ui,"9–12 of 12   •   Newest first"))
        click("Killing blows")
        assert(seen(ui,"1–8 of 12   •   Newest first"))
        click("Open scoreboard")
        assert(model.page==4)
        click("Back to Home")
        assert(model.page==0)
        click("Kill on Sight")
        assert(model.view.world==2)
    end
    home()
end
local maps={"Alterac Valley","Arathi Basin","Warsong Gulch","Darkspear Islands"}
local function fixture()
    for i=1,12 do
        local m={ended=time()-(12-i)*1800,map=maps[1+(i-1)%4],duration=650+i*35,wait=i*11,
            result=i%3==0 and "Loss" or "Win",events={},killingBlows=i,honorableKills=10+i,
            deaths=i%5,damageDone=i*5512,healingDone=i*337,honorGained=i*80,rp=i*25,repGained=i*12}
        character.matches[i]=m
    end
    P.rank,P.step,P.threshold,P.week,P.cap=8,4250,7200,3850,18000
    P.d.honor,P.d.rp=9730,1750
    P.analytics.changed(character.matches[12])
end

local function checkDesign(title)
    cmd("ui")
    press(P.window.ui,"Switch to "..title)
    assert(P.design.title==title and P.cfg.design==title:lower() and model.page==0)
    workflows(title)
    local s=model.s
    assert(s==P.analytics.summary(5) and #model.maps==4)
    for _,m in ipairs(model.maps) do assert(m.summary==s.byMap[m.name]) end
    for i=1,5 do model.setPeriod(i); assert(model.period==i and model.s==P.analytics.summary(i)) end
    for _,page in ipairs({1,2,3,4,6,8,9,11}) do model.show(page); assert(model.page==page) end
    for i,group in ipairs(model.groups) do
        for j=1,group.sections and #group.sections or 1 do
            model.settings(i,j)
            assert(model.page==11 and model.view.settings==group)
            if group.sections then assert(model.section==group.sections[j]) end
        end
    end
    for i=1,3 do model.world(i); assert(model.page==6 and model.view.world==i) end
    for _,scope in ipairs({"ranks","honor","sets","favorites"}) do
        model.rewards(scope); assert(model.gear.scope==scope)
    end
    for _,entry in ipairs(model.maps) do
        model.rewards("maps",entry.scene)
        assert(model.gear.scene==entry.scene)
        for tab=1,2 do model.map(entry,tab); assert(model.gear.detail and model.gear.tab==tab) end
    end
    home()
    model.match(s.matches[1])
    assert(model.page==4)
    home()
    P.window.characterButton.action()
    press(P.window.characterMenu.ui,"Horde • Offline|nSaved character data")
    assert(model.profile==alt and model.d==alt and P.d==character and model.s.n==0)
    P.window.characterButton.action()
    press(P.window.characterMenu.ui,"Alliance • Player Example|nCurrently playing")
    assert(not model.profile and model.s==s)
    for i=1,3 do
        model.edit(i)
        assert(P.layout.selected==i and P.layout.draft)
        P.layout.close(false)
    end
    for i,name in ipairs(maps) do
        P.cfg.hudWidth=i%2==0 and 320 or 600
        P.place()
        local live={map=name,duration=720,events={},killingBlows=8,honorableKills=34,deaths=1,observedDeaths=2}
        P.objectives.preview(live,name=="Darkspear Islands")
        P.objectives.previewAnnouncements(live)
        P.d.live=live
        for _,mode in ipairs({1,2,4}) do P.view=mode; P.render() end
        if title=="Nova" then
            assert(seen(P.hud.ui,"KB") and seen(P.hud.ui,"HK") and seen(P.hud.ui,"2"))
            press(P.hud.ui,"Open the match reel|nRight-click for Battle HUD settings")
            assert(model.page==0)
        elseif title=="Atlas" then
            press(P.hud.ui,"View "..name.." records and rewards")
            press(P.window.ui,"Browse "..name.." rewards")
            assert(model.gear.scene==P.objectives.scene(name))
        elseif name=="Warsong Gulch" then
            assert(seen(P.hud.ui,"Return your flag before scoring a capture."))
        end
    end
    P.cfg.hudWidth=nil
    P.place()
    P.d.live=nil
    P.summary=s.matches[1]
    P.view=3
    P.render()
    P.summary=nil
    P.render()
    assert(P.d==character and P.analytics.summary(5)==s and #character.matches==12)
    cmd("ui original")
    assert(P.UI.card==baseCard and not P.UI.font and not P.design)
    print(title.." passed")
end

for _,name in ipairs(names) do cmd("ui "..name); home(); assert(model.s.n==0) end
cmd("ui original")
fixture()
for _,name in ipairs(names) do checkDesign(name) end
if not specific then
    for _,name in ipairs({"atlas","nova","guide","atlas"}) do
        cmd("ui "..name)
        assert(P.design.key==name and model.page==0)
    end
    IsShiftKeyDown=function() return true end
    P.minimap.scripts.OnClick(P.minimap,"LeftButton")
    assert(model.page==11 and seen(P.window.ui,"Interface design"))
    IsShiftKeyDown=nil
    InCombatLockdown=function() return true end
    cmd("ui nova")
    assert(P.design.key=="atlas")
    InCombatLockdown=nil
    cmd("ui unknown")
    assert(P.design.key=="atlas" and P.cfg.design=="atlas")
end
assert(tickers==1)
