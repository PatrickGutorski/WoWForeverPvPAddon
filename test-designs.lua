-- luajit test-designs.lua [Atlas|Guide|Nova|Signal|Linear|Launcher|Epic|Director|Rival|Trophy|WarRoom|Studio|StudioDark]
local P=assert(loadfile("test.lua"))("design-tests")
-- Verify actual media references even when a design bypasses the common art helper.
local checked={}
local finish=P.UI.finish
function P.UI:finish()
    finish(self)
    local textures=self.pools.tex or {}
    for i=1,textures.used or 0 do
        local path=textures[i].texturePath
        if type(path)=="string" and not checked[path] then
            local file=path:gsub("\\","/"):match("^Interface/AddOns/(ForeverPvP.*%.tga)$")
            if file then assert(io.open(file,"rb")):close() end
            checked[path]=true
        end
    end
end
local cmd=SlashCmdList.FOREVERPVPCONTROL
local specific=...
local names=specific=="StudioDark" and {"Studio","StudioDark"} or specific and {specific} or {"Nova","Signal","Guide","Linear","Atlas","Launcher","Epic","Director","Rival","Trophy","WarRoom","Studio","StudioDark"}
local model,hud,editor,teams,anchors
for _,title in ipairs(names) do
    local name="ForeverPvP_"..title
    local folder=name.."/"
    local namespace={}
    local dependency
    for line in io.lines(folder..name..".toc") do
        if line=="## Dependencies: ForeverPvP"..(title=="StudioDark" and ", ForeverPvP_Studio" or "") then dependency=true end
        assert(not line:find("SavedVariables"),"The core owns all saves")
        if line:match("%.lua$") then assert(loadfile(folder..line))(name,namespace) end
    end
    local design=P.designs[#P.designs]
    assert(dependency and design.title==title)
end
for i=2,#P.designs do
    local design=P.designs[i]
    local draw,battle=design.draw,design.hud
    local roster,placement=design.teams,design.editor
    function design.teams(c,v) teams=v; roster(c,v) end
    function design.editor(c,v) editor=v; placement(c,v) end
    function design.draw(c,v) model=v; draw(c,v) end
    function design.hud(c,h)
        hud,anchors=h,{}
        for i,node in ipairs(h.nodes or {}) do
            local bind=node.bind
            node.bind=function(x,y,w,height)
                anchors[i]=table.concat({x,y,w,height},",")
                return bind(x,y,w,height)
            end
        end
        return battle(c,h)
    end
end
local character={matches={},favorites={}}
local alt={displayName="Offline",team=0,matches={},favorites={},rank=14}
ForeverPvPDB={version=1,characters={["Player-Realm"]=character,Alt=alt},settings={}}
local tickers=0
C_Timer.NewTicker=function(delay,fn) if fn==P.tick then tickers=tickers+1 end end
event("PLAYER_LOGIN")
assert(tickers==1 and P.d==character)
for _,f in ipairs(P.layout.frames) do
    function f:GetWidth() return self.width end
    function f:GetHeight() return self.height end
end
if specific=="StudioDark" then cmd("ui studiodark") end
if specific then assert(P.design.title==specific) else assert(not P.design) end
local function home()
    P.openHome()
    assert(model.page=="home" and P.window:IsShown())
end
local maps={"Alterac Valley","Arathi Basin","Warsong Gulch","Darkspear Islands"}
local function fixture()
    for i=1,23 do
        local m={ended=time()-(23-i)*1800,map=maps[1+(i-1)%4],duration=650+i*35,wait=i*11,
            result=i%3==0 and "Loss" or "Win",events={{at=time()-10,text="Flag returned"}},killingBlows=i,honorableKills=10+i,
            deaths=i%5,damageDone=i*5512,healingDone=i*337,honorGained=i*80,rp=i*25,repGained=i*12,
            rows={{name="Player",faction=1,healingDone=2311},{name="Rival",faction=0,damageDone=8888}},
            objectives={Captures=3},gear={[1]=123,[12]=124},items={{id=20560,count=1}}}
        character.matches[i]=m
    end
    character.encounters={{name="Rogue Example",guid="B",class="ROGUE",level=60,zone="Tanaris",at=time()-10,result="Victory"}}
    character.classToken="MAGE"
    P.rank,P.step,P.threshold,P.week,P.cap=8,4250,7200,3850,18000
    P.d.honor,P.d.rp=9730,1750
    P.analytics.changed(character.matches[23])
end
local function explore()
    home()
    for _,page in ipairs({"maps","history","gear","quests","world","settings","designs"}) do
        model.go(page)
        assert(model.page==page)
        if page=="designs" then
            assert(#model.designs==#names+1)
            P.interface.scroll(-1)
            P.interface.scroll(1)
        end
    end
    home()
end
-- Exercise the visible controls as a player would, starting with the twelve
-- different paths for inspecting the latest match.
local function click(x,y,button)
    local hits=P.window.ui.pools.hits
    local target
    for i=1,hits.used do
        local h=hits[i]
        if x>=h.x and x<h.x+h.width and y>=-h.y and y<h.height-h.y then
            assert(not target,"Ambiguous click target")
            target=h
        end
    end
    assert(target and target.action,"No action at "..x..","..y)
    target.scripts.OnClick(target,button or "LeftButton")
end
local function inspectMatch(title)
    if title=="Studio" or title=="StudioDark" then
        click(325,307) -- Latest report
        assert(model.m==character.matches[23])
        model.back()
        click(1172,607) -- Open library
        click(606,204) -- Second cover
        assert(model.m==character.matches[22])
    elseif title=="Director" then
        click(158,376)
        assert(model.m==character.matches[23])
        model.back()
        click(238,681)
        click(348,216)
        assert(model.view.frame==2)
        click(90,588)
        assert(model.m==character.matches[22])
    elseif title=="Rival" then
        click(551,443) -- latest game on profile
        assert(model.m==character.matches[23])
        model.back()
        click(319,28) -- Battles
        click(764,421) -- compare third game against the second
        assert(model.view.left==character.matches[21])
        click(964,259) -- open the left side of the comparison
        assert(model.m==character.matches[21])
    elseif title=="Trophy" then
        click(365,477) -- Latest match
        assert(model.m==character.matches[23])
        model.back()
        click(133,662) -- Bronze trophies
        click(246,354) -- First qualifying final blow
        assert(model.m==character.matches[1])
        model.back()
        click(734,354) -- Personal best
        assert(model.m==character.matches[23])
        model.back()
        click(346,37) -- Matches
        click(291,355) -- Second saved report
        assert(model.m==character.matches[22])
    elseif title=="WarRoom" then
        click(348,100) -- Arathi Basin
        assert(model.focus.scene=="Basin")
        click(492,383) -- Blacksmith
        assert(model.view.node==2)
        click(1080,585) -- latest report
        assert(model.m==character.matches[22])
        model.back()
        click(335,30) -- after action
        assert(model.page=="history")
        click(260,300) -- second report
        assert(model.m==character.matches[22])
    elseif title=="Atlas" then
        assert(P.window.width==1368 and P.window.height==750)
        for i,page in ipairs({"home","maps","history","quests","gear","world","settings","designs"}) do
            click(85,math.floor((96+(i-1)*63)*750/640))
            assert(model.page==page and P.world.search:IsShown()==(page=="gear" or page=="world"))
        end
        click(85,256) -- Battles bookmark on the left
        click(347,325,"RightButton") -- preview second dispatch
        assert(model.page=="history")
        click(1059,580) -- follow its timeline
        assert(model.m==character.matches[22])
    elseif title=="Guide" then
        click(430,126) -- weekly quest
        click(515,222)
        assert(model.page=="quests")
        model.back()
        click(538,126) -- queue comparison
        click(515,222)
        assert(model.page=="maps")
        model.back()
        click(315,126)
        click(380,68) -- History
        click(240,245) -- first scoreboard
        assert(model.m==character.matches[23])
    elseif title=="Epic" then
        click(71,457) -- Warsong Gulch quick launch
        assert(model.m==character.matches[23] and model.focus.name=="Warsong Gulch")
        for i=2,4 do
            click(302+(i-1)*181,241)
            assert(model.view.tab==i)
        end
        click(239,41)
        assert(model.page=="home")
        click(89,150)
        assert(model.page=="history")
        click(461,296) -- second library cover
        assert(model.m==character.matches[22])
    elseif title=="Launcher" then
        click(180,88) -- Last Played goes straight to the latest report
        assert(model.m==character.matches[23] and model.focus.name=="Warsong Gulch")
        for i=2,4 do
            click(95+(i-1)*143,300)
            assert(model.view.tab==i)
        end
        click(90,30)
        assert(model.page=="home")
        click(413,30) -- gallery
        click(617,248)
        assert(model.m==character.matches[22])
    elseif title=="Linear" then
        click(856,216) -- top Warsong Gulch card
        assert(model.page=="match" and model.m==character.matches[23])
        click(1132,32)
        assert(model.m==character.matches[19] and model.focus.name=="Warsong Gulch")
        model.back()
        click(1057,30) -- grouped list
        assert(model.view.mode=="List")
        click(492,205) -- second win
        assert(model.m==character.matches[22])
    elseif title=="Signal" then
        click(1124,336) -- newest chart point
        assert(model.page=="match" and model.m==character.matches[23])
        model.back()
        click(168,210) -- log
        click(362,270) -- second entry
        click(790,651)
        assert(model.m==character.matches[22])
    else
        click(637,97) -- Match reel
        click(460,245) -- middle poster
        assert(model.m==character.matches[22])
    end
    assert(model.page=="match" and #model.timeline==1 and #model.loadout==2)
    model.back()
    if title=="Linear" then assert(model.page=="home" and model.view.mode=="List")
    else assert(model.page=="history") end
    home()
end
local function checkSignal()
    local live=model.s
    local points=model.series(live,true)
    assert(#points==20 and points[1].match==character.matches[4] and points[20].match==character.matches[23])
    assert(points[20].winPct==80 and model.series(live,true)==points)
    -- Newest first in storage, oldest first on the chart. Missing data stays distinct from a measured zero.
    local sample={n=6,matches={
        {result="Win",duration=600,joinedLate=true,at=800,ended=1100,wait=60,honorGained=100,rp=0},
        {result="Loss",duration=600,honorGained=0,rp=30},
        {result="Partial",duration=600,wait=30,matchHonor=100,rp=10},
        {result="Win",duration=0,wait=80,honorGained=60,rp=45},
        {result="Loss",duration=600,joinedLate=true,wait=120,honorGained=10,rp=12},
        {result="Win",duration=600,wait=0},
    }}
    local queue,play=model.series(sample,true),model.series(sample,false)
    assert(queue[6].hour==1000 and play[6].hour==1200 and queue[6].rpHour==0 and queue[6].winPct==50)
    assert(play[5].hour==0 and play[5].rpHour==180 and not queue[5].hour and not queue[5].wait and not queue[5].rpHour)
    assert(play[4].hour==600 and not play[4].rpHour and not queue[4].hour and not queue[4].rpHour)
    assert(not play[3].hour and not play[2].hour and not play[1].hour and not play[1].wait)
    assert(play[1].winPct==100 and not sample.matches[1].hour)
    local queued=model.queued
    click(1046,241)
    assert(model.queued~=queued)
    click(1046,241)
    assert(model.queued==queued)
    for _,x in ipairs({554,753,1004,382}) do
        click(x,156)
        click(1124,336)
        assert(model.page=="match" and model.m==character.matches[23])
        model.back()
    end
    click(844,20)
    assert(model.page=="find" and P.world.search:IsShown())
    P.world.search:SetText("Arathi")
    P.interface.searchChanged()
    click(453,176)
    assert(model.page=="maps" and model.focus.name=="Arathi Basin" and not P.world.search:IsShown())
    click(360,650)
    assert(model.page=="records" and model.focus.name=="Arathi Basin")
    click(389,173)
    assert(model.page=="match" and model.m==character.matches[22])
    model.back()
    click(151,251)
    assert(model.page=="records" and not model.focus)
    for _,saved in ipairs({true,false}) do
        click(1030,21)
        assert(model.page=="characters")
        for i,p in ipairs(model.characters) do
            if not p.selected then click(524,145+56*(i-1)); break end
        end
        assert(model.page=="home" and model.offline==saved and P.d==character)
    end
    assert(model.s==live)
end
local function checkLinear()
    local s=model.s
    assert(P.design.light and model.matchCount==23)
    click(459,680) -- second page of Alterac Valley only
    assert(model.view.offsets.column1==1 and model.view.offsets.column2==0)
    click(353,219)
    assert(model.m==character.matches[5])
    model.back()
    assert(model.view.offsets.column1==1)
    P.interface.scroll(1)
    assert(model.view.offsets.column1==0)
    click(1061,32) -- list
    click(257,128)
    assert(model.view.folded[1])
    click(388,194)
    assert(model.page=="match" and model.m==character.matches[21])
    click(402,198)
    assert(model.view.tab==2)
    model.back()
    assert(model.view.folded[1])
    click(257,128)
    click(460,82) -- losses
    assert(model.result==3 and #model.matches==7)
    click(368,164)
    assert(model.m==character.matches[21])
    click(1132,32)
    assert(model.m==character.matches[18]) -- next loss, skipping wins
    model.back()
    assert(model.view.mode=="List" and model.result==3)
    click(1147,31)
    assert(model.view.mode=="Board" and model.result==3)
    click(74,76)
    local box=P.world.search
    assert(model.page=="find" and box:IsShown() and box.rgb==P.design.palette.text:lower())
    box:SetText("WG-23")
    box.scripts.OnTextChanged(box,true)
    click(333,147)
    assert(model.page=="match" and model.m==character.matches[23])
    model.back()
    assert(model.page=="find" and model.query=="WG-23")
    click(103,168)
    assert(model.page=="progress" and not box:IsShown())
    click(460,292)
    assert(model.m==character.matches[23])
    model.back()
    click(464,86)
    assert(model.page=="maps" and not model.focus)
    click(90,349)
    assert(model.focus.name=="Arathi Basin")
    click(1101,679)
    assert(model.page=="history" and model.focus.name=="Arathi Basin")
    click(72,234)
    click(1129,144)
    click(477,266)
    assert(model.enemies[1].reason==model.reasons[1])
    click(1129,144)
    click(342,546)
    assert(not model.enemies[1].reason)
    for _,saved in ipairs({true,false}) do
        click(63,701)
        assert(model.page=="characters")
        for i,p in ipairs(model.characters) do
            if not p.selected then click(423,147+56*(i-1)); break end
        end
        assert(model.page=="home" and model.offline==saved and P.d==character)
    end
    assert(model.s==s)
    cmd("export")
    assert(P.copy.heading.rgb==P.design.palette.text:lower() and P.copy.edit.rgb==P.design.palette.text:lower())
    P.copy:Hide()
end
local function checkLauncher()
    local s=model.s
    click(125,372)
    assert(model.page=="records" and not model.focus)
    click(115,502)
    assert(model.m==character.matches[23])
    model.back()
    model.back()
    click(357,429) -- second feature
    click(119,375)
    assert(model.m==character.matches[23])
    model.back()
    assert(model.view.slide==2)
    click(401,429)
    click(119,375)
    assert(model.page=="quests")
    model.back()
    click(523,83,"RightButton")
    assert(not model.maps[1].pinned and P.cfg.unpinnedMaps.Frost)
    click(706,88) -- add a favorite
    assert(model.page=="maps" and not model.focus)
    local mode=model.queued
    click(1105,160)
    assert(model.queued~=mode)
    click(1105,160)
    click(145,586)
    assert(model.maps[1].pinned and not P.cfg.unpinnedMaps.Frost)
    click(586,89)
    assert(model.focus.name=="Arathi Basin")
    click(90,398)
    assert(model.page=="match" and model.m==character.matches[22])
    click(1125,214)
    assert(model.page=="history" and model.focus.name=="Arathi Basin")
    click(739,155)
    assert(model.result==3 and #model.matches==2)
    click(324,252)
    assert(model.m==character.matches[18])
    model.back()
    assert(model.result==3)
    click(139,28)
    click(1137,195) -- recent activity
    assert(model.m==character.matches[23])
    model.back()
    click(718,28)
    click(1145,260)
    click(211,407)
    assert(model.enemies[1].reason==model.reasons[1])
    click(1145,260)
    click(94,681)
    assert(not model.enemies[1].reason)
    click(1233,87) -- wrap to Session, then back to All time
    assert(model.period==1)
    click(1093,87)
    assert(model.period==5)
    home()
    for _,offline in ipairs({true,false}) do
        click(1124,28)
        assert(model.page=="characters")
        for i,p in ipairs(model.characters) do
            if not p.selected then click(91+415*(i-1),242); break end
        end
        assert(model.page=="home" and model.offline==offline and P.d==character)
        if offline then
            click(356,428)
            click(110,375)
            assert(model.page=="maps" and not model.focus)
            click(128,327)
            click(95,393)
            assert(model.page=="gear" and model.scope=="maps")
            home()
        end
    end
    assert(model.s==s)
end
local function checkEpic()
    local s=model.s
    click(1120,276) -- select Arathi Basin without leaving Discover
    assert(model.view.pick==2 and model.page=="home")
    click(339,393)
    assert(model.page=="maps" and model.focus.name=="Arathi Basin")
    click(286,676) -- personal record
    assert(model.m==character.matches[22])
    model.back()
    click(316,386)
    assert(model.page=="history" and model.focus.name=="Arathi Basin")
    click(390,240) -- bookmark latest
    assert(character.matches[22].bookmarked)
    click(461,167)
    assert(model.view.saved)
    click(913,167) -- list
    assert(model.view.list)
    click(366,237)
    assert(model.m==character.matches[22] and model.m.bookmarked)
    click(1147,499) -- return to the exact collection and filters
    assert(model.view.saved and model.view.list and model.focus.name=="Arathi Basin")
    click(1007,237)
    assert(not character.matches[22].bookmarked)
    click(1254,169) -- reset collection
    click(739,170)
    click(290,306)
    assert(model.m==character.matches[1])
    click(1137,451)
    assert(character.matches[1].bookmarked)
    model.back()
    click(729,166)
    assert(model.view.order==3)
    click(319,314)
    assert(model.m==character.matches[23])
    model.back()
    click(1142,339) -- losses
    click(1154,541) -- Arathi
    assert(model.result==3 and model.focus.name=="Arathi Basin" and model.view.order==3)
    click(302,339)
    assert(model.m==character.matches[18])
    home()
    click(325,39)
    local box=P.world.search
    assert(model.page=="history" and box:IsShown() and box.rgb==P.design.palette.text:lower())
    box:SetText("alterac")
    box.scripts.OnTextChanged(box,true)
    click(453,162)
    click(273,283)
    assert(model.m==character.matches[1])
    click(1139,447)
    assert(not character.matches[1].bookmarked)
    click(1110,500)
    assert(model.page=="history" and model.query=="alterac" and model.view.saved)
    click(79,106)
    click(385,399)
    assert(model.page=="records" and not model.focus and not box:IsShown())
    click(268,742)
    local queued=model.queued
    click(1196,120)
    assert(queued~=model.queued)
    click(1196,120)
    click(95,632)
    click(1200,243)
    click(281,376)
    assert(model.enemies[1].reason==model.reasons[1])
    click(1200,243)
    click(297,692)
    assert(not model.enemies[1].reason)
    click(1098,41)
    assert(model.period==1)
    click(989,43)
    assert(model.period==5)
    for _,offline in ipairs({true,false}) do
        click(1212,39)
        for i,p in ipairs(model.characters) do
            if not p.selected then click(315+364*(i-1),232); break end
        end
        assert(model.offline==offline and model.page=="home" and P.d==character)
        if offline then
            click(91,389)
            assert(model.page=="maps" and model.focus.name=="Arathi Basin")
            click(1014,373)
            assert(model.page=="gear" and model.scope=="maps")
        end
    end
    assert(model.s==s)
end
local function checkDirector()
    local s=model.s
    local getZone=GetRealZoneText
    local prior=P.d.gearFilters
    P.d.gearFilters={slot=3}
    GetRealZoneText=function() return "Stormwind City" end
    P.render()
    assert(model.context.kind=="city" and model.items and P.d.gearFilters.slot==3)
    click(143,577)
    assert(model.page=="gear" and model.scope=="ranks" and P.d.gearFilters.slot==3)
    model.back()
    assert(model.context.kind=="city")
    P.d.gearFilters=prior
    local oldQueues=P.queues
    P.queues={{map="Warsong Gulch",wait=14},{map="Arathi Basin",wait=25,estimate=34,ready=true}}
    P.render()
    assert(model.context.kind=="queue" and model.context.map.scene=="Basin")
    click(145,329)
    assert(model.m==character.matches[22])
    model.back()
    for _,name in ipairs(maps) do
        local live={map=name,duration=720,events={},deaths=1,observedDeaths=2}
        P.objectives.preview(live,true)
        P.d.live=live
        home()
        assert(model.context.kind=="live" and model.context.title==name and #model.context.nodes>0)
        assert(model.context.stats[3].value=="2" and type(model.context.teams)=="function")
        for _,n in ipairs(model.context.nodes) do assert(not n.bind) end
    end
    P.d.live=nil
    P.summary=character.matches[23]
    P.view=3
    P.render()
    assert(model.context.kind=="result")
    click(351,589)
    assert(P.summary.bookmarked)
    click(351,589)
    assert(not P.summary.bookmarked)
    click(161,593)
    assert(model.page=="match" and model.m==P.summary)
    P.summary=nil
    P.queues=oldQueues
    GetRealZoneText=getZone
    P.render()
    assert(model.page=="match")
    model.back()
    assert(model.context.kind=="field" and model.s==s)
    click(230,674)
    click(340,585)
    click(800,585)
    assert(model.view.saved and character.matches[23].bookmarked)
    click(90,585)
    assert(model.m==character.matches[23])
    model.back()
    assert(model.view.saved)
    click(340,585)
    assert(not character.matches[23].bookmarked)
    click(800,585)
    assert(not model.view.saved)
    P.interface.scroll(-1)
    click(105,241)
    assert(model.page=="match" and model.m==character.matches[17])
    click(370,240)
    assert(model.view.tab==2)
    click(1033,119)
    click(1003,104)
    assert(model.focus.scene=="Frost")
    home()
    click(112,539)
    assert(model.m==character.matches[23])
    model.back()
    click(905,126)
    assert(model.page=="records" and not model.focus)
    click(95,476)
    assert(model.m==character.matches[23])
    home()
end
local function checkRival()
    click(1203,221) -- chart metric
    assert(model.view.metric==2)
    click(1206,302)
    assert(model.m==character.matches[23])
    click(685,225) -- timeline
    assert(model.view.tab==2)
    click(854,225) -- equipment
    assert(model.view.tab==3)
    model.back()
    assert(model.view.metric==2)
    click(1126,369) -- compare battles
    assert(model.view.left==character.matches[23] and model.view.right==character.matches[22])
    click(119,318,"RightButton")
    click(512,103) -- saved
    assert(model.view.saved and character.matches[22].bookmarked)
    click(314,221)
    assert(model.m==character.matches[22])
    click(962,120)
    assert(not model.m.bookmarked)
    click(1126,120)
    assert(model.view.saved)
    click(512,103)
    click(407,155) -- Arathi Basin
    assert(model.focus.name=="Arathi Basin")
    click(795,326) -- B slot on second Arathi Basin game
    assert(model.view.left==character.matches[23] and model.view.right==character.matches[18])
    click(923,247) -- A still points at Warsong Gulch
    assert(model.m==character.matches[23] and model.focus.name=="Warsong Gulch")
    model.back()
    assert(model.focus.name=="Arathi Basin")
    click(779,26) -- opponents
    assert(model.worldTab==3 and model.enemies[1].total==1)
    click(849,527)
    assert(model.enemies[1].reason==model.reasons[1])
    click(1138,464)
    assert(not model.enemies[1].reason)
    click(922,421)
    assert(model.filtered)
    click(984,99)
    assert(not model.filtered)
    home()
end
local function checkTrophy()
    local s=model.s
    local book=P.design.ui.collection(s)
    assert(book[1][1]==character.matches[1] and book[1][2]==character.matches[7])
    assert(book[2][3]==character.matches[15] and not book[2][4])
    local fragment={result="Partial",killingBlows=20,honorGained=2000}
    assert(P.design.ui.collection({matches={fragment},w=0}).earned==0)
    local blank={result="Loss",matchHonor=2000}
    assert(P.design.ui.collection({matches={blank},w=0}).earned==0)
    click(321,153) -- Focus Arathi Basin
    assert(model.view.pick==2)
    click(764,668) -- Gold trophy shelf for this map
    assert(model.page=="records" and model.focus.name=="Arathi Basin" and model.view.tier==3)
    click(954,124)
    click(126,615)
    assert(model.m==character.matches[22])
    model.back()
    model.back()
    assert(model.page=="home" and model.view.pick==2)
    click(135,475)
    assert(model.page=="maps" and model.focus.name=="Arathi Basin")
    click(361,664) -- Map trophies
    assert(model.page=="records" and model.focus.name=="Arathi Basin")
    click(527,185) -- Gold
    click(251,352) -- First qualifying match for 15 KB
    assert(model.m==character.matches[18])
    for i=2,4 do
        click(149+(i-1)*182,234)
        assert(model.view.tab==i)
    end
    model.back()
    assert(model.view.tier==3)
    click(1160,121) -- Next map
    assert(model.focus.name=="Warsong Gulch")
    click(345,36)
    local box=P.world.search
    assert(box:IsShown() and box.rgb==P.design.palette.text:lower())
    box:SetText("Arathi")
    box.scripts.OnTextChanged(box,true)
    click(259,272)
    assert(model.m==character.matches[22])
    model.back()
    assert(model.query=="Arathi")
    box:SetText("")
    box.scripts.OnTextChanged(box,true)
    click(675,270)
    assert(character.matches[23].bookmarked)
    click(218,189)
    click(345,275)
    assert(model.m==character.matches[23] and model.m.bookmarked)
    click(1270,124)
    click(930,123)
    assert(model.page=="history" and model.view.group==2 and not character.matches[23].bookmarked)
    click(332,190)
    click(342,274)
    assert(book.reports[model.m])
    model.back()
    click(98,189)
    click(742,341) -- Preview the second report
    assert(model.view.preview==character.matches[22])
    click(932,675)
    assert(model.m==character.matches[22])
    model.back()
    click(885,186) -- Losses
    click(539,191)
    click(539,191)
    assert(model.focus.name=="Arathi Basin" and model.result==3)
    click(233,270)
    assert(model.m==character.matches[18])
    home()
    click(590,142)
    click(129,471)
    assert(model.page=="quests")
    click(720,37)
    assert(model.page=="world")
    click(1188,265)
    click(240,311)
    assert(model.enemies[1].reason==model.reasons[1])
    click(1188,265)
    click(164,663)
    assert(not model.enemies[1].reason)
    click(986,38)
    assert(model.period==1)
    click(869,38)
    assert(model.period==5)
    for _,offline in ipairs({true,false}) do
        click(1094,39)
        for i,p in ipairs(model.characters) do
            if not p.selected then click(215+(i-1)*312,219); break end
        end
        assert(model.page=="home" and model.offline==offline and P.d==character)
        if offline then
            click(114,482)
            assert(model.page=="records" and P.design.ui.collection(model.s).earned==0)
            click(1153,677)
            assert(model.page=="quests")
        end
    end
    assert(model.s==s)
end
local function checkWarRoom()
    P.queues={{map="Arathi Basin",wait=20,estimate=72}}
    home()
    assert(model.context.kind=="queue" and model.context.map.scene=="Basin")
    P.queues={}
    P.summary=character.matches[11]
    home()
    click(1080,585)
    assert(model.m==P.summary)
    P.summary=nil
    for _,offline in ipairs({true,false}) do
        home()
        click(1103,28)
        assert(model.page=="characters")
        for i,c in ipairs(model.characters) do if not c.selected then click(144+430*(i-1),203); break end end
        assert(model.offline==offline and model.page=="home")
    end
    for i,name in ipairs(maps) do
        local live={map=name,duration=720,events={{at=time()-10,text="Blacksmith captured"},{at=time()-12,text="Blacksmith attacked"}}}
        P.objectives.preview(live,true)
        P.d.live=live
        home()
        assert(model.context.map.scene==model.maps[i].scene and model.context.kind=="live")
        for _,node in ipairs(model.context.nodes) do assert(not node.bind) end
        for j,p in ipairs(P.design.charts[model.context.map.scene]) do
            click(20+math.floor(p[1]*.944),146+math.floor(p[2]*1.028))
            assert(model.view.node==j)
        end
        if i==2 then
            click(492,383)
            click(1057,414)
            assert(model.view.dispatch==2)
            click(492,383,"RightButton")
            assert(model.page=="history" and model.focus.scene=="Basin")
        end
        P.d.live=nil
        model.records(model.maps[i])
        click(270,418)
        assert(model.m==model.maps[i].bests[1].match)
        for tab=1,4 do click(124+233*(tab-1),161); assert(model.view.tab==tab) end
        click(1088,537)
        assert(model.m.bookmarked)
        click(1088,537)
        assert(not model.m.bookmarked)
    end
    home()
    click(325,30)
    click(919,230)
    click(560,155)
    assert(model.view.pinned and character.matches[23].bookmarked)
    click(254,225)
    assert(model.m==character.matches[23])
    model.back()
    click(919,230)
    assert(not character.matches[23].bookmarked)
    click(814,30)
    click(1160,210)
    click(221,275)
    assert(model.enemies[1].reason==model.reasons[1])
    click(1160,210)
    click(125,625)
    assert(not model.enemies[1].reason)
    home()
end
local function checkStudio()
    local s=model.s
    local getZone,queues,prior=GetRealZoneText,P.queues,character.gearFilters
    click(570,474) -- Spotlight Arathi Basin
    assert(model.view.pick==2)
    click(505,311)
    assert(model.m==character.matches[22])
    model.back()
    assert(model.view.pick==2)
    click(94,425,"RightButton") -- Quick Launch map details
    assert(model.page=="maps" and model.focus.scene=="Basin")
    click(346,335)
    assert(model.page=="gear" and model.scope=="maps")
    home()
    click(95,423) -- Latest report
    assert(model.m==character.matches[22])
    model.back()
    click(1285,650)
    assert(character.matches[23].bookmarked)
    click(82,163)
    assert(model.page=="history" and model.view.saved)
    click(298,239)
    assert(model.m==character.matches[23] and #model.view.sequence==1)
    click(1260,121)
    assert(not character.matches[23].bookmarked)
    model.back()
    assert(model.view.saved)
    click(61,131) -- All matches
    assert(not model.view.saved)
    click(435,101) -- Board, grouped by battleground
    assert(model.view.mode==3)
    click(805,266)
    assert(model.m==character.matches[23] and #model.view.sequence==6)
    click(459,234)
    click(956,236)
    assert(model.m==character.matches[19] and model.view.tab==2)
    click(644,238)
    assert(model.view.tab==3)
    model.back()
    assert(model.view.mode==3)
    P.interface.scroll(-1)
    click(804,264)
    assert(model.m==character.matches[7])
    model.back()
    P.interface.scroll(1)
    click(875,99)
    assert(model.focus.scene=="Frost") -- Single-map board groups by outcome
    click(313,246)
    assert(model.m.map=="Alterac Valley" and model.m.result=="Win")
    model.back()
    click(1211,98)
    assert(not model.focus and model.view.mode==3)
    local box=P.world.search
    box:SetText("WG-23")
    P.interface.searchChanged()
    click(351,100)
    click(307,204)
    assert(#model.view.sequence==1 and model.m==character.matches[23])
    model.back()
    assert(model.view.mode==2 and model.query=="WG-23")
    click(263,101)
    click(332,263)
    assert(model.m==character.matches[23])
    model.back()
    click(1245,106)
    click(1046,96) -- Oldest first
    click(304,266)
    assert(model.m==character.matches[1] and s.matches[1]==character.matches[23])
    model.back()
    click(1058,94)
    click(1058,94)
    click(689,96) -- Losses ordered by honor
    click(321,260)
    assert(model.m==character.matches[21])
    home()
    -- A selected poster yields to changes in activity. The gear preview
    -- is temporary and the ordinary rewards browser retains saved filters.
    click(575,490)
    character.gearFilters={slot=3}
    GetRealZoneText=function() return "Stormwind City" end
    P.render()
    assert(model.context.kind=="city" and model.items and not model.view.pick)
    click(318,310)
    assert(model.page=="gear" and model.scope=="ranks" and character.gearFilters.slot==3)
    model.back()
    character.gearFilters=prior
    P.queues={{map="Warsong Gulch",wait=12},{map="Arathi Basin",wait=33,ready=true}}
    P.render()
    assert(model.context.kind=="queue" and model.context.map.scene=="Basin")
    click(365,307)
    assert(model.m==character.matches[22])
    P.queues={}
    P.render()
    assert(model.page=="match" and model.m==character.matches[22])
    model.back()
    for i,name in ipairs(maps) do
        local live={map=name,duration=720,events={},deaths=1,observedDeaths=2}
        P.objectives.preview(live,true)
        P.d.live=live
        home()
        assert(model.context.kind=="live" and model.context.stats[3].value=="2")
        assert(model.context.map.scene==model.maps[i].scene and #model.context.nodes>0)
        for _,n in ipairs(model.context.nodes) do assert(not n.bind) end
    end
    P.d.live=nil
    P.summary=character.matches[23]
    P.view=3
    P.render()
    assert(model.context.kind=="result")
    click(492,312)
    assert(P.summary.bookmarked)
    click(492,312)
    assert(not P.summary.bookmarked)
    click(315,311)
    assert(model.m==P.summary)
    P.summary=nil
    P.queues,GetRealZoneText=queues,getZone
    home()
    click(86,277)
    click(1031,358)
    assert(model.enemies[1].reason==model.reasons[1])
    click(1062,633)
    assert(not model.enemies[1].reason)
    home()
    assert(model.s==s and model.context.kind=="field")
end
local function checkDesign(title)
    cmd("ui "..title)
    assert(P.design.title==title and P.cfg.design==title:lower() and model.page=="home")
    if title=="StudioDark" then
        assert(P.UI.font==nil and P.UI.palette.shade)
        assert(P.window.ui.pools.text[1].fontPath==(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"))
    end
    inspectMatch(title)
    if title=="Signal" then checkSignal()
    elseif title=="Linear" then checkLinear()
    elseif title=="Launcher" then checkLauncher()
    elseif title=="Epic" then checkEpic()
    elseif title=="Director" then checkDirector()
    elseif title=="Rival" then checkRival()
    elseif title=="Trophy" then checkTrophy()
    elseif title=="WarRoom" then checkWarRoom()
    elseif title=="Studio" or title=="StudioDark" then checkStudio() end
    local s=model.s
    assert(s==P.analytics.summary(5) and #model.maps==4)
    for _,m in ipairs(model.maps) do
        assert(m.summary==s.byMap[m.name] and m.summary.objectives.Captures==3*m.summary.n)
        assert(m.bests[1].match==m.summary.matches[1])
    end
    for i=1,5 do model.setPeriod(i); assert(model.period==i and model.s==P.analytics.summary(i)) end
    explore()
    for i=1,8 do
        model.settings(i)
        assert(model.group==i and #model.options>0)
        P.interface.scroll(-1)
    end
    model.world(1)
    model.enemies[1].mark(model.reasons[1])
    model.world(2)
    assert(model.enemies[1].reason==model.reasons[1])
    model.enemies[1].mark(nil)
    model.world(3)
    model.enemies[1].encounters()
    assert(model.filtered and model.enemies[1].result=="Victory")
    for _,scope in ipairs({"ranks","honor","sets"}) do
        model.rewards(scope)
        assert(#model.items>0,scope)
    end
    model.rewards("ranks")
    local item=model.items[1]
    if title=="Studio" or title=="StudioDark" then click(1270,238)
    elseif title=="Director" then click(1162,262)
    elseif title=="Rival" then click(1198,254)
    elseif title=="WarRoom" then click(922,238)
    elseif title=="Trophy" then click(1244,274)
    elseif title=="Linear" then click(1181,349)
    elseif title=="Epic" then click(981,292)
    elseif title=="Launcher" then click(722,268)
    elseif title=="Signal" then click(1125,330)
    elseif title=="Guide" then click(962,283)
    elseif title=="Atlas" then click(1241,237)
    else click(335,245,"RightButton") end
    assert(model.items[1].saved)
    model.rewards("favorites")
    assert(#model.items==1 and model.items[1].id==item.id)
    model.items[1].favorite()
    assert(#model.items==0)
    model.rewards("honor")
    P.world.search:SetText(tostring(model.items[1].id))
    P.interface.searchChanged()
    assert(#model.items==1)
    P.world.search:SetText("no such item")
    P.interface.searchChanged()
    assert(#model.items==0)
    model.resetFilters()
    assert(#model.items>0)
    for _,entry in ipairs(model.maps) do
        model.rewards("maps",entry)
        assert(#model.items>0,entry.name)
        for i=1,#model.filters do
            model.filters[i].change("LeftButton")
            model.filters[i].change("RightButton")
        end
        model.map(entry)
        assert(model.focus.scene==entry.scene)
        model.history(entry)
        model.setResult(2); model.setResult(1)
        assert(#model.matches==entry.summary.n)
    end
    home()
    model.match(s.matches[1])
    assert(model.page=="match" and #model.roster==2)
    model.setTeam(2)
    assert(#model.roster==1 and model.roster[1].name=="Player")
    model.back()
    assert(model.page=="home")
    for _,p in ipairs(model.characters) do if not p.selected then p.choose(); break end end
    assert(model.offline and P.d==character and model.s.n==0)
    for _,p in ipairs(model.characters) do if not p.selected then p.choose(); break end end
    assert(not model.offline and model.s==s)
    for i=1,3 do
        model.edit(i)
        assert(P.layout.selected==i and P.layout.draft)
        assert(editor.selected==i and editor.w==P.layout.window.width)
        local before=editor.map
        editor.nextMap("LeftButton")
        assert(editor.map~=before)
        editor.nextState("RightButton")
        editor.toggleGrid()
        if i==1 then
            for map=1,4 do
                for state=1,16 do editor.nextState("LeftButton") end
                editor.nextMap("LeftButton")
            end
        end
        if i==1 then
            local width=editor.fields[#editor.fields]
            width.edit(35,25,90,30)
            P.layout.input:SetText("550")
            P.layout.input.scripts.OnEnterPressed()
            assert(P.layout.draft.hudWidth==550 and P.cfg.hudWidth~=550)
            editor.fields[#editor.fields].change("RightButton")
            assert(P.layout.draft.hudWidth==549)
        else
            for n=1,3 do editor.fields[1].change("LeftButton") end
        end
        editor.reset()
        editor.cancel()
        assert(not P.layout.draft)
    end
    for i,name in ipairs(maps) do
        P.cfg.hudWidth=i%2==0 and 320 or 600
        P.place()
        local live={map=name,duration=720,events={},killingBlows=8,honorableKills=34,deaths=1,observedDeaths=2}
        P.objectives.preview(live,name=="Darkspear Islands")
        P.objectives.previewAnnouncements(live)
        P.d.live=live
        for _,mode in ipairs({1,4,2}) do P.view=mode; P.render() end
        assert(hud.kind=="live" and #hud.nodes>0 and hud.stats[3].value=="2")
        assert(#anchors==#hud.nodes)
        local before=table.concat(anchors,"/")
        for _,n in ipairs(live.nodes) do
            n.ends,n.span,n.state,n.side=nil,nil,"Controlled","Horde"
        end
        live.bars=nil
        P.render()
        assert(table.concat(anchors,"/")==before,"Callout buttons moved on an ownership change")
        P.teamMatch,P.teamRows=live,{}
        for j=1,80 do
            P.teamRows[j]={side=j%2,name="Player"..j,class=j%3==0 and "MAGE" or "ROGUE",rank=j%14}
        end
        hud.teams()
        if teams.compact then teams.toggle() end
        assert(teams.sides[1].total==40 and #teams.sides[2].rows==42)
        teams.sides[1].rows[1].toggle()
        assert(teams.sides[1].rows[1].folded)
        teams.foldAll(true)
        assert(#teams.sides[1].rows==2)
        teams.foldAll(false)
        teams.toggle()
        assert(teams.compact and P.teams.width==P.design.compactWidth)
        teams.classes[3].choose()
        assert(not teams.compact and teams.classes[3].selected and #teams.sides[1].rows<42)
        teams.classes[3].choose()
        teams.close()
        P.teamMatch,P.teamRows=nil,nil
    end
    P.cfg.hudWidth=nil
    P.place()
    P.d.live=nil
    P.summary=s.matches[1]
    P.view=3
    P.render()
    assert(hud.kind=="result")
    P.summary=nil
    P.render()
    assert(hud.kind=="idle" and P.d==character and P.analytics.summary(5)==s and #character.matches==23)
    cmd("ui original")
    assert(not P.UI.font and not P.design and P.window.width==1196)
    cmd("gear")
    cmd("settings")
    cmd("edit")
    assert(P.layout.draft and P.layout.window.width==390)
    P.layout.close(false)
    print(title.." passed")
end

for _,name in ipairs(names) do cmd("ui "..name); explore(); assert(model.s.n==0) end
cmd("ui original")
fixture()
for _,name in ipairs(names) do checkDesign(name) end
if not specific then
    local native=P.world.search
    cmd("ui")
    click(548,595) -- Fourth row stays inside the original settings window
    assert(P.design.key=="warroom")
    cmd("ui original")
    cmd("ui")
    click(794,533)
    assert(P.design.key=="studio")
    cmd("ui original")
    cmd("ui")
    click(799,471) -- Linear on the second row in the original chooser
    assert(P.design.key=="linear" and P.world.search~=native)
    cmd("ui original")
    assert(P.world.search==native)
    for _,name in ipairs({"atlas","signal","linear","director","epic","rival","trophy","warroom","studio","studiodark","launcher","nova","guide","atlas"}) do
        cmd("ui "..name)
        assert(P.design.key==name and model.page=="home")
    end
    IsShiftKeyDown=function() return true end
    P.minimap.scripts.OnClick(P.minimap,"LeftButton")
    assert(model.page=="designs")
    IsShiftKeyDown=nil
    InCombatLockdown=function() return true end
    cmd("ui nova")
    assert(P.design.key=="atlas")
    InCombatLockdown=nil
    cmd("ui unknown")
    assert(P.design.key=="atlas" and P.cfg.design=="atlas")
end
assert(tickers==1)
