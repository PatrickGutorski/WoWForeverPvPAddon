-- luajit test-designs.lua [Atlas|Guide|Nova|Signal]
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
local names=specific and {specific} or {"Nova","Signal","Guide","Atlas"}
local model,hud,editor,teams,anchors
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
-- Exercise the visible controls as a player would, starting with the four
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
    if title=="Atlas" then
        click(1080,217) -- Battles bookmark
        click(153,277,"RightButton") -- preview second dispatch
        assert(model.page=="history")
        click(760,495) -- follow its timeline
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
    assert(model.page=="history")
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
local function checkDesign(title)
    cmd("ui "..title)
    assert(P.design.title==title and P.cfg.design==title:lower() and model.page=="home")
    inspectMatch(title)
    if title=="Signal" then checkSignal() end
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
    if title=="Signal" then click(1125,330)
    elseif title=="Guide" then click(962,283)
    elseif title=="Atlas" then click(916,202)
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
    for _,name in ipairs({"atlas","signal","nova","guide","atlas"}) do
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
