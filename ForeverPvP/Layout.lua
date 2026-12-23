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
local keys={"snapGrid","hudScale","callScale","worldScale","x","y",
    "callX","callY","worldX","worldY","separateAnnouncements","worldFree",
    "callAttached","callDock","worldDock"}
local panels={
    {name="Battle",scale="hudScale",x="x",y="y"},
    {name="Alerts",scale="callScale",x="callX",y="callY",dock="callDock"},
    {name="Threats",scale="worldScale",x="worldX",y="worldY",dock="worldDock"},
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

-- Dashboard samples are independent of the editor's draft and live match.
function L.panelSample(state)
    return sample(maps[1],state,{separateAnnouncements=true})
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

local width,height=590,564
local scaleY,positionY=296,340
local gapY,offsetY=326,398
local names={"Battle HUD","Battle Alerts","Threat Tracker"}
local accent="a7c7ff"
local function editorHeight()
    if attached(L.selected,L.draft) then return height end
    return free(L.selected) and 446 or 370
end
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

local function setSpacing(i,key,value)
    local d=dock(i,L.draft)
    local nextDock={parent=d.parent,side=d.side,align=d.align,gap=d.gap,offset=d.offset}
    -- Keep typed offsets within the screen's span, even at minimum scale.
    local limit=math.ceil(math.max(UIParent:GetWidth(),UIParent:GetHeight())*100/minScale)
    local low,high=-limit,limit
    if key=="gap" then low,high=0,64 end
    nextDock[key]=math.max(low,math.min(high,math.floor(value+.5)))
    L.draft[panels[i].dock]=nextDock
end

-- The same edit box handles coordinates, scale and attachment spacing.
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
    if key=="gap" or key=="offset" then
        setSpacing(L.selected,key,value)
        return true
    end
    local f=L.frames[L.selected]
    local x,y=L.coordinates(f)
    if key==1 then x=value else y=value end
    setPosition(L.selected,clamp(f,x,y))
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
        field:SetSize(86,32)
        field:SetPoint("TOPLEFT",488,-scaleY)
        L.originalText=string.format("%.0f",L.scale(L.selected,L.draft)*100)
    elseif n=="gap" or n=="offset" then
        field:SetSize(136,32)
        field:SetPoint("TOPLEFT",404,n=="gap" and -gapY or -offsetY)
        L.originalText=tostring(dock(L.selected,L.draft)[n])
    else
        field:SetSize(136,32)
        field:SetPoint("TOPLEFT",50+(n-1)*216,-positionY)
        L.originalText=string.format("%.0f",n==1 and x or y)
    end
    field:SetText(L.originalText)
    field:Show()
    field:SetFocus()
    field:HighlightText()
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

-- Anchor each list under its own field, within the editor's bounds.
local function openPicker(key)
    if finishInput(true) then L.refresh() end
    local f=L.picker
    if key==L.picking then closePicker(); return end
    L.picking=key
    local map,target=key=="Map",key=="Attach to"
    local i=L.selected
    local values=map and maps or target and {1,5-i} or states
    local cols=key=="State" and 2 or 1
    local rows=math.ceil(#values/cols)
    local w=map and 188 or target and 434 or 358
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",map and 122 or target and 140 or 216,target and -288 or -46)
    f:SetSize(w,rows*29+10)
    local ui=f.ui
    ui:begin()
    ui:art("Strip",0,0,w,rows*29+10,"track",-7)
    ui:art("Strip",1,1,w-2,rows*29+8,"nav",-6)
    for n,v in ipairs(values) do
        local name=map and v[2] or target and names[v] or v
        local active=map and L.map==n or target and parent(i,L.draft)==v or key=="State" and L.state==name
        local disabled=target and not canParent(i,v)
        local span=(w-10)/cols
        local x,y=5+math.floor((n-1)/rows)*span,5+(n-1)%rows*29
        if active then
            ui:card(x,y,span,29,"active")
            ui:icon("Check",x+span-22,y+8,13,"mint")
        end
        ui:label(x+9,y,span-33,29,name,12,disabled and "dim" or active and "mint" or "text")
        if disabled then
            ui:icon("Lock",x+span-22,y+8,13,"dim")
            ui:hit(x,y,span,29,nil,v==2 and not L.draft.separateAnnouncements
                and "Inline alerts cannot host another panel." or "This would create a circular attachment.")
        else
            ui:hit(x,y,span,29,function()
                if map then
                    L.map=n
                    if L.state=="Outside battle" then L.state=L.views[P.cfg.bgView] or "Objectives" end
                elseif target then
                    local d=dock(i,L.draft)
                    if parent(i,L.draft)~=v then setDock(i,v,d.side,d.align,0,d.gap) end
                else L.state=name end
                L.refresh()
            end)
        end
    end
    ui:finish()
    f:Show()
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
            local gap=(O.hudWidth*ratio+O.announcementWidth)/2+8
            local limit=(UIParent:GetWidth()/L.scale(i,cfg)-O.announcementWidth)/2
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

local presets={
    {name="Flank",alerts="Right",threats="Bottom",target=1,
        tip="Alerts on the right, Threats below Battle.",
        boxes={{5,2,35,19},{43,2,22,12},{9,24,27,8}}},
    {name="Stack",alerts="Bottom",threats="Bottom",target=2,
        tip="Battle, Alerts and Threats in a single column.",
        boxes={{16,0,38,12},{20,15,30,7},{16,25,38,8}}},
    {name="Split",alerts="Left",threats="Right",target=1,
        tip="Alerts on the left, Threats on the right.",
        boxes={{21,6,28,21},{0,6,18,14},{52,6,18,14}}},
}
local function presetDock(id,side)
    return {parent=id,side=side,align=vertical(side) and "Start" or "Center",gap=4,offset=0}
end
local function matches(cfg,i,id,side)
    local d=dock(i,cfg)
    return attached(i,cfg) and parent(i,cfg)==id and d.side==side
        and d.align==(vertical(side) and "Start" or "Center") and d.gap==4 and d.offset==0
end

-- Measure the intended footprint, since WoW can clamp a child against the screen
-- before GetCenter reflects its full distance from the parent.
local function fitPreset(preset)
    local hud,calls,tracker=unpack(L.frames)
    local hw=hud:GetWidth()/2
    local left,right,bottom=hw,hw,hud:GetHeight()
    if preset.alerts=="Left" then
        left=left+4+calls:GetWidth()
        right=right+4+tracker:GetWidth()
        bottom=math.max(bottom,calls:GetHeight(),tracker:GetHeight())
    elseif preset.alerts=="Right" then
        right=right+4+calls:GetWidth()
        bottom=math.max(bottom+4+tracker:GetHeight(),calls:GetHeight())
    else
        bottom=bottom+8+calls:GetHeight()+tracker:GetHeight()
    end
    local w,h=UIParent:GetWidth()/(2*hud:GetScale()),UIParent:GetHeight()/(2*hud:GetScale())
    local x,y=L.coordinates(hud)
    local sx,sy=x,y
    if left+right<=w*2 then sx=math.max(left-w,math.min(w-right,x)) end
    if bottom<=h*2 then sy=math.max(bottom-h,math.min(h,y)) end
    if x~=sx or y~=sy then
        setPosition(1,sx,sy)
        L.place(hud,1,L.draft)
    end
end

local function picker(ui,key,x,y,w,value)
    ui:card(x,y,w,32,"raised")
    ui:label(x+10,y,w-32,32,value,12)
    ui:icon("Right",x+w-20,y+10,12,accent):SetTexCoord(0,1,1,1,0,0,1,0)
    ui:hit(x,y,w,32,function() openPicker(key) end,key)
end

local function header(ui,cfg,change)
    ui:art("Strip",0,0,width,56,"nav",-6)
    ui:icon("Move",16,20,16,accent)
    ui:label(40,12,80,32,"Edit HUD",16,"text","LEFT",true)
    picker(ui,"Map",122,12,154,maps[L.map][2])
    picker(ui,"State",284,12,130,L.state)
    ui:card(422,12,120,32,"card")
    ui:label(431,12,81,32,"Snap to grid",12)
    local tint=cfg.snapGrid and accent or "track"
    ui:art("Disc",508,21,14,14,tint)
    ui:art("Strip",515,21,12,14,tint)
    ui:art("Disc",520,21,14,14,tint)
    ui:art("Disc",cfg.snapGrid and 522 or 510,23,10,10,cfg.snapGrid and "bg" or "text",2)
    ui:hit(422,12,120,32,change(function()
        cfg.snapGrid=not cfg.snapGrid
        updateGrid(cfg)
    end),cfg.snapGrid and "Disable grid snapping" or "Enable grid snapping")
    ui:card(550,12,32,32,"card")
    ui:icon("Close",558,20,16,"text")
    ui:hit(550,12,32,32,function() L.close(false) end,"Close without saving")
end

local function quickLayouts(ui,cfg)
    ui:label(16,60,130,20,"QUICK LAYOUTS",11,"sub")
    ui:art("Strip",128,70,446,1,"track")
    for n,preset in ipairs(presets) do
        local x=16+(n-1)*189
        local selected=matches(cfg,2,1,preset.alerts) and matches(cfg,3,preset.target,preset.threats)
        local tint=selected and "mint" or "sub"
        ui:card(x,84,180,62,selected and "active" or "card")
        if selected then ui:icon("Check",x+157,91,14,tint) end
        for k,r in ipairs(preset.boxes) do
            local bx,by=x+55+r[1],89+r[2]
            ui:art("Strip",bx,by,r[3],r[4],tint,0,k==1 and .35 or .10)
            outline(ui,bx,by,r[3],r[4],tint)
            ui:art("Strip",bx+3,by+3,math.floor(r[3]/2),1,tint)
        end
        ui:label(x,123,180,20,preset.name,13,tint,"CENTER")
        ui:hit(x,84,180,62,function()
            finishInput(true)
            L.confirmReset=nil
            cfg.separateAnnouncements,cfg.callAttached,cfg.worldFree=true,true,false
            cfg.callDock=presetDock(1,preset.alerts)
            cfg.worldDock=presetDock(preset.target,preset.threats)
            L.refresh(preset)
        end,preset.tip)
    end
end

local function tabs(ui,i,change)
    ui:art("Strip",0,156,width,42,"nav",-4)
    for n,panel in ipairs(panels) do
        local x=16+(n-1)*186
        local tint=n==i and "mint" or "sub"
        if n==i then ui:art("Strip",x,196,186,2,"mint") end
        ui:icon(P.UI.panelIcons[n],x+50,170,14,tint)
        ui:label(x+73,156,110,42,panel.name,14,tint)
        ui:hit(x,156,186,42,change(function() L.selected=n end))
    end
end

-- The three anchors on each side map directly to WoW's Start/Center/End.
local alongVertical={Start="Top",Center="Center",End="Bottom"}
local alongHorizontal={Start="Left",Center="Center",End="Right"}
local function direction(side,align)
    return (vertical(side) and alongVertical or alongHorizontal)[align]
end
local function anchorMap(ui,i,id,d,change)
    ui:label(16,298,145,22,"Anchor point",13)
    ui:label(162,298,184,22,d.side.."  •  "..direction(d.side,d.align),12,"mint","RIGHT")
    ui:card(16,326,330,144,"nav")
    ui:card(52,356,258,84,"raised")
    ui:icon(P.UI.panelIcons[id],114,378,16,"sub")
    ui:label(140,374,154,24,names[id],14)
    ui:label(56,402,250,20,"Slide along an edge or pull away.",12,"sub","CENTER")
    local occupied
    for _,side in ipairs(sides) do
        local v=vertical(side)
        local allowed=validSide(i,id,side)
        if not allowed then
            local other=5-i
            if parent(other,L.draft)==i then
                occupied=side.." blocked by linked "..panels[other].name
            else
                occupied=side.." used by "..panels[id==1 and other or 1].name
            end
        end
        for n,a in ipairs(alignments) do
            local x=v and (side=="Left" and 16 or 310) or 52+(n-1)*86
            local y=v and 356+(n-1)*28 or (side=="Top" and 326 or 440)
            local w,h=v and 36 or 86,v and 28 or 30
            local cx,cy=x+w/2,y+h/2
            if allowed then
                local selected=side==d.side and a==d.align
                local tint=selected and "mint" or "sub"
                if selected then ui:art("Disc",cx-9,cy-9,18,18,tint,0) end
                ui:art("Disc",cx-7,cy-7,14,14,selected and "nav" or tint,1)
                ui:art("Disc",cx-5,cy-5,10,10,selected and tint or "nav",2)
                ui:hit(x,y,w,h,change(function()
                    setDock(i,id,side,a,0,dock(i,L.draft).gap)
                end),side.." edge, "..direction(side,a))
            else
                ui:icon("Lock",cx-7,cy-7,14,"dim")
                ui:hit(x,y,w,h,nil,occupied)
            end
        end
    end
    if occupied then ui:icon("Lock",16,477,12,"sub") end
    ui:label(occupied and 34 or 16,473,310,20,occupied or "Choose a point along any edge.",12,"sub")
end

local function spacing(ui,i,d,change)
    for _,key in ipairs({"gap","offset"}) do
        local y=key=="gap" and gapY or offsetY
        local name=key=="gap" and "Gap" or "Offset"
        ui:label(370,y-26,204,22,name,12,"sub")
        ui:card(370,y,204,32,"raised")
        ui:label(404,y,136,32,d[key],13,"text","CENTER")
        ui:hit(404,y,136,32,function() editValue(key) end,"Edit "..name)
        for _,sign in ipairs({-1,1}) do
            local x=sign==1 and 540 or 370
            ui:icon(sign==1 and "Plus" or "Minus",x+10,y+9,14,"mint")
            ui:hit(x,y,34,32,change(function()
                local delta=sign*(P.read(IsShiftKeyDown) and 10 or 1)
                setSpacing(i,key,dock(i,L.draft)[key]+delta)
            end),(sign==1 and "Increase " or "Decrease ")..name)
        end
    end
    ui:label(370,443,204,20,"Shift-click for ±10",12,"sub")
end

local function sizeAndPosition(ui,i,cfg,change)
    ui:label(16,260,180,24,"SIZE & POSITION",11,"sub")
    ui:label(360,260,214,24,"Shift-click for ±10",11,"sub","RIGHT")
    local percent=math.floor(L.scale(i,cfg)*100+.5)
    ui:label(16,scaleY,110,32,"Panel scale",13,"sub")
    L.scaleSlider.syncing=true
    L.scaleSlider:SetValue(percent)
    L.scaleSlider.syncing=false
    L.scaleSlider:Show()
    ui:card(488,scaleY,86,32,"raised")
    ui:label(488,scaleY,86,32,percent.."%",13,"mint","CENTER")
    ui:hit(488,scaleY,86,32,function() editValue("scale") end,"Edit scale (50–200%)")
    local x,y=L.coordinates(L.frames[i])
    for n,axis in ipairs({"X","Y"}) do
        local left=16+(n-1)*216
        ui:card(left,positionY,204,32,"card")
        ui:label(left+34,positionY,136,32,string.format("%s  %.0f",axis,n==1 and x or y),13,"text","CENTER")
        ui:hit(left+34,positionY,136,32,function() editValue(n) end,"Edit "..axis)
        for _,sign in ipairs({-1,1}) do
            local bx=left+(sign==1 and 170 or 0)
            ui:icon(sign==1 and "Plus" or "Minus",bx+10,positionY+9,14,"mint")
            ui:hit(bx,positionY,34,32,change(function()
                local sx,sy=L.coordinates(L.frames[i])
                local delta=sign*(P.read(IsShiftKeyDown) and 10 or 1)
                setPosition(i,sx+(n==1 and delta or 0),sy+(n==2 and delta or 0))
            end),n==1 and (sign==1 and "Right" or "Left") or (sign==1 and "Up" or "Down"))
        end
    end
    ui:button(448,positionY,126,32,"Reset X/Y",change(function() setPosition(i,nil,nil) end)).tip="Reset position"
end

local function footer(ui,cfg,bottom,change)
    local y=bottom-48
    ui:art("Strip",0,y-12,width,1,"track")
    if L.confirmReset then
        ui:label(16,y,300,36,"Reset all three panels and the grid?",13)
        ui:button(348,y,100,36,"Back",change())
        ui:button(458,y,116,36,"Reset all",change(function()
            copyLayout({},cfg)
            cfg.snapGrid=false
            cfg.hudScale,cfg.callScale,cfg.worldScale=1,1,1
            updateGrid(cfg)
        end),true)
        return
    end
    ui:icon("Reset",16,y+11,14,"sub")
    ui:label(38,y,88,36,"Reset all",13,"sub")
    ui:hit(16,y,110,36,change(function() L.confirmReset=true end),"Reset placement, positions, scales and grid")
    ui:button(348,y,100,36,"Cancel",function() L.close(false) end)
    ui:card(458,y,116,36,accent)
    ui:icon("Check",487,y+11,14,"bg")
    ui:label(509,y,60,36,"Save",13,"bg")
    ui:hit(458,y,116,36,function() L.close(true) end)
end

local function controls()
    closePicker()
    local ui,cfg,i=L.window.ui,L.draft,L.selected
    local function change(fn)
        return function()
            finishInput(true)
            L.confirmReset=nil
            if fn then fn() end
            L.refresh()
        end
    end
    local linked=not free(i)
    local anchored=attached(i,cfg)
    local bottom=editorHeight()
    L.window:SetSize(width,bottom)
    ui:begin()
    header(ui,cfg,change)
    quickLayouts(ui,cfg)
    tabs(ui,i,change)
    if i==1 then
        ui:icon("Move",16,220,16,"mint")
        ui:label(42,212,532,32,"Drag Battle to move its group. Resize from the bottom right.",13,"sub")
    else
        ui:label(16,212,120,32,"Placement",13,"sub")
        local modes=i==2 and {"Inline","Attached","Separate"} or {"Attached","Separate"}
        local span=(434+4)/#modes
        for n,mode in ipairs(modes) do
            local x=140+(n-1)*span
            local selected=mode==(anchored and "Attached" or linked and "Inline" or "Separate")
            ui:card(x,212,span-4,32,selected and "active" or "card")
            ui:label(x,212,span-4,32,mode,13,selected and "mint" or "sub","CENTER")
            ui:hit(x,212,span-4,32,change(function() placement(i,mode) end))
        end
    end
    if linked then
        L.scaleSlider:Hide()
        if anchored then
            local d,id=dock(i,cfg),parent(i,cfg)
            ui:label(16,254,120,32,"Attach to",13,"sub")
            picker(ui,"Attach to",140,254,434,names[id])
            anchorMap(ui,i,id,d,change)
            spacing(ui,i,d,change)
        else
            ui:card(16,254,558,44,"nav")
            ui:icon("Linked",28,268,16,"mint")
            ui:label(54,254,505,44,"Inline alerts share Battle HUD size and position.",13,"sub")
        end
    else
        sizeAndPosition(ui,i,cfg,change)
    end
    footer(ui,cfg,bottom,change)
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

function L.refresh(preset)
    scene()
    if preset then fitPreset(preset) end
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
    f.ui=P.UI.sampleCanvas(f)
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
    local slider=CreateFrame("Slider",nil,f)
    L.scaleSlider=slider
    slider:SetOrientation("HORIZONTAL")
    slider:SetPoint("TOPLEFT",140,-scaleY)
    slider:SetSize(328,32)
    slider:SetFrameLevel(f:GetFrameLevel()+4)
    slider:SetMinMaxValues(minScale,maxScale)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    slider:EnableMouse(true)
    local track=slider:CreateTexture(nil,"BACKGROUND")
    track:SetPoint("CENTER")
    track:SetSize(326,4)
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
        elseif L.editKey=="gap" then editValue("offset")
        elseif L.editKey=="offset" then editValue("gap")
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
    -- The retired Panels mode takes precedence in older mixed saves.
    L.draft.snapGrid=P.cfg.snapGrid==true and not P.cfg.snapPanels
    L.map,L.state=1,L.views[P.cfg.bgView] or "Objectives"
    L.confirmReset=nil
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
    L.window:SetPoint("TOP",UIParent,"CENTER",0,editorHeight()/2)
    L.window:SetScale(math.min(1,(UIParent:GetHeight()-16)/height,(UIParent:GetWidth()-16)/width))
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
