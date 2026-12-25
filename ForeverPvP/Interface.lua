local _,P=...
local I={}
P.interface=I
local W,A,L=P.world,P.analytics,P.layout
local read,fmt=P.read,string.format
-- One session owns the navigation state, independent of any renderer. The
-- back stack keeps filters, selection and scroll offsets, never drawn regions.
local stack,screen,wheel={}, {page="home",pages={}}
local function clearSearch()
    local box=W.search
    box:ClearFocus()
    box:Hide()
    box:SetText(screen.query or "")
end
function I.reset()
    W.selectSearch()
    stack,screen,wheel={},{page="home",pages={}},nil
    clearSearch()
end
local function route(page,data)
    if page=="home" then stack={}
    elseif page~=screen.page then
        if #stack>=16 then table.remove(stack,1) end
        stack[#stack+1]=screen
    end
    screen=data or {}
    screen.page,screen.pages=page,{}
    clearSearch()
end
function I.external(page,tab,guid)
    if page==6 then route("world",{tab=tab,guid=guid})
    elseif page==8 then route("gear")
    elseif page==11 then route("settings",{group=tab})
    elseif page==12 then route("designs")
    elseif page==0 then route("home") end
end
local function go(page,data)
    route(page,data)
    P.refresh()
end
local function redraw()
    screen.pages={}
    P.refresh()
end
I.periodChanged=redraw
local function back()
    screen=table.remove(stack) or {page="home",pages={}}
    clearSearch()
    P.refresh()
end
function I.scroll(delta)
    if wheel then wheel(delta) end
end
local function slice(key,rows,capacity)
    local start=screen.pages[key] or 1
    if start>#rows then start=1 end
    local last=math.min(#rows,start+capacity-1)
    local function turn(first)
        return function() screen.pages[key]=first; P.refresh() end
    end
    local prev=start>1 and turn(math.max(1,start-capacity))
    local nextPage=last<#rows and turn(last+1)
    wheel=function(delta)
        if delta>0 then
            if prev then prev() end
        elseif nextPage then nextPage() end
    end
    return start,last,prev or nil,nextPage or nil
end
function I.searchChanged()
    screen.query=W.search:GetText() or ""
    redraw()
end
local searchVisible
local prompts={}
local function search(x,y,w,h,hint)
    local box=W.search
    searchVisible=true
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT",P.window.body,"TOPLEFT",x+5,-y)
    box:SetSize(w-10,h)
    local prompt=prompts[box]
    if not prompt then
        prompt=box:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        prompts[box]=prompt
        prompt:SetPoint("LEFT",6,0)
        if P.design.light then prompt:SetTextColor(P.UI.rgb("dim"))
        else prompt:SetTextColor(.75,.78,.79) end
        box:SetScript("OnEditFocusGained",function() prompt:Hide() end)
        box:SetScript("OnEditFocusLost",function()
            if P.design and box:GetText()=="" then prompt:Show() end
        end)
    end
    prompt:SetText(hint or screen.page=="gear" and "Search by item or ID" or "Search by player")
    if box:GetText()=="" and not box:HasFocus() then prompt:Show() else prompt:Hide() end
    box:Show()
end
local function contains(text)
    return not screen.query or screen.query=="" or text:lower():find(screen.query:lower(),1,true)
end

local names={"Final blows","Honor kills","Damage","Healing","Honor"}
local function records(v,s)
    local result={}
    for i,key in ipairs(A.records) do
        local m=s.best[key]
        local value=m and (key=="honorGained" and v.honorText(m) or v.digits(A.stat(m,key))) or "—"
        result[i]={label=names[i],value=value,match=m}
    end
    return result
end
local function objectiveText(t)
    local list={}
    for k,n in pairs(t or {}) do list[#list+1]=k.."  "..n end
    table.sort(list)
    return #list>0 and table.concat(list,"   •   ") or "No objectives recorded"
end
local function maps(v)
    v.games,v.wins,v.losses,v.rate,v.lifetime=v.record(v.s,"All")
    local s=v.s
    v.bests=records(v,s)
    local ratio=s.d>0 and fmt("%.2f",s.k/s.d) or "—"
    v.performanceTip=s.played.." complete scoreboards|n"..v.digits(s.k).." final blows • "..v.digits(s.hk)
        .." honorable kills • "..v.digits(s.d).." deaths|n"..ratio.." final blows per death|n"
        ..s.timed.." battles with timed honor • "..s.rpN.." with timed RP|n"
        ..v.digits(s.repGained).." reputation earned"

    v.series=A.series
    v.queued=P.cfg.farmQueue~=false
    v.toggleQueue=function() P.cfg.farmQueue=not v.queued; P.refresh() end
    local function best(key)
        local winner,rate,ties=A.bestFarm(v.s,key,v.queued)
        return winner and ((ties>1 and ties.." maps tied" or winner).."  •  "..v.digits(rate).."/h") or "No recorded pace"
    end
    v.bestHonor,v.bestRP=best("hour"),best("rpHour")
    for _,map in ipairs(v.maps) do
        local a=map.summary
        map.queue=v.clock(a.q>0 and a.wait/a.q)
        local pace=v.queued and a.farm or a
        map.rates={hour=pace.hour,rpHour=pace.rpHour,honorN=pace.honorN or pace.timed,rpN=pace.rpN}
        if map.scene==screen.scene then v.focus=map end
        map.bests=records(v,a)
        if P.design.mapFavorites then
            local scene=map.scene
            map.pinned=not (P.cfg.unpinnedMaps and P.cfg.unpinnedMaps[scene])
            map.togglePin=function()
                P.cfg.unpinnedMaps=P.cfg.unpinnedMaps or {}
                P.cfg.unpinnedMaps[scene]=map.pinned or nil
                P.refresh()
            end
        end
        map.objectives=objectiveText(a.objectives)
    end
    v.records=function(entry,view) go("records",{scene=entry and entry.scene,view=view}) end
    v.map=function(entry) go("maps",{scene=entry and entry.scene}) end
    v.history=function(entry,view)
        local prev=stack[#stack]
        local scene=entry and entry.scene
        if screen.page=="match" and prev and prev.page=="history" and prev.scene==scene and not view then return back() end
        go("history",{scene=scene,view=view})
    end
    v.match=function(m,entry,view)
        go("match",{m=m,scene=entry and entry.scene or screen.scene,result=screen.result,view=view})
    end
    v.rewards=function(scope,entry,ready)
        local g={scope=scope,scene=entry and entry.scene,tier=0}
        if ready==true then g.afford,g.unlocked,g.transient=true,true,true end
        go("gear",{gear=g})
    end
    v.results,v.result={"All","Wins","Losses"},screen.result or 1
    v.setResult=function(i) screen.result=i; redraw() end
    v.filterMap=function(entry) screen.scene=entry and entry.scene; redraw() end
    -- Keep a bookmark on the saved report itself, so no second copy of the
    -- roster or separate index needs to be maintained across characters.
    v.toggleBookmark=function(m)
        m.bookmarked=not m.bookmarked or nil
        P.refresh()
    end
    v.matches=(v.focus and v.focus.summary or v.s).matches
    if v.result>1 then
        local subset={}
        for _,m in ipairs(v.matches) do
            if m.result==(v.result==2 and "Win" or "Loss") then subset[#subset+1]=m end
        end
        v.matches=subset
    end
end
local function match(v)
    local m=screen.m or v.s.matches[1]
    v.m=m
    v.teams,v.team={"Both","Alliance","Horde"},screen.team or 1
    v.setTeam=function(i) screen.team=i; redraw() end
    v.roster,v.timeline,v.loadout={},{},{}
    if not m then return end
    local function rate(n)
        return n and m.duration and m.duration>0 and v.digits(math.floor(n*60/m.duration)) or "—"
    end
    for _,r in ipairs(m.rows or {}) do
        if v.team==1 or r.faction==3-v.team then
            v.roster[#v.roster+1]=setmetatable({name=r.name or "Unknown",
                tip=(r.name or "Player").." • Per match minute|n"..rate(r.damageDone).." damage, "..rate(r.healingDone).." healing"},{__index=r})
        end
    end
    local start=m.duration and m.ended-m.duration
    for i,e in ipairs(m.events or {}) do
        local when=e.at and (start and e.at>=start and v.clock(e.at-start) or date("%H:%M:%S",e.at)) or "—"
        v.timeline[i]={when=when,text=e.text or ""}
    end
    for _,i in ipairs({1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18,4,19}) do
        local item=m.links and m.links[i] or m.gear and m.gear[i]
        if item then v.loadout[#v.loadout+1]=item end
    end
    local tips={m.map.." • "..v.stamp(m.ended),v.clock(m.duration).." elapsed • "..v.clock(m.wait).." queue",
        A.honorTip(m),v.digits(m.rp).." RP • "..v.digits(m.repGained).." reputation",objectiveText(m.objectives)}
    if m.level then tips[#tips+1]="Level "..m.level end
    if m.joinedLate then tips[#tips+1]="Late join • "..v.clock(A.playTime(m)).." played" end
    for _,r in ipairs(m.items or {}) do
        tips[#tips+1]=(read(C_Item and C_Item.GetItemInfo or GetItemInfo,r.id) or "Item #"..r.id).." × "..r.count
    end
    for id,n in pairs(m.rewards or {}) do
        local data=read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo,id)
        tips[#tips+1]=(data and read(function() return data.name end) or "Currency "..id).."  "..n
    end
    for _,p in ipairs(m.markers or {}) do tips[#tips+1]=p.name.."  "..(p.state or "") end
    v.matchTip=table.concat(tips,"|n")
end

local function world(v)
    local d,tab=v.d,screen.tab or 1
    local list,rows=W.list(d),{}
    v.worldTab,v.enemies,v.filtered=tab,rows,screen.guid~=nil
    v.reasons=W.reasons
    local function add(e,r)
        if not e.name or not e.guid or not contains(e.name) then return end
        local saved=list[e.guid]
        local zone=e.zone or "—"
        if e.subzone and e.subzone~=zone then zone=zone.." • "..e.subzone end
        if e.x and e.y then zone=zone..fmt(" (%.1f, %.1f)",100*e.x,100*e.y) end
        rows[#rows+1]={name=e.name,guid=e.guid,identity="Level "..W.level(e).."   "..(e.class or ""),
            color=W.color(e),zone=zone,when=v.stamp(e.at),
            result=e.result or "—",reason=saved and saved.reason,at=e.at,
            total=r and r.total,wins=r and r.wins,deaths=r and r.deaths,
            tip=W.identity(e).."|n"..(e.guild and e.guild.."|n" or "")..zone..(e.spell and "|nKilling spell • "..e.spell or ""),
            encounters=function() go("world",{tab=1,guid=e.guid}) end,
            mark=function(reason) W.mark(d,e,reason); P.refresh(); P.render() end}
    end
    if tab==1 then
        local log=d.encounters or {}
        for i=#log,1,-1 do
            if not screen.guid or log[i].guid==screen.guid then add(log[i]) end
        end
    elseif tab==2 then
        for _,e in pairs(list) do add(e) end
        table.sort(rows,function(a,b) return a.at>b.at end)
    else
        for _,r in ipairs(W.rivals(d)) do add(r.last,r) end
    end
end

local groups={
    {title="Battle HUD",icon="BattleHUD"},{title="Battle Alerts",icon="BattleAlerts"},
    {title="Ping sounds",icon="Chat"},{title="Threat Tracker",icon="ThreatTracker"},
    {title="Tracking",icon="Players"},{title="Enemy alerts",icon="Battle"},
    {title="Equipment",icon="Gear"},{title="Tools",icon="Settings"},
}
local function cycle(index,count,button)
    return 1+(index-1+(button=="RightButton" and -1 or 1))%count
end
local function options(v)
    local cfg,rows,i=P.cfg,{},v.group
    v.options=rows
    local function add(label,detail,value,change,on,play)
        rows[#rows+1]={label=label,detail=detail,value=value,on=on,play=play,
            change=change and function(button)
                change(button)
                if P.window:IsShown() then P.refresh() end
                P.render()
            end}
    end
    local function toggle(label,detail,on,change)
        add(label,detail,on and "On" or "Off",change,not not on)
    end
    local function switch(key,label,detail,default)
        local on=cfg[key]
        if on==nil then on=default end
        toggle(label,detail,on,function()
            cfg[key]=not on
            if key=="itemIndicators" then P.itemIndicators.refresh() end
        end)
    end
    local panel=({1,2,nil,3})[i]
    if panel then
        local enabled=({not cfg.hidden,cfg.showAnnouncements~=false,cfg.nearby~=false})[panel]
        toggle("Enable "..groups[i].title,"Keep the area settings below when disabled.",enabled,function()
            if panel==1 then cfg.hidden=enabled
            elseif panel==2 then cfg.showAnnouncements=not enabled
            else cfg.nearby=not enabled end
        end)
        for _,area in ipairs(L.areas) do
            local id=area[1]
            toggle(area[2],id==L.area() and "Visibility in your current area." or "Visibility when enabled.",
                L.enabled(panel,id),function() L.toggleArea(cfg,panel,id) end)
        end
    end
    if i==1 then
        switch("showReputation","Reputation bar","Show faction progress and reputation earned.")
        switch("hideExalted","Hide Exalted","Hide progress at maximum standing.",true)
        for _,entry in ipairs(v.maps) do
            local scene=entry.scene
            local on=cfg.reputationMaps[scene]~=false
            toggle(entry.name.." rep","Track reputation on this map.",on,function() cfg.reputationMaps[scene]=not on end)
        end
        for _,entry in ipairs(v.maps) do
            local mode=L.viewFor(entry.name)
            add(entry.name,"Cycle the HUD view for this map.",L.views[mode],function()
                local nextMode=L.nextView(mode)
                L.rememberView(entry.name,nextMode)
                if P.d.live and P.objectives.scene(P.d.live.map)==entry.scene
                    and not (P.objectives.callsActive() and read(InCombatLockdown)) then P.view=nextMode end
            end)
        end
    elseif i==2 then
        switch("ringHover","Open wheel on hover","Hover for half a second, or instantly in combat.")
        switch("wheelMouseOnly","Mouse-only wheel","Keep 1–5 and C free outside combat.")
        switch("alertHideEmpty","Hide when empty","Hide the panel until the next report.")
        switch("buffReminder","Announce missing buffs","Post once, ten seconds before a battleground starts.")
        add("Alert placement","Choose inline, attached or separate in the editor.","Edit",function() L.open(2) end)
    elseif i==3 then
        switch("playerPing","Player calls","Ping for player reports.")
        switch("gamePing","Game objective updates","Ping for assaults, defenses and captures.")
        toggle("Ping sound","Mute or restore battle alerts.",not P.announcementsMuted(),P.toggleAnnouncementAudio)
        add("Ping volume","Left or right click to change volume.",(cfg.pingVolume or 100).."%",function(button)
            cfg.pingVolume=((cfg.pingVolume or 100)+(button=="RightButton" and -25 or 25))%125
        end)
        add("Play ping","Preview the current volume.","Play",P.playPingSample)
    elseif i==4 then
        add("Visible rows","Limit the number of nearby enemies.",tostring(cfg.worldRows or 8),function(button)
            cfg.worldRows=4+((cfg.worldRows or 8)-4+(button=="RightButton" and -2 or 2))%8
        end)
        switch("onlyKos","Kill on Sight only","Only list marked opponents.")
        switch("worldHideEmpty","Hide when empty","Hide until enemies are detected.")
    elseif i==5 or i==6 then
        for _,o in ipairs(W.settings(i==5 and "Tracking" or "Enemy alerts")) do
            local on
            if o[4]=="On" or o[4]=="Off" then on=o[4]=="On" end
            add(o[2],o[3],o[4],o[5],on,o[6] and function() W.play(o[6]) end)
        end
    elseif i==7 then
        switch("showGain","Item upgrades","Compare item levels against equipped gear.",true)
        switch("showShort","Currency shortages","Show missing honor and marks.",true)
        switch("remember","Remember filters","Keep gear filters per character.",true)
        switch("itemIndicators","PvP item indicators","Show tooltips, stars and spec icons in bags and at vendors.",true)
    else
        add("Match export","Copy all matches as CSV.","Export",function() v.run("export") end)
        add("New session","Reset counters and keep match history.","Start",P.startSession)
        add("Diagnostics",#P.unavailable.." unavailable events. Copy recent performance data.","Report",v.diagnostics)
        add("Threat diagnostics","Print nearby enemy detection details.","Print",W.diagnose)
        add("Test battle alert","Simulate an incoming report.","Test",function() v.run("testalert") end)
        add("Minimap icon","Return the helmet to its default position.","Reset",P.resetMinimap)
        add("Interface","Try another installed design.","Choose",function() go("designs") end)
    end
end

local function gearView(v,preview)
    local g=preview or screen.gear or {scope="ranks"}
    if g.scope=="maps" and not g.scene then g.scene,g.tier=v.maps[1].scene,0 end
    if not preview then screen.gear=g end
    v.scope=g.scope
    local catalog=I.catalog
    local book=catalog.open(g)
    local G=catalog.logic
    local favorites,saved={},{}
    for _,id in ipairs(v.d.favorites or {}) do
        if book.byID[id] and not saved[id] then
            saved[id]=true
            favorites[#favorites+1]=book.byID[id]
        end
    end
    local totals=P.rewards.favoriteTotals(v.d,favorites)
    v.favoriteCost=#favorites.." saved   •   "..v.digits(totals.honor).." honor   •   "..totals.marks.." marks"
    if totals.unknown>0 then v.favoriteCost=v.favoriteCost.."   •   "..totals.unknown.." unpriced" end
    local function need(title,n,balance)
        local gap=n==0 and 0 or balance and math.max(0,n-balance)
        return title.."   "..v.digits(n).."  ("..v.digits(gap).." missing)"
    end
    local costs={need("Honor",totals.honor,v.honor)}
    local currency={}
    for _,map in ipairs(v.maps) do
        currency[map.id]=map
        costs[#costs+1]=need(map.name,totals.byMark[map.id] or 0,map.marks)
    end
    if totals.unknown>0 then costs[#costs+1]=totals.unknown.." unpriced • known costs only" end
    v.favoriteTip=table.concat(costs,"|n")
    v.filters={}
    local function filter(label,value,change)
        v.filters[#v.filters+1]={label=label,value=value,tip=label.." • "..value.."|nClick for next, right-click for previous",
            change=function(button) change(button); redraw() end}
    end
    local sources={"ranks","honor","sets","favorites"}
    local labels={"Rank gear","Honor gear","Epic sets","Favorites"}
    local source=1
    for i,scope in ipairs(sources) do if scope==g.scope then source=i end end
    for i,entry in ipairs(v.maps) do
        labels[i+4]=entry.name
        if g.scope=="maps" and g.scene==entry.scene then source=i+4 end
    end
    filter("Source",labels[source],function(button)
        local index=cycle(source,#labels,button)
        g.scope=sources[index] or "maps"
        g.scene=index>4 and v.maps[index-4].scene or nil
        g.tier=0
    end)
    local class=catalog.selectedClass()
    local index=catalog.classIndex[class] or 0
    filter("Class",catalog.classNames[index] or "All classes",function(button)
        g.classIndex=cycle(index+1,#catalog.classNames+1,button)-1
        g.spec=nil
    end)
    local specs=G.specs[class]
    if specs then
        local spec=1
        for i,s in ipairs(specs) do if s==g.spec then spec=i+1 end end
        filter("Spec",g.spec or "All specs",function(button) g.spec=specs[cycle(spec,#specs+1,button)-1] end)
    end
    local slots=catalog.slots
    filter("Slot",slots[g.slot or 1],function(button) g.slot=cycle(g.slot or 1,#slots,button) end)
    if g.scope=="maps" then
        local tiers={0,5,6,7,8}
        if g.scene=="Frost" then tiers[6]=9 end
        local tier=1
        for i,n in ipairs(tiers) do if n==g.tier then tier=i end end
        filter("Standing",catalog.tierNames[tiers[tier]],function(button) g.tier=tiers[cycle(tier,#tiers,button)] end)
    end
    filter("Affordable",g.afford and "On" or "Off",function() g.afford=not g.afford end)
    filter("Unlocked",g.unlocked and "On" or "Off",function() g.unlocked=not g.unlocked end)
    v.resetFilters=function()
        for _,key in ipairs(G.filterKeys) do g[key]=nil end
        g.tier=0
        screen.query=""
        clearSearch()
        redraw()
    end
    local entries=catalog.entries(book,g.scope=="favorites" and favorites or nil)
    local result=G.filter(entries)
    v.items={}
    for _,e in ipairs(result) do
        local name=read(C_Item and C_Item.GetItemInfo or GetItemInfo,e.id)
        if not name then P.UI.requestItem(e.id); name="Item #"..e.id end
        if contains(name) or contains(tostring(e.id)) then
            local price=P.rewards.cost(v.d,e)
            local amounts,short,components={},{},{}
            local function charge(title,n,have)
                if not n or n==0 then return end
                amounts[#amounts+1]=v.digits(n).." "..title
                if have and have<n then short[#short+1]=v.digits(n-have).." "..title end
            end
            if price then
                charge("honor",price.honor,v.honor)
                local mark=currency[price.mark]
                charge("marks",price.marks,mark and mark.marks)
                if (price.money or 0)>0 then amounts[#amounts+1]=catalog.coins(price.money) end
                if price.baseOwned and price.sealOwned then amounts[1]="Both owned" end
            end
            local cost=#amounts>0 and table.concat(amounts," + ") or e.quest and "Quest reward" or "Price unknown"
            local req=catalog.requirement(e)
            local spec=P.rewards.specialty[e.id]
            local tip={name,req,catalog.vendor(e) or "Vendor unavailable",cost}
            if spec then tip[#tip+1]=spec end
            if price and price.incomplete then tip[#tip+1]="Partial price • check each component’s mark requirements" end
            if price and currency[price.mark] then tip[#tip+1]=currency[price.mark].name.." marks" end
            if e.base and e.seal and price then
                components={e.base.id,e.seal[1]}
                for i,key in ipairs({"base","seal"}) do
                    local part=read(C_Item and C_Item.GetItemInfo or GetItemInfo,components[i]) or "Item #"..components[i]
                    local amount=price[key]
                    local text=v.digits(amount.honor).." honor"
                    if (amount.marks or 0)>0 then
                        local mark=currency[amount.mark]
                        text=text.." + "..amount.marks.." "..(mark and mark.name.." " or "").."marks"
                    end
                    tip[#tip+1]=part.." • "..(price[key.."Owned"] and "Owned" or text)
                end
            end
            local owned=not v.offline and read(C_Item and C_Item.GetItemCount or GetItemCount,e.id,true,false,false,false)
            if owned and owned>0 then req="Owned • "..req; tip[#tip+1]="Owned" end
            local gain=P.cfg.showGain~=false and G.gain(e)
            if gain then tip[#tip+1]="+"..gain.." item levels" end
            local missing=P.cfg.showShort~=false and #short>0 and "Missing "..table.concat(short," + ") or nil
            if missing then tip[#tip+1]=missing end
            v.items[#v.items+1]={id=e.id,name=name,slot=G.slotLabel(e.id),requirement=req,
                price=cost,owned=owned and owned>0 or false,gain=gain and "+"..gain.." ilvl" or nil,short=missing,saved=not not saved[e.id],
                components=components,tip=table.concat(tip,"|n"),favorite=function() catalog.favorite(e.id) end}
        end
    end
end

-- A current battle takes priority over an outstanding invite. Keep the
-- post-match report available for the same interval as the result HUD.
function I.activity()
    if P.d.live then return "live",P.d.live end
    if P.summary then return "result",P.summary end
    local queues=P.queues or {}
    for _,q in ipairs(queues) do if q.ready then return "queue",q end end
    if queues[1] then return "queue",queues[1] end
    return L.area()=="city" and "city" or "field"
end

local function context(v)
    local kind,entry
    if v.offline then kind="field" else kind,entry=I.activity() end
    local ctx={kind=kind,title=entry and entry.map,queues=not v.offline and P.queues or {}}
    v.context=ctx
    if ctx.title then
        local scene=P.objectives.scene(ctx.title)
        for _,e in ipairs(v.maps) do if e.scene==scene then ctx.map=e; break end end
    end
    if kind=="queue" then ctx.queue=entry
    elseif kind=="result" then ctx.battle=entry
    elseif kind=="live" then
        ctx.battle,ctx.teams=entry,v.openTeams
        ctx.stats,ctx.honor,ctx.rp=I.battleStats(entry)
        -- Use the HUD's objective model. Dashboard views never receive
        -- protected report/callout binders, which belong to the HUD only.
        local h={mode="Objectives"}
        P.objectives.describe(nil,entry,h)
        ctx.scores,ctx.nodes,ctx.estimate=h.scores,h.nodes,h.estimate
        for _,node in ipairs(ctx.nodes) do node.bind=nil end
    end
    if kind=="city" and P.design.cityShopping and screen.page=="home" then
        gearView(v,{scope="ranks",tier=0,transient=true,afford=true,unlocked=true})
    end
end

local function size(f,width,height,header)
    if f.canvasWidth==width and f.canvasHeight==height and f.canvasTop==header then return end
    f.canvasWidth,f.canvasHeight,f.canvasTop=width,height,header
    f:SetSize(width,height)
    f.body:ClearAllPoints()
    f.body:SetPoint("TOPLEFT",0,-header)
    f.body:SetSize(width,height-header)
    f:SetScale(math.min(1,(UIParent:GetWidth()-20)/width,(UIParent:GetHeight()-20)/height))
end
function I.restore(f,width,height,header)
    if f.canvasTop==0 then
        size(f,width,height,header)
        W.search:SetSize(180,30)
        if prompts[W.search] then prompts[W.search]:Hide() end
        f.navFill:Show()
    end
end
function I.characterChanged()
    local current=screen.page
    I.reset()
    route(current=="match" and "history" or current=="characters" and "home" or current)
    P.refresh()
end
function I.draw(f,v)
    local D=P.design
    wheel,searchVisible=nil,false
    -- A renderer can keep local choices on a back-stack entry without saving them to disk.
    screen.view=screen.view or {}
    v.view=screen.view
    v.page,v.query=screen.page,screen.query or ""
    v.go=function(page,focusSearch)
        go(page)
        if (page=="find" or focusSearch) and W.search:IsShown() then W.search:SetFocus() end
    end
    v.close=function() f:Hide() end
    v.back,v.refresh,v.slice,v.search=back,P.refresh,slice,search
    v.resetPages=redraw
    v.wheel=function(fn) wheel=fn end
    v.edit=function(panel) L.open(panel or 1) end
    v.designs={}
    for i,design in ipairs(P.designs) do
        v.designs[i]={title=design.displayTitle or design.title,key=design.key,caption=design.caption,icon=design.icon,active=D==design,
            choose=function() v.run("ui "..design.key) end}
    end
    v.groups,v.group=groups,screen.group or 1
    v.settings=function(i) go("settings",{group=i}) end
    v.worldTabs={"Encounters","Kill on Sight","Rivals"}
    v.world=function(i) go("world",{tab=i}) end
    maps(v)
    if D.contextual then context(v) end
    if screen.page=="match" then match(v)
    elseif screen.page=="gear" then gearView(v)
    elseif screen.page=="world" then world(v)
    elseif screen.page=="settings" then options(v) end
    v.matchCount=#v.d.matches
    v.d=nil
    v.w,v.h=D.width,D.height
    if D.size then v.w,v.h=D.size(v) end
    size(f,v.w,v.h,0)
    f.navFill:Hide()
    f.sourceRail:Hide()
    if f.rowSlider then f.rowSlider:Hide() end
    f.profileUI:begin()
    f.profileUI:finish()
    f.ui:begin()
    D.draw(f.ui,v)
    f.ui:finish()
    if not searchVisible then W.search:Hide() end
    I.activityKind=v.context and not v.offline and v.context.kind or nil
    I.revision,I.worldRevision=A.detailRevision,W.revision
end
function I.changed()
    if I.activityKind and (screen.page=="home" or screen.page=="maps") then
        local kind=I.activity()
        if kind~=I.activityKind or ((kind=="live" or kind=="queue") and time()>P.last) then return true end
    end
    return time()-P.last>=4 or I.revision~=A.detailRevision or screen.page=="world" and I.worldRevision~=W.revision
end
