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
local keys={"snapGrid","hudWidth","callWidth","worldWidth","hudScale","callScale","worldScale","x","y",
    "callX","callY","worldX","worldY","separateAnnouncements","worldFree",
    "callAttached","callDock","worldDock"}
local panels={
    {name="Battle",width="hudWidth",defaultWidth=O.hudWidth,minWidth=320,maxWidth=600,scale="hudScale",x="x",y="y"},
    {name="Alerts",width="callWidth",defaultWidth=O.announcementWidth,minWidth=240,maxWidth=520,scale="callScale",x="callX",y="callY",dock="callDock"},
    {name="Threats",width="worldWidth",defaultWidth=O.hudWidth,minWidth=320,maxWidth=600,scale="worldScale",x="worldX",y="worldY",dock="worldDock"},
}
-- Old profiles store a single scale. Leave it as the fallback for untouched panels.
function L.scale(i,cfg)
    return cfg[panels[i].scale] or cfg.scale or 1
end
-- Width is in unscaled UI units. Attached panels inherit scale only.
local function panelWidth(p,value)
    return math.max(p.minWidth,math.min(p.maxWidth,math.floor((tonumber(value) or p.defaultWidth)+.5)))
end
function L.width(i,cfg)
    local p=panels[i]
    return panelWidth(p,cfg[p.width])
end
local maps={
    {"ab","Arathi Basin","Blacksmith defended","1240 / 980"},
    {"av","Alterac Valley","Tower Point assaulted"},
    {"wsg","Warsong Gulch","Flag returned","2 / 1"},
    {"di","Darkspear Islands","Battle has begun"},
}
local states={"Small","Score","Objectives","Battle Alerts","Waiting","Estimated",
    "Countdown","Starting","AFK","Inactive","Win","Loss","Partial","Unknown","Outside battle"}
local flagStates={unpack(states)}
table.insert(flagStates,4,"Flag carried")
local function hasFlag(map)
    return map[1]=="wsg" or map[1]=="di"
end
-- Saved IDs predate Score. View 3 is the match summary.
L.views={[1]="Small",[4]="Score",[2]="Objectives"}
function L.viewFor(map)
    local scene=O.scene(map)
    local mode=P.cfg.mapViews and P.cfg.mapViews[scene] or P.cfg.bgView
    return L.views[mode] and mode or 2
end
function L.rememberView(map,mode)
    local scene=O.scene(map)
    if scene~="Dusk" then
        local fallback=L.views[P.cfg.bgView] and P.cfg.bgView or 2
        P.cfg.mapViews=P.cfg.mapViews or {Frost=fallback,Basin=fallback,Pines=fallback,Isles=fallback}
        P.cfg.mapViews[scene]=mode
    end
    P.cfg.bgView=mode
end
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
        O.preview(m,state=="Flag carried")
        m.debugAnnouncements=state=="Battle Alerts"
        if state=="Objectives" or m.debugAnnouncements then O.previewAnnouncements(m) end
        if state=="AFK" then m.warning="AFK est. 00:45"
        elseif state=="Inactive" then m.warning="PvP! 00:20"
        elseif state=="Win" or state=="Loss" or state=="Partial" or state=="Unknown" then m.result=state end
    end
    return m,m.result and 3 or state=="Small" and 1 or state=="Score" and 4 or 2
end

-- Dock records are replaced, never mutated, so Cancel preserves the saved layout.
local defaultsDock={
    [2]={parent=1,side="Right",align="Start",offset=0,gap=4},
    [3]={parent=1,side="Bottom",align="Center",offset=0,gap=4},
}
local function dock(i,cfg)
    return cfg[panels[i].dock] or defaultsDock[i]
end
local function attached(i,cfg)
    return (i==2 and cfg.separateAnnouncements and cfg.callAttached) or (i==3 and not cfg.worldFree)
end
local function parent(i,cfg)
    if i==2 and not cfg.separateAnnouncements then return 1 end
    if not attached(i,cfg) then return end
    local id=dock(i,cfg).parent
    if id~=5-i or (id==2 and not cfg.separateAnnouncements) then return 1 end
    if attached(id,cfg) and dock(id,cfg).parent==i then return 1 end
    return id
end
local function follows(i,id,cfg)
    while i do
        if id==i then return true end
        i=parent(i,cfg)
    end
    return false
end
local sides={"Top","Right","Bottom","Left"}
local alignments={"Start","Center","End"}
local opposite={Top="Bottom",Right="Left",Bottom="Top",Left="Right"}
local function vertical(side) return side=="Left" or side=="Right" end
local function point(side,alignment)
    local edge=side:upper()
    if alignment=="Center" then return edge end
    local start=alignment=="Start"
    if vertical(side) then return (start and "TOP" or "BOTTOM")..edge end
    return edge..(start and "LEFT" or "RIGHT")
end
local function dockOffsets(d)
    if vertical(d.side) then return d.side=="Left" and -d.gap or d.gap,-d.offset end
    return d.offset,d.side=="Bottom" and -d.gap or d.gap
end
-- Native relative anchors track live height changes without rewriting saved offsets.
function L.place(f,i,cfg,hud)
    local p=panels[i]
    local id=attached(i,cfg) and parent(i,cfg)
    local target
    if id then
        if cfg==L.draft then target=L.frames[id]
        elseif id==1 then target=hud or P.hud
        elseif id==2 then target=P.announcementPanel
        else target=P.world and P.world.panel end
    end
    f:ClearAllPoints()
    local visible=target and (cfg==L.draft or target:IsShown() and (id~=1 or not cfg.hidden))
    f:SetScale(visible and target:GetScale() or L.scale(i,cfg))
    if visible then
        local d=dock(i,cfg)
        f:SetPoint(point(opposite[d.side],d.align),target,point(d.side,d.align),dockOffsets(d))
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
    return not parent(i,L.draft)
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
    if cfg.snapGrid then drawGrid(); L.grid:Show() else L.grid:Hide() end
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
    local width=L.width(i,cfg)
    ui.panelWidth=width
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
    if not free(i) then ui:icon("Linked",width-63,7,14,"mint") end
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
    -- Release previous links before reversing a chain.
    L.frames[2]:ClearAllPoints()
    L.frames[3]:ClearAllPoints()
    drawSample(1,not cfg.hidden)
    if cfg.separateAnnouncements then drawSample(2,cfg.showAnnouncements~=false)
    else L.frames[2]:Hide() end
    drawSample(3,cfg.nearby~=false)
    if parent(2,cfg)==3 then L.place(L.frames[2],2,cfg) end
    L.frames[L.selected]:Raise()
end

local width,height=390,482
local scaleY,positionY=290,374
local function widthY() return free(L.selected) and 332 or 362 end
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

local function setPosition(i,x,y)
    local p=panels[i]
    L.draft[p.x],L.draft[p.y]=x,y
end

local minScale,maxScale=50,200
local function panelScale(percent)
    return math.max(minScale,math.min(maxScale,math.floor(percent+.5)))/100
end

-- Share the edit box between coordinates, width and the scale percentage.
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
    if key=="width" then
        local p=panels[L.selected]
        L.draft[p.width]=panelWidth(p,value)
        return true
    elseif key=="scale" then
        L.draft[panels[L.selected].scale]=panelScale(value)
        return true
    end
    local f=L.frames[L.selected]
    local x,y=L.coordinates(f)
    if key==1 then x=value else y=value end
    setPosition(L.selected,clamp(f,x,y))
    L.place(f,L.selected,L.draft)
    return true
end

local function editValue(n,left,top,w,h)
    if finishInput(true) then L.refresh() end
    closePicker()
    local x,y=L.coordinates(L.frames[L.selected])
    local field=L.input
    L.editKey=n
    field:ClearAllPoints()
    if n=="width" then
        field:SetPoint("TOPLEFT",301,-widthY())
        L.originalText=tostring(L.width(L.selected,L.draft))
    elseif n=="scale" then
        field:SetPoint("TOPLEFT",301,-scaleY)
        L.originalText=string.format("%.0f",L.scale(L.selected,L.draft)*100)
    else
        field:SetPoint("TOPLEFT",46+(n-1)*136,-positionY)
        L.originalText=string.format("%.0f",n==1 and x or y)
    end
    if left then
        field:ClearAllPoints()
        field:SetPoint("TOPLEFT",left,-top)
    end
    field:SetSize(w or 70,h or 32)
    field:SetText(L.originalText)
    field:Show()
    field:SetFocus()
    field:HighlightText()
end

local function selectMap(n)
    L.map=n
    if L.state=="Flag carried" and not hasFlag(maps[n]) then L.state="Objectives"
    elseif L.state=="Outside battle" then L.state=L.views[L.viewFor(maps[n][2])] end
end

-- The two-column state list fits within the editor even at minimum UI scale.
local function openPicker(key)
    if finishInput(true) then L.refresh() end
    local f=L.picker
    if key==L.picking then closePicker(); return end
    L.picking=key
    local map=key=="Map"
    local values=map and maps or hasFlag(maps[L.map]) and flagStates or states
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
            if map then selectMap(n) else L.state=name end
            L.refresh()
        end)
    end
    ui:finish()
    f:Show()
end

local function canParent(i,id)
    return (id==1 or id==5-i and (id~=2 or L.draft.separateAnnouncements))
        and not follows(id,i,L.draft)
end
local function validSide(i,id,side)
    if not canParent(i,id) then return false end
    local other=5-i
    if parent(other,L.draft)==i and opposite[dock(other,L.draft).side]==side then return false end
    if id==other and attached(other,L.draft) then
        return opposite[dock(other,L.draft).side]~=side
    end
    return not (attached(other,L.draft) and parent(other,L.draft)==id and dock(other,L.draft).side==side)
end
local function setDock(i,id,side,alignment,offset,gap)
    if not canParent(i,id) then id=1 end
    if not validSide(i,id,side) then
        for _,v in ipairs(sides) do
            if validSide(i,id,v) then side=v; break end
        end
    end
    L.draft[panels[i].dock]={parent=id,side=side,align=alignment,offset=offset,gap=gap}
end
local slide
local function placement(i,mode)
    local cfg,p=L.draft,panels[i]
    local wasFree=free(i)
    if mode=="Separate" and not wasFree and not cfg[p.x] then
        local inline=i==2 and not cfg.separateAnnouncements
        local source=L.frames[inline and 1 or i]
        local x,y=L.coordinates(source)
        if inline then y=y-(source.ui.inlineTop or 0) end
        local ratio=source:GetScale()/L.scale(i,cfg)
        x,y=x*ratio,y*ratio
        if inline and not cfg.worldFree then
            local gap=(L.width(1,cfg)*ratio+L.width(2,cfg))/2+8
            local limit=(UIParent:GetWidth()/L.scale(i,cfg)-L.width(2,cfg))/2
            local beside=x+(x>0 and -gap or gap)
            if math.abs(beside)<=limit then x=beside end
        end
        setPosition(i,x,y)
    end
    if i==2 then
        cfg.separateAnnouncements=mode~="Inline"
        cfg.callAttached=mode=="Attached"
    else cfg.worldFree=mode=="Separate" end
    if mode=="Attached" then
        local d=dock(i,cfg)
        local side=d.side
        if not cfg[p.dock] and i==2 and select(1,L.coordinates(L.frames[1]))>0 then side="Left" end
        -- Preserve the edge and offset on the first attachment of an aligned panel.
        if wasFree and not cfg[p.dock] and L.frames[i]:GetScale()==L.frames[1]:GetScale() then
            local _,_,near=slide(i,L.frames[i],L.coordinates(L.frames[i]))
            if near then d,side=near,near.side end
        end
        setDock(i,d.parent,side,d.align,d.offset,d.gap)
    end
end

local function resetDraft()
    local cfg=L.draft
    copyLayout({},cfg)
    cfg.snapGrid=false
    cfg.hudScale,cfg.callScale,cfg.worldScale=1,1,1
    updateGrid(cfg)
end

-- Keep all placement rules here. A design decides where and how to present
-- the currently applicable controls, including the shared numeric input.
local function designControls(ui,change)
    local D,cfg,i=P.design,L.draft,L.selected
    local p=panels[i]
    local v={w=D.editorWidth,h=D.editorHeight,selected=i,grid=cfg.snapGrid,fields={},
        map=maps[L.map][2],state=L.state,scene=O.scene(maps[L.map][2])}
    L.window:SetSize(v.w,v.h)
    L.scaleSlider:Hide()
    L.widthSlider:Hide()
    local function step(button) return button=="RightButton" and -1 or 1 end
    local function nextValue(values,current,button)
        for k,value in ipairs(values) do
            if value==current then return values[1+(k-1+step(button))%#values] end
        end
        return values[1]
    end
    v.select=change(function(n) L.selected=n end)
    v.nextMap=change(function(button) selectMap(1+(L.map-1+step(button))%#maps) end)
    v.nextState=change(function(button)
        L.state=nextValue(hasFlag(maps[L.map]) and flagStates or states,L.state,button)
    end)
    v.toggleGrid=change(function() cfg.snapGrid=not cfg.snapGrid; updateGrid(cfg) end)
    v.reset=change(resetDraft)
    v.save=function() L.close(true) end
    v.cancel=function() L.close(false) end

    local function field(label,value,tip,fn,key)
        local entry={label=label,value=tostring(value),tip=tip,change=fn and change(fn)}
        if key then entry.edit=function(x,y,w,h) editValue(key,x,y,w,h) end end
        v.fields[#v.fields+1]=entry
    end
    local anchored,independent=attached(i,cfg),free(i)
    if i>1 then
        local modes=i==2 and {"Inline","Attached","Separate"} or {"Attached","Separate"}
        local mode=anchored and "Attached" or independent and "Separate" or "Inline"
        field("Placement",mode,"Cycle placement. Drag an attached panel away to detach it.",function(button)
            placement(i,nextValue(modes,mode,button))
        end)
    end
    local function delta(button) return step(button)*(P.read(IsShiftKeyDown) and 10 or 1) end
    if anchored then
        local d,id=dock(i,cfg),parent(i,cfg)
        local other=id==1 and 5-i or 1
        field("Attach to",panels[id].name,"Drag along an edge to reposition.",canParent(i,other) and function()
            setDock(i,other,d.side,d.align,0,d.gap)
        end or nil)
        field("Panel gap",d.gap,"0–64 px • Shift-click for ±10",function(button)
            setDock(i,id,d.side,d.align,d.offset,math.max(0,math.min(64,d.gap+delta(button))))
        end)
    elseif independent then
        local percent=math.floor(L.scale(i,cfg)*100+.5)
        field("Scale",percent.."%","50–200% • Shift-click for ±10",function(button)
            cfg[p.scale]=panelScale(percent+delta(button))
        end,"scale")
        local x,y=L.coordinates(L.frames[i])
        for n,label in ipairs({"X","Y"}) do
            field(label,string.format("%.0f",n==1 and x or y),"Shift-click for ±10",function(button)
                local a,b=L.coordinates(L.frames[i])
                local offset=delta(button)
                setPosition(i,clamp(L.frames[i],a+(n==1 and offset or 0),b+(n==2 and offset or 0)))
            end,n)
        end
    end
    if independent or anchored then
        field("Width",L.width(i,cfg),p.minWidth.."–"..p.maxWidth.." px • Shift-click for ±10",function(button)
            cfg[p.width]=panelWidth(p,L.width(i,cfg)+delta(button))
        end,"width")
    end
    D.editor(ui,v)
end

local function controls()
    closePicker()
    local ui,cfg,i=L.window.ui,L.draft,L.selected
    local p=panels[i]
    ui:begin()
    local function change(fn)
        return function(...) finishInput(true); fn(...); L.refresh() end
    end
    if P.design and P.design.editor then
        designControls(ui,change)
        ui:finish()
        return
    end
    local linked=not free(i)
    local anchored=attached(i,cfg)
    local bottom=anchored and 450 or linked and 386 or height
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
    ui:label(16,tools+12,90,30,"Snap to",13,"text")
    for n,title in ipairs({"Off","Grid"}) do
        local grid=n==2
        choice(110+(n-1)*132,tools+12,128,title,grid==cfg.snapGrid,function()
            cfg.snapGrid=grid
            updateGrid(cfg)
        end)
    end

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
    ui:label(16,220,90,30,"Placement",13,"text")
    if i==1 then
        ui:label(118,220,256,30,"Independent",13,"sub","RIGHT")
    else
        local modes=i==2 and {"Inline","Attached","Separate"} or {"Attached","Separate"}
        local span=264/#modes
        for n,mode in ipairs(modes) do
            choice(110+(n-1)*span,220,span-4,mode,mode==(anchored and "Attached" or linked and "Inline" or "Separate"),
                function() placement(i,mode) end)
        end
    end
    if linked then
        L.scaleSlider:Hide()
        if anchored then
            local d=dock(i,cfg)
            local id=parent(i,cfg)
            ui:label(16,261,90,28,"Attach to",12,"sub")
            for n,target in ipairs({1,5-i}) do
                local x=110+(n-1)*132
                local name=target==1 and "Battle HUD" or target==2 and "Battle Alerts" or "Threat Tracker"
                if canParent(i,target) then
                    choice(x,261,128,name,id==target,function()
                        if id~=target then setDock(i,target,d.side,d.align,0,d.gap) end
                    end)
                else
                    ui:label(x,261,128,30,name,13,"dim","CENTER")
                    ui:hit(x,261,128,30,nil,"Choose a separate panel to avoid a circular attachment.")
                end
            end
            ui:label(16,296,358,22,"Drag along edges to position. Pull away to detach.",12,"sub")
            ui:label(16,322,280,30,"Panel gap  "..d.gap,12,"text")
            for _,sign in ipairs({-1,1}) do
                local bx=sign==1 and 344 or 310
                ui:card(bx,322,30,30,"raised")
                ui:icon(sign==1 and "Plus" or "Minus",bx+9,331,12,"mint")
                ui:hit(bx,322,30,30,change(function()
                    local delta=sign*(P.read(IsShiftKeyDown) and 10 or 1)
                    local gap=math.min(64,math.max(0,d.gap+delta))
                    setDock(i,id,d.side,d.align,d.offset,gap)
                end),(sign==1 and "Increase Gap" or "Decrease Gap"))
            end
        else
            ui:card(16,262,358,48,"nav")
            ui:icon("Linked",28,278,16,"mint")
            ui:label(54,262,312,48,"Inline alerts share Battle HUD size and position.",12,"sub")
        end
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
                    setPosition(i,x+(n==1 and delta or 0),y+(n==2 and delta or 0))
                end),n==1 and (d==1 and "Right" or "Left") or (d==1 and "Up" or "Down"))
            end
        end
        ui:button(288,positionY,86,32,"Reset X/Y",change(function() cfg[p.x],cfg[p.y]=nil,nil end)).tip="Reset position"
    end

    if linked and not anchored then
        L.widthSlider:Hide()
    else
        local y,value=widthY(),L.width(i,cfg)
        ui:label(16,y,103,30,"Panel width",13,"sub")
        ui:hit(16,y,103,30,change(function() cfg[p.width]=nil end),"Reset width to "..p.defaultWidth)
        local slider=L.widthSlider
        slider.syncing=true
        if slider.rowY~=y then
            slider:ClearAllPoints()
            slider:SetPoint("TOPLEFT",128,-y)
            slider.rowY=y
        end
        if slider.panelIndex~=i then
            slider:SetMinMaxValues(p.minWidth,p.maxWidth)
            slider.panelIndex=i
        end
        slider:SetValue(value)
        slider.syncing=false
        slider:Show()
        ui:card(301,y,70,30,"raised")
        ui:label(301,y,70,30,tostring(value),13,"mint","CENTER")
        ui:hit(301,y,70,30,function() editValue("width") end,
            "Edit width ("..p.minWidth.."–"..p.maxWidth..")")
    end
    local footer=bottom-49
    ui:label(16,footer,100,36,"Reset layout",12,"sub")
    ui:hit(16,footer,100,36,change(resetDraft),"Reset placement, positions, widths, scales, grid and snapping for all panels. Save to apply.")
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

-- Keep the corner on a grid line even when the nearest line is off screen.
local function gridLine(value,low,high)
    local first,last=math.ceil(low/gridStep),math.floor(high/gridStep)
    if first>last then return value end
    return math.max(first,math.min(last,math.floor(value/gridStep+.5)))*gridStep
end

-- Top-center coordinates in the parent's scale. The nearest edge determines
-- the perpendicular axis; movement along it changes only the alignment offset.
slide=function(i,f,x,y)
    local id=parent(i,L.draft)
    local target=L.frames[id]
    local tx,ty=L.coordinates(target)
    local tw,th=target:GetWidth(),target:GetHeight()
    local w,h=f:GetWidth(),f:GetHeight()
    local d=dock(i,L.draft)
    local dx,dy=x-tx,ty-y+(h-th)/2
    local horizontal=math.abs(dx)-(tw+w)/2
    local upright=math.abs(dy)-(th+h)/2
    local side=horizontal>upright and (dx>0 and "Right" or "Left") or (dy>0 and "Bottom" or "Top")
    local distance=math.max(horizontal,upright)
    if distance>d.gap+26/f:GetScale() then return end
    if not validSide(i,id,side) then
        -- A blocked edge must not silently detach a panel over its sibling.
        if not validSide(i,id,d.side) then return end
        side=d.side
    end
    local v=vertical(side)
    local along=v and ty-y or x-tx+(tw-w)/2
    -- Keep some of the dragged edge in contact, even at a corner.
    along=math.max(12-(v and h or w),math.min((v and th or tw)-12,along))
    local span=v and th-h or tw-w
    local alignment,off="Start",along
    for n,name in ipairs(alignments) do
        local delta=along-(n-1)*span/2
        if math.abs(delta)<math.abs(off) or (math.abs(delta)==math.abs(off) and d.align==name) then
            alignment,off=name,delta
        end
    end
    local offset=math.abs(off)*f:GetScale()<=7 and 0 or math.floor(off+.5)
    along=along+offset-off
    local sx,sy
    if v then
        sx=tx+(side=="Right" and 1 or -1)*((tw+w)/2+d.gap)
        sy=ty-along
    else
        sx=tx+(w-tw)/2+along
        sy=ty+(side=="Top" and h+d.gap or -th-d.gap)
    end
    return sx,sy,{parent=id,side=side,align=alignment,offset=offset,gap=d.gap}
end

-- Capture the whole footprint before StartMoving changes the root anchor.
-- A group taller than the screen can still be placed by its main panel.
local function footprint(i,f)
    local x,y=L.coordinates(f)
    local left,right,top,bottom=-f:GetWidth()/2,f:GetWidth()/2,0,-f:GetHeight()
    local linked=false
    for id,child in ipairs(L.frames) do
        if id~=i and child:IsShown() and follows(id,i,L.draft) then
            linked=true
            child.groupOutline:Show()
            local cx,cy=L.coordinates(child)
            left=math.min(left,cx-x-child:GetWidth()/2)
            right=math.max(right,cx-x+child:GetWidth()/2)
            top=math.max(top,cy-y)
            bottom=math.min(bottom,cy-y-child:GetHeight())
        end
    end
    if not linked then return end
    local w,h=UIParent:GetWidth()/(2*f:GetScale()),UIParent:GetHeight()/(2*f:GetScale())
    return {xmin=-w-left,xmax=w-right,ymin=-h-bottom,ymax=h-top}
end
local function destination(f)
    local x,y=L.coordinates(f)
    local cfg=L.draft
    if L.solo and attached(L.moving,cfg) then return x,y end
    if attached(L.moving,cfg) then
        local sx,sy,d=slide(L.moving,f,x,y)
        if d then return sx,sy,d end
        return x,y
    end
    if not L.bounds and (L.solo or not cfg.snapGrid) then return x,y end
    local scale=f:GetScale()
    local w,h=f:GetWidth(),f:GetHeight()
    local sx,sy=x,y
    if cfg.snapGrid and not L.solo then
        -- Saved positions use top center. Snap the visible top left in UIParent units.
        local halfW,halfH=UIParent:GetWidth()/2,UIParent:GetHeight()/2
        local b=L.bounds
        local xmin,xmax,ymin,ymax=-halfW,halfW-w*scale,h*scale-halfH,halfH
        if b and b.xmin<=b.xmax then xmin,xmax=(b.xmin-w/2)*scale,(b.xmax-w/2)*scale end
        if b and b.ymin<=b.ymax then ymin,ymax=b.ymin*scale,b.ymax*scale end
        sx=gridLine((x-w/2)*scale,xmin,xmax)/scale+w/2
        sy=gridLine(y*scale,ymin,ymax)/scale
    end
    local b=L.bounds
    if b then
        if b.xmin<=b.xmax then sx=math.max(b.xmin,math.min(b.xmax,sx)) end
        if b.ymin<=b.ymax then sy=math.max(b.ymin,math.min(b.ymax,sy)) end
    end
    return clamp(f,sx,sy)
end

local function dashed(ui,w,h)
    for x=0,w-1,12 do
        local len=math.min(7,w-x)
        ui:art("Strip",x,0,len,2,"mint")
        ui:art("Strip",x,h-2,len,2,"mint")
    end
    for y=0,h-1,12 do
        local len=math.min(7,h-y)
        ui:art("Strip",0,y,2,len,"mint")
        ui:art("Strip",w-2,y,2,len,"mint")
    end
end
local function guide(f)
    local x,y,d=destination(f)
    local frame=L.guide
    frame:ClearAllPoints()
    frame:SetPoint("TOP",UIParent,"CENTER",x,y)
    local caption=d and (d.side.."  •  Gap "..d.gap.."  •  Offset "..d.offset)
        or attached(L.moving,L.draft) and "Release to detach" or ""
    if frame.caption~=caption then
        frame.caption=caption
        local ui=frame.ui
        local w,h=f:GetWidth(),f:GetHeight()
        ui:begin()
        dashed(ui,w,h)
        if caption~="" then
            ui:card(w/2-104,5,208,24,"dark")
            ui:label(w/2-104,5,208,24,caption,12,"mint","CENTER")
        end
        if d then
            local edge=opposite[d.side]
            local gap=d.gap
            if vertical(edge) then ui:art("Strip",edge=="Left" and -gap or w+gap,0,2,h,"mint")
            else ui:art("Strip",0,edge=="Top" and -gap or h+gap,w,2,"mint") end
        end
        ui:finish()
    end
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
            for id=2,3 do
                if attached(id,L.draft) and follows(id,i,L.draft) then L.frames[id]:SetScale(nextScale) end
            end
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
        if i==2 and not L.draft.separateAnnouncements then link:Show() end
    end)
    f:SetScript("OnLeave",leave)
    f:SetScript("OnHide",leave)
    f:SetScript("OnMouseDown",function()
        if finishInput(true) then L.refresh() end
        closePicker()
        if L.selected~=i then L.selected=i; L.refresh() end
    end)
end

local function endDrag()
    local f=L.frames[L.moving]
    f:SetScript("OnUpdate",nil)
    f:StopMovingOrSizing()
    L.guide:Hide()
    for _,sample in ipairs(L.frames) do sample.groupOutline:Hide() end
end
local function dragHandle(handle,index)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart",function()
        if not L.draft or L.moving or L.resizing then return end
        local i=index==2 and not L.draft.separateAnnouncements and 1 or index
        local f=L.frames[i]
        L.solo=P.read(IsShiftKeyDown)
        L.moving=i
        L.bounds=footprint(i,f)
        f:StartMoving()
        if attached(i,L.draft) or (not L.solo and L.draft.snapGrid) then
            local frame=L.guide
            frame.caption=nil
            frame:SetScale(f:GetScale())
            frame:SetSize(f:GetWidth(),f:GetHeight())
            guide(f)
            frame:Show()
            f:SetScript("OnUpdate",guide)
        end
    end)
    handle:SetScript("OnDragStop",function()
        local i=L.moving
        if not i then return end
        local f=L.frames[i]
        endDrag()
        local x,y,d=destination(f)
        if d then
            L.draft[panels[i].dock]=d
        else
            if attached(i,L.draft) then
                local ratio=f:GetScale()/L.scale(i,L.draft)
                placement(i,"Separate")
                x,y=x*ratio,y*ratio
            end
            setPosition(i,x,y)
        end
        L.moving,L.solo,L.bounds=nil,nil,nil
        L.refresh()
    end)
end

local function mover(f,i)
    f.ui=P.UI.canvas(f,true)
    f.ui.readOnly=true
    f.ui.hit=function() end
    f:SetFrameStrata("DIALOG")
    local border=CreateFrame("Frame",nil,f)
    border:SetAllPoints(f)
    border:Hide()
    f.groupOutline=border
    local ui=P.UI.canvas(border,true)
    border:SetScript("OnShow",function()
        ui:begin()
        outline(ui,0,0,f:GetWidth(),f:GetHeight(),"mint")
        ui:finish()
    end)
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
    local function makeSlider()
        local slider=CreateFrame("Slider",nil,f)
        slider:SetOrientation("HORIZONTAL")
        slider:SetSize(162,30)
        slider:SetFrameLevel(f:GetFrameLevel()+4)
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
        return slider
    end
    L.widthSlider=makeSlider()
    L.widthSlider:SetScript("OnValueChanged",function(self,v)
        if self.syncing or not L.draft then return end
        finishInput(true)
        local p=panels[L.selected]
        L.draft[p.width]=panelWidth(p,v)
        L.refresh()
    end)
    local slider=makeSlider()
    L.scaleSlider=slider
    slider:SetPoint("TOPLEFT",128,-scaleY)
    slider:SetMinMaxValues(minScale,maxScale)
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
        if P.design or L.editKey=="scale" or L.editKey=="width" then finishInput(true); L.refresh()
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
    for _,key in ipairs({"scale","hidden","showReputation","hideExalted","reputationMaps","showAnnouncements",
        "nearby","worldRows","onlyKos"}) do
        L.draft[key]=P.cfg[key]
    end
    -- The retired Panels mode takes precedence in older mixed saves.
    L.draft.snapGrid=P.cfg.snapGrid==true and not P.cfg.snapPanels
    L.map,L.state=1,L.views[L.viewFor(maps[1][2])]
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
    local w,h=width,height
    if P.design and P.design.editor then w,h=P.design.editorWidth,P.design.editorHeight end
    L.window:SetPoint("TOP",UIParent,"CENTER",0,h/2)
    L.window:SetScale(math.min(1,(UIParent:GetHeight()-16)/math.max(520,h),(UIParent:GetWidth()-16)/w))
    updateGrid(L.draft)
    L.window:Show()
    L.refresh()
end

function L.close(save,stayClosed)
    if not L.draft then return end
    stopResize()
    finishInput(save)
    if L.moving then
        endDrag()
        L.moving,L.solo,L.bounds=nil,nil,nil
    end
    if save and not P.read(InCombatLockdown) then
        copyLayout(L.draft,P.cfg)
        P.cfg.showGrid,P.cfg.snapPanels=nil,nil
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
