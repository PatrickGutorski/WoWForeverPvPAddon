local _,P=...
local W=P.world
local function color(e)
    local class=RAID_CLASS_COLORS and RAID_CLASS_COLORS[e.class]
    if class then return string.format("%02x%02x%02x",class.r*255,class.g*255,class.b*255) end
    return "text"
end
local function level(e)
    return e.level and e.level>0 and tostring(e.level) or "?"
end
local function identity(e)
    return e.name.."   •   "..level(e).." "..(e.class or "")
end
local function details(tip,e)
    tip:SetText(identity(e))
    if e.guild then tip:AddLine(e.guild) end
    local zone=e.zone or ""
    if e.subzone and e.subzone~="" and e.subzone~=zone then zone=zone.." • "..e.subzone end
    if e.x and e.y then zone=zone..string.format(" (%.1f, %.1f)",100*e.x,100*e.y) end
    tip:AddLine(zone)
    if e.spell then tip:AddLine("Killing spell • "..e.spell) end
    if e.reason then tip:AddLine(e.reason) end
end
local function edit(d,e)
    W.edit={player=e,owner=d}
    W.navigate(2,true)
end
function W.dashboard(c,x,w,d,list,banner,stamp,tab)
    local watch=W.list(d)
    if W.edit and W.edit.owner==d and tab==2 then
        local e=W.edit.player
        local saved=watch[e.guid]
        banner("Dusk",saved and "Change reason" or "Add to Kill on Sight",identity(e))
        for i,reason in ipairs(W.reasons) do
            c:button(x+(i-1)%2*364,128+math.floor((i-1)/2)*52,356,42,reason,function()
                W.mark(d,e,reason)
                W.navigate(2)
            end,saved and reason==saved.reason)
        end
        c:button(x,358,150,34,"Cancel",function() W.navigate(2) end)
        if saved then c:button(x+w-180,358,180,34,"Remove from KoS",function()
            W.mark(d,e,nil)
            W.navigate(2)
        end) end
        return
    end
    local rows={}
    if tab==1 then
        local log=d.encounters or {}
        for i=#log,1,-1 do
            if not W.filter or W.filter==log[i].guid then rows[#rows+1]=log[i] end
        end
        banner("Pines","Encounters",#rows.." encounters   •   Most recent first",200)
        if W.filter then c:button(x+w-170,44,154,32,"All encounters",function() W.navigate(1) end) end
    else
        local search=W.search
        search:ClearAllPoints()
        search:SetPoint("TOPLEFT",P.window.body,"TOPLEFT",x+w-205,-45)
        search:Show()
        local query=(search:GetText() or ""):lower()
        for _,e in pairs(watch) do
            if e.name:lower():find(query,1,true) then rows[#rows+1]=e end
        end
        table.sort(rows,function(a,b) return a.at>b.at end)
        banner("Dusk","Kill on Sight",#rows.." players   •   "..(d.team==1 and "Alliance" or "Horde").."   •   "..(d.realm or GetRealmName()),330)
        c:label(x+w-312,44,96,32,"Search",13,"sub","RIGHT")
    end
    list(#rows,120,55,1,function(i,y)
        local e=rows[i]
        local saved=watch[e.guid]
        c:card(x,y,w,49,i%2==1 and "card" or "dark")
        c:label(x+14,y+3,308,21,identity(e),14,color(e))
        c:label(x+14,y+24,330,20,(tab==2 and "Last seen  " or "")..stamp(e.at).."   "..(e.zone or ""),12,"sub")
        c:label(x+348,y,222,49,e.reason or e.result,13,saved and "red" or "sub")
        c:hit(x,y,w-144,49,nil,function(tip) details(tip,e) end)
        c:button(x+w-136,y+8,124,33,saved and "Manage" or "+ KoS",function() edit(d,e) end)
    end,tab==1 and "Open-world fights with identifiable opponents appear here." or "Add an opponent from World PvP or right-click a nearby enemy.")
end

local function toggle(key,default)
    if P.cfg[key]==nil then return default end
    return P.cfg[key]
end
function W.settings(tab)
    local rows={}
    local section="Tracking"
    local function option(title,desc,value,action,sample)
        if tab and section~=tab then return end
        rows[#rows+1]={"Battle",title,desc,value,action,sample}
    end
    local function switch(key,title,desc,sample)
        local on=toggle(key,not sample)
        option(title,desc,on and "On" or "Off",function() P.cfg[key]=not on end,sample)
    end
    switch("worldLog","Track encounters","Keep the latest 500 fights per character.")
    switch("nearby","Nearby enemies","Show the nearby enemy panel.")
    switch("worldHealth","Health bars","Show health percentages when available.")
    switch("worldClick","Click to target","Target enemies by name. Targets lock in combat.")
    if W.nameplatesOff() then
        local locked=P.read(InCombatLockdown)
        option("Enemy nameplates off","Enable nameplates for better detection.",
            locked and "After combat" or "Enable",not locked and function()
                if not P.read(InCombatLockdown) then
                    P.read(C_CVar and C_CVar.SetCVar or SetCVar,"nameplateShowEnemies","1")
                end
            end or nil)
    end
    option("Show players","Stealth warnings also appear in KoS mode.",P.cfg.onlyKos and "Kill on Sight only" or "All enemies",function() P.cfg.onlyKos=not P.cfg.onlyKos end)
    section="Enemy panel"
    option("Placement","Drag the separate panel by its dotted grip.",P.cfg.worldFree and "Separate" or "Attached",function() P.cfg.worldFree=not P.cfg.worldFree end)
    option("Enemy panel position",
        P.cfg.worldFree and "Unpin to show the separate panel’s drag bar." or "Choose Separate to enable pinning.",
        P.cfg.worldFree and (P.cfg.worldLock and "Pinned" or "Unpinned") or "Disabled",
        P.cfg.worldFree and function() P.cfg.worldLock=not P.cfg.worldLock end)
    option("Visible rows","KoS players appear first.",tostring(P.cfg.worldRows or 8),function()
        P.cfg.worldRows=({[8]=4,[4]=6,[6]=10,[10]=8})[P.cfg.worldRows or 8]
    end)
    option("Preview","Show sample enemies for 15 seconds.","Preview",function()
        W.preview=time()+15
        P.window:Hide()
    end)
    option("Reset position","Restore the separate panel position.","Reset",function() P.cfg.worldX,P.cfg.worldY=nil,nil end)
    section="Enemy alerts"
    switch("stealth","Stealth warnings","Show detected stealth abilities for 15 seconds.")
    switch("infer","Possible stealth","Flag rogues or druids who disappear nearby.")
    switch("prominent","Prominent warning","Show an extra warning for three seconds.")
    switch("sound_enemy","Nearby enemy sound","Play at most once every 15 seconds.","enemy")
    switch("sound_kos","Kill on Sight sound","Play at most once per player per minute.","kos")
    switch("sound_stealth","Stealth sound","Override other sounds when stealth is detected.","stealth")
    return rows
end

local function menu(e)
    local f=W.menu
    local ui=f.ui
    ui:begin()
    ui:label(10,4,190,26,e.name,14,color(e))
    local function button(y,title,fn)
        ui:button(6,y,198,29,title,function() f:Hide(); fn() end)
    end
    button(34,e.reason and "Change reason" or "Add to Kill on Sight",function() edit(P.d,e) end)
    button(67,"View encounters",function() W.navigate(1,false,e.guid) end)
    if e.reason then button(100,"Remove from KoS",function() W.mark(P.d,e,nil) end) end
    local y=e.reason and 133 or 100
    button(y,"Cancel",function() end)
    f:SetSize(210,y+35)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",W.panel,"TOPRIGHT",4,0)
    ui:finish()
    f:Show()
end
local abilities={Stealth=1784,Vanish=1856,Prowl=5215,Shadowmeld=20580}
local function tooltip(tip,e,clickable)
    details(tip,e)
    local count,last=0,nil
    for _,r in ipairs(P.d.encounters or {}) do
        if r.guid==e.guid then count=count+1; last=r end
    end
    tip:AddLine(count.." encounters")
    if last then tip:AddLine(date("%d %b %H:%M",last.at).."  "..(last.zone or "")) end
    if e.warning then tip:AddLine(e.warning) end
    if e.targeting and time()==e.at then tip:AddLine("Targeting you",1,.4,.4) end
    if clickable then tip:AddLine("Left-click name to target")
    elseif P.cfg.worldClick~=false and P.read(InCombatLockdown) then
        tip:AddLine("New targeting assignments unlock after combat.")
    end
    tip:AddLine("Right-click to manage")
end

-- Keep protected buttons off the movable HUD's parent/anchor chain. The panel
-- follows the first fixed button in lockdown, never the other way around.
local bindings={}
W.targets={}
local function createTargets()
    if W.targets[1] or P.read(InCombatLockdown) then return end
    for i=1,10 do
        local b=CreateFrame("Button",nil,UIParent,"SecureActionButtonTemplate")
        W.targets[i]=b
        b:Hide()
        b:SetFrameStrata("HIGH")
        b:SetFrameLevel(100)
        b:RegisterForClicks("AnyDown","AnyUp")
        b:SetAttribute("useOnKeyDown",false)
        b:SetAttribute("type1","macro")
        b:HookScript("OnClick",function(_,button,down)
            if button=="RightButton" and not down and bindings[i] then menu(bindings[i].enemy) end
        end)
        b:SetScript("OnEnter",function(self)
            if not bindings[i] then return end
            GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
            tooltip(GameTooltip,bindings[i].enemy,true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    end
end
function W.clearTargets()
    if P.read(InCombatLockdown) then return end
    for i,b in ipairs(W.targets) do
        if bindings[i] then
            b:Hide()
            b:SetAttribute("macrotext1",nil)
            bindings[i]=nil
        end
    end
end
local function bind(slots)
    createTargets()
    local f=W.panel
    local left,top=f:GetLeft(),f:GetTop()
    if not left or not top then W.clearTargets(); return end
    for i,b in ipairs(W.targets) do
        local slot=slots[i]
        if slot then
            local name=slot.enemy.name
            if not bindings[i] or bindings[i].name~=name then
                b:SetAttribute("macrotext1","/targetexact "..name)
            end
            slot.name=name
            bindings[i]=slot
            b:SetScale(P.cfg.scale or 1)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left+36,top-slot.y)
            b:SetSize(174,25)
            b:Show()
        elseif bindings[i] then
            b:Hide()
            b:SetAttribute("macrotext1",nil)
            bindings[i]=nil
        end
    end
end

local function row(ui,e,y,w,preview,fixed,active,assignedName)
    local fresh=active and time()==e.at
    local hp=fresh and P.cfg.worldHealth~=false and e.hp
    local warning=active and e.warning
    local reason=e.reason
    local h=fixed or 28+(hp and 18 or 0)+(reason and 18 or 0)+(warning and 18 or 0)
    local selected=preview and e.selected or e.guid and e.guid==W.units.target
    ui:card(6,y,w-12,h,selected and "17464c" or reason and "421f2c" or warning and "32254a" or "dark")
    if selected then ui:art("Strip",6,y,3,h,"mint") end
    local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[e.class]
    if coords then
        local icon=ui:art("Strip",14,y+5,18,18,"white")
        icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        icon:SetTexCoord(unpack(coords))
    else ui:icon("Battle",14,y+5,18,"sub") end
    if reason then ui:icon("Graveyard",w-82,y+6,16,"red") end
    ui:label(40,y,170,25,assignedName or e.name,14,(fresh or warning) and color(e) or "dim")
    if not active then ui:label(211,y,w-299,25,e.dead and "Dead" or "Last seen",11,"dim","RIGHT")
    elseif fresh and e.targeting then ui:label(211,y,w-299,25,"Targets you",11,"red","RIGHT") end
    local diff=(e.level or 0)-(P.read(UnitLevel,"player") or 0)
    ui:label(w-60,y,42,25,level(e),13,diff>2 and "red" or diff< -3 and "dim" or "gold","RIGHT")
    local dy=25
    if warning and dy+18>h then
        ui:art("Strip",w-8,y,3,h,"violet")
    elseif warning then
        local spell=abilities[warning]
        local texture=spell and P.read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,spell)
        if texture then
            local icon=ui:art("Strip",16,y+dy,15,15,"white")
            icon:SetTexture(texture)
            icon:SetTexCoord(.07,.93,.07,.93)
        end
        ui:label(40,y+dy,w-100,18,warning,13,"violet")
        ui:label(w-56,y+dy,38,18,(15-time()+e.warned).."s",12,"violet","RIGHT")
        dy=dy+18
    end
    if hp and dy+18<=h then
        local tint=hp>60 and "197653" or hp>30 and "a17119" or "a73245"
        ui:bar(40,y+dy,w-58,16,hp/100,tint)
        ui:label(40,y+dy,w-58,16,hp.."%",12,"white","CENTER",true)
        dy=dy+18
    end
    if reason and dy+18<=h then ui:label(40,y+dy,w-56,18,reason,12,"red") end
    if not preview then
        ui:hit(6,y,w-12,h,function(btn) if btn=="RightButton" then menu(e) end end,
            function(tip) tooltip(tip,e,false) end)
    end
    return h
end

local function sampleRows(now,warned)
    return {{name="Shadowfang",class="ROGUE",level=60,reason="Corpse camping",warning="Vanish",warned=warned,at=now,hp=72,selected=true},
            {name="Frostbite",class="MAGE",level=58,reason="Ganking",at=now,hp=100},
            {name="Bloodrage",class="WARRIOR",level=60,at=now,hp=24,targeting=true}}
end

local function prominentWarning(ui,alert,y,w,now)
    if alert and alert.warning and now-alert.warned<3 and P.cfg.prominent~=false then
        ui:card(6,y,w-12,32,"422f60")
        ui:label(14,y,w-28,32,alert.warning.."   •   "..alert.name,15,"violet","CENTER")
        return y+36
    end
    return y
end

-- Static rows only. Never assign targets or change live detection state.
function W.drawSample(ui)
    local now,w=time(),P.objectives.hudWidth
    local rows=sampleRows(now,now)
    if P.cfg.stealth==false then rows[1].warning=nil end
    if P.cfg.onlyKos then rows[3]=nil end
    if P.cfg.stealth~=false and P.cfg.infer~=false then
        rows[#rows+1]={name="Nightleaf",class="DRUID",level=60,warning="Possible prowl",warned=now-4,at=now-4}
    end
    if not P.cfg.onlyKos then
        for _,name in ipairs({"Ironhide","Sunfire","Farsight","Rime","Ashen","Oakheart","Starfall"}) do
            rows[#rows+1]={name=name,class="WARRIOR",level=60,at=now-2}
        end
    end
    ui:icon("Battle",14,10,18,"red")
    ui:label(40,4,w-60,30,"Nearby enemies   •   "..#rows,14)
    local y,limit=36,math.min(#rows,P.cfg.worldRows or 8)
    for i=1,limit do y=y+row(ui,rows[i],y,w,true,nil,true)+2 end
    if #rows>limit then
        ui:label(12,y,w-24,24,"+"..(#rows-limit).." more enemies",12,"sub")
        y=y+24
    end
    return prominentWarning(ui,rows[1],y,w,now)+4
end

function W.draw()
    local f=W.panel
    local locked=P.read(InCombatLockdown)
    local pinned=locked and bindings[1]
    if P.uiHidden and not pinned then
        W.clearTargets()
        W.menu:Hide()
        f:Hide()
        return
    end
    if W.pinned~=(not not pinned) then
        -- Clamping the panel after adding rows would move it away from its
        -- fixed click targets. Restore normal clamping when combat ends.
        f:SetClampedToScreen(not pinned)
        W.pinned=not not pinned
    end
    local placing=P.window.placingEnemies==true and P.window:IsShown() and P.cfg.worldFree
    if f.placing~=placing then
        f.placing=placing
        f:SetFrameStrata(placing and "FULLSCREEN_DIALOG" or "HIGH")
    end
    f:updateDragBar()
    local rows=W.rows()
    local now=time()
    local preview=not pinned and W.preview and now<W.preview and not P.d.live and not P.preview
    local alert=W.alert
    if placing and not pinned and (#rows==0 or P.cfg.nearby==false) then
        -- Placement stays visible without starting the timed preview or binding sample targets.
        preview=true
        rows=P.cfg.nearby==false and {} or sampleRows(now,now)
        alert=rows[1]
        W.menu:Hide()
    elseif preview then
        rows=sampleRows(now,W.preview-15)
        alert=rows[1]
        W.menu:Hide()
    end
    if not pinned and not preview and (#rows==0 or P.cfg.nearby==false or not P.cfg.worldFree and not P.hud:IsShown()) then
        W.clearTargets()
        f:Hide()
        if P.d.live or P.preview then W.menu:Hide() end
        return
    end
    if pinned then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT",W.targets[1],"TOPLEFT",-36,pinned.y)
    elseif not f.dragging then
        f:ClearAllPoints()
        f:SetScale(P.cfg.scale or 1)
        if P.cfg.worldFree or not P.hud:IsShown() then
            f:SetPoint("TOP",UIParent,"CENTER",P.cfg.worldX or 320,P.cfg.worldY or 180)
        else f:SetPoint("TOP",P.hud,"BOTTOM",0,-4) end
    end
    local ui,w=f.ui,P.objectives.hudWidth
    ui:begin()
    ui:icon("Battle",14,10,18,"red")
    ui:label(40,4,w-60,30,(preview and "Preview" or "Nearby enemies").."   •   "..#rows,14)
    local y,slots,used,live=36,{},{},{}
    for _,e in ipairs(rows) do live[e.guid or e]=e end
    if pinned then
        for _,slot in ipairs(bindings) do
            local current=live[slot.enemy.guid]
            if current then slot.enemy=current end
            used[slot.enemy]=true
            y=slot.y+row(ui,slot.enemy,slot.y,w,false,slot.height,current~=nil,slot.name)+2
        end
    end
    local drawn,extra=0,0
    local capacity=math.max(1,(P.cfg.worldRows or 8)-(pinned and #bindings or 0))
    local canBind=not locked and not preview and P.cfg.worldClick~=false and not f.dragging and not P.hud.dragging
    for _,e in ipairs(rows) do
        if not used[e] then
            if drawn<capacity then
                local h=row(ui,e,y,w,preview,nil,true)
                if canBind and e.at==now and e.name:match("^[%a\128-\255 '%-]+$") then
                    slots[#slots+1]={enemy=e,y=y,height=h}
                end
                y=y+h+2
                drawn=drawn+1
            else extra=extra+1 end
        end
    end
    if extra>0 then ui:label(12,y,w-24,24,"+"..extra.." more enemies",12,"sub"); y=y+24 end
    y=prominentWarning(ui,alert,y,w,now)
    if W.nameplatesOff() and not preview then
        ui:label(14,y,w-28,22,"Enemy nameplates off • See World PvP settings",12,"gold","CENTER")
        y=y+22
    end
    f:SetSize(w,y+4)
    ui:finish()
    f:Show()
    if not locked then
        if #slots>0 then bind(slots) else W.clearTargets() end
    end
end
function W.setup(panel)
    W.start()
    createTargets()
    local f=panel("ForeverPvPNearby",P.objectives.hudWidth,40)
    W.panel=f
    f.ui=P.UI.canvas(f,true)
    f:Hide()
    f:SetFrameStrata("HIGH")
    W.menu=panel("ForeverPvPEnemyMenu",210,140)
    W.menu.ui=P.UI.canvas(W.menu,true)
    W.menu:SetFrameStrata("FULLSCREEN_DIALOG")
    W.menu:Hide()
    local search=CreateFrame("EditBox",nil,P.window.body,"InputBoxTemplate")
    W.search=search
    search:SetAutoFocus(false)
    search:SetText("")
    search:SetSize(180,30)
    search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    search:SetScript("OnTextChanged",function(_,user) if user then W.searchChanged() end end)
    search:Hide()
end
