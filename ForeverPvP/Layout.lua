local _,P=...
local O=P.objectives
local L={}
P.layout=L

-- Missing overrides use the same defaults on new and existing accounts.
L.areas={
    {"world","Open world",true,false,true},
    {"city","Capital cities",true,false,false},
    {"pvp","Battlegrounds",true,true,false},
    {"party","Dungeons",false,false,false},
    {"raid","Raids",false,false,false},
}
local defaults={}
for _,area in ipairs(L.areas) do defaults[area[1]]=area end
local capitals={["Stormwind City"]=true,Stormwind=true,Ironforge=true,Darnassus=true,
    Orgrimmar=true,Undercity=true,["Thunder Bluff"]=true}
function L.area()
    local inside,kind=P.read(IsInInstance)
    if not kind then kind=select(2,P.read(GetInstanceInfo)) end
    if kind=="party" or kind=="raid" or kind=="pvp" then return kind end
    if P.d and P.d.live then return "pvp" end
    if inside and (not kind or kind=="none") then return "party" end
    local id=P.read(C_Map and C_Map.GetBestMapForUnit,"player")
    if (type(id)=="number" and id>=1453 and id<=1458) or capitals[P.read(GetRealZoneText)] then return "city" end
    return "world"
end
function L.enabled(i,area,cfg)
    local visibility=(cfg or P.cfg).visibility
    local overrides=visibility and visibility[area]
    if overrides and overrides[i]~=nil then return overrides[i] end
    return defaults[area][i+2]
end
function L.toggleArea(cfg,i,area)
    local enabled=L.enabled(i,area,cfg)
    cfg.visibility=cfg.visibility or {}
    cfg.visibility[area]=cfg.visibility[area] or {}
    cfg.visibility[area][i]=not enabled
end
function L.visible(i)
    return L.enabled(i,L.area())
end

-- Layout drafts contain only these account settings. Combat, tracking, audio and
-- other settings always use the saved table, even while a sample is on screen.
local gridStep=32
local keys={"snapGrid","snapPanels","scale","hudScale","callScale","worldScale","hidden","showReputation","x","y",
    "showAnnouncements","separateAnnouncements","callX","callY",
    "nearby","worldFree","worldX","worldY","worldRows","onlyKos"}
local panels={
    {name="HUD",scale="hudScale",x="x",y="y"},
    {name="Calls",scale="callScale",x="callX",y="callY",free="separateAnnouncements"},
    {name="Enemies",scale="worldScale",x="worldX",y="worldY",free="worldFree"},
}
-- Old profiles store a single scale. Leave it as the fallback for untouched panels.
function L.scale(i,cfg)
    return cfg[panels[i].scale] or cfg.scale or 1
end
local maps={
    {"ab","Arathi Basin","Blacksmith defended","1240 / 980"},
    {"av","Alterac Valley","Tower Point assaulted"},
    {"wsg","Warsong Gulch","Flag returned","2 / 1"},
    {"di","Darkspear Islands","Battle has begun"},
}
local states={"Small","Score","Objectives","Announcements","Waiting","Estimated",
    "Countdown","Starting","AFK","Inactive","Win","Loss","Partial","Unknown","Outside battle"}
-- Saved IDs predate Score. View 3 is the match summary.
L.views={[1]="Small",[4]="Score",[2]="Objectives"}
function L.nextView(current)
    if current==1 then return 4 end
    if current==4 then return 2 end
    return 1
end

local function sample(map,state,cfg)
    local m={map=map[2],events={{text=map[3],at=time()}},duration=812,bars=map[4],
        killingBlows=8,honorableKills=42,deaths=3,damageDone=124820,healingDone=12460,
        honorGained=380,rp=90,layout=cfg}
    if state=="Waiting" or state=="Estimated" or state=="Countdown" or state=="Starting" then
        m.duration,m.honorGained,m.bars,m.events=0,0,nil,{}
        m.waiting=state=="Waiting"
        m.estimatedStart=state=="Estimated"
        m.previewSeconds=m.estimatedStart and 60 or state=="Countdown" and 45 or state=="Starting" and 8 or nil
    else
        O.preview(m)
        m.debugAnnouncements=state=="Announcements"
        if state=="Objectives" or m.debugAnnouncements then O.previewAnnouncements(m) end
        if state=="AFK" then m.warning="AFK est. 00:45"
        elseif state=="Inactive" then m.warning="PvP! 00:20"
        elseif state=="Win" or state=="Loss" or state=="Partial" or state=="Unknown" then m.result=state end
    end
    return m,m.result and 3 or state=="Small" and 1 or state=="Score" and 4 or 2
end

-- Identical screen-relative anchors for samples and gameplay, including old saves.
function L.place(f,i,cfg,hud)
    local p=panels[i]
    f:ClearAllPoints()
    f:SetScale(L.scale(i,cfg))
    if i==3 and not cfg.worldFree and hud:IsShown() and not cfg.hidden then
        f:SetPoint("TOP",hud,"BOTTOM",0,-4)
    elseif cfg[p.x] and cfg[p.y] then
        f:SetPoint("TOP",UIParent,"CENTER",cfg[p.x],cfg[p.y])
    elseif i==1 then f:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-55,-195)
    elseif i==2 then f:SetPoint("TOP",UIParent,"TOP",0,-36)
    else f:SetPoint("TOP",UIParent,"CENTER",320,180) end
end
function L.coordinates(f)
    local scale=f:GetScale()
    return f:GetCenter()-UIParent:GetWidth()/(2*scale),f:GetTop()-UIParent:GetHeight()/(2*scale)
end

local function free(i)
    local key=panels[i].free
    return not key or L.draft[key]
end
local function copy(from,to)
    for _,key in ipairs(keys) do to[key]=from[key] end
    -- Copy sparse overrides, including explicit false values, without aliasing saved rows.
    to.visibility=nil
    if from.visibility then
        to.visibility={}
        for area,row in pairs(from.visibility) do
            local values={}
            for i,on in pairs(row) do values[i]=on end
            to.visibility[area]=values
        end
    end
end
local function selectPanel(i)
    L.selected=i
    if i==3 then L.state="Outside battle"
    elseif i==2 then L.state="Objectives"
    elseif L.state=="Outside battle" then L.state=L.views[P.cfg.bgView] or "Objectives" end
end
local function drawGrid()
    local ui=L.grid.ui
    ui:begin()
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    for x=w/2%gridStep,w,gridStep do ui:art("Strip",x,0,1,h,"sub",0,.14) end
    for y=h/2%gridStep,h,gridStep do ui:art("Strip",0,y,w,1,"sub",0,.14) end
    ui:art("Strip",w/2,0,1,h,"mint",1,.6)
    ui:art("Strip",0,h/2,w,1,"mint",1,.6)
    ui:finish()
end
local function drawSample(i,visible)
    local f,cfg=L.frames[i],L.draft
    local ui=f.ui
    ui:begin()
    local width=i==2 and O.announcementWidth or O.hudWidth
    local height
    if i==1 then height=L.drawHUD(ui,L.match,L.view,cfg)
    elseif i==2 then height=L.drawCalls(ui,L.match)
    else height=P.world.drawSample(ui,cfg) end
    local accent=i==L.selected and "mint" or "sub"
    ui:art("Strip",0,0,width,1,accent,3)
    ui:art("Strip",0,height-1,width,1,accent,3)
    ui:art("Strip",0,0,1,height,accent,3)
    ui:art("Strip",width-1,0,1,height,accent,3)
    f:SetSize(width,height)
    ui:finish()
    f:SetAlpha(visible and 1 or .55)
    L.place(f,i,cfg,L.frames[1])
    f:Show()
end
local function scene()
    local cfg=L.draft
    local state=L.state
    if state=="Outside battle" then
        L.match,L.view=nil,1
    else
        L.match,L.view=sample(maps[L.map],state,cfg)
    end
    drawSample(1,not cfg.hidden)
    if L.match and cfg.separateAnnouncements and not L.match.result then
        drawSample(2,cfg.showAnnouncements~=false or L.match.debugAnnouncements)
    else L.frames[2]:Hide() end
    if not L.match then drawSample(3,cfg.nearby~=false)
    else L.frames[3]:Hide() end
    L.frames[L.selected]:Raise()
end

local width,height=390,606
local function closePicker()
    L.picker:Hide()
    L.picking=nil
end

local function clamp(f,sx,sy)
    local scale,w,h=f:GetScale(),f:GetWidth(),f:GetHeight()
    local right=math.max(0,(UIParent:GetWidth()/scale-w)/2)
    local top=UIParent:GetHeight()/(2*scale)
    return math.max(-right,math.min(right,sx)),math.min(top,math.max(h-top,sy))
end

local minScale,maxScale=50,200
local function panelScale(percent)
    return math.max(minScale,math.min(maxScale,math.floor(percent+.5)))/100
end

-- Share the edit box between coordinates and the scale percentage.
local function finishInput(apply)
    local key=L.editKey
    if not key then return end
    local field=L.input
    L.editKey=nil
    local text=field:GetText()
    field:ClearFocus()
    field:Hide()
    if not apply or not L.draft or text==L.originalText then return end
    if key=="scale" then text=text:gsub("%%%s*$","") end
    local value=text:match("^%s*[+-]?%d+%.?%d*%s*$") and tonumber(text)
    if not value then return end
    if key=="scale" then
        L.draft[panels[L.selected].scale]=panelScale(value)
        return true
    end
    local f,p=L.frames[L.selected],panels[L.selected]
    local x,y=L.coordinates(f)
    if key==1 then x=value else y=value end
    L.draft[p.x],L.draft[p.y]=clamp(f,x,y)
    L.place(f,L.selected,L.draft)
    return true
end

local function editValue(n)
    if finishInput(true) then L.refresh() end
    closePicker()
    local x,y=L.coordinates(L.frames[L.selected])
    local field=L.input
    L.editKey=n
    field:ClearAllPoints()
    if n=="scale" then
        field:SetPoint("TOPLEFT",301,-261)
        L.originalText=string.format("%.0f",L.scale(L.selected,L.draft)*100)
    else
        field:SetPoint("TOPLEFT",46+(n-1)*136,-432)
        L.originalText=string.format("%.0f",n==1 and x or y)
    end
    field:SetText(L.originalText)
    field:Show()
    field:SetFocus()
    field:HighlightText()
end

-- The two-column state list fits within the editor even at minimum UI scale.
local function openPicker(key)
    if finishInput(true) then L.refresh() end
    local f=L.picker
    if key==L.picking then closePicker(); return end
    L.picking=key
    local map=key=="Map"
    local values=map and maps or L.selected==2 and {"Objectives","Announcements"} or states
    local cols=map and 1 or 2
    local rows=math.ceil(#values/cols)
    local w=map and 188 or 358
    f:SetSize(w,rows*29+10)
    local ui=f.ui
    ui:begin()
    ui:art("Strip",0,0,w,rows*29+10,"track",-7)
    ui:art("Strip",1,1,w-2,rows*29+8,"nav",-6)
    for n,v in ipairs(values) do
        local name=map and v[2] or v
        local active=map and L.map==n or not map and L.state==name
        local span=(w-10)/cols
        local x,y=5+math.floor((n-1)/rows)*span,5+(n-1)%rows*29
        if active then
            ui:card(x,y,span,29,"active")
            ui:icon("Check",x+span-22,y+8,13,"mint")
        end
        ui:label(x+9,y,span-33,29,name,12,active and "mint" or "text")
        ui:hit(x,y,span,29,function()
            if map then
                L.map=n
                if L.state=="Outside battle" then L.state=L.views[P.cfg.bgView] or "Objectives" end
            else L.state=name end
            L.refresh()
        end)
    end
    ui:finish()
    f:Show()
end

local function controls()
    closePicker()
    local ui,cfg,i=L.window.ui,L.draft,L.selected
    local p=panels[i]
    ui:begin()
    local function change(fn)
        return function() finishInput(true); fn(); L.refresh() end
    end
    ui:icon("Settings",18,15,18,"mint")
    ui:label(45,6,190,36,"Edit HUD",18)
    ui:button(266,10,108,27,"Diagnostics",L.diagnostics)
    local scene=L.match and O.scene(L.match.map) or "Watch"
    ui:art(scene,0,47,width,88,"white",-7)
    ui:art("Strip",0,47,width,88,"bg",-6,.70)
    ui:label(16,51,190,25,i==3 and "SAMPLE" or "SAMPLE MAP",11,"mint")
    if i~=3 then ui:label(212,51,162,25,"SAMPLE STATE",11,"mint") end
    local function picker(key,x,w,value)
        ui:card(x,80,w,36,"raised")
        ui:label(x+10,80,w-36,36,value,13)
        ui:icon("Right",x+w-22,92,12,"mint"):SetTexCoord(0,1,1,1,0,0,1,0)
        ui:hit(x,80,w,36,function() openPicker(key) end,key)
    end
    if i==3 then
        ui:card(16,80,358,36,"card")
        ui:label(27,80,336,36,"Open world   •   Nearby enemies",13)
    else
        picker("Map",16,188,maps[L.map][2])
        picker("State",212,162,L.state)
    end
    for n,panel in ipairs(panels) do
        local x=16+(n-1)*121
        local selected=n==i
        ui:card(x,147,116,34,selected and "mint" or "raised")
        ui:icon(({"Overview","Call","Battle"})[n],x+13,157,14,selected and "bg" or "sub")
        ui:label(x+33,147,79,34,panel.name,13,selected and "bg" or "text","CENTER")
        ui:hit(x,147,116,34,change(function() selectPanel(n) end))
    end
    ui:art("Strip",16,220,358,1,"track")
    for n,title in ipairs({"Layout","Visibility"}) do
        local x=16+(n-1)*179
        local selected=L.showAreas==(n==2)
        ui:label(x,185,179,34,title,13,selected and "mint" or "sub","CENTER")
        if selected then ui:art("Strip",x,219,179,2,"mint") end
        ui:hit(x,185,179,34,function() finishInput(true); L.showAreas=n==2; controls() end)
    end
    local function switch(x,y,w,h,title,on,fn)
        ui:label(x+6,y,w-49,h,title,w<180 and 12 or 13,on and "text" or "sub")
        local left,top=x+w-39,y+(h-18)/2
        ui:card(left,top,34,18,on and "mint" or "track",-3)
        ui:card(left+(on and 18 or 3),top+3,13,12,on and "bg" or "sub",-2)
        ui:hit(x,y,w,h,change(fn))
    end
    local y=229
    local function toggle(title,on,fn)
        switch(16,y,358,30,title,on,fn)
        y=y+32
    end
    local function choices(title,items,value,fn)
        ui:label(22,y,103,30,title,13,"sub")
        local span=246/#items
        for n,item in ipairs(items) do
            local x=128+(n-1)*span
            local active=value==item[1]
            ui:card(x,y,span-3,30,active and "active" or "raised")
            ui:label(x,y,span-3,30,item[2],12,active and "mint" or "text","CENTER")
            ui:hit(x,y,span-3,30,change(function() fn(item[1]) end))
        end
        y=y+34
    end
    if i==1 then toggle("Gameplay HUD",not cfg.hidden,function() cfg.hidden=not cfg.hidden end)
    elseif i==2 then toggle("Announcements",cfg.showAnnouncements~=false,function() cfg.showAnnouncements=cfg.showAnnouncements==false end)
    else toggle("Nearby enemies",cfg.nearby~=false,function() cfg.nearby=cfg.nearby==false end) end
    if L.showAreas then
        L.scaleSlider:Hide()
        ui:label(22,263,344,26,"SHOW IN",11,"mint")
        for n,area in ipairs(L.areas) do
            local key=area[1]
            switch(16+((n-1)%2)*180,292+math.floor((n-1)/2)*33,178,30,
                area[2],L.enabled(i,key,cfg),function() L.toggleArea(cfg,i,key) end)
        end
    else
        if i==2 and not cfg.separateAnnouncements then
            L.scaleSlider:Hide()
            ui:label(22,y,344,30,"Inline calls use the HUD scale.",13,"sub")
        else
            local percent=math.floor(L.scale(i,cfg)*100+.5)
            ui:label(22,y,103,30,"Panel scale",13,"sub")
            L.scaleSlider.syncing=true
            L.scaleSlider:SetValue(percent)
            L.scaleSlider.syncing=false
            L.scaleSlider:Show()
            ui:card(301,y,70,30,"raised")
            ui:label(301,y,70,30,percent.."%",13,"mint","CENTER")
            ui:hit(301,y,70,30,function() editValue("scale") end,"Edit scale (50–200%)")
        end
        y=y+34
        if i==1 then
            toggle("Reputation",cfg.showReputation,function() cfg.showReputation=not cfg.showReputation end)
        elseif i==2 then
            choices("Placement",{{false,"Inline"},{true,"Separate"}},not not cfg.separateAnnouncements,function(v) cfg.separateAnnouncements=v end)
            ui:label(22,y,344,30,cfg.separateAnnouncements and "Shown independently of the battle view." or "Choose Separate to resize calls independently.",12,"sub")
        else
            choices("Placement",{{false,"Attached"},{true,"Separate"}},not not cfg.worldFree,function(v) cfg.worldFree=v end)
            choices("Visible rows",{{4,"4"},{6,"6"},{8,"8"},{10,"10"}},cfg.worldRows or 8,function(v) cfg.worldRows=v end)
            toggle("Kill on Sight only",cfg.onlyKos,function() cfg.onlyKos=not cfg.onlyKos end)
        end
    end
    ui:art("Strip",16,400,358,1,"track")
    ui:label(22,403,180,25,"POSITION",11,"mint")
    if free(i) then
        local x,y=L.coordinates(L.frames[i])
        ui:label(204,403,164,25,"Shift-click for ±10",11,"sub","RIGHT")
        for n,axis in ipairs({"X","Y"}) do
            local left=16+(n-1)*136
            ui:card(left,432,130,32,"card")
            ui:label(left+30,432,70,32,string.format("%s  %.0f",axis,n==1 and x or y),12,"text","CENTER")
            ui:hit(left+30,432,70,32,function() editValue(n) end,"Edit "..axis)
            for _,d in ipairs({-1,1}) do
                local bx=left+(d==1 and 100 or 0)
                ui:card(bx,432,30,32,"raised")
                ui:icon(d==1 and "Plus" or "Minus",bx+9,442,12,"mint")
                ui:hit(bx,432,30,32,change(function()
                    local x,y=L.coordinates(L.frames[i])
                    local delta=d*(P.read(IsShiftKeyDown) and 10 or 1)
                    cfg[p.x],cfg[p.y]=x+(n==1 and delta or 0),y+(n==2 and delta or 0)
                end),n==1 and (d==1 and "Right" or "Left") or (d==1 and "Up" or "Down"))
            end
        end
        ui:button(288,432,86,32,"Reset",change(function() cfg[p.x],cfg[p.y]=nil,nil end))
    else
        ui:label(22,432,226,32,"Position follows the HUD.",12,"sub")
        ui:button(252,432,122,32,"Select HUD",change(function() L.selected=1 end))
    end
    switch(16,474,80,34,"Grid",L.showGrid,function()
        L.showGrid=not L.showGrid
        if L.showGrid then drawGrid(); L.grid:Show() else L.grid:Hide() end
    end)
    switch(96,474,130,34,"Snap to grid",cfg.snapGrid,function()
        cfg.snapGrid=not cfg.snapGrid
        if cfg.snapGrid then cfg.snapPanels=false; L.showGrid=true; drawGrid(); L.grid:Show() end
    end)
    switch(226,474,148,34,"Snap to panels",cfg.snapPanels,function()
        cfg.snapPanels=not cfg.snapPanels
        if cfg.snapPanels then cfg.snapGrid=false end
    end)
    ui:art("Strip",16,526,358,1,"track")
    ui:button(16,550,175,38,"Cancel",function() L.close(false) end)
    ui:button(199,550,175,38,"Save",function() L.close(true) end,true)
    ui:finish()
end

function L.update()
    if P.d.live~=L.live or P.read(InCombatLockdown) then
        L.close(false,true)
    elseif L.match and L.match.debugAnnouncements and not L.moving and not L.resizing then
        drawSample(1,not L.draft.hidden)
        if L.draft.separateAnnouncements then drawSample(2,true) end
    end
end

function L.refresh()
    scene()
    controls()
end

-- Compare edges in the moving panel’s coordinate system.
local function align(center,size,other,span,limit,fallback)
    local best=fallback
    local function consider(target)
        local distance=math.abs(target-center)
        if distance<=limit then best,limit=target,distance end
    end
    consider(other)
    for _,sign in ipairs({-1,1}) do
        local edge=other+sign*span/2
        consider(edge-size/2)
        consider(edge+size/2)
    end
    return best
end

local function destination(f)
    local x,y=L.coordinates(f)
    local cfg=L.draft
    if not (cfg.snapGrid or cfg.snapPanels) then return x,y end
    local scale=f:GetScale()
    local w,h=f:GetWidth(),f:GetHeight()
    local sx,sy=x,y
    if cfg.snapGrid then
        local step=gridStep/scale
        sx=math.floor(x/step+.5)*step
        sy=math.floor(y/step+.5)*step
    elseif cfg.snapPanels then
        local limit=10/scale
        for i,other in ipairs(L.frames) do
            if other~=f and other:IsShown() and free(i) then
                local ox,oy=L.coordinates(other)
                local ratio=other:GetScale()/scale
                ox,oy=ox*ratio,oy*ratio
                local ow,oh=other:GetWidth()*ratio,other:GetHeight()*ratio
                if math.abs(x-ox)<=(w+ow)/2+limit and math.abs(y-h/2-oy+oh/2)<=(h+oh)/2+limit then
                    sx=align(x,w,ox,ow,limit,sx)
                    sy=align(y-h/2,h,oy-oh/2,oh,limit,sy-h/2)+h/2
                end
            end
        end
    end
    return clamp(f,sx,sy)
end

local function guide(f)
    local x,y=destination(f)
    local frame=L.guide
    frame:ClearAllPoints()
    frame:SetPoint("TOP",UIParent,"CENTER",x,y)
end

local function stopResize()
    if not L.resizing then return end
    L.resizing:SetScript("OnUpdate",nil)
    L.resizing=nil
end

local function resizeHandle(f,i)
    local grip=CreateFrame("Button",nil,f)
    f.grip=grip
    grip:SetPoint("BOTTOMRIGHT")
    grip:SetSize(20,20)
    grip:SetFrameLevel(f:GetFrameLevel()+5)
    grip:RegisterForDrag("LeftButton")
    for n=1,3 do
        local bar=grip:CreateTexture(nil,"OVERLAY")
        bar:SetPoint("BOTTOMRIGHT",-3,-3-(n-1)*4)
        bar:SetSize(18-n*4,2)
        bar:SetColorTexture(.38,.9,.78,1)
    end
    grip:SetScript("OnDragStart",function()
        if not L.draft or L.moving then return end
        finishInput(true)
        L.selected,L.showAreas=i,false
        L.refresh()
        local startX,startY=GetCursorPosition()
        local scale,uiScale=f:GetScale(),UIParent:GetEffectiveScale()
        local x,y=L.coordinates(f)
        local w,h=f:GetWidth(),f:GetHeight()
        local left,top=(x-w/2)*scale,y*scale
        local p=panels[i]
        -- Attached enemies expand symmetrically around the HUD anchor.
        local span=free(i) and w or w/2
        L.resizing=grip
        grip:SetScript("OnUpdate",function()
            local cx,cy=GetCursorPosition()
            local delta=((cx-startX)*span+(startY-cy)*h)/(uiScale*(span*span+h*h))
            local nextScale=panelScale((scale+delta)*100)
            if nextScale==L.scale(i,L.draft) then return end
            L.draft[p.scale]=nextScale
            if free(i) then
                L.draft[p.x],L.draft[p.y]=left/nextScale+w/2,top/nextScale
            end
            L.place(f,i,L.draft,L.frames[1])
            controls()
        end)
    end)
    grip:SetScript("OnDragStop",stopResize)
    grip:SetScript("OnHide",function() if L.resizing==grip then stopResize() end end)
    grip:Show()
end

local function mover(f,i)
    f.ui=P.UI.canvas(f,true)
    f.ui.readOnly=true
    f.ui.hit=function() end
    f:SetFrameStrata("DIALOG")
    resizeHandle(f,i)
    f:SetScript("OnMouseDown",function()
        if finishInput(true) then L.refresh() end
        closePicker()
        if L.selected==i then return end
        if i==2 then selectPanel(i) else L.selected=i end
        L.refresh()
    end)
    f:SetScript("OnDragStart",function()
        if not free(i) then return end
        f:StartMoving()
        L.moving=i
        if L.draft.snapGrid or L.draft.snapPanels then
            local w,h=f:GetWidth(),f:GetHeight()
            local frame=L.guide
            frame:SetScale(f:GetScale())
            frame:SetSize(w,h)
            local ui=frame.ui
            ui:begin()
            ui:art("Strip",0,0,w,2,"mint")
            ui:art("Strip",0,h-2,w,2,"mint")
            ui:art("Strip",0,0,2,h,"mint")
            ui:art("Strip",w-2,0,2,h,"mint")
            ui:finish()
            guide(f)
            frame:Show()
            f:SetScript("OnUpdate",guide)
        end
    end)
    f:SetScript("OnDragStop",function()
        if L.moving~=i then return end
        f:SetScript("OnUpdate",nil)
        L.guide:Hide()
        L.moving=nil
        f:StopMovingOrSizing()
        local p=panels[i]
        L.draft[p.x],L.draft[p.y]=destination(f)
        L.refresh()
    end)
    f:Hide()
end

function L.setup(panel,drawHUD,drawCalls,openTeams)
    L.drawHUD,L.drawCalls,L.openTeams=drawHUD,drawCalls,openTeams
    local f=panel("ForeverPvPLayout",width,height)
    L.window=f
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    local slider=CreateFrame("Slider",nil,f)
    L.scaleSlider=slider
    slider:SetOrientation("HORIZONTAL")
    slider:SetPoint("TOPLEFT",128,-261)
    slider:SetSize(162,30)
    slider:SetFrameLevel(f:GetFrameLevel()+4)
    slider:SetMinMaxValues(minScale,maxScale)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    slider:EnableMouse(true)
    local track=slider:CreateTexture(nil,"BACKGROUND")
    track:SetPoint("CENTER")
    track:SetSize(160,4)
    track:SetColorTexture(.15,.23,.33,1)
    local thumb=slider:CreateTexture(nil,"ARTWORK")
    thumb:SetSize(10,18)
    thumb:SetColorTexture(.31,.82,.73,1)
    slider:SetThumbTexture(thumb)
    slider:SetScript("OnValueChanged",function(self,v)
        if self.syncing or not L.draft then return end
        finishInput(true)
        L.draft[panels[L.selected].scale]=panelScale(v)
        L.refresh()
    end)
    local input=CreateFrame("EditBox",nil,f)
    L.input=input
    input:SetAutoFocus(false)
    input:SetSize(70,32)
    input:SetFrameLevel(f:GetFrameLevel()+5)
    input:SetFontObject(GameFontHighlight)
    input:SetJustifyH("CENTER")
    input:SetMaxLetters(12)
    local backdrop=input:CreateTexture(nil,"BACKGROUND")
    backdrop:SetAllPoints()
    backdrop:SetColorTexture(.09,.24,.28,1)
    input:SetScript("OnEnterPressed",function() finishInput(true); L.refresh() end)
    input:SetScript("OnEscapePressed",function() finishInput(false) end)
    input:SetScript("OnTabPressed",function()
        if L.editKey=="scale" then finishInput(true); L.refresh()
        else editValue(3-L.editKey) end
    end)
    input:SetScript("OnEditFocusLost",function()
        if L.editKey then finishInput(true); L.refresh() end
    end)
    input:Hide()
    f.ui=P.UI.canvas(f)
    f:Hide()
    f:SetScript("OnHide",function() if L.draft then L.close(false) end end)
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent",function() if L.draft then L.close(false,true) end end)
    L.picker=CreateFrame("Frame",nil,f)
    L.picker:SetPoint("TOPLEFT",16,-118)
    L.picker:SetFrameLevel(f:GetFrameLevel()+10)
    L.picker:EnableMouse(true)
    L.picker.ui=P.UI.canvas(L.picker,true)
    L.picker:Hide()
    f:SetScript("OnMouseDown",function() closePicker(); if finishInput(true) then L.refresh() end end)
    -- Dismiss an open list when clicking elsewhere in the game.
    if pcall(L.picker.RegisterEvent,L.picker,"GLOBAL_MOUSE_DOWN") then
        L.picker:SetScript("OnEvent",function(self)
            if L.picking and not L.window:IsMouseOver() and not self:IsMouseOver() then closePicker() end
        end)
    end
    L.grid=CreateFrame("Frame",nil,UIParent)
    L.grid:SetAllPoints(UIParent)
    L.grid:SetFrameStrata("HIGH")
    L.grid.ui=P.UI.canvas(L.grid,true)
    L.grid:Hide()
    L.guide=CreateFrame("Frame",nil,UIParent)
    L.guide:SetFrameStrata("FULLSCREEN")
    L.guide.ui=P.UI.canvas(L.guide,true)
    L.guide:Hide()
    L.frames={}
    for i=1,#panels do
        local sample=panel(nil,1,1)
        mover(sample,i)
        L.frames[i]=sample
    end
end

function L.open(i)
    if P.read(InCombatLockdown) then print("Forever PvP • Edit the HUD after combat."); return end
    if L.draft then return end
    L.returnToWindow=P.window:IsShown()
    L.returnToTeams=P.teams and P.teams:IsShown()
    L.returnToCopy=P.copy and P.copy:IsShown()
    if L.returnToTeams then P.teams:Hide() end
    if L.returnToCopy then P.copy:Hide() end
    L.live=P.d.live
    L.showAreas=false
    L.draft={}
    copy(P.cfg,L.draft)
    -- Older layouts preferred panel alignment when both were enabled.
    if L.draft.snapPanels then L.draft.snapGrid=false end
    L.map,L.state=1,L.views[P.cfg.bgView] or "Objectives"
    selectPanel(i or 1)
    P.window:Hide()
    P.world.menu:Hide()
    P.world.clearTargets()
    O.beginCalls()
    O.endCalls()
    P.hud:Hide()
    P.announcementPanel:Hide()
    P.world.panel:Hide()
    L.window:ClearAllPoints()
    L.window:SetPoint("CENTER",UIParent,"CENTER",0,0)
    L.window:SetScale(math.min(1,(UIParent:GetHeight()-16)/height,(UIParent:GetWidth()-16)/width))
    if L.showGrid or L.draft.snapGrid then L.showGrid=true; drawGrid(); L.grid:Show() end
    L.window:Show()
    L.refresh()
end

function L.close(save,stayClosed)
    if not L.draft then return end
    stopResize()
    finishInput(save)
    if L.moving then
        L.frames[L.moving]:SetScript("OnUpdate",nil)
        L.frames[L.moving]:StopMovingOrSizing()
        L.guide:Hide()
        L.moving=nil
    end
    if save and not P.read(InCombatLockdown) then
        copy(L.draft,P.cfg)
        P.place()
    end
    L.draft,L.match,L.live=nil,nil,nil
    if P.copy then P.copy:Hide() end
    closePicker()
    L.window:Hide()
    L.grid:Hide()
    for _,f in ipairs(L.frames) do f:Hide() end
    if not stayClosed then
        if L.returnToWindow then P.window:Show(); P.refresh() end
        if L.returnToTeams and P.d.live and not P.d.live.result then L.openTeams() end
        if L.returnToCopy then P.copy:Show() end
    end
    P.render()
end
