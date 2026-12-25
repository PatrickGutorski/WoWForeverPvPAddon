local _,P=...
local fmt,read=string.format,P.read
local L=P.layout
local I=P.interface
local function val(x) return tostring(x or "—") end
local function clock(s)
    if not s then return "—" end
    s=math.max(0,math.floor(s))
    return fmt("%02d:%02d",math.floor(s/60),s%60)
end
local function signed(x) return x and fmt("%+d",x) or "—" end
local function box(f,x,y,w,h,r,g,b,a)
    local t=f:CreateTexture(nil,"BACKGROUND")
    t:SetPoint("TOPLEFT",x,y); t:SetSize(w,h)
    if type(r)=="string" then return P.background(t,r) end
    t:SetColorTexture(r,g,b,a or 1)
    return t
end
-- Keep one native slider per scrolling region. Redraw only the visible rows while dragging.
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
local function fixedPanel(name,w,h)
    local f=CreateFrame("Frame",name,UIParent)
    f:SetSize(w,h); f:EnableMouse(true); f:SetClampedToScreen(true)
    local bg=P.background(f:CreateTexture(nil,"BACKGROUND"),"bg")
    bg:SetAllPoints()
    return f
end
local function panel(name,w,h)
    local f=fixedPanel(name,w,h)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    return f
end
local function button(f,x,y,w,title,fn)
    local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
    b:SetSize(w,23); b:SetPoint("TOPLEFT",x,y); b:SetText(title); b:SetScript("OnClick",fn)
    return b
end
local A=P.analytics
local function record(s) return fmt("%dW   %dL    %s",s.w,s.l,s.rate) end
local statColors=P.UI.statColors
local function statText(key,value)
    if value==nil or value=="—" then return "—" end
    return "|cff"..statColors[key]..value.."|r"
end
local function combat(m)
    return "KB "..statText("killingBlows",m.killingBlows).."    HK "..statText("honorableKills",m.honorableKills)
        .."    D "..statText("deaths",m.deaths or m.observedDeaths)
end
local function advice(map)
    local l=map:lower()
    if l:find("warsong") then return "Bring their flag home while yours is safe","Flags" end
    if l:find("arathi") then return "Hold bases to earn resources over time","Bases" end
    if l:find("alterac") then return "Defend towers and capture graveyards","Towers / graveyards" end
    return "Follow your team and watch the map","Objectives"
end
local UI=P.UI
local style=UI.hud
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
local function matchStats(c,y,m,value,small)
    local width,gap=c.panelWidth-2*style.inset,style.gap
    local cardHeight=42
    local half=(width-gap)/2
    local right=style.inset+half+gap
    local color=resultColor(m.result)
    c:card(style.inset,y,half,style.header,"card")
    c:art("Tile",style.inset,y,2,style.header,color,-2)
    c:label(style.inset+10,y,56,style.header,"Result",style.body,"sub")
    c:label(style.inset+66,y,half-76,style.header,m.result,style.value,color,"RIGHT")
    c:card(right,y,half,style.header,"card")
    c:icon("Clock",right+9,y+8,12,"sub")
    c:label(right+26,y,54,style.header,"Duration",style.body,"sub")
    c:label(right+80,y,half-88,style.header,clock(m.duration),style.value,"text","RIGHT")
    y=y+style.header
    if small then return y end

    y=y+gap
    local third=width/3
    c:card(style.inset,y,width,cardHeight,"card")
    local function stat(i,label,count,tint)
        local x=style.inset+i*third
        if i>0 then c:art("Tile",x,y+7,1,style.header,"track",-2) end
        c:label(x,y+1,third,22,count,style.score,tint,"CENTER")
        c:label(x,y+23,third,17,label,style.detail,"sub","CENTER")
    end
    stat(0,"Final blows",value(m.killingBlows,"killingBlows"),statColors.killingBlows)
    stat(1,"Honor kills",value(m.honorableKills,"honorableKills"),statColors.honorableKills)
    stat(2,"Deaths",value(m.deaths,"deaths"),statColors.deaths)
    c:hit(style.inset+third,y,third,cardHeight,nil,"Honorable kills include shared credit.")

    y=y+cardHeight+gap
    local function total(x,icon,label,key)
        local tint=statColors[key]
        local center=x+half/2
        local amount=value(m[key],key)
        c:card(x,y,half,cardHeight,"card")
        c:art("Strip",x,y,half,cardHeight,tint,-4,.055)
        c:label(x+4,y+1,half-8,22,digits(amount),style.score,amount and tint or "dim","CENTER")
        c:icon(icon,center-32,y+25,12,tint)
        c:label(center-15,y+23,half/2+11,17,label,style.detail,"sub")
    end
    total(style.inset,"Battle","Damage","damageDone")
    total(right,"Plus","Healing","healingDone")
    return y+cardHeight
end
local bannerHeight,stripHeight=74,style.strip
local idleHeight,sessionHeight=84,style.row
local function strip(c,y,divider,color,height)
    height=height or stripHeight
    c:art("Strip",0,y,c.panelWidth,height,color,-4,color=="bg" and .87 or 1)
    c:art("Tile",divider,y+(height-14)/2,1,14,"track",-2)
end
local function hourly(gain,elapsed)
    if gain and elapsed and elapsed>0 then return math.floor(gain*3600/elapsed+.5) end
end
local function gainStrip(c,y,honor,rp,elapsed,battle,timer,tint,result)
    local height=battle and stripHeight or sessionHeight
    local iconY=y+(height-14)/2
    local hint=battle and " gained in this battle. Hourly rate uses your time in this match."
        or " gained this session. Hourly rate includes queues and idle time."
    local divider=c.panelWidth/2
    local function metric(x,right,icon,title,gain,tint)
        local width=right-x
        local rate=hourly(gain,elapsed)
        c:icon(icon,x,iconY,14,tint)
        local inset=22
        local rateWidth=math.min(79,math.floor((width-inset)*.54))
        local prefix=result and icon=="Honor" and not result.honorGained and "~+" or "+"
        local amount=c:label(x+inset,y,width-inset-rateWidth-1,height,gain and prefix..digits(gain) or "—",style.value,tint)
        UI.fitHudText(amount,style.value)
        c:label(right-rateWidth,y,rateWidth,height,rate and digits(rate).."/h" or "—",style.detail,"sub","RIGHT")
        c:hit(x,y,width,height,nil,icon=="Honor" and result and A.honorTip(result) or title..hint)
    end
    strip(c,y,divider,battle and "card" or "bg",height)
    if timer then
        c:icon("Clock",12,iconY,14,tint)
        c:label(34,y,divider-40,stripHeight,timer,timer:find("^AFK") and style.detail or style.value,tint)
        if tint=="red" and timer:find("^PvP!") then
            c:hit(12,y,divider-18,stripHeight,nil,"Inactive debuff • Enter PvP combat before it expires.")
        elseif timer:find("^AFK") then
            c:hit(12,y,divider-18,stripHeight,nil,"Estimated time to auto-AFK based on observed activity. The server may remove you earlier.")
        end
        metric(divider+12,c.panelWidth-12,"Honor","Honor",honor,statColors.honorGained)
    else
        metric(12,divider-12,"Honor","Honor",honor,statColors.honorGained)
        metric(divider+12,c.panelWidth-12,"Ranks","Rank points",rp,"mint")
    end
end
-- Indexed by the character's home faction (0 Horde, 1 Alliance).
local reputationIDs=P.reputationIDs
local repFill="674b99"
local function progressBar(c,x,y,width,progress,amount,fill,height,barHeight)
    height=height or 16
    barHeight=barHeight or height
    c:bar(x,y+(height-barHeight)/2,width,barHeight,progress,fill,.78)
    c:label(x+8,y,width-76,height,amount,11,"white","LEFT",true)
    c:label(x+width-68,y,60,height,fmt("%.1f%%",progress*100),11,"white","RIGHT",true)
end
local function reputation(scene)
    local name,tier,low,high,current=P.reputationInfo(scene)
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
local function reputationBar(c,m,y,elapsed,cfg)
    local scene=scenic(m.map)
    if cfg.reputationMaps[scene]==false then return y end
    local name,label,progress,standing,amount=reputation(scene)
    if name and not amount then
        -- At Exalted there is no next tier or gain rate.
        if cfg.hideExalted then return y end
        c:art("Strip",0,y,c.panelWidth,stripHeight,"card",-4)
        progressBar(c,12,y,c.panelWidth-24,progress,label,repFill,stripHeight,12)
        c:hit(12,y,c.panelWidth-24,stripHeight,nil,name.." • "..standing)
        c:art("Tile",0,y+stripHeight,c.panelWidth,1,"track",-2)
        return y+stripHeight+1
    end
    if c.readOnly then name,progress,standing,amount="Sample",.35,"Reputation","4,200 / 12,000" end
    if not name then return y end
    local divider=c.panelWidth-118
    strip(c,y,divider,"card")
    progressBar(c,12,y,divider-24,progress,amount,repFill,stripHeight,12)
    c:hit(12,y,divider-24,stripHeight,nil,name.." • "..standing)
    local gain=c.readOnly and 275 or m.repGained
    local rate=hourly(gain,elapsed)
    local tip="Reputation gained in this battle"
    if rate then tip=tip.."|n"..digits(rate).." rep per hour" end
    c:icon("Ranks",divider+10,y+3,14,statColors.repGained)
    local gainLabel=c:label(divider+30,y,c.panelWidth-divider-34,stripHeight,gain and "+"..digits(gain).." rep" or "—",style.value,statColors.repGained)
    UI.fitHudText(gainLabel,style.value)
    c:hit(divider+1,y,c.panelWidth-divider-1,stripHeight,nil,tip)
    c:art("Tile",0,y+stripHeight,c.panelWidth,1,"track",-2)
    return y+stripHeight+1
end
local markIDs={Frost=20560,Basin=20559,Pines=20558,Isles=274895}
local function markCount(id)
    return read((C_Item and C_Item.GetItemCount) or GetItemCount,id,false,false,false,false)
end
local markOrder={"Frost","Basin","Pines","Isles"}
local function weekly(r)
    if type(r.cap)=="number" and r.cap>0 and type(r.week)=="number" then
        return digits(r.week).." / "..digits(r.cap),math.max(0,r.cap-r.week)
    end
end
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
    c:label(34,0,78,style.header,"Rank "..val(P.rank),style.title)
    local first=108
    local tip=rankProgress(c,first,7,c.panelWidth-first-43,P)
    local amount,left=weekly(P)
    if amount then tip=tip.."|nWeekly RP: "..amount.." • "..digits(left).." remaining" end
    c:hit(10,3,c.panelWidth-53,24,nil,tip)
    c:art("Strip",0,30,c.panelWidth,28,"card",-5,.48)
    c:icon("Honor",12,36,16,statColors.honorGained)
    c:label(34,33,62,22,digits(d.honor),style.value,statColors.honorGained)
    c:hit(12,33,84,22,nil,"Current honor")
    c:art("Strip",first-12,36,1,16,"track")
    local step=(c.panelWidth-first-12)/#markOrder
    for i,scene in ipairs(markOrder) do
        local x=first+(i-1)*step
        local id=markIDs[scene]
        c:item(x,34,20,id,nil,false,true)
        c:label(x+25,33,step-25,22,digits(markCount(id)),style.value,"text","LEFT",true)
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
    local frame,match,seen,folded,filter,compact
    local teams,lines,offset,teamWidth,teamHeight
    local panes,gradients={},{}
    local factions={"Alliance","Horde"}
    local tints={"blue","red"}
    local limits={Frost=40,Basin=15,Pines=10,Isles=15}
    local rosterX={10,675}
    local visible,rowHeight=19,22
    local unknown=#classes+1
    local function byRank(a,b)
        if a.rank~=b.rank then return (a.rank or -1)>(b.rank or -1) end
        return a.name<b.name
    end
    local function rebuild()
        lines={{},{}}
        for s,t in ipairs(teams) do
            local column=lines[s]
            for j,players in ipairs(t) do
                if #players>0 and (not filter or filter==j) then
                    column[#column+1]={heading=j}
                    if not folded["class"..j] then
                        for _,player in ipairs(players) do column[#column+1]=player end
                    end
                end
            end
            if not P.design then offset[s]=math.max(0,math.min(offset[s],#column-visible)) end
        end
    end
    local function group(rows)
        teams={peak=1}
        for s=1,2 do
            local t={total=0,rankCount=0,rankSum=0}
            for j=1,unknown do t[j]={} end
            teams[s]=t
        end
        for _,p in ipairs(rows) do
            local t=teams[2-p.side]
            local j=classIndex[p.class] or unknown
            t.total=t.total+1
            t[j][#t[j]+1]=p
            if p.rank then
                t.rankCount=t.rankCount+1
                t.rankSum=t.rankSum+p.rank
            end
            if j~=unknown then teams.peak=math.max(teams.peak,#t[j]) end
        end
        for _,t in ipairs(teams) do
            for _,players in ipairs(t) do table.sort(players,byRank) end
        end
        rebuild()
    end
    local function crest(c,s,x,y,size,alpha)
        local icon=c:art("Strip",x,y,size,size,"white",1,alpha)
        icon:SetTexture("Interface\\TargetingFrame\\UI-PVP-"..factions[s])
        -- Both targeting-frame crests have transparent padding on the right and bottom.
        icon:SetTexCoord(0,.66,0,.64)
    end
    local function classIcon(c,j,x,y,size)
        local class=classes[j]
        if not class then c:icon("Battle",x,y,size,"sub"); return end
        local coords=CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
        local icon=c:art("Strip",x,y,size,size)
        if coords then
            icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
            icon:SetTexCoord(unpack(coords))
        else
            icon:SetTexture("Interface\\Icons\\ClassIcon_"..class)
            icon:SetTexCoord(.06,.94,.06,.94)
        end
    end
    local function header(c,s,t)
        local x=compact and (s==1 and 10 or 193) or rosterX[s]
        local w=compact and 177 or 355
        local tint=tints[s]
        local bg=gradients[s]
        bg:ClearAllPoints()
        bg:SetPoint("TOPLEFT",x,-54)
        bg:SetSize(w,48)
        local size=compact and 31 or 39
        crest(c,s,x+(compact and 4 or 7),54+(45-size)/2,size)
        local average=t.rankCount>0 and fmt("%.1f",t.rankSum/t.rankCount) or "—"
        local avgText="Avg rank "..average
        if compact then
            c:label(x+39,56,70,22,factions[s],14,tint)
            c:label(x+39,78,130,18,avgText,12,"sub")
        else
            c:label(x+53,54,94,45,factions[s],17,tint)
            c:label(x+147,54,108,45,avgText,13,"sub","CENTER")
        end
        local cap=limits[scenic(match.map)]
        if cap and math.max(teams[1].total,teams[2].total)>cap then cap=nil end
        local count=t.total>0 and (cap and t.total.." / "..cap or tostring(t.total)) or "—"
        local width=compact and 60 or 92
        c:label(x+w-width-8,compact and 56 or 54,width,compact and 22 or 45,count,compact and 14 or 20,"text","RIGHT")
        if cap and t.total>0 then c:bar(x,99,w,3,t.total/cap,tint) end
    end
    local draw
    local function resize()
        compact=P.cfg.teamOverview==true
        local w,h=compact and 380 or 1040,compact and 404 or 560
        local D=P.design
        if D and D.teams then
            w,h=compact and D.compactWidth or D.teamWidth,compact and D.compactHeight or D.teamHeight
        end
        teamWidth,teamHeight=w,h
        frame:SetSize(w,h)
        frame:SetScale(math.min(1,(UIParent:GetWidth()-20)/w,(UIParent:GetHeight()-20)/h))
        frame:EnableMouseWheel(not compact and not D)
    end
    local function selectClass(j)
        if compact then P.cfg.teamOverview=false; resize() end
        filter=j
        P.cfg.teamClassFilter=classes[j]
        if j then folded["class"..j]=nil end
        offset={0,0}
        rebuild()
        draw()
    end
    local function comparison(c)
        local x,w=compact and 10 or 375,compact and 360 or 290
        c:card(x,compact and 106 or 54,w,compact and 288 or 496,"card")
        if not compact then
            c:label(x,54,w,25,"Class comparison",16,"text","CENTER")
            c:label(x,79,w,19,filter and "Show all classes" or "Select a class to filter",12,filter and "mint" or "sub","CENTER")
            if filter then c:hit(x,79,w,19,function() selectClass(nil) end,"Show all classes") end
        end
        local step=compact and 32 or 50
        local barWidth=(w-162)/2
        local comparable=teams[1].total>0 and teams[2].total>0
            and #teams[1][unknown]==0 and #teams[2][unknown]==0
        local barY=compact and 15 or 22
        for j,name in ipairs(classNames) do
            local y=(compact and 106 or 100)+(j-1)*step
            local mid=x+w/2
            if filter==j then c:card(x+2,y,w-4,step,"active",-4)
            elseif j%2==0 then c:card(x+2,y,w-4,step,"dark",-4) end
            -- Center the icon, gap and rendered name as a single unit.
            local iconSize,gap=18,5
            local prefix=iconSize+gap
            local label=c:label(mid+prefix/2-40,y,80,step,name,13,classColors[j],"CENTER")
            local iconX=mid-(prefix+label:GetStringWidth())/2
            classIcon(c,j,iconX,y+(step-iconSize)/2,iconSize)
            for s,t in ipairs(teams) do
                local n=#t[j]
                local left=s==1
                local bx=left and x+27 or mid+54
                local known=n>0 or (t.total>0 and #t[unknown]==0)
                c:label(left and x or x+w-27,y,27,step,known and n or "—",14,known and tints[s] or "sub","CENTER")
                c:art("Strip",bx,y+barY,barWidth,6,"track",-2,known and 1 or .35)
                if n>0 then
                    local fill=barWidth*n/teams.peak
                    c:art("Strip",left and bx+barWidth-fill or bx,y+barY,fill,6,tints[s],-1)
                end
                local difference=n-#teams[3-s][j]
                if comparable and difference~=0 then
                    c:label(bx,y+barY-14,barWidth,13,fmt("%+d",difference),12,tints[s],"CENTER")
                end
            end
            local clear=not compact and filter==j
            c:hit(x,y,w,step,function()
                if clear then selectClass(nil) else selectClass(j) end
            end,clear and "Clear class filter" or "Filter by "..name)
        end
    end
    local function foldAll(value)
        for j=1,unknown do folded["class"..j]=value end
        offset={0,0}
        rebuild()
        draw()
    end
    local function roster(c,s,t)
        local x=rosterX[s]
        local column=lines[s]
        local width=#column>visible and 343 or 355
        local rankWidth=t.rankCount>0 and 36 or 0
        c:card(x,106,355,444,"nav")
        if t.total==0 then
            crest(c,s,x+149,250,56,.55)
            c:label(x,312,355,26,"Awaiting "..factions[s].." roster",16,"text","CENTER")
            c:label(x,340,355,22,"Players will appear as the scoreboard updates.",12,"sub","CENTER")
        elseif #column==0 then
            local message=#t[unknown]>0 and "Some player classes are unavailable" or "No "..classNames[filter].." players reported"
            c:label(x,308,355,26,message,14,"sub","CENTER")
        else
            c:label(x+10,106,150,26,"Player",12,"sub")
            if t.rankCount>0 then c:label(x+width-54,106,44,26,"Rank",12,"sub","RIGHT") end
        end
        for i=1,visible do
            local p=column[offset[s]+i]
            if not p then break end
            local y=132+(i-1)*rowHeight
            local j=p.heading or classIndex[p.class] or unknown
            local tint=classColors[j] or "sub"
            local title=classNames[j] or "Unknown class"
            if p.heading then
                local key="class"..j
                c:card(x,y,width,rowHeight,s==1 and "192e46" or "302332",-3)
                local arrow=c:icon("Right",x+7,y+6,10,"sub")
                if not folded[key] then arrow:SetTexCoord(0,1,1,1,0,0,1,0) end
                classIcon(c,j,x+23,y+3,16)
                c:label(x+46,y,width-52,rowHeight,title.." ("..#t[j]..")",13,tint)
                c:hit(x,y,width,rowHeight,function()
                    folded[key]=not folded[key]
                    rebuild(); draw()
                end,(folded[key] and "Expand " or "Collapse ")..title)
            else
                c:card(x,y,width,rowHeight,p.own and "393124" or i%2==0 and "dark" or "nav",-3)
                c:art("Strip",x+11,y+4,3,14,tint)
                local endX=x+width-rankWidth
                c:label(x+23,y,endX-x-31-(p.own and 45 or 0),rowHeight,p.name,13,p.own and "gold" or "text")
                if p.own then c:label(endX-50,y,42,rowHeight,"YOU",10,"gold","RIGHT") end
                if t.rankCount>0 then
                    c:label(x+width-36,y,26,rowHeight,val(p.rank),14,p.rank and "gold" or "sub","RIGHT")
                end
                c:hit(x,y,width,rowHeight,nil,p.name.."|n"..title.." • "..(p.rank and "Rank "..p.rank or "Rank unavailable"))
            end
        end
        scrollBar(panes[s],343,0,visible*rowHeight,#column,visible,offset[s],function(row) offset[s]=row; draw() end)
    end
    -- A renderer can fit a different number of rows on each side. Store
    -- independent cursors so live scoreboard updates don't reset the roster.
    local function teamView(c)
        local v={map=match.map,scene=scenic(match.map),compact=compact,
            w=teamWidth,h=teamHeight,classes={},sides={},foldAll=foldAll}
        v.close=function() frame:Hide() end
        v.toggle=function()
            P.cfg.teamOverview=not compact
            resize()
            draw()
        end
        for j,label in ipairs(classNames) do
            local function count(t)
                if #t[j]>0 or (t.total>0 and #t[unknown]==0) then return #t[j] end
                return "—"
            end
            v.classes[j]={label=label,color=classColors[j],left=count(teams[1]),right=count(teams[2]),
                selected=j==filter,choose=function()
                    if filter==j then selectClass(nil) else selectClass(j) end
                end}
        end
        for s,t in ipairs(teams) do
            panes[s]:Hide()
            gradients[s]:Hide()
            local side={label=factions[s],tint=tints[s],total=t.total,rows={},
                average=t.rankCount>0 and fmt("%.1f",t.rankSum/t.rankCount) or "—"}
            v.sides[s]=side
            if not compact then
                for _,p in ipairs(lines[s]) do
                    local j=p.heading or classIndex[p.class] or unknown
                    local title=classNames[j] or "Unknown class"
                    local r={color=classColors[j] or "sub",heading=p.heading~=nil}
                    if p.heading then
                        local key="class"..j
                        r.folded=folded[key]
                        r.name=title.." ("..#t[j]..")"
                        r.tip=(r.folded and "Expand " or "Collapse ")..title
                        r.toggle=function() folded[key]=not folded[key]; rebuild(); draw() end
                    else
                        r.name,r.rank,r.own=p.name,p.rank,p.own
                        r.tip=p.name.."|n"..title.." • "..(p.rank and "Rank "..p.rank or "Rank unavailable")
                    end
                    side.rows[#side.rows+1]=r
                end
            end
        end
        v.slice=function(s,capacity)
            local n=#lines[s]
            local start=math.floor(offset[s]/capacity)*capacity
            if start>=n then start=0 end
            offset[s]=start
            local function turn(step)
                return function() offset[s]=start+step; draw() end
            end
            return start+1,math.min(start+capacity,n),start>0 and turn(-capacity) or nil,
                start+capacity<n and turn(capacity) or nil
        end
        P.design.teams(c,v)
    end
    draw=function()
        local c=frame.ui
        local w=compact and 380 or 1040
        c:begin()
        if P.design and P.design.teams then
            teamView(c)
            c:finish()
            return
        end
        for _,bg in ipairs(gradients) do bg:Show() end
        c:art(scenic(match.map),0,0,w,44,"white",-6)
        c:art("Strip",0,0,w,44,"bg",-5,.54)
        c:icon("Battle",12,12,20,"text")
        local titleWidth=compact and 184 or 610
        c:label(41,2,titleWidth,23,"Team composition",compact and 15 or 18,"text","LEFT",true)
        c:label(41,25,titleWidth,17,match.map,compact and 12 or 13,"sub","LEFT",true)
        if not compact then
            c:button(w-358,8,98,28,"Expand all",function() foldAll(nil) end)
            c:button(w-254,8,98,28,"Collapse all",function() foldAll(true) end)
        end
        c:button(w-144,8,98,28,compact and "Full roster" or "Overview",function()
            P.cfg.teamOverview=not compact
            resize(); draw()
        end)
        c:card(w-38,8,28,28,"raised")
        c:icon("Close",w-32,14,16,"text")
        c:hit(w-38,8,28,28,function() frame:Hide() end,"Close")
        comparison(c)
        for s,t in ipairs(teams) do
            header(c,s,t)
            if compact then panes[s]:Hide()
            else panes[s]:Show(); roster(c,s,t) end
        end
        c:finish()
    end
    local function refresh()
        if not frame or not frame:IsShown() then return end
        if match~=P.d.live or match.result then frame:Hide(); return end
        local rows=P.teamMatch==match and P.teamRows or nil
        if seen==rows and lines then return end
        seen=rows
        group(rows or {})
        draw()
    end
    local function open()
        if frame and frame:IsShown() then frame:Hide(); return end
        if not P.d.live then return end
        if not frame then
            frame=panel("ForeverPvPTeams",1040,560)
            P.teams=frame
            frame.panes=panes
            frame.ui=UI.canvas(frame,true)
            frame:SetPoint("CENTER"); frame:SetFrameStrata("DIALOG")
            table.insert(UISpecialFrames,"ForeverPvPTeams")
            for s,x in ipairs(rosterX) do
                local pane=CreateFrame("Frame",nil,frame)
                pane:SetPoint("TOPLEFT",x,-132)
                pane:SetSize(355,visible*rowHeight)
                pane.rowSlider=false
                panes[s]=pane
                local bg=frame:CreateTexture(nil,"ARTWORK",nil,-5)
                local r,g,b=s==1 and .12 or .25,s==1 and .22 or .13,s==1 and .35 or .19
                if bg.SetGradient and CreateColor then
                    bg:SetColorTexture(1,1,1)
                    bg:SetGradient("HORIZONTAL",CreateColor(r,g,b),CreateColor(.08,.12,.19))
                else bg:SetColorTexture(r,g,b) end
                gradients[s]=bg
            end
            frame:SetScript("OnMouseWheel",function(_,d)
                for s,pane in ipairs(panes) do
                    if pane:IsMouseOver() then
                        offset[s]=math.max(0,math.min(offset[s]-3*d,#lines[s]-visible))
                        draw()
                        return
                    end
                end
            end)
            frame:SetScript("OnHide",function() match,seen,teams,lines=nil,nil,nil,nil end)
        end
        resize()
        match,offset,lines=P.d.live,{0,0},nil
        filter=classIndex[P.cfg.teamClassFilter]
        P.cfg.teamFolded=P.cfg.teamFolded or {}
        folded=P.cfg.teamFolded
        frame:Show()
        refresh()
    end
    return open,refresh
end
local openTeams,refreshTeams=composition()
local function dismissSummary()
    P.summary=nil
    if not P.d.live then P.view=3 end
    P.render()
end
local factionSky={[1]="AllianceSky",[0]="HordeSky"}
local function drawCalls(ui,m)
    local height=O.drawAnnouncements(ui,m,0,true)
    if height==0 and (m.layout or P.cfg.showAnnouncements~=false and not P.cfg.alertHideEmpty) then
        if P.design then return O.designAlertHeader(ui,0,true,0) end
        height=O.announcementHeaderHeight
        ui:card(0,0,ui.panelWidth,height)
        O.announcementHeader(ui,0,true)
    end
    return height
end
local alertSample={map="Arathi Basin",team=1}
local function detachedAnnouncements()
    local f=P.announcementPanel
    local m=P.d.live
    -- Outside a match there are no objective rows to host inline calls.
    local testing=not m and O.hasReports(alertSample)
    local outside=not m and (testing or L.area()~="pvp")
    local separate=P.cfg.separateAnnouncements or outside or P.cfg.hidden or not L.visible(1)
    if P.uiHidden or (not testing and not L.visible(2)) or not separate or (not m and not outside) or (m and m.result) then
        f:Hide()
        return
    end
    local ui=f.ui
    ui:begin()
    local height=drawCalls(ui,m or alertSample)
    ui:finish()
    if height>0 then f:SetHeight(height); f:Show() else f:Hide() end
end

local function battleGains(m,d)
    local honor,rp=A.honor(m),m.rp
    if m==d.live then honor=P.matchHonor(m) end
    local age=time()-math.max(m.scoreEvent or 0,m.scoreChanged or 0,m.at or time())
    local stale=m==d.live and age>=20
    local function value(v,key)
        if key=="deaths" and (m.observedDeaths or 0)>0 then
            return math.max(v or 0,m.observedDeaths)
        end
        if v==0 and (stale or (m.hiddenScores and m.hiddenScores[key])) then return nil end
        return v
    end
    if m~=d.live and m.honorGained==nil then honor=value(honor,"honorGained") end
    local elapsed=m.at and time()-m.at or m.duration
    if m.ended then elapsed=A.playTime(m) end
    return honor,rp,elapsed,value
end
local combatFields={
    {"KB","killingBlows","gold"},{"HK","honorableKills","mint"},{"Deaths","deaths","red"},
    {"Damage","damageDone","blue"},{"Healing","healingDone","mint"},
}
function I.battleStats(m)
    local honor,rp,elapsed,value=battleGains(m,P.d)
    local stats={}
    for i,field in ipairs(combatFields) do
        local key=field[2]
        stats[i]={label=field[1],value=digits(value(m[key],key)),color=field[3]}
    end
    return stats,honor,rp,elapsed
end
local function designHUD(c,m,cfg,h)
    local d=P.d
    h.rank="Rank "..val(P.rank)
    h.rankPct=P.rank and P.rank>=14 and 1 or fraction(P.step,P.threshold)
    h.progress=P.rank and P.rank>=14 and "Maximum" or h.rankPct and digits(P.step).." / "..digits(P.threshold) or "—"
    local amount,left=weekly(P)
    h.rankTip=h.rank.." • "..h.progress..(amount and "|nWeekly RP "..amount.." • "..digits(left).." remaining" or "")
    h.honor=digits(d.honor)
    h.marks,h.queues,h.stats={},{},{}
    local honor,rp,elapsed=P.earned,P.earnedRP,time()-P.start
    if not m then
        for i,scene in ipairs(markOrder) do
            local id=markIDs[scene]
            h.marks[i]={id=id,value=digits(markCount(id)),tip=({"Alterac Valley","Arathi Basin","Warsong Gulch","Darkspear Islands"})[i].." marks"}
        end
        for i,q in ipairs(P.queues or {}) do
            h.queues[i]={name=q.map,time=q.ready and "Enter now" or clock(q.wait).." / "..clock(q.estimate),ready=q.ready}
        end
        if P.duel or P.encounter then h.queues[#h.queues+1]={name=GetRealZoneText(),time=h.timer} end
    else
        h.stats,honor,rp,elapsed=I.battleStats(m)
        h.result=m.result
        if cfg.showReputation and cfg.reputationMaps[h.scene]~=false then
            local faction,label,pct,tip,points=reputation(h.scene)
            local gain=m.repGained
            if c.readOnly and (not faction or points) then
                faction,label,pct,tip,points,gain="Sample","Friendly",.35,"Reputation","4,200 / 12,000",275
            end
            if faction and (points or not cfg.hideExalted) then
                local rate=hourly(gain,elapsed)
                h.rep={label=label,pct=pct,value=points or "Maximum",gain=gain and "+"..digits(gain) or "—",
                    tip=faction.." • "..tip..(rate and "|n"..digits(rate).." rep per hour" or "")}
            end
        end
    end
    local function metric(label,n,estimate)
        local rate=hourly(n,elapsed)
        return {label=label,value=n and (estimate and "~+" or "+")..digits(n) or "—",
            rate=rate and digits(rate).."/h" or "—",tip=estimate and A.honorTip(m) or
                label..(m and " gained in battle • Personal play time" or " gained this session • Includes queues")}
    end
    h.gains={metric("Honor",honor,m and m.ended and m.honorGained==nil),metric("RP",rp)}
    if h.kind=="live" then O.describe(c,m,h) end
    h.alerts=function(y)
        if h.kind~="live" then return y end
        return O.inlineAnnouncements(c,m,y,y)
    end
    return P.design.hud(c,h)
end
local hud
local function drawHUD(c,m,mode,cfg)
    local d=P.d
    local duel=not c.readOnly and (P.duel or P.encounter)
    local title=m and m.map or duel and (P.duel and "Duel" or "World PvP") or "Forever PvP"
    local live=m and not m.result
    local bars=live and m.bars
    local view=(not m or mode==1) and 1 or (live and 2 or 3)
    local small=view==1
    local scoreOnly=live and mode==4
    local timer,tint
    -- Results use a single title row above the reward strips.
    local valley=live and scenic(title)=="Frost"
    local headerHeight=m and (live and bannerHeight or 54) or idleHeight
    local idle=not (m or duel)
    if live then
        local remaining=m.previewSeconds or m==d.live and m.startsAt and math.ceil(m.startsAt-time())
        local countdown=remaining and remaining>0
        local waiting=m.waiting and not m.startsAt
        tint=countdown and (remaining<=10 and "red" or "gold") or waiting and "gold" or "mint"
        timer=countdown and (m.estimatedStart and "Est. " or "")..clock(remaining) or waiting and "Waiting" or clock(m.duration)
        if m.warning then
            timer,tint=m.warning,"red"
        elseif live and m==d.live and not countdown and not waiting then
            if P.inactiveRemaining then
                timer,tint="PvP! "..clock(P.inactiveRemaining),"red"
            elseif P.afkRemaining then
                timer="AFK est. "..clock(P.afkRemaining)
                tint=P.afkRemaining<=60 and "red" or "gold"
            end
        end
    end
    local function switch()
        if live and P.design and O.callsActive() and read(InCombatLockdown) then
            print("Forever PvP • Change your view after combat so the callout buttons can move.")
            return
        end
        if live then
            P.view=L.nextView(P.view)
            L.rememberView(m.map,P.view)
        else
            P.view=small and 3 or 1
        end
        hud()
    end
    if P.design then
        local h={w=c.panelWidth,title=title,kind=live and "live" or m and "result" or "idle",
            scene=m and scenic(title) or factionSky[d.team] or "Dusk",small=small,mode=L.views[mode],
            timer=timer or clock(m and m.duration or duel and time()-duel or time()-P.start),tint=tint or "mint",
            cycle=switch,teams=openTeams,open=P.openHome,dismiss=dismissSummary,preview=c.readOnly}
        if P.design.contextual and not m then h.activity=I.activity() end
        return designHUD(c,m,cfg,h)
    end
    if m then c:art(scenic(title),0,0,c.panelWidth,headerHeight,"white",-6)
    else
        local sky=factionSky[d.team]
        local art=c:art(sky or "Watch",0,0,c.panelWidth,headerHeight,"white",-7)
        if sky then art:SetTexCoord(0,1,.10,.96) end
        c:art("Strip",0,0,c.panelWidth,headerHeight,"bg",-6,sky and .64 or .44)
    end
    c:icon(UI.panelIcons[1],style.inset,(style.header-style.icon)/2,style.icon,"mint")
    if idle then rankHeader(c,d)
    else c:label(34,0,c.panelWidth-110,style.header,title,style.title) end
    if not m then
        if not idle then c:label(style.inset,style.header,210,style.strip,"Rank "..val(P.rank).."     "..statText("honorGained",digits(d.honor)).." honor",style.body,"mint") end
        gainStrip(c,headerHeight-sessionHeight,P.earned,P.earnedRP,time()-P.start,false)
    end
    local function tool(x,icon,fn,tip)
        local top,size=(style.header-22)/2,22
        c:card(x,top,size,size,"dark")
        c:icon(icon,x+4,top+4,14,"text")
        c:hit(x,top,size,size,fn,tip)
    end
    local tip=live and ("Show "..L.views[L.nextView(mode)]) or "Expand or collapse"
    if m then tool(c.panelWidth-62,(small or scoreOnly) and "Plus" or "Minus",switch,tip) end
    if live then tool(c.panelWidth-33,"Battle",openTeams,"Team composition")
    else tool(c.panelWidth-33,"Overview",toggle,"Open journal") end
    local y=headerHeight+6
    local function row(a,b,color,icon)
        local x,split=12,math.floor(c.panelWidth/2)+18
        if icon then c:icon(icon,12,y+(style.row-style.icon)/2,style.icon,color); x=34 end
        c:label(x,y,(b and split-4 or c.panelWidth-12)-x,style.row,a,style.body,color or "sub")
        if b then c:label(split,y,c.panelWidth-split-12,style.row,b,style.body,"text","RIGHT") end
        y=y+style.row
    end
    if m then
        local honor,rp,elapsed,value=battleGains(m,d)
        local stripY=headerHeight-stripHeight
        local timeY=cfg.showReputation and reputationBar(c,m,stripY,elapsed,cfg) or stripY
        if timeY>stripY then
            y=timeY+stripHeight+6
        end
        gainStrip(c,timeY,honor,rp,elapsed,true,timer,tint,m.ended and m)
        if not small or m.result then
            c:art("Tile",0,timeY+stripHeight,c.panelWidth,2,"506887",-2)
        end
        if valley then
            if small then O.avHeader(c,m) end
        elseif bars then
            if small or scenic(title)=="Dusk" then c:label(style.inset,style.header,math.floor(c.panelWidth/2)-14,style.strip,bars,style.body,"gold") end
            if small and live then O.smallEstimate(c,m,style.header) end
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
                    c:hit(12,y-style.row,c.panelWidth-24,style.row,nil,e.text)
                end
            end
        end
        if live and not m.layout and (not hasPanel or scoreOnly) then
            local bottom=small and y-6 or y+6
            local finish=O.inlineAnnouncements(c,m,bottom,bottom)
            if finish>bottom then return finish+6 end
        end
        if m.result then return matchStats(c,y,m,value,small)+6 end
    else
        if duel then row(GetRealZoneText(),clock(time()-duel)) end
        local gap,rowHeight=style.gap,style.row
        for _,q in ipairs(P.queues) do
            c:card(style.inset,y,c.panelWidth-2*style.inset,rowHeight,q.ready and "active" or "card")
            c:icon("Clock",18,y+(rowHeight-style.icon)/2,style.icon,"mint")
            c:label(40,y,math.floor(c.panelWidth/2)-16,rowHeight,q.map,style.body,"text")
            c:label(math.floor(c.panelWidth/2)+28,y,math.ceil(c.panelWidth/2)-40,rowHeight,q.ready and "Enter now" or clock(q.wait).." / "..clock(q.estimate),style.body,"mint","RIGHT")
            y=y+rowHeight+gap
        end
        return #P.queues>0 and y-gap+6 or duel and y+6 or headerHeight
    end
    return small and y-6 or y+6
end
hud=function()
    detachedAnnouncements()
    local f=P.hud
    O.beginCalls()
    if P.uiHidden or not L.visible(1) or P.cfg.hidden then
        O.endCalls()
        -- Never leave secure call buttons floating over an invisible HUD.
        if not O.callsActive() then f:Hide() end
        return
    end
    P.metrics.renders=P.metrics.renders+1
    f:Show()
    f.ui:begin()
    local height=drawHUD(f.ui,P.d.live or P.summary,P.view,P.cfg)
    f.ui:finish()
    O.endCalls()
    f:SetHeight(height)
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
    d.week,d.cap=P.week,P.cap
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
local pages={[0]="Home","Overview","Battlegrounds","History","Scoreboard",[6]="World PvP",[8]="Gear",[9]="PvP Quests",[11]="Settings"}
local hints={
    "",
    "All time uses lifetime records when available. Rates and personal bests use saved matches.",
    "Choose a battle to see both teams, your equipment and key moments from the match.",
    "Choose a battle and team in the sidebar. Hover over a player for damage and healing per minute.",
    [6]="Review open-world encounters and manage your Kill on Sight list.",
    [8]="Earn rank points in battles and quests. Reaching a rank unlocks rewards for purchase.",
    [9]="Track weekly Field of Honor quests and find Wizzik Dustfizz.",
    [11]="Customize your HUD and addon preferences."
}
local periods={"Session","Today","7 days","30 days","All time"}
local page,period,offset,selected=1,5,0,nil
local mapFilter,gear
local G={}
G.tools={name="Tools",banner="Frost",icon="Ledger",note="Export matches, start a new session or review diagnostics."}
G.settingsGroups={
    {name="Battle HUD",panel=1,banner="Basin",icon=UI.panelIcons[1],note="Choose what appears on your HUD and where it is visible."},
    {name="Battle Alerts",panel=2,banner="Watch",icon=UI.panelIcons[2],sections={
        {name="Panel",note="Choose where alerts appear and how they fit into the HUD."},
        {name="Ping sounds",note="Choose which updates play a ping and adjust the volume."},
    }},
    {name="Threat Tracker",panel=3,banner="Pines",icon=UI.panelIcons[3],sections={
        {name="Panel",note="Set the row limit, enemy filter and visibility by area."},
        {name="Tracking",note="Manage encounter history and click targeting."},
        {name="Enemy alerts",note="Choose which enemy warnings and sounds you receive."},
    }},
    {name="Equipment",banner="Dusk",icon="Gear",note="Choose what to compare and which filters to keep."},
    G.tools,
}
local view={world=1,result=1,team=1,settings=G.settingsGroups[1]}
function G.settingsSection(group)
    return group.selected or (group.sections and group.sections[1]) or group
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
    if L.draft then L.close(false,true) end
    if P.uiHidden then P.uiHidden=nil; P.render() end
    if P.window.classMenu then P.window.classMenu:Hide() end
    if P.window.slotMenu then P.window.slotMenu:Hide() end
    if P.window.characterMenu then P.window.characterMenu:Hide() end
    if P.window.periodMenu then P.window.periodMenu:Hide() end
    if n~=3 and n~=4 then mapFilter=nil end
    if P.design then
        I.external(n,n==6 and view.world or state,P.world.filter)
        page,gear,historyReturn=0,nil,nil
    else
        page,gear,historyReturn=n,state,back
        if not gear and n==8 then gear={scope="ranks",open="ranks"} end
    end
    offset=0; P.window:Show(); P.refresh()
end
local function openMatch(m)
    local back={state=gear,page=page,offset=offset,map=mapFilter}
    selected=m; view.team=1; view.timeline=nil; show(4,nil,back)
end
local function run(txt) SlashCmdList.FOREVERPVPCONTROL(txt) end
local function header(x,y,w,title,more,action)
    c:label(x,y,more and w-112 or w,25,title,16)
    if more then
        c:label(x+w-103,y,103,25,more,12,"mint","RIGHT")
        c:hit(x+w-103,y,103,25,action)
    end
end
local function repText(record)
    if record.repGained then return "+"..digits(record.repGained).." rep" end
end
-- Keep equal insets around the swords and result. Short sidebar rows
-- place them side by side, while taller cards stack them.
local function resultBadge(x,y,h,result)
    result=result or "Unknown"
    local tint=resultColor(result)
    local compact=h<40
    local width=((result=="Win" or result=="Loss") and 46 or 66)+(compact and 10 or 0)
    c:art("Tile",x,y,width,h,"bg",-2,.85)
    c:art("Tile",x,y,width,h,tint,-1,.16)
    if compact then
        c:icon("Battle",x+6,y+(h-14)/2,14,tint)
        c:label(x+19,y,width-23,h,result,11,tint,"CENTER")
    else
        local pad=4
        c:icon("Battle",x+(width-18)/2,y+pad,18,tint)
        c:label(x,y+h-pad-16,width,16,result,11,tint,"CENTER")
    end
    return width
end
local function honorText(m)
    return (m.honorGained==nil and m.matchHonor and "~" or "")..digits(A.honor(m))
end
G.statIcons={
    killingBlows="Battle", honorableKills="Players", deaths="Close", damageDone="Battle",
    healingDone="Plus", honorGained="Honor", repGained="Ranks", rp="Ranks",
    games="Battle", wins="Check", winRate="Ranks"
}
G.recordTitles={killingBlows="Final blows",honorableKills="Honorable kills",damageDone="Damage",
    healingDone="Healing",honorGained="Honor"}

function G.recordCard(x,y,w,h,key,value)
    c:card(x,y,w,h)
    c:icon(G.statIcons[key],x+8,y+8,12,statColors[key])
    c:label(x+25,y+4,w-31,20,G.recordTitles[key],12,"sub")
    c:label(x+10,y+24,w-20,h-29,digits(value),h==54 and 16 or 17,value and statColors[key] or "dim")
end

function G.compactStatTitle(x,y,w,key,title,tint)
    local label=c:label(x+15,y,w-15,17,title,11,"sub","CENTER")
    local group=15+math.min(w-15,label:GetStringWidth())
    c:icon(G.statIcons[key],x+(w-group)/2,y+3,11,tint)
end

local function battle(m,y,history,showGain)
    local height=history and 55 or 54
    c:art(scenic(m.map),X,y,212,height,"white",-4,.45)
    c:art("MapFade",X+136,y,76,height,"card",-3)
    local badgeWidth=resultBadge(X+10,y+6,height-12,m.result)
    local left=22+badgeWidth
    local honor=honorText(m)
    c:label(X+left,y+5,302-left,22,m.map,14,"text","LEFT",true)
    c:label(X+left,y+27,302-left,19,stamp(m.ended).."   •   "..clock(m.duration)..(m.joinedLate and " • Late" or ""),12,"sub")

    local function stat(x,w,key,title,value)
        local color=statColors[key] or "mint"
        G.compactStatTitle(X+x,y+6,w,key,title,color)
        c:label(X+x,y+23,w,24,value or "—",14,color,"CENTER")
    end
    c:art("Strip",X+538,y+11,1,32,"track")
    if history then
        c:label(X+310,y+5,220,22,combat(m),13,"sub")
        c:label(X+310,y+27,220,19,"Queue "..clock(m.wait and m.wait>0 and m.wait).."   •   "..signed(m.rp).." RP",12,"sub")
        local gain=repText(m)
        if gain then
            c:label(X+552,y+5,116,22,statText("honorGained",honor).." honor",13,"sub","CENTER")
            c:label(X+552,y+27,116,19,gain,12,statColors.repGained,"CENTER")
        else
            stat(552,116,"honorGained","Honor",honor)
        end
    else
        stat(308,68,"killingBlows","KB",m.killingBlows)
        stat(376,72,"honorableKills","HK",m.honorableKills)
        stat(448,74,"deaths","Deaths",m.deaths or m.observedDeaths)
        local width=showGain and 116 or 174
        stat(552,width,"honorGained","Honor",honor)
        if showGain then
            stat(552+width,width,"repGained","Reputation",m.repGained and "+"..digits(m.repGained))
        end
        stat(900-width,width,"rp","Rank points",signed(m.rp))
    end
    c:icon("Right",X+W-32,y+18,18,"mint")
    c:hit(X,y,W,height,function() openMatch(m) end,"Open the full scoreboard and equipment")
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
local function entry(y,icon,title,sub,right,tint)
    c:card(X,y,W,49,math.floor(y/55)%2==1 and "card" or "dark")
    c:badge(icon,X+9,y+7,35,tint or "blue")
    c:label(X+58,y+4,W-276,21,title,14)
    c:label(X+58,y+25,W-276,19,sub,12,"sub")
    c:label(X+W-210,y+8,190,32,right,14,tint or "mint","RIGHT")
end
local function metric(i,y,count,icon,title,value,tint,target,tip)
    local x,w=grid(i,count)
    local valueColor=statColors[tint]
    c:metric(x,y,w,64,icon,title,value,nil,valueColor or tint,valueColor)
    c:hit(x,y,w,64,target and function() show(target) end,tip)
end
local function rate(games,wins)
    if games and wins and games>0 and wins<=games then return fmt("%.0f%%",100*wins/games) end
    return "—"
end

-- Only All time can use the client's cumulative counters. Keep the
-- denominator for saved win rates limited to decided matches.
local function battleRecord(summary,scene)
    if period==5 then
        local games,wins=mapTotals(scene)
        if games and wins and wins>=0 and wins<=games then
            return wins,games-wins,rate(games,wins),games,true
        end
    end
    return summary.w,summary.l,summary.rate,summary.n,false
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
    local found
    for i,v in ipairs(d.favorites) do
        if v==id then found=i; break end
    end
    if found then table.remove(d.favorites,found) else table.insert(d.favorites,1,id) end
    if d==P.d then P.itemIndicators.refresh() end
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
    if price.baseOwned and price.sealOwned then
        c:label(x-24,center-11,172,22,"Both items owned",12,"mint","RIGHT")
        return
    end
    local honor=character().honor
    local marks=balances[price.mark]
    local lowHonor=honor and honor<price.honor
    local lowMarks=marks and marks<price.marks
    local money=(price.money or 0)>0
    local short=P.cfg.showShort~=false and not money and (lowHonor or lowMarks)
    local hasCost=price.honor>0 or price.marks>0
    local y=center-((short or money) and 19 or 11)
    if price.honor>0 then
        c:label(x-24,y,86,22,digits(price.honor),13,lowHonor and "red" or statColors.honorGained,"RIGHT")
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
function G.component(x,y,w,id,title,color,price,owned)
    c:item(x,y,18,id)
    local detail=statText("honorGained",digits(price.honor)).." honor"
    if owned then
        c:art("Strip",x+2,y+2,14,14,"bg",2,.78)
        c:icon("Check",x+2,y+2,14,"mint"):SetDrawLayer("ARTWORK",3)
        detail="|cff60e8c1Owned|r"
    end
    c:label(x+21,y,w-21,18,title.."   "..detail,11,color)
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
            local background,tint,status="active","mint"
            if gear.scope=="ranks" then
                local rank=(profile or P).rank
                if not rank then
                    background,tint,status="raised","sub","Rank unavailable"
                elseif e.rank==rank then
                    background,tint,status="49381f","gold","Current rank"
                elseif e.rank<rank then
                    status="Earned"
                else
                    background,tint,status="raised","sub","Locked"
                end
            end
            c:art("Strip",x,y,width,24,background,-4):SetTexCoord(.25,.75,.25,.75)
            local arrow=c:icon("Right",x+9,y+6,12,tint)
            if not group.closed then arrow:SetTexCoord(0,1,1,1,0,0,1,0) end
            c:label(x+29,y,width-(status and 159 or 39),24,group.title,12,tint)
            if status then c:label(x+width-130,y,120,24,status,11,tint,"RIGHT") end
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
            local upgrade=e.base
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
                G.component(textX,line,183,e.base.id,"Rare","blue",price.base,price.baseOwned)
                G.component(textX+190,line,151,e.seal[1],"Seal","violet",price.seal,price.sealOwned)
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
    c:label(X+16,93,420,21,(name or "Reputation unavailable")..(tier and "   •   "..tier or ""),13,name and statColors.repGained or "sub","LEFT",true)
    if progress then progressBar(c,X+16,121,356,progress,amount or "Maximum standing",repFill) end
    for i,t in ipairs({"Statistics","Match history"}) do
        link(X+(i-1)*133,161,124,t,gear.tab==i,function() choose("tab",i) end)
    end
    c:label(X+W-290,161,284,30,periods[period],12,"sub","RIGHT")
    local a=A.summary(period,profile).byMap[map] or A.empty
    local gain=repText(a)
    if gain then
        c:label(X+W-216,106,200,30,gain,16,statColors.repGained,"RIGHT",true)
        c:label(X+W-216,86,200,20,"Reputation gained",12,"sub","RIGHT")
    end
    if gear.tab==2 then
        G.matches(a.matches,209)
    else
        local w,l,winRate,games,lifetime=battleRecord(a,scene)
        metric(0,211,3,"Battle",lifetime and "Lifetime games" or "Games",digits(games),"blue")
        metric(1,211,3,"Ranks",lifetime and "Lifetime win rate" or "Win rate",winRate,"mint")
        metric(2,211,3,"Clock","Average queue",clock(a.q>0 and a.wait/a.q),"sub")
        metric(0,287,3,"Honor","Honor / hour",digits(a.hour),"honorGained")
        metric(1,287,3,"Ranks","Rank points / hour",digits(a.rpHour),"mint")
        metric(2,287,3,"History","Wins and losses",w.."W   "..l.."L","blue")
        header(X,371,W,"Personal bests")
        local best,objectives={},a.objectives
        for k,m in pairs(a.best) do best[k]=A.stat(m,k) end
        for i,k in ipairs(A.records) do
            local x,w=grid(i-1,5)
            G.recordCard(x,404,w,62,k,best[k])
        end
        header(X,476,W,"My objectives   •   "..periods[period])
        local stats={}
        for name,value in pairs(objectives) do stats[#stats+1]=name.."  "..digits(value) end
        table.sort(stats)
        if #stats==0 then c:label(X,508,W,28,"No named objective stats recorded in this period.",13,"sub") end
        for i=1,math.min(10,#stats) do
            local x,w=grid((i-1)%3,3)
            local y=508+math.floor((i-1)/3)*28
            c:card(x,y,w,25)
            c:label(x+8,y,w-16,25,stats[i],12,"mint")
            c:hit(x,y,w,25,nil,table.concat(stats,"|n"))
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
    if section("maps","Battlegrounds","Season") then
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
    local note=digits(#items)..(#items==1 and " starred item" or " starred items")
    if total.unknown>0 then note=note.."   •   "..total.unknown.." unpriced • known costs only" end
    c:label(x+194,14,W-418,30,note,12,total.unknown>0 and "gold" or "sub","RIGHT")

    -- Keep both groups on the same baselines without taking space from the item list.
    local split=288
    local step=(W-224-split)/#markOrder
    c:card(x,47,split-8,93,"card")
    c:card(x+split,47,W-224-split,93,"nav")
    c:art("Strip",x+12,76,split-32,1,"track",-2)
    c:art("Strip",x+split+10,76,W-224-split-20,1,"track",-2)
    c:label(x+12,78,69,25,"Total",13,"text")
    c:label(x+12,106,69,25,"Missing",13,"sub")
    local function column(left,w,label,n,gap,scene)
        local pos=x+left
        local center=pos+w/2
        local required=n>0
        local honor=label=="Honor"
        local offset=(scene or honor) and 24 or 0
        local title=c:label(pos+offset,50,w-offset,25,label,12,required and "text" or "dim","CENTER")
        if offset>0 then
            -- Center the icon and the measured text as a single heading.
            local iconX=math.floor(center-(24+title:GetStringWidth())/2)
            if scene then
                c:item(iconX,53,19,markIDs[scene],nil,false,true)
                c:hit(iconX+20,50,pos+w-iconX-20,25,nil,mapNames[scene].." marks")
            else
                c:icon("Honor",iconX,54,17,"gold")
            end
        end
        c:label(pos,78,w,25,required and digits(n) or "—",15,
            not required and "dim" or honor and statColors.honorGained or "text","CENTER")
        if required and gap==0 then
            c:icon("Check",center-8,111,16,"mint")
            c:hit(pos,106,w,25,nil,"You have enough "..(scene and mapNames[scene].." marks" or label:lower())..".")
        elseif required and gap then
            c:art("Strip",pos+8,107,w-16,23,"gold",-1,.12)
            c:label(pos,106,w,25,digits(gap),14,"gold","CENTER")
        else
            c:label(pos,106,w,25,required and "?" or "—",13,"dim","CENTER")
            if required then c:hit(pos,106,w,25,nil,"Balance unavailable for this character.") end
        end
    end
    column(84,108,"Honor",total.honor,missing(total.honor,d.honor))
    column(192,84,"Marks",total.marks,sum)
    for i,scene in ipairs(markOrder) do
        column(split+(i-1)*step,step,({"AV","AB","WSG","DI"})[i],total.byMark[markIDs[scene]] or 0,gaps[scene],scene)
    end
end
function G.entries(book,favorites)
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
        note="Epic set pieces by specialization   •   Prices exclude owned components"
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
    return entries or {},headline,note
end
local function browse(book)
    local favorites=sources(book)
    local x=X+224
    local entries,headline,note=G.entries(book,favorites)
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
    rows(filtered,favorites and 149 or 89,gear.scope=="ranks" or gear.scope=="sets" or gear.scope=="favorites")
end

function G.banner(scene,title,note,reserved)
    c:art(scene or "Dusk",X,14,W,94,"white",-6)
    c:art("Strip",X,14,W,94,"bg",-5,.42)
    c:label(X+18,31,W-36-(reserved or 0),32,title,21,"text","LEFT",true)
    c:label(X+18,65,W-36-(reserved or 0),24,note,13,"sub","LEFT",true)
end
function G.rankGoal(s)
    local r=profile or P
    local nextRank=r.rank and r.rank+1
    local title,progress="Rank rewards","Rank progress unavailable"
    local reward,estimate
    if nextRank and ranks[nextRank] then
        title,reward="Next reward",ranks[nextRank]
        progress="Unlocks at Rank "..nextRank
        if r.threshold and r.step then
            local remaining=math.max(0,r.threshold-r.step)
            progress=digits(remaining).." RP to Rank "..nextRank
            if s.rpHour and s.rpHour>0 then
                local minutes=math.ceil(60*remaining/s.rpHour)
                estimate=fmt("~%dh %02dm in battle",math.floor(minutes/60),minutes%60)
            end
        end
    elseif r.rank==14 then
        title,progress="Rank 14","Highest rank reached"
    end
    return title,progress,reward,estimate
end
function G.mapEntries(s,details)
    local maps,names={},{}
    for _,name in ipairs(A.maps(s)) do names[scenic(name)]=name end
    for i,scene in ipairs(markOrder) do
        local name=names[scene] or mapNames[scene]
        local entry={scene=scene,name=name,id=markIDs[scene],summary=s.byMap[name] or A.empty}
        if P.design then entry.marks=balance(scene) end
        if details then
            entry.wins,entry.losses,entry.rate,entry.games,entry.lifetime=battleRecord(entry.summary,scene)
            entry.faction,entry.tier,entry.rep,entry.detail,entry.amount=profileRep(scene)
        end
        maps[i]=entry
    end
    return maps
end
local function overview()
    local s=A.summary(period,profile)
    local won,lost,winRate,battles,lifetime=battleRecord(s,"All")
    local function panel(x,y,w,h,color,layer,alpha)
        c:art("Strip",x,y,w,h,color,layer,alpha):SetTexCoord(.25,.75,.25,.75)
    end
    local title,progress,reward,estimate=G.rankGoal(s)

    -- Dusk is 4:1. Keep the duel between the text and the period picker.
    local artWidth=86*4
    local artX=X+W-176-artWidth
    panel(X,12,W,86,"nav",-7)
    c:art("Dusk",artX,12,artWidth,86,"white",-6,.85)
    c:art("MapFade",artX,12,96,86,"nav",-5):SetTexCoord(1,0,0,1)
    c:art("MapFade",artX+artWidth-54,12,54,86,"nav",-5)
    c:icon("Ranks",X+16,24,18,"gold")
    -- Fit each divider to the rendered text, including large period totals.
    local function line(x,y,height,size,fields)
        local right=artX+64
        for i,field in ipairs(fields) do
            local width=math.max(1,right-x)
            local label=c:label(x,y,width,height,field[1],size,field[2],"LEFT",true)
            if i<#fields then
                local gap=10
                width=math.min(width,math.ceil(label:GetStringWidth())+2)
                label:SetSize(width,height)
                panel(x+width+gap,y+3,1,height-6,"506887",-3)
                x=x+width+gap*2+1
            end
        end
    end
    line(X+43,18,26,18,{{title,"text"},reward and {reward,"gold"}})
    line(X+16,45,21,13,{{progress,"gold"},estimate and {estimate,"sub"}})
    local periodGain=repText(s)
    line(X+16,68,22,12,{
        {digits(battles).." battles","sub"},{fmt("%.1f h timed",s.sec/3600),"sub"},
        {digits(s.h).." honor",statColors.honorGained},{signed(s.rp).." RP","sub"},
        periodGain and {periodGain,statColors.repGained}
    })
    c:hit(X,12,W-176,86,function() show(8) end,"Open rank rewards. Estimates use the selected period and exclude queue time.")
    panel(X,109,W,64,"card",-5)
    local function summaryStat(i,icon,title,value,tint,target,tip)
        local x,w=grid(i,6)
        if i>0 then panel(x-5,120,1,42,"track",-3) end
        c:icon(icon,x+10,121,13,tint)
        c:label(x+29,117,w-30,20,title,11,"sub")
        c:label(x+10,137,w-15,29,value,20,(i==2 or icon=="Honor") and tint or "text")
        c:hit(x,109,w,64,function() show(target) end,tip)
    end
    summaryStat(0,"History","Wins / losses",won.." / "..lost,"gold",3,"Completed battles • "..winRate.." wins")
    summaryStat(1,"Battle",lifetime and "Lifetime games" or "Games",digits(battles),"blue",3,
        lifetime and "Battlegrounds played from WoW Statistics." or "Battles in match history • "..periods[period])
    summaryStat(2,"Ranks",lifetime and "Lifetime win rate" or "Win rate",winRate,"mint",2,
        lifetime and "Lifetime wins from WoW Statistics." or "Wins among decided battles • "..periods[period])
    summaryStat(3,"Honor","Honor / hour",digits(s.hour),statColors.honorGained,2,"Honor per hour of personal battle time. Includes marked estimates when scores are missing.")
    summaryStat(4,"Ranks","RP / hour",digits(s.rpHour),"mint",2,"Completed battles with known rank gains.")
    summaryStat(5,"Clock","Battles / hour",s.sec>0 and fmt("%.1f",s.timed*3600/s.sec) or "—","blue",2,"Timed battles per hour of play, excluding queues.")
    header(X,182,W,"Battlegrounds","View all  ›",function() show(2) end)
    for i,entry in ipairs(G.mapEntries(s,true)) do
        local scene,map,a=entry.scene,entry.name,entry.summary
        local wins,mapRate,played,fromStats=entry.wins,entry.rate,entry.games,entry.lifetime
        local tier,rep,detail,amount=entry.tier,entry.rep,entry.detail,entry.amount
        local x,w=grid(i-1,4)
        panel(x,212,w,202,"card",-6)
        c:art(scene,x,212,w,54,"white",-5):SetTexCoord(.03,.97,.14,.86)
        panel(x,212,w,54,"bg",-4,.38)
        panel(x,238,w,28,"bg",-3,.50)
        c:label(x+11,238,w-33,28,map,14,"text","LEFT",true)
        c:icon("Right",x+w-21,246,11,"sub")
        if played>0 then
            local col=math.floor((w-12)/3)
            local function stat(j,key,label,value,tint)
                local left=x+6+j*col
                G.compactStatTitle(left,271,col,key,label,key=="games" and "blue" or "mint")
                c:label(left,288,col,23,value,15,tint,"CENTER")
            end
            stat(0,"games","Games",digits(played),"text")
            stat(1,"wins","Wins",digits(wins),"text")
            stat(2,"winRate","Win rate",mapRate,"mint")
        else
            c:label(x,271,w,40,"No games played",12,"sub","CENTER")
        end
        panel(x+11,315,w-22,1,"track",-3)
        if a.hour or a.rpHour then
            -- Center each icon and its rendered value together, even for zero rates.
            local half=w/2
            local function hourly(left,icon,value,tint)
                local size,gap=13,5
                local width=half-size-gap-8
                local label=c:label(left+4+size+gap,319,width,23,value,12,tint,"CENTER")
                local group=size+gap+math.min(width,label:GetStringWidth())
                c:icon(icon,left+(half-group)/2,324,size,tint)
            end
            hourly(x,"Honor",a.hour and digits(a.hour).."/h" or "—",statColors.honorGained)
            hourly(x+half,"Ranks",a.rpHour and digits(a.rpHour).." RP/h" or "—","mint")
        else
            c:label(x,319,w,23,"No timed battles",11,"dim","CENTER")
        end
        panel(x,346,w,68,"nav",-4)
        if rep then
            local gain=repText(a)
            c:label(x+11,360,w-(gain and 118 or 22),18,tier,12,statColors.repGained)
            if gain then c:label(x+w-107,360,96,18,gain,12,statColors.repGained,"RIGHT") end
            progressBar(c,x+11,380,w-22,rep,amount or "Maximum standing",repFill)
        else
            c:label(x,346,w,68,"Reputation unavailable",11,"sub","CENTER")
        end
        c:hit(x,212,w,202,function()
            gear={scene=scene,map=map,back=0,detail=true,tab=1}
            offset=0
            P.refresh()
        end,map.."|n"..(fromStats and "Lifetime record • " or "Match history • ")..periods[period].."|n"..(detail or "Open map statistics"))
    end
    header(X,425,W,"Recent battles","History  ›",function() show(3) end)
    if s.n==0 then c:label(X,460,W,35,"No battles in this time range.",13,"sub") end
    for i=1,math.min(3,s.n) do
        local m=s.matches[i]
        local y=457+(i-1)*58
        panel(X,y,W,54,"card",-5)
        battle(m,y,false,s.repGained~=nil)
    end
end
local function mapView()
    local s=A.summary(period,profile)
    link(X,14,124,"Statistics",true,function() end)
    link(X+133,14,124,"Match history",false,function() mapFilter=nil; show(3) end)
    metric(0,82,3,"Clock","Average queue",clock(s.q>0 and s.wait/s.q or nil),"blue",nil,"Average of known queue times.")
    metric(1,82,3,"Battle","Final blows per death",s.d>0 and fmt("%.2f",s.k/s.d) or "—","killingBlows",nil,"Calculated from complete scoreboards.")
    metric(2,82,3,"Honor","Battle honor",s.sec>0 and digits(s.h) or "—","honorGained",nil,"Timed matches only. Uses observed gains if scoreboard honor is unavailable.")
    header(X,150,W,"Personal bests")
    for i,k in ipairs(A.records) do
        local m=s.best[k]
        local x,w=grid(i-1,5)
        G.recordCard(x,179,w,54,k,m and A.stat(m,k))
        if m then c:hit(x,179,w,54,function() openMatch(m) end,m.map.." • "..stamp(m.ended).."   Open battle") end
    end
    local queued=P.cfg.farmQueue~=false
    c:label(X,241,W-260,26,"Battleground comparison   •   "..periods[period],16)
    for i,title in ipairs({"Battle only","With queue"}) do
        c:button(X+W-246+(i-1)*126,238,120,30,title,function()
            P.cfg.farmQueue=i==2
            P.refresh()
        end,queued==(i==2)).tip=title
    end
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
        local _,_,winRate,games,lifetime=battleRecord(a,scene)
        local rates=queued and a.farm or a
        local values={map,digits(games),winRate,clock(a.q>0 and a.wait/a.q or nil),digits(rates.hour),digits(rates.rpHour)}
        for j,col in ipairs(columns) do
            local n=j==5 and (rates.honorN or rates.timed) or j==6 and rates.rpN
            c:label(X+col[2],y,col[3],n and 35 or 58,values[j],13,j==5 and statColors.honorGained or j==6 and "mint" or "text",j==1 and "LEFT" or "RIGHT")
            if n then c:label(X+col[2],y+35,col[3],18,n..(n==1 and " match" or " matches"),11,"sub","RIGHT") end
        end
        c:hit(X,y,W,58,function()
            if not markIDs[scene] then mapFilter=map; show(3); return end
            gear={scene=scene,map=map,back=offset,detail=true,tab=1}
            offset=0
            P.refresh()
        end,map.."|n"..(lifetime and "Lifetime games and wins." or "Recorded games and wins.")..
            "|n"..(queued and "Rates require a known wait and reward in the same completed match." or "Rates exclude queues.")..
            "|nOpen statistics and match history")
    end)
    for i,key in ipairs({"hour","rpHour"}) do
        local map,rate,ties=A.bestFarm(s,key,queued)
        local x,w=grid(i-1,2)
        local text=map and ((ties>1 and ties.." maps tied" or map).."  •  "..digits(rate).."/h")
            or (queued and "No positive rate with a known wait" or "No positive rate recorded")
        c:card(x,562,w,60,"raised")
        c:icon(i==1 and "Honor" or "Ranks",x+12,573,16,i==1 and "gold" or "mint")
        c:label(x+38,568,w-48,21,i==1 and "Best for honor" or "Best for rank points",13,i==1 and "gold" or "mint")
        c:label(x+38,590,w-48,24,text,14,map and "text" or "sub")
        c:hit(x,562,w,60,nil,"Highest recorded hourly rate for this period. Check the sample sizes above."..
            (queued and "|nIncludes time in queue. Missing waits are excluded." or "|nExcludes time in queue."))
    end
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
        c:card(X,y,W,55)
        battle(matches[i],y,true)
    end)
end
local function detail()
    local m=selected or character().matches[#character().matches]
    if not m then list(0,82,55,1,nil,"Finish your first battle to see both teams here."); return end
    c:label(X,16,W,36,"Battlegrounds   ›   Match history   ›   "..m.map,16,"sub")
    c:card(X,82,W,96)
    c:art(scenic(m.map),X+W-320,82,320,96,"white",-4,.5)
    c:art("MapFade",X+W-320,82,132,96,"card",-3):SetTexCoord(1,0,0,1)
    local left=28+resultBadge(X+14,96,43,m.result)
    local gain=repText(m)
    if gain then c:label(X+370,93,138,26,gain,15,statColors.repGained,"RIGHT") end
    c:label(X+left,93,368-left,26,m.map,18,"text")
    local length=clock(m.duration)..(m.joinedLate and " • Late join • "..clock(A.playTime(m)).." played" or " played")
    local level=m.joinedLate and "" or "   •   Level "..val(m.level)
    c:label(X+left,119,514-left,23,stamp(m.ended).."   •   "..length.."   •   "..clock(m.wait and m.wait>0 and m.wait).." queue"..level,13,"sub")
    local totals=table.concat({combat(m),statText("damageDone",digits(m.damageDone)).." damage",
        statText("healingDone",digits(m.healingDone)).." healing",
        statText("honorGained",honorText(m)).." honor",signed(m.rp).." RP"},"   •   ")
    c:label(X+15,145,W-30,24,totals,12)
    c:hit(X+14,145,W-28,25,nil,"KB means killing blows, HK includes shared honorable kills, D means deaths and RP means rank points.|n"..A.honorTip(m))
    local fromStats=historyReturn and not historyReturn.state and historyReturn.page~=3
    c:button(X+W-200,96,184,32,fromStats and ("Back to "..pages[historyReturn.page]) or "Back to history",function()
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
    local stats={}
    for name,value in pairs(m.objectives or {}) do stats[#stats+1]=name.."  "..digits(value) end
    table.sort(stats)
    c:card(X,277,W,36,"nav")
    c:label(X+12,277,100,36,"My objectives",13,"mint")
    local label=c:label(X+120,277,W-301,36,#stats>0 and table.concat(stats,"   •   ") or "Unavailable",13,"sub")
    UI.fitHudText(label,13,#stats.." stats • Hover for details")
    c:hit(X,277,W-177,36,nil,#stats>0 and table.concat(stats,"|n") or "No named personal stats recorded for this match.")
    local events=m.events or {}
    c:button(X+W-171,279,167,32,view.timeline and "Close timeline" or "Timeline  ("..#events..")",function()
        view.timeline=not view.timeline
        offset=0
        P.refresh()
    end,view.timeline).tip="Toggle match timeline"
    if view.timeline then
        local start=m.duration and m.ended-m.duration
        list(#events,323,36,1,function(i,y)
            local event=events[i]
            local when=event.at and (start and event.at>=start and clock(event.at-start) or date("%H:%M:%S",event.at)) or "—"
            c:card(X,y,W,33,i%2==1 and "card" or "nav")
            c:label(X+12,y,84,33,when,13,"mint")
            c:label(X+98,y,W-112,33,event.text,13)
            c:hit(X,y,W,33,nil,(event.at and stamp(event.at).."|n" or "")..event.text)
        end,"No battleground announcements recorded.")
        return
    end
    local sections={}
    local function extra(title,info,item) sections[#sections+1]={title,info,item} end
    for _,r in ipairs(m.items or {}) do extra("Match reward","× "..r.count,r.id) end
    for id,n in pairs(m.rewards or {}) do
        local data=read(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo,id)
        extra(data and read(function() return data.name end) or "Currency "..id,signed(n))
    end
    for _,v in ipairs(m.markers or {}) do extra(v.name,v.state) end
    local roster=m.rows or {}
    if view.team~=1 then
        local subset={}
        for _,r in ipairs(roster) do
            if r.faction==3-view.team then subset[#subset+1]=r end
        end
        roster=subset
    end
    local cols={
        {"Player",14,150,"name"},{"Final blows",168,86,"killingBlows"},{"HK",258,52,"honorableKills"},
        {"Deaths",315,58,"deaths"},{"Damage",378,104,"damageDone"},{"Healing",488,104,"healingDone"},
        {"Honor",598,105,"honorGained"}
    }
    local function cells(y,row)
        for j,col in ipairs(cols) do
            local key=col[4]
            local color="sub"
            if row then color=row[key]==nil and "dim" or statColors[key] or "text" end
            c:label(X+col[2],y,col[3],29,row and val(row[key]) or col[1],row and 13 or 12,color,j==1 and "LEFT" or "RIGHT")
        end
    end

    cells(318)
    local meanings={"Player name. Blue marks Alliance and red marks Horde.","Hits that finished off an opponent.",
        "Honorable kills include shared credit.","How many times the player died.","Total damage dealt.","Total healing done.","Honor reported on the scoreboard."}
    for i,col in ipairs(cols) do
        c:hit(X+col[2],318,col[3],29,nil,meanings[i])
    end
    list(#roster+#sections,350,34,1,function(i,y)
        local r=roster[i]
        c:card(X,y,W,31,i%2==1 and "card" or "nav")
        if r then
            c:art("Tile",X+3,y+3,4,25,r.faction==1 and "blue" or r.faction==0 and "red" or "sub")
            cells(y,r)
            local function perMinute(n)
                return n and m.duration and m.duration>0 and digits(math.floor(n*60/m.duration)) or "—"
            end
            c:hit(X,y,W,31,nil,(r.name or "Player").." • Per match minute: "..statText("damageDone",perMinute(r.damageDone)).." damage, "..statText("healingDone",perMinute(r.healingDone)).." healing. Uses full battle duration.")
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
function P.world.navigate(tab,guid,keepProfile)
    if guid and not keepProfile then profile,profileKey=nil,nil end
    P.world.filter=guid
    view.world=tab
    show(6)
end
function P.world.searchChanged()
    if P.design then return I.searchChanged() end
    offset=0
    P.refresh()
end
local function worldPage()
    P.world.dashboard(c,X,W,character(),list,G.banner,stamp,view.world)
end
function G.pingControls()
    local f=P.window
    local slider=f.pingSlider
    if not slider then
        slider=CreateFrame("Slider",nil,f.body)
        f.pingSlider=slider
        slider:SetOrientation("HORIZONTAL")
        slider:SetSize(380,24)
        slider:SetPoint("TOPLEFT",X+225,-350)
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
            P.cfg.pingVolume=level
            self.caption:SetText(level.."%")
        end)
    end
    c:card(X,340,W,45)
    c:label(X+16,340,205,45,"Ping volume",14)
    slider.caption=c:label(X+W-95,340,75,45,(P.cfg.pingVolume or 100).."%",14,"mint","RIGHT")
    slider:SetValue(P.cfg.pingVolume or 100)
    slider:Show()
end

function G.panelSettings(group)
    local cfg,i=P.cfg,group.panel
    local current=L.area()
    local function action(fn)
        return function() fn(); P.render(); P.refresh() end
    end
    local function switch(x,y,w,title,on,fn,tip)
        c:label(x,y,w-96,42,title,14,"text")
        c:label(x+w-92,y,42,42,on and "On" or "Off",13,on and "mint" or "sub","RIGHT")
        c:card(x+w-38,y+12,38,19,on and "mint" or "track",-3)
        c:card(x+w-(on and 16 or 35),y+15,13,13,on and "bg" or "sub",-2)
        c:hit(x,y,w,42,action(fn),tip or title)
    end
    local function choices(y,title,values,selected,key)
        c:label(X+20,y,144,36,title,14)
        local span=300/#values
        for n,v in ipairs(values) do
            c:button(X+164+(n-1)*span,y,span-5,36,v[1],action(function()
                cfg[key]=v[2]
            end),selected==v[2]).tip=v[1]
        end
    end
    local enabled=({not cfg.hidden,cfg.showAnnouncements~=false,cfg.nearby~=false})[i]
    c:card(X,124,480,i==1 and 494 or i==2 and 466 or 322)
    c:icon(group.icon,X+20,143,16,"mint")
    c:label(X+46,139,414,24,"PANEL",12,"mint")
    switch(X+20,170,440,"Enable "..group.name,enabled,function()
        if i==1 then cfg.hidden=enabled
        elseif i==2 then cfg.showAnnouncements=not enabled
        else cfg.nearby=not enabled end
    end)
    c:art("Strip",X+20,223,440,1,"track")
    if i==1 then
        switch(X+20,237,440,"Reputation bar",cfg.showReputation,function() cfg.showReputation=not cfg.showReputation end)
        switch(X+40,279,420,"Hide Exalted",cfg.hideExalted,function() cfg.hideExalted=not cfg.hideExalted end)
        for n,scene in ipairs(markOrder) do
            switch(X+40,321+(n-1)*42,420,mapNames[scene],cfg.reputationMaps[scene]~=false,function()
                cfg.reputationMaps[scene]=cfg.reputationMaps[scene]==false
            end)
        end
        c:label(X+20,494,440,24,"Show faction progress and rep gained. Hover for rep per hour.",13,"sub")
        c:art("Strip",X+20,531,440,1,"track")
        c:label(X+20,538,440,24,"Click to cycle the view for each battleground",13,"sub")
        for n,scene in ipairs(markOrder) do
            local x=X+20+(n-1)*110
            local map=mapNames[scene]
            local mode=L.viewFor(map)
            c:label(x,562,104,18,({"AV","AB","WSG","DI"})[n],11,"sub","CENTER")
            c:button(x,581,104,28,L.views[mode],action(function()
                local nextMode=L.nextView(mode)
                L.rememberView(map,nextMode)
                if P.d.live and scenic(P.d.live.map)==scene then P.view=nextMode end
            end)).tip=map.." • Click to cycle HUD view"
        end
    elseif i==2 then
        c:label(X+20,239,440,28,"Alert placement",14)
        c:label(X+20,272,440,24,"Choose Inline, Attached or Separate in Edit HUD.",13,"sub")
        c:label(X+20,300,440,24,"Outside battlegrounds, alerts use a separate panel.",13,"sub")
        c:art("Strip",X+20,339,440,1,"track")
        switch(X+20,350,440,"Open announcement ring on hover",cfg.ringHover==true,function()
            cfg.ringHover=not cfg.ringHover
        end)
        c:label(X+20,396,440,24,"Hover over the action icon for 0.5s, or instantly in combat.",13,"sub")
        switch(X+20,430,440,"Mouse-only callout wheel",cfg.wheelMouseOnly,function()
            cfg.wheelMouseOnly=not cfg.wheelMouseOnly
        end)
        c:label(X+20,474,440,24,"Keep 1–5 and C free. Changes apply outside combat.",13,"sub")
        switch(X+20,507,440,"Hide when empty",cfg.alertHideEmpty,function()
            cfg.alertHideEmpty=not cfg.alertHideEmpty
        end)
        c:label(X+20,551,440,24,"Hide the header and mute button until a call appears.",13,"sub")
    else
        choices(240,"Visible rows",{{"4",4},{"6",6},{"8",8},{"10",10}},cfg.worldRows or 8,"worldRows")
        switch(X+20,292,440,"Kill on Sight only",cfg.onlyKos,function() cfg.onlyKos=not cfg.onlyKos end)
        switch(X+20,346,440,"Hide when empty",cfg.worldHideEmpty,function() cfg.worldHideEmpty=not cfg.worldHideEmpty end)
    end
    local right=X+496
    if i==2 then
        c:card(right,460,W-496,130)
        c:label(right+20,471,400,24,"INSTANCE CHAT",12,"mint")
        switch(right+20,497,W-536,"Announce missing buffs",cfg.buffReminder,function()
            cfg.buffReminder=not cfg.buffReminder
        end)
        c:label(right+20,545,400,24,"Post once, 10 seconds before the battleground starts.",13,"sub")
    end
    c:card(right,124,W-496,322)
    c:label(right+20,139,400,24,enabled and "SHOW IN" or "SHOW IN WHEN ENABLED",12,"mint")
    for n,area in ipairs(L.areas) do
        local id=area[1]
        switch(right+20,170+(n-1)*52,W-536,area[2]..(current==id and "   •   Current" or ""),
            L.enabled(i,id),function() L.toggleArea(cfg,i,id) end,area[2].." • "..group.name)
    end
end

-- Store feedback by sound, since dashboard redraws reuse button frames.
G.previewPress={}
function G.playButton(x,y,w,key,play)
    local down=G.previewPress[key]
    local mid=x+w/2
    c:card(x,y,w,31,down and "mint" or "raised",-3)
    c:icon("Play",mid-23,y+8+(down and 1 or 0),15,down and "bg" or "mint")
    c:label(mid-3,y+(down and 1 or 0),36,31,"Play",13,down and "bg" or "text")
    local function press()
        local token={}
        G.previewPress[key]=token
        play()
        P.refresh()
        C_Timer.After(.4,function()
            if G.previewPress[key]~=token then return end
            G.previewPress[key]=nil
            if P.window:IsShown() and page==11 then P.refresh() end
        end)
    end
    c:hit(x,y,w,31,press)
    return press
end
local function settings()
    local group=view.settings
    local section=G.settingsSection(group)
    local title=group.sections and group.name.."  •  "..section.name or group.name
    c:card(X,14,W,94,"dark",-7)
    c:art(group.banner,X+W-376,14,376,94,"white",-6)
    c:art("MapFade",X+W-376,14,152,94,"dark",-5):SetTexCoord(1,0,0,1)
    c:badge(group.icon,X+18,37,48,"mint")
    c:label(X+82,29,470,32,title,20)
    c:label(X+82,62,470,26,section.note,13,"sub")
    if group.panel and (not group.sections or section.name=="Panel") then return G.panelSettings(group) end
    local options={}
    if group.panel==3 then
        options=P.world.settings(section.name)
    elseif group==G.tools then
        options={
            {"History","Match export","Copy your match history into a spreadsheet.","Export CSV",function() run("export") end},
            {"Clock","Start a new session","Reset the session counters. Your saved matches are safe.","Start",function() run("session") end},
            {"Ledger","Diagnostics",fmt("%d of 60 summaries saved  •  %d unavailable game events",
                #P.d.performance,#P.unavailable),"Open report",G.diagnostics},
        }
    elseif section.name=="Ping sounds" then
        G.pingControls()
        options={
            {UI.panelIcons[2],"Player calls","Ping for player calls in battleground chat.",P.cfg.playerPing and "On" or "Off",function() P.cfg.playerPing=not P.cfg.playerPing end},
            {"Maps","Game objective updates","Ping for assaults, captures, defenses and flag updates.",P.cfg.gamePing and "On" or "Off",function() P.cfg.gamePing=not P.cfg.gamePing end},
            {UI.panelIcons[2],"Ping sound","Mute or unmute alert pings. Also available on the HUD.",P.announcementsMuted() and "Off" or "On",P.toggleAnnouncementAudio},
            {UI.panelIcons[2],"Play ping","Check the ping at the selected volume.","Play",P.playPingSample},
        }
    elseif group.name=="Equipment" then
        for _,v in ipairs({
            {"showGain","Item upgrades","Show item-level gains over equipped gear."},
            {"showShort","Currency shortages","Display missing honor and marks."},
            {"remember","Remember filters","Save Gear filters for each character."},
            {"itemIndicators","PvP item indicators","Show PvP tooltips, favorite stars and spec icons in bags and at vendors."},
        }) do
            local key=v[1]
            options[#options+1]={"Gear",v[2],v[3],P.cfg[key]==false and "Off" or "On",function()
                P.cfg[key]=P.cfg[key]==false
                if key=="itemIndicators" then P.itemIndicators.refresh() end
            end}
        end
    end
    list(#options,120,55,1,function(i,y)
        local o=options[i]
        local action=o[5] and function()
            o[5]()
            if P.window:IsShown() then P.refresh() end
            P.render()
        end
        local toggle=o[4]=="On" or o[4]=="Off"
        local tint=action and o[4]~="Off" and "mint" or "dim"
        entry(y,o[1],o[2],o[3],action and "" or o[4],tint)
        if toggle then
            local on=o[4]=="On"
            local x,top=X+W-56,y+15
            c:label(x-42,top,34,19,o[4],13,on and "mint" or "sub","RIGHT")
            c:card(x,top,38,19,on and "mint" or "track",-3)
            c:card(x+(on and 22 or 3),top+3,13,13,on and "bg" or "sub",-2)
            if o[6] then
                c:hit(X,y,W-204,49,action)
                G.playButton(X+W-200,y+9,84,o[6],function() P.world.play(o[6]) end)
                c:hit(X+W-112,y,112,49,action)
            else c:hit(X,y,W,49,action) end
        elseif o[5]==P.playPingSample then
            local press=G.playButton(X+W-162,y+9,144,"ping",o[5])
            c:hit(X,y,W-164,49,press)
        elseif action then
            c:hit(X,y,W-164,49,action)
            c:button(X+W-162,y+9,144,31,o[4],action)
        end
    end,nil,622)
    if group==G.tools and #P.designs>1 then
        c:label(X,312,W,28,"Interface design",16,"text")
        c:label(X,342,W,22,"Switch outside combat. All designs share your matches, settings and HUD layout.",13,"sub")
        local cols=math.min(4,#P.designs)
        local compact=#P.designs>12
        local step=compact and 63 or #P.designs>8 and 84 or 100
        local height=step-(compact and 6 or 10)
        for i,choice in ipairs(P.designs) do
            local x,w=grid((i-1)%cols,cols)
            local y=378+math.floor((i-1)/cols)*step
            local active=choice==(P.design or P.designs[1])
            local colors=choice.palette or {}
            local accent=colors.accent or colors.mint or "60e8c1"
            c:card(x,y,w,height,colors.nav or "101929",-5)
            c:rect(x+5,y,w-10,3,accent,-4)
            c:icon(choice.icon,x+15,y+(compact and 8 or 18),22,accent)
            c:label(x+48,y+(compact and 4 or 14),w-82,compact and 25 or 30,choice.displayTitle or choice.title,17,colors.text or "f2f6ff")
            if active then c:icon("Check",x+w-30,y+(compact and 11 or 21),16,accent) end
            c:label(x+16,y+(compact and 29 or step==84 and 45 or 51),w-32,24,choice.caption,13,colors.sub or "a9bcd4")
            c:hit(x,y,w,height,function() run("ui "..choice.key) end,
                active and "Current design" or "Switch to "..choice.title)
        end
    end
end
-- Field of Honor, quest IDs 96912–96921. Wowhead's Forever PvP overview
-- lists objectives and rank rewards through week 8. Prefer live counts.
G.weeks={
    {"Win 10 duels",500,"Duels"},
    {"Complete 3 Warsong Gulch battles",500,"WSG battles"},
    {"Kill 25 enemy players in Warsong Gulch",500,"WSG kills"},
    {"Complete 3 Arathi Basin battles",750,"AB battles"},
    {"Kill 25 enemy players in Arathi Basin",750,"AB kills"},
    {"Complete 3 Darkspear Islands battles",750,"DI battles"},
    {"Kill 25 enemy players on Darkspear Islands",750,"DI kills"},
    {"Kill 25 players in the Gurubashi Arena battle ring",1000,"Arena kills"},
    {"Alterac Valley",nil,"Alterac Valley"},
    {"Gadgetzan",nil,"Gadgetzan"},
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
    return "—","sub"
end

-- Read once per dashboard refresh so the header and quest page agree.
function G.readQuests()
    local rows,active,completed,unknown={},nil,0,false
    local tips={}
    for i,week in ipairs(G.weeks) do
        local status,color,description,done=G.questStatus(96911+i)
        rows[i]={status=status,color=color,description=description}
        if done then completed=completed+1
        elseif status=="Unknown" then unknown=true
        elseif not profile and status~="—" then
            active=i
            tips[#tips+1]="Week "..i.." • "..(description or week[1]).."|n"..status
        end
    end
    G.questRows=rows
    G.questSummary=profile and "Log in to check progress" or unknown and "Progress unavailable"
        or completed.." / "..#G.weeks.." completed"
    if active then rows[active].current=true end
    return rows,active,completed,unknown,tips
end
function G.questHeader(ui,x,width)
    local rows,active,completed,unknown,tips=G.readQuests()
    local title=active and "PvP Quest  •  Week "..active or "PvP Quests"
    ui:icon("Field",x+14,14,13,"gold")
    ui:label(x+32,10,width-44,21,title,11,"sub")
    if active then
        local row=rows[active]
        local progress=row.status=="Ready to turn in" and "Ready" or row.status
        local valueWidth=progress=="In progress" and 80 or 68
        ui:label(x+14,32,width-34-valueWidth,27,G.weeks[active][3],12,"text")
        ui:label(x+width-14-valueWidth,32,valueWidth,27,progress,valueWidth==80 and 12 or 14,"mint","RIGHT")
    else
        local status=profile and "Log in to check" or unknown and "Unavailable" or completed==#G.weeks and G.questSummary or "—"
        ui:label(x+14,32,width-28,27,status,13,completed==#G.weeks and "mint" or "sub")
    end
    table.insert(tips,1,"Field of Honor • "..G.questSummary)
    tips[#tips+1]="Click to open PvP Quests"
    return ui:hit(x+1,4,width-2,62,function() show(9) end,table.concat(tips,"|n"))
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
        local data=G.questRows[i]
        local status,color,description=data.status,data.color,data.description
        local y=169+(i-1)*41
        if data.current then G.selection(X,y,W,38)
        else c:card(X,y,W,38,i%2==1 and "card" or "raised") end
        row(y,tostring(i),description or week[1],status,color,week[2] and "+"..week[2] or "—",14)
        if description then c:hit(X,y,W,38,nil,description) end
    end
    c:label(X+W-320,12,320,32,G.questSummary,16,"mint","RIGHT")
    c:label(X,586,W,26,"A dash means the quest is missing from your log or the rank point reward is unconfirmed. New quests unlock weekly.",13,"sub")
end

local renderers={overview,mapView,history,detail,[6]=worldPage,[9]=G.questPage,[11]=settings}
local nav={}
P.nav=nav
-- Historical pages are driven by their data. Live equipment and
-- reputation pages retain their periodic refresh.
local displayed
local function source()
    if gear then return A.detailRevision or 0 end
    if page<=3 then return A.summary(period,profile) end
    if page==4 then return A.detailRevision or 0 end
    if page==6 then return P.world.revision end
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
    local menu=openDropdown("periodMenu","periodButton",overview and W-161 or railX-X,145,#periods,overview and 77 or 76)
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
                if key=="world" then P.world.filter=nil end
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
            local active=m==(selected or data[#data])
            if active then G.selection(railX,y,204,30) end
            local inset=14+resultBadge(railX+6,y+3,24,m.result)
            c:label(railX+inset,y,200-inset,30,m.map,12,active and "mint" or "sub")
            c:hit(railX,y,204,30,function()
                selected=m
                view.timeline=nil
                offset=0
                P.refresh()
            end,stamp(m.ended).."   •   "..m.map)
            y=y+32
        end
        return
    end
    if page==6 then
        options("World PvP",{"Encounters","Kill on Sight","Rivals"},"world","Battle",{"Field","Graveyard","Players"})
        return
    end
    heading("Time range","Clock")
    G.dropdownPanel(c,railX,y,204,32,"raised")
    c:label(railX+12,y,160,32,periods[period],13)
    c:icon("Right",railX+181,y+9,14,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
    f.periodButton=c:hit(railX,y,204,32,togglePeriod)
    y=y+44
    heading("Battlegrounds","Season")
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
            local tab=page==3 and 2 or gear and gear.tab or 1
            if page==3 then page=2; mapFilter=nil end
            gear={detail=true,tab=tab,scene=scene,map=map,back=0}
            P.refresh()
        end,map)
        y=y+35
    end
    y=y+8
    if page==3 or gear and gear.tab==2 then
        options("Result",{"All results","Victories","Defeats"},"result","Scoreboard",{"History","Ranks","Close"})
    end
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
    menu:SetPoint("TOPLEFT",f.selectorX,-f.selectorBottom-6)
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
                    selected,mapFilter,P.world.filter=nil,nil,nil
                    local state
                    if gear and gear.scope=="favorites" then
                        state={scope="favorites"}
                    elseif gear and gear.detail then
                        state={detail=true,scene=gear.scene,map=gear.map,tab=gear.tab,back=0}
                    end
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
function G.book(state)
    gear=state
    if not gear.transient and P.cfg.remember~=false then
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
    return P.rewards.browser(d.team or P.team,reputationIDs,markIDs,markOrder)
end
I.catalog={open=G.book,logic=G,entries=G.entries,selectedClass=selectedClass,classIndex=classIndex,
    classNames=classNames,slots=slots,tierNames=tierNames,coins=coins,requirement=requirement,vendor=vendor,favorite=favorite}
function G.render(f)
    if gear.detail then
        c:button(X+W-184,14,184,32,"Back to "..pages[page],function()
            if f.classMenu then f.classMenu:Hide() end
            offset,gear=gear.back,nil
            P.refresh()
        end)
        return mapDetail()
    end
    local book=G.book(gear)
    local k=classIndex[selectedClass()]
    G.dropdownPanel(c,railX,14,204,44,"raised")
    c:label(railX+12,14,160,k and 21 or 44,classNames[k] or "All classes",13,classColors[k] or "text")
    if k then c:label(railX+12,36,160,19,gear.spec or "All specs",12,"sub") end
    c:icon("Right",railX+181,29,14,"sub")
    f.classButton=c:hit(railX,14,204,44,toggleClass,"Filter by class or specialization")
    browse(book)
end

function G.rankTip(tip,remaining,amount,left)
    if remaining and remaining>0 then
        local rate=A.summary(5,profile).rpHour
        if rate and rate>0 then
            local minutes=math.ceil(60*remaining/rate)
            tip=tip..fmt("|nEstimated battle time   %dh %02dm",math.floor(minutes/60),minutes%60)
                .."|nBased on "..digits(rate).." rank points/hour across recorded battles. Excludes queues."
        end
    end
    if amount then
        tip=tip.."|n"..(profile and "Last saved weekly RP: " or "Weekly RP: ")..amount.." • "..digits(left).." remaining"
    end
    return tip
end

function P.openHome()
    show(P.design and 0 or 1)
end

-- No shared window geometry or page renderers. Only the data and the actions
-- that mutate the live model cross the boundary to a sibling addon.
function G.snapshot()
    local d,r=character(),profile or P
    local s=A.summary(period,profile)
    local title,progress,reward,estimate=G.rankGoal(s)
    local amount,left=weekly(r)
    local remaining=r.threshold and r.step and math.max(0,r.threshold-r.step)
    local tip=remaining and digits(remaining).." rank points remaining" or "Rank progress unavailable"
    if r.rank and r.rank>=14 then tip,remaining="Highest rank reached",nil end
    local characters={}
    for key,entry in pairs(P.db.characters) do
        characters[#characters+1]={team=entry.team,name=displayName(entry,key),selected=entry==d,
            choose=function()
                if entry==character() then P.refresh(); return end
                profile,profileKey=nil,nil
                if entry~=P.d then profile,profileKey=entry,key end
                gear,selected,mapFilter,P.world.filter=nil,nil,nil,nil
                I.characterChanged()
            end}
    end
    table.sort(characters,function(a,b) return a.name<b.name end)
    local rows=G.readQuests()
    for i,row in ipairs(rows) do
        row.week,row.title=i,row.description or G.weeks[i][1]
        local points=G.weeks[i][2]
        row.reward=points and "+"..digits(points).." RP" or "—"
    end
    return {
        name=displayName(d,profileKey or P.key),characters=characters,d=d,offline=not not profile,
        session=P.design.sessionRecap and not profile and A.summary(1) or nil,openTeams=openTeams,
        period=period,periods=periods,setPeriod=function(i) period=i; I.periodChanged() end,
        rank=r.rank,step=r.step,threshold=r.threshold,honor=d.honor,rp=d.rp,weekly=amount,
        rankTip=G.rankTip(tip,remaining,amount,left),
        goal={title=title,progress=progress,reward=reward,estimate=estimate},
        s=s,maps=G.mapEntries(s,true),digits=digits,stamp=stamp,clock=clock,honorText=honorText,
        record=function(summary,scene)
            local w,l,rate,n,lifetime=battleRecord(summary,scene)
            return n,w,l,rate,lifetime
        end,
        quests=rows,questSummary=G.questSummary,questMap=G.openQuestMap,run=run,diagnostics=G.diagnostics,
    }
end

local function profileHeader(f)
    f.selectorX,f.selectorBottom=10,selectorY+selectorHeight
    local ui,d,r=f.profileUI,character(),profile or P
    local name=displayName(d,profileKey or P.key)
    ui:begin()
    local sky=factionSky[d.team]
    local art=ui:art(sky or "Citadel",sidebarWidth,0,dashboardWidth-sidebarWidth,71,"white",-7)
    if sky then art:SetTexCoord(0,1,.28,.70) end
    ui:art("Strip",sidebarWidth,0,dashboardWidth-sidebarWidth,71,"bg",-6,sky and .68 or .38)
    for _,x in ipairs({sidebarWidth+268,sidebarWidth+480,sidebarWidth+680,dashboardWidth-48}) do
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
    ui:label(sidebarWidth+24,11,78,24,"Rank "..val(r.rank),16)
    local amount,left=weekly(r)
    if amount then
        local week=ui:label(sidebarWidth+102,11,146,24,"Weekly RP "..amount,11,"mint","RIGHT")
        UI.fitHudText(week,11,"Week "..amount)
    end
    local tip,remaining=rankProgress(ui,sidebarWidth+24,39,224,r)
    tip=G.rankTip(tip,remaining,amount,left)
    f.rankInfo=ui:hit(sidebarWidth+21,4,230,62,nil,tip)
    for i,v in ipairs({{"Honor","Honor",d.honor,statColors.honorGained},{"Ranks","Rank points",d.rp,"mint"}}) do
        local x=sidebarWidth+282+(i-1)*101
        ui:icon(v[1],x,14,13,v[4])
        ui:label(x+17,10,70,21,v[2],11,"sub")
        ui:label(x,32,85,27,digits(v[3]),16,v[4])
    end
    f.questInfo=G.questHeader(ui,sidebarWidth+480,200)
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

function G.navigation()
    c:art("Strip",sidebarWidth-1,0,1,642,"track")
    local function heading(y,title)
        c:label(22,y-26,84,20,title,11,"dim")
        c:art("Strip",108,y-16,sidebarWidth-130,1,"track")
    end
    local rowHeight,childHeight=32,26
    local y=98
    local function navigation(index,name,icon,active,action,tip,expandable)
        if active then G.selection(10,y,navWidth,rowHeight) end
        c:icon(icon,24,y+7,18,active and "mint" or "sub")
        c:label(54,y,navWidth-(expandable and 68 or 48),rowHeight,name,14,active and "text" or "sub")
        if expandable then
            local arrow=c:icon("Right",176,y+10,12,active and "mint" or "dim")
            if active then arrow:SetTexCoord(0,1,1,1,0,0,1,0) end
        end
        nav[index]=c:hit(10,y,navWidth,rowHeight,action,tip)
        y=y+rowHeight
    end
    heading(y,"PvP")
    for _,i in ipairs({1,2,6,8,9}) do
        local icon=i==2 and "Season" or i==6 and "Battle" or i==9 and "Ledger" or pages[i]
        local active=page==i or i==2 and (page==3 or page==4)
        navigation(i,pages[i],icon,active,function() show(i) end,hints[i]~="" and hints[i] or nil)
    end
    y=y+26
    heading(y,"SETTINGS")
    for i,group in ipairs(G.settingsGroups) do
        local active=page==11 and view.settings==group
        navigation(10+i,group.name,group.icon,active,function()
            view.settings=group
            show(11)
        end,group.name,group.sections)
        if active and group.sections then
            c:art("Strip",33,y,1,#group.sections*childHeight,"track")
            for _,section in ipairs(group.sections) do
                local selected=section==G.settingsSection(group)
                if selected then c:art("Disc",30,y+10,7,7,"mint") end
                c:label(54,y,132,childHeight,section.name,13,selected and "mint" or "sub")
                c:hit(42,y,152,childHeight,function()
                    group.selected=section
                    offset=0
                    P.refresh()
                end,section.name)
                y=y+childHeight
            end
        end
    end
    c:button(14,594,navWidth-8,38,"Edit HUD",function() L.open(page==11 and view.settings.panel or 1) end,true).tip="Edit HUD"
end

function P.refresh()
    -- Dashboard hit regions are pooled and may now belong to another player.
    P.world.dropdown:Hide()
    local f=P.window
    if f.pingSlider then f.pingSlider:Hide() end
    P.last=time()
    P.metrics.pages=P.metrics.pages+1
    capacity=nil
    if P.design then return I.draw(f,G.snapshot()) end
    I.restore(f,dashboardWidth,642+profileHeight,profileHeight)
    if page~=6 or gear then P.world.filter=nil end
    if page~=6 or gear or view.world~=2 then P.world.search:Hide() end
    displayed=source()
    profileHeader(f)
    c:begin()
    f.sourceRail:Hide()
    G.navigation()

    X,W=sidebarWidth+248,720
    if not gear and page==1 then
        X,W=sidebarWidth+24,944
        local x=X+W-161
        G.dropdownPanel(c,x,39,145,32,"raised")
        c:label(x+12,39,100,32,periods[period],13)
        c:icon("Right",x+118,48,14,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
        f.periodButton=c:hit(x,39,145,32,togglePeriod)
    elseif gear and not gear.detail or not gear and (page==11 or page==9) then
        X,W=sidebarWidth+24,944
    else
        G.sidebar(f)
    end
    if gear then G.render(f)
    else renderers[page]() end
    if not capacity and f.rowSlider then f.rowSlider:Hide() end
    c:finish()
end
function P.render()
    if L.draft then return L.update() end
    if P.d.live and not P.minimap:IsShown() then P.minimap:Show() end
    if P.minimap.dimmed~=(not not P.uiHidden) then
        P.minimap.dimmed=not not P.uiHidden
        P.minimap:SetAlpha(P.uiHidden and .65 or 1)
    end
    hud()
    -- Resolve the parent first so the tracker binds click targets at its final position.
    local afterTracker=P.cfg.callAttached and P.cfg.callDock and P.cfg.callDock.parent==3
    if P.cfg.callAttached and not afterTracker then L.place(P.announcementPanel,2,P.cfg) end
    P.world.draw()
    if afterTracker then L.place(P.announcementPanel,2,P.cfg) end
    refreshTeams()
    if not P.window:IsShown() then return end
    if P.design then
        if I.changed() then P.refresh() end
        return
    end
    local periodic=gear or page==1 or page==8 or page==9
    if displayed~=source() or periodic and time()-P.last>=4 then P.refresh()
    elseif time()-(P.window.headerAt or 0)>=4 then profileHeader(P.window) end
end
function P.place()
    for i,frame in ipairs({P.hud,P.announcementPanel}) do
        frame.ui.panelWidth=L.width(i,P.cfg)
        frame:SetWidth(frame.ui.panelWidth)
    end
    if P.world and P.world.panel and not P.world.pinned then P.world.panel:ClearAllPoints() end
    L.place(P.hud,1,P.cfg)
    L.place(P.announcementPanel,2,P.cfg)
end
toggle=function()
    if P.window:IsShown() then P.window:Hide()
    elseif P.design then show(-1)
    else show(page==4 and 3 or page) end
end
-- Temporary visibility is independent of the saved gameplay panel preference.
local function toggleUI()
    if L.draft then L.close(false) end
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
    layer(UI.panelIcons[1],24,0,1,.90,.63)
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
        if key=="RightButton" then toggleUI()
        elseif #P.designs>1 and read(IsShiftKeyDown) then run("ui")
        else toggle() end
    end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
        GameTooltip:SetText("Forever PvP")
        GameTooltip:AddLine("Left-click for journal",1,1,1)
        GameTooltip:AddLine(P.uiHidden and "Right-click to show Forever PvP" or "Right-click to hide Forever PvP",1,1,1)
        if #P.designs>1 then GameTooltip:AddLine("Shift-click to choose a design",1,1,1) end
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
function P.openBattleSettings()
    view.settings=G.settingsGroups[1]; show(11,P.design and 1 or nil)
end

function P.setup()
    P.initDesign()
    if P.design then page=0 end
    P.itemIndicators.setup(markIDs,markOrder)
    local h=fixedPanel("ForeverPvPHUD",O.hudWidth,140)
    P.hud=h
    UI.hudLayer(h,1)
    h.ui=UI.canvas(h,true)
    local calls=fixedPanel("ForeverPvPAnnouncements",O.announcementWidth,O.announcementHeaderHeight)
    P.announcementPanel=calls
    calls.ui=UI.canvas(calls,true)
    UI.hudLayer(calls,1)
    calls:Hide()
    P.place()
    h:SetScript("OnMouseUp",function(_,b)
        if b=="RightButton" then P.openBattleSettings() end
    end)
    local f=panel("ForeverPvPWindow",dashboardWidth,642+profileHeight)
    P.window=f
    f.pingSlider=false
    f.slotMenu=false
    f.classMenu=false
    f.periodMenu=false
    f.characterMenu=false
    f:SetScript("OnHide",function()
        P.world.dropdown:Hide()
        if f.slotMenu then f.slotMenu:Hide() end
        if f.classMenu then f.classMenu:Hide() end
        if f.periodMenu then f.periodMenu:Hide() end
        if f.characterMenu then f.characterMenu:Hide() end
    end)
    local body=CreateFrame("Frame",nil,f)
    body:SetPoint("TOPLEFT",0,-profileHeight)
    body:SetSize(dashboardWidth,642)
    f.body=body
    P.world.setup(fixedPanel)
    L.setup(panel,drawHUD,drawCalls,openTeams)
    f.profileUI=UI.canvas(f,true)
    c=UI.canvas(body); f.ui=c
    f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); f:Hide()
    local width,height=UIParent:GetWidth(),UIParent:GetHeight()
    if width and height then f:SetScale(math.min(1,(width-20)/dashboardWidth,(height-20)/(642+profileHeight))) end
    f.navFill=box(f,0,0,sidebarWidth,642+profileHeight,"nav")
    f.rowSlider=false
    f.sourceRail=box(body,sidebarWidth,0,232,642,"nav")
    f.sourceRail:Hide()
    table.insert(UISpecialFrames,"ForeverPvPWindow")
    -- Escape can restore the dashboard when it closes the editor.
    table.insert(UISpecialFrames,"ForeverPvPLayout")
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,delta)
        if P.design then I.scroll(delta) elseif capacity then scroll(-delta) end
    end)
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
    P.copy.heading:SetTextColor(UI.rgb("text"))
    P.copy.edit:SetTextColor(UI.rgb("text"))
    P.copy.heading:SetText(title)
    P.copy:Show(); P.copy.edit:SetText(table.concat(out,"\n")); P.copy.edit:SetFocus(); P.copy.edit:HighlightText()
end
local function export()
    local out={"timestamp,map,result,seconds,queue,kb,hk,deaths,damage,healing,honor,netRP,personalSeconds,joinedLate,reputation,honorSource,observedHonor"}
    for _,m in ipairs(P.d.matches) do
        local r={m.ended,'"'..m.map:gsub('"','""')..'"',m.result}
        for _,k in ipairs({"duration","wait","killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained","rp"}) do
            r[#r+1]=A.stat(m,k) or ""
        end
        r[#r+1]=A.playTime(m) or ""
        r[#r+1]=m.joinedLate and 1 or 0
        r[#r+1]=m.repGained or ""
        r[#r+1]=m.honorGained and "scoreboard" or m.matchHonor and "estimated" or ""
        r[#r+1]=m.observedHonor or ""
        out[#out+1]=table.concat(r,",")
    end
    copyReport("Match CSV selected  •  Copy and paste into a file",out)
end
function G.diagnostics()
    local keys={"events","widgets","pois","scores","batches","scans","rosters","renders","requests","restricted","chatFailures","chatAttempts","chatEchoes","chatReadable","chatHidden","chatMatched","summaries","pages"}
    local out={"minute,"..table.concat(keys,",")}
    local log=P.d.performance
    for i=#log,1,-1 do
        local row=log[i]
        local values={date("%Y-%m-%d %H:%M:%S",row.at)}
        for _,k in ipairs(keys) do values[#values+1]=row[k] or 0 end
        out[#out+1]=table.concat(values,",")
    end
    if #P.unavailable>0 then
        out[#out+1]=""
        out[#out+1]="Unavailable game events"
        for _,name in ipairs(P.unavailable) do out[#out+1]=name end
    end
    copyReport("Forever PvP 0.3.119  •  Performance per minute, newest first",out)
end
SLASH_FOREVERPVPCONTROL1="/fpvp"
SlashCmdList.FOREVERPVPCONTROL=function(input)
    local cmd=input:match("^(%S*)")
    if cmd=="threats" then return P.world.diagnose() end
    if cmd=="edit" then
        if L.draft then L.close(false) else L.open() end
        return
    end
    if L.draft and cmd~="minimap" then
        if cmd=="live" then return L.close(false,true) end
        print("Forever PvP • Save or cancel your HUD changes first.")
        return
    end
    if P.uiHidden and cmd=="export" then P.uiHidden=nil end
    if cmd=="" then toggle()
    elseif cmd=="live" then return dismissSummary()
    elseif cmd=="session" then P.startSession()
    elseif cmd=="hud" then P.cfg.hidden=not P.cfg.hidden
    elseif cmd=="minimap" then P.resetMinimap()
    elseif cmd=="testalert" then
        local m=P.d.live or alertSample
        if P.uiHidden or (P.d.live and not L.visible(2)) or P.cfg.showAnnouncements==false or m.result or m.ended then
            print("Forever PvP • Battle Alerts is hidden here. Check Settings → Battle Alerts → Panel.")
            return
        end
        local samples={Basin="Farm 3 incoming",Pines="EFC mid",Isles="Ship 3 incoming",Frost="TP 3 incoming"}
        local text=samples[O.scene(m.map)]
        if not text or not O.report(m,text,nil,nil,"test") then
            print("Forever PvP • No test alert is available for this map.")
        end
    elseif cmd=="ui" then
        local key=input:match("^ui%s+(%S+)")
        if not key then
            if #P.designs==1 then print("Forever PvP • Enable an optional Forever PvP interface in the AddOns list."); return end
            view.settings=G.tools
            show(P.design and 12 or 11)
        elseif P.selectDesign(key) then
            P.openHome()
        end
    elseif cmd=="debug" then view.settings=G.tools; show(11,P.design and 8 or nil)
    elseif cmd=="settings" then show(11)
    elseif cmd=="export" then export()
    elseif cmd=="gear" then show(8)
    else print("/fpvp  •  hud, settings, ui, debug, testalert, threats, edit, live, session, gear, export") end
    P.render()
end
