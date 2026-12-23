local addon,P=...
local media="Interface\\AddOns\\"..addon.."\\Media\\"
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

-- Samples read the saved panel preferences, but Save only writes layout keys.
local gridStep=32
local keys={"showGrid","snapGrid","snapPanels","hudScale","callScale","worldScale","x","y",
    "callX","callY","worldX","worldY","separateAnnouncements","worldFree"}
local panels={
    {name="Battle",scale="hudScale",x="x",y="y"},
    {name="Alerts",scale="callScale",x="callX",y="callY",free="separateAnnouncements"},
    {name="Threats",scale="worldScale",x="worldX",y="worldY",free="worldFree"},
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
local states={"Small","Score","Objectives","Battle Alerts","Waiting","Estimated",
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
        m.debugAnnouncements=state=="Battle Alerts"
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
    f:SetScale(L.scale(i==3 and not cfg.worldFree and 1 or i,cfg))
    if i==3 and not cfg.worldFree and hud:IsShown() and (cfg==L.draft or not cfg.hidden) then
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
local function copyLayout(from,to)
    for _,key in ipairs(keys) do to[key]=from[key] end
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
local function updateGrid(cfg)
    if cfg.showGrid then drawGrid(); L.grid:Show() else L.grid:Hide() end
end
local function outline(ui,x,y,w,h,tint)
    ui:art("Strip",x,y,w,1,tint,3)
    ui:art("Strip",x,y+h-1,w,1,tint,3)
    ui:art("Strip",x,y,1,h,tint,3)
    ui:art("Strip",x+w-1,y,1,h,tint,3)
end
local function drawSample(i,visible)
    local f,cfg=L.frames[i],L.draft
    local ui=f.ui
    ui:begin()
    local width=i==2 and O.announcementWidth or O.hudWidth
    local height
    if i==1 then
        ui.inlineTop=nil
        height=L.drawHUD(ui,L.match,L.view,cfg)
        if L.alertSample and not cfg.separateAnnouncements then
            height=O.drawAnnouncements(ui,L.alertSample,height+4)
        end
    elseif i==2 then height=L.drawCalls(ui,L.alertSample or L.match)
    else height=P.world.drawSample(ui,cfg) end
    if i==1 then
        local top=ui.inlineTop
        if top then
            local h=height-top-6
            L.inline:ClearAllPoints()
            L.inline:SetPoint("TOPLEFT",12,-top)
            L.inline:SetSize(width-24,h)
            L.inline:Show()
            if cfg.showAnnouncements==false then ui:art("Strip",12,top,width-24,h,"bg",2,.5) end
            if L.selected==2 then outline(ui,12,top,width-24,h,"mint") end
        else L.inline:Hide() end
    end
    outline(ui,0,0,width,height,i==L.selected and "mint" or "sub")
    f:SetSize(width,height)
    ui:finish()
    if free(i) then f.grip:Show() else f.grip:Hide() end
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
    -- Objectives and Battle Alerts already supply their own inline reports.
    -- Give every other state an independent sample, including outside battle.
    L.alertSample=nil
    if state~="Battle Alerts" and (state~="Objectives" or cfg.showAnnouncements==false) then
        L.alertSample=sample(maps[L.map],"Battle Alerts",cfg)
    end
    drawSample(1,not cfg.hidden)
    if cfg.separateAnnouncements then drawSample(2,cfg.showAnnouncements~=false)
    else L.frames[2]:Hide() end
    drawSample(3,cfg.nearby~=false)
    L.frames[L.selected]:Raise()
end

local width,height=390,440
local scaleY,positionY=290,332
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

-- All offsets are measured in screen units, even across different panel scales.
local function root(i)
    return free(i) and i or 1
end
local function bounds(f)
    local x,y=L.coordinates(f)
    local scale=f:GetScale()
    local w,h=f:GetWidth()*scale,f:GetHeight()*scale
    return x*scale,y*scale-h/2,w,h
end
local function touching(a,b)
    local x,y,w,h=bounds(a)
    local u,v,r,t=bounds(b)
    local dx=math.abs(x-u)-(w+r)/2
    local dy=math.abs(y-v)-(h+t)/2
    return (math.abs(dx)<.5 and dy<-.5) or (math.abs(dy)<.5 and dx<-.5)
end
local function connected(i,solo)
    local group={[i]={dx=0,dy=0}}
    if not L.draft.snapPanels or solo then return group end
    local x,y=L.coordinates(L.frames[i])
    local scale=L.frames[i]:GetScale()
    local changed
    repeat
        changed=false
        for j,a in ipairs(L.frames) do
            if a:IsShown() and group[root(j)] then
                for k,b in ipairs(L.frames) do
                    local id=root(k)
                    if b:IsShown() and not group[id] and touching(a,b) then
                        local f=L.frames[id]
                        local u,v=L.coordinates(f)
                        group[id]={dx=u*f:GetScale()-x*scale,dy=v*f:GetScale()-y*scale}
                        changed=true
                    end
                end
            end
        end
    until not changed
    return group
end
-- Clamp the whole snapped arrangement so followers keep their offsets at edges.
local function fitGroup(f,x,y,group)
    local scale=f:GetScale()
    local left,right,bottom,top=-math.huge,math.huge,-math.huge,math.huge
    local w,h=UIParent:GetWidth()/2,UIParent:GetHeight()/2
    for id,offset in pairs(group) do
        local frame=L.frames[id]
        local half=frame:GetWidth()*frame:GetScale()/2
        left=math.max(left,half-w-offset.dx)
        right=math.min(right,w-half-offset.dx)
        bottom=math.max(bottom,frame:GetHeight()*frame:GetScale()-h-offset.dy)
        top=math.min(top,h-offset.dy)
    end
    if left<=right then x=math.max(left/scale,math.min(right/scale,x)) end
    if bottom<=top then y=math.max(bottom/scale,math.min(top/scale,y)) end
    return x,y
end
local function moveGroup(i,x,y,group)
    local scale=L.frames[i]:GetScale()
    group=group or connected(i)
    if L.draft.snapPanels then x,y=fitGroup(L.frames[i],x,y,group) end
    for id,offset in pairs(group) do
        local p,f=panels[id],L.frames[id]
        L.draft[p.x]=(x*scale+offset.dx)/f:GetScale()
        L.draft[p.y]=(y*scale+offset.dy)/f:GetScale()
    end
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
    local f=L.frames[L.selected]
    local x,y=L.coordinates(f)
    if key==1 then x=value else y=value end
    moveGroup(L.selected,clamp(f,x,y))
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
        field:SetPoint("TOPLEFT",301,-scaleY)
        L.originalText=string.format("%.0f",L.scale(L.selected,L.draft)*100)
    else
        field:SetPoint("TOPLEFT",46+(n-1)*136,-positionY)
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
    local values=map and maps or states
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

local function placement(i,separate)
    local cfg,p=L.draft,panels[i]
    if separate and not free(i) and not cfg[p.x] then
        -- Positions use the panel's own scale, even when leaving inline mode.
        local source=L.frames[i==2 and 1 or i]
        local x,y=L.coordinates(source)
        if i==2 then y=y-(source.ui.inlineTop or 0) end
        local ratio=source:GetScale()/L.scale(i,cfg)
        x,y=x*ratio,y*ratio
        -- Removing inline alerts pulls the attached tracker into the same space.
        if i==2 and not cfg.worldFree then
            local gap=(O.hudWidth*ratio+O.announcementWidth)/2+8
            local limit=(UIParent:GetWidth()/L.scale(i,cfg)-O.announcementWidth)/2
            local beside=x+(x>0 and -gap or gap)
            if math.abs(beside)<=limit then x=beside end
        end
        cfg[p.x],cfg[p.y]=x,y
    end
    cfg[p.free]=separate
end

local function controls()
    closePicker()
    local ui,cfg,i=L.window.ui,L.draft,L.selected
    local p=panels[i]
    ui:begin()
    local function change(fn)
        return function() finishInput(true); fn(); L.refresh() end
    end
    local linked=not free(i)
    local bottom=linked and height-54 or height
    L.window:SetSize(width,bottom)
    local function choice(x,y,w,title,selected,fn,tip)
        ui:card(x,y,w,30,selected and "active" or "card",-3)
        ui:label(x,y,w,30,title,13,selected and "mint" or "sub","CENTER")
        ui:hit(x,y,w,30,change(fn),tip)
    end

    local scene=L.match and O.scene(L.match.map) or O.scene(maps[L.map][2])
    ui:art(scene,0,0,width,112,"white",-7)
    ui:art("Strip",0,0,width,112,"bg",-6,.72):SetTexCoord(.25,.75,.25,.75)
    ui:icon("Settings",17,14,18,"mint")
    ui:label(44,5,220,36,"Edit HUD",18,"text","LEFT",true)
    ui:icon("Close",351,15,16,"text")
    ui:hit(343,7,32,32,function() L.close(false) end,"Close without saving")
    ui:label(16,43,188,20,"Preview map",12,"sub")
    ui:label(212,43,162,20,"Preview state",12,"sub")
    local function picker(key,x,w,value)
        ui:card(x,66,w,34,"raised")
        ui:label(x+10,66,w-36,34,value,13)
        ui:icon("Right",x+w-22,77,12,"mint"):SetTexCoord(0,1,1,1,0,0,1,0)
        ui:hit(x,66,w,34,function() openPicker(key) end,key)
    end
    picker("Map",16,188,maps[L.map][2])
    picker("State",212,162,L.state)

    local tools=112
    ui:art("Strip",0,tools,width,54,"card",-4)
    ui:label(16,tools+12,55,30,"Snap to",12,"sub")
    local active=cfg.snapGrid and 2 or cfg.snapPanels and 3 or 1
    for n,title in ipairs({"Off","Grid","Panels"}) do
        choice(72+(n-1)*59,tools+12,56,title,active==n,function()
            cfg.snapGrid,cfg.snapPanels=n==2,n==3
            if cfg.snapGrid then cfg.showGrid=true; updateGrid(cfg) end
        end,n==3 and "Drag touching panels together. Shift-drag to separate." or nil)
    end
    ui:label(255,tools+12,76,30,"Show grid",12,cfg.showGrid and "text" or "sub","RIGHT")
    ui:card(340,tools+18,34,18,cfg.showGrid and "mint" or "track",-3)
    ui:card(cfg.showGrid and 358 or 343,tools+21,13,12,cfg.showGrid and "bg" or "sub",-2)
    ui:hit(255,tools+12,119,30,change(function()
        cfg.showGrid=not cfg.showGrid
        updateGrid(cfg)
    end))

    ui:art("Strip",0,166,width,42,"nav",-4)
    for n,panel in ipairs(panels) do
        local x=16+(n-1)*121
        local selected=n==i
        local tint=selected and "mint" or "sub"
        if selected then ui:art("Strip",x,206,116,2,"mint") end
        ui:icon(P.UI.panelIcons[n],x+13,180,14,tint)
        ui:label(x+33,166,79,42,panel.name,14,tint,"CENTER")
        ui:hit(x,166,116,42,change(function() L.selected=n end))
    end
    ui:label(16,220,100,30,"Placement",13,"text")
    if i==1 then
        ui:label(118,220,256,30,"Independent",13,"sub","RIGHT")
    else
        choice(118,220,125,i==2 and "Inline" or "Attached",not free(i),function() placement(i,false) end,
            "Share Battle HUD position and scale")
        choice(249,220,125,"Separate",free(i),function() placement(i,true) end,
            "Drag this panel independently or resize it from the corner")
    end
    if linked then
        L.scaleSlider:Hide()
        ui:card(16,262,358,48,"nav")
        ui:icon("Linked",28,278,16,"mint")
        local message=i==2 and "Inline alerts share Battle HUD size and position."
            or "Attached threats share Battle HUD size and position."
        ui:label(54,262,312,48,message,12,"sub")
    else
        ui:label(16,260,180,24,"SIZE & POSITION",11,"sub")
        local y=scaleY
        local percent=math.floor(L.scale(i,cfg)*100+.5)
        ui:label(16,y,103,30,"Panel scale",13,"sub")
        L.scaleSlider.syncing=true
        L.scaleSlider:SetValue(percent)
        L.scaleSlider.syncing=false
        L.scaleSlider:Show()
        ui:card(301,y,70,30,"raised")
        ui:label(301,y,70,30,percent.."%",13,"mint","CENTER")
        ui:hit(301,y,70,30,function() editValue("scale") end,"Edit scale (50–200%)")

        local x,y=L.coordinates(L.frames[i])
        ui:label(204,260,170,24,"Shift-click for ±10",11,"sub","RIGHT")
        for n,axis in ipairs({"X","Y"}) do
            local left=16+(n-1)*136
            ui:card(left,positionY,130,32,"card")
            ui:label(left+30,positionY,70,32,string.format("%s  %.0f",axis,n==1 and x or y),12,"text","CENTER")
            ui:hit(left+30,positionY,70,32,function() editValue(n) end,"Edit "..axis)
            for _,d in ipairs({-1,1}) do
                local bx=left+(d==1 and 100 or 0)
                ui:card(bx,positionY,30,32,"raised")
                ui:icon(d==1 and "Plus" or "Minus",bx+9,positionY+10,12,"mint")
                ui:hit(bx,positionY,30,32,change(function()
                    local x,y=L.coordinates(L.frames[i])
                    local delta=d*(P.read(IsShiftKeyDown) and 10 or 1)
                    moveGroup(i,x+(n==1 and delta or 0),y+(n==2 and delta or 0))
                end),n==1 and (d==1 and "Right" or "Left") or (d==1 and "Up" or "Down"))
            end
        end
        ui:button(288,positionY,86,32,"Reset X/Y",change(function() cfg[p.x],cfg[p.y]=nil,nil end)).tip="Reset position"
    end

    local footer=bottom-49
    ui:label(16,footer,100,36,"Reset layout",12,"sub")
    ui:hit(16,footer,100,36,change(function()
        copyLayout({},cfg)
        cfg.hudScale,cfg.callScale,cfg.worldScale=1,1,1
        updateGrid(cfg)
    end),"Reset placement, positions, scales, grid and snapping for all panels. Save to apply.")
    ui:button(152,footer,100,36,"Cancel",function() L.close(false) end)
    ui:button(260,footer,114,36,"Save",function() L.close(true) end,true)
    ui:finish()
end

function L.update()
    if P.d.live~=L.live or P.read(InCombatLockdown) then
        L.close(false,true)
    elseif L.match and L.match.debugAnnouncements and not L.moving and not L.resizing then
        drawSample(1,not L.draft.hidden)
        if L.draft.separateAnnouncements then drawSample(2,L.draft.showAnnouncements~=false) end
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

-- Keep the corner on a grid line even when the nearest line is off screen.
local function gridLine(value,low,high)
    local first,last=math.ceil(low/gridStep),math.floor(high/gridStep)
    if first>last then return value end
    return math.max(first,math.min(last,math.floor(value/gridStep+.5)))*gridStep
end

local function destination(f)
    local x,y=L.coordinates(f)
    local cfg=L.draft
    if not (cfg.snapGrid or cfg.snapPanels) then return x,y end
    local scale=f:GetScale()
    local w,h=f:GetWidth(),f:GetHeight()
    local sx,sy=x,y
    if cfg.snapGrid then
        -- Saved positions use top center. Snap the visible top left in UIParent units.
        local halfW,halfH=UIParent:GetWidth()/2,UIParent:GetHeight()/2
        sx=gridLine((x-w/2)*scale,-halfW,halfW-w*scale)/scale+w/2
        sy=gridLine(y*scale,h*scale-halfH,halfH)/scale
    elseif cfg.snapPanels and not L.solo then
        local limit=10/scale
        for i,other in ipairs(L.frames) do
            if other:IsShown() and not L.group[root(i)] then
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
    if cfg.snapPanels then return fitGroup(f,sx,sy,L.group) end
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
        if not L.draft or L.moving or not free(i) then return end
        finishInput(true)
        L.selected=i
        L.refresh()
        local startX,startY=GetCursorPosition()
        local scale,uiScale=f:GetScale(),UIParent:GetEffectiveScale()
        local x,y=L.coordinates(f)
        local w,h=f:GetWidth(),f:GetHeight()
        local left,top=(x-w/2)*scale,y*scale
        local p=panels[i]
        L.resizing=grip
        grip:SetScript("OnUpdate",function()
            local cx,cy=GetCursorPosition()
            local delta=((cx-startX)*w+(startY-cy)*h)/(uiScale*(w*w+h*h))
            local nextScale=panelScale((scale+delta)*100)
            if nextScale==L.scale(i,L.draft) then return end
            L.draft[p.scale]=nextScale
            L.draft[p.x],L.draft[p.y]=left/nextScale+w/2,top/nextScale
            L.place(f,i,L.draft,L.frames[1])
            if i==1 and not free(3) then L.place(L.frames[3],3,L.draft,f) end
            controls()
        end)
    end)
    grip:SetScript("OnDragStop",stopResize)
    grip:SetScript("OnHide",function() if L.resizing==grip then stopResize() end end)
    grip:Show()
end

local function interaction(f,i)
    local link=f:CreateTexture(nil,"OVERLAY")
    f.linkIcon=link
    link:SetTexture(media.."Linked.tga")
    link:SetSize(22,22)
    link:SetPoint("TOPRIGHT",-48,-3)
    link:SetVertexColor(.38,.91,.76)
    link:Hide()
    -- Show the movement hint on the panel without replacing WoW's cursor.
    local move=f:CreateTexture(nil,"OVERLAY")
    move:SetTexture(media.."MoveCursor.tga")
    move:SetSize(16,16)
    move:SetPoint("BOTTOMRIGHT",f,"TOPRIGHT",-2,2)
    move:Hide()
    local function leave()
        link:Hide()
        move:Hide()
    end
    f:SetScript("OnEnter",function()
        if not L.draft then return end
        move:Show()
        if not free(i) then link:Show() end
    end)
    f:SetScript("OnLeave",leave)
    f:SetScript("OnHide",leave)
    f:SetScript("OnMouseDown",function()
        if finishInput(true) then L.refresh() end
        closePicker()
        if L.selected~=i then L.selected=i; L.refresh() end
    end)
end

local function dragHandle(handle,index)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart",function()
        if not L.draft or L.moving or L.resizing then return end
        local i=root(index)
        local f=L.frames[i]
        L.solo=L.draft.snapPanels and P.read(IsShiftKeyDown)
        L.group=connected(i,L.solo)
        for id,offset in pairs(L.group) do
            if id~=i then
                local follower=L.frames[id]
                local scale=follower:GetScale()
                follower:ClearAllPoints()
                follower:SetPoint("TOP",f,"TOP",offset.dx/scale,offset.dy/scale)
            end
        end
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
    handle:SetScript("OnDragStop",function()
        local i=L.moving
        if not i or root(index)~=i then return end
        local f=L.frames[i]
        f:SetScript("OnUpdate",nil)
        L.guide:Hide()
        L.moving=nil
        f:StopMovingOrSizing()
        local x,y=destination(f)
        moveGroup(i,x,y,L.group)
        L.group,L.solo=nil,nil
        L.refresh()
    end)
end

local function mover(f,i)
    f.ui=P.UI.canvas(f,true)
    f.ui.readOnly=true
    f.ui.hit=function() end
    f:SetFrameStrata("DIALOG")
    resizeHandle(f,i)
    interaction(f,i)
    dragHandle(f,i)
    f:Hide()
end

function L.setup(panel,drawHUD,drawCalls,openTeams)
    L.drawHUD,L.drawCalls,L.openTeams=drawHUD,drawCalls,openTeams
    local f=panel("ForeverPvPLayout",width,height)
    L.window=f
    -- Keep the tabs stationary when linked panels shorten the editor.
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local x,y=L.coordinates(self)
        self:ClearAllPoints()
        self:SetPoint("TOP",UIParent,"CENTER",x,y)
    end)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    local slider=CreateFrame("Slider",nil,f)
    L.scaleSlider=slider
    slider:SetOrientation("HORIZONTAL")
    slider:SetPoint("TOPLEFT",128,-scaleY)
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
        if self.syncing or not L.draft or not free(L.selected) then return end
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
    L.picker:SetPoint("TOPLEFT",16,-104)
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
    L.inline=CreateFrame("Button",nil,L.frames[1])
    L.inline:EnableMouse(true)
    interaction(L.inline,2)
    dragHandle(L.inline,2)
    L.inline:Hide()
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
    L.draft={}
    copyLayout(P.cfg,L.draft)
    for _,key in ipairs({"scale","hidden","showReputation","showAnnouncements",
        "nearby","worldRows","onlyKos"}) do
        L.draft[key]=P.cfg[key]
    end
    -- Older layouts preferred panel alignment when both were enabled.
    if L.draft.snapPanels then L.draft.snapGrid=false end
    L.map,L.state=1,L.views[P.cfg.bgView] or "Objectives"
    L.selected=i or 1
    P.window:Hide()
    P.world.menu:Hide()
    P.world.clearTargets()
    O.beginCalls()
    O.endCalls()
    P.hud:Hide()
    P.announcementPanel:Hide()
    P.world.panel:Hide()
    L.window:ClearAllPoints()
    L.window:SetPoint("TOP",UIParent,"CENTER",0,height/2)
    L.window:SetScale(math.min(1,(UIParent:GetHeight()-16)/height,(UIParent:GetWidth()-16)/width))
    if L.draft.showGrid==nil then L.draft.showGrid=not not L.draft.snapGrid end
    updateGrid(L.draft)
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
        L.moving,L.group,L.solo=nil,nil,nil
    end
    if save and not P.read(InCombatLockdown) then
        copyLayout(L.draft,P.cfg)
        P.place()
    end
    L.draft,L.match,L.live,L.alertSample=nil,nil,nil,nil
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
