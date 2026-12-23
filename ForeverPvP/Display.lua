local _,P=...
local fmt,read=string.format,P.read
local function val(x) return tostring(x or "—") end
local function clock(s)
    if not s then return "—" end
    s=math.max(0,math.floor(s))
    return fmt("%02d:%02d",math.floor(s/60),s%60)
end
local function signed(x) return x and fmt("%+d",x) or "—" end
local function box(f,x,y,w,h,r,g,b,a)
    local t=f:CreateTexture(nil,"BACKGROUND")
    t:SetPoint("TOPLEFT",x,y); t:SetSize(w,h); t:SetColorTexture(r,g,b,a or 1)
    return t
end
-- Keep one native slider per window. Redraw only the visible rows while dragging.
local function scrollBar(frame,x,y,height,count,visible,first,change)
    local slider=frame.rowSlider
    if count<=visible then
        if slider then slider:Hide() end
        return
    end
    if not slider then
        slider=CreateFrame("Slider",nil,frame)
        frame.rowSlider=slider
        slider:SetOrientation("VERTICAL")
        slider:SetValueStep(1)
        slider:SetObeyStepOnDrag(true)
        slider:EnableMouse(true)
        local track=box(slider,4,0,4,height,.15,.23,.33,1)
        track:SetPoint("BOTTOMLEFT",4,0)
        local thumb=slider:CreateTexture(nil,"ARTWORK")
        thumb:SetColorTexture(.31,.82,.73,1)
        slider:SetThumbTexture(thumb)
        slider.handle=thumb
        slider:SetScript("OnValueChanged",function(self,v)
            if self.syncing then return end
            local row=math.max(0,math.min(self.last,math.floor(v+.5)))
            if row~=self.first then self.change(row) end
        end)
    end
    slider.syncing=true
    slider.first,slider.last,slider.change=first,count-visible,change
    if slider.top~=y or slider.left~=x or slider.length~=height then
        slider:ClearAllPoints()
        slider:SetPoint("TOPLEFT",x,-y)
        slider:SetSize(12,height)
        slider.top,slider.left,slider.length=y,x,height
    end
    local size=math.max(24,math.floor(height*visible/count))
    if slider.thumbSize~=size then
        slider.handle:SetSize(6,size)
        slider.thumbSize=size
    end
    if slider.rangeEnd~=slider.last then
        slider:SetMinMaxValues(0,slider.last)
        slider.rangeEnd=slider.last
    end
    if slider:GetValue()~=first then slider:SetValue(first) end
    slider.syncing=false
    slider:Show()
end
local function label(f,x,y,w,font)
    local s=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    s:SetPoint("TOPLEFT",x,y); s:SetWidth(w); s:SetJustifyH("LEFT")
    s:SetWordWrap(false)
    return s
end
local function panel(name,w,h)
    local f=CreateFrame("Frame",name,UIParent)
    f:SetSize(w,h); f:SetMovable(true); f:EnableMouse(true); f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    local bg=box(f,0,0,w,h,.032,.054,.084,.94); bg:SetAllPoints()
    bg:SetColorTexture(.043,.071,.125,.99)
    return f
end
-- Anchor outside the content so locking never shifts rows or their click targets.
local function drawPin(ui,x,y)
    ui:art("Strip",x+5,y+1,8,2,"mint")
    ui:art("Strip",x+7,y+3,4,4,"mint")
    ui:art("Strip",x+4,y+7,10,2,"mint")
    ui:art("Strip",x+8,y+9,2,4,"mint")
end
local function addDragBar(f,available,xKey,yKey,lockKey)
    local function canMove() return available() and not P.cfg[lockKey] end
    local bar=CreateFrame("Frame",nil,f)
    f.dragBar=bar
    f.dragging=false
    bar:SetPoint("BOTTOMLEFT",f,"TOPLEFT")
    bar:SetPoint("BOTTOMRIGHT",f,"TOPRIGHT")
    bar:SetHeight(14)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    local bg=bar:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.08,.14,.22,.97)
    local pin=CreateFrame("Button",nil,bar)
    bar.pin=pin
    pin:SetSize(22,14)
    pin:SetPoint("RIGHT",-2,0)
    pin:RegisterForClicks("LeftButtonUp")
    drawPin(P.UI.canvas(pin,true),2,0)
    pin:SetScript("OnEnter",function()
        GameTooltip:SetOwner(pin,"ANCHOR_CURSOR")
        GameTooltip:SetText("Pin panel|nUnpin in Settings to restore the drag bar.")
        GameTooltip:Show()
    end)
    local function hideTip()
        if GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
    end
    pin:SetScript("OnLeave",hideTip)
    pin:SetScript("OnHide",hideTip)
    pin:SetScript("OnClick",function()
        if not canMove() then return end
        P.cfg[lockKey]=true
        f:updateDragBar()
        P.render()
        if P.window:IsShown() then P.refresh() end
    end)
    local dots={}
    for row=-1,1,2 do
        for col=-2,2 do
            local dot=bar:CreateTexture(nil,"ARTWORK")
            dot:SetTexture("Interface\\AddOns\\ForeverPvP\\Media\\WheelDisc.tga")
            dot:SetSize(3,3)
            dot:SetPoint("CENTER",col*6,row*2.5)
            dots[#dots+1]=dot
        end
    end
    local function tint(r,g,b)
        for _,dot in ipairs(dots) do dot:SetVertexColor(r,g,b) end
    end
    local function normal() tint(.68,.77,.88) end
    normal()
    bar:SetScript("OnEnter",function() tint(.38,.91,.76) end)
    bar:SetScript("OnLeave",normal)
    local function start()
        if not canMove() or f.dragging then return end
        if f==P.hud or f==P.world.panel then P.world.clearTargets() end
        f.dragging=true
        f:StartMoving()
    end
    local function stop()
        if not f.dragging then return end
        f.dragging=false
        f:StopMovingOrSizing()
        local scale=f:GetScale()
        local x=f:GetCenter()-UIParent:GetWidth()/(2*scale)
        local y=f:GetTop()-UIParent:GetHeight()/(2*scale)
        P.cfg[xKey],P.cfg[yKey]=x,y
        f:ClearAllPoints()
        f:SetPoint("TOP",UIParent,"CENTER",x,y)
    end
    for _,target in ipairs({f,bar}) do
        target:SetScript("OnDragStart",start)
        target:SetScript("OnDragStop",stop)
    end
    bar:SetScript("OnHide",stop)
    local enabled
    function f:updateDragBar()
        local movable=not not canMove()
        if enabled==movable then return end
        enabled=movable
        self:SetClampRectInsets(0,0,movable and 14 or 0,0)
        if movable then bar:Show() else stop(); bar:Hide() end
    end
    f:updateDragBar()
end
local function button(f,x,y,w,title,fn)
    local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
    b:SetSize(w,23); b:SetPoint("TOPLEFT",x,y); b:SetText(title); b:SetScript("OnClick",fn)
    return b
end
local A=P.analytics
local function record(s) return fmt("%dW   %dL    %s",s.w,s.l,s.rate) end
local function combat(m) return "KB "..val(m.killingBlows).."    HK "..val(m.honorableKills).."    D "..val(m.deaths or m.observedDeaths) end
local function advice(map)
    local l=map:lower()
    if l:find("warsong") then return "Bring their flag home while yours is safe","Flags" end
    if l:find("arathi") then return "Hold bases to earn resources over time","Bases" end
    if l:find("alterac") then return "Defend towers and capture graveyards","Towers / graveyards" end
    return "Follow your team and watch the map","Objectives"
end
local UI=P.UI
local O=P.objectives
local scenic=O.scene
local function digits(n)
    if n==nil then return "—" end
    return (tostring(n):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function fraction(a,b)
    if a and b and b>0 then return a/b end
end
local function resultColor(r)
    return r=="Win" and "mint" or r=="Loss" and "red" or "sub"
end
local function matchStats(c,y,m,value)
    local width=O.hudWidth-20
    local third=width/3
    local deaths=math.max(m.deaths or 0,m.observedDeaths or 0)
    c:card(10,y,width,48,"card")
    local function stat(i,label,count,color)
        local x=10+i*third
        if i>0 then c:art("Tile",x,y+9,1,30,"track",-2) end
        c:label(x,y+3,third,24,count,18,color,"CENTER")
        c:label(x,y+27,third,18,label,11,"sub","CENTER")
    end
    stat(0,"Final blows",value(m.killingBlows,"killingBlows"),"gold")
    stat(1,"Honor kills",value(m.honorableKills,"honorableKills"),"mint")
    stat(2,"Deaths",deaths>0 and deaths or value(m.deaths,"deaths"),"red")
    c:hit(10+third,y,third,48,nil,"Honorable kills include shared credit.")

    local half=(width-6)/2
    local function total(x,icon,label,key,color)
        local top,center=y+54,x+half/2
        local amount=value(m[key],key)
        c:card(x,top,half,45,"card")
        c:art("Strip",x,top,half,45,color,-4,.055)
        c:label(x+4,top+2,half-8,23,digits(amount),18,amount and color or "dim","CENTER")
        c:icon(icon,center-32,top+28,12,color)
        c:label(center-15,top+25,half/2+11,18,label,11,"sub")
    end
    total(10,"Battle","Damage","damageDone","gold")
    total(10+half+6,"Plus","Healing","healingDone","mint")
    return y+99
end
local bannerHeight,stripHeight=74,20
local stripY=bannerHeight-stripHeight
local function gainStrip(c,y,honor,rp,elapsed,battle,timer,tint)
    local iconY=y+(stripHeight-14)/2
    local hint=battle and " gained in this battle. Hourly rate uses your time in this match."
        or " gained this session. Hourly rate includes queues and idle time."
    local divider=O.hudWidth/2
    local function metric(x,right,icon,title,gain,tint)
        local width=right-x
        local rate=gain and elapsed and elapsed>0 and math.floor(gain*3600/elapsed+.5)
        c:icon(icon,x,iconY,14,tint)
        c:label(x+21,y,width-101,stripHeight,gain and "+"..digits(gain) or "—",13,tint)
        c:label(right-79,y,79,stripHeight,rate and digits(rate).."/h" or "—",11,"sub","RIGHT")
        c:hit(x,y,width,stripHeight,nil,title..hint)
    end
    c:art("Strip",0,y,O.hudWidth,stripHeight,(battle or y==stripY) and "bg" or "card",-4,.87)
    c:art("Tile",divider,iconY,1,14,"track",-2)
    if timer then
        c:icon("Clock",12,iconY,14,tint)
        c:label(33,y,divider-39,stripHeight,timer,timer:find("^AFK") and 11 or 13,tint)
        if tint=="red" and timer:find("^PvP!") then
            c:hit(12,y,divider-18,stripHeight,nil,"Inactive debuff • Enter PvP combat before it expires.")
        elseif timer:find("^AFK") then
            c:hit(12,y,divider-18,stripHeight,nil,"Estimated time to auto-AFK based on observed activity. The server may remove you earlier.")
        end
        metric(divider+12,O.hudWidth-12,"Honor","Honor",honor,"gold")
    else
        metric(12,divider-12,"Honor","Honor",honor,"gold")
        metric(divider+12,O.hudWidth-12,"Ranks","Rank points",rp,"mint")
    end
end
-- Indexed by the character's home faction (0 Horde, 1 Alliance).
local reputationIDs={
    Frost={[0]=729,730}, Pines={[0]=889,890},
    Basin={[0]=510,509}, Isles={[0]=2798,2799},
}
local function progressBar(c,x,y,width,progress,amount,fill)
    c:bar(x,y,width,16,progress,fill or "84622f",.78)
    c:label(x+8,y,width-76,16,amount,11,"white","LEFT",true)
    c:label(x+width-68,y,60,16,fmt("%.1f%%",progress*100),11,"white","RIGHT",true)
end
local function reputation(scene)
    local factions=reputationIDs[scene]
    local id=factions and factions[P.team]
    if not id then return end
    local name,tier,low,high,current=read(function()
        local info=C_Reputation.GetFactionDataByID(id)
        return info.name,info.reaction,info.currentReactionThreshold,
            info.nextReactionThreshold,info.currentStanding
    end)
    if not name or not tier then return end
    local standing=_G["FACTION_STANDING_LABEL"..tier] or "Standing "..tier
    local label=standing
    local progress,amount=1,nil
    if tier<8 then
        if not low or not high or not current or high<=low then return end
        local total=high-low
        local points=math.min(total,math.max(0,current-low))
        progress=points/total
        amount=digits(points).." / "..digits(total)
        local nextTier=_G["FACTION_STANDING_LABEL"..(tier+1)] or "next standing"
        standing=standing.."   "..amount.." reputation|n"..digits(total-points).." to "..nextTier
    end
    return name,label,progress,standing,amount
end
local function reputationBar(c,m,y)
    local name,_,progress,standing,amount=reputation(scenic(m.map))
    if not name then return y end
    c:icon("Ranks",11,y+3,14,"gold")
    progressBar(c,30,y+2,O.hudWidth-41,progress,amount or "Maximum standing")
    c:hit(11,y,O.hudWidth-22,20,nil,name.." • "..standing)
    return y+24
end
local markIDs={Frost=20560,Basin=20559,Pines=20558,Isles=274895}
local function markCount(id)
    return read((C_Item and C_Item.GetItemCount) or GetItemCount,id,false,false,false,false)
end
local markOrder={"Frost","Basin","Pines","Isles"}
local function rankProgress(c,x,y,width,r)
    local capped=r.rank and r.rank>=14
    local pct=capped and 1 or fraction(r.step,r.threshold)
    if not pct then
        c:bar(x,y,width,16,nil,"mint",.78)
        c:label(x+8,y,width-16,16,"Unavailable",11,"sub")
        return "Rank progress unavailable"
    end
    local amount=capped and "Maximum" or digits(r.step).." / "..digits(r.threshold)
    progressBar(c,x,y,width,math.max(0,math.min(1,pct)),amount,"187363")
    if capped then return "Highest rank reached" end
    local remaining=math.max(0,r.threshold-r.step)
    return digits(remaining).." rank points remaining",remaining
end
local function rankHeader(c,d)
    c:label(12,3,84,24,"Rank "..val(P.rank),16)
    local tip=rankProgress(c,98,7,O.hudWidth-141,P)
    c:hit(10,3,O.hudWidth-53,24,nil,tip)
    c:art("Strip",0,28,O.hudWidth,26,"card",-5,.48)
    c:icon("Honor",12,33,16,"gold")
    c:label(34,30,66,22,digits(d.honor),13,"gold")
    c:hit(12,30,88,22,nil,"Current honor")
    c:art("Strip",102,33,1,16,"track")
    local step=50
    local first=102+(O.hudWidth-102-step*#markOrder)/2
    for i,scene in ipairs(markOrder) do
        local x=first+(i-1)*step
        local id=markIDs[scene]
        c:item(x,31,20,id,nil,false,true)
        c:label(x+22,30,step-22,22,digits(markCount(id)),13,"text","LEFT",true)
    end
end
local show,toggle
local classes={"WARRIOR","HUNTER","MAGE","ROGUE","PRIEST","DRUID","WARLOCK","PALADIN","SHAMAN"}
local classNames={"Warrior","Hunter","Mage","Rogue","Priest","Druid","Warlock","Paladin","Shaman"}
local classColors={"c79c6e","abd473","69ccf0","fff569","ffffff","ff9140","b39ddb","f58cba","479cff"}
local classIndex={}
for i,k in ipairs(classes) do classIndex[k]=i end

-- Composition uses the transient scoreboard snapshot, never the saved match history.
local function composition()
    local frame,match,seen,offset,filter
    local names,colors=classNames,classColors
    local folded
    local function byRank(a,b)
        if a.rank~=b.rank then return (a.rank or -1)>(b.rank or -1) end
        return a.name<b.name
    end
    local function group(rows)
        local teams={}
        local size=#classes+1
        for s=1,2 do
            local t={total=0}
            for j=1,size do t[j]={} end
            teams[s]=t
        end
        for _,p in ipairs(rows) do
            local t=teams[2-p.side]
            local k=classIndex[p.class] or 10
            t.total=t.total+1
            t[k][#t[k]+1]=p
        end
        -- Stack each faction independently. Only the scroll range is shared.
        local lines={{},{}}
        for side,t in ipairs(teams) do
            local column=lines[side]
            for j=1,size do
                local players=t[j]
                if #players>0 then
                    local key="class"..j
                    column[#column+1]={heading=j,key=key}
                    if not folded[key] then
                        table.sort(players,byRank)
                        for _,player in ipairs(players) do column[#column+1]=player end
                    end
                end
            end
        end
        lines.count=math.max(#lines[1],#lines[2])
        return teams,lines
    end
    local teams,lines
    local function rebuild()
        teams,lines=group(P.teamMatch==match and seen or {})
        offset=math.max(0,math.min(offset,lines.count-20))
    end
    local function details(p,k)
        local tip=p.name.."|n"..(names[k] or "Unknown class").." • "..(p.rank and "Rank "..p.rank or "Rank unavailable")
        return tip
    end
    local function draw()
        local c=frame.ui
        c:begin()
        c:art(scenic(match.map),0,0,1160,54,"white",-6)
        c:art("Strip",0,0,1160,54,"bg",-5,.48)
        c:icon("Battle",17,15,24,"text")
        c:label(52,0,720,54,match.map,20,"text","LEFT",true)
        c:card(1112,10,34,34,"card")
        c:icon("Close",1120,18,18,"text")
        c:hit(1112,10,34,34,function() frame:Hide() end,"Close")
        c:card(12,65,434,58,"142a44",-4)
        c:card(714,65,434,58,"321f30",-4)
        c:card(458,65,244,549,"nav",-4)
        c:label(458,71,244,32,"Class comparison",16,"text","CENTER")
        for i,k in ipairs(classes) do
            local y=108+(i-1)*56
            if filter==k then c:card(462,y,236,48,"active",-3) end
            c:label(494,y,172,22,names[i],13,colors[i],"CENTER")
            local maxCount=math.max(4,#teams[1][i],#teams[2][i])
            for s=1,2 do
                local n=#teams[s][i]
                local w=84*n/maxCount
                local x=s==1 and 492 or 584
                local tint=s==1 and "blue" or "red"
                c:label(s==1 and 460 or 669,y+18,31,22,n,14,tint,"CENTER")
                c:art("Strip",x,y+27,84,5,"track",-2)
                if n>0 then c:art("Strip",s==1 and x+84-w or x,y+27,w,5,tint,-1) end
            end
            c:hit(462,y,236,48,function() filter=filter~=k and k or nil; draw() end,"Toggle "..names[i].." highlight")
        end
        for s,t in ipairs(teams) do
            local x=s==1 and 12 or 714
            local tint=s==1 and "blue" or "red"
            c:label(x+16,65,180,58,s==1 and "Alliance" or "Horde",18,tint)
            c:label(x+210,65,208,58,t.total..(t.total==1 and " player" or " players"),15,"text","RIGHT")
            local first=math.min(offset,math.max(0,#lines[s]-20))
            for i=1,20 do
                local l=lines[s][first+i]
                if not l then break end
                local y=134+(i-1)*24
                local j,p=l.heading,l
                if j then
                    c:card(x,y,434,24,s==1 and "142a44" or "321f30",-3)
                    local title=names[j] or "Unknown class"
                    local tint=colors[j] or "dim"
                    local key=l.key
                    c:icon(folded[key] and "Plus" or "Minus",x+7,y+6,12,tint)
                    c:label(x+24,y,220,24,title.."   "..#t[j],12,tint)
                    c:hit(x,y,434,24,function()
                        folded[key]=not folded[key]
                        rebuild(); draw()
                    end,(folded[key] and "Expand " or "Collapse ")..title)
                    local extra=#t[j]-#teams[3-s][j]
                    if extra>0 then c:label(x+250,y,91,24,"+"..extra,12,s==1 and "blue" or "red","RIGHT") end
                    c:label(x+360,y,60,24,"Rank",11,"sub","RIGHT")
                elseif p then
                    local k=classIndex[p.class]
                    local color=colors[k] or "dim"
                    local highlight=filter and filter==p.class
                    c:card(x,y,434,24,(highlight or p.own) and "active" or i%2==0 and "dark" or "nav",-3)
                    c:art("Strip",x+12,y+6,3,12,color)
                    c:label(x+23,y,p.own and 268 or 334,24,p.name,13,highlight and color or "text")
                    if p.own then c:label(x+302,y,44,24,"YOU",10,"mint") end
                    if p.rank then c:icon("Ranks",x+371,y+5,14,"gold") end
                    c:label(x+389,y,31,24,val(p.rank),13,p.rank and "gold" or "dim","RIGHT")
                    c:hit(x,y,434,24,nil,details(p,k))
                end
            end
        end
        if lines.count==0 then c:label(12,180,434,30,"Waiting for roster…",14,"sub","CENTER") end
        scrollBar(frame,1148,134,480,lines.count,20,offset,function(row) offset=row; draw() end)
        c:finish()
    end
    local function refresh()
        if not frame or not frame:IsShown() then return end
        if match~=P.d.live or match.result or P.preview then frame:Hide(); return end
        if seen==P.teamRows and lines then return end
        seen=P.teamRows
        rebuild()
        draw()
    end
    local function open()
        if frame and frame:IsShown() then frame:Hide(); return end
        if not P.d.live or P.preview then return end
        if not frame then
            frame=panel("ForeverPvPTeams",1160,626)
            frame.rowSlider=false
            P.teams=frame
            frame.ui=UI.canvas(frame,true)
            frame:SetPoint("CENTER"); frame:SetFrameStrata("DIALOG")
            table.insert(UISpecialFrames,"ForeverPvPTeams")
            frame:EnableMouseWheel(true)
            frame:SetScript("OnMouseWheel",function(_,d)
                offset=math.max(0,math.min(lines.count-20,offset-3*d))
                draw()
            end)
            frame:SetScript("OnHide",function() match,seen,teams,lines=nil,nil,nil,nil end)
        end
        local w,h=UIParent:GetWidth(),UIParent:GetHeight()
        if w and h then frame:SetScale(math.min(1,(w-20)/1160,(h-20)/626)) end
        match,offset,filter,lines=P.d.live,0,nil,nil
        P.cfg.teamFolded=P.cfg.teamFolded or {}
        folded=P.cfg.teamFolded
        frame:Show()
        refresh()
    end
    return open,refresh
end
local openTeams,refreshTeams=composition()
local function endPreview()
    P.preview=nil
    P.summary=nil
    if not P.d.live then P.view=3 end
    P.render()
end
local factionSky={[1]="AllianceSky",[0]="HordeSky"}
-- Keep existing saved IDs for Small and Objectives. View 3 is the match summary.
local viewNames={[1]="Small",[4]="Score",[2]="Objectives"}
local function nextView(current)
    if current==1 then return 4 end
    if current==4 then return 2 end
    return 1
end
local function detachedAnnouncements()
    local f=P.announcementPanel
    local m=P.preview or P.d.live
    local placing=P.window.placingCalls==true and P.window:IsShown()
    local outside=not m or (not P.preview and m.result)
    if P.uiHidden or not P.cfg.separateAnnouncements or (outside and not placing) then
        f:Hide()
        return
    end
    if outside then
        -- Keep placement samples separate from live reports and practice state.
        m={map="Arathi Basin"}
        if P.cfg.showAnnouncements~=false then O.previewAnnouncements(m) end
    end
    if f.placing~=placing then
        f.placing=placing
        f:SetFrameStrata(placing and "FULLSCREEN_DIALOG" or "HIGH")
    end
    local ui=f.ui
    ui:begin()
    local height=not m.result and O.drawAnnouncements(ui,m,0,true) or 0
    if height==0 and (placing or P.cfg.showAnnouncements~=false) then
        height=O.announcementHeaderHeight
        ui:card(0,0,O.announcementWidth,height)
        O.announcementHeader(ui,0,true)
    end
    if height>0 then f:SetHeight(height) end
    ui:finish()
    if height>0 then f:Show() else f:Hide() end
end
local function hud()
    P.hud:updateDragBar()
    P.announcementPanel:updateDragBar()
    detachedAnnouncements()
    local f,d=P.hud,P.d
    O.beginCalls()
    if P.uiHidden or (P.cfg.hidden and not P.preview) then
        O.endCalls()
        -- Never leave secure call buttons floating over an invisible HUD.
        if not O.callsActive() then f:Hide() end
        return
    end
    P.metrics.renders=P.metrics.renders+1
    f:Show()
    local c=f.ui
    c:begin()
    local m=P.preview or d.live or P.summary
    local title=m and m.map or P.duel and "Duel" or P.encounter and "World PvP" or "Forever PvP"
    local live=m and not m.result
    local bars=live and m.bars
    local view=(not m or P.view==1) and 1 or (live and 2 or 3)
    local small=view==1
    local scoreOnly=live and P.view==4
    local timer,tint
    -- Folding only changes the content below the banner.
    local valley=live and scenic(title)=="Frost"
    local titleTop=(not live or bars or valley) and 3 or 9
    if m then c:art(scenic(title),0,0,O.hudWidth,bannerHeight,"white",-6)
    else
        local sky=factionSky[d.team]
        local art=c:art(sky or "Watch",0,0,O.hudWidth,bannerHeight,"white",-7)
        if sky then art:SetTexCoord(0,1,.10,.96) end
        c:art("Strip",0,0,O.hudWidth,bannerHeight,"bg",-6,sky and .64 or .44)
    end
    local idle=not (m or P.duel or P.encounter)
    if idle then rankHeader(c,d)
    else c:label(10,titleTop,P.preview and 254 or 282,24,(P.preview and "Test • " or "")..title,16) end
    if m then
        local x,top=10,27
        local remaining=m.previewSeconds or m==d.live and m.startsAt and math.ceil(m.startsAt-time())
        local countdown=remaining and remaining>0
        local waiting=m.waiting and not m.startsAt
        tint=countdown and (remaining<=10 and "red" or "gold") or waiting and "gold" or "mint"
        timer=countdown and (m.estimatedStart and "Est. " or "")..clock(remaining) or waiting and "Waiting" or clock(m.duration)
        if m==P.preview and m.warning then
            timer,tint=m.warning,"red"
        elseif live and m==d.live and not countdown and not waiting then
            if P.inactiveRemaining then
                timer,tint="PvP! "..clock(P.inactiveRemaining),"red"
            elseif P.afkRemaining then
                timer="AFK est. "..clock(P.afkRemaining)
                tint=P.afkRemaining<=60 and "red" or "gold"
            end
        end
        if m.result then
            local color=resultColor(m.result)
            local w=(m.result=="Win" or m.result=="Loss") and 54 or 78
            c:card(x,top,w,21,"dark")
            c:art("Tile",x,top,2,21,color,-2)
            c:label(x,top,w,21,m.result,13,color,"CENTER")
            c:icon("Clock",x+w+11,top+4,13,"sub")
            c:label(x+w+29,top,96,21,clock(m.duration),12,"text")
            timer=nil
        end
    else
        if not idle then c:label(10,27,210,19,"Rank "..val(P.rank).."     "..digits(d.honor).." honor",12,"mint") end
        gainStrip(c,stripY,P.earned,P.earnedRP,time()-P.start,false)
    end
    local function tool(x,icon,fn,tip)
        local top,size=titleTop+1,23
        c:card(x,top,size,size,"dark")
        c:icon(icon,x+4.5,top+4.5,14,"text")
        c:hit(x,top,size,size,fn,tip)
    end
    if P.preview then
        tool(277,"Close",endPreview,"End practice view")
    end
    local function switch()
        if live then
            P.view=nextView(P.view)
            if not P.preview then P.cfg.bgView=P.view end
        else
            P.view=small and 3 or 1
        end
        hud()
    end
    local tip=live and ("Show "..viewNames[nextView(P.view)]) or "Expand or collapse"
    if m then tool(306,(small or scoreOnly) and "Plus" or "Minus",switch,tip) end
    if live and not P.preview then tool(335,"Battle",openTeams,"Team composition")
    else tool(335,"Overview",toggle,"Open journal") end
    local y=bannerHeight+6
    local function row(a,b,color,icon)
        local x=12
        if icon then c:icon(icon,12,y+3,16,color); x=34 end
        c:label(x,y,(b and 198 or 357)-x,22,a,12,color or "sub")
        if b then c:label(202,y,154,22,b,12,"text","RIGHT") end
        y=y+22
    end
    if m then
        local honor,rp=m.matchHonor or m.honorGained,m.rp
        if m==d.live then honor=P.matchHonor(m) end
        local age=time()-math.max(m.scoreEvent or 0,m.scoreChanged or 0,m.at or time())
        local stale=m==d.live and age>=20
        local function value(v,key)
            if v==0 and (stale or (m.hiddenScores and m.hiddenScores[key])) then return nil end
            return v
        end
        if m~=d.live then honor=value(honor,"honorGained") end
        local elapsed=m.at and (m.ended or time())-m.at or m.duration
        local timeY=P.cfg.showReputation and reputationBar(c,m,stripY) or stripY
        if timeY>stripY then
            y=timeY+stripHeight+6
        end
        gainStrip(c,timeY,honor,rp,elapsed,true,timer,tint)
        if valley then
            if small then O.avHeader(c,m) end
        elseif bars then
            if small or scenic(title)=="Dusk" then c:label(10,27,175,19,bars,12,"gold") end
        end
        local hasPanel=live and not small and scenic(title)~="Dusk"
        if hasPanel then y=O.draw(c,m,y,scoreOnly) end
        if view==2 and not scoreOnly and not hasPanel then
            local hint,objective=advice(m.map)
            if m.alliance or m.horde then row("Alliance / Horde",val(m.alliance).."  /  "..val(m.horde),"blue","Players") end
            if not hasPanel then row(objective,nil,"gold","Maps") end
            for j,point in ipairs((not hasPanel or scenic(title)=="Frost") and m.markers or {}) do
                if j>6 then break end
                row(point.name,(point.state~="Alliance" and point.state~="Horde") and point.state or nil,point.state=="Alliance" and "blue" or point.state=="Horde" and "red" or "gold")
            end
            if #m.events==0 then row(hint)
            else
                for j=#m.events,math.max(1,#m.events-2),-1 do
                    local e=m.events[j]
                    row(clock(time()-e.at).."  "..e.text,nil,"mint")
                    c:hit(12,y-22,343,22,nil,e.text)
                end
            end
        end
        if view==3 then y=matchStats(c,y,m,value) end
    else
        if P.duel or P.encounter then row(GetRealZoneText(),clock(time()-(P.duel or P.encounter))) end
        for _,q in ipairs(P.queues) do
            c:card(10,y,348,30,q.ready and "active" or "card")
            c:icon("Clock",18,y+7,16,"mint")
            c:label(41,y,166,30,q.map,12,"text")
            c:label(210,y,138,30,q.ready and "Enter now" or clock(q.wait).." / "..clock(q.estimate),12,"mint","RIGHT")
            y=y+34
        end
    end
    c:finish()
    O.endCalls()
    if not m then
        -- Each queue advances four pixels past its card. Leave six below the last one.
        f:SetHeight(#P.queues>0 and y+2 or (P.duel or P.encounter) and y+6 or bannerHeight)
    else
        f:SetHeight(small and y-6 or y+6)
    end
end

local profile,profileKey
local function character() return profile or P.d end
local function displayName(d,key) return d.displayName or key:gsub("%-$","") end
local function mapTotals(scene)
    if not profile then return A.mapTotals(scene) end
    local stats=profile.mapStats and profile.mapStats[scene]
    if stats then return stats.games,stats.wins end
end
local function profileRep(scene)
    if not profile then return reputation(scene) end
    local stats=profile.mapStats and profile.mapStats[scene]
    if stats and stats.rep then return unpack(stats.rep,1,5) end
end
function P.saveProfile()
    local d=P.d
    d.rank,d.step,d.threshold=P.rank,P.step,P.threshold
    d.sessionStart=P.start
    d.level,d.money=read(UnitLevel,"player"),read(GetMoney)
    d.equipped={}
    for i=1,18 do d.equipped[i]=read(GetInventoryItemLink,"player",i) or read(GetInventoryItemID,"player",i) end
    d.mapStats=d.mapStats or {}
    for _,scene in ipairs({"All","Frost","Basin","Pines","Isles"}) do
        local stats=d.mapStats[scene] or {}
        local games,wins=A.mapTotals(scene)
        stats.games,stats.wins=games or stats.games,wins or stats.wins
        if markIDs[scene] then
            local rep={reputation(scene)}
            if rep[1] then stats.rep=rep end
            stats.marks=markCount(markIDs[scene]) or stats.marks
        end
        d.mapStats[scene]=stats
    end
end
local pages={"Overview","Maps","History","Scoreboard","Players","World PvP","Field log","Gear","PvP Quests",false,"Settings"}
local hints={
    "",
    "Games and wins are lifetime totals. The date filter applies to hourly rates, queue times and personal bests.",
    "Choose a battle to see both teams, your equipment and key moments from the match.",
    "Choose a battle and team in the sidebar. Hover over a player for damage and healing per minute.",
    "See who you keep meeting. Same names are grouped together, including your own.",
    "Review open-world encounters and manage your Kill on Sight list.",
    "Review honor gains, duels and deaths without an identified player killer.",
    "Earn rank points in battles and quests. Reaching a rank unlocks rewards for purchase.",
    "Track weekly Field of Honor quests and find Wizzik Dustfizz.",
    false,
    "Adjust the small gameplay panel, try a practice view or save a copy of your results."
}
local periods={"Session","Today","7 days","30 days","All time"}
local page,period,offset,selected=1,5,0,nil
local mapFilter,gear
local G={}
G.settingsGroups={
    {name="Gameplay",banner="Basin",icon="Settings",tabs={"Gameplay HUD","Announcements"}},
    {name="Audio",banner="Watch",icon="Call",tabs={"Voice audio","Voice lines"}},
    {name="World PvP",banner="Pines",icon="Field",tabs={"Tracking","Enemy panel","Enemy alerts"}},
    {name="Equipment",banner="Dusk",icon="Gear",tabs={"Gear preferences"},note="Choose what to compare and which filters to keep."},
    {name="Tools",banner="Frost",icon="Ledger",tabs={"Activity & export","HUD debug"}},
}
local view={world=1,result=1,team=1,relation=1,event=1,settings=G.settingsGroups[1],voiceMap="Basin",voiceNode=1}
function G.settingsTab()
    return view.settings.selected or view.settings.tabs[1]
end
local sidebarWidth=204
local navWidth=sidebarWidth-20
local railX=sidebarWidth+14
local X,W=sidebarWidth+24,944
local dashboardWidth=X+W+24
local profileHeight=72
-- Round the edges rather than each card so every grid ends at the same margin.
local function grid(index,count)
    local step=(W+10)/count
    local left=math.floor(index*step+.5)
    return X+left,math.floor((index+1)*step+.5)-left-10
end
local c
local function stamp(t) return date("%d %b  %H:%M",t) end
local historyReturn
show=function(n,state,back)
    if P.uiHidden then P.uiHidden=nil; P.render() end
    if P.window.classMenu then P.window.classMenu:Hide() end
    if P.window.slotMenu then P.window.slotMenu:Hide() end
    historyReturn=back
    gear=state
    if not gear and n==8 then
        gear={scope="ranks",open="ranks"}
    end
    if P.window.characterMenu then P.window.characterMenu:Hide() end
    if P.window.periodMenu then P.window.periodMenu:Hide() end
    if n~=3 and n~=4 then mapFilter=nil end
    page=n; offset=0; P.window:Show(); P.refresh()
end
local function openMatch(m)
    local back={state=gear,page=page,offset=offset,map=mapFilter}
    selected=m; view.team=1; show(4,nil,back)
end
local function run(txt) SlashCmdList.FOREVERPVPCONTROL(txt) end
local function header(x,y,w,title,more,action)
    c:label(x,y,more and w-112 or w,25,title,16)
    if more then
        c:label(x+w-103,y,103,25,more,12,"mint","RIGHT")
        c:hit(x+w-103,y,103,25,action)
    end
end
local function battle(m,x,y,w)
    local tint=resultColor(m.result)
    c:art(scenic(m.map),x-12,y-4,212,55,"white",-4,.45)
    c:art("MapFade",x+124,y-4,76,55,"card",-3)
    c:badge("Battle",x,y+5,36,tint)
    c:label(x+48,y+1,w-142,22,m.map,14)
    c:label(x+48,y+23,w-142,19,stamp(m.ended).."   •   "..clock(m.duration),12,"sub")
    c:label(x+w-94,y+1,92,22,m.result,14,tint,"RIGHT")
    c:label(x+w-94,y+23,92,19,digits(m.honorGained).." honor",12,"sub","RIGHT")
    c:hit(x,y,w,46,function() openMatch(m) end,"Open the full scoreboard and equipment")
end
local ranks={"Tabard","PvP trinket","Cloak","Necklace","Combat potions","Tabard","Battle standard","Epic wrists and belt","Epic boots","Epic gloves","Mounts","Epic legs and shoulders","Epic chest and helm","Epic weapons"}
local function scroll(n)
    offset=math.max(0,offset+n)
    P.refresh()
end
local capacity
local function tableScroll(n,limit,x,y,height)
    capacity=limit
    offset=math.min(offset,math.max(0,n-limit))
    scrollBar(P.window,x,y+profileHeight,height,n,limit,offset,function(row)
        offset=row
        P.refresh()
    end)
end
local function list(n,y,step,columns,draw,empty,bottom)
    columns=columns or 1
    capacity=math.floor(((bottom or 585)-y)/step)*columns
    if bottom and n>capacity then capacity=math.floor((585-y)/step)*columns end
    tableScroll(n,capacity,X+W+6,y,step*capacity/columns)
    if n==0 then
        c:card(X,y,W,81)
        c:badge("Field",X+17,y+18,44,"blue")
        c:label(X+78,y+13,W-90,25,"Nothing to show yet",16)
        c:label(X+78,y+39,W-90,24,empty or "Finish a battleground or choose a wider time range.",13,"sub")
        return
    end
    for j=0,math.min(capacity,n-offset)-1 do
        draw(offset+j+1,y+math.floor(j/columns)*step,j%columns)
    end
end
local function entry(y,icon,title,sub,right,tint,fn,tip)
    c:card(X,y,W,49,math.floor(y/55)%2==1 and "card" or "dark")
    c:badge(icon,X+9,y+7,35,tint or "blue")
    c:label(X+58,y+4,W-276,21,title,14)
    c:label(X+58,y+25,W-276,19,sub,12,"sub")
    c:label(X+W-210,y+8,190,32,right,14,tint or "mint","RIGHT")
    if fn or tip then c:hit(X,y,W,49,fn,tip) end
end
local function metric(i,y,count,icon,title,value,tint,target,tip)
    local x,w=grid(i,count)
    c:metric(x,y,w,64,icon,title,value,nil,tint)
    c:hit(x,y,w,64,target and function() show(target) end,tip)
end
local function rate(games,wins)
    if games and wins and games>0 and wins<=games then return fmt("%.0f%%",100*wins/games) end
    return "—"
end

local function battleRecord(summary,games,wins)
    if period==5 and games and wins and wins>=0 and wins<=games then
        return wins,games-wins,rate(games,wins),games
    end
    return summary.w,summary.l,summary.rate,summary.n
end

local mapNames={Frost="Alterac Valley",Pines="Warsong Gulch",Basin="Arathi Basin",Isles="Darkspear Islands"}
local tierNames={[0]="All rewards",[5]="Friendly",[6]="Honored",[7]="Revered",[8]="Exalted",[9]="Quests"}
local function selectedClass()
    if gear.classIndex==0 then return nil end
    return classes[gear.classIndex] or character().classToken
end
local function choose(key,value)
    gear[key]=value
    offset=0
    P.refresh()
end
local function link(x,y,w,title,active,fn)
    c:label(x,y,w,30,title,13,active and "mint" or "sub","CENTER")
    if active then c:art("Strip",x+5,y+29,w-10,2,"mint") end
    c:hit(x,y,w,31,fn)
end
local function menuRow(x,y,w,title,active,fn,tip,icon)
    if active then G.selection(x,y,w,30) end
    if icon then c:icon(icon,x+11,y+8,14,active and "mint" or "dim") end
    local inset=icon and 35 or 12
    c:label(x+inset,y,w-inset-6,30,title,13,active and "mint" or "sub")
    c:hit(x,y,w,30,fn,tip or title)
end
function G.sidebarHeading(y,title,icon,open)
    c:icon(icon,railX+10,y+9,15,open and "mint" or "sub")
    c:label(railX+34,y,160,34,title,13,open and "mint" or "text")
end
local function balance(scene)
    if not profile then return markCount(markIDs[scene]) end
    local stats=profile.mapStats and profile.mapStats[scene]
    return stats and stats.marks
end
local function standing(scene)
    local _,label=profileRep(scene)
    for t=1,8 do
        if label and (label==tierNames[t] or label==_G["FACTION_STANDING_LABEL"..t] or label=="Standing "..t) then return t end
    end
end
local function requirement(e)
    local req=e.tier and tierNames[e.tier] or e.rank and e.rank>0 and ("Rank "..e.rank)
    if e.level and e.level>0 then return (req and req.."   •   " or "").."Level "..e.level end
    return req or "Honor gear"
end
local function favorite(id)
    local d=character()
    d.favorites=d.favorites or {}
    for i,v in ipairs(d.favorites) do
        if v==id then
            table.remove(d.favorites,i)
            P.refresh()
            return
        end
    end
    table.insert(d.favorites,1,id)
    P.refresh()
end
local function star(x,y,id,saved)
    c:favorite(x,y,saved,function() favorite(id) end)
end
local function sourceName(e)
    return (e.tier and mapNames[e.scene]) or ((character().team or P.team)==1 and "Champions' Hall" or "Hall of Legends")
end
local function vendor(e)
    if e.tier then return P.rewards.vendors[reputationIDs[e.scene][character().team or P.team]] end
    return (character().team or P.team)==1 and "Champions' Hall • Stormwind" or "Hall of Legends • Orgrimmar"
end
local function coins(m)
    return fmt("%dg %ds %dc",math.floor(m/10000),math.floor(m/100)%100,m%100)
end
local function currency(x,center,price,balances)
    local honor=character().honor
    local marks=balances[price.mark]
    local lowHonor=honor and honor<price.honor
    local lowMarks=marks and marks<price.marks
    local money=(price.money or 0)>0
    local short=P.cfg.showShort~=false and not money and (lowHonor or lowMarks)
    local hasCost=price.honor>0 or price.marks>0
    local y=center-((short or money) and 19 or 11)
    if price.honor>0 then
        c:label(x-24,y,86,22,digits(price.honor),13,lowHonor and "red" or "gold","RIGHT")
    end
    if price.marks>0 then
        c:item(x+90,y,22,price.mark,nil,false,true)
        c:label(x+113,y,35,22,price.marks,13,lowMarks and "red" or "text","LEFT")
    end
    if money then
        c:label(x-1,hasCost and y+22 or center-8,137,16,coins(price.money),11,"gold","RIGHT")
    elseif short then
        if lowHonor then c:label(x-24,y+22,86,16,digits(price.honor-honor).." short",10,"red","RIGHT") end
        if lowMarks then c:label(x+90,y+22,58,16,(price.marks-marks).." short",10,"red","LEFT") end
    end
end
local function rows(entries,top,all)
    local d=character()
    local x=X+224
    local width=X+W-x
    local costs=X+W-186
    local saved,balances={},{}
    for _,id in ipairs(d.favorites or {}) do saved[id]=true end
    for _,scene in ipairs(markOrder) do balances[markIDs[scene]]=balance(scene) end
    local labels
    entries,labels=G.group(entries)
    local height=all and 62 or 50
    local bottom=622
    local function rowHeight(group,previous)
        return (group and group.closed and 0 or height)+(group~=previous and 24 or 0)
    end
    -- Count backwards for the last full page. Scrolling moves by items,
    -- repeating the current section at the top even midway through a group.
    local remaining,limit,previous=bottom-top-26,0,nil
    for i=#entries,1,-1 do
        local title=labels[entries[i]]
        remaining=remaining-rowHeight(title,previous)
        if remaining<0 then break end
        limit=limit+1
        previous=title
    end
    tableScroll(#entries,math.max(1,limit),X+W+6,top+26,bottom-top-26)
    c:label(x+6,top,320,22,"ITEM",11,"dim")
    local slotGroups=gear.scope=="maps" or gear.scope=="honor"
    if not slotGroups then c:label(costs-129,top,98,22,"SLOT",11,"dim") end
    c:label(costs-24,top,86,22,"HONOR",11,"dim","RIGHT")
    c:label(costs+90,top,58,22,"MARKS",11,"dim","LEFT")
    if #entries==0 then c:label(x,top+42,560,26,"No items match these filters.",14,"sub") end
    local y=top+26
    previous=nil
    for i=1,#entries-offset do
        local e=entries[i+offset]
        local group=labels[e]
        if y+rowHeight(group,previous)>bottom then break end
        if group~=previous then
            c:art("Strip",x,y,width,24,"active",-4):SetTexCoord(.25,.75,.25,.75)
            local arrow=c:icon("Right",x+9,y+6,12,"mint")
            if not group.closed then arrow:SetTexCoord(0,1,1,1,0,0,1,0) end
            c:label(x+29,y,width-39,24,group.title,12,"mint")
            c:hit(x,y,width,24,function()
                d.collapsedGear=d.collapsedGear or {}
                d.collapsedGear[group.id]=not group.closed or nil
                -- A repeated header may be pinned halfway through a long group.
                offset=math.min(offset,group.first-1)
                P.refresh()
            end,(group.closed and "Expand " or "Collapse ")..group.title)
            previous=group
            y=y+24
        end
        if not (group and group.closed) then
            local price=P.rewards.cost(d,e)
            c:art("Strip",x,y,width,height,"card",-5,i%2==1 and .56 or .24)
            c:art("Strip",x,y,width,1,"track")
            local center=y+height/2
            local upgrade=e.base and gear.scope~="sets"
            local size=upgrade and 50 or 38
            local iconTop=center-size/2
            local textX=x+size+8
            local textWidth=costs-136-textX
            local titleHeight=upgrade and 18 or 19
            local name,color,tip,click=c:item(x,iconTop,size,e.id)
            -- Inventory counts belong only to the logged-in character.
            local count=not profile and read((C_Item and C_Item.GetItemCount) or GetItemCount,e.id,true,false,false,false)
            local owned=type(count)=="number" and count>0
            c:label(textX,iconTop,textWidth-(owned and 54 or 0),titleHeight,name or "Item #"..e.id,13,name and color or "sub")
            if owned then c:label(textX+textWidth-50,iconTop,50,titleHeight,"Owned",12,"mint","RIGHT") end
            c:hit(textX,iconTop,textWidth,titleHeight,click,tip)
            if not slotGroups then c:label(costs-129,center-11,98,22,G.slotLabel(e.id),12,"sub") end
            local desc=requirement(e)
            if P.cfg.showGain~=false then
                local gain=G.gain(e)
                if gain then desc="|cff60e8c1+"..gain.." ilvl|r   •   "..desc end
            end
            local spec=P.rewards.specialty[e.id] or (e.class and "All specs")
            if spec and gear.scope~="sets" then desc="|cff52e6bf"..spec.."|r   •   "..desc end
            if e.class and not selectedClass() then desc=desc.."   •   "..(classNames[classIndex[e.class]] or e.class) end
            if gear.scope=="favorites" or gear.scope=="honor" then desc=sourceName(e).."   •   "..desc end
            c:label(textX,iconTop+titleHeight,textWidth,upgrade and 14 or 19,desc,11,"sub")
            if price then
                currency(costs,center,price,balances)
            elseif e.quest then
                c:label(costs-2,center-11,138,22,"Quest reward",12,"mint","RIGHT")
            end
            if upgrade then
                local line=iconTop+32
                c:item(textX,line,18,e.base.id)
                c:label(textX+21,line,162,18,"Rare   "..digits(price.base.honor).." honor",11,"blue")
                c:item(textX+190,line,18,e.seal[1])
                c:label(textX+211,line,130,18,"Seal   "..digits(price.seal.honor).." honor",11,"violet")
            end
            star(X+W-30,center-12,e.id,saved[e.id])
            y=y+height
        end
    end
end
local function mapDetail()
    local scene,map=gear.scene,gear.map
    local name,tier,progress,_,amount=profileRep(scene)
    c:art(scene,X,60,W,92,"white",-6)
    c:art("Strip",X,60,W,92,"bg",-5,.48)
    c:label(X+16,65,420,27,map,19,"text","LEFT",true)
    c:label(X+16,93,420,21,(name or "Reputation unavailable")..(tier and "   •   "..tier or ""),13,"gold","LEFT",true)
    if progress then progressBar(c,X+16,121,356,progress,amount or "Maximum standing") end
    for i,t in ipairs({"Statistics","Match history"}) do
        link(X+(i-1)*133,161,124,t,gear.tab==i,function() choose("tab",i) end)
    end
    c:label(X+W-290,161,284,30,periods[period],12,"sub","RIGHT")
    local a=A.summary(period,profile).byMap[map] or A.empty
    if gear.tab==2 then
        G.matches(a.matches,209)
    else
        local games,wins=mapTotals(scene)
        local w,l=battleRecord(a,games,wins)
        metric(0,211,3,"Battle","Lifetime games",digits(games),"blue")
        metric(1,211,3,"Ranks","Lifetime win rate",rate(games,wins),"mint")
        metric(2,211,3,"Clock","Average queue",clock(a.q>0 and a.wait/a.q),"sub")
        metric(0,287,3,"Honor","Honor / hour",digits(a.hour),"gold")
        metric(1,287,3,"Ranks","Rank points / hour",digits(a.rpHour),"mint")
        metric(2,287,3,"History","Wins and losses",w.."W   "..l.."L","blue")
        header(X,371,W,"Personal bests")
        local best={}
        for _,m in ipairs(a.matches) do
            for _,k in ipairs(A.records) do if m[k] and (not best[k] or best[k]<m[k]) then best[k]=m[k] end end
        end
        for i,k in ipairs(A.records) do
            local x,w=grid(i-1,5)
            c:card(x,404,w,62)
            c:label(x+10,408,w-20,21,({"Final blows","Honorable kills","Damage","Healing","Honor"})[i],12,"sub")
            c:label(x+10,430,w-20,30,digits(best[k]),17,"gold")
        end
    end
end
local slots={"All slots","Head","Shoulders","Chest","Wrists","Hands","Waist","Legs","Feet","Neck","Back","Rings","Trinkets","Weapons","Off-hand","Other"}
local slotFor={HEAD=2,SHOULDER=3,CHEST=4,ROBE=4,WRIST=5,HAND=6,WAIST=7,LEGS=8,FEET=9,
    NECK=10,CLOAK=11,FINGER=12,TRINKET=13,WEAPON=14,WEAPONMAINHAND=14,["2HWEAPON"]=14,
    RANGED=14,RANGEDRIGHT=14,THROWN=14,WEAPONOFFHAND=15,SHIELD=15,HOLDABLE=15}
local function location(id)
    local _,_,_,loc=read(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,id)
    return loc and (slotFor[loc:gsub("^INVTYPE_","")] or 16)
end
-- Keep catalog order within each section. Never reorder the shared catalog.
function G.group(entries)
    local mode=gear.scope
    if mode=="maps" or mode=="honor" then mode="slot" end
    if mode~="slot" and mode~="ranks" and mode~="sets" then return entries,{} end
    local d=character()
    local source=gear.scope
    if source=="maps" then source=source..":"..gear.scene
    elseif source=="sets" then source=source..":"..(selectedClass() or d.classToken or "unknown") end
    local groups,keys,labels={},{},{}
    for _,e in ipairs(entries) do
        local key,title
        if mode=="ranks" then
            key=e.rank
            title="Rank "..key.."   •   "..ranks[key]
        elseif mode=="sets" then
            key=P.rewards.specialty[e.id] or "All specs"
            title=key
        else
            key=location(e.id) or 16
            title=slots[key]
        end
        if not groups[key] then
            keys[#keys+1]=key
            local id=source..":"..key
            groups[key]={title=title,id=id,closed=d.collapsedGear and d.collapsedGear[id]}
        end
        local group=groups[key]
        group[#group+1]=e
        labels[e]=group
    end
    table.sort(keys)
    local ordered={}
    for _,key in ipairs(keys) do
        local group=groups[key]
        group.first=#ordered+1
        -- A closed group retains one scroll position for its header.
        for i=1,group.closed and 1 or #group do ordered[#ordered+1]=group[i] end
    end
    return ordered,labels
end
function G.slotLabel(id) return slots[location(id)] or "—" end
G.specs={PRIEST={"Holy","Shadow"},PALADIN={"Holy","Retribution"},DRUID={"Balance","Feral","Restoration"},SHAMAN={"Elemental","Enhancement","Restoration"}}
G.armor={WARRIOR=4,PALADIN=4,HUNTER=3,SHAMAN=3,DRUID=2,ROGUE=2,MAGE=1,PRIEST=1,WARLOCK=1}
-- Weapon subclasses by proficiency, independent of the logged-in class.
G.weapons={WARRIOR={0,1,2,3,4,5,6,7,8,10,13,15,16,18},PALADIN={0,1,4,5,6,7,8},
 HUNTER={0,1,2,3,6,7,8,10,13,15,16,18},SHAMAN={0,1,4,5,10,13,15},DRUID={4,5,10,13,15},
 ROGUE={0,2,3,4,7,13,15,16,18},MAGE={7,10,15,19},WARLOCK={7,10,15,19},PRIEST={4,10,15,19}}
function G.allowed(e,class)
    if not class then return true end
    if e.class and e.class~=class then return false end
    local spec=P.rewards.specialty[e.id]
    if spec and gear.spec and spec~=gear.spec then return false end
    if e.class or not G.armor[class] then return true end
    local api=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if not api then return true end
    local kind,sub,slot=read(function()
        local _,_,_,loc,_,k,t=api(e.id)
        return k,t,loc
    end)
    if kind==4 and sub then
        if sub>=1 and sub<=4 then return sub<=G.armor[class] or slot=="INVTYPE_CLOAK" end
        if sub==6 then return class=="WARRIOR" or class=="SHAMAN" or class=="PALADIN" end
        if sub>=7 and sub<=9 then return class==({"PALADIN","DRUID","SHAMAN"})[sub-6] end
    elseif kind==2 and sub and sub~=14 and sub~=20 then
        for _,id in ipairs(G.weapons[class]) do if id==sub then return true end end
        return false
    end
    return true
end
-- Item level is a comparison, not a stat weight. Use the lower equipped ring
-- or trinket, and never compare an offline character with the live player's gear.
G.inventory={[2]={1},[3]={3},[4]={15},[5]={5},[6]={9},[7]={10},[8]={6},[9]={7},[10]={8},[11]={2},[12]={11,12},[13]={13,14},[14]={16},[15]={17}}
function G.itemLevel(id)
    if not id then return end
    local level=read(C_Item and C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo,id)
    if not level then
        local _,_,_,base=read(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
        level=base
    end
    if type(level)=="number" and level>0 then return level end
end
function G.gain(e)
    local slot=location(e.id)
    if not slot or not G.inventory[slot] or (e.class and e.class~=character().classToken) then return end
    local current=gear.equipped[slot]
    if current==nil then
        for _,index in ipairs(G.inventory[slot]) do
            local item
            if profile then item=profile.equipped and profile.equipped[index]
            else item=read(GetInventoryItemLink,"player",index) or read(GetInventoryItemID,"player",index) end
            local level=G.itemLevel(item)
            if level then current=math.min(current or level,level) end
        end
        gear.equipped[slot]=current or false
    end
    if not current then return end
    local level=G.itemLevel(e.id)
    if not level then return end
    if level>current then return level-current end
end
function G.affordable(e)
    local cost=P.rewards.cost(character(),e)
    if not cost or cost.incomplete or e.quest then return false end
    return (cost.honor==0 or (character().honor or -1)>=cost.honor)
        and (cost.marks==0 or (gear.balances[cost.mark] or -1)>=cost.marks)
        and ((cost.money or 0)==0 or (gear.money or -1)>=cost.money)
end
function G.unlocked(e)
    if e.quest then return false end
    if e.rank and e.rank>0 and ((profile or P).rank or -1)<e.rank then return false end
    if e.level and (gear.level or -1)<e.level then return false end
    if e.tier and e.tier>=5 and e.tier<=8 then
        if not gear.standings[e.scene] then gear.standings[e.scene]=standing(e.scene) or -1 end
        return gear.standings[e.scene]>=e.tier
    end
    return true
end
function G.filter(items)
    local result={}
    local class=selectedClass()
    gear.equipped,gear.balances,gear.standings={},{},{}
    if profile then gear.level,gear.money=profile.level,profile.money
    else gear.level,gear.money=read(UnitLevel,"player"),read(GetMoney) end
    if gear.afford then
        for _,scene in ipairs(markOrder) do gear.balances[markIDs[scene]]=balance(scene) end
    end
    for _,e in ipairs(items) do
        if G.allowed(e,class) then
            local ok=true
            if gear.slot and gear.slot>1 then ok=location(e.id)==gear.slot end
            if ok and (not gear.afford or G.affordable(e)) and (not gear.unlocked or G.unlocked(e)) then
                result[#result+1]=e
            end
        end
    end
    return result
end
local function pickSource(scope,scene)
    gear.scope=scope
    if scope=="maps" then
        gear.scene,gear.tier=scene,0
    elseif scope=="favorites" then
        gear.open=nil
    end
    offset=0
    P.refresh()
end
function G.selection(x,y,w,h)
    c:card(x,y,w,h,"active")
    c:art("Strip",x,y+5,3,h-10,"mint")
end
local function sources(book)
    local y=170
    local f=P.window
    f.sourceRail:Show()
    c:art("Strip",sidebarWidth+231,0,1,642,"track")
    G.dropdownPanel(c,railX,68,204,32,"raised")
    c:label(railX+12,68,160,32,slots[gear.slot or 1],13)
    c:icon("Right",railX+181,77,14,"sub")
    f.slotButton=c:hit(railX,68,204,32,G.toggleSlots,"Filter equipment slot")
    G.availability(106)
    local ids=character().favorites or {}
    local function section(key,title,icon)
        local open=gear.open==key
        local color=open and "mint" or "sub"
        G.sidebarHeading(y,title,icon,open)
        local arrow=c:icon("Right",railX+181,y+11,13,color)
        if open then arrow:SetTexCoord(0,1,1,1,0,0,1,0) end
        c:hit(railX,y,204,34,function()
            gear.open=not open and key or nil
            P.refresh()
        end,title)
        y=y+36
        return open
    end
    if section("ranks","Honor & Ranks","Battle") then
        for _,v in ipairs({{"ranks","All ranks","Ranks"},{"sets","Epic sets","Gear"},{"honor","Honor gear","Honor"}}) do
            local key,title,icon=v[1],v[2],v[3]
            menuRow(railX+12,y,192,title,gear.scope==key,function() pickSource(key) end,nil,icon)
            y=y+32
        end
    end
    if section("maps","Battlegrounds","Maps") then
        for _,scene in ipairs(markOrder) do
            local active=gear.scope=="maps" and gear.scene==scene
            c:art(scene,railX,y,204,34,"white",-6,active and .8 or .48):SetTexCoord(0,1,.17,.83)
            if active then c:art("Strip",railX,y,3,34,"mint") end
            c:label(railX+12,y,178,34,mapNames[scene],13,active and "mint" or "text","LEFT",true)
            c:hit(railX,y,204,34,function() pickSource("maps",scene) end,mapNames[scene])
            y=y+35
            if active then
                local choices={0,5,6,7,8}
                if scene=="Frost" then choices[#choices+1]=9 end
                for i,t in ipairs(choices) do
                    local tx=railX+(i-1)%2*103
                    local ty=y+math.floor((i-1)/2)*24
                    if gear.tier==t then c:card(tx,ty,101,24,"active") end
                    c:label(tx+7,ty,94,24,tierNames[t],11,gear.tier==t and "mint" or "sub")
                    c:hit(tx,ty,101,24,function() choose("tier",t) end,tierNames[t])
                end
                y=y+math.ceil(#choices/2)*24
            end
        end
    end
    local saved=gear.scope=="favorites"
    c:art("Strip",railX,552,204,1,"track")
    if saved then G.selection(railX,562,204,36) end
    c:inventoryIcon(railX+7,569,22,"Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
    c:label(railX+34,562,121,36,"Favorites",13,saved and "mint" or "text")
    c:label(railX+155,562,39,36,digits(#ids),13,"gold","RIGHT")
    c:hit(railX,562,204,36,function() pickSource("favorites") end,"Favorites")

    if gear.scope=="favorites" then
        local items,seen={},{}
        for _,id in ipairs(ids) do
            if book.byID[id] and not seen[id] then
                items[#items+1]=book.byID[id]
                seen[id]=true
            end
        end
        return items
    end
end

function G.favoriteSummary(x,items)
    local d=character()
    local total=P.rewards.favoriteTotals(d,items)
    local function missing(need,have)
        if need==0 then return 0 end
        if have then return math.max(0,need-have) end
    end
    local gaps,sum={},0
    for _,scene in ipairs(markOrder) do
        local n=missing(total.byMark[markIDs[scene]] or 0,balance(scene))
        gaps[scene]=n
        -- A surplus from one battleground cannot cover another's shortage.
        if sum and n then sum=sum+n else sum=nil end
    end
    c:label(x+194,14,W-418,30,total.unknown>0 and (total.unknown.." unpriced • known costs only") or "All starred items",12,total.unknown>0 and "gold" or "sub","RIGHT")
    c:card(x,47,W-224,93,"nav")
    c:label(x+12,78,69,25,"Total",13,"text")
    c:label(x+12,105,69,25,"Missing",13,"sub")
    local function column(left,w,label,n,gap,scene)
        local pos=x+left
        if scene then
            c:item(pos+5,53,20,markIDs[scene],nil,false,true)
            c:hit(pos+26,51,w-26,24,nil,mapNames[scene].." marks")
        end
        c:label(pos+(scene and 26 or 0),51,w-(scene and 26 or 0),24,label,12,"sub","CENTER")
        c:label(pos,78,w,25,digits(n),14,"text","CENTER")
        c:label(pos,105,w,25,digits(gap),14,gap and (gap>0 and "gold" or "mint") or "dim","CENTER")
    end
    column(84,98,"Honor",total.honor,missing(total.honor,d.honor))
    column(182,77,"Marks",total.marks,sum)
    c:art("Strip",x+261,56,1,73,"track")
    for i,scene in ipairs(markOrder) do
        column(267+(i-1)*112,112,({"AV","AB","WSG","DI"})[i],total.byMark[markIDs[scene]] or 0,gaps[scene],scene)
    end
end
local function browse(book)
    local favorites=sources(book)
    local x=X+224
    local entries,headline,note
    if favorites then
        headline="Favorites"
        entries=favorites
    elseif gear.scope=="ranks" then
        headline="All ranks"
        note="Rank "..val((profile or P).rank).."   •   "..vendor({})
        entries=book.ranked
    elseif gear.scope=="sets" then
        local class=selectedClass() or character().classToken
        headline="Epic sets   •   "..(classNames[classIndex[class]] or "Class unavailable")
        note="Epic set pieces by specialization   •   Prices include the rare item and seal"
        entries=book.sets[class] or {}
    elseif gear.scope=="honor" then
        headline="Honor gear"
        note="No PvP rank required   •   "..vendor({})
        entries=book.honor
    else
        local scene=gear.scene
        headline=mapNames[scene]
        local groups=book.maps[scene]
        entries=groups[gear.tier]
        if gear.tier==0 then
            entries={}
            local seen={}
            for _,t in ipairs({5,6,7,8,9}) do
                for _,item in ipairs(groups[t] or {}) do
                    if not seen[item.id] then entries[#entries+1]=item; seen[item.id]=true end
                end
            end
        end
        note=tierNames[gear.tier].."   •   "..vendor({scene=scene,tier=gear.tier})
    end
    if not favorites then
        local scene=gear.scope=="maps" and gear.scene or "Dusk"
        c:card(x,14,W-224,68,"dark",-7)
        c:art(scene,X+W-344,14,344,68,"white",-6,.86):SetTexCoord(0,1,.17,.83)
        c:art("MapFade",X+W-344,14,165,68,"dark",-5):SetTexCoord(1,0,0,1)
    end
    c:label(x+12,16,favorites and 174 or 436,30,headline,17)
    if note then c:label(x+12,48,560,26,note,12,"sub") end
    local filtered=G.filter(entries)
    c:label(railX,610,128,26,#filtered.." / "..#entries.." items",12,"sub")
    c:label(railX+132,610,72,26,"Reset",12,"mint","RIGHT")
    c:hit(railX+132,610,72,26,function()
        gear.slot=nil
        gear.classIndex,gear.spec=nil,nil
        gear.afford,gear.unlocked=nil,nil
        offset=0
        P.refresh()
    end,"Reset all filters")
    if favorites and #favorites==0 then
        c:label(x,122,W-224,32,"Star items in Gear to save them here.",14,"sub","CENTER")
        return
    end
    if favorites then G.favoriteSummary(x,favorites) end
    rows(filtered,favorites and 149 or 89,gear.scope=="ranks" or gear.scope=="favorites")
end

function G.banner(scene,title,note,reserved)
    c:art(scene or "Dusk",X,14,W,94,"white",-6)
    c:art("Strip",X,14,W,94,"bg",-5,.42)
    c:label(X+18,31,W-36-(reserved or 0),32,title,21,"text","LEFT",true)
    c:label(X+18,65,W-36-(reserved or 0),24,note,13,"sub","LEFT",true)
end
local function overview()
    local s=A.summary(period,profile)
    local games,wins=mapTotals("All")
    local won,lost,winRate,battles=battleRecord(s,games,wins)
    local r=profile or P
    local nextRank=r.rank and r.rank+1
    local progress="Rank progress unavailable"
    if nextRank and ranks[nextRank] then
        progress="Next   •   Rank "..nextRank.."   •   "..ranks[nextRank]
        if r.threshold and r.step then
            local remaining=math.max(0,r.threshold-r.step)
            progress=progress.."   •   "..digits(remaining).." RP left"
            if s.rpHour and s.rpHour>0 then
                local minutes=math.ceil(60*remaining/s.rpHour)
                progress=progress..fmt("   •   ~%dh %02dm in battle",math.floor(minutes/60),minutes%60)
            end
        end
    elseif r.rank==14 then progress="Highest rank reached" end
    c:art("Dusk",X,12,W,86,"white",-6):SetTexCoord(0,1,.12,.88)
    c:art("Strip",X,12,W,86,"bg",-5,.54)
    c:label(X+16,16,W-206,27,displayName(character(),profileKey or P.key),18,"text","LEFT",true)
    c:label(X+16,43,W-206,22,progress,13,"gold","LEFT",true)
    c:label(X+16,65,W-206,22,digits(battles).." battles   •   "..fmt("%.1f h",s.sec/3600).." timed   •   "..digits(s.h).." honor   •   "..signed(s.rp).." RP",12,"sub")
    c:hit(X,12,W-184,86,function() show(8) end,"Open rank rewards. Estimates use the selected period and exclude queue time.")
    local function panel(x,y,w,h,color,layer,alpha)
        c:art("Strip",x,y,w,h,color,layer,alpha):SetTexCoord(.25,.75,.25,.75)
    end
    panel(X,109,W,64,"card",-5)
    local function summaryStat(i,icon,title,value,tint,target,tip)
        local x,w=grid(i,6)
        if i>0 then panel(x-5,120,1,42,"track",-3) end
        c:icon(icon,x+10,121,13,tint)
        c:label(x+29,117,w-30,20,title,11,"sub")
        c:label(x+10,137,w-15,29,value,20,i==2 and "mint" or "text")
        c:hit(x,109,w,64,function() show(target) end,tip)
    end
    summaryStat(0,"History","Wins / losses",won.." / "..lost,"gold",3,"Completed battles • "..winRate.." wins")
    summaryStat(1,"Battle","Lifetime games",digits(games),"blue",3,"Battlegrounds played from WoW Statistics.")
    summaryStat(2,"Ranks","Lifetime win rate",rate(games,wins),"mint",2,"Lifetime wins from WoW Statistics.")
    summaryStat(3,"Honor","Honor / hour",digits(s.hour),"gold",2,"Scoreboard honor per hour in battle.")
    summaryStat(4,"Ranks","RP / hour",digits(s.rpHour),"mint",2,"Completed battles with known rank gains.")
    summaryStat(5,"Clock","Battles / hour",s.sec>0 and fmt("%.1f",s.timed*3600/s.sec) or "—","blue",2,"Timed battles per hour of play, excluding queues.")
    header(X,182,W,"Battlegrounds","Maps  ›",function() show(2) end)
    local names={}
    for _,name in ipairs(A.maps(s)) do names[scenic(name)]=name end
    for i,scene in ipairs(markOrder) do
        local map=names[scene] or mapNames[scene]
        local a=s.byMap[map] or A.empty
        local played,won=mapTotals(scene)
        local _,tier,rep,detail,amount=profileRep(scene)
        local x,w=grid(i-1,4)
        panel(x,212,w,202,"card",-6)
        c:art(scene,x,212,w,54,"white",-5):SetTexCoord(.03,.97,.14,.86)
        panel(x,212,w,54,"bg",-4,.38)
        panel(x,238,w,28,"bg",-3,.50)
        c:label(x+11,238,w-33,28,map,14,"text","LEFT",true)
        c:icon("Right",x+w-21,246,11,"sub")
        if played and played>0 then
            local col=math.floor((w-12)/3)
            local function stat(j,label,value,tint)
                local left=x+6+j*col
                c:label(left,271,col,17,label,11,"sub","CENTER")
                c:label(left,288,col,23,value,15,tint,"CENTER")
            end
            stat(0,"Games",digits(played),"text")
            stat(1,"Wins",digits(won),"text")
            stat(2,"Win rate",rate(played,won),"mint")
        else
            c:label(x,271,w,40,played==0 and "No games played" or "No lifetime stats",12,"sub","CENTER")
        end
        panel(x+11,315,w-22,1,"track",-3)
        if a.hour or a.rpHour then
            c:icon("Honor",x+13,324,13,"gold")
            c:label(x+32,319,83,23,a.hour and digits(a.hour).."/h" or "—",12,"gold")
            c:icon("Ranks",x+119,324,13,"mint")
            c:label(x+138,319,w-143,23,a.rpHour and digits(a.rpHour).." RP/h" or "—",12,"mint")
        else
            c:label(x,319,w,23,"No timed battles",11,"dim","CENTER")
        end
        panel(x,346,w,68,"nav",-4)
        if rep then
            c:label(x+11,360,w-22,18,tier,12,"gold")
            progressBar(c,x+11,380,w-22,rep,amount or "Maximum standing")
        else
            c:label(x,346,w,68,"Reputation unavailable",11,"sub","CENTER")
        end
        c:hit(x,212,w,202,function()
            gear={scene=scene,map=map,back=0,detail=true,tab=1}
            offset=0
            P.refresh()
        end,map.."|nLifetime games and wins • rates for "..periods[period].."|n"..(detail or "Open map statistics"))
    end
    header(X,425,W,"Recent battles","History  ›",function() show(3) end)
    if s.n==0 then c:label(X,460,W,35,"No battles in this time range.",13,"sub") end
    for i=1,math.min(3,s.n) do
        local m=s.matches[i]
        local y=457+(i-1)*58
        panel(X,y,W,54,"card",-5)
        battle(m,X+12,y+4,438)
        c:label(X+475,y,215,54,combat(m),12,"sub")
        c:label(X+697,y,120,54,signed(m.rp).." RP",13,"mint","RIGHT")
        c:label(X+825,y,100,54,m.duration and m.duration>0 and m.honorGained and digits(math.floor(m.honorGained*3600/m.duration)).."/h" or "—",12,"gold","RIGHT")
        c:hit(X+455,y,W-455,54,function() openMatch(m) end,"Open scoreboard • Honor per hour excludes queue time")
    end
end
local function mapView()
    local s=A.summary(period,profile)
    link(X,14,124,"Statistics",true,function() end)
    link(X+133,14,124,"Match history",false,function() mapFilter=nil; show(3) end)
    metric(0,82,3,"Clock","Average queue",clock(s.q>0 and s.wait/s.q or nil),"blue",nil,"Average of known queue times.")
    metric(1,82,3,"Battle","Final blows per death",s.d>0 and fmt("%.2f",s.k/s.d) or "—","mint",nil,"Calculated from complete scoreboards.")
    metric(2,82,3,"Honor","Scoreboard honor",s.sec>0 and digits(s.h) or "—","gold",nil,"Timed matches only.")
    header(X,150,W,"Personal bests")
    for i,k in ipairs(A.records) do
        local m=s.best[k]
        local x,w=grid(i-1,5)
        c:card(x,179,w,54)
        c:label(x+10,182,w-20,20,({"Final blows","Honorable kills","Damage","Healing","Honor"})[i],12,"sub")
        c:label(x+10,202,w-20,25,m and digits(m[k]) or "—",16,"gold")
        if m then c:hit(x,179,w,54,function() openMatch(m) end,m.map.." • "..stamp(m.ended).."   Open battle") end
    end
    header(X,241,W,"Battleground comparison   •   "..periods[period])
    local columns={{"Battleground",12,184},{"Played",201,66},{"Win rate",271,82},{"Queue",361,76},{"Honor/h",445,100},{"Rank points/h",552,154}}
    for j,col in ipairs(columns) do
        c:label(X+col[2],273,col[3],22,col[1],11,"dim",j==1 and "LEFT" or "RIGHT")
    end
    local maps=A.maps(s)
    list(#maps,299,65,1,function(i,y)
        local map=maps[i]
        local scene,a=scenic(map),s.byMap[map]
        c:card(X,y,W,58)
        c:art(scene,X,y,196,58,"white",-4,.58)
        c:art("MapFade",X+141,y,55,58,"card",-3)
        local values={map,a.n,a.rate,clock(a.q>0 and a.wait/a.q or nil),digits(a.hour),digits(a.rpHour)}
        for j,col in ipairs(columns) do
            c:label(X+col[2],y,col[3],58,values[j],13,j>=5 and "mint" or "text",j==1 and "LEFT" or "RIGHT")
        end
        c:hit(X,y,W,58,function()
            if not markIDs[scene] then mapFilter=map; show(3); return end
            gear={scene=scene,map=map,back=offset,detail=true,tab=1}
            offset=0
            P.refresh()
        end,map.."|nOpen statistics and match history")
    end)
end
local function history()
    local s=A.summary(period,profile)
    local matches=mapFilter and (s.byMap[mapFilter] or A.empty).matches or s.matches
    G.banner(mapFilter and scenic(mapFilter),mapFilter or "All battlegrounds",periods[period].."   •   "..#matches.." battles")
    link(X,117,124,"Statistics",false,function() show(2) end)
    link(X+133,117,124,"Match history",true,function() end)
    G.matches(matches,160)
end
function G.matches(matches,top)
    if view.result>1 then
        local filtered={}
        for _,m in ipairs(matches) do
            if m.result==(view.result==2 and "Win" or "Loss") then filtered[#filtered+1]=m end
        end
        matches=filtered
    end
    list(#matches,top,61,1,function(i,y)
        local m=matches[i]
        c:card(X,y,W,55)
        battle(m,X+12,y+4,444)
        c:label(X+461,y+6,210,21,combat(m),13)
        c:label(X+461,y+27,210,19,"Queue "..clock(m.wait and m.wait>0 and m.wait).."   •   "..signed(m.rp).." rank points",12,"sub")
        c:icon("Right",X+W-39,y+17,21,"mint")
        c:hit(X+458,y,W-458,55,function() openMatch(m) end,"KB = killing blows. HK = honorable kills. D = deaths.")
    end)
end
local function detail()
    local m=selected or character().matches[#character().matches]
    if not m then list(0,82,55,1,nil,"Finish your first battle to see both teams here."); return end
    c:label(X,16,W,36,"Maps   ›   Match history   ›   "..m.map,16,"sub")
    c:card(X,82,W,96)
    c:art(scenic(m.map),X+W-320,82,320,96,"white",-4,.5)
    c:art("MapFade",X+W-320,82,132,96,"card",-3):SetTexCoord(1,0,0,1)
    c:badge("Battle",X+14,97,46,resultColor(m.result))
    c:label(X+74,93,440,26,m.map.."   •   "..m.result,18,resultColor(m.result))
    c:label(X+74,119,440,23,stamp(m.ended).."     •     "..clock(m.duration).." played     •     "..clock(m.wait and m.wait>0 and m.wait).." queue     •     Level "..val(m.level),13,"sub")
    c:label(X+15,145,W-30,24,combat(m).."   •   "..digits(m.damageDone).." damage   •   "..digits(m.healingDone).." healing   •   "..digits(m.honorGained).." honor   •   "..signed(m.rp).." RP",12)
    c:hit(X+14,145,W-28,25,nil,"KB means killing blows, HK includes shared honorable kills, D means deaths and RP means rank points.")
    local fromStats=historyReturn and not historyReturn.state and historyReturn.page~=3
    c:button(X+W-146,96,130,32,fromStats and ("Back to "..pages[historyReturn.page]) or "Back to history",function()
        local back=historyReturn
        if not back then show(3); return end
        mapFilter=back.map
        show(back.page,back.state)
        offset=back.offset
        P.refresh()
    end)
    c:card(X,189,W,81)
    c:label(X+16,195,580,22,"Equipment at entry",16)
    c:equipment(X+16,225,W-32,m.gear,false,m.links)
    local sections={}
    local function extra(title,info,item) sections[#sections+1]={title,info,item} end
    for _,r in ipairs(m.items or {}) do extra("Match reward","× "..r.count,r.id) end
    for id,n in pairs(m.rewards or {}) do
        local data=read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo,id)
        extra(data and read(function() return data.name end) or "Currency "..id,signed(n))
    end
    for _,v in ipairs(m.markers or {}) do extra(v.name,v.state) end
    for _,e in ipairs(m.events or {}) do extra(e.text,stamp(e.at)) end
    local roster=m.rows or {}
    if view.team~=1 then
        local subset={}
        for _,r in ipairs(roster) do
            if r.faction==3-view.team then subset[#subset+1]=r end
        end
        roster=subset
    end
    local cols={{"Player",14,150},{"Final blows",168,86},{"HK",258,52},{"Deaths",315,58},{"Damage",378,104},{"Healing",488,104},{"Honor",598,105}}
    local function cells(y,values)
        for j,col in ipairs(cols) do
            c:label(X+col[2],y,col[3],29,values and val(values[j]) or col[1],values and 13 or 12,values and "text" or "sub",j==1 and "LEFT" or "RIGHT")
        end
    end

    cells(281)
    local meanings={"Player name. Blue marks Alliance and red marks Horde.","Hits that finished off an opponent.",
        "Honorable kills include shared credit.","How many times the player died.","Total damage dealt.","Total healing done.","Honor reported on the scoreboard."}
    for i,col in ipairs(cols) do
        c:hit(X+col[2],281,col[3],29,nil,meanings[i])
    end
    list(#roster+#sections,313,34,1,function(i,y)
        local r=roster[i]
        c:card(X,y,W,31,i%2==1 and "card" or "nav")
        if r then
            c:art("Tile",X+3,y+3,4,25,r.faction==1 and "blue" or r.faction==0 and "red" or "sub")
            cells(y,{r.name,r.killingBlows,r.honorableKills,r.deaths,r.damageDone,r.healingDone,r.honorGained})
            local function perMinute(n)
                return n and m.duration and m.duration>0 and digits(math.floor(n*60/m.duration)) or "—"
            end
            c:hit(X,y,W,31,nil,(r.name or "Player").." • Per match minute: "..perMinute(r.damageDone).." damage, "..perMinute(r.healingDone).." healing. Uses full battle duration.")
        else
            local e=sections[i-#roster]
            local title=e[1]
            if e[3] then
                local name,_,tip,click=c:item(X+12,y+1,29,e[3])
                title=name or title
                c:hit(X+50,y,W-240,30,click,tip)
            end
            c:label(X+50,y,W-240,30,title,13)
            c:label(X+W-180,y,160,30,e[2],13,"sub","RIGHT")
        end
    end,"The game did not provide a roster, or the stored roster expired.")
end
function P.world.navigate(tab,editing,guid)
    if not editing then P.world.edit=nil end
    if (editing and P.world.edit.owner==P.d) or guid then profile,profileKey=nil,nil end
    P.world.filter=guid
    view.world=tab
    show(6)
end
function P.world.searchChanged()
    offset=0
    P.refresh()
end
local function worldPage()
    P.world.dashboard(c,X,W,character(),list,G.banner,stamp,view.world)
end
local function players()
    local s=A.summary(period,profile)
    local data=A.players(mapFilter and (s.byMap[mapFilter] or A.empty) or s)
    local all={}
    for _,a in ipairs(data) do
        if view.relation==1 or (view.relation==2 and a.ally>0) or (view.relation==3 and a.enemy>0) then all[#all+1]=a end
    end
    G.banner(mapFilter and scenic(mapFilter),mapFilter or "All battlegrounds",periods[period].."   •   "..#all.." players")
    list(#all,120,55,1,function(i,y)
        local a=all[i]
        entry(y,"Characters",a.name,a.ally.." on your team   •   "..a.enemy.." against you",a.n.." appearances","blue")
    end)
end
local function logs()
    local data=character().log
    local events={}
    for i=1,A.log(period,profile).n do
        local e=data[#data-i+1]
        if (not view.zone or e.zone==view.zone) and (view.event==1 or e.kind==view.kinds[view.event]) then events[#events+1]=e end
    end
    G.banner(view.zone and scenic(view.zone) or "Pines",view.zone or "All zones",periods[period].."   •   "..#events.." events")
    list(#events,120,55,1,function(i,y)
        local e=events[i]
        entry(y,"Field",e.kind.."   •   "..e.zone,stamp(e.at).."   "..(e.detail or ""),e.x and e.y and fmt("%.1f, %.1f",100*e.x,100*e.y) or "","blue",nil,e.detail)
    end,"Honor gains, duels and unattributed deaths will appear here.")
end
function G.previewHUD(arg,state)
    if P.d.live then print("Leave the battleground before previewing."); return end
    local maps={di={"Darkspear Islands","Battle has begun"},ab={"Arathi Basin","Blacksmith defended", "1240 / 980"},av={"Alterac Valley","Tower Point assaulted"},wsg={"Warsong Gulch","Flag returned","2 / 1"}}
    local a=maps[arg] or maps.wsg
    P.preview={map=a[1],events={{text=a[2],at=time()}},duration=812,bars=a[3],killingBlows=8,honorableKills=42,deaths=3,damageDone=124820,healingDone=12460,honorGained=380,rp=90}
    local m=P.preview
    if state=="Waiting" or state=="Estimated" or state=="Countdown" or state=="Starting" then
        m.duration,m.honorGained,m.bars,m.events=0,0,nil,{}
        m.waiting=state=="Waiting"
        m.estimatedStart=state=="Estimated"
        m.previewSeconds=m.estimatedStart and 60 or state=="Countdown" and 45 or state=="Starting" and 8 or nil
    else
        O.preview(m)
        m.debugAnnouncements=state=="Announcements"
        m.sampleCalls=not state or state=="Objectives" or m.debugAnnouncements
        if m.sampleCalls then
            O.previewAnnouncements(m)
            O.previewAudio(m)
        end
        if state=="AFK" then m.warning="AFK est. 00:45"
        elseif state=="Inactive" then m.warning="PvP! 00:20"
        elseif state=="Win" or state=="Loss" or state=="Partial" or state=="Unknown" then m.result=state end
    end
    P.view=m.result and 3 or state=="Small" and 1 or state=="Score" and 4 or 2
    if state then P.render() end
end

function G.debugHUD()
    if P.preview then c:button(X+W-145,592,145,32,"End preview",endPreview,true) end
    local states={"Waiting","Estimated","Countdown","Starting","Small","Score","Objectives","Announcements","AFK","Inactive","Win","Loss","Partial","Unknown"}
    for i,state in ipairs(states) do
        c:label(X+12,153+(i-1)*31,112,28,state,12)
    end
    for j,map in ipairs({{"ab","Arathi Basin"},{"av","Alterac Valley"},{"wsg","Warsong Gulch"},{"di","Darkspear Islands"}}) do
        local x=X+124+(j-1)*205
        c:label(x,116,201,30,map[2],13,"gold","CENTER")
        for i,state in ipairs(states) do
            c:button(x,153+(i-1)*31,201,28,state=="Announcements" and "Preview loop" or "Preview",function() G.previewHUD(map[1],state) end)
        end
    end
end

function G.voiceControls()
    local f=P.window
    local slider=f.voiceSlider
    if not slider then
        slider=CreateFrame("Slider",nil,f.body)
        f.voiceSlider=slider
        slider:SetOrientation("HORIZONTAL")
        slider:SetSize(380,24)
        slider:SetPoint("TOPLEFT",X+225,-460)
        slider:SetMinMaxValues(0,100)
        slider:SetValueStep(25)
        slider:SetObeyStepOnDrag(true)
        slider:EnableMouse(true)
        box(slider,0,-10,380,4,.2,.29,.4,1)
        local thumb=slider:CreateTexture(nil,"ARTWORK")
        thumb:SetSize(12,21)
        thumb:SetColorTexture(.38,.91,.76,1)
        slider:SetThumbTexture(thumb)
        slider:SetScript("OnValueChanged",function(self,v)
            local level=math.floor(v/25+.5)*25
            P.cfg.voiceVolume=level
            self.caption:SetText(level.."%")
        end)
    end
    c:card(X,450,W,45)
    c:label(X+16,450,205,45,"Announcement volume",14)
    slider.caption=c:label(X+W-95,450,75,45,(P.cfg.voiceVolume or 100).."%",14,"mint","RIGHT")
    slider:SetValue(P.cfg.voiceVolume or 100)
    slider:Show()
end

function G.voiceLines(scene)
    local names=O.voiceObjectives(scene)
    local name=names[view.voiceNode]
    local function refreshLines()
        offset=0
        P.refresh()
    end
    for i,map in ipairs({"Basin","Frost","Pines","Isles"}) do
        local x,w=grid(i-1,4)
        c:button(x,120,w,32,mapNames[map],function()
            if scene==map then return end
            view.voiceMap,view.voiceNode,view.voicePlayer=map,1,false
            refreshLines()
        end,scene==map)
    end
    for i,title in ipairs(names) do
        c:button(X,162+(i-1)*28,204,26,title,function()
            view.voiceNode=i
            if title=="Flags reset" then view.voicePlayer=false end
            refreshLines()
        end,i==view.voiceNode)
    end
    local left=X+218
    local column=(W-218)/2
    local player=view.voicePlayer
    c:button(left,162,column-6,32,"Game updates",function() view.voicePlayer=false; refreshLines() end,not player)
    if name~="Flags reset" then
        c:button(left+column,162,column-6,32,"Player calls",function() view.voicePlayer=true; refreshLines() end,player)
    end
    local lines
    if player then
        lines={"Clear","Help","On my way","Attack","Incoming"}
        for n=1,10 do lines[#lines+1]=n.." incoming" end
        lines[#lines+1]="five plus incoming"
        for n=1,5 do lines[#lines+1]=n.." defenders" end
        lines[#lines+1]="5+ defenders"
        lines[#lines+1]="Defenders"
        if scene=="Pines" then
            for _,route in ipairs(P.routeLines) do lines[#lines+1]=route end
        end
    elseif name=="Flags reset" then lines={"Flags reset"}
    elseif name:find("flag") then lines={"picked up","returned","dropped","captured"}
    elseif scene=="Frost" and view.voiceNode<=8 then lines={"under attack","defended","destroyed"}
    else lines={"under attack","defended","Alliance control","Horde control"} end
    local enabled=P.cfg[player and "playerVoice" or "gameVoice"]
    c:label(left,198,W-218,28,enabled and "Choose which lines to hear." or "Voice is off for this category. You can still play samples.",12,"sub")
    local labels={Incoming="Other incoming counts",Defenders="Other defender counts",["five plus incoming"]="5+ incoming",["1 defenders"]="1 defender"}
    list(#lines,230,31,2,function(i,y,col)
        local line=lines[i]
        local x=left+col*column
        local muted=P.lineMuted(scene,name,line)
        c:card(x,y,column-60,29)
        c:label(x+7,y,148,29,labels[line] or line,12)
        c:label(x+column-97,y,30,29,muted and "Off" or "On",12,muted and "sub" or "mint","RIGHT")
        c:hit(x,y,column-60,29,function()
            P.cfg.mutedVoiceLines=P.cfg.mutedVoiceLines or {}
            P.cfg.mutedVoiceLines[scene.."|"..name.."|"..line]=not muted or nil
            P.refresh()
        end,line)
        c:button(x+column-56,y,48,29,"Play",function()
            P.previewVoiceLine(name,line)
        end)
    end)
end

-- Render a separate sample on the settings page. Never enter practice mode
-- or bind the live HUD's secure call buttons to these objective rows.
function G.sampleGrip(ui,width)
    ui:card(0,-14,width,14,"raised")
    drawPin(ui,width-22,-14)
    for row=0,1 do
        for col=-2,2 do
            ui:art("WheelDisc",width/2+col*6-1.5,-11+row*5,3,3,"sub")
        end
    end
end

function G.inlineHUD(ui,announcements)
    local mode=announcements and 2 or P.cfg.bgView or 2
    if not P.cfg.lock then G.sampleGrip(ui,O.hudWidth) end
    local m={map="Arathi Basin",bars="1240 / 980",duration=812,honorGained=380}
    O.preview(m)
    if announcements then O.previewAnnouncements(m) end
    ui:art("Basin",0,0,O.hudWidth,bannerHeight,"white",-6)
    ui:label(10,3,282,24,m.map,16)
    for i,icon in ipairs({mode==2 and "Minus" or "Plus","Battle"}) do
        local x=306+(i-1)*29
        ui:card(x,4,23,23,"dark")
        ui:icon(icon,x+4.5,8.5,14,"text")
    end
    local y=stripY
    if P.cfg.showReputation then
        ui:icon("Ranks",11,y+3,14,"gold")
        progressBar(ui,30,y+2,O.hudWidth-41,.35,"4,200 / 12,000")
        y=y+24
    end
    gainStrip(ui,y,m.honorGained,nil,m.duration,true,clock(m.duration),"mint")
    y=y+stripHeight
    if mode==1 then
        ui:label(10,27,175,19,m.bars,12,"gold")
    else
        y=O.draw(ui,m,y+6,mode==4)+6
    end
    return y
end

function G.settingsPreview(tab)
    local f=P.window
    local preview=f.hudSample
    if not preview then
        preview=CreateFrame("Frame",nil,f.body)
        f.hudSample=preview
        preview.ui=UI.canvas(preview,true)
        preview.ui.readOnly=true
        preview.ui.hit=function() end
    end
    local ui=preview.ui
    ui:begin()
    local title,status,height
    local width=O.hudWidth
    if tab=="Gameplay HUD" then
        title="HUD preview"
        status=P.cfg.hidden and "Hidden in play" or viewNames[P.cfg.bgView] or "Objectives"
        height=G.inlineHUD(ui,false)
    elseif tab=="Announcements" then
        title="Announcement preview"
        status=P.cfg.separateAnnouncements and "Separate panel" or "Below objectives"
        if P.cfg.showAnnouncements~=false and P.cfg.separateAnnouncements then
            width=O.announcementWidth
            if not P.cfg.callLock then G.sampleGrip(ui,width) end
            local m={map="Arathi Basin"}
            O.previewAnnouncements(m)
            height=O.drawAnnouncements(ui,m,0,true)
        elseif P.cfg.showAnnouncements~=false then
            height=G.inlineHUD(ui,true)
        end
    else
        title="Enemy preview"
        status=P.cfg.worldFree and "Separate" or "Attached to HUD"
        if P.cfg.nearby~=false then
            if P.cfg.worldFree and not P.cfg.worldLock then G.sampleGrip(ui,width) end
            height=P.world.drawSample(ui)
        end
    end
    local left,space=X+474,W-474
    -- Sample the opaque center so the tile's corner mask doesn't stretch across the preview.
    c:card(left,120,space,502,"nav"):SetTexCoord(.25,.75,.25,.75)
    c:card(left,120,space,34,"card",-4):SetTexCoord(.25,.75,.25,.75)
    c:label(left+14,120,190,34,title,14)
    if not height then
        ui:finish()
        c:label(left+10,330,space-20,32,tab=="Announcements" and "Announcements are off" or "Nearby enemies are off",14,"sub","CENTER")
        return
    end
    -- A fitted sample is smaller than the selected in-game size.
    local requested=P.cfg.scale or 1
    local scale=math.min(requested,453/height)
    local size=scale<requested and "Fit to panel" or fmt("%.0f%%",scale*100)
    c:label(left+208,120,space-324,34,status,12,"sub","RIGHT")
    c:art("Strip",left+space-104,130,1,14,"track",-2)
    c:label(left+space-94,120,80,34,size,12,"mint","RIGHT")
    preview:ClearAllPoints()
    preview:SetScale(scale)
    preview:SetPoint("TOP",(left+space/2-dashboardWidth/2)/scale,-169/scale)
    ui:art("Strip",0,0,width,height,"bg",-7)
    preview:SetSize(width,height)
    ui:finish()
    preview:Show()
end

local function settings()
    local tab=G.settingsTab()
    local group=view.settings
    -- Keep the original 4:1 landscape proportions and fade into the tab area.
    c:card(X,14,W,94,"dark",-7)
    c:art(group.banner,X+W-376,14,376,94,"white",-6)
    c:art("MapFade",X+W-376,14,152,94,"dark",-5):SetTexCoord(1,0,0,1)
    if #group.tabs==1 then
        c:label(X+16,29,530,32,tab,20)
        c:label(X+16,62,530,26,group.note,13,"sub")
    else
        c:label(X+16,20,530,34,group.name.." settings",20)
        for i,title in ipairs(group.tabs) do
            local button=c:button(X+16+(i-1)*176,62,168,34,title,function()
                group.selected=title
                offset=0
                P.refresh()
            end,title==tab)
            button.tip=title
        end
    end
    if tab=="HUD debug" then return G.debugHUD() end
    if tab=="Voice lines" then return G.voiceLines(view.voiceMap) end
    local options={}
    local split=tab=="Gameplay HUD" or tab=="Announcements" or view.settings.name=="World PvP"
    if split then G.settingsPreview(tab) end
    if view.settings.name=="World PvP" then
        options=P.world.settings(tab)
    elseif tab=="Gameplay HUD" then
        options={
            {"Gear","HUD position","Unpin to show the drag bar.",P.cfg.lock and "Pinned" or "Unpinned",function() P.cfg.lock=not P.cfg.lock end},
            {"Overview","Gameplay panel","Show or hide your compact PvP summary.",P.cfg.hidden and "Hidden" or "Visible",function() run("hud") end},
            {"Ranks","Battleground reputation","Show reputation above the timer and honor.",P.cfg.showReputation and "On" or "Off",function() P.cfg.showReputation=not P.cfg.showReputation end},
            {"Settings","Panel size","Click to switch between 80%, 100% and 120%.",fmt("%.0f%%",(P.cfg.scale or 1)*100),function()
                local n=P.cfg.scale or 1; P.cfg.scale=n==1 and 1.2 or n==1.2 and .8 or 1; P.place() end},
            {"Maps","Reset position","Reset the HUD and announcement panel.","Reset",function() P.cfg.x,P.cfg.callX,P.cfg.callY=nil,nil,nil; P.place() end},
            {"Battle","Practice view","Try a battle without saving results.",P.preview and "End preview" or "Preview",function()
                if P.preview then endPreview() else run("test ab"); P.window:Hide() end end},
            {"Scoreboard","Battleground view","Choose the starting layout.",viewNames[P.cfg.bgView] or "Objectives",function()
                P.cfg.bgView=nextView(P.cfg.bgView)
                if P.d.live or P.preview then P.view=P.cfg.bgView end
            end},
        }
    elseif tab=="Announcements" then
        options={
            {"Call","Announcements","Show player calls and game updates for 5 seconds.",P.cfg.showAnnouncements==false and "Off" or "On",function()
                P.cfg.showAnnouncements=P.cfg.showAnnouncements==false
                local m=P.preview
                if m and m.sampleCalls then
                    m.debugAnnouncements=false
                    if P.cfg.showAnnouncements then O.previewAnnouncements(m) end
                end
            end},
            {"Overview","Announcement placement","Drag the separate panel by its dotted grip.",P.cfg.separateAnnouncements and "Separate panel" or "Below objectives",function()
                P.cfg.separateAnnouncements=not P.cfg.separateAnnouncements
            end},
            {"Gear","Announcement position",
                P.cfg.separateAnnouncements and "Unpin to show the separate panel’s drag bar." or "Choose Separate panel to enable pinning.",
                P.cfg.separateAnnouncements and (P.cfg.callLock and "Pinned" or "Unpinned") or "Disabled",
                P.cfg.separateAnnouncements and function() P.cfg.callLock=not P.cfg.callLock end},
        }
    elseif tab=="Activity & export" then
        options={
            {"History","Match export","Copy your match history into a spreadsheet.","Export CSV",function() run("export") end},
            {"Clock","Start a new session","Reset the session counters. Your saved matches are safe.","Start",function() run("session") end},
        }
        for _,e in ipairs(P.unavailable) do options[#options+1]={"Field","Unavailable game event",e,"Diagnostic"} end
    elseif tab=="Voice audio" then
        G.voiceControls()
        options={
            {"Call","Player announcements","Play alerts for player calls in battleground chat.",P.cfg.playerVoice and "On" or "Off",function() P.cfg.playerVoice=not P.cfg.playerVoice end},
            {"Maps","Game objective updates","Announce assaults, captures, defenses and flag updates.",P.cfg.gameVoice and "On" or "Off",function() P.cfg.gameVoice=not P.cfg.gameVoice end},
            {"Call","Announcement sound","Mute or unmute all battleground alerts. Also available on the HUD.",P.announcementsMuted() and "Off" or "On",P.toggleAnnouncementAudio},
            {"Call","Ping only","Replace speech with a short ping for both enabled categories.",P.cfg.pingOnly and "On" or "Off",function() P.cfg.pingOnly=not P.cfg.pingOnly end},
            {"Players","Voice",P.cfg.pingOnly and "Choose the voice for voice line previews." or "Choose the English voice for both categories.",P.cfg.femaleVoice and "Female" or "Male",function() P.cfg.femaleVoice=not P.cfg.femaleVoice end},
            {"Call","Play sample",P.cfg.pingOnly and "Preview the announcement ping." or "Play a sample call for Stables.","Play",P.playVoiceSample},
        }
    elseif tab=="Gear preferences" then
        for _,v in ipairs({{"showGain","Item upgrades","Show item-level gains over equipped gear."},{"showShort","Currency shortages","Display missing honor and marks."},{"remember","Remember filters","Save Gear filters for each character."}}) do
            local key=v[1]
            options[#options+1]={"Gear",v[2],v[3],P.cfg[key]==false and "Off" or "On",function() P.cfg[key]=P.cfg[key]==false end}
        end
    end
    list(#options,120,split and 71 or 55,1,function(i,y)
        local o=options[i]
        local action=o[5] and function() o[5](); P.refresh(); P.render() end
        local toggle=o[4]=="On" or o[4]=="Off"
        local tint=action and o[4]~="Off" and "mint" or "dim"
        local width=W
        if split then
            width=462
            c:card(X,y,width,65)
            c:badge(o[1],X+9,y+13,38,tint)
            c:label(X+58,y+10,width-(o[6] and 260 or toggle and 166 or 224),21,o[2],14)
            c:label(X+58,y+33,width-70,20,o[3],12,"sub")
            if not toggle then c:label(X+width-165,y+10,149,21,o[4],14,tint,"RIGHT") end
            if action and not o[6] then c:hit(X,y,width,65,action) end
        else
            entry(y,o[1],o[2],o[3],toggle and "" or o[4],tint,action)
        end
        if toggle then
            local on=o[4]=="On"
            local x,top=X+width-56,y+(split and 11 or 15)
            c:label(x-42,top,34,19,o[4],13,on and "mint" or "sub","RIGHT")
            c:card(x,top,38,19,on and "mint" or "track",-3)
            c:card(x+(on and 22 or 3),top+3,13,13,on and "bg" or "sub",-2)
        end
        if o[6] then
            c:hit(X,y,width-200,65,action)
            c:button(X+width-194,y+4,84,28,"Play",function() P.world.play(o[6]) end)
            c:hit(X+width-106,y,106,65,action)
        end
    end,nil,split and 622 or nil)
end
-- Field of Honor, quest IDs 96912–96921. Wowhead's Forever PvP overview
-- lists objectives and rank rewards through week 8. Prefer live counts.
G.weeks={
    {"Win 10 duels",500},
    {"Complete 3 Warsong Gulch battles",500},
    {"Kill 25 enemy players in Warsong Gulch",500},
    {"Complete 3 Arathi Basin battles",750},
    {"Kill 25 enemy players in Arathi Basin",750},
    {"Complete 3 Darkspear Islands battles",750},
    {"Kill 25 enemy players on Darkspear Islands",750},
    {"Kill 25 players in the Gurubashi Arena battle ring",1000},
    {"Alterac Valley"},
    {"Gadgetzan"},
}

function G.questStatus(id)
    if profile then return "Log in to check","dim" end
    local q=C_QuestLog or {}
    local done=read(q.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted,id)
    if done then return "Completed","mint",nil,true end
    local index=read(q.GetLogIndexForQuestID or GetQuestLogIndexByID,id)
    if read(q.IsOnQuest,id) or index and index>0 then
        local objectives=read(q.GetQuestObjectives,id)
        local objective=objectives and objectives[1]
        local description=objective and objective.text
        if read(q.ReadyForTurnIn,id) or read(q.IsComplete,id) then
            return "Ready to turn in","mint",description
        end
        if objective and objective.numRequired and objective.numRequired>0 and objective.numFulfilled then
            return fmt("%d / %d",objective.numFulfilled,objective.numRequired),"text",description
        end
        if index and index>0 and not description then
            local text,_,finished=read(GetQuestLogLeaderBoard,1,index)
            if finished and read(GetNumQuestLeaderBoards,index)==1 then
                return "Ready to turn in","mint",text
            end
            return "In progress","text",text
        end
        return "In progress","text",description
    end
    if done==nil then return "Unknown","dim" end
    return "Not in log","sub"
end

function G.openQuestMap()
    local mapID=1446 -- Classic Tanaris
    read(OpenWorldMap,mapID)
    local map=WorldMapFrame
    if map and map.SetMapID then
        if not map:IsShown() then read(ShowUIPanel,map) end
        read(map.SetMapID,map,mapID)
        local scroll=map.ScrollContainer
        local canvas=scroll and read(scroll.GetCanvas,scroll)
        if canvas and map:IsShown() and read(map.GetMapID,map)==mapID then
            if not G.questPin then
                local anchor=CreateFrame("Frame",nil,canvas)
                anchor:SetSize(1,1)
                G.questAnchor=anchor
                local pin=CreateFrame("Frame",nil,anchor)
                pin:SetPoint("CENTER",anchor,"CENTER")
                G.questPin=pin
                pin:SetSize(26,26)
                pin:SetFrameLevel(canvas:GetFrameLevel()+50)
                local icon=pin:CreateTexture(nil,"OVERLAY")
                icon:SetAllPoints()
                icon:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
                local name=pin:CreateFontString(nil,"OVERLAY","GameFontNormal")
                name:SetPoint("TOP",pin,"BOTTOM",0,-2)
                name:SetText("Wizzik Dustfizz")
                pin:SetScript("OnUpdate",function(self)
                    if map:GetMapID()~=mapID then self:Hide(); return end
                    local scale=canvas:GetEffectiveScale()
                    if scale~=self.lastScale then
                        self:SetScale(UIParent:GetEffectiveScale()/scale)
                        self.lastScale=scale
                    end
                end)
                map:HookScript("OnHide",function() pin:Hide() end)
            end
            G.questAnchor:ClearAllPoints()
            G.questAnchor:SetPoint("CENTER",canvas,"TOPLEFT",canvas:GetWidth()*.518,-canvas:GetHeight()*.272)
            G.questPin:Show()
            P.window:Hide()
            return
        end
    end
    print("Forever PvP • Wizzik Dustfizz — Gadgetzan, Tanaris (51.8, 27.2)")
end

function G.questPage()
    local completed,unknown=0,false
    c:label(X,12,550,32,"PvP Quests   •   Field of Honor",20,"text")
    c:card(X,52,W,72)
    c:label(X+16,59,700,25,"Wizzik Dustfizz   •   Gadgetzan, Tanaris (51.8, 27.2)",15,"text")
    c:label(X+16,85,730,26,"At level 60, talk to Wizzik to accept and turn in quests. Missed weeks stay available.",13,"sub")
    c:button(X+W-166,71,150,34,"Show on map",G.openQuestMap,true)
    local function row(y,week,objective,status,color,reward,size)
        c:label(X+16,y,80,38,week,size,color)
        c:label(X+105,y,500,38,objective,size,color)
        c:label(X+624,y,166,38,status,size,color)
        c:label(X+W-142,y,126,38,reward,size,color,"RIGHT")
    end
    row(130,"WEEK","OBJECTIVE","PROGRESS","dim","RANK POINTS",12)
    for i,week in ipairs(G.weeks) do
        local status,color,description,done=G.questStatus(96911+i)
        if done then completed=completed+1 end
        if status=="Unknown" then unknown=true end
        local y=169+(i-1)*41
        c:card(X,y,W,38,i%2==1 and "card" or "raised")
        row(y,tostring(i),description or week[1],status,color,week[2] and "+"..week[2] or "—",14)
        if description then c:hit(X,y,W,38,nil,description) end
    end
    c:label(X+W-320,12,320,32,profile and "Log in to check progress" or unknown and "Progress unavailable" or completed.." / "..#G.weeks.." completed",16,"mint","RIGHT")
    c:label(X,586,W,26,"New quests unlock weekly. “Not in log” includes weeks that may still be locked.   —   Reward unconfirmed.",13,"sub")
end

local renderers={overview,mapView,history,detail,players,worldPage,logs,false,G.questPage,false,settings}
local nav={}
P.nav=nav
-- Historical pages are driven by their data. Live equipment and
-- reputation pages retain their periodic refresh.
local displayed,preview
local function source()
    if gear then return A.detailRevision or 0 end
    if page==1 or page==2 or page==3 then return A.summary(period,profile) end
    if page==4 then return A.detailRevision or 0 end
    if page==6 then return P.world.revision end
    if page==5 then
        local s=A.summary(period,profile)
        return A.players(mapFilter and (s.byMap[mapFilter] or A.empty) or s)
    end
    if page==7 then return A.log(period,profile) end
    if page==11 then return P.cfg.hidden end
end
-- Keep the menu separate from the page canvas so an automatic dashboard
-- refresh cannot replace a row under the cursor.
function G.dropdownPanel(ui,x,y,w,h,fill)
    ui:art("Strip",x,y,w,h,"track",-6):SetTexCoord(.25,.75,.25,.75)
    ui:art("Strip",x+1,y+1,w-2,h-2,fill or "nav",-5):SetTexCoord(.25,.75,.25,.75)
end
local function openDropdown(key,buttonKey,left,width,count,top)
    local f=P.window
    local menu=f[key]
    if not menu then
        menu=CreateFrame("Frame",nil,f)
        f[key]=menu
        menu:Hide()
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetSize(width,8+count*32)
        menu:EnableMouse(true)
        menu.ui=UI.canvas(menu,true)
        menu.submenu=false
        menu:SetScript("OnEvent",function(self)
            if self.submenu and self.submenu:IsShown() and self.submenu:IsMouseOver() then return end
            if not self:IsMouseOver() and not f[buttonKey]:IsMouseOver() then self:Hide() end
        end)
        menu:SetScript("OnShow",function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
        menu:SetScript("OnHide",function(self)
            if self.submenu then self.submenu:Hide() end
            self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        end)
    elseif menu:IsShown() then
        menu:Hide()
        return
    end
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT",X+left,-profileHeight-(top or 50))
    return menu
end
local function toggleClass()
    if not gear then return end
    local f=P.window
    if f.slotMenu then f.slotMenu:Hide() end
    if f.characterMenu then f.characterMenu:Hide() end
    local menu=openDropdown("classMenu","classButton",200,180,#classes+1,14)
    if not menu then return end
    local current=classIndex[selectedClass()] or 0
    local sub=menu.submenu
    if not sub then
        sub=CreateFrame("Frame",nil,menu)
        sub:EnableMouse(true)
        sub.ui=UI.canvas(sub,true)
        menu.submenu=sub
    end
    sub:Hide()
    local function selectClass(i,spec)
        sub:Hide()
        menu:Hide()
        if not gear then return end
        gear.classIndex,gear.spec=i,spec
        offset=0
        P.refresh()
    end
    -- Keep the two frames touching so the pointer can cross without
    -- leaving the hovered class. Hovering never changes the active filter.
    local function previewSpecs(i,y)
        local choices=G.specs[classes[i]]
        if not choices then sub:Hide(); return end
        local ui=sub.ui
        local height=8+32*#choices
        sub:ClearAllPoints()
        sub:SetPoint("TOPLEFT",179,4-y)
        sub:SetSize(174,height)
        ui:begin()
        G.dropdownPanel(ui,0,0,174,height)
        for j,spec in ipairs(choices) do
            local top=4+(j-1)*32
            local active=current==i and gear.spec==spec
            if active then
                ui:card(4,top,166,32,"active")
                ui:icon("Check",145,top+9,14,"mint")
            end
            ui:label(14,top,128,32,spec,13,active and "mint" or "text")
            ui:hit(4,top,166,32,function() selectClass(i,spec) end)
        end
        ui:finish()
        sub:Show()
    end
    local ui=menu.ui
    ui:begin()
    menu:SetSize(180,36+(#classes+1)*32)
    G.dropdownPanel(ui,0,0,180,36+(#classes+1)*32)
    ui:label(16,4,150,28,"CLASS  •  ALL SPECS",11,"dim")
    for i=0,#classes do
        local y=32+i*32
        if current==i then
            ui:card(4,y,172,32,"active")
            ui:icon("Check",131,y+9,14,"mint")
        end
        if G.specs[classes[i]] then ui:icon("Right",155,y+9,14,"sub") end
        ui:label(14,y,114,32,classNames[i] or "All classes",13,classColors[i] or "text")
        local row=ui:hit(4,y,175,32,function() selectClass(i,nil) end)
        row:SetScript("OnEnter",function() previewSpecs(i,y) end)
    end
    ui:finish()
    menu:Show()
end
local function togglePeriod()
    if P.window.characterMenu then P.window.characterMenu:Hide() end
    local overview=page==1 and not gear
    local menu=openDropdown("periodMenu","periodButton",overview and W-161 or railX-X,145,#periods,overview and 72 or 76)
    if not menu then return end
    local ui=menu.ui
    ui:begin()
    local height=8+#periods*32
    G.dropdownPanel(ui,0,0,145,height)
    for i,name in ipairs(periods) do
        local y=4+(i-1)*32
        if i==period then
            ui:card(4,y,137,32,"active")
            ui:icon("Check",117,y+9,14,"mint")
        end
        ui:label(14,y,99,32,name,13,i==period and "mint" or "text")
        ui:hit(4,y,137,32,function()
            menu:Hide()
            if period~=i then period=i; offset=0; P.refresh() end
        end)
    end
    ui:finish()
    menu:Show()
end
function G.sidebar(f)
    f.sourceRail:Show()
    c:art("Strip",sidebarWidth+231,0,1,642,"track")
    local y=4
    local function heading(title,icon)
        G.sidebarHeading(y,title,icon)
        y=y+36
    end
    local function options(title,labels,key,icon,icons)
        heading(title,icon)
        for i,label in ipairs(labels) do
            menuRow(railX,y,204,label,view[key]==i,function()
                if key=="world" then P.world.edit,P.world.filter=nil,nil end
                view[key]=i
                offset=0
                P.refresh()
            end,nil,icons[i])
            y=y+32
        end
    end
    if page==4 then
        options("Team",{"Both teams","Alliance","Horde"},"team","Players",{"Characters","Gear","Battle"})
        heading("Recent battles","History")
        local data=character().matches
        for i=#data,math.max(1,#data-11),-1 do
            local m=data[i]
            menuRow(railX,y,204,m.map.."   •   "..m.result,m==(selected or data[#data]),function()
                selected=m
                offset=0
                P.refresh()
            end,stamp(m.ended).."   •   "..m.map)
            y=y+32
        end
        return
    end
    if page==6 then
        options("World PvP",{"Encounters","Kill on Sight"},"world","Battle",{"Field","Graveyard"})
        return
    end
    heading("Time range","Clock")
    G.dropdownPanel(c,railX,y,204,32,"raised")
    c:label(railX+12,y,160,32,periods[period],13)
    c:icon("Right",railX+181,y+9,14,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
    f.periodButton=c:hit(railX,y,204,32,togglePeriod)
    y=y+44
    if page==7 then
        view.kinds={"All events","Death","Honor","Duel","Duel result"}
        options("Event type",view.kinds,"event","Ledger",{"Field","Graveyard","Honor","Battle","Scoreboard"})
        heading("Recent zones","Camp")
        local data,seen=character().log,{}
        local function zone(name)
            menuRow(railX,y,204,name or "All zones",name==view.zone,function()
                view.zone=name
                offset=0
                P.refresh()
            end)
            y=y+32
        end
        zone(nil)
        for i=1,A.log(period,profile).n do
            local name=data[#data-i+1].zone
            if name and not seen[name] then zone(name); seen[name]=true end
            if y>610 then break end
        end
        return
    end
    heading("Battlegrounds","Maps")
    menuRow(railX,y,204,"All battlegrounds",not gear and not mapFilter,function()
        mapFilter=nil
        if gear then show(gear.tab==2 and 3 or 2) else offset=0; P.refresh() end
    end,nil,"Battle")
    y=y+32
    local s=A.summary(period,profile)
    local names={}
    for _,name in ipairs(A.maps(s)) do names[scenic(name)]=name end
    for _,scene in ipairs(markOrder) do
        local map=names[scene] or mapNames[scene]
        local active=gear and gear.scene==scene or not gear and mapFilter==map
        c:art(scene,railX,y,204,34,"white",-5,active and .86 or .55)
        if active then c:art("Strip",railX,y,3,34,"mint") end
        c:label(railX+12,y,178,34,map,13,active and "mint" or "text","LEFT",true)
        c:hit(railX,y,204,34,function()
            offset=0
            if page<=3 then
                local tab=page==3 and 2 or gear and gear.tab or 1
                if page==3 then page=2; mapFilter=nil end
                gear={detail=true,tab=tab,scene=scene,map=map,back=0}
            else mapFilter=map end
            P.refresh()
        end,map)
        y=y+35
    end
    y=y+8
    if page==3 or gear and gear.tab==2 then options("Result",{"All results","Victories","Defeats"},"result","Scoreboard",{"History","Ranks","Close"})
    elseif page==5 then options("Relationship",{"Everyone","Allies","Opponents"},"relation","Players",{"Characters","Gear","Battle"}) end
end

local function portrait(ui,x,y,d,size)
    local atlas=d.race and (d.sex==2 or d.sex==3) and "raceicon-"..d.race:lower().."-"..(d.sex==3 and "female" or "male")
    if atlas and read(C_Texture and C_Texture.GetAtlasInfo,atlas) then
        local t=ui:art("Characters",x,y,size,size,"white")
        t:SetAtlas(atlas,false)
    else ui:icon("Characters",x+size/8,y+size/8,size*.75,d.team==1 and "blue" or d.team==0 and "red" or "sub") end
end
local selectorY,selectorHeight=70,56
local function toggleCharacters()
    local f=P.window
    if f.classMenu then f.classMenu:Hide() end
    if f.slotMenu then f.slotMenu:Hide() end
    if f.periodMenu then f.periodMenu:Hide() end
    local menu=f.characterMenu
    if menu and menu:IsShown() then menu:Hide(); return end
    if not menu then
        menu=CreateFrame("Frame",nil,f)
        f.characterMenu=menu
        menu:Hide()
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:EnableMouse(true)
        menu:EnableMouseWheel(true)
        menu.ui=UI.canvas(menu,true)
        menu:SetScript("OnEvent",function(self)
            if not self:IsMouseOver() and not f.characterButton:IsMouseOver() then self:Hide() end
        end)
        menu:SetScript("OnShow",function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
        menu:SetScript("OnHide",function(self) self:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
    end
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT",10,-selectorY-selectorHeight-6)
    local keys={}
    for key in pairs(P.db.characters) do keys[#keys+1]=key end
    table.sort(keys,function(a,b)
        return displayName(P.db.characters[a],a)<displayName(P.db.characters[b],b)
    end)
    local rows={}
    for _,group in ipairs({{1,"Alliance","blue"},{0,"Horde","red"},{nil,"Unknown faction","sub"}}) do
        local header=false
        for _,key in ipairs(keys) do
            local d=P.db.characters[key]
            if d.team==group[1] then
                if not header then rows[#rows+1]={title=group[2],color=group[3]}; header=true end
                rows[#rows+1]={d=d,key=key,group=group[2]}
            end
        end
    end
    local start,limit,rowHeight=1,13,40
    local function draw()
        local ui=menu.ui
        ui:begin()
        local more=#rows>limit
        local height=8+math.min(#rows,limit)*rowHeight+(more and 22 or 0)
        menu:SetSize(260,height)
        G.dropdownPanel(ui,0,0,260,height)
        for i=start,math.min(#rows,start+limit-1) do
            local row=rows[i]
            local y=4+(i-start)*rowHeight
            local d=row.d
            if d then
                if d==character() then
                    ui:card(4,y,252,rowHeight,"active")
                    ui:icon("Check",232,y+13,14,"mint")
                end
                portrait(ui,12,y+6,d,28)
                ui:label(50,y,174,rowHeight,displayName(d,row.key),13,classColors[classIndex[d.classToken]] or "text")
                ui:hit(4,y,252,rowHeight,function()
                    menu:Hide()
                    if d==character() then return end
                    profile,profileKey=nil,nil
                    if d~=P.d then profile,profileKey=d,row.key end
                    selected,mapFilter=nil,nil
                    local state
                    if gear and gear.scope=="favorites" then
                        state={scope="favorites"}
                    elseif gear and gear.detail then
                        state={detail=true,scene=gear.scene,map=gear.map,tab=gear.tab,back=0}
                    end
                    view.zone=nil
                    show(page==4 and 3 or page,state)
                end,row.group.." • "..displayName(d,row.key).."|n"..(d==P.d and "Currently playing" or "Saved character data"))
            else ui:label(14,y,225,rowHeight,row.title,12,row.color) end
        end
        if more then ui:label(12,height-24,235,21,"Scroll for more",11,"sub","CENTER") end
        ui:finish()
    end
    menu:SetScript("OnMouseWheel",function(_,delta)
        start=math.max(1,math.min(#rows-limit+1,start-delta)); draw()
    end)
    draw()
    menu:Show()
end
function G.availability(y)
    for i,v in ipairs({{"afford","Affordable"},{"unlocked","Unlocked"}}) do
        local key,title=v[1],v[2]
        local x,top=railX+13,y+(i-1)*29
        c:art("Strip",x,top+7,16,16,gear[key] and "mint" or "dim",1)
        if gear[key] then c:art("Check",x-2,top+5,20,20,"bg",2)
        else c:art("Strip",x+1,top+8,14,14,"nav",2) end
        c:label(x+24,top,157,27,title,12,"sub")
        c:hit(x-3,top,190,27,function() choose(key,not gear[key]) end,title)
    end
end
function G.toggleSlots()
    if not gear then return end
    local f=P.window
    if f.classMenu then f.classMenu:Hide() end
    local menu=openDropdown("slotMenu","slotButton",200,199,#slots,68)
    if not menu then return end
    local ui=menu.ui
    ui:begin()
    G.dropdownPanel(ui,0,0,199,8+#slots*32)
    for i,t in ipairs(slots) do
        local y=4+(i-1)*32
        if i==(gear.slot or 1) then ui:card(4,y,191,32,"active") end
        ui:label(14,y,171,32,t,13,i==(gear.slot or 1) and "mint" or "text")
        ui:hit(4,y,191,32,function()
            menu:Hide()
            if gear then
                gear.slot=i
                offset=0
                P.refresh()
            end
        end)
    end
    ui:finish()
    menu:Show()
end
G.filterKeys={"classIndex","spec","slot","afford","unlocked"}
function G.render(f)
    if gear.detail then
        c:button(X+W-151,14,151,32,"Back to "..pages[page],function()
            if f.classMenu then f.classMenu:Hide() end
            offset,gear=gear.back,nil
            P.refresh()
        end)
        return mapDetail()
    end
    if P.cfg.remember~=false then
        local d=character()
        d.gearFilters=d.gearFilters or {}
        if not gear.initialized then
            d.gearFilters.query=nil
            for _,key in ipairs(G.filterKeys) do gear[key]=d.gearFilters[key] end
            gear.initialized=true
        else
            for _,key in ipairs(G.filterKeys) do d.gearFilters[key]=gear[key] end
        end
    end
    local d=character()
    local book=P.rewards.browser(d.team or P.team,reputationIDs,markIDs,markOrder)
    local k=classIndex[selectedClass()]
    G.dropdownPanel(c,railX,14,204,44,"raised")
    c:label(railX+12,14,160,k and 21 or 44,classNames[k] or "All classes",13,classColors[k] or "text")
    if k then c:label(railX+12,36,160,19,gear.spec or "All specs",12,"sub") end
    c:icon("Right",railX+181,29,14,"sub")
    f.classButton=c:hit(railX,14,204,44,toggleClass,"Filter by class or specialization")
    browse(book)
end

local function profileHeader(f)
    local ui,d,r=f.profileUI,character(),profile or P
    local name=displayName(d,profileKey or P.key)
    ui:begin()
    local sky=factionSky[d.team]
    local art=ui:art(sky or "Citadel",sidebarWidth,0,dashboardWidth-sidebarWidth,71,"white",-7)
    if sky then art:SetTexCoord(0,1,.28,.70) end
    ui:art("Strip",sidebarWidth,0,dashboardWidth-sidebarWidth,71,"bg",-6,sky and .68 or .38)
    for _,x in ipairs({sidebarWidth+378,sidebarWidth+680,dashboardWidth-48}) do
        ui:art("Strip",x,14,1,44,"track",-3)
    end
    ui:icon("Close",dashboardWidth-33,15,18,"sub")
    f.closeButton=ui:hit(dashboardWidth-41,7,34,34,function() f:Hide() end,"Close")
    ui:art("Strip",sidebarWidth,71,dashboardWidth-sidebarWidth,1,"track")
    ui:art("Strip",sidebarWidth-1,0,1,72,"track")
    ui:icon("Battle",23,20,26,"mint")
    ui:label(59,14,123,38,"Forever PvP",17)
    local y=selectorY
    G.dropdownPanel(ui,10,y,navWidth,selectorHeight,"card")
    portrait(ui,18,y+10,d,36)
    local title=ui:label(62,y+10,navWidth-60,18,name,13,classColors[classIndex[d.classToken]] or "text")
    for size=12,11,-1 do
        if not title:IsTruncated() then break end
        local font=title:GetFont()
        title:SetFont(font,size,"")
    end
    ui:label(62,y+28,navWidth-60,16,profile and "Offline • saved" or "Playing now",11,profile and "sub" or "mint")
    f.characterButton=ui:hit(10,y,navWidth,selectorHeight,toggleCharacters,name.."|nSelect character"..(profile and "|nLive tracking stays on "..P.d.displayName or ""))
    ui:label(sidebarWidth+24,11,170,24,"Rank "..val(r.rank),16)
    local tip,remaining=rankProgress(ui,sidebarWidth+24,39,330,r)
    if remaining and remaining>0 then
        local rate=A.summary(5,profile).rpHour
        if rate and rate>0 then
            local minutes=math.ceil(60*remaining/rate)
            tip=tip..fmt("|nEstimated battle time   %dh %02dm",math.floor(minutes/60),minutes%60)
                .."|nBased on "..digits(rate).." rank points/hour across recorded battles. Excludes queues."
        end
    end
    f.rankInfo=ui:hit(sidebarWidth+21,4,336,62,nil,tip)
    for i,v in ipairs({{"Honor","Honor",d.honor,"gold"},{"Ranks","Rank points",d.rp,"mint"}}) do
        local x=sidebarWidth+406+(i-1)*144
        ui:icon(v[1],x,14,13,v[4])
        ui:label(x+17,10,70,21,v[2],11,"sub")
        ui:label(x,32,85,27,digits(v[3]),16,v[4])
    end
    for i,scene in ipairs(markOrder) do
        local x=sidebarWidth+700+(i-1)%2*122
        local y=10+math.floor((i-1)/2)*30
        ui:item(x,y,21,markIDs[scene],nil,false,true)
        ui:label(x+27,y,48,21,digits(balance(scene)),13,"text","LEFT",true)
        ui:hit(x+22,y,88,21,nil,mapNames[scene].." marks")
    end
    ui:finish()
    f.headerAt=time()
end

function P.refresh()
    if page~=6 or gear or (P.world.edit and P.world.edit.owner~=character()) then
        P.world.edit,P.world.filter=nil,nil
    end
    if page~=6 or gear or view.world~=2 or P.world.edit then P.world.search:Hide() end
    if P.window.voiceSlider then P.window.voiceSlider:Hide() end
    if P.window.hudSample then P.window.hudSample:Hide() end
    displayed,preview=source(),P.preview
    P.last=time()
    P.metrics.pages=P.metrics.pages+1
    local f=P.window
    local placementTab=page==11 and not gear and G.settingsTab()
    f.placingCalls=placementTab=="Announcements"
    local placingEnemies=placementTab=="Enemy panel"
    if placingEnemies or f.placingEnemies then
        f.placingEnemies=placingEnemies
        P.world.draw()
    end
    detachedAnnouncements()
    local debugging=page==11 and G.settingsTab()=="HUD debug" and P.preview~=nil
    if f.debugging~=debugging then
        f.debugging=debugging
        f:SetFrameStrata(debugging and "LOW" or "DIALOG")
    end
    capacity=nil
    profileHeader(f)
    c:begin()
    f.sourceRail:Hide()
    c:art("Strip",sidebarWidth-1,0,1,642,"track")
    local function heading(y,title)
        c:label(22,y-26,84,20,title,11,"dim")
        c:art("Strip",108,y-16,sidebarWidth-130,1,"track")
    end
    local function navigation(index,y,name,icon,active,action,tip)
        if active then G.selection(10,y,navWidth,36) end
        c:icon(icon,24,y+9,18,active and "mint" or "sub")
        c:label(54,y,navWidth-48,36,name,14,active and "text" or "sub")
        nav[index]=c:hit(10,y,navWidth,36,action,tip)
    end
    heading(98,"PvP")
    for row,i in ipairs({1,2,5,6,7,8,9}) do
        local icon=i==6 and "Battle" or i==7 and "Field" or i==9 and "Ledger" or pages[i]
        local active=page==i or i==2 and (page==3 or page==4)
        navigation(i,98+(row-1)*36,pages[i],icon,active,function() show(i) end,hints[i]~="" and hints[i] or nil)
    end
    heading(376,"SETTINGS")
    for i,group in ipairs(G.settingsGroups) do
        navigation(10+i,376+(i-1)*40,group.name,group.icon,page==11 and view.settings==group,function()
            view.settings=group
            show(11)
        end,group.name)
    end

    X,W=sidebarWidth+248,720
    if not gear and page==1 then
        X,W=sidebarWidth+24,944
        local x=X+W-161
        G.dropdownPanel(c,x,34,145,32,"raised")
        c:label(x+12,34,100,32,periods[period],13)
        c:icon("Right",x+118,43,14,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
        f.periodButton=c:hit(x,34,145,32,togglePeriod)
    elseif gear and not gear.detail or not gear and (page==11 or page==9) then
        X,W=sidebarWidth+24,944
    else
        G.sidebar(f)
    end
    if gear then
        G.render(f)
        if not capacity and f.rowSlider then f.rowSlider:Hide() end
        c:finish()
        return
    end
    renderers[page]()
    if not capacity and f.rowSlider then f.rowSlider:Hide() end
    c:finish()
end
function P.render()
    if P.d.live and not P.minimap:IsShown() then P.minimap:Show() end
    if P.minimap.dimmed~=(not not P.uiHidden) then
        P.minimap.dimmed=not not P.uiHidden
        P.minimap:SetAlpha(P.uiHidden and .65 or 1)
    end
    hud()
    P.world.draw()
    refreshTeams()
    if not P.window:IsShown() then return end
    local periodic=gear or page==1 or page==8 or page==9
    if preview~=P.preview or displayed~=source() or periodic and time()-P.last>=4 then P.refresh()
    elseif time()-(P.window.headerAt or 0)>=4 then profileHeader(P.window) end
end
function P.place()
    local calls=P.announcementPanel
    calls:ClearAllPoints()
    calls:SetScale(P.cfg.scale or 1)
    if P.cfg.callX then calls:SetPoint("TOP",UIParent,"CENTER",P.cfg.callX,P.cfg.callY)
    else calls:SetPoint("TOP",UIParent,"TOP",0,-36) end
    local h=P.hud
    h:ClearAllPoints()
    h:SetScale(P.cfg.scale or 1)
    if P.cfg.x then h:SetPoint("TOP",UIParent,"CENTER",P.cfg.x,P.cfg.y)
    else h:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-55,-195) end
end
toggle=function()
    if P.window:IsShown() then P.window:Hide() else show(page==4 and 3 or page) end
end
-- Temporary visibility is independent of the saved gameplay panel preference.
local function toggleUI()
    local previous=P.uiHidden
    if previous then
        P.uiHidden=nil
        if previous.window then P.window:Show(); P.refresh() end
        if previous.teams and previous.teams==P.d.live and not previous.teams.result then openTeams() end
        if previous.copy then P.copy:Show() end
    else
        P.uiHidden={window=P.window:IsShown(),teams=P.teams and P.teams:IsShown() and P.d.live,
            copy=P.copy and P.copy:IsShown()}
        P.window:Hide()
        if P.teams then P.teams:Hide() end
        if P.copy then P.copy:Hide() end
        P.world.menu:Hide()
    end
    P.render()
end
local function minimapButton()
    -- Keep the rim anchor without inheriting the minimap's visibility in battlegrounds.
    local b=CreateFrame("Button","ForeverPvPMinimapButton",UIParent)
    P.minimap=b
    b:SetSize(32,32)
    b:SetFrameStrata("HIGH")
    b:SetFrameLevel(Minimap:GetFrameLevel()+10)
    b:SetClampedToScreen(true)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local function layer(asset,size,order,r,g,blue)
        local texture=b:CreateTexture(nil,"ARTWORK",nil,order)
        texture:SetSize(size,size)
        texture:SetPoint("CENTER")
        texture:SetTexture("Interface\\AddOns\\ForeverPvP\\Media\\"..asset..".tga")
        texture:SetVertexColor(r,g,blue)
    end
    layer("WheelDisc",32,-3,.03,.05,.09)
    layer("WheelDisc",30,-2,1,.76,.32)
    layer("WheelDisc",26,-1,.06,.10,.18)
    layer("Battle",22,0,1,.90,.63)
    b:SetHighlightTexture("Interface/Minimap/UI-Minimap-ZoomButton-Highlight")
    local function place(angle)
        b:ClearAllPoints()
        b:SetPoint("CENTER",Minimap,"CENTER",math.cos(angle)*Minimap:GetWidth()/2,
            math.sin(angle)*Minimap:GetHeight()/2)
    end
    local function position()
        place(P.cfg.minimapAngle or -2.35)
    end
    b:SetScript("OnShow",position)
    position()
    b:Show()
    function P.resetMinimap()
        P.cfg.minimapAngle=nil
        position()
        b:Show()
    end
    b:SetScript("OnClick",function(_,key)
        GameTooltip:Hide()
        if key=="RightButton" then toggleUI() else toggle() end
    end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
        GameTooltip:SetText("Forever PvP")
        GameTooltip:AddLine("Left-click for journal",1,1,1)
        GameTooltip:AddLine(P.uiHidden and "Right-click to show Forever PvP" or "Right-click to hide Forever PvP",1,1,1)
        GameTooltip:AddLine("Drag to reposition")
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    b:SetScript("OnDragStart",function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate",function()
            local x,y=GetCursorPosition()
            local cx,cy=Minimap:GetCenter()
            local scale=Minimap:GetEffectiveScale()
            if cx and cy then
                P.cfg.minimapAngle=math.atan2(y/scale-cy,x/scale-cx)
                place(P.cfg.minimapAngle)
            end
        end)
    end)
    b:SetScript("OnDragStop",function(self) self:SetScript("OnUpdate",nil) end)
end
function P.setup()
    local h=panel("ForeverPvPHUD",O.hudWidth,140)
    P.hud=h
    h.ui=UI.canvas(h,true)
    local calls=panel("ForeverPvPAnnouncements",O.announcementWidth,O.announcementHeaderHeight)
    P.announcementPanel=calls
    calls.ui=UI.canvas(calls,true)
    calls:SetFrameStrata("HIGH")
    calls:Hide()
    P.place()
    h:SetScript("OnMouseUp",function(_,b)
        if b=="RightButton" then show(11) end
    end)
    local f=panel("ForeverPvPWindow",dashboardWidth,642+profileHeight)
    P.window=f
    f.hudSample=false
    f.voiceSlider=false
    f.slotMenu=false
    f.classMenu=false
    f.periodMenu=false
    f.characterMenu=false
    f:SetScript("OnHide",function()
        if f.placingEnemies then
            f.placingEnemies=false
            P.world.draw()
        end
        f.placingCalls=false
        detachedAnnouncements()
        if f.slotMenu then f.slotMenu:Hide() end
        if f.classMenu then f.classMenu:Hide() end
        if f.periodMenu then f.periodMenu:Hide() end
        if f.characterMenu then f.characterMenu:Hide() end
    end)
    local body=CreateFrame("Frame",nil,f)
    body:SetPoint("TOPLEFT",0,-profileHeight)
    body:SetSize(dashboardWidth,642)
    f.body=body
    P.world.setup(panel)
    addDragBar(h,function() return true end,"x","y","lock")
    addDragBar(calls,function() return P.cfg.separateAnnouncements end,"callX","callY","callLock")
    addDragBar(P.world.panel,function() return P.cfg.worldFree and not P.world.pinned end,"worldX","worldY","worldLock")
    f.profileUI=UI.canvas(f,true)
    c=UI.canvas(body); f.ui=c
    f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); f:Hide()
    local width,height=UIParent:GetWidth(),UIParent:GetHeight()
    if width and height then f:SetScale(math.min(1,(width-20)/dashboardWidth,(height-20)/(642+profileHeight))) end
    box(f,0,0,sidebarWidth,642+profileHeight,.063,.098,.161,1)
    f.rowSlider=false
    f.sourceRail=box(body,sidebarWidth,0,232,642,.063,.098,.161,1)
    f.sourceRail:Hide()
    table.insert(UISpecialFrames,"ForeverPvPWindow")
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,delta) if capacity then scroll(-delta) end end)
    minimapButton()
end

local function copyReport(title,out)
    if not P.copy then
        local f=panel("ForeverPvPCopy",600,310)
        f:SetPoint("CENTER"); f:SetFrameStrata("FULLSCREEN_DIALOG")
        f.heading=label(f,15,-14,500)
        button(f,540,-8,45,"X",function() f:Hide() end)
        local scroll=CreateFrame("ScrollFrame",nil,f)
        scroll:SetPoint("TOPLEFT",14,-42); scroll:SetSize(570,250)
        local edit=CreateFrame("EditBox",nil,scroll)
        edit:SetMultiLine(true); edit:SetFontObject(ChatFontNormal); edit:SetSize(560,245)
        scroll:SetScrollChild(edit)
        edit:SetScript("OnEscapePressed",function() f:Hide() end)
        P.copy=f; f.edit=edit
    end
    P.copy.heading:SetText(title)
    P.copy:Show(); P.copy.edit:SetText(table.concat(out,"\n")); P.copy.edit:SetFocus(); P.copy.edit:HighlightText()
end
local function export()
    local out={"timestamp,map,result,seconds,queue,kb,hk,deaths,damage,healing,honor,netRP"}
    for _,m in ipairs(P.d.matches) do
        local r={m.ended,'"'..m.map:gsub('"','""')..'"',m.result}
        for _,k in ipairs({"duration","wait","killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained","rp"}) do
            r[#r+1]=m[k] or ""
        end
        out[#out+1]=table.concat(r,",")
    end
    copyReport("Match CSV selected  •  Copy and paste into a file",out)
end
local function diagnostics()
    local keys={"events","widgets","pois","scores","batches","scans","rosters","renders","requests","restricted","chatFailures","chatAttempts","chatEchoes","summaries","pages"}
    local out={"minute,"..table.concat(keys,",")}
    local log=P.d.performance
    for i=#log,1,-1 do
        local row=log[i]
        local values={date("%Y-%m-%d %H:%M:%S",row.at)}
        for _,k in ipairs(keys) do values[#values+1]=row[k] or 0 end
        out[#out+1]=table.concat(values,",")
    end
    copyReport("Forever PvP 0.3.94  •  Performance per minute, newest first",out)
end
SLASH_FOREVERPVPCONTROL1="/fpvp"
SlashCmdList.FOREVERPVPCONTROL=function(input)
    local cmd,arg=input:match("^(%S*)%s*(.-)%s*$")
    if P.uiHidden and (cmd=="test" or cmd=="export" or cmd=="debug") then P.uiHidden=nil end
    if cmd=="" then toggle()
    elseif cmd=="test" then
        G.previewHUD(arg)
    elseif cmd=="live" then return endPreview()
    elseif cmd=="session" then P.startSession()
    elseif cmd=="hud" then P.cfg.hidden=not P.cfg.hidden
    elseif cmd=="minimap" then P.resetMinimap()
    elseif cmd=="settings" then show(11)
    elseif cmd=="debug" then diagnostics()
    elseif cmd=="export" then export()
    elseif cmd=="gear" then show(8)
    else print("/fpvp  •  hud, settings, test ab/wsg/av/di, live, session, gear, export, debug") end
    P.render()
end
