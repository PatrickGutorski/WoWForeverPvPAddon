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
        c:button(x+w-136,y+8,124,33,saved and "Manage" or "+ KoS",function() edit(d,e) end)
    end,tab==1 and "Open-world fights with identifiable opponents appear here." or "Add an opponent from World PvP or right-click a nearby enemy.")
end

local function toggle(key,default)
    if P.cfg[key]==nil then return default end
    return P.cfg[key]
end
function W.settings()
    local rows={}
    local function option(title,desc,value,action,sample)
        rows[#rows+1]={"Battle",title,desc,value,action,sample}
    end
    local function switch(key,title,desc,sample)
        local on=toggle(key,not sample)
        option(title,desc,on and "On" or "Off",function() P.cfg[key]=not on end,sample)
    end
    switch("worldLog","Track encounters","Keep the latest 500 fights per character.")
    switch("nearby","Nearby enemies","Enable enemy nameplates in WoW for better coverage.")
    option("Show players","Stealth warnings also appear in KoS mode.",P.cfg.onlyKos and "Kill on Sight only" or "All enemies",function() P.cfg.onlyKos=not P.cfg.onlyKos end)
    option("Placement","Drag the separate panel by its heading.",P.cfg.worldFree and "Separate" or "Attached",function() P.cfg.worldFree=not P.cfg.worldFree end)
    option("Visible rows","KoS players appear first.",tostring(P.cfg.worldRows or 8),function()
        P.cfg.worldRows=({[8]=4,[4]=6,[6]=10,[10]=8})[P.cfg.worldRows or 8]
    end)
    switch("stealth","Stealth warnings","Show readable stealth abilities for 15 seconds.")
    switch("infer","Possible stealth","Flag sudden nearby rogue or druid disappearances.")
    switch("prominent","Prominent warning","Show an extra warning for three seconds.")
    switch("sound_enemy","Nearby enemy sound","Once per 15 seconds.","enemy")
    switch("sound_kos","Kill on Sight sound","Once per player per minute.","kos")
    switch("sound_stealth","Stealth sound","Takes priority over other alerts.","stealth")
    option("Preview","Show sample enemies for 15 seconds.","Preview",function()
        W.preview=time()+15
        P.window:Hide()
    end)
    option("Reset position","Restore the separate panel position.","Reset",function() P.cfg.worldX,P.cfg.worldY=nil,nil end)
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
local function row(ui,e,y,w,preview)
    local faded=time()-e.at>0 and not e.warning
    local h=28+(e.reason and 18 or 0)+(e.warning and 18 or 0)
    ui:card(6,y,w-12,h,e.reason and "421f2c" or e.warning and "32254a" or "dark")
    local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[e.class]
    if coords then
        local icon=ui:art("Strip",14,y+5,18,18,"white")
        icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        icon:SetTexCoord(unpack(coords))
    else ui:icon("Battle",14,y+5,18,"sub") end
    if e.reason then ui:icon("Graveyard",w-82,y+6,16,"red") end
    ui:label(40,y,w-128,25,e.name,14,faded and "dim" or color(e))
    local diff=(e.level or 0)-(P.read(UnitLevel,"player") or 0)
    ui:label(w-60,y,42,25,level(e),13,diff>2 and "red" or diff< -3 and "dim" or "gold","RIGHT")
    if e.warning then
        local spell=abilities[e.warning]
        local texture=spell and P.read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,spell)
        if texture then
            local icon=ui:art("Strip",16,y+26,15,15,"white")
            icon:SetTexture(texture)
            icon:SetTexCoord(.07,.93,.07,.93)
        end
        ui:label(40,y+25,w-56,18,e.warning.."   "..(15-time()+e.warned).."s",13,"violet")
    end
    if e.reason then ui:label(40,y+h-21,w-54,18,e.reason,12,"red") end
    if not preview then
        ui:hit(6,y,w-12,h,function(btn) if btn=="RightButton" then menu(e) end end,function(tip)
            tip:SetText(identity(e))
            local count,last=0,nil
            for _,r in ipairs(P.d.encounters or {}) do
                if r.guid==e.guid then count=count+1; last=r end
            end
            if e.reason then tip:AddLine(e.reason) end
            tip:AddLine(count.." encounters")
            if last then tip:AddLine(date("%d %b %H:%M",last.at).."  "..(last.zone or "")) end
            tip:AddLine("Right-click to manage")
        end)
    end
    return y+h+2
end
function W.draw()
    local f=W.panel
    local rows=W.tick()
    local now=time()
    local preview=W.preview and now<W.preview and not P.d.live and not P.preview
    local alert=W.alert
    if preview then
        rows={{name="Shadowfang",class="ROGUE",level=60,reason="Corpse camping",warning="Vanish",warned=W.preview-15,at=now},
            {name="Frostbite",class="MAGE",level=58,reason="Ganking",at=now},
            {name="Bloodrage",class="WARRIOR",level=60,at=now}}
        alert=rows[1]
    end
    if preview then W.menu:Hide() end
    if not preview and (#rows==0 or P.cfg.nearby==false or not P.cfg.worldFree and not P.hud:IsShown()) then
        f:Hide()
        if P.d.live or P.preview then W.menu:Hide() end
        return
    end
    if not W.drag then
        f:ClearAllPoints()
        f:SetScale(P.cfg.scale or 1)
        if P.cfg.worldFree or not P.hud:IsShown() then
            f:SetPoint("TOP",UIParent,"CENTER",P.cfg.worldX or 320,P.cfg.worldY or 180)
        else f:SetPoint("TOP",P.hud,"BOTTOM",0,-4) end
    end
    local ui,w=f.ui,P.objectives.hudWidth
    ui:begin()
    local y=4
    if alert and alert.warning and now-alert.warned<3 and P.cfg.prominent~=false then
        ui:card(6,y,w-12,32,"422f60")
        ui:label(14,y,w-28,32,alert.warning.."   •   "..alert.name,15,"violet","CENTER")
        y=y+36
    end
    ui:icon("Battle",14,y+6,18,"red")
    ui:label(40,y,w-60,30,(preview and "Preview" or "Nearby enemies").."   •   "..#rows,14)
    y=y+32
    local n=math.min(#rows,P.cfg.worldRows or 8)
    for i=1,n do y=row(ui,rows[i],y,w,preview) end
    if n<#rows then ui:label(12,y,w-24,24,"+"..(#rows-n).." more enemies",12,"sub"); y=y+24 end
    f:SetSize(w,y+4)
    ui:finish()
    f:Show()
end
function W.setup(panel)
    W.start()
    local f=panel("ForeverPvPNearby",P.objectives.hudWidth,40)
    W.panel=f
    f.ui=P.UI.canvas(f,true)
    f:Hide()
    f:SetFrameStrata("HIGH")
    f:SetScript("OnDragStart",function()
        if P.cfg.worldFree then W.drag=true; f:StartMoving() end
    end)
    f:SetScript("OnDragStop",function()
        if not W.drag then return end
        f:StopMovingOrSizing()
        W.drag=nil
        P.cfg.worldX=f:GetCenter()-UIParent:GetWidth()/(2*f:GetScale())
        P.cfg.worldY=f:GetTop()-UIParent:GetHeight()/(2*f:GetScale())
    end)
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
