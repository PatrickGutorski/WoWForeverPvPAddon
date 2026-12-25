local P,cmd=...
local L,cfg=P.layout,P.cfg
local hud,calls,enemies=unpack(L.frames)
-- Emulate WoW's relative anchors and the absolute anchor while dragging.
for _,f in ipairs(L.frames) do
    local point,center,top=f.SetPoint,f.GetCenter,f.GetTop
    function f:GetWidth() return self.width end
    function f:GetHeight() return self.height end
    function f:SetPoint(anchor,target,relative,x,y)
        point(self,anchor,target,relative,x,y)
        self.anchor,self.dx,self.dy=anchor,x,y
    end
    function f:GetCenter()
        if self.x~=hud and self.x~=calls and self.x~=enemies then return center(self) end
        local function shift(p,w) return p:find("LEFT") and -w/2 or p:find("RIGHT") and w/2 or 0 end
        return self.x:GetCenter()+shift(self.y,self.x.width)-shift(self.anchor,self.width)+self.dx
    end
    function f:GetTop()
        if self.x~=hud and self.x~=calls and self.x~=enemies then return top(self) end
        local function shift(p,h) return p:find("TOP") and 0 or p:find("BOTTOM") and -h or -h/2 end
        return self.x:GetTop()+shift(self.y,self.x.height)-shift(self.anchor,self.height)+self.dy
    end
    function f:StartMoving()
        self:SetPoint("TOP",UIParent,"CENTER",L.coordinates(self))
    end
end
local function has(frame,text,rgb)
    for _,label in ipairs(frame.ui.pools.text) do
        if label.visible and label.text==text and (not rgb or label.rgb==rgb) then return true end
    end
    return false
end
local function checkAlertRows(frame,left)
    local count,previous=0,nil
    for _,t in ipairs(frame.ui.pools.tex) do
        if t.visible and t.width==2 and t.height==20 and t.x==left+6 then
            local aligned=false
            for _,label in ipairs(frame.ui.pools.text) do
                if label.visible and label.x==left+14 and label.y==t.y+3 then aligned=true end
            end
            assert(aligned)
            if previous then assert(previous-t.y==P.UI.hud.step) end
            previous=t.y
            count=count+1
        end
    end
    assert(count==4)
end
local function press(title,top)
    local ui=L.picker:IsShown() and L.picker.ui or L.window.ui
    for _,hit in ipairs(ui.pools.hits) do
        if hit.visible and hit.tip==title then hit.action(); return end
    end
    for _,label in ipairs(ui.pools.text) do
        if label.visible and label.text==title and (not top or label.y==-top) then
            for _,hit in ipairs(ui.pools.hits) do
                if hit.visible and hit.y==label.y and label.x>=hit.x and label.x<hit.x+hit.width then
                    hit.action()
                    return
                end
            end
        end
    end
    error("Missing editor control "..title)
end
local function open(tip)
    for _,hit in ipairs(P.window.ui.pools.hits) do
        if hit.visible and hit.tip==tip then hit.action(); return end
    end
    error("Missing settings shortcut "..tip)
end
local function openEditor(panel)
    local count=0
    for _,label in ipairs(P.window.ui.pools.text) do
        if label.visible then
            assert(label.text~="Position and size")
            if label.text=="Edit HUD" then
                assert(label.x<204)
                count=count+1
            end
        end
    end
    assert(count==1)
    open("Edit HUD")
    assert(L.selected==panel)
end
local function place(panel,mode)
    openEditor(panel=="Battle Alerts" and 2 or 3)
    press(mode)
    press("Save")
end
local live,practice,count,activeView=P.d.live,P.preview,#P.d.matches,P.view
local ping=P.ping
P.ping=function() error("Unexpected sample audio") end
cfg.playerPing=true
P.setting=open
open("Enable Battle HUD")
assert(cfg.hidden and has(P.window,"SHOW IN WHEN ENABLED"))
open("Enable Battle HUD")
assert(not cfg.hidden)
assert(cfg.showReputation==false)
open("Reputation bar")
open("Arathi Basin")
openEditor(1)
assert(not has(hud,"4,200 / 12,000"))
press("Map")
press("Warsong Gulch")
assert(has(hud,"4,200 / 12,000"))
press("State")
press("Flag carried")
local sweeps=hud.ui.pools.sweeps
assert(L.view==2 and sweeps.used==2 and has(hud,"Flag taken"))
assert(L.match.nodes[1].side=="Horde" and L.match.nodes[2].side=="Alliance")
press("Map")
press("Darkspear Islands")
assert(L.state=="Flag carried" and L.match.nodes[5].state=="Carried")
assert(sweeps.used==1 and not sweeps[2]:IsShown())
local x=sweeps[1].x
sweeps[1].scripts.OnUpdate(sweeps[1],.25)
assert(sweeps[1].x>x)
press("State")
press("Objectives")
assert(sweeps.used==0 and not sweeps[1]:IsShown())
press("State")
press("Flag carried")
for _,name in ipairs({"Alterac Valley","Arathi Basin"}) do
    press("Map")
    press(name)
    assert(L.state=="Objectives" and sweeps.used==0)
    press("State")
    assert(not has(L.picker,"Flag carried"))
    press("Objectives")
end
assert(P.d.live==live and not P.objectives.callsActive())
press("Cancel")
open("Arathi Basin")
openEditor(1)
assert(L.window:IsShown() and not P.window:IsShown() and not P.hud:IsShown())
assert(has(L.window,"Battle") and has(L.window,"Alerts") and has(L.window,"Threats"))
for _,icon in ipairs({"BattleHUD","BattleAlerts","ThreatTracker"}) do
    for _,frame in ipairs({P.window,L.window}) do
        local found=false
        for _,texture in ipairs(frame.ui.pools.tex) do
            if texture.visible and texture.texturePath:find(icon..".tga",1,true) then found=true end
        end
        assert(found,"Missing panel icon "..icon)
    end
end
press("Grid")
assert(L.grid:IsShown())
press("Off")
assert(not L.grid:IsShown())
assert(not has(L.window,"Reputation") and not has(L.window,"Visibility"))
for _,size in ipairs({1.2,.8,1}) do
    L.scaleSlider.scripts.OnValueChanged(L.scaleSlider,size*100)
    assert(hud.scale==size and P.hud.scale==1)
    for _,mode in ipairs({1,4,2}) do
        press("State")
        press(L.views[mode])
        P.render()
        assert(hud:IsShown() and L.state==L.views[mode] and has(hud,"4,200 / 12,000") and has(hud,"35.0%") and has(hud,"+275 rep"))
        assert(has(hud,"1240 / 980")==(mode==1))
        assert(has(hud,"Alliance")==(mode~=1))
        assert(has(hud,"Gold Mine")==(mode==2))
        assert(not hud.ui.pools.hits and not P.objectives.callsActive())
        assert(P.d.live==live and P.preview==practice and #P.d.matches==count and P.view==activeView)
    end
end
assert(not has(L.window,"Battle HUD"))
press("Right")
assert(L.draft.x==201 and L.draft.y==200)
local shift=IsShiftKeyDown
IsShiftKeyDown=function() return true end
press("Down")
IsShiftKeyDown=shift
assert(L.draft.y==190)
press("Reset position")
assert(not L.draft.x and not L.draft.y)
hud.scripts.OnDragStart()
assert(L.moving==1)
P.render()
hud.scripts.OnDragStop()
assert(L.draft.x==200 and L.draft.y==200 and not cfg.x)
L.inline.scripts.OnEnter()
assert(L.inline.linkIcon:IsShown())
L.inline.scripts.OnLeave()
assert(not L.inline.linkIcon:IsShown())
L.inline.scripts.OnMouseDown()
assert(L.selected==2 and has(L.window,"Separate"))
L.inline.scripts.OnDragStart()
assert(L.moving==1)
hud.cx,hud.top=41,150
L.inline.scripts.OnDragStop()
assert(L.draft.x==41 and L.draft.y==150 and not L.draft.callX and enemies.x==hud)
assert(L.selected==2 and not L.moving)
assert(has(L.window,"Inline alerts share Battle HUD size and position."))
assert(not has(L.window,"Inside Battle HUD") and not has(L.window,"Select Battle HUD"))
assert(not has(L.window,"SIZE & POSITION") and not L.scaleSlider:IsShown())
do
    local h,top=L.window.height,L.window.top
    press("Separate")
    assert(L.window.height>h and L.window.top==top and L.scaleSlider:IsShown())
    press("Inline")
    assert(L.window.height==h and L.window.top==top and not L.scaleSlider:IsShown())
end
press("Battle")
assert(L.selected==1)
press("Alerts")
assert(has(hud,"Battle Alerts","ffffff") and has(hud,"3 Incoming") and not calls:IsShown())
checkAlertRows(hud,12)
assert(not has(L.window,"Drag during play"))
press("Cancel")
open("Reputation bar")
cfg.infer=true
P.nav[12].action()
openEditor(2)
press("Separate")
assert(calls:IsShown() and calls.width==P.objectives.announcementWidth and calls.ui.pools.text.used==13 and calls.ui.pools.text[2].text=="4")
assert(not P.announcementPanel:IsShown() and not calls.ui.pools.hits and not has(hud,"Battle Alerts"))
assert(has(calls,"3 Incoming"))
checkAlertRows(calls,0)
assert(has(L.window,"Inline") and not cfg.separateAnnouncements)
hud.scripts.OnMouseDown()
assert(L.selected==1)
do
    local previous=SetCursor
    SetCursor=function() error("Panel hover must preserve the game cursor") end
    for _,frame in ipairs({hud,calls}) do
        frame.scripts.OnEnter()
        assert(not frame.linkIcon:IsShown())
        frame.scripts.OnLeave()
    end
    SetCursor=previous
end
calls.scripts.OnMouseDown()
assert(L.selected==2)
calls.scripts.OnDragStart()
assert(L.moving==2)
calls.cx,calls.top=200,200
calls.scripts.OnDragStop()
assert(L.draft.callX==200 and L.draft.callY==200 and not cfg.callX)
for _,state in ipairs({"Objectives","Win","Outside battle"}) do
    press("State")
    press(state)
    for _,tab in ipairs({"Threats","Battle","Alerts","Threats"}) do
        press(tab)
        assert(L.state==state and hud:IsShown() and calls:IsShown() and enemies:IsShown())
        assert(has(calls,"Battle Alerts") and has(enemies,"Threat Tracker"))
    end
end
local w=P.world
local pending,alert=w.pending,w.alert
assert(hud:IsShown() and calls:IsShown() and enemies:IsShown() and has(enemies,"Threat Tracker","ffffff") and has(enemies,"Bloodrage"))
assert(not has(enemies,"Vanish") and has(enemies,"15s","b8a6ff") and has(enemies,"Vanish   •   Shadowfang"))
assert(has(enemies,"?11s","b8a6ff") and has(enemies,"Targets you","ff8995"))
assert(not has(enemies,"Corpse camping") and not has(enemies,"Ganking"))
assert(has(enemies,"60","ffffff") and has(enemies,"58","ffffff"))
do
    local labels={}
    for _,l in ipairs(enemies.ui.pools.text) do if l.visible then labels[l.text]=l end end
    assert(labels.Shadowfang.y-labels.Frostbite.y==30 and labels.Frostbite.y-labels.Bloodrage.y==30)
    assert(labels.Shadowfang.y==labels["15s"].y and labels.Nightleaf.y==labels["?11s"].y)
    assert(labels.Shadowfang.textColor[4]>labels.Ironhide.textColor[4])
    assert(labels.Ironhide.textColor[4]>labels.Nightleaf.textColor[4])
end
assert(not has(enemies,"72%"))
enemies.scripts.OnDragStart()
assert(L.moving==3 and not has(L.window,"Reset X/Y"))
enemies.cx=enemies.cx+32
enemies.scripts.OnDragStop()
assert(not L.draft.x and not L.draft.worldX and enemies.x==hud and L.draft.worldDock.offset==32)
assert(L.draft.callX==200 and L.draft.callY==200)
press("Cancel")
P.nav[12].action()
place("Battle Alerts","Inline")
P.nav[13].action()
open("Kill on Sight only")
openEditor(3)
assert(not has(enemies,"Bloodrage") and has(enemies,"Shadowfang") and has(enemies,"Nightleaf"))
press("Cancel")
open("Kill on Sight only")
open("Enable Threat Tracker")
for _,limit in ipairs({10,4,6,8}) do
    open(tostring(limit))
    openEditor(3)
    assert(has(enemies,"+"..(11-limit).." more enemies"))
    assert(not cfg.nearby and enemies:IsShown() and not w.panel:IsShown())
    press("Cancel")
end
open("Enable Threat Tracker")
openEditor(3)
cfg.infer,cfg.prominent=false,false
L.refresh()
assert(not has(enemies,"Nightleaf") and not has(enemies,"Vanish   •   Shadowfang"))
cfg.infer,cfg.prominent=nil,nil
w.draw()
assert(w.pending==pending and w.alert==alert and not enemies.ui.pools.hits and not w.panel:IsShown())
assert(P.d.live==live and P.preview==practice and #P.d.matches==count)
press("Cancel")
assert(not L.draft and not L.grid:IsShown() and not enemies:IsShown() and P.window:IsShown())
assert(not cfg.worldFree and not cfg.scale and not cfg.bgView and not cfg.showReputation)
assert(not cfg.separateAnnouncements and not cfg.x)
open("Edit HUD")
assert(L.selected==3 and not has(L.window,"Visible rows") and has(L.window,"Attached"))
cfg.worldRows=6
press("Save")
assert(cfg.worldRows==6)
cfg.worldRows=8
assert(P.window:IsShown())
openEditor(3)
press("Separate")
assert(L.selected==3)
enemies.scripts.OnDragStart()
assert(L.moving==3)
enemies.scripts.OnDragStop()
assert(L.draft.worldX and L.draft.worldY and not cfg.worldX)
local detachedX=L.draft.worldX
press("Attached")
press("Separate")
assert(L.draft.worldX==detachedX)
press("Left")
press("Save")
assert(cfg.worldFree and cfg.worldX==detachedX-1 and w.panel:IsShown())
assert(not has(w.panel,"0") and has(w.panel,"No enemies detected"))
open("Hide when empty")
assert(cfg.worldHideEmpty and not w.panel:IsShown())
open("Hide when empty")
assert(w.panel:IsShown())
open("Enable Threat Tracker")
assert(not w.panel:IsShown())
open("Enable Threat Tracker")
assert(w.panel:IsShown())
cmd("edit")
press("Threats")
press("Reset position")
press("Save")
place("Threat Tracker","Attached")
assert(not cfg.worldFree and not cfg.worldX and not cfg.worldY)
P.nav[12].action()
openEditor(2)
L.window.scripts.OnHide()
assert(not L.draft and not cfg.separateAnnouncements and P.window:IsShown())
cmd("")
cmd("edit")
press("Edit scale (50–200%)")
L.input:SetText("137%")
L.input.scripts.OnEnterPressed()
assert(hud.scale==1.37 and not cfg.scale)
press("Edit scale (50–200%)")
L.input:SetText("900")
L.input.scripts.OnEnterPressed()
assert(hud.scale==2)
cmd("edit")
assert(not L.draft and not P.window:IsShown() and P.hud:IsShown() and not cfg.scale)
cmd("edit")
press("Right")
P.d.live={map="Arathi Basin",duration=0,events={}}
P.render()
assert(not L.draft and not P.window:IsShown() and P.hud:IsShown() and not cfg.hidden)
P.d.live=live
cmd("settings")
-- Simulate dropping calls near the right edge of the HUD, then far away.
P.nav[12].action()
openEditor(2)
press("Separate")
press("Grid")
press("Off")
do
    local ys={}
    for _,label in ipairs(L.window.ui.pools.text) do
        if label.visible then ys[label.text]=label.y end
    end
    assert(ys["Snap to"]>ys.Alerts and ys.Grid>ys.Battle and not ys["Show grid"] and not ys.Panels)
    local d=L.draft
    d.worldFree=true
    d.x,d.y=-200,200
    d.callScale,d.callX,d.callY=.5,104,400
    d.worldX,d.worldY=304,200
    L.refresh()
    enemies.scripts.OnDragStart()
    assert(calls.x==UIParent and hud.x==UIParent)
    enemies.cx,enemies.top=324,180
    enemies.scripts.OnDragStop()
    assert(d.x==-200 and d.y==200 and d.callX==104 and d.callY==400)
    assert(d.worldX==324 and d.worldY==180)
    press("Right")
    assert(d.x==-200 and d.callX==105 and d.worldX==324)
    press("Edit X")
    L.input:SetText("1000")
    L.input.scripts.OnEnterPressed()
    assert(d.worldX==324 and d.callX==1000 and d.x==-200)
    IsShiftKeyDown=function() return true end
    calls.scripts.OnDragStart()
    IsShiftKeyDown=shift
    calls.cx,calls.top=106,398
    calls.scripts.OnDragStop()
    assert(d.x==-200 and d.worldX==324 and d.callY==398)
    press("Attached")
    assert(calls.x==hud and d.callAttached and not has(L.window,"Start"))
    assert(not has(L.window,"Position options") and not has(L.window,"Right"))
    press("Increase Gap")
    calls.scripts.OnDragStart()
    calls.cx,calls.top=d.x+(hud.width+calls.width)/2+5,176
    calls.scripts.OnUpdate(calls)
    assert(L.guide:IsShown() and has(L.guide,"Right  •  Gap 5  •  Offset 24"))
    calls.scripts.OnDragStop()
    assert(d.x==-200 and d.y==200 and d.callDock.offset==24 and calls.x==hud)
    press("Threats")
    press("Attached")
    press("Battle Alerts")
    assert(enemies.x==calls)
    hud.scripts.OnDragStart()
    assert(calls.groupOutline:IsShown() and enemies.groupOutline:IsShown())
    hud.cx,hud.top=-120,220
    hud.scripts.OnDragStop()
    assert(d.x==-120 and d.y==220 and calls.x==hud and enemies.x==calls)
    assert(not calls.groupOutline:IsShown())
    press("Alerts")
    assert(has(L.window,"Threat Tracker","839bb9"))
    calls.scripts.OnDragStart()
    calls.cx,calls.top=-445,220
    calls.scripts.OnDragStop()
    assert(d.callDock.side=="Left" and calls.x==hud)
    calls.scripts.OnDragStart()
    calls.cx=calls.cx-65
    calls.scripts.OnDragStop()
    assert(not d.callAttached and d.separateAnnouncements and enemies.x==calls)
    press("Attached")
    assert(d.callDock.side=="Left")
    press("Separate")
    press("Threats")
    press("Separate")
    press("Alerts")
    d.worldFree,d.callScale,d.worldDock=nil,nil,nil
end
for _,scale in ipairs({1,1.2,.8,1.13}) do
    L.draft.scale=scale
    L.draft.x,L.draft.y=-137,217
    L.refresh()
    local function drop(x,y)
        calls.cx,calls.top=x,y
        calls.scripts.OnDragStart()
        assert(L.guide:IsShown())
        calls.scripts.OnUpdate(calls)
        calls.scripts.OnDragStop()
        assert(not L.guide:IsShown() and not calls.scripts.OnUpdate)
    end
    assert(not L.draft.snapGrid and not L.grid:IsShown())
    calls.scripts.OnDragStart()
    calls.cx,calls.top=188,214
    assert(not L.guide:IsShown())
    calls.scripts.OnDragStop()
    assert(math.abs(L.draft.callX-188)<.001 and math.abs(L.draft.callY-214)<.001)
    press("Grid")
    assert(L.draft.snapGrid and L.grid:IsShown())
    drop(301,-71)
    local left=(L.draft.callX-calls.width/2)*scale
    assert(math.abs(left-32*math.floor((301-calls.width/2)*scale/32+.5))<.001)
    assert(math.abs(L.draft.callY*scale/32-math.floor(-71*scale/32+.5))<.001)
    assert(math.abs(L.guide.cx-L.draft.callX)<.001 and math.abs(L.guide.top-L.draft.callY)<.001)
    drop(-600/scale+calls.width/2,400/scale)
    assert(math.abs((L.draft.callX-calls.width/2)*scale+576)<.001)
    assert(math.abs(L.draft.callY*scale-384)<.001)
    press("Off")
end
press("Cancel")
assert(not cfg.snapGrid and not cfg.snapPanels and not cfg.showGrid)
cmd("edit")
press("Grid")
for _,tab in ipairs({"Alerts","Threats","Battle"}) do
    press(tab)
    assert(L.grid:IsShown() and L.draft.snapGrid and not L.draft.snapPanels)
end
press("Save")
cfg.showGrid=false
cmd("edit")
assert(L.grid:IsShown() and L.draft.snapGrid)
press("Off")
assert(not L.grid:IsShown() and not L.draft.snapGrid)
press("Cancel")
assert(cfg.snapGrid)
cfg.snapGrid,cfg.snapPanels,cfg.showGrid=true,true,true
cmd("edit")
assert(L.window.cx==0 and L.window.top==241 and not L.grid:IsShown() and not L.draft.snapGrid)
press("Edit X")
L.input:SetText("-123")
L.input.scripts.OnTabPressed()
L.input:SetText("214")
L.input.scripts.OnEnterPressed()
assert(L.draft.x==-123 and L.draft.y==214 and not cfg.x)
press("Edit Y")
L.input:SetText("invalid")
L.input.scripts.OnEnterPressed()
assert(L.draft.y==214)
press("Edit X")
L.input:SetText("45")
L.input.scripts.OnEscapePressed()
assert(L.draft.x==-123 and not L.input:IsShown())
press("Edit Y")
L.input:SetText("101")
local minimumY=hud:GetHeight()-UIParent:GetHeight()/(2*hud:GetScale())
press("Save")
assert(cfg.x==-123 and cfg.y==math.max(101,minimumY) and not cfg.snapGrid and cfg.showGrid==nil and cfg.snapPanels==nil)
cmd("edit")
press("Reset position")
press("Off")
press("Save")
cfg.visibility={raid={[1]=false,[3]=true}}
P.nav[11].action()
open("Dungeons • Battle HUD")
P.nav[12].action()
open("Battlegrounds • Battle Alerts")
place("Battle Alerts","Inline")
assert(L.enabled(1,"party") and not L.enabled(2,"pvp") and L.enabled(3,"raid"))
cfg.visibility=nil
do
    local cursor=GetCursorPosition
    local cx,cy=100,400
    function GetCursorPosition() return cx,cy end
    function UIParent:GetEffectiveScale() return .8 end
    function L.scaleSlider:SetValue(v) self.percent=v end
    place("Battle Alerts","Separate")
    cmd("edit")
    L.draft.x,L.draft.y=0,150
    L.refresh()
    assert(not has(L.window,"Visibility"))
    assert(has(L.window,"SIZE & POSITION") and has(L.window,"Panel scale") and has(L.window,"Reset X/Y"))
    local grip=hud.grip
    grip.scripts.OnDragStart()
    cx,cy=cx+hud.width*.2,cy-hud.height*.2
    grip.scripts.OnUpdate()
    assert(hud.scale==1.25 and L.scaleSlider.percent==125 and has(L.window,"125%"))
    assert(math.abs((L.draft.x-hud.width/2)*1.25+hud.width/2)<.001 and L.draft.y==120)
    grip.scripts.OnDragStop()
    assert(not grip.scripts.OnUpdate and not L.resizing)
    press("Alerts")
    calls.grip.scripts.OnDragStart()
    cx=cx+4000
    calls.grip.scripts.OnUpdate()
    calls.grip.scripts.OnDragStop()
    assert(calls.scale==2 and hud.scale==1.25)
    press("Threats")
    assert(has(L.window,"Attach to"))
    assert(not has(L.window,"SIZE & POSITION") and not has(L.window,"Select Battle HUD"))
    assert(not L.scaleSlider:IsShown() and not enemies.grip:IsShown())
    assert(enemies.scale==hud.scale and enemies.x==hud)
    local compact=L.window.height
    press("Separate")
    assert(L.window.height>compact and L.scaleSlider:IsShown() and enemies.grip:IsShown())
    enemies.grip.scripts.OnDragStart()
    cx,cy=cx-enemies.width*.16,cy+enemies.height*.16
    enemies.grip.scripts.OnUpdate()
    assert(enemies.scale==.8 and enemies.x==UIParent and L.draft.worldX)
    press("Cancel")
    assert(not cfg.hudScale and not L.resizing and not enemies.grip.scripts.OnUpdate)
    GetCursorPosition=cursor
    UIParent.GetEffectiveScale=nil
end
place("Battle Alerts","Inline")
cfg.scale=1.15
cmd("edit")
local function resize(v)
    L.scaleSlider.scripts.OnValueChanged(L.scaleSlider,v)
end
resize(95)
press("Alerts")
assert(not L.scaleSlider:IsShown())
press("Save")
openEditor(2)
press("Separate")
assert(calls.scale==1.15 and hud.scale==.95)
resize(125)
press("Threats")
press("Separate")
resize(80)
assert(enemies.scale==.8 and hud.scale==.95)
press("Attached")
assert(enemies.scale==.95 and not L.scaleSlider:IsShown())
press("Save")
assert(cfg.hudScale==.95 and cfg.callScale==1.25 and cfg.worldScale==.8)
cmd("edit")
press("Alerts")
assert(calls.scale==1.25 and hud.scale==.95)
resize(110)
press("Cancel")
assert(cfg.callScale==1.25)
local savedX,savedY=cfg.callX,cfg.callY
cmd("edit")
press("Alerts")
press("Inline")
assert(L.inline:IsShown() and not calls:IsShown() and cfg.separateAnnouncements)
press("Separate")
assert(L.draft.callX==savedX and L.draft.callY==savedY)
press("Threats")
press("Separate")
assert(not cfg.worldFree and L.draft.worldFree and enemies.scale==.8)
press("Reset layout")
assert(not L.draft.worldFree and not L.draft.separateAnnouncements and not L.draft.callX)
assert(hud.scale==1 and enemies.scale==1 and not L.grid:IsShown())
press("Cancel")
assert(cfg.separateAnnouncements and cfg.callScale==1.25 and cfg.callX==savedX and not cfg.worldFree)
-- Persist a chain across editor sessions, including hidden parents and Cancel.
cmd("edit")
press("Alerts")
press("Attached")
press("Threat Tracker")
calls.scripts.OnDragStart()
local tx,ty=L.coordinates(enemies)
calls.cx=tx+(enemies.width+calls.width)/2+4
calls.top=ty-enemies.height+calls.height
calls.scripts.OnDragStop()
press("Increase Gap")
press("Save")
assert(cfg.callAttached and cfg.callDock.parent==3 and cfg.callDock.gap==5)
cmd("edit")
press("Alerts")
assert(calls.x==enemies and calls.anchor=="BOTTOMLEFT" and calls.y=="BOTTOMRIGHT")
assert(calls.scale==hud.scale and enemies.scale==hud.scale)
assert(not has(L.window,"Position options"))
press("Decrease Gap")
assert(L.draft.callDock.gap==4 and cfg.callDock.gap==5)
press("Separate")
assert(calls.scale==1.25 and L.draft.callX==savedX and L.draft.callY==savedY)
press("Cancel")
assert(cfg.callAttached and cfg.callDock.gap==5)
do
    local visible=w.panel:IsShown()
    w.panel:Hide()
    L.place(P.announcementPanel,2,cfg)
    assert(P.announcementPanel.x==UIParent and P.announcementPanel.scale==cfg.callScale)
    w.panel:Show()
    L.place(P.announcementPanel,2,cfg)
    assert(P.announcementPanel.x==w.panel and cfg.callDock.parent==3)
    if not visible then w.panel:Hide() end
end
-- Width changes reflow content without scaling text, detached or docked.
do
    local function resizeWidth(value)
        assert(L.widthSlider:IsShown())
        L.widthSlider.scripts.OnValueChanged(L.widthSlider,value)
    end
    cmd("edit")
    local scale=hud.scale
    for _,width in ipairs({320,415,600}) do
        resizeWidth(width)
        assert(hud.width==width and hud.scale==scale and not cfg.hudWidth)
        for _,map in ipairs({"Warsong Gulch","Darkspear Islands","Alterac Valley","Arathi Basin"}) do
            press("Map")
            press(map)
            for _,state in ipairs({"Small","Score","Objectives","Win","Outside battle"}) do
                press("State")
                press(state)
                assert(hud.ui.pools.text[1].font==14 and hud.width==width)
                if state=="Objectives" then
                    local rows=0
                    for _,t in ipairs(hud.ui.pools.tex) do
                        if t.visible and t.height==26 and t.drawOrder==-5 and (t.tint=="152238" or t.tint=="101929") then
                            rows=rows+1
                            assert(t.x>=12 and t.x+t.width<=width-12)
                        end
                    end
                    assert(rows==#L.match.nodes)
                end
            end
        end
    end
    press("Edit width (320–600)")
    L.input:SetText("999")
    L.input.scripts.OnEnterPressed()
    assert(hud.width==600)
    press("Reset width to 368")
    assert(hud.width==368)
    resizeWidth(422)
    press("Alerts")
    assert(not L.scaleSlider:IsShown())
    resizeWidth(240)
    assert(calls.width==240 and calls.scale==scale)
    press("Inline")
    assert(not L.widthSlider:IsShown() and L.inline.width==398)
    press("Separate")
    assert(calls.width==240)
    resizeWidth(520)
    press("Attached")
    assert(calls.width==520 and calls.scale==scale)
    press("Threats")
    resizeWidth(320)
    assert(enemies.width==320 and enemies.scale==scale)
    press("Edit width (320–600)")
    L.input:SetText("450")
    press("Save")
    assert(cfg.hudWidth==422 and cfg.worldWidth==450 and cfg.callWidth==520)
    assert(P.hud.width==422 and P.announcementPanel.width==520 and w.panel.width==450)
    cmd("edit")
    assert(hud.width==422 and calls.width==520 and enemies.width==450)
    resizeWidth(350)
    press("Cancel")
    assert(cfg.hudWidth==422 and P.hud.width==422)
end
local rows,nearby=cfg.worldRows,cfg.nearby
cmd("edit")
press("Reset layout")
press("Save")
assert(not cfg.separateAnnouncements and not cfg.worldFree and not cfg.callX and not cfg.worldX)
assert(cfg.hudScale==1 and cfg.worldScale==1 and cfg.callScale==1)
assert(not cfg.callDock and not cfg.worldDock and not cfg.callAttached)
assert(not cfg.hudWidth and not cfg.callWidth and not cfg.worldWidth and P.hud.width==368 and P.announcementPanel.width==272)
assert(cfg.worldRows==rows and cfg.nearby==nearby)
cfg.scale,cfg.hudScale,cfg.callScale,cfg.worldScale,cfg.separateAnnouncements=nil,nil,nil,nil,nil
P.nav[11].action()
P.place()
P.ping=ping
cfg.playerPing=nil
return press
