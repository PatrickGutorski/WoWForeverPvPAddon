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
W.identity,W.color,W.level=identity,color,level
local function details(tip,e,showLocation)
    tip:SetText(identity(e))
    if e.guild then tip:AddLine(e.guild) end
    if showLocation then
        local zone=e.zone or ""
        if e.subzone and e.subzone~="" and e.subzone~=zone then zone=zone.." • "..e.subzone end
        if e.x and e.y then zone=zone..string.format(" (%.1f, %.1f)",100*e.x,100*e.y) end
        tip:AddLine(zone)
    end
    if e.spell then tip:AddLine("Killing spell • "..e.spell) end
    if e.reason then tip:AddLine(e.reason) end
end
local contextWidth,dropdownWidth,itemHeight=268,214,30
local function setupMenu(f)
    f.ui=P.UI.canvas(f,true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:Hide()
    f:SetScript("OnShow",function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
    f:SetScript("OnHide",function(self)
        self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        self.trigger=false
    end)
    f:SetScript("OnEvent",function(self)
        if self:IsMouseOver() or self.trigger and self.trigger:IsMouseOver() then return end
        self:Hide()
    end)
end

local function mark(d,e,reason)
    W.menu:Hide()
    W.dropdown:Hide()
    W.mark(d,e,reason)
    P.render()
end

-- Keep the selected player in the menu's callbacks even if nearby rows reorder.
local function reasons(f,d,e,trigger,up)
    if f:IsShown() then
        local close=trigger and f.trigger==trigger
        f:Hide()
        if close then return end
    end
    local menuWidth=trigger and dropdownWidth or contextWidth
    if trigger then
        W.menu:Hide()
        -- The dashboard can change strata after setup. Lift the entire menu
        -- above the row buttons before creating its option buttons.
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(math.max(P.window.body:GetFrameLevel(),trigger:GetFrameLevel())+10)
    else
        W.dropdown:Hide()
    end
    local saved=W.list(d)[e.guid]
    local ui=f.ui
    ui:begin()
    local y=4
    local function option(title,fn,tint,selected)
        if selected then
            ui:card(4,y,menuWidth-8,itemHeight,"active",-3)
            ui:icon("Check",menuWidth-28,y+8,14,"mint")
        end
        local label=ui:label(14,y,menuWidth-44,itemHeight,title,13,selected and "mint" or tint or "text")
        if trigger then P.UI.fitHudText(label,13) end
        ui:hit(4,y,menuWidth-8,itemHeight,function(button)
            if button~="RightButton" then f:Hide(); fn() end
        end)
        y=y+itemHeight
    end
    if not trigger then
        ui:label(14,y,menuWidth-48,24,e.name,14,P.design and P.design.light and "text" or color(e))
        ui:icon("Close",menuWidth-27,y+5,14,"sub")
        ui:hit(menuWidth-34,y,30,26,function() f:Hide() end,"Close")
        ui:label(14,y+24,menuWidth-28,22,saved and "Change Kill on Sight reason" or "Add to Kill on Sight",12,"sub")
        y=y+50
    end
    for _,reason in ipairs(W.reasons) do
        option(reason,function() mark(d,e,reason) end,nil,saved and saved.reason==reason)
    end
    if not trigger then
        ui:art("Strip",12,y+3,menuWidth-24,1,"track")
        y=y+7
        option("View encounters",function() W.navigate(1,e.guid) end,"blue")
        if saved then option("Remove from KoS",function() mark(d,e,nil) end,"red") end
    end
    ui:card(0,0,menuWidth,y+4,"track",-6)
    ui:card(1,1,menuWidth-2,y+2,"nav",-5)
    f:SetSize(menuWidth,y+4)
    f:ClearAllPoints()
    f.trigger=trigger or false
    if trigger then
        f:SetPoint(up and "BOTTOMLEFT" or "TOPLEFT",trigger,up and "TOPLEFT" or "BOTTOMLEFT",0,up and 3 or -3)
    else
        local x,cy=P.read(GetCursorPosition)
        local scale=P.read(UIParent.GetEffectiveScale,UIParent) or 1
        if x and cy then f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/scale+3,cy/scale)
        else f:SetPoint("TOPLEFT",W.panel,"TOPRIGHT",4,0) end
    end
    ui:finish()
    f:Show()
end
local function menu(e)
    reasons(W.menu,P.d,e)
end

function W.dashboard(c,x,w,d,list,banner,stamp,tab)
    local menuWidth=dropdownWidth
    if tab==3 then
        local rivals=W.rivals(d)
        banner("Pines","Rivals",#rivals.." opponents   •   "..#(d.encounters or {}).." recent encounters   •   Most encounters first")
        local headers={"Encounters","Victories","Deaths"}
        for i,title in ipairs(headers) do c:label(x+w-345+(i-1)*110,113,102,24,title,12,"sub","RIGHT") end
        list(#rivals,140,55,1,function(i,y)
            local r=rivals[i]
            local e=r.last
            c:card(x,y,w,49,i%2==1 and "card" or "nav")
            c:label(x+14,y+3,w-366,21,identity(e),14,color(e))
            c:label(x+14,y+24,w-366,20,stamp(e.at).."   "..(e.zone or ""),12,"sub")
            for j,n in ipairs({r.total,r.wins,r.deaths}) do
                c:label(x+w-345+(j-1)*110,y,102,49,n,15,j==2 and "mint" or j==3 and "red" or "text","RIGHT")
            end
            c:hit(x,y,w,49,function() W.navigate(1,e.guid,true) end,"View encounters with "..e.name)
        end,"Identified outdoor opponents will appear here.")
        return
    end
    local watch=W.list(d)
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
        local left=x+w-menuWidth-54
        local infoWidth=tab==1 and 330 or left-x-30
        c:label(x+14,y+3,infoWidth,21,identity(e),14,color(e))
        c:label(x+14,y+24,infoWidth,20,(tab==2 and "Last seen  " or "")..stamp(e.at).."   "..(e.zone or ""),12,"sub")
        if tab==1 then c:label(x+348,y,left-x-360,49,e.result,13,"sub") end
        c:hit(x,y,left-x-6,49,nil,function(tip) details(tip,e,true) end)
        c:card(left,y+8,menuWidth,33,"raised")
        local reason=c:label(left+12,y+8,menuWidth-42,33,saved and saved.reason or "+ KoS",13,saved and "text" or "mint")
        P.UI.fitHudText(reason,13)
        c:icon("Right",left+menuWidth-24,y+18,13,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
        local trigger
        trigger=c:hit(left,y+8,menuWidth,33,function()
            reasons(W.dropdown,d,e,trigger,y>320)
        end,saved and "Change Kill on Sight reason" or "Add to Kill on Sight")
        if saved then
            local remove=left+menuWidth+7
            c:card(remove,y+8,33,33,"raised")
            c:icon("Close",remove+9,y+17,15,"red")
            c:hit(remove,y+8,33,33,function(button)
                if button~="RightButton" then mark(d,e,nil) end
            end,"Remove from KoS")
        end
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
        local on=toggle(key,not sample and key~="infer")
        option(title,desc,on and "On" or "Off",function() P.cfg[key]=not on end,sample)
    end
    switch("worldLog","Track encounters","Keep the latest 500 fights per character.")
    switch("worldClick","Click to target","Left-click a row to target. Assignments lock in combat.")
    if W.nameplatesOff() then
        local locked=P.read(InCombatLockdown)
        option("Enemy nameplates off","Enable nameplates for better detection.",
            locked and "After combat" or "Enable",not locked and function()
                if not P.read(InCombatLockdown) then
                    P.read(C_CVar and C_CVar.SetCVar or SetCVar,"nameplateShowEnemies","1")
                end
            end or nil)
    end
    section="Enemy alerts"
    switch("stealth","Stealth warnings","Show detected stealth abilities for 15 seconds.")
    switch("infer","Possible stealth","Flag rogues or druids who disappear nearby.")
    switch("prominent","Prominent warning","Show an extra warning for three seconds.")
    switch("sound_enemy","Nearby enemy sound","Play at most once every 15 seconds.","enemy")
    switch("sound_kos","Kill on Sight sound","Play at most once per player per minute.","kos")
    switch("sound_stealth","Stealth sound","Override other sounds when stealth is detected.","stealth")
    return rows
end

local abilities={Stealth=1784,Vanish=1856,Prowl=5215,Shadowmeld=20580,
    ["Possible stealth"]=1784,["Possible prowl"]=5215}
local pingLabels={Attack="Attack",Warning="Warning",Assist="Assist",OnMyWay="On my way",
    NonThreat="Information",Threat="Threat",Unknown="Group ping"}
local function pingKit(e)
    local pin=e.ping
    if pin and pin.expires>time() then return pin.kit end
end
local function tooltip(tip,e,clickable)
    details(tip,e)
    local kit=pingKit(e)
    if kit then tip:AddLine("Ping • "..(pingLabels[kit] or kit),1,.82,.5) end
    local count,last=0,nil
    for _,r in ipairs(P.d.encounters or {}) do
        if r.guid==e.guid then count=count+1; last=r end
    end
    tip:AddLine(count..(count==1 and " encounter" or " encounters"))
    if last then tip:AddLine("Last encounter • "..date("%d %b %H:%M",last.at)) end
    if e.warning then tip:AddLine(e.warning) end
    if e.targeting and time()==e.at then tip:AddLine("Targeting you",1,.4,.4) end
    if clickable then
        local locked=P.read(InCombatLockdown)
        if not locked and e.guid and e.guid==P.read(UnitGUID,"target") then
            tip:AddLine("Left-click to ping this enemy")
        else
            tip:AddLine("Left-click row to target")
        end
        if locked then tip:AddLine("Shift+left-click to ping Attack on your current target") end
    elseif P.cfg.worldClick~=false and P.read(InCombatLockdown) then
        tip:AddLine("New targeting assignments unlock after combat.")
    end
    tip:AddLine("Right-click to manage")
end

-- Keep protected buttons off the movable HUD's parent/anchor chain. The panel
-- follows the first fixed button in lockdown, never the other way around.
-- Keep all three UIParent frames below Blizzard windows. Row hit areas
-- inherit the panel's level + 1, so target buttons must sit one level higher.
local trackerStrata,trackerLevel="LOW",1
local bindings={}
-- Forever /ping types 5 and 1 are informational and Attack. Secure actions
-- cannot be reassigned in combat, so reserve a modifier for the live target.
local infoPing="/ping [@target,nocombat,harm,nodead] 5"
local attackPing="/ping [@target,combat,harm,nodead] 1"
-- A bare /ping uses the receiver under the cursor. As on Blizzard unit
-- frames, pass the unit GUID straight to the native ping manager. Never
-- compare or save a restricted GUID, or put a nameplate token in a macro.
local plateAttack,plateInfo="/ping 1","/ping 5"
local function pingEnemy(self)
    local slot=bindings[self.trackerIndex]
    local e=slot and slot.enemy or self.pingEnemy
    if type(e)=="table" and e.plate and W.temporary[e.plate]==e then return e end
end
local function receiverInfo(self)
    local e=pingEnemy(self)
    if e then return {guid=UnitGUID(e.plate)} end
    return {}
end
local function receiver(frame,e)
    if not e and frame.GetTargetInfo~=receiverInfo then return end
    if frame.GetTargetInfo~=receiverInfo then
        frame.GetIsPingable=function(self) return pingEnemy(self)~=nil end
        frame.GetAllowRadialWheel=function() return true end
        frame.GetTargetInfo=receiverInfo
    end
    local enabled=e and true or nil
    if frame:GetAttribute("ping-receiver")~=enabled then frame:SetAttribute("ping-receiver",enabled) end
    frame.pingEnemy=e
end
local function plateTip(active,clickable)
    if not active then return "Enemy no longer visible" end
    if clickable then
        return P.read(InCombatLockdown) and "Left-click to ping Attack on this enemy" or "Left-click to ping this enemy"
    end
    return "Use your WoW ping key over this row to ping the enemy."
end
local function beforeTargetClick(self,button,down)
    if down or button~="LeftButton" or P.read(InCombatLockdown) then return end
    local slot=bindings[self.trackerIndex]
    if not slot then return end
    if slot.enemy.plate then
        self:SetAttribute("macrotext1",plateInfo)
        return
    end
    -- Read the actual target before /targetexact runs, not the last scan.
    if slot.enemy.guid and slot.enemy.guid==P.read(UnitGUID,"target") then
        self:SetAttribute("macrotext1",infoPing)
    end
end
local function afterTargetClick(self,button,down)
    if down or button~="LeftButton" or P.read(InCombatLockdown) then return end
    local slot=bindings[self.trackerIndex]
    if slot and slot.enemy.plate then
        self:SetAttribute("macrotext1",plateAttack)
    elseif slot and self:GetAttribute("macrotext1")==infoPing then
        self:SetAttribute("macrotext1","/targetexact "..slot.name)
    end
end
W.targets={}
local function createTargets()
    if W.targets[1] or P.read(InCombatLockdown) then return end
    for i=1,10 do
        local b=CreateFrame("Button",nil,UIParent,"SecureActionButtonTemplate")
        W.targets[i]=b
        b:Hide()
        b:SetFrameStrata(trackerStrata)
        b:SetFrameLevel(trackerLevel+2)
        b:RegisterForClicks("AnyDown","AnyUp")
        b:SetAttribute("useOnKeyDown",false)
        b.trackerIndex=i
        b:SetScript("PreClick",beforeTargetClick)
        b:SetScript("PostClick",afterTargetClick)
        b:HookScript("OnClick",function(_,button,down)
            if button=="RightButton" and not down and bindings[i] and not bindings[i].enemy.plate then menu(bindings[i].enemy) end
        end)
        b:SetScript("OnEnter",function(self)
            if not bindings[i] then return end
            GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
            local e=bindings[i].enemy
            if e.plate then GameTooltip:SetText(plateTip(pingEnemy(self),true))
            else tooltip(GameTooltip,e,true) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    end
end
local function clearBinding(i,b)
    b:Hide()
    receiver(b,nil)
    b:SetAttribute("type1",nil)
    b:SetAttribute("macrotext1",nil)
    b:SetAttribute("shift-type1",nil)
    b:SetAttribute("shift-macrotext1",nil)
    bindings[i]=nil
end
function W.clearTargets()
    if P.read(InCombatLockdown) then return end
    for i,b in ipairs(W.targets) do
        if bindings[i] then
            clearBinding(i,b)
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
            local plate=slot.enemy.plate
            receiver(b,plate and slot.enemy or nil)
            if not bindings[i] or bindings[i].name~=name or bindings[i].enemy.plate~=plate then
                b:SetAttribute("shift-type1","macro")
                b:SetAttribute("shift-macrotext1",plate and plateAttack or attackPing)
                b:SetAttribute("type1","macro")
                b:SetAttribute("macrotext1",plate and plateAttack or "/targetexact "..name)
            end
            slot.name=name
            bindings[i]=slot
            b:SetScale(f:GetScale())
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left,top-slot.y)
            b:SetSize(slot.width,slot.height)
            b:Show()
        elseif bindings[i] then
            clearBinding(i,b)
        end
    end
end

local style=P.UI.hud
local function enemyHeader(ui,w,count)
    if P.design then return P.design.panel(ui,{title="Threat Tracker",x=0,y=0,w=w,count=count}) end
    return ui:panelHeader(0,w,P.UI.panelIcons[3],"Threat Tracker",count>0 and count or "")
end

-- Keep target buttons and names in the same position as warnings come and go.
local function row(ui,e,y,w,preview,active,assignedName)
    local now,h=time(),style.row
    local age=math.max(0,now-e.at)
    local selected=preview and e.selected or e.guid and e.guid==W.units.target
    local name
    if P.design then
        local playerLevel=P.read(UnitLevel,"player")
        local danger=playerLevel and playerLevel>0 and e.level and e.level>playerLevel+2
        local kit=preview and e.samplePing or pingKit(e)
        local warning
        if active and e.warning and now-e.warned<15 then
            warning=e.warning.." "..(15-now+e.warned).."s"
        end
        h,name=P.design.threat(ui,{x=0,y=y,w=w,name=assignedName or e.name,color=color(e),age=age,
            level=level(e),danger=danger,selected=selected,targeting=age==0 and e.targeting,active=active,
            reason=e.reason,warning=warning,ping=kit and (pingLabels[kit] or kit),class=e.class})
    else
        if selected then ui:card(6,y,w-12,h,"active")
        elseif e.reason then ui:rowIndicator(0,y,h,"red") end
        ui:art("Strip",12,y+h,w-24,1,"track",-2,.35)
        local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[e.class]
        if coords then
            local icon=ui:art("Strip",14,y+(h-style.icon)/2,style.icon,style.icon,"white")
            icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
            icon:SetTexCoord(unpack(coords))
        else ui:icon("Battle",14,y+(h-style.icon)/2,style.icon,"sub") end
        local targeting=age==0 and e.targeting
        local warning=active and e.warning and now-e.warned<15
        local width=(not active or targeting) and w-198 or w-(warning and 130 or 82)
        local kit=preview and e.samplePing or pingKit(e)
        if kit then width=width-24 end
        name=ui:label(40,y,width,h,assignedName or e.name,style.body,color(e))
        if not e.plate and name:GetStringWidth()>width then
            local font,_,flags=name:GetFont()
            if font then name:SetFont(font,style.detail,flags) end
        end
        if kit then
            local x=44+math.min(width,math.ceil(name:GetStringWidth()))
            local atlas="Ping_Marker_Icon_"..kit
            if kit~="Unknown" and P.read(C_Texture and C_Texture.GetAtlasInfo,atlas) then
                ui:art("Chat",x,y+3,20,20,"white"):SetAtlas(atlas,false)
            else
                ui:icon(kit=="Attack" and "Battle" or "Chat",x+2,y+5,16,kit=="Attack" and "red" or "gold")
            end
        end
        if age>0 or not active then
            local r,g,b=name:GetTextColor()
            name:SetTextColor(r,g,b,active and math.max(.5,1-age/28) or .5)
        end
        if not active then ui:label(w-157,y,69,h,e.dead and "Dead" or "Last seen",style.detail,"dim","RIGHT")
        elseif targeting then ui:label(w-157,y,69,h,"Targets you",style.detail,"red","RIGHT") end
        local playerLevel=P.read(UnitLevel,"player")
        local danger=playerLevel and playerLevel>0 and e.level and e.level>playerLevel+2
        ui:label(w-36,y,26,h,level(e),style.body,danger and "red" or "white","RIGHT")
        if warning then
            local spell=abilities[e.warning]
            local texture=spell and P.read(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,spell)
            local x=w-85
            ui:art("Strip",x,y+4,18,18,"violet")
            local icon=ui:art("Strip",x+1,y+5,16,16,"violet",2)
            icon:SetTexture(texture or "Interface\\Icons\\Ability_Stealth")
            icon:SetTexCoord(.07,.93,.07,.93)
            local prefix=e.possible and "?" or ""
            ui:label(x+19,y,30,h,prefix..(15-now+e.warned).."s",style.detail,"violet","CENTER")
        end
    end
    if e.plate and active then
        -- A restricted name may be passed directly to a font string, never
        -- measured, compared, stored or used to build a macro.
        local ok,value=pcall(UnitName,e.plate)
        if ok and issecretvalue and issecretvalue(value) then
            pcall(name.SetText,name,value)
        end
    end
    if not preview then
        local hit
        if e.plate then
            hit=ui:hit(0,y,w,h,nil,plateTip(active,false))
        else
            hit=ui:hit(0,y,w,h,function(btn) if btn=="RightButton" then menu(e) end end,
                function(tip) tooltip(tip,e,false) end)
        end
        -- These ordinary row buttons also cover contacts added during
        -- lockdown, when secure click buttons cannot be moved or created.
        receiver(hit,e.plate and active and e or nil)
    end
    return h
end

local function sampleRows(now,warned)
    return {{name="Shadowfang",class="ROGUE",level=60,reason="Corpse camping",warning="Vanish",warned=warned,at=now,selected=true},
            {name="Frostbite",class="MAGE",level=58,reason="Ganking",at=now,samplePing="Attack"},
            {name="Bloodrage",class="WARRIOR",level=60,at=now,targeting=true}}
end

local function prominentWarning(ui,alert,y,w,now)
    if alert and alert.warning and now-alert.warned<3 and P.cfg.prominent~=false then
        ui:card(6,y+3,w-12,style.row,"raised")
        ui:label(14,y+3,w-28,style.row,alert.warning.."   •   "..alert.name,style.value,"violet","CENTER")
        return y+style.row+6
    end
    return y
end

-- Static rows only. Never assign targets or change live detection state.
function W.drawSample(ui,cfg)
    local now,w=time(),P.layout.width(3,cfg)
    local rows=sampleRows(now,now)
    if P.cfg.stealth==false then rows[1].warning=nil end
    if cfg.onlyKos then rows[3]=nil end
    if P.cfg.stealth~=false and P.cfg.infer==true then
        rows[#rows+1]={name="Nightleaf",class="DRUID",level=60,warning="Possible prowl",possible=true,warned=now-4,at=now-4}
    end
    if not cfg.onlyKos then
        for _,name in ipairs({"Ironhide","Sunfire","Farsight","Rime","Ashen","Oakheart","Starfall"}) do
            rows[#rows+1]={name=name,class="WARRIOR",level=60,at=now-2}
        end
    end
    local y,limit=enemyHeader(ui,w,#rows),math.min(#rows,cfg.worldRows or 8)
    for i=1,limit do y=y+row(ui,rows[i],y,w,true,true)+style.gap end
    if #rows>limit then
        ui:label(12,y,w-24,style.row,"+"..(#rows-limit).." more enemies",style.body,"sub")
        y=y+style.row
    end
    return prominentWarning(ui,rows[1],y,w,now)+style.gap
end

function W.draw()
    if P.layout.draft then return end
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
    local rows=W.rows()
    local now=time()
    local alert=W.alert
    if not pinned and (P.cfg.nearby==false or not P.layout.visible(3) or (#rows==0 and P.cfg.worldHideEmpty)) then
        W.clearTargets()
        f:Hide()
        if P.d.live then W.menu:Hide() end
        return
    end
    if pinned then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT",W.targets[1],"TOPLEFT",0,pinned.y)
    else
        P.layout.place(f,3,P.cfg,P.hud)
    end
    local ui,w=f.ui,P.layout.width(3,P.cfg)
    ui:begin()
    local y=enemyHeader(ui,w,#rows)
    if #rows==0 and not pinned then
        local message=P.cfg.onlyKos and "No matching enemies detected" or "No enemies detected"
        local stats=W.plateStats
        if not P.cfg.onlyKos and stats and (stats.unknownPlayer>0 or stats.unknownTeam>0) then
            message="Some nameplates cannot be identified"
        end
        ui:label(14,y,w-28,style.row,message,style.body,"sub")
        y=y+style.row
    end
    local slots,used,live={},{},{}
    for _,e in ipairs(rows) do live[e.guid or e]=e end
    if pinned then
        -- A ping-only macro has no fixed target. Reuse an empty receiver
        -- for a new plate without moving or changing any protected button.
        local reserved={}
        for _,slot in ipairs(bindings) do reserved[slot.enemy]=true end
        for _,slot in ipairs(bindings) do
            local current=live[slot.enemy.guid or slot.enemy]
            if not current and slot.enemy.plate then
                for _,candidate in ipairs(rows) do
                    if candidate.plate and not reserved[candidate] then
                        current=candidate
                        reserved[candidate]=true
                        break
                    end
                end
            end
            if current then
                slot.enemy=current
                if current.plate then slot.name=current.name end
            end
            used[slot.enemy]=true
            y=slot.y+row(ui,slot.enemy,slot.y,w,false,current~=nil,slot.name)+style.gap
        end
    end
    local drawn,extra=0,0
    local capacity=math.max(1,(P.cfg.worldRows or 8)-(pinned and #bindings or 0))
    local canBind=not locked and P.cfg.worldClick~=false
    for _,e in ipairs(rows) do
        if not used[e] then
            if drawn<capacity then
                local h=row(ui,e,y,w,false,true)
                if canBind and (e.plate or e.name:match("^[%a\128-\255 '%-]+$")) then
                    slots[#slots+1]={enemy=e,y=y,width=w,height=h}
                end
                y=y+h+style.gap
                drawn=drawn+1
            else extra=extra+1 end
        end
    end
    if extra>0 then ui:label(12,y,w-24,style.row,"+"..extra.." more enemies",style.body,"sub"); y=y+style.row end
    y=prominentWarning(ui,alert,y,w,now)
    if W.nameplatesOff() then
        ui:label(14,y,w-28,style.row,"Nameplates off • Threat Tracker → Tracking",style.body,"gold","CENTER")
        y=y+style.row
    end
    f:SetSize(w,y+style.gap)
    ui:finish()
    f:Show()
    if not locked then
        if #slots>0 then bind(slots) else W.clearTargets() end
    end
end
function W.setup(fixedPanel)
    W.start()
    createTargets()
    local f=fixedPanel("ForeverPvPNearby",P.objectives.hudWidth,40)
    W.panel=f
    f.ui=P.UI.canvas(f,true)
    f:Hide()
    f:SetFrameStrata(trackerStrata)
    f:SetFrameLevel(trackerLevel)
    W.menu=fixedPanel("ForeverPvPEnemyMenu",contextWidth,140)
    setupMenu(W.menu)
    W.menu:SetFrameStrata(trackerStrata)
    W.menu:SetFrameLevel(trackerLevel+3)
    W.dropdown=CreateFrame("Frame",nil,P.window)
    setupMenu(W.dropdown)
    W.selectSearch()
end

-- A design can draw its own search field. Give each custom text color
-- its own edit box, leaving the native input template intact.
local searchBoxes={}
function W.selectSearch()
    local style=P.design and (P.design.light or P.design.plainSearch) and P.design.key or false
    if W.search then
        W.search:ClearFocus()
        W.search:Hide()
    end
    if searchBoxes[style] then
        W.search=searchBoxes[style]
        return
    end
    local template
    if not style then template="InputBoxTemplate" end
    local search=CreateFrame("EditBox",nil,P.window.body,template)
    if style then
        search:SetFontObject(GameFontHighlight)
        search:SetTextColor(P.UI.rgb("text"))
        search:SetTextInsets(6,6,0,0)
    end
    W.search,searchBoxes[style]=search,search
    search:SetAutoFocus(false)
    search:SetText("")
    search:SetSize(180,30)
    search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    search:SetScript("OnTextChanged",function(_,user) if user then W.searchChanged() end end)
    search:Hide()
end
