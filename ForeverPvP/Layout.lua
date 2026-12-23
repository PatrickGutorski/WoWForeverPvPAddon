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
    if P.preview then return i~=3 end
    return L.enabled(i,L.area())
end

-- Layout drafts contain only these account settings. Combat, tracking, audio and
-- other settings always use the saved table, even while a sample is on screen.
local gridStep=32
local keys={"snapGrid","snapPanels","scale","hidden","bgView","showReputation","x","y",
    "showAnnouncements","separateAnnouncements","callX","callY",
    "nearby","worldFree","worldX","worldY","worldRows","onlyKos"}
local panels={
    {name="HUD",x="x",y="y"},
    {name="Calls",x="callX",y="callY",free="separateAnnouncements"},
    {name="Enemies",x="worldX",y="worldY",free="worldFree"},
}
local maps={
    {"ab","Arathi Basin","Blacksmith defended","1240 / 980"},
    {"av","Alterac Valley","Tower Point assaulted"},
    {"wsg","Warsong Gulch","Flag returned","2 / 1"},
    {"di","Darkspear Islands","Battle has begun"},
}
local states={"Default view","Small","Score","Objectives","Announcements","Waiting","Estimated",
    "Countdown","Starting","AFK","Inactive","Win","Loss","Partial","Unknown","Outside battle"}
local stateIndex={}
for i,state in ipairs(states) do stateIndex[state]=i end
-- Saved IDs predate Score. View 3 is the match summary.
L.views={[1]="Small",[4]="Score",[2]="Objectives"}
function L.nextView(current)
    if current==1 then return 4 end
    if current==4 then return 2 end
    return 1
end

-- The interactive /fpvp test command and the editor share fixtures, never a match.
function L.sample(code,state,cfg)
    local map=maps[3]
    for _,v in ipairs(maps) do if v[1]==code then map=v end end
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
        if not state or state=="Objectives" or m.debugAnnouncements then O.previewAnnouncements(m) end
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
    f:SetScale(cfg.scale or 1)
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
    elseif L.state=="Outside battle" then L.state="Default view" end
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
    if state=="Default view" then state=L.views[cfg.bgView] or "Objectives" end
    if state=="Outside battle" then
        L.match,L.view=nil,1
    else
        L.match,L.view=L.sample(maps[L.map][1],state,cfg)
    end
    drawSample(1,not cfg.hidden)
    if L.match and cfg.separateAnnouncements and not L.match.result then
        drawSample(2,cfg.showAnnouncements~=false or L.match.debugAnnouncements)
    else L.frames[2]:Hide() end
    if not L.match then drawSample(3,cfg.nearby~=false)
    else L.frames[3]:Hide() end
    L.frames[L.selected]:Raise()
end

local function controls()
    local ui,cfg,i=L.window.ui,L.draft,L.selected
    local p=panels[i]
    ui:begin()
    ui:icon("Settings",16,16,18,"mint")
    ui:label(44,8,91,34,"Edit HUD",18)
    ui:button(138,11,94,28,L.showAreas and "Layout" or "Visibility",function()
        L.showAreas=not L.showAreas
        controls()
    end).tip=L.showAreas and "Back to panel layout" or "Choose where this panel appears"
    ui:button(238,11,84,28,"Grid",function()
        L.showGrid=not L.showGrid
        if L.showGrid then drawGrid(); L.grid:Show() else L.grid:Hide() end
        controls()
    end,L.showGrid)
    local function change(fn)
        return function() fn(); L.refresh() end
    end
    for n,panel in ipairs(panels) do
        ui:button(14+(n-1)*104,52,100,32,panel.name,change(function() selectPanel(n) end),i==n)
    end
    local y=94
    local height=L.showAreas and 27 or 33
    local function row(title,value,fn)
        ui:card(14,y,308,height,"card")
        ui:label(25,y,144,height,title,13)
        ui:label(171,y,139,height,value,13,value=="Off" and "sub" or "mint","RIGHT")
        ui:hit(14,y,308,height,change(fn))
        y=y+height+3
    end
    local function toggle(title,key,on)
        row(title,on and "On" or "Off",function() cfg[key]=not on end)
    end
    if not L.showAreas then
        row("All panel sizes",string.format("%.0f%%",(cfg.scale or 1)*100),function()
            cfg.scale=cfg.scale==1.2 and .8 or cfg.scale==.8 and 1 or 1.2
        end)
    end
    if i==1 then row("Gameplay HUD",cfg.hidden and "Hidden" or "Visible",function() cfg.hidden=not cfg.hidden end)
    elseif i==2 then toggle("Announcements","showAnnouncements",cfg.showAnnouncements~=false)
    else toggle("Nearby enemies","nearby",cfg.nearby~=false) end
    if L.showAreas then
        for _,area in ipairs(L.areas) do
            local key=area[1]
            row(area[2],L.enabled(i,key,cfg) and "On" or "Off",function() L.toggleArea(cfg,i,key) end)
        end
    else
        if i==1 then
            row("Battle default",L.views[cfg.bgView] or "Objectives",function()
                cfg.bgView=L.nextView(cfg.bgView)
                L.state="Default view"
            end)
            toggle("Reputation","showReputation",cfg.showReputation)
        elseif i==2 then
            row("Placement",cfg.separateAnnouncements and "Separate" or "Below objectives",function()
                cfg.separateAnnouncements=not cfg.separateAnnouncements
            end)
            if not cfg.separateAnnouncements then
                local visible=not cfg.bgView or cfg.bgView==2
                ui:label(18,y,300,32,visible and "Inline calls appear in Objectives view." or "Inline calls need Objectives view.",12,visible and "sub" or "gold")
            end
        else
            row("Placement",cfg.worldFree and "Separate" or "Attached to HUD",function() cfg.worldFree=not cfg.worldFree end)
            row("Visible rows",tostring(cfg.worldRows or 8),function()
                cfg.worldRows=({[4]=6,[6]=8,[8]=10,[10]=4})[cfg.worldRows or 8] or 8
            end)
            row("Show players",cfg.onlyKos and "Kill on Sight only" or "All enemies",function() cfg.onlyKos=not cfg.onlyKos end)
        end
    end
    ui:art("Strip",14,279,308,1,"track")
    if free(i) then
        local x,y=L.coordinates(L.frames[i])
        ui:label(18,286,198,28,string.format("X   %.0f      Y   %.0f",x,y),13,"sub")
        ui:button(218,286,104,28,"Reset",change(function() cfg[p.x],cfg[p.y]=nil,nil end))
        for n,v in ipairs({{"Left",-1,0},{"Right",1,0},{"Up",0,1},{"Down",0,-1}}) do
            ui:button(14+(n-1)*78,320,74,28,v[1],change(function()
                local step=P.read(IsShiftKeyDown) and 10 or 1
                cfg[p.x],cfg[p.y]=x+v[2]*step,y+v[3]*step
            end))
        end
        ui:label(18,350,300,24,"Drag a panel. Shift-click to nudge by 10.",12,"sub")
    else
        ui:label(18,291,300,28,"This panel follows the HUD.",14)
        ui:label(18,319,300,22,"Choose Separate to position it on its own.",12,"sub")
        ui:button(14,347,308,28,"Select HUD",change(function() L.selected=1 end))
    end
    ui:art("Strip",14,384,308,1,"track")
    ui:label(18,389,191,24,"SAMPLE  •  Temporary",11,"sub")
    ui:button(214,388,108,24,"Diagnostics",L.diagnostics).tip="Copy performance counts and unavailable game events"
    if i==3 then
        ui:label(18,420,300,28,"Outside battle",14)
        if not cfg.worldFree and cfg.hidden then
            ui:label(18,452,300,26,"Hidden HUD uses separate placement.",12,"gold")
        end
    else
        local function picker(y,value,fn)
            ui:button(14,y,36,29,"<",change(function() fn(-1) end))
            ui:label(54,y,228,29,value,13,"text","CENTER")
            ui:button(286,y,36,29,">",change(function() fn(1) end))
        end
        picker(416,maps[L.map][2],function(delta)
            L.map=(L.map-1+delta)%#maps+1
            if L.state=="Outside battle" then L.state="Default view" end
        end)
        if i==1 then
            picker(450,L.state,function(delta) L.state=states[(stateIndex[L.state]-1+delta)%#states+1] end)
        else ui:label(18,450,300,29,"Objectives",13,"sub","CENTER") end
    end
    ui:button(14,490,150,30,"Snap to grid",change(function()
        cfg.snapGrid=not cfg.snapGrid
        if cfg.snapGrid then L.showGrid=true; drawGrid(); L.grid:Show() end
    end),cfg.snapGrid).tip="Align the top center to the grid when you drop a panel."
    ui:button(172,490,150,30,"Snap to panels",change(function()
        cfg.snapPanels=not cfg.snapPanels
    end),cfg.snapPanels).tip="Align nearby edges and centers. Panel alignment takes priority over grid lines."
    ui:button(14,535,150,34,"Cancel",function() L.close(false) end)
    ui:button(172,535,150,34,"Save",function() L.close(true) end,true)
    ui:finish()
end

function L.update()
    if P.d.live~=L.live or P.read(InCombatLockdown) then
        L.close(false,true)
    elseif L.match and L.match.debugAnnouncements and not L.moving then
        drawSample(1,not L.draft.hidden)
        if L.draft.separateAnnouncements then drawSample(2,true) end
    end
end

function L.refresh()
    scene()
    controls()
end

-- Work in panel coordinates. All three samples share the same scale.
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
    end
    -- Only one independent companion is visible in each scene. Attached
    -- enemies already follow the HUD and must never attract their parent.
    if cfg.snapPanels then
        local limit=10/scale
        for i,other in ipairs(L.frames) do
            if other~=f and other:IsShown() and free(i) then
                local ox,oy=L.coordinates(other)
                local ow,oh=other:GetWidth(),other:GetHeight()
                if math.abs(x-ox)<=(w+ow)/2+limit and math.abs(y-h/2-oy+oh/2)<=(h+oh)/2+limit then
                    sx=align(x,w,ox,ow,limit,sx)
                    sy=align(y-h/2,h,oy-oh/2,oh,limit,sy-h/2)+h/2
                end
            end
        end
    end
    local right=math.max(0,(UIParent:GetWidth()/scale-w)/2)
    local top=UIParent:GetHeight()/(2*scale)
    return math.max(-right,math.min(right,sx)),math.min(top,math.max(h-top,sy))
end

local function guide(f)
    local x,y=destination(f)
    local frame=L.guide
    frame:ClearAllPoints()
    frame:SetPoint("TOP",UIParent,"CENTER",x,y)
end

local function mover(f,i)
    f.ui=P.UI.canvas(f,true)
    f.ui.readOnly=true
    f.ui.hit=function() end
    f:SetFrameStrata("DIALOG")
    f:SetScript("OnMouseDown",function()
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
    local f=panel("ForeverPvPLayout",336,584)
    L.window=f
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetPoint("LEFT",24,0)
    f.ui=P.UI.canvas(f)
    f:Hide()
    f:SetScript("OnHide",function() if L.draft then L.close(false) end end)
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent",function() if L.draft then L.close(false,true) end end)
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
    L.map,L.state=1,"Default view"
    selectPanel(i or 1)
    P.window:Hide()
    P.world.menu:Hide()
    P.world.clearTargets()
    O.beginCalls()
    O.endCalls()
    P.hud:Hide()
    P.announcementPanel:Hide()
    P.world.panel:Hide()
    L.window:SetScale(math.min(1,(UIParent:GetHeight()-16)/584,(UIParent:GetWidth()-16)/336))
    if L.showGrid or L.draft.snapGrid then L.showGrid=true; drawGrid(); L.grid:Show() end
    L.window:Show()
    L.refresh()
end

function L.close(save,stayClosed)
    if not L.draft then return end
    if L.moving then
        L.frames[L.moving]:SetScript("OnUpdate",nil)
        L.frames[L.moving]:StopMovingOrSizing()
        L.guide:Hide()
        L.moving=nil
    end
    if save and not P.read(InCombatLockdown) then
        if L.draft.bgView~=P.cfg.bgView and P.d.live and not P.d.live.result then P.view=L.draft.bgView end
        copy(L.draft,P.cfg)
        P.place()
    end
    L.draft,L.match,L.live=nil,nil,nil
    if P.copy then P.copy:Hide() end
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
