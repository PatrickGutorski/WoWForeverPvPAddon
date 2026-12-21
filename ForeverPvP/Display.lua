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
    f:SetScript("OnDragStart",function(self) if self~=P.hud or not P.cfg.lock then self:StartMoving() end end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        if self==P.hud then
            local x,y=self:GetCenter()
            P.cfg.x=x-UIParent:GetWidth()/(2*self:GetScale())
            P.cfg.y=self:GetTop()-UIParent:GetHeight()/(2*self:GetScale())
            P.place() -- Restore the top anchor after WoW chooses a drag anchor.
        end
    end)
    local bg=box(f,0,0,w,h,.032,.054,.084,.94); bg:SetAllPoints()
    bg:SetColorTexture(.043,.071,.125,.99)
    return f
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
local function tiles(c,y,items)
    local w=96
    for i,t in ipairs(items) do
        local x=10+(i-1)*102
        c:card(x,y,w,53,"raised")
        c:label(x,y+5,w,22,t[2],17,t[3],"CENTER")
        c:label(x,y+27,w,20,t[1],11,"sub","CENTER")
        if t[4] then c:hit(x,y,w,53,nil,t[4]) end
    end
    return y+60
end
local bannerHeight,stripHeight=74,20
local stripY=bannerHeight-stripHeight
local function gainStrip(c,y,honor,rp,elapsed,battle,timer,tint)
    local iconY=y+(stripHeight-14)/2
    local hint=battle and " gained in this battle. Hourly rate uses your time in this match."
        or " gained this session. Hourly rate includes queues and idle time."
    local function metric(x,icon,title,gain,tint)
        local rate=gain and elapsed and elapsed>0 and math.floor(gain*3600/elapsed+.5)
        c:icon(icon,x,iconY,14,tint)
        c:label(x+20,y,56,stripHeight,gain and "+"..digits(gain) or "—",13,tint)
        c:label(x+78,y,63,stripHeight,rate and digits(rate).."/h" or "—",11,"sub","RIGHT")
        c:hit(x,y,142,stripHeight,nil,title..hint)
    end
    c:art("Strip",0,y,320,stripHeight,(battle or y==stripY) and "bg" or "card",-4,.87)
    c:art("Tile",159,iconY,1,14,"track",-2)
    if timer then
        c:icon("Clock",10,iconY,14,tint)
        c:label(30,y,120,stripHeight,timer,timer:find("^AFK") and 11 or 13,tint)
        if P.inactiveRemaining and tint=="red" and timer:find("^PvP!") then
            c:hit(10,y,142,stripHeight,nil,"Inactive debuff • Enter PvP combat before it expires.")
        elseif timer:find("^AFK") then
            c:hit(10,y,142,stripHeight,nil,"Estimated time to auto-AFK based on observed activity. The server may remove you earlier.")
        end
        metric(169,"Honor","Honor",honor,"gold")
    else
        metric(10,"Honor","Honor",honor,"gold")
        metric(169,"Ranks","Rank points",rp,"mint")
    end
end
-- Indexed by the character's home faction (0 Horde, 1 Alliance).
local reputationIDs={
    Frost={[0]=729,730}, Pines={[0]=889,890},
    Basin={[0]=510,509}, Isles={[0]=2798,2799},
}
local function progressBar(c,x,y,width,progress,amount)
    c:bar(x,y,width,16,progress,"84622f",.78)
    c:label(x+8,y,width-108,16,amount,11,"white","LEFT",true)
    c:label(x+width-100,y,92,16,fmt("%.1f%%",progress*100),11,"white","RIGHT",true)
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
    progressBar(c,30,y+2,279,progress,amount or "Maximum standing")
    c:hit(11,y,298,20,nil,name.." • "..standing)
    return y+24
end
local markIDs={Frost=20560,Basin=20559,Pines=20558,Isles=274895}
local function markCount(id)
    return read((C_Item and C_Item.GetItemCount) or GetItemCount,id,false,false,false,false)
end
local markOrder={"Frost","Basin","Pines","Isles"}
local function rankHeader(c,d)
    local maximum=P.rank and P.rank>=14
    local pct=maximum and 1 or fraction(P.step,P.threshold)
    if pct then pct=math.max(0,math.min(1,pct)) end
    c:label(10,3,73,24,"Rank "..val(P.rank),16)
    local start=P.rank and P.rank>=10 and 87 or 77
    for i=0,9 do
        local x=start+i*6
        c:art("Strip",x,11,4,10,"track",-2)
        local fill=math.min(1,(pct or 0)*10-i)
        if fill>0 then c:art("Strip",x,11,4*fill,10,"mint",-1) end
    end
    c:label(start+66,3,65,24,pct and fmt("%.1f%%",pct*100):gsub("%.0%%","%%") or "—",12,"mint","LEFT",true)
    c:hit(10,3,start+118,24,nil,maximum and "Maximum rank" or
        (pct and digits(P.step).." / "..digits(P.threshold).." rank points to next rank" or "Rank progress unavailable"))
    c:icon("Honor",10,32,14,"gold")
    local honor=digits(d.honor)
    local x=76+math.max(0,#honor-5)*9
    c:label(29,29,x-36,20,honor,12,"gold")
    c:hit(10,29,x-18,20,nil,"Current honor")
    c:art("Strip",x-8,32,1,14,"track")
    for _,scene in ipairs(markOrder) do
        local id=markIDs[scene]
        local count=digits(markCount(id))
        local width=math.max(17,#count*8+3)
        c:item(x-2,30,18,id,nil,false,true)
        c:label(x+16,29,width,20,count,11,"text","LEFT",true)
        x=x+16+width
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
    local roleNames={"Healers","Tanks","DPS","Unknown"}
    local roleColors={"mint","gold","sub","dim"}
    local byClass,folded
    local function byRank(a,b)
        if a.rank~=b.rank then return (a.rank or -1)>(b.rank or -1) end
        return a.name<b.name
    end
    local function group(rows)
        local teams={}
        local size=byClass and 10 or 4
        for s=1,2 do
            local t={counts={},roles={0,0,0,0},total=0}
            for j=1,size do t[j]={} end
            teams[s]=t
        end
        for _,p in ipairs(rows) do
            local t=teams[2-p.side]
            local k=classIndex[p.class] or 10
            local j=byClass and k or p.detected
            t.roles[p.detected]=t.roles[p.detected]+1
            if p.estimated then t.estimated=true end
            t.total=t.total+1
            t.counts[k]=(t.counts[k] or 0)+1
            t[j][#t[j]+1]=p
        end
        local lines={}
        for j=1,size do
            local n=math.max(#teams[1][j],#teams[2][j])
            if n>0 then
                local key=byClass and "class"..j or "role"..j
                lines[#lines+1]={heading=j,key=key}
                if not folded[key] then
                    for s=1,2 do table.sort(teams[s][j],byRank) end
                    for i=1,n do lines[#lines+1]={teams[1][j][i],teams[2][j][i]} end
                end
            end
        end
        return teams,lines
    end
    local teams,lines
    local function rebuild()
        teams,lines=group(P.teamMatch==match and seen or {})
        offset=math.max(0,math.min(offset,#lines-20))
    end
    local function details(p,k)
        local tip=p.name.."|n"..(names[k] or "Unknown class").." • "..(p.rank and "Rank "..p.rank or "Rank unavailable")
        tip=tip.."|n"..P.roles.labels[p.detected].." • "..p.confidence.."|n"..p.roleSource
        if p.damage and p.healing then
            tip=tip.."|nDamage  "..digits(p.damage).."    Healing  "..digits(p.healing)
            local total=p.damage+p.healing
            if total>0 then tip=tip..fmt("|nHealing share  %.1f%%",100*p.healing/total) end
        end
        if p.span and p.span>0 then
            tip=tip.."|nLast "..p.span.."s    "..digits(p.recentD).." damage    "..digits(p.recentH).." healing"
        end
        return tip
    end
    local function draw()
        local c=frame.ui
        c:begin()
        c:art(scenic(match.map),0,0,1160,54,"white",-6)
        c:art("Strip",0,0,1160,54,"bg",-5,.48)
        c:icon("Battle",17,15,24,"text")
        c:label(52,0,720,54,match.map,20,"text","LEFT",true)
        local function mode(class)
            byClass,offset=class,0
            P.cfg.teamByClass=class
            rebuild(); draw()
        end
        c:label(801,0,88,54,"Group by",13,"sub","RIGHT")
        c:button(902,11,90,32,"Role",function() mode(false) end,not byClass)
        c:button(998,11,94,32,"Class",function() mode(true) end,byClass)
        c:card(1112,10,34,34,"card")
        c:icon("Close",1120,18,18,"text")
        c:hit(1112,10,34,34,function() frame:Hide() end,"Close")
        c:card(12,65,1136,58,"card",-4)
        c:card(458,134,244,490,"nav",-4)
        c:label(458,136,244,32,"Class comparison",16,"text","CENTER")
        for i,k in ipairs(classes) do
            local y=169+(i-1)*50
            if filter==k then c:card(462,y,236,48,"active",-3) end
            c:label(494,y,172,22,names[i],13,colors[i],"CENTER")
            local maxCount=math.max(4,teams[1].counts[i] or 0,teams[2].counts[i] or 0)
            for s=1,2 do
                local n=teams[s].counts[i] or 0
                local w=84*n/maxCount
                local x=s==1 and 492 or 584
                local tint=s==1 and "blue" or "red"
                c:label(s==1 and 460 or 669,y+18,31,22,n,14,tint,"CENTER")
                c:art("Strip",x,y+27,84,5,"track",-2)
                if n>0 then c:art("Strip",s==1 and x+84-w or x,y+27,w,5,tint,-1) end
            end
            c:hit(462,y,236,48,function() filter=filter~=k and k or nil; draw() end,"Toggle "..names[i].." highlight")
        end
        for j,title in ipairs(roleNames) do
            local x=180+(j-1)*200
            if j>1 then c:art("Strip",x,77,1,34,"track",-2) end
            c:label(x+9,65,44,58,teams[1].roles[j],19,"blue","CENTER")
            c:label(x+53,65,94,58,title,14,roleColors[j],"CENTER")
            c:label(x+147,65,44,58,teams[2].roles[j],19,"red","CENTER")
        end
        for s,t in ipairs(teams) do
            local x=s==1 and 12 or 714
            local hx=s==1 and 12 or 988
            local tint=s==1 and "blue" or "red"
            c:label(hx,68,160,28,s==1 and "Alliance" or "Horde",18,tint,"CENTER")
            c:label(hx,96,160,21,t.total..(t.total==1 and " player" or " players"),12,"sub","CENTER")
            for i=1,20 do
                local l=lines[offset+i]
                if not l then break end
                local y=134+(i-1)*24
                local j,p=l.heading,l[s]
                if j then
                    c:card(x,y,434,24,s==1 and "142a44" or "321f30",-3)
                    local title=byClass and (names[j] or "Unknown class") or roleNames[j]
                    local tint=byClass and (colors[j] or "dim") or roleColors[j]
                    local key=l.key
                    c:icon(folded[key] and "Plus" or "Minus",x+7,y+6,12,tint)
                    c:label(x+24,y,220,24,title.."   "..#t[j],12,tint)
                    c:hit(x,y,434,24,function()
                        folded[key]=not folded[key]
                        rebuild(); draw()
                    end,(folded[key] and "Expand " or "Collapse ")..title)
                    c:label(x+261,y,90,24,byClass and "Role" or "Class",11,"sub")
                    c:label(x+360,y,60,24,"Rank",11,"sub","RIGHT")
                elseif p then
                    local k=classIndex[p.class]
                    local color=colors[k] or "dim"
                    local highlight=filter and filter==p.class
                    c:card(x,y,434,24,(highlight or p.own) and "active" or i%2==0 and "dark" or "nav",-3)
                    c:art("Strip",x+12,y+6,3,12,color)
                    c:label(x+23,y,p.own and 183 or 231,24,p.name,13,highlight and color or "text")
                    if p.own then c:label(x+211,y,44,24,"YOU",10,"mint") end
                    local info=byClass and P.roles.labels[p.detected] or names[k] or "—"
                    c:label(x+261,y,93,24,info..(p.estimated and " *" or ""),12,byClass and roleColors[p.detected] or color)
                    if p.rank then c:icon("Ranks",x+371,y+5,14,"gold") end
                    c:label(x+389,y,31,24,val(p.rank),13,p.rank and "gold" or "dim","RIGHT")
                    c:hit(x,y,434,24,nil,details(p,k))
                end
            end
        end
        if teams[1].estimated or teams[2].estimated then
            c:label(458,624,244,24,"* Estimated role",11,"gold","CENTER")
        end
        if #lines==0 then c:label(12,180,434,30,"Waiting for roster…",14,"sub","CENTER") end
        if #lines>20 then
            local function move(n) offset=math.max(0,math.min(#lines-20,offset+n)); draw() end
            c:button(12,621,88,24,"Previous",function() move(-16) end)
            c:label(104,621,215,24,fmt("%d–%d / %d",offset+1,offset+20,#lines),12,"sub","CENTER")
            c:button(326,621,120,24,"Next",function() move(16) end)
        end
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
            frame=panel("ForeverPvPTeams",1160,656)
            P.teams=frame
            frame.ui=UI.canvas(frame,true)
            frame:SetPoint("CENTER"); frame:SetFrameStrata("DIALOG")
            table.insert(UISpecialFrames,"ForeverPvPTeams")
            frame:EnableMouseWheel(true)
            frame:SetScript("OnMouseWheel",function(_,d)
                offset=math.max(0,math.min(#lines-20,offset-3*d))
                draw()
            end)
            frame:SetScript("OnHide",function() match,seen,teams,lines=nil,nil,nil,nil end)
        end
        local w,h=UIParent:GetWidth(),UIParent:GetHeight()
        if w and h then frame:SetScale(math.min(1,(w-20)/1160,(h-20)/656)) end
        match,offset,filter,lines=P.d.live,0,nil,nil
        byClass=P.cfg.teamByClass
        P.cfg.teamFolded=P.cfg.teamFolded or {}
        folded=P.cfg.teamFolded
        frame:Show()
        refresh()
    end
    return open,refresh
end
local openTeams,refreshTeams=composition()
local function hud()
    local f,d=P.hud,P.d
    O.beginCalls()
    if P.cfg.hidden and not P.preview then O.endCalls(); f:Hide(); return end
    P.metrics.renders=P.metrics.renders+1
    f:Show()
    local c=f.ui
    c:begin()
    local m=P.preview or d.live or P.summary
    local title=m and m.map or P.duel and "Duel" or P.encounter and "World PvP" or "Forever PvP"
    local live=m and not m.result
    local bars=live and m.bars
    local view=P.view==1 and 1 or (live and 2 or 3)
    local small=view==1
    local medium=view==2
    local timer,tint
    -- Folding only changes the content below the banner.
    local valley=live and scenic(title)=="Frost"
    local titleTop=(not live or bars or valley) and 3 or 9
    local banner=c:art(scenic(title),0,0,320,bannerHeight,"white",-6)
    local idle=not (m or P.duel or P.encounter)
    if idle then rankHeader(c,d)
    else c:label(10,titleTop,P.preview and 206 or 234,24,(P.preview and "Test • " or "")..title,16) end
    if m then
        local x,top=10,27
        local remaining=m==d.live and m.startsAt and math.ceil(m.startsAt-time())
        local countdown=remaining and remaining>0
        local waiting=m==d.live and m.waiting and not m.startsAt
        tint=countdown and (remaining<=10 and "red" or "gold") or waiting and "gold" or "mint"
        timer=countdown and (m.estimatedStart and "Est. " or "")..clock(remaining) or waiting and "Waiting" or clock(m.duration)
        if live and m==d.live and not countdown and not waiting then
            if P.inactiveRemaining then
                timer,tint="PvP! "..clock(P.inactiveRemaining),"red"
            elseif P.afkRemaining then
                timer="AFK est. "..clock(P.afkRemaining)
                tint=P.afkRemaining<=60 and "red" or "gold"
            end
        end
        if m.result then
            c:icon("Clock",x,top+3,13,tint)
            c:label(x+18,top,64,19,timer,12,tint)
            c:label(x+83,top,98,19,m.result,12,resultColor(m.result))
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
        tool(229,"Close",function() run("live") end,"End practice view")
    end
    local function switch()
        if live then
            P.view=small and 2 or 1
            if not P.preview then P.cfg.bgView=P.view end
        else
            P.view=small and 3 or 1
        end
        hud()
    end
    local tip=live and (small and "Show objectives" or "Collapse to Small") or "Expand or collapse"
    tool(258,small and "Plus" or "Minus",switch,tip)
    if live and not P.preview then tool(287,"Battle",openTeams,"Team composition")
    else tool(287,"Overview",toggle,"Open journal") end
    local y=bannerHeight+6
    local function row(a,b,color,icon)
        local x=12
        if icon then c:icon(icon,12,y+3,16,color); x=34 end
        c:label(x,y,(b and 174 or 309)-x,22,a,12,color or "sub")
        if b then c:label(178,y,130,22,b,12,"text","RIGHT") end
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
            banner:SetSize(320,timeY+stripHeight)
            y=timeY+stripHeight+6
        end
        gainStrip(c,timeY,honor,rp,elapsed,true,timer,tint)
        if valley then
            if small then O.avHeader(c,m) end
        elseif bars then
            if small or scenic(title)=="Dusk" then c:label(10,27,175,19,bars,12,"gold") end
        end
        local hasPanel=live and not small and scenic(title)~="Dusk"
        if hasPanel then y=O.draw(c,m,y) end
        if view==3 or (medium and not hasPanel) then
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
                    c:hit(12,y-22,295,22,nil,e.text)
                end
            end
        end
        if view==3 then
            local deaths=math.max(m.deaths or 0,m.observedDeaths or 0)
            y=tiles(c,y+5,{{"Final blows",value(m.killingBlows,"killingBlows"),"gold"},{"Honor kills",value(m.honorableKills,"honorableKills"),"mint","Honorable kills include shared credit."},{"Deaths",deaths>0 and deaths or value(m.deaths,"deaths"),"red"}})
            row("Damage",digits(value(m.damageDone,"damageDone")),nil,"Battle")
            row("Healing",digits(value(m.healingDone,"healingDone")),nil,"Plus")
            for n=1,10 do
                local v=m.stats and m.stats[n]
                if v and v~=0 then row("Objective "..n,val(v)) end
            end
            if m.result then
                row("Match honor",digits(honor),"gold","Honor")
                row("Net honor / RP",signed(m.net).." / "..signed(m.rp))
            end
            row("On this map",record(A.summary(5).byMap[m.map] or A.empty))
        end
    else
        if P.duel or P.encounter then row(GetRealZoneText(),clock(time()-(P.duel or P.encounter))) end
        for _,q in ipairs(P.queues) do
            c:card(10,y,300,30,q.ready and "active" or "card")
            c:icon("Clock",18,y+7,16,"mint")
            c:label(41,y,152,30,q.map,12,"text")
            c:label(194,y,106,30,q.ready and "Enter now" or clock(q.wait).." / "..clock(q.estimate),12,"mint","RIGHT")
            y=y+34
        end
    end
    if view==3 then
        if not live and P.threshold and P.threshold>0 and P.step and (not P.rank or P.rank<14) then
            local pct=math.min(1,P.step/P.threshold)
            local target=P.rank and "To rank "..(P.rank+1) or "Next rank"
            row(target..fmt("   %.1f%%",100*pct),digits(P.step).." / "..digits(P.threshold),"mint","Ranks")
            c:bar(12,y+2,296,5,pct,"mint")
            c:hit(12,y-22,296,30,nil,fmt("%.1f%% complete. %s rank points to go.",100*pct,digits(math.max(0,P.threshold-P.step))))
            y=y+14
        end
        if not live and P.cap and P.cap>0 then row("Weekly rank points",val(P.week).." / "..P.cap) end
        local s=A.summary(1)
        row("Session  "..clock(time()-P.start),s.w+s.l>0 and record(s) or nil,"sub","Clock")
        if live then
            row("Session honor",P.earned and "+"..digits(P.earned) or "—","gold","Honor")
        elseif m then
            gainStrip(c,y+3,P.earned,P.earnedRP,time()-P.start,false)
            y=y+stripHeight+4
        end
    end
    c:finish()
    O.endCalls()
    f:SetHeight(small and y-6 or y+6)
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
local pages={"Overview","Maps","History","Scoreboard","Players",false,"Field log","Ranks","Gear","Season","Settings"}
local hints={
    "",
    "Games and wins are lifetime totals. The date filter applies to hourly rates, queue times and personal bests.",
    "Choose a battle to see both teams, your equipment and key moments from the match.",
    "Click a column to sort the teams. Hover over a player for damage and healing per minute.",
    "See who you keep meeting. Same names are grouped together, including your own.",
    false,
    "Review where you fought. A nearby opponent may have had nothing to do with your death.",
    "Earn rank points in battles and quests. Reaching a rank unlocks rewards for purchase.",
    "Hover over an item for stats. Enter its price and drag an item from your bag into the field.",
    "Make a personal checklist from your season objectives. Mark tasks as you finish them.",
    "Adjust the small gameplay panel, try a practice view or save a copy of your results."
}
local periods={"Session","Today","7 days","30 days","All time"}
local page,period,offset,selected=1,5,0,nil
local mapFilter,sortColumn,ascending,gear
local X,W=208,760
-- Round the edges rather than each card so every grid ends at the same margin.
local function grid(index,count)
    local step=(W+10)/count
    local left=math.floor(index*step+.5)
    return X+left,math.floor((index+1)*step+.5)-left-10
end
local c
local function stamp(t) return date("%d %b  %H:%M",t) end
local historyReturn
show=function(n,state)
    if P.window.classMenu then P.window.classMenu:Hide() end
    if P.window.specMenu then P.window.specMenu:Hide() end
    if P.window.slotMenu then P.window.slotMenu:Hide() end
    historyReturn=nil
    gear=state
    if not gear and (n==8 or n==9) then
        gear={scene="Basin",tier=10,open=n==8 and "ranks" or "maps"}
        if n==8 then gear.rank=math.max(1,math.min(14,(profile or P).rank or 1)) end
    end
    if P.window.search then P.window.search:SetText(""); P.window.search:ClearFocus() end
    if P.window.characterMenu then P.window.characterMenu:Hide() end
    if P.window.periodMenu then P.window.periodMenu:Hide() end
    if n~=3 and n~=4 then mapFilter=nil end
    page=n; offset=0; P.window:Show(); P.refresh()
end
local function openMatch(m)
    local back=gear and gear.detail and {state=gear,page=page,offset=offset}
    selected=m; sortColumn=nil; show(4)
    historyReturn=back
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
    c:badge("Battle",x,y+5,36,tint)
    c:label(x+48,y+1,w-142,22,m.map,14)
    c:label(x+48,y+23,w-142,19,stamp(m.ended).."   •   "..clock(m.duration),12,"sub")
    c:label(x+w-94,y+1,92,22,m.result,14,tint,"RIGHT")
    c:label(x+w-94,y+23,92,19,digits(m.honorGained).." honor",12,"sub","RIGHT")
    c:hit(x,y,w,46,function() openMatch(m) end,"Open the full scoreboard and equipment")
end
local ranks={"Tabard","PvP trinket","Cloak","Necklace","Combat potions","Tabard","Battle standard","Epic wrists and belt","Epic boots","Epic gloves","Mounts","Epic legs and shoulders","Epic chest and helm","Epic weapons"}
local function rankBanner(y)
    local rankData=profile or P
    if page==1 then
        c:art("Dusk",X,y,W,94,"white",-6):SetTexCoord(0,1,.15,.85)
        c:label(X+16,y+7,380,20,displayName(character(),profileKey or P.key),12,"gold")
        local item=rankData.rank and ranks[rankData.rank+1]
        c:label(X+16,y+27,item and 110 or 290,34,rankData.rank and ("Rank "..rankData.rank) or "Your PvP journey",23)
        if item then c:label(X+130,y+34,304,22,"Next unlock   •   "..item,12,"sub") end
        local pct=fraction(rankData.step,rankData.threshold)
        if pct then
            progressBar(c,X+16,y+65,356,pct,digits(rankData.step).." / "..digits(rankData.threshold))
        else c:label(X+16,y+61,280,22,digits(character().rp).." rank points",13,"mint") end
        c:hit(X,y,W,94,function() show(8) end,"Explore all 14 ranks and their rewards")
        return
    end
    c:art("Dusk",X,y,W,134,"white",-6)
    c:label(X+16,y+12,410,22,displayName(character(),profileKey or P.key),12,"gold")
    c:label(X+16,y+35,390,34,rankData.rank and ("Rank "..rankData.rank) or "Your PvP journey",23)
    local nextItem=rankData.rank and ranks[rankData.rank+1]
    local pct=fraction(rankData.step,rankData.threshold)
    c:label(X+16,y+72,420,20,nextItem and ("Next unlock   •   "..nextItem) or (rankData.rank==14 and "Highest rank reached" or "Earn rank points in battlegrounds and quests."),13,"sub")
    if pct then
        progressBar(c,X+16,y+102,356,pct,digits(rankData.step).." / "..digits(rankData.threshold))
    else c:label(X+16,y+99,280,22,digits(character().rp).." rank points",13,"mint") end
end
local function scroll(n)
    offset=math.max(0,offset+n)
    P.refresh()
end
local capacity
local function list(n,y,step,columns,draw,empty,bottom)
    columns=columns or 1
    capacity=math.floor(((bottom or 585)-y)/step)*columns
    if bottom and n>capacity then capacity=math.floor((585-y)/step)*columns end
    offset=math.min(offset,math.max(0,math.ceil((n-capacity)/columns)*columns))
    if n==0 then
        c:card(X,y,W,81)
        c:badge("Field",X+17,y+18,44,"blue")
        c:label(X+78,y+13,660,25,"Nothing to show yet",16)
        c:label(X+78,y+39,660,24,empty or "Finish a battleground or choose a wider time range.",13,"sub")
        return
    end
    for j=0,math.min(capacity,n-offset)-1 do
        draw(offset+j+1,y+math.floor(j/columns)*step,j%columns)
    end
    if n>capacity then
        c:label(X,594,410,30,(offset+1).."–"..math.min(n,offset+capacity).." of "..n.."    •    Scroll for more",12,"sub")
        if offset>0 then c:button(X+550,594,100,30,"Previous",function() scroll(-capacity) end) end
        if n>offset+capacity then c:button(X+660,594,100,30,"Next",function() scroll(capacity) end) end
    end
end
local function entry(y,icon,title,sub,right,tint,fn,tip)
    c:card(X,y,W,49)
    c:badge(icon,X+9,y+7,35,tint or "blue")
    c:label(X+58,y+4,485,21,title,14)
    c:label(X+58,y+25,485,19,sub,12,"sub")
    c:label(X+550,y+8,190,32,right,14,tint or "mint","RIGHT")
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

local G={}
local mapNames={Frost="Alterac Valley",Pines="Warsong Gulch",Basin="Arathi Basin",Isles="Darkspear Islands"}
local tierNames={[5]="Friendly",[6]="Honored",[7]="Revered",[8]="Exalted",[9]="Quests",[10]="Honor gear"}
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
local function menuRow(x,y,w,title,active,fn,tip)
    if active then c:card(x,y,w,27,"active") end
    c:label(x+9,y,w-18,27,title,12,active and "mint" or "sub")
    c:hit(x,y,w,27,fn,tip or title)
end
local function bag(id)
    return read((C_Item and C_Item.GetItemCount) or GetItemCount,id,false,false,false,false)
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
            if gear.focus==id then gear.focus=nil end
            P.refresh()
            return
        end
    end
    table.insert(d.favorites,1,id)
    gear.focus=id
    P.refresh()
end
local function star(x,y,id,saved)
    c:favorite(x,y,saved,function() favorite(id) end)
end
local function pager(n,limit,x,w)
    capacity=limit
    offset=math.min(offset,math.max(0,n-limit))
    if n<=limit then return end
    c:label(x,594,w-190,30,(offset+1).."–"..(offset+limit).." of "..n,12,"sub")
    if offset>0 then c:button(x+w-184,594,90,30,"Previous",function() scroll(-limit) end) end
    if offset+limit<n then c:button(x+w-86,594,86,30,"Next",function() scroll(limit) end) end
end
local function sourceName(e)
    return mapNames[e.scene] or ((character().team or P.team)==1 and "Champions' Hall" or "Hall of Legends")
end
local function vendor(e)
    if e.tier then return P.rewards.vendors[reputationIDs[e.scene][character().team or P.team]] end
    return (character().team or P.team)==1 and "Champions' Hall • Stormwind" or "Hall of Legends • Orgrimmar"
end
local function currency(x,y,price,balances)
    if not price then return end
    if price.honor>0 then
        local have=character().honor
        c:label(x,y,62,23,digits(price.honor),13,have and have<price.honor and "red" or "gold","RIGHT")
    end
    if price.marks>0 then
        local have=balances[price.mark]
        c:item(x+78,y,23,price.mark,nil,false,true)
        c:label(x+102,y,34,23,price.marks,13,have and have<price.marks and "red" or "text","RIGHT")
    end
end
local function coins(m)
    return fmt("%dg %ds %dc",math.floor(m/10000),math.floor(m/100)%100,m%100)
end
local function rows(entries,top,all)
    local d=character()
    local x=X+192
    local saved,balances={},{}
    for _,id in ipairs(d.favorites or {}) do saved[id]=true end
    for _,scene in ipairs(markOrder) do balances[markIDs[scene]]=balance(scene) end
    local height=all and 62 or 49
    local limit=math.floor((588-top-26)/height)
    pager(#entries,limit,x,568)
    c:label(x+6,top,320,22,"ITEM",11,"dim")
    c:label(x+382,top,62,22,"HONOR",11,"dim","RIGHT")
    c:label(x+456,top,62,22,"MARKS",11,"dim","RIGHT")
    if #entries==0 then c:label(x,top+42,560,26,gear.loading and "Loading item names…" or "No items match these filters.",14,"sub") end
    for i=1,math.min(limit,#entries-offset) do
        local e=entries[i+offset]
        local y=top+26+(i-1)*height
        local price=P.rewards.cost(d,e)
        c:art("Strip",x,y,568,1,"track")
        local name,color,tip=c:item(x,y+(height-38)/2,38,e.id)
        c:label(x+46,y+4,330,21,name or "Item #"..e.id,13,name and color or "sub")
        c:hit(x+46,y+4,330,21,nil,tip)
        local desc=requirement(e)
        local spec=P.rewards.specialty[e.id] or (e.class and "All specs")
        if spec then desc="|cff52e6bf"..spec.."|r   •   "..desc end
        if e.class and (gear.all or not selectedClass()) then desc=desc.."   •   "..(classNames[classIndex[e.class]] or e.class) end
        if gear.searching then desc=sourceName(e).."   •   "..desc end
        c:label(x+46,y+25,330,e.base and 16 or 19,desc,11,"sub")
        if price then
            currency(x+382,y+5,price,balances)
            if (price.money or 0)>0 then c:label(x+381,y+27,137,17,coins(price.money),11,"gold","RIGHT") end
        else
            c:label(x+380,y+10,138,26,e.quest and "Quest reward" or "Check vendor",12,e.quest and "mint" or "dim","RIGHT")
        end
        if e.base then
            c:item(x+46,y+41,20,e.base.id)
            c:label(x+70,y+41,162,20,"Rare   "..digits(price.base.honor).." honor",11,"blue")
            c:item(x+236,y+41,20,e.seal[1])
            c:label(x+259,y+41,130,20,"Seal   "..digits(price.seal.honor).." honor",11,"violet")
        end
        star(x+538,y+(height-24)/2,e.id,saved[e.id])
    end
end
local function tiers(x,y,scene)
    local unlocked=standing(scene)
    local function tier(t)
        menuRow(x,y,166,tierNames[t],gear.tier==t,function() choose("tier",t) end)
        if t<=8 and unlocked and unlocked>=t then c:icon("Check",x+142,y+6,14,"mint") end
        y=y+30
    end
    for t=5,8 do tier(t) end
    tier(10)
    if scene=="Frost" then tier(9) end
end
local function mapDetail(book)
    local scene,map=gear.scene,gear.map
    local name,tier,progress,_,amount=profileRep(scene)
    c:art(scene,X,60,W,92,"white",-6)
    c:art("Strip",X,60,W,92,"bg",-5,.48)
    c:label(X+16,65,420,27,map,19,"text","LEFT",true)
    c:label(X+16,93,420,21,(name or "Reputation unavailable")..(tier and "   •   "..tier or ""),13,"gold","LEFT",true)
    if progress then progressBar(c,X+16,121,356,progress,amount or "Maximum standing") end
    c:icon("Honor",X+543,77,18,"gold")
    c:label(X+570,72,172,28,digits(character().honor).." honor",15,"gold","LEFT",true)
    c:item(X+539,105,26,markIDs[scene],nil,false,true)
    c:label(X+570,105,172,26,digits(balance(scene)).." marks",14,"text","LEFT",true)
    for i,t in ipairs({"Statistics","Match history","Rewards"}) do
        link(X+(i-1)*133,161,124,t,gear.tab==i,function() choose("tab",i) end)
    end
    if gear.tab~=3 then c:label(X+470,161,284,30,periods[period],12,"sub","RIGHT") end
    local a=A.summary(period,profile).byMap[map] or A.empty
    if gear.tab==3 then
        c:card(X,206,176,370,"nav")
        c:label(X+14,214,150,22,"REWARDS",11,"dim")
        tiers(X+5,244,scene)
        G.controls(452)
        local entries=G.filter(book.maps[scene][gear.tier])
        c:label(X+192,204,568,27,gear.tier==9 and "Quest rewards" or vendor({scene=scene,tier=gear.tier~=10}),14)
        rows(entries,235,false)
    elseif gear.tab==2 then
        list(a.n,209,61,1,function(i,y)
            local m=a.matches[i]
            c:card(X,y,W,55)
            battle(m,X+12,y+4,404)
            c:label(X+444,y+5,300,22,combat(m),13)
            c:label(X+444,y+28,300,20,signed(m.rp).." rank points",12,"sub")
            c:hit(X+418,y,342,55,function() openMatch(m) end,"Open scoreboard")
        end,"No matches in this period.")
    else
        local games,wins=mapTotals(scene)
        metric(0,211,3,"Battle","Lifetime games",digits(games),"blue")
        metric(1,211,3,"Ranks","Lifetime win rate",rate(games,wins),"mint")
        metric(2,211,3,"Clock","Average queue",clock(a.q>0 and a.wait/a.q),"sub")
        metric(0,287,3,"Honor","Honor / hour",digits(a.hour),"gold")
        metric(1,287,3,"Ranks","Rank points / hour",digits(a.rpHour),"mint")
        metric(2,287,3,"History","Wins and losses",a.w.."W   "..a.l.."L","blue")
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
        if not profile and not P.d.live then
            c:button(X,486,140,32,"Preview HUD",function()
                run("test "..({Frost="av",Pines="wsg",Basin="ab",Isles="di"})[scene])
                P.window:Hide()
            end)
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
local function itemName(id)
    return read(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
end
G.specs={PRIEST={"Holy","Shadow"},PALADIN={"Holy","Retribution"},DRUID={"Balance","Feral","Restoration"},SHAMAN={"Elemental","Enhancement","Restoration"}}
G.armor={WARRIOR=4,PALADIN=4,HUNTER=3,SHAMAN=3,DRUID=2,ROGUE=2,MAGE=1,PRIEST=1,WARLOCK=1}
-- Weapon subclasses by proficiency, independent of the logged-in class.
G.weapons={WARRIOR={0,1,2,3,4,5,6,7,8,10,13,15,16,18},PALADIN={0,1,4,5,6,7,8},
 HUNTER={0,1,2,3,6,7,8,10,13,15,16,18},SHAMAN={0,1,4,5,10,13,15},DRUID={4,5,10,13,15},
 ROGUE={0,2,3,4,7,13,15,16,18},MAGE={7,10,15,19},WARLOCK={7,10,15,19},PRIEST={4,10,15,19}}
function G.allowed(e,class)
    if gear.all or not class then return true end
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
function G.filter(items)
    local result={}
    local class=selectedClass()
    local query=gear.query or ""
    local requested=0
    gear.loading=false
    for _,e in ipairs(items) do
        if G.allowed(e,class) then
            local ok=true
            if gear.slot and gear.slot>1 then ok=location(e.id)==gear.slot end
            if ok and query~="" and not tostring(e.id):find(query,1,true) then
                local name=itemName(e.id)
                if not name then
                    gear.loading=true
                    if requested<12 and UI.requestItem(e.id) then requested=requested+1 end
                end
                ok=name and name:lower():find(query,1,true)
            end
            if ok then result[#result+1]=e end
        end
    end
    return result
end
local function resetSearch()
    gear.searching,gear.query,gear.slot=nil,nil,nil
    P.window.search:SetText("")
    P.window.search:ClearFocus()
end
local function pickSource(scene,rank)
    resetSearch()
    gear.scene,gear.rank,gear.tier=scene,rank,10
    offset=0
    P.refresh()
end
function G.selection(x,y,w,h)
    c:card(x,y,w,h,"active")
    c:art("Strip",x,y+5,3,h-10,"mint")
end
local function sources()
    local y=141
    P.window.sourceRail:Show()
    c:art("Strip",184,55,200,1,"track")
    c:art("Strip",383,56,1,586,"track")
    c:art("Strip",202,586,164,1,"track")
    G.controls(70,-12)
    local function section(label,key)
        local open=gear.open==key
        local line=key=="maps" and 322 or 276
        c:label(206,y,line-209,29,label:upper(),11,"dim")
        c:art("Strip",line,y+14,346-line,1,"track")
        local arrow=c:icon("Right",354,y+8,13,"sub")
        if open then arrow:SetTexCoord(0,1,1,1,0,0,1,0) end
        c:hit(194,y,180,29,function() choose("open",not open and key or nil) end,(open and "Collapse " or "Expand ")..label)
        y=y+32
        return open
    end
    if section("Battlegrounds","maps") then
        for _,scene in ipairs({"Frost","Basin","Isles","Pines"}) do
            local active=not gear.searching and gear.scene==scene and not gear.rank
            if active then G.selection(194,y,180,36) end
            c:icon(({Frost="Tower",Basin="Mine",Isles="Maps",Pines="Camp"})[scene],208,y+9,18,active and "mint" or "sub")
            c:label(238,y,135,36,mapNames[scene],14,active and "text" or "sub")
            c:hit(194,y,180,36,function() pickSource(scene) end,mapNames[scene])
            y=y+40
        end
    end
    if section("PvP ranks","ranks") then
        for i=1,14 do
            local current=(profile or P).rank
            local title=({"Tabard","Trinket","Cloak","Necklace","Potions","Tabard","Standard","Wrists & belt","Boots","Gloves","Mounts","Legs & shoulders","Chest & helm","Weapons"})[i]
            local active=gear.rank==i and not gear.searching
            if active then G.selection(194,y,180,26) end
            c:label(204,y,26,26,i,13,active and "mint" or current and current>=i and "sub" or "dim","CENTER")
            c:label(238,y,135,26,title,13,active and "text" or "sub")
            c:hit(194,y,180,26,function() pickSource(nil,i) end,"Rank "..i.." • "..ranks[i])
            y=y+26
        end
    end
end
local function browse(book)
    sources()
    local x=X+192
    local f=P.window
    c:card(x,64,355,32,"nav")
    f.search:Show()
    if f.search:GetText()=="" and not f.search:HasFocus() then
        c:label(x+9,64,306,32,"Search all gear by name or ID",12,"dim")
    end
    c:icon("Close",x+329,73,14,"sub")
    c:hit(x+323,64,32,32,function() resetSearch(); offset=0; P.refresh() end,"Clear filters")
    local slot=gear.slot or 1
    c:card(X+561,64,199,32,"raised")
    c:label(X+573,64,150,32,slots[slot],13)
    c:icon("Right",X+733,73,14,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
    f.slotButton=c:hit(X+561,64,199,32,G.toggleSlots,"Filter equipment slot")
    local entries,headline,note
    if gear.searching then
        headline="All gear"
        note="Search includes battleground and rank rewards."
        entries=book.all
    elseif gear.rank then
        local current=(profile or P).rank
        headline="Rank "..gear.rank.."   •   "..ranks[gear.rank]
        note=(current and (current>=gear.rank and "Unlocked" or "Locked").."   •   Rank "..current or "Rank unavailable")
        note=note.."   •   "..vendor({})
        entries=book.ranks[gear.rank]
        if entries[1] and entries[1].base then note=note.."   •   Rare item + seal" end
    else
        local scene=gear.scene
        headline=mapNames[scene]
        local groups=book.maps[scene]
        entries=groups[gear.tier]
        local tabs={10,5,6,7,8}
        if groups[9] then tabs[#tabs+1]=9 end
        local w=math.floor(568/#tabs)
        for i,t in ipairs(tabs) do
            link(x+(i-1)*w,141,w-2,tierNames[t],gear.tier==t,function() choose("tier",t) end)
        end
        c:item(x+448,107,25,markIDs[scene],nil,false,true)
        c:label(x+473,107,94,25,digits(balance(scene)).." marks",13,"gold","RIGHT")
    end
    c:label(x,104,436,30,headline,17)
    if note then c:label(x,139,560,26,note,12,"sub") end
    local filtered=G.filter(entries)
    rows(filtered,179,gear.searching or (entries[1] and entries[1].base))
    c:icon("Honor",208,599,17,"gold")
    c:label(238,593,142,30,digits(character().honor).." honor",13,"gold")
end

local function owned(id)
    if profile then return false end
    return (bag(id) or 0)>0 or read(IsEquippedItem,id)==true
end
local function planState(e)
    local d=character()
    local cost=P.rewards.cost(d,e,owned)
    local blocked={}
    local function need(s) blocked[#blocked+1]=s end
    local rank=(profile or P).rank
    if e.rank and e.rank>0 and (not rank or rank<e.rank) then need("Reach rank "..e.rank) end
    if e.tier and e.tier<=8 and (standing(e.scene) or 0)<e.tier then need("Reach "..tierNames[e.tier]) end
    if e.class and d.classToken and e.class~=d.classToken then need(classNames[classIndex[e.class]].." only") end
    local level=not profile and read(UnitLevel,"player") or d.level
    if e.level and e.level>0 and (not level or level<e.level) then need("Level "..e.level.." required") end
    if cost then
        if cost.honor>0 then
            if not d.honor then need("Check honor")
            elseif d.honor<cost.honor then need(digits(cost.honor-d.honor).." honor needed") end
        end
        if cost.marks>0 then
            local n=balance(e.scene)
            if not n then need("Check marks")
            elseif n<cost.marks then need((cost.marks-n).." marks needed") end
        end
        if (cost.money or 0)>0 and (profile or (read(GetMoney) or 0)<cost.money) then need("Check gold") end
        if cost.incomplete then need("Verify vendor costs") end
    else need(e.quest and "Quest reward" or "Check vendor") end
    if owned(e.id) then return "Owned",cost,"mint" end
    if #blocked==0 then return profile and "Check inventory" or "Requirements met",cost,"mint" end
    return table.concat(blocked,"   •   "),cost,"gold"
end
local function plan(book)
    local d=character()
    local saved={}
    for _,id in ipairs(d.favorites or {}) do
        if book.byID[id] then saved[#saved+1]=book.byID[id] end
    end
    c:art("Dusk",X,62,W,79,"white",-6)
    c:label(X+16,69,365,31,"Your next upgrade",18)
    c:label(X+16,103,368,23,#saved.." saved   •   "..digits(d.honor).." honor",13,"gold")
    if not profile then c:button(X+581,84,163,32,"Custom goals",function() show(9,{custom=true}) end) end
    if #saved==0 then
        c:label(X,176,W,34,"Star an item in Browse or Map rewards to start your plan.",15,"sub","CENTER")
        c:button(X+303,232,154,32,"Browse gear",function() choose("plan",false) end,true)
        return
    end
    pager(#saved,7,X,308)
    local selected=saved[offset+1]
    for i=1,math.min(7,#saved-offset) do
        local e=saved[i+offset]
        if e.id==gear.focus then selected=e end
    end
    for i=1,math.min(7,#saved-offset) do
        local e=saved[i+offset]
        local y=158+(i-1)*60
        if e==selected then c:card(X,y,308,54,"active") end
        local name,col=c:item(X+6,y+7,40,e.id)
        c:label(X+52,y+4,248,23,name or "Item #"..e.id,13,name and col or "text")
        local status,_,color=planState(e)
        c:label(X+52,y+28,248,20,status,11,color)
        c:hit(X+47,y,261,54,function() gear.focus=e.id; P.refresh() end,status)
    end
    local e=selected
    local x=X+325
    local status,cost,tint=planState(e)
    c:card(x,158,435,420,"nav")
    local name,color,tip=c:item(x+10,170,42,e.id)
    c:label(x+59,167,326,24,name or "Item #"..e.id,14,name and color or "text")
    c:hit(x+59,167,326,24,nil,tip)
    c:label(x+59,192,365,21,requirement(e),12,"sub")
    star(x+395,169,e.id,true)
    c:label(x+16,225,402,23,status,13,tint)
    c:hit(x+16,225,402,23,nil,status)
    c:label(x+16,252,403,23,vendor(e),12,"sub")
    local y=293
    if e.base then
        for _,part in ipairs({{e.base.id,cost.base,cost.haveBase},{e.seal[1],cost.seal,cost.haveSeal}}) do
            local id,p,have=unpack(part)
            local title=c:item(x+12,y,30,id)
            c:label(x+50,y,193,30,title or "Item #"..id,12)
            if have then c:label(x+253,y,160,30,"Owned",12,"mint","RIGHT")
            else currency(x+273,y+3,p,{[markIDs[e.scene]]=balance(e.scene)}) end
            y=y+36
        end
    end
    local function bar(title,have,goal)
        c:label(x+16,y,186,22,title,12,"sub")
        c:label(x+204,y,212,22,digits(have).." / "..digits(goal),13,"text","RIGHT")
        c:bar(x+16,y+25,403,6,fraction(have,goal),have and have>=goal and "mint" or "gold")
        y=y+44
    end
    if cost then
        if cost.honor>0 then bar("Honor",d.honor,cost.honor) end
        if cost.marks>0 then bar(sourceName(e).." marks",balance(e.scene),cost.marks) end
        if (cost.money or 0)>0 then c:label(x+16,y,403,22,coins(cost.money),12,"gold"); y=y+27 end
    end
    if e.tier and e.tier<=8 then
        local faction,tier,pct,_,amount=profileRep(e.scene)
        c:label(x+16,y,402,24,(faction or sourceName(e)).."   •   "..(tier or "Unknown standing"),13)
        if pct then progressBar(c,x+16,y+29,402,pct,amount or "Maximum standing") end
        y=y+64
    end
    local action
    local summary=A.summary(5,profile)
    if status=="Owned" then action="Already in your bags or equipped."
    elseif cost and cost.marks>0 and (balance(e.scene) or 0)<cost.marks then action="Play "..sourceName(e).." for marks."
    elseif e.tier and e.tier<=8 and (standing(e.scene) or 0)<e.tier then action="Play "..sourceName(e).." for reputation."
    elseif cost and cost.honor>(d.honor or 0) then
        local best,rate=nil,0
        for map,a in pairs(summary.byMap) do
            if a.sec>=300 and (a.hour or 0)>rate then best,rate=map,a.hour end
        end
        if best and d.honor then
            action=fmt("%s • about %d min for honor",best,math.ceil(60*(cost.honor-d.honor)/rate))
        else action="Play battlegrounds to earn honor." end
    elseif e.quest then action="Complete the reward quest."
    elseif not cost then action="Visit the vendor to record the price."
    elseif profile then action="Log in to check owned components." end
    if action then
        c:label(x+16,504,404,24,action,13,"mint")
        c:hit(x+16,504,404,24,nil,action.."|nHonor estimates use your best historical honor/hour and exclude queues.")
    end
    if e.scene then c:button(x+16,535,173,31,"View battleground",function()
        gear={detail=true,map=mapNames[e.scene],scene=e.scene,tab=1,tier=e.tier or 10,back=offset,parent=gear}; offset=0; P.refresh()
    end) end
    c:button(x+218,535,199,31,"Remove from My plan",function() favorite(e.id) end)
end

local function banners(s)
    local maps=A.maps(s)
    list(#maps,271,92,1,function(i,y)
        local map=maps[i]
        local scene,a=scenic(map),s.byMap[map]
        local games,wins=mapTotals(scene)
        local faction,tier,progress,detail,amount=profileRep(scene)
        c:card(X,y,W,84)
        c:art(scene,X,y,282,84,"white",-4)
        c:art("MapFade",X+218,y,64,84,"card",-3)
        c:label(X+16,y+2,253,22,map,16)
        c:label(X+16,y+26,115,33,rate(games,wins),25,"mint")
        c:label(X+16,y+59,115,17,"Win rate",11,"sub")
        for j,v in ipairs({{"Lifetime games",games},{"Wins",wins},{"Honor/h",a.hour},{"Rank points/h",a.rpHour}}) do
            local x=X+294+({0,128,222,344})[j]
            if j>1 then c:art("Strip",x-15,y+8,1,25,"track") end
            c:label(x,y+1,j==2 and 76 or 104,20,digits(v[2]),17,j>=3 and "blue" or "text")
            c:label(x,y+21,j==2 and 76 or 108,17,v[1],11,"sub")
        end
        c:art("Strip",X+282,y+42,474,40,"dark",-4)
        c:icon("Ranks",X+294,y+47,13,progress and "gold" or "dim")
        c:label(X+314,y+45,292,17,faction or "Reputation unavailable",11,"text")
        if progress then
            c:label(X+608,y+45,134,17,tier,11,"gold","RIGHT")
            progressBar(c,X+294,y+63,448,progress,amount or "Maximum standing")
        end
        local mark=page==1 and markIDs[scene]
        local tip=map.."|nLifetime games and wins from WoW Statistics. A dash means unavailable."
            .."|nHonor and rank points per hour • "..periods[period]
        if a.q>0 then tip=tip.."|nAverage queue  "..clock(a.wait/a.q) end
        if faction then tip=tip.."|n"..faction.." • "..detail end
        c:hit(X,y,W,84,function()
            if not markIDs[scene] then mapFilter=map; show(3); return end
            local start=standing(scene)
            gear={scene=scene,map=map,tier=start and math.max(5,start) or 5,back=offset,detail=true,tab=1}
            offset=0
            P.refresh()
        end,tip.."|nOpen statistics, match history and rewards")
        if mark then
            local count
            if profile then count=profile.mapStats and profile.mapStats[scene] and profile.mapStats[scene].marks
            else count=markCount(mark) end
            local width=count==1 and 76 or 76+#digits(count)*8
            local x=X+266-width
            c:card(x,y+48,width,26,"bg",-2)
            c:item(x+2,y+49,24,mark,nil,false,true)
            c:label(x+27,y+48,width-30,26,digits(count)..(count==1 and " mark" or " marks"),12,"gold","LEFT")
        end
    end,nil,640)
end
local function overview()
    local s=A.summary(period,profile)
    local games,wins=mapTotals("All")
    rankBanner(60)
    metric(0,166,5,"Honor","Honor balance",digits(character().honor),"gold",6,"Current spendable honor.")
    metric(1,166,5,"Battle","Lifetime games",digits(games),"blue",3,"Battlegrounds played from WoW Statistics. Open history.")
    metric(2,166,5,"Ranks","Lifetime win rate",rate(games,wins),"mint",2,"Battlegrounds won divided by games played from WoW Statistics.")
    metric(3,166,5,"Bolt","Honor / hour",digits(s.hour),"violet",2,"Scoreboard honor per hour in battle for the selected period.")
    metric(4,166,5,"Ranks","Rank points/h",digits(s.rpHour),"mint",2,"Rank points per hour in completed battles for the selected period. Excludes queue time.")
    header(X,241,W,"Battlegrounds","Maps  ›",function() show(2) end)
    banners(s)
end
local function mapView()
    local s=A.summary(period,profile)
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
    header(X,241,W,"Battlegrounds")
    banners(s)
end
local function history()
    local s=A.summary(period,profile)
    local matches=mapFilter and (s.byMap[mapFilter] or A.empty).matches or s.matches
    if mapFilter then
        c:label(X,82,560,32,mapFilter,16,"gold")
        c:button(X+630,82,130,32,"All maps",function() mapFilter=nil; show(3) end)
    end
    list(#matches,mapFilter and 124 or 82,61,1,function(i,y)
        local m=matches[i]
        c:card(X,y,W,55)
        battle(m,X+12,y+4,404)
        c:label(X+451,y+6,270,21,combat(m),13)
        c:label(X+451,y+27,270,19,"Queue "..clock(m.wait).."   •   "..signed(m.rp).." rank points",12,"sub")
        c:icon("Right",X+721,y+17,21,"mint")
        c:hit(X+418,y,342,55,function() openMatch(m) end,"KB = killing blows. HK = honorable kills. D = deaths.")
    end)
end
local sorted
local function detail()
    local m=selected or character().matches[#character().matches]
    if not m then list(0,82,55,1,nil,"Finish your first battle to see both teams here."); return end
    c:card(X,82,W,96)
    c:badge("Battle",X+14,97,46,resultColor(m.result))
    c:label(X+74,93,460,26,m.map.."   •   "..m.result,18,resultColor(m.result))
    c:label(X+74,119,530,23,stamp(m.ended).."     •     "..clock(m.duration).." played     •     "..clock(m.wait).." queue     •     Level "..val(m.level),13,"sub")
    c:label(X+15,145,W-30,24,combat(m).."     •     "..digits(m.damageDone).." damage     •     "..digits(m.healingDone).." healing     •     "..digits(m.honorGained).." honor     •     "..signed(m.rp).." RP",13)
    c:hit(X+14,145,W-28,25,nil,"KB means killing blows, HK includes shared honorable kills, D means deaths and RP means rank points.")
    c:button(X+614,96,130,32,"Back to history",function()
        local back=historyReturn
        if not back then show(3); return end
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
    local fields={"name","killingBlows","honorableKills","deaths","damageDone","healingDone","honorGained"}
    if sortColumn then
        if sorted and sorted.rows==m.rows and sorted.column==sortColumn and sorted.asc==ascending then
            roster=sorted.list
        else
            roster={}
            for i,r in ipairs(m.rows or {}) do roster[i]=r end
            sorted={rows=m.rows,column=sortColumn,asc=ascending,list=roster}
            local key=fields[sortColumn]
            table.sort(roster,function(a,b)
                local u,v=a[key],b[key]
                if u==v then return (a.name or "")<(b.name or "") end
                if u==nil then return false elseif v==nil then return true end
                if ascending then return u<v end
                return u>v
            end)
        end
    end
    local cols={{"Player",14,184},{"Final blows",208,92},{"HK",305,72},{"Deaths",382,68},{"Damage",454,96},{"Healing",555,96},{"Honor",655,88}}
    if sortColumn then
        local col=cols[sortColumn]
        col[1]=col[1]..(ascending and " +" or " −")
    end
    local function cells(y,values)
        for j,col in ipairs(cols) do
            c:label(X+col[2],y,col[3],29,values and val(values[j]) or col[1],values and 13 or 12,values and "text" or "sub",j==1 and "LEFT" or "RIGHT")
        end
    end

    cells(281)
    local meanings={"Player name. Blue marks Alliance and red marks Horde.","Hits that finished off an opponent.",
        "Honorable kills include shared credit.","How many times the player died.","Total damage dealt.","Total healing done.","Honor reported on the scoreboard."}
    for i,col in ipairs(cols) do
        local idx=i
        c:hit(X+col[2],281,col[3],29,function()
            if sortColumn==idx then ascending=not ascending else ascending=idx==1 end
            sortColumn=idx; offset=0; P.refresh()
        end,meanings[i].." Click to sort. Click again to reverse.")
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
            if e[3] then title=c:item(X+12,y+1,29,e[3]) or title end
            c:label(X+50,y,520,30,title,13)
            c:label(X+580,y,160,30,e[2],13,"sub","RIGHT")
        end
    end,"The game did not provide a roster, or the stored roster expired.")
end
local function players()
    local all=A.players(A.summary(period,profile))
    list(#all,82,55,1,function(i,y)
        local a=all[i]
        entry(y,"Characters",a.name,a.ally.." on your team   •   "..a.enemy.." against you",a.n.." appearances","blue")
    end)
end
local function logs()
    local data=character().log
    list(A.log(period,profile).n,82,55,1,function(i,y)
        local e=data[#data-i+1]
        entry(y,"Field",e.kind.."   •   "..e.zone,stamp(e.at).."   "..(e.detail or ""),e.x and e.y and fmt("%.1f, %.1f",100*e.x,100*e.y) or "","blue",nil,e.detail)
    end,"World encounters, deaths and duel results will appear here.")
end
local function planner()
    local gear=page==9
    local goals=gear and P.d.goals or P.d.tasks
    local cost,done=0,0
    for _,g in ipairs(goals) do
        if g.done then done=done+1 else cost=cost+(g.cost or 0) end
    end
    c:card(X,82,W,86)
    if gear then
        c:label(X+16,90,480,22,"Equipped now",16)
        c:equipment(X+16,121,W-32,nil,true)
    else
        local reset=read(C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset)
        c:label(X+16,96,360,24,done.." of "..#goals.." tasks complete",16)
        if reset then c:label(X+390,96,354,24,"Weekly reset  "..date("%a %d %b %H:%M",time()+reset),13,"gold","RIGHT") end
        c:bar(X+16,137,W-32,7,fraction(done,#goals))
    end
    c:card(X,180,W,86)
    c:label(X+16,186,550,22,gear and "Honor price and item link, ID or name. Example: 1500 Boots" or "New task",13,"sub")
    local box=P.window.input
    c:card(X+16,214,566,38,"nav",-3)
    box:Show()
    c:button(X+595,214,149,38,gear and "Add item" or "Add task",P.submit,true)
    if gear then
        c:label(X,275,430,24,"Planned cost    "..digits(cost).." honor",15)
        c:label(X+445,275,315,24,digits(P.d.honor and math.max(0,cost-P.d.honor)).." still needed",14,"gold","RIGHT")
        c:bar(X,304,W,6,fraction(P.d.honor,cost),"gold")
    else
        c:label(X,275,W,24,"Season tasks can award honor, rank points or Legacy Points.",13,"sub")
    end
    list(#goals,325,62,1,function(i,y)
        local g=goals[i]
        c:card(X,y,W,55,g.done and "active" or "card")
        local name,color=g.name,"text"
        if gear then
            local n,q=c:item(X+9,y+6,43,g.name:find("|Hitem:") and g.name or g.item or g.name)
            name=n or g.name
            color=n and q or "text"
        else c:badge("Season",X+10,y+8,38,"blue") end
        c:label(X+65,y+5,455,23,name,14,color)
        c:label(X+65,y+28,455,20,gear and digits(g.cost).." honor" or g.done and "Complete" or "In progress",12,"sub")
        local function change(btn)
            if btn=="RightButton" then table.remove(goals,i) else g.done=not g.done end
            P.refresh()
        end
        c:hit(X+55,y,555,55,change,"Click to update. Right-click to remove.")
        c:button(X+612,y+11,96,33,g.done and "Undo" or "Complete",change,not g.done)
        c:icon("Close",X+724,y+19,16,"sub")
        c:hit(X+710,y,50,55,function() change("RightButton") end,"Remove from list")
    end,gear and "Try 1500 followed by an item ID or link. Choose your own price." or "Type a weekly goal above, then select Add task.")
end
local function settings()
    local options={
        {"Gear","Lock position","Keep the gameplay panel from moving when dragged.",P.cfg.lock and "Locked" or "Unlocked",function() P.cfg.lock=not P.cfg.lock end},
        {"Overview","Gameplay panel","Show or hide your compact PvP summary.",P.cfg.hidden and "Hidden" or "Visible",function() run("hud") end},
        {"Ranks","Battleground reputation","Show faction progress above time and honor in both sizes.",P.cfg.showReputation and "On" or "Off",function() P.cfg.showReputation=not P.cfg.showReputation end},
        {"Settings","Panel size","Click to cycle between 80%, 100% and 120%.",fmt("%.0f%%",(P.cfg.scale or 1)*100),function()
            local n=P.cfg.scale or 1; P.cfg.scale=n==1 and 1.2 or n==1.2 and .8 or 1; P.place() end},
        {"Maps","Reset position","Move the panel back to the upper right.","Reset",function() P.cfg.x=nil; P.place() end},
        {"Battle","Practice view","Show a sample battle without saving results.",P.preview and "End preview" or "Preview",function()
            if P.preview then run("live") else run("test ab"); P.window:Hide() end end},
        {"Scoreboard","Battleground view","Choose the starting size. Click the banner control to cycle in battle.",P.cfg.bgView==1 and "Small" or "Objectives",function()
            P.cfg.bgView=P.cfg.bgView==1 and 2 or 1
            if P.d.live or P.preview then P.view=P.cfg.bgView end
        end},
        {"History","Match export","Copy your match history into a spreadsheet.","Export CSV",function() run("export") end},
        {"Clock","Start a new session","Reset the session counters. Your saved matches are safe.","Start",function() run("session") end},
    }
    for _,e in ipairs(P.unavailable) do options[#options+1]={"Field","Unavailable game event",e,"Diagnostic"} end
    list(#options,82,55,1,function(i,y)
        local o=options[i]
        local action=o[5] and function() o[5](); P.refresh(); hud() end
        entry(y,o[1],o[2],o[3],o[4],action and "mint" or "dim",action)
    end)
end
local renderers={overview,mapView,history,detail,players,false,logs,false,planner,planner,settings}
local nav={}
P.nav=nav
-- Historical pages are driven by their data. Live equipment and
-- reputation pages retain their periodic refresh.
local displayed,preview
local function source()
    if gear then return A.detailRevision or 0 end
    if page==1 or page==2 or page==3 then return A.summary(period,profile) end
    if page==4 then return A.detailRevision or 0 end
    if page==5 then return A.players(A.summary(period,profile)) end
    if page==7 then return A.log(period,profile) end
    if page==11 then return P.cfg.hidden end
end
-- Keep the menu separate from the page canvas so an automatic dashboard
-- refresh cannot replace a row under the cursor.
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
        menu.ui=UI.canvas(menu)
        menu:SetScript("OnEvent",function(self)
            if not self:IsMouseOver() and not f[buttonKey]:IsMouseOver() then self:Hide() end
        end)
        menu:SetScript("OnShow",function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
        menu:SetScript("OnHide",function(self) self:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
    elseif menu:IsShown() then
        menu:Hide()
        return
    end
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT",X+left,-(top or 50))
    return menu
end
local function toggleClass()
    if not gear then return end
    if P.window.specMenu then P.window.specMenu:Hide() end
    if P.window.slotMenu then P.window.slotMenu:Hide() end
    if P.window.characterMenu then P.window.characterMenu:Hide() end
    local menu=openDropdown("classMenu","classButton",300,152,#classes+1)
    if not menu then return end
    local ui=menu.ui
    ui:begin()
    local height=8+(#classes+1)*32
    ui:art("Strip",0,0,152,height,"track",-6)
    ui:art("Strip",1,1,150,height-2,"nav",-5)
    local current=classIndex[selectedClass()] or 0
    for i=0,#classes do
        local y=4+i*32
        if current==i then
            ui:card(4,y,144,32,"active")
            ui:icon("Check",124,y+9,14,"mint")
        end
        ui:label(14,y,106,32,classNames[i] or "All classes",13,classColors[i] or "text")
        ui:hit(4,y,144,32,function()
            menu:Hide()
            if gear and current~=i then
                gear.classIndex=i
                gear.spec,gear.all=nil,nil
                offset=0
                P.refresh()
            end
        end)
    end
    ui:finish()
    menu:Show()
end
local function togglePeriod()
    if P.window.characterMenu then P.window.characterMenu:Hide() end
    local menu=openDropdown("periodMenu","periodButton",gear and 300 or 567,145,#periods)
    if not menu then return end
    local ui=menu.ui
    ui:begin()
    local height=8+#periods*32
    ui:art("Strip",0,0,145,height,"track",-6)
    ui:art("Strip",1,1,143,height-2,"nav",-5)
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
local function portrait(ui,x,y,d)
    local atlas=d.race and (d.sex==2 or d.sex==3) and "raceicon-"..d.race:lower().."-"..(d.sex==3 and "female" or "male")
    if atlas and read(C_Texture and C_Texture.GetAtlasInfo,atlas) then
        local t=ui:art("Characters",x,y,22,22,"white")
        t:SetAtlas(atlas,false)
    else ui:icon("Characters",x+3,y+3,16,d.team==1 and "blue" or d.team==0 and "red" or "sub") end
end
local function toggleCharacters()
    local f=P.window
    if f.classMenu then f.classMenu:Hide() end
    if f.specMenu then f.specMenu:Hide() end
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
        menu.ui=UI.canvas(menu)
        menu:SetScript("OnEvent",function(self)
            if not self:IsMouseOver() and not f.characterButton:IsMouseOver() then self:Hide() end
        end)
        menu:SetScript("OnShow",function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
        menu:SetScript("OnHide",function(self) self:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
    end
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT",X+(gear and 452 or 295),-50)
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
    local start,limit=1,15
    local function draw()
        local ui=menu.ui
        ui:begin()
        local more=#rows>limit
        local height=8+math.min(#rows,limit)*32+(more and 22 or 0)
        menu:SetSize(260,height)
        ui:art("Strip",0,0,260,height,"track",-6)
        ui:art("Strip",1,1,258,height-2,"nav",-5)
        for i=start,math.min(#rows,start+limit-1) do
            local row=rows[i]
            local y=4+(i-start)*32
            local d=row.d
            if d then
                if d==character() then
                    ui:card(4,y,252,32,"active")
                    ui:icon("Check",232,y+9,14,"mint")
                end
                portrait(ui,12,y+5,d)
                ui:label(41,y,184,32,displayName(d,row.key),13,d==character() and "mint" or "text")
                ui:hit(4,y,252,32,function()
                    menu:Hide()
                    if d==character() then return end
                    profile,profileKey=nil,nil
                    if d~=P.d then profile,profileKey=d,row.key end
                    selected,mapFilter,sortColumn=nil,nil,nil
                    show(page)
                end,row.group.." • "..displayName(d,row.key).."|n"..(d==P.d and "Currently playing" or "Saved character data"))
            else ui:label(14,y,225,32,row.title,12,row.color) end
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
function G.controls(y,inset)
    local left=X+(inset or 0)
    local f=P.window
    local choices=G.specs[selectedClass()]
    local enabled=choices and not gear.all
    c:card(left+8,y,160,30,"raised")
    c:label(left+16,y,126,30,enabled and gear.spec or "All specs",13,enabled and "text" or "sub")
    if enabled then
        c:icon("Right",left+146,y+9,12,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
        f.specButton=c:hit(left+8,y,160,30,function()
            if f.slotMenu then f.slotMenu:Hide() end
            if f.classMenu then f.classMenu:Hide() end
            local menu=openDropdown("specMenu","specButton",left-X+8,160,#choices+1,y+31)
            if not menu then return end
            local h=8+32*(#choices+1)
            menu:SetSize(160,h)
            local ui=menu.ui
            ui:begin()
            ui:art("Strip",0,0,160,h,"nav",-5)
            for i=0,#choices do
                local spec=choices[i]
                local top=4+i*32
                if gear.spec==spec then ui:card(4,top,152,32,"active") end
                ui:label(14,top,136,32,spec or "All specs",13)
                ui:hit(4,top,152,32,function() menu:Hide(); choose("spec",spec) end)
            end
            ui:finish()
            menu:Show()
        end,"Filter ranking sets by specialization")
    end
    c:art("Strip",left+13,y+40,16,16,"track")
    if gear.all or not selectedClass() then c:icon("Check",left+14,y+41,14,"mint") end
    c:label(left+37,y+33,130,30,"Show all items",12,"sub")
    c:hit(left+8,y+33,160,30,function()
        if not selectedClass() then gear.classIndex=classIndex[character().classToken] or 1; gear.all=false
        else gear.all=not gear.all end
        offset=0
        P.refresh()
    end,"Show all items")
end
function G.toggleSlots()
    if P.window.specMenu then P.window.specMenu:Hide() end
    if not gear then return end
    local f=P.window
    if f.classMenu then f.classMenu:Hide() end
    local menu=openDropdown("slotMenu","slotButton",561,199,#slots,100)
    if not menu then return end
    local ui=menu.ui
    ui:begin()
    ui:art("Strip",0,0,199,8+#slots*32,"nav",-6)
    for i,t in ipairs(slots) do
        local y=4+(i-1)*32
        if i==(gear.slot or 1) then ui:card(4,y,191,32,"active") end
        ui:label(14,y,171,32,t,13,i==(gear.slot or 1) and "mint" or "text")
        ui:hit(4,y,191,32,function()
            menu:Hide()
            if gear then
                gear.slot=i
                gear.searching=i~=1 or (gear.query or "")~=""
                offset=0
                P.refresh()
            end
        end)
    end
    ui:finish()
    menu:Show()
end
function G.render(f)
    local d=character()
    local book=P.rewards.browser(d.team or P.team,reputationIDs,markIDs,markOrder)
    local detail=gear.detail
    local title=detail and "Maps" or pages[page]
    f.title=c:label(X,13,90,34,title,25)
    if detail then
        c:button(X+561,14,151,32,"Back to "..(gear.parent and "My plan" or pages[page]),function()
            if f.classMenu then f.classMenu:Hide() end
            offset,gear=gear.back,gear.parent
            P.refresh()
        end)
        c:label(X+105,14,178,32,displayName(d,profileKey or P.key),12,"sub")
        if gear.tab~=3 then
            c:card(X+300,14,152,32,"raised")
            c:label(X+314,14,106,32,periods[period],13)
            c:icon("Right",X+424,23,14,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
            f.periodButton=c:hit(X+300,14,152,32,togglePeriod)
        end
    else
        if page==9 then
            link(X+91,14,85,"Browse",not gear.plan,function() choose("plan",false) end)
            link(X+182,14,94,"My plan",gear.plan,function() choose("plan",true) end)
        else
            local player=profile or P
            c:label(X+108,9,175,20,"Rank "..val(player.rank),13,"mint")
            local pct=fraction(player.step,player.threshold)
            if pct then progressBar(c,X+108,31,175,pct,digits(player.step).." / "..digits(player.threshold)) end
        end
        c:card(X+463,14,249,32,"raised")
        portrait(c,X+472,19,d)
        c:label(X+501,14,176,32,displayName(d,profileKey or P.key),13)
        c:icon("Right",X+685,23,14,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
        f.characterButton=c:hit(X+463,14,249,32,toggleCharacters,"Select character")
    end
    if (detail and gear.tab==3) or (not detail and not gear.plan) then
        local k=classIndex[selectedClass()]
        c:card(X+300,14,152,32,"raised")
        c:label(X+314,14,106,32,classNames[k] or "All classes",13,classColors[k] or "text")
        c:icon("Right",X+424,23,14,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
        f.classButton=c:hit(X+300,14,152,32,toggleClass,"Filter gear by class and equipment proficiency.")
    end
    c:icon("Close",X+734,21,18,"sub")
    c:hit(X+726,13,34,34,function() f:Hide() end,"Close")
    if detail then mapDetail(book)
    elseif gear.plan then plan(book)
    else browse(book) end
end

function P.refresh()
    displayed,preview=source(),P.preview
    P.last=time()
    P.metrics.pages=P.metrics.pages+1
    local f=P.window
    capacity=nil
    c:begin()
    f.sourceRail:Hide()
    c:art("Strip",183,0,1,642,"track")
    c:icon("Battle",21,23,26,"mint")
    c:label(57,17,123,38,"Forever PvP",17)
    local sections={[1]="BATTLE",[8]="PROGRESS",[11]="ACCOUNT"}
    for row,i in ipairs({1,2,3,4,5,7,8,9,10,11}) do
        local n,name=i,pages[i]
        local y=98+(row-1)*40+(i>=8 and 36 or 0)+(i>=11 and 36 or 0)
        if sections[i] then
            c:label(22,y-26,84,20,sections[i],11,"dim")
            c:art("Strip",108,y-16,54,1,"track")
        end
        local active=page==i
        if active then G.selection(10,y,164,36) end
        c:icon(i==7 and "Field" or name,24,y+9,18,active and "mint" or "sub")
        c:label(54,y,116,36,name,14,active and "text" or "sub")
        nav[i]=c:hit(10,y,164,36,function() show(n) end)
    end

    if not gear or gear.detail or gear.plan or gear.custom then f.search:Hide() end
    if gear and not gear.custom then
        f.input:Hide()
        G.render(f)
        c:finish()
        return
    end
    if gear and gear.custom then
        c:button(X+161,14,138,32,"Back to My plan",function() show(9,{plan=true,scene="Basin",tier=10,open="maps"}) end)
    end
    f.title=c:label(X,13,(P.preview or gear) and 156 or 275,34,pages[page],25)
    if page~=1 then c:label(X,47,W,23,hints[page],13,"sub") end
    if P.preview and not gear then
        c:button(X+161,14,125,32,"End preview",function() run("live"); P.refresh() end)
    end
    if page<=8 then
        local d=character()
        c:card(X+295,14,260,32,"raised")
        portrait(c,X+304,19,d)
        c:label(X+334,14,188,32,displayName(d,profileKey or P.key),13)
        c:icon("Right",X+528,23,14,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
        f.characterButton=c:hit(X+295,14,260,32,toggleCharacters,profile and "Saved profile • live tracking stays on "..P.d.displayName or "Select character")
    elseif page==9 or page==10 then
        c:label(X+315,14,397,32,P.d.displayName,13,"sub","RIGHT")
    end
    if page<=7 and page~=4 then
        c:card(X+567,14,145,32,"raised")
        c:label(X+581,14,100,32,periods[period],13)
        c:icon("Right",X+684,23,14,"sub"):SetTexCoord(0,1,1,1,0,0,1,0)
        f.periodButton=c:hit(X+567,14,145,32,togglePeriod)
    end
    c:icon("Close",X+734,21,18,"sub")
    c:hit(X+726,13,34,34,function() f:Hide() end,"Close")
    if f.inputPage~=page then
        f.input:Hide()
        f.input:SetText("")
        f.inputPage=page
    end
    renderers[page]()
    c:finish()
end
function P.render()
    hud()
    refreshTeams()
    if not P.window:IsShown() then return end
    local periodic=gear or page==1 or page==8 or page==9
    if preview~=P.preview or displayed~=source() or periodic and time()-P.last>=4 then P.refresh() end
end
function P.place()
    local h=P.hud
    h:ClearAllPoints()
    h:SetScale(P.cfg.scale or 1)
    if P.cfg.x then h:SetPoint("TOP",UIParent,"CENTER",P.cfg.x,P.cfg.y)
    else h:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-55,-195) end
end
toggle=function()
    if P.window:IsShown() then P.window:Hide() else show(page) end
end
local function minimapButton()
    local b=CreateFrame("Button","ForeverPvPMinimapButton",Minimap)
    P.minimap=b
    b:SetSize(32,32)
    b:SetFrameLevel(Minimap:GetFrameLevel()+10)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local icon=b:CreateTexture(nil,"ARTWORK")
    icon:SetSize(20,20)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface/Icons/Ability_DualWield")
    local ring=b:CreateTexture(nil,"OVERLAY")
    ring:SetSize(54,54)
    ring:SetPoint("TOPLEFT",-1,1)
    ring:SetTexture("Interface/Minimap/MiniMap-TrackingBorder")
    b:SetHighlightTexture("Interface/Minimap/UI-Minimap-ZoomButton-Highlight")
    local function place(angle)
        b:ClearAllPoints()
        b:SetPoint("CENTER",Minimap,"CENTER",math.cos(angle)*Minimap:GetWidth()/2,
            math.sin(angle)*Minimap:GetHeight()/2)
    end
    place(P.cfg.minimapAngle or -2.35)
    b:SetScript("OnClick",function(_,key)
        if key=="RightButton" then show(11) else toggle() end
    end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
        GameTooltip:SetText("Forever PvP")
        GameTooltip:AddLine("Left-click for journal • Right-click for settings",1,1,1)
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
function P.submit()
    local input=P.window.input
    local txt=input:GetText():match("^%s*(.-)%s*$")
    if txt=="" or (page==9 and not txt:match("^%d+%s+.+")) then
        input:SetFocus()
        print(page==9 and "Enter a price followed by an item, e.g. 1500 Boots." or "Enter a task first.")
        return
    end
    input:SetText(""); input:ClearFocus()
    run((page==9 and "gear " or "task ")..txt)
    local n=page==9 and #P.d.goals or #P.d.tasks
    scroll(n-4)
end
function P.setup()
    local h=panel("ForeverPvPHUD",320,140)
    P.hud=h
    h.ui=UI.canvas(h,true)
    P.place()
    h:SetScript("OnMouseUp",function(_,b)
        if b=="RightButton" then show(11) end
    end)
    local f=panel("ForeverPvPWindow",992,642)
    P.window=f
    f.specMenu=false
    f.slotMenu=false
    f.classMenu=false
    f.periodMenu=false
    f.characterMenu=false
    f:SetScript("OnHide",function()
        if f.specMenu then f.specMenu:Hide() end
        if f.slotMenu then f.slotMenu:Hide() end
        if f.classMenu then f.classMenu:Hide() end
        if f.periodMenu then f.periodMenu:Hide() end
        if f.characterMenu then f.characterMenu:Hide() end
    end)
    c=UI.canvas(f); f.ui=c
    f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); f:Hide()
    local width,height=UIParent:GetWidth(),UIParent:GetHeight()
    if width and height then f:SetScale(math.min(1,(width-20)/992,(height-20)/642)) end
    box(f,0,0,184,642,.063,.098,.161,1)
    f.sourceRail=box(f,184,-56,200,586,.063,.098,.161,1)
    f.sourceRail:Hide()
    table.insert(UISpecialFrames,"ForeverPvPWindow")
    local edit=CreateFrame("EditBox",nil,f)
    f.input=edit
    edit:SetPoint("TOPLEFT",X+25,-214); edit:SetSize(545,38)
    edit:SetFontObject(ChatFontNormal); edit:SetAutoFocus(false); edit:EnableMouse(true)
    edit:SetScript("OnEnterPressed",P.submit)
    edit:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    edit:SetScript("OnReceiveDrag",function(self)
        if page~=9 then return end
        local kind,id=read(GetCursorInfo)
        if kind=="item" and id then
            self:SetText((self:GetText():match("^%s*(%d+)") or "0").." "..id)
            self:HighlightText(0,self:GetText():find(" ")-1)
            self:SetFocus()
            ClearCursor()
        end
    end)
    edit:Hide()
    local search=CreateFrame("EditBox",nil,f)
    f.search=search
    search:SetPoint("TOPLEFT",X+201,-64)
    search:SetSize(309,32)
    search:SetFontObject(ChatFontNormal)
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)
    search:SetText("")
    search:SetScript("OnTextChanged",function(self,user)
        if not user or not gear then return end
        gear.query=self:GetText():lower():match("^%s*(.-)%s*$")
        gear.searching=gear.query~="" or (gear.slot or 1)>1
        offset=0
        P.refresh()
    end)
    search:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    search:SetScript("OnEscapePressed",function() if gear then resetSearch(); offset=0; P.refresh() end end)
    search:Hide()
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
    copyReport("Forever PvP 0.3.56  •  Performance per minute, newest first",out)
end
SLASH_FOREVERPVPCONTROL1="/fpvp"
SlashCmdList.FOREVERPVPCONTROL=function(input)
    local cmd,arg=input:match("^(%S*)%s*(.-)%s*$")
    if cmd=="" then toggle()
    elseif cmd=="test" then
        if P.d.live then print("Leave the battleground before previewing."); return end
        local maps={di={"Darkspear Islands","Battle has begun"},ab={"Arathi Basin","Blacksmith defended", "1240 / 980"},av={"Alterac Valley","Tower Point assaulted"},wsg={"Warsong Gulch","Flag returned","2 / 1"}}
        local a=maps[arg] or maps.wsg
        P.preview={map=a[1],events={{text=a[2],at=time()}},duration=812,bars=a[3],killingBlows=8,honorableKills=42,deaths=3,damageDone=124820,healingDone=12460,honorGained=380,rp=90}
        O.preview(P.preview)
        P.view=2
    elseif cmd=="live" then P.preview=nil; P.summary=nil; if not P.d.live then P.view=3 end
    elseif cmd=="session" then P.startSession()
    elseif cmd=="hud" then P.cfg.hidden=not P.cfg.hidden
    elseif cmd=="settings" then show(11)
    elseif cmd=="roles" then
        local out={"Time  Map  Player  Class  RawRole  UnitRole  Spec  Dmg  Heal  RecentDmg  RecentHeal  Role  Confidence  Source"}
        local log=P.d.roleLog or {}
        for i=#log,1,-1 do out[#out+1]=log[i] end
        copyReport("Role changes • newest first",out)
    elseif cmd=="debug" then diagnostics()
    elseif cmd=="export" then export()
    elseif cmd=="task" and arg~="" then table.insert(P.d.tasks,{name=arg}); show(10)
    elseif cmd=="gear" then
        local cost,name=arg:match("^(%d+)%s+(.+)$")
        if cost then table.insert(P.d.goals,{name=name,item=UI.itemID(name),cost=tonumber(cost)}) end
        show(9,{custom=true})
    else print("/fpvp  •  hud, settings, test ab/wsg/av/di, live, session, gear <honor> <name>, task <name>, export, debug, roles") end
    P.render()
end
