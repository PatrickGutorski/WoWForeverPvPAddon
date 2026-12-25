local name = ...
local D = {
    title = "Atlas", icon = "Maps", caption = "An adventurer's journal",
    width = 1368, height = 750,
    palette = {
        bg = "241815", nav = "34221B", card = "432C21", raised = "503728",
        text = "FFF2CE", sub = "E6C796", dim = "C9A97B", gold = "FFD67E",
        mint = "9BDCBE", blue = "92CDF8", red = "FFA38E", violet = "DAB2E4",
        active = "705139", track = "73503C", hover = "896036",
    },
}

-- Keep the printed pages in the artwork's original 1024 x 640 coordinates.
-- The enlarged spread starts to the right of a separate chapter rail.
-- Only the journal uses this projection. HUD scale belongs to the player.
local rail = 168
local zoom = D.height/640
local page = {}
function page:label(x,y,w,h,t,size,...)
    return self.canvas:label(rail+x*zoom,y*zoom,w*zoom,h*zoom,t,math.floor(size*zoom+.5),...)
end
function page:rect(x,y,w,h,...) return self.canvas:rect(rail+x*zoom,y*zoom,w*zoom,h*zoom,...) end
function page:art(file,x,y,w,h,...) return self.canvas:art(file,rail+x*zoom,y*zoom,w*zoom,h*zoom,...) end
function page:icon(file,x,y,size,...) return self.canvas:icon(file,rail+x*zoom,y*zoom,size*zoom,...) end
function page:item(x,y,size,...) return self.canvas:item(rail+x*zoom,y*zoom,size*zoom,...) end
function page:hit(x,y,w,h,...) return self.canvas:hit(rail+x*zoom,y*zoom,w*zoom,h*zoom,...) end
local function search(v,x,y,w,h) v.search(rail+x*zoom,y*zoom,w*zoom,h*zoom) end
local L, R, W = 54, 560, 410
local ink, sepia, rust = "36231A", "715035", "8A3026"
local pine, ocean, gilt = "235646", "27465E", "D5A660"
local ivory, bark, dark = "FFF0C8", "412919", "291914"
local path = "Interface\\AddOns\\" .. name .. "\\"
local function paint(c, file, x, y, w, h, color, layer, alpha)
    local t = c:art("Strip", x, y, w, h, color or "FFFFFF", layer or -3, alpha or 1)
    t:SetTexture(path .. file .. ".tga")
    t:SetTexCoord(0, 1, 0, 1)
    return t
end

local function write(c, x, y, w, h, str, size, color, align)
    return c:label(x, y, w, h, str, size or 13, color or ink, align or "LEFT", false)
end

local function rule(c, x, y, w, a)
    c:rect(x, y, w, 1, sepia, -1, a or .38)
end

local function wash(c, x, y, w, h, color, a)
    c:rect(x, y, w, h, color or sepia, -3, a or .11)
end

local function heading(c, x, str)
    write(c, x, 89, W, 38, str, 25, ink)
    rule(c, x, 129, W, .66)
    rule(c, x, 132, W, .26)
end

local function button(c, x, y, w, h, str, action, active, tip, color)
    local shade = color or rust
    if active then
        wash(c, x, y, w, h, shade, .94)
        rule(c, x, y+h, w)
    else
        wash(c, x, y, w, h, shade, .07)
        c:rect(x, y+h-1, w, 1, shade, -1, action and .57 or .12)
    end
    write(c, x+2, y, w-4, h, str, 13, active and ivory or (action and shade or sepia), "CENTER")
    if action or tip then c:hit(x, y, w, h, action, tip) end
end

local function choices(c, x, y, w, items, selected, choose)
    for i, caption in ipairs(items) do
        local a = math.floor(w*(i-1)/#items)
        local b = math.floor(w*i/#items)
        button(c, x+a, y, b-a-2, 28, caption, function() choose(i) end, i == selected)
    end
end

local function number(v, n)
    if n == nil then return "—" end
    return v.digits(n)
end

local function duration(v, n)
    return n and v.clock(n) or "—"
end

local function date(v, n)
    return n and v.stamp(n) or "Undated"
end

local function field(c, x, y, w, label, value, color)
    local l = math.floor(w*.53)
    write(c, x, y, l, 22, label, 12, sepia)
    write(c, x+l, y, w-l, 22, value, 14, color, "RIGHT")
end

local function row(c, x, y, caption, value, color)
    write(c, x, y, 122, 23, caption, 13, sepia)
    write(c, x+124, y, W-124, 23, value, 14, color, "RIGHT")
end

local function meter(c, x, y, w, pct, color)
    c:rect(x, y, w, 5, sepia, -1, .27)
    if pct and pct > 0 then c:rect(x, y, w * math.min(1, pct), 5, color, 0) end
end

local function resultColor(value)
    return value == "Win" and pine or value == "Loss" and rust or sepia
end

local function empty(c, x, y, str)
    write(c, x, y, W, 32, str, 14, sepia, "CENTER")
end

local function flip(c, v, key, list, count, x, y)
    local first, last, prev, nextPage = v.slice("Atlas:"..key, list, count)
    if #list > 0 then
        button(c, x, y, 76, 26, "<  Prev", prev)
        write(c, x+80, y, W-160, 26, first.." – "..last.."  /  "..#list, 13, sepia, "CENTER")
        button(c, x+W-76, y, 76, 26, "More  >", nextPage)
    end
    return first, last
end

local chapters = {
    {"home",     "Journal",  "Overview", "803A2A"},
    {"maps",     "War maps", "Maps",     "235B51"},
    {"history",  "Battles",  "Battle",   "455275"},
    {"quests",   "Quests",   "Ledger",   "865823"},
    {"gear",     "Armory",   "Gear",     "4F5257"},
    {"world",    "Rivals",   "Players",  "873532"},
    {"settings", "Options",  "Settings", "325665"},
    {"designs",  "Editions", "Ledger",   "684469"},
}
local folios = {"I","II","III","IV","V","VI","VII","VIII"}
local showRoll, timeline, pinned, suspect, lastQuery
local function chapter(v, i)
    showRoll, timeline, pinned, suspect = nil, nil, nil, nil
    local page = chapters[i][1]
    if page == "maps" then v.map(nil)
    elseif page == "history" then v.history(nil)
    elseif page == "world" then v.world(1)
    elseif page == "gear" then v.rewards("ranks")
    else v.go(page) end
end

local function binding(c, v)
    paint(c, "Binding", 0, 0, 1024, 640, nil, -7)
    local left = -rail/zoom
    c:rect(left, 0, -left, 640, dark, -7)
    c:rect(left+4, 4, 1, 632, gilt, -6, .39)
    local current = 1
    for i, a in ipairs(chapters) do
        local active = v.page == a[1] or (v.page == "match" and i == 3)
        if active then current = i end
        local x,y = left+9,68+(i-1)*63
        local edge = active and 44 or 24
        paint(c, "Bookmark", x, y+3, edge-x, 56, "130903", -5, .82):SetTexCoord(1,0,0,1)
        paint(c, "Bookmark", x, y, edge-x, 56, a[4], -4):SetTexCoord(1,0,0,1)
        if active then
            paint(c, "Seal", edge-32, y+10, 36, 36, nil, -2)
            write(c, edge-28, y+9, 28, 37, folios[i], 11, ivory, "CENTER")
        end
        c:icon(a[3], x+14, y+17, 22, active and "FFE396" or "DCAE72")
        write(c, x+46, y, 92, 56, a[2], 15, active and "FFFFFF" or ivory)
        c:hit(x, y, edge-x, 56, function() chapter(v,i) end)
    end
    write(c, left+8, 16, 86, 35, "ATLAS", 17, "gold", "CENTER")
    c:icon("Close", -36, 22, 23, "gold")
    c:hit(-43, 15, 37, 38, function() showRoll = nil; v.close() end, "Close journal")
    c:icon("Left", left+24, 586, 17, gilt)
    write(c, left+46, 580, 76, 29, "Return", 13, "sub")
    c:hit(left+15, 578, 118, 34, function() showRoll = nil; v.back() end, "Go back")
    -- Masthead doubles as a roll of characters and a torn-off calendar.
    c:icon("Characters", L, 47, 26, sepia)
    write(c, L+36, 43, 220, 32, v.name, 20, ink)
    write(c, L+259, 43, 151, 32, showRoll and "Close roll" or v.offline and "Archived   >" or "Characters   >", 13, rust, "RIGHT")
    c:hit(L, 42, W, 36, function() showRoll = not showRoll and v.page or nil; v.refresh() end, "Choose a character")
    choices(c, R, 45, W, v.periods, v.period, function(i) pinned=nil; v.setPeriod(i) end)
    for _, x in ipairs({L, R}) do
        rule(c, x, 79, W)
        rule(c, x, 560, W)
    end
    local before, after = current == 1 and #chapters or current-1, current % #chapters+1
    c:icon("Left", L, 572, 16, rust)
    write(c, L+21, 566, 174, 28, chapters[before][2], 14, rust)
    c:hit(L, 565, 199, 31, function() chapter(v,before) end, "Previous chapter")
    write(c, L+200, 566, W-200, 28, "FOLIO   "..folios[current].."     /     "..(2*current-1), 12, sepia, "RIGHT")
    write(c, R, 566, W-200, 28, (2*current).."     /     "..(v.periods[v.period] or ""), 12, sepia)
    write(c, R+W-195, 566, 174, 28, chapters[after][2], 14, rust, "RIGHT")
    c:icon("Right", R+W-16, 572, 16, rust)
    c:hit(R+W-199, 565, 199, 31, function() chapter(v,after) end, "Next chapter")
end

local function roll(c, v)
    heading(c, L, "Roll of adventurers")
    heading(c, R, "The company")
    paint(c, "Chart", R-3, 144, W+6, 220)
    paint(c, "Seal", R+W/2-44, 322, 88, 88)
    c:icon("Characters", R+W/2-19, 346, 38, ivory)
    write(c, R, 421, W, 32, v.name, 22, ink, "CENTER")
    empty(c,R,456,v.offline and "Viewing saved records" or "Current character")
    button(c, R+110, 510, W-220, 30, "Continue reading", function() showRoll = nil; v.refresh() end)
    local first,last = flip(c,v,"company",v.characters,8,L,519)
    for i=first,last do
        local char, y = v.characters[i], 143+(i-first)*46
        local col = char.team == 1 and ocean or rust
        if char.selected then wash(c,L,y,W,44,col) end
        c:icon(char.selected and "Check" or "Characters", L+7, y+11, 22, col)
        write(c,L+38,y,247,44,char.name,17,col)
        write(c,L+289,y,W-297,44,char.team == 1 and "Alliance" or "Horde",13,col,"RIGHT")
        rule(c,L,y+44,W)
        c:hit(L,y,W,44,function() showRoll, pinned, suspect = nil, nil, nil; char.choose() end)
    end
end


-- Markers on the hand-drawn chart and in the legend form one index.
local pins = {{.225,.265}, {.74,.30}, {.37,.705}, {.63,.76}}
local function chart(c,v,x,y,h)
    paint(c, "Chart", x-5, y, W+10, h, nil, -4)
    for i, map in ipairs(v.maps) do
        local p = pins[i]
        local u, t = x+math.floor(p[1]*W)-20, y+math.floor(h*p[2])-20
        local active = v.focus and v.focus.id == map.id
        if active then c:art("Disc",u-4,t-4,48,48,ivory,-3) end
        paint(c,"Seal",u,t,40,40,nil,-2)
        write(c,u,t,40,39,folios[i],13,ivory,"CENTER")
        c:hit(u,t,40,40,function() v.map(map) end,map.name.."|n"..(map.detail or ""))
    end
end

local function fronts(c,v,x,y,line)
    for i,map in ipairs(v.maps) do
        local t = y+(i-1)*line
        if v.page == "maps" and v.focus and v.focus.id == map.id then wash(c,x,t,W,line-1,pine,.16) end
        write(c,x,t,32,line,folios[i],15,rust,"CENTER")
        write(c,x+39,t,195,line-17,map.name,15,ink)
        write(c,x+39,t+line-17,195,16,(map.tier or "—").."    /    "..number(v,map.marks).." marks",11,sepia)
        write(c,x+238,t,105,line,number(v,map.wins).." W   "..number(v,map.losses).." L",12,sepia,"RIGHT")
        write(c,x+347,t,W-352,line,map.rate,16,pine,"RIGHT")
        rule(c,x,t+line-1,W,.32)
        c:hit(x,t,W,line-1,function() v.map(map) end,(map.detail or map.name).."|nView battleground")
    end
end

local function record(c,v,x,y,games,wins,losses,rate)
    for i,pair in ipairs({{"Battles",number(v,games)},{"Wins",number(v,wins),pine},{"Losses",number(v,losses),rust},{"Win rate",rate}}) do
        local u = x+(i-1)*103
        write(c,u,y,101,17,pair[1],12,sepia,"CENTER")
        write(c,u,y+18,101,28,pair[2],21,pair[3],"CENTER")
    end
end

local function home(c,v)
    heading(c,L,"Campaign journal")
    heading(c,R,"Across the fronts")
    local s,g = v.s, v.goal or {}
    paint(c,"Seal",L,143,84,84)
    write(c,L,163,84,43,v.rank,26,ivory,"CENTER")
    write(c,L+98,145,310,27,"Rank "..tostring(v.rank or "—"),20,rust)
    write(c,L+98,175,310,20,number(v,v.step).." / "..number(v,v.threshold).." RP",14,sepia)
    meter(c,L+98,201,304,v.threshold and v.threshold > 0 and v.step and v.step/v.threshold,rust)
    c:hit(L,142,W,86,function() v.rewards("ranks") end,v.rankTip)
    field(c,L,230,191,"Honor",number(v,v.honor),pine)
    field(c,L+210,230,200,"Rank points",number(v,v.rp))
    row(c,L,254,"This week",v.weekly)
    rule(c,L,281,W)
    c:icon("Ranks",L,294,25,rust)
    write(c,L+35,287,W-35,25,g.title or "Next promotion",16,rust)
    write(c,L+35,313,W-35,20,g.progress,14)
    write(c,L+35,334,W-35,20,g.reward or "",13,pine)
    write(c,L+35,356,W-35,19,g.estimate or "",12,sepia)
    c:hit(L,285,W,91,function() v.rewards("ranks") end,v.rankTip)
    rule(c,L,382,W)
    write(c,L,389,W,21,v.lifetime and "Lifetime record" or "Battle record",15,rust)
    record(c,v,L,414,v.games,v.wins,v.losses,v.rate)
    c:hit(L,387,W,76,function() v.history(nil) end,"Open the battle index|n"..v.performanceTip)
    rule(c,L,468,W)
    field(c,L,473,196,"Honor won",number(v,s.h),pine)
    field(c,L+212,473,198,"RP earned",number(v,s.rp),pine)
    field(c,L,497,196,"Honor / hr",number(v,s.hour))
    field(c,L+212,497,198,"RP / hr",number(v,s.rpHour))
    field(c,L,521,196,"Time in BG",duration(v,s.sec))
    field(c,L+212,521,198,"Avg. queue",duration(v,s.q and s.q>0 and s.wait and s.wait/s.q or nil))
    chart(c,v,R,140,214)
    fronts(c,v,R,354,39)
    button(c,R,518,198,28,"Compare maps",function() v.map(nil) end,true,nil,pine)
    button(c,R+207,518,203,28,"Battle index",function() v.history(nil) end)
end

local function records(c,v,x,y,list)
    write(c,x,y,W,24,"Personal records",16,rust)
    for i,b in ipairs(list or {}) do
        local t = y+27+(i-1)*25
        rule(c,x,t,W,.24)
        write(c,x,t,155,25,b.label,13)
        write(c,x+159,t,149,25,b.match and date(v,b.match.ended) or "",11,sepia,"RIGHT")
        write(c,x+313,t,W-313,25,b.value,14,b.match and pine or sepia,"RIGHT")
        if b.match then c:hit(x,t,W,24,function() v.match(b.match) end,b.match.map) end
    end
end

local function maps(c,v)
    local f = v.focus
    heading(c,L,"The war atlas")
    heading(c,R,f and f.name or "Field comparison")
    chart(c,v,L,139,182)
    fronts(c,v,L,324,44)
    button(c,L,515,180,31,"All battlegrounds",function() v.map(nil) end,not f)
    button(c,L+190,515,W-190,31,v.queued and "Rates include queues" or "Rates exclude queues",function() v.toggleQueue() end,v.queued,"Count queue time in hourly rates",pine)
    if f then
        record(c,v,R,143,f.games,f.wins,f.losses,f.rate)
        rule(c,R,195,W)
        if f.id then c:item(R,205,32,f.id) end
        write(c,R+42,199,91,24,number(v,f.marks).." marks",13,rust)
        write(c,R+135,199,132,24,f.tier,14,pine)
        write(c,R+269,199,W-269,24,f.amount,12,sepia,"RIGHT")
        meter(c,R+43,229,W-43,f.rep,pine)
        c:hit(R+39,198,W-39,45,nil,f.detail)
        field(c,R,250,195,"Honor / hr",number(v,f.rates.hour))
        field(c,R+212,250,W-212,"RP / hr",number(v,f.rates.rpHour))
        c:hit(R,248,W,25,nil,"Hourly samples   /   "..number(v,f.rates.honorN).." honor   /   "..number(v,f.rates.rpN).." RP")
        row(c,R,276,"Avg. wait",f.queue)
        write(c,R,305,W,23,f.objectives,12,ocean)
        c:hit(R,304,W,24,nil,f.objectives)
        records(c,v,R,344,f.bests)
        button(c,R,514,197,31,"Battle index",function() v.history(f) end,true)
        button(c,R+207,514,W-207,31,"Faction rewards",function() v.rewards("maps",f) end,false,nil,pine)
    else
        local function ledger(y,a,b,d,e,color)
            write(c,R,y,166,24,a,13,color)
            write(c,R+169,y,72,24,b,12,color,"RIGHT")
            write(c,R+244,y,70,24,d,12,color,"RIGHT")
            write(c,R+318,y,W-318,24,e,12,color,"RIGHT")
        end
        ledger(143,"Battleground","Honor/h","RP/h","Queue",sepia)
        for i,m in ipairs(v.maps) do
            local y=142+i*26
            rule(c,R,y,W,.29)
            ledger(y,m.name,number(v,m.rates.hour),number(v,m.rates.rpHour),m.queue,ink)
            c:hit(R,y,W,25,function() v.map(m) end,m.detail)
        end
        row(c,R,279,"Best honor",v.bestHonor,pine)
        row(c,R,305,"Best RP",v.bestRP,pine)
        records(c,v,R,344,v.bests)
        button(c,R,514,W,31,"All battle records",function() v.history(nil) end,true)
    end
end


local function report(c,v,x,m,full)
    local shade = resultColor(m.result)
    local scene
    for _,a in ipairs(v.maps) do if m.map == a.name then scene = a.scene end end
    if scene then c:art(scene,x,143,W,69,"EECE93",-3,.72) end
    wash(c,x,143,W,69,dark,.47)
    write(c,x+12,149,260,30,m.map,19,ivory)
    write(c,x+12,179,260,24,date(v,m.ended),13,ivory)
    paint(c,"Bookmark",x+W-121,157,120,40,shade,-1)
    write(c,x+W-119,159,112,36,m.result,16,ivory,"CENTER")
    field(c,x,224,193,m.joinedLate and "Late join" or "Duration",duration(v,m.duration))
    field(c,x+211,224,199,"Queue",duration(v,m.wait))
    field(c,x,250,193,"Killing blows",number(v,m.killingBlows))
    field(c,x+211,250,199,"Hon. kills",number(v,m.honorableKills))
    field(c,x,276,193,"Deaths",number(v,m.deaths))
    field(c,x+211,276,199,"Reputation",number(v,m.repGained))
    field(c,x,302,193,"Damage",number(v,m.damageDone))
    field(c,x+211,302,199,"Healing",number(v,m.healingDone))
    rule(c,x,330,W)
    field(c,x,336,193,"Honor",v.honorText(m),pine)
    field(c,x+211,336,199,"Rank points",number(v,m.rp),pine)
    c:hit(x,142,W,219,not full and function() v.match(m) end or nil,full and v.matchTip or "Open this battle")
end

local function history(c,v)
    heading(c,L,"Battle index")
    heading(c,R,"Dispatch")
    local labels, sel = {"All"}, 1
    for i, map in ipairs(v.maps) do
        local initials = map.name:gsub("[^A-Z]","")
        labels[i+1] = #initials>0 and initials or folios[i]
        if v.focus and v.focus.id == map.id then sel = i+1 end
    end
    choices(c,L,142,W,labels,sel,function(i) pinned = nil; v.history(v.maps[i-1]) end)
    choices(c,L,178,W,v.results,v.result,function(i) pinned = nil; v.setResult(i) end)
    local first,last = flip(c,v,"battles",v.matches,6,L,519)
    if #v.matches == 0 then
        empty(c,L,271,"No battles in this selection.")
        empty(c,R,282,"Change the period or the filters.")
        return
    end
    local peek = pinned and pinned>=first and pinned<=last and pinned or first
    for i=first,last do
        local m,y = v.matches[i],217+(i-first)*48
        if peek==i then wash(c,L,y,W,47,rust,.12) end
        write(c,L+6,y+2,238,23,m.map,15)
        write(c,L+6,y+25,238,19,date(v,m.ended),12,sepia)
        write(c,L+246,y+2,71,42,m.result,13,resultColor(m.result),"CENTER")
        write(c,L+319,y+2,83,23,v.honorText(m),14,pine,"RIGHT")
        write(c,L+319,y+25,83,19,"Honor",11,sepia,"RIGHT")
        rule(c,L,y+47,W)
        c:hit(L,y,W,47,function(mouse)
            if mouse=="RightButton" then pinned=i; v.refresh()
            else timeline=nil; v.match(m) end
        end,"Open battle|nRight-click to preview")
    end
    local m=v.matches[peek]
    report(c,v,R,m,false)
    rule(c,R,371,W)
    write(c,R,382,W,25,"Right-click an entry to read its dispatch.",13,sepia,"CENTER")
    button(c,R+74,428,W-148,37,"Read full account",function() timeline=nil; v.match(m) end,true)
    button(c,R+74,479,W-148,34,"Follow the timeline",function() timeline=true; v.match(m) end,false,nil,pine)
end

local function lineup(c,v)
    choices(c,R,182,W,v.teams,v.team,function(i) v.setTeam(i) end)
    local first,last = flip(c,v,"roll",v.roster,11,R,519)
    local function listline(y,a,b,d,e,f,g,h,col)
        local pos=R
        local function slot(value,w,color,align)
            write(c,pos,y,w-2,23,value,12,color,align or "RIGHT")
            pos = pos+w
        end
        slot(a,113,col,"LEFT")
        slot(b,31)
        slot(d,33)
        slot(e,31)
        slot(f,71)
        slot(g,71)
        slot(h,60)
    end
    listline(219,"Name","KB","HK","D","Dmg","Heal","Honor",sepia)
    if #v.roster==0 then empty(c,R,281,"No players recorded.") end
    for i=first,last do
        local r,y=v.roster[i],245+24*(i-first)
        rule(c,R,y,W,.22)
        listline(y,r.name,number(v,r.killingBlows),number(v,r.honorableKills),number(v,r.deaths),
            number(v,r.damageDone),number(v,r.healingDone),number(v,r.honorGained),r.faction==1 and ocean or rust)
        c:hit(R,y,W,23,nil,r.tip)
    end
end

local function match(c,v)
    local m=v.m
    heading(c,L,"After the battle")
    heading(c,R,"Field notes")
    if not m then
        empty(c,L,226,"No battle selected.")
        button(c,L,309,W,32,"Return to index",function() v.history(v.focus) end)
        return
    end
    report(c,v,L,m,true)
    rule(c,L,366,W)
    write(c,L,372,W,23,"Equipment carried",15,rust)
    if #v.loadout==0 then empty(c,L,419,"No equipment recorded.") end
    for i,id in ipairs(v.loadout) do
        if i<=22 then c:item(L+((i-1)%11)*37,403+math.floor((i-1)/11)*37,33,id) end
    end
    button(c,L,503,181,35,"<  Battle index",function() v.history(v.focus) end)
    button(c,L+193,503,W-193,35,"Rewards & objectives",nil,false,v.matchTip,pine)
    choices(c,R,142,W,{"Roll call","Timeline"},timeline and 2 or 1,function(i) timeline=i==2; v.refresh() end)
    if timeline then
        local first,last=flip(c,v,"timeline",v.timeline,10,R,519)
        if #v.timeline==0 then empty(c,R,277,"No events recorded.") end
        for i=first,last do
            local e,y=v.timeline[i],181+33*(i-first)
            rule(c,R,y,W,.24)
            write(c,R,y,66,32,e.when,13,rust)
            write(c,R+69,y,W-69,32,e.text,13)
            c:hit(R,y,W,32,nil,e.text)
        end
    else lineup(c,v) end
end


local function quests(c,v)
    heading(c,L,"A letter from Tanaris")
    heading(c,R,"Weekly commissions")
    c:art("Dusk",L,145,W,109,"F6D298",-3,.89)
    paint(c,"Seal",L+W-85,216,78,78)
    c:icon("Ledger",L+W-62,238,32,ivory)
    write(c,L,270,W-88,28,"Wizzik Dustfizz",20,rust)
    write(c,L,302,W,23,"Gadgetzan, Tanaris",16)
    row(c,L,332,"Coordinates","51.8, 27.2",ocean)
    row(c,L,360,"Required level","60")
    button(c,L,397,W,34,"Find Wizzik on the map",function() v.questMap() end,true,nil,pine)
    rule(c,L,451,W)
    write(c,L,462,W,22,"Campaign progress",15,rust)
    write(c,L,488,W,43,v.questSummary,14)
    c:hit(L,461,W,72,nil,v.questSummary)
    local first,last=flip(c,v,"commissions",v.quests,5,R,519)
    if #v.quests==0 then empty(c,R,246,"No commissions recorded.") end
    for i=first,last do
        local q,y=v.quests[i],144+(i-first)*73
        if q.current then wash(c,R,y,W,72,rust) end
        write(c,R+6,y+3,122,19,"Week "..q.week,12,sepia)
        write(c,R+130,y+3,W-138,19,q.status,13,q.current and rust or pine,"RIGHT")
        write(c,R+6,y+22,W-12,24,q.title,16)
        write(c,R+6,y+46,W-12,23,q.reward,13,sepia)
        rule(c,R,y+72,W)
        c:hit(R,y,W,71,nil,q.title.."|n"..(q.reward or ""))
    end
end

local function gear(c,v)
    heading(c,L,"Quartermaster")
    heading(c,R,"Requisitions")
    local categories = {"ranks","honor","sets","favorites"}
    local selected
    for i,scope in ipairs(categories) do if v.scope==scope then selected=i end end
    choices(c,L,142,W,{"Ranks","Honor","Sets","Saved"},selected,function(i) v.rewards(categories[i]) end)
    search(v,L,182,W-99,29)
    button(c,L+W-90,182,90,29,"Reset",function() v.resetFilters() end)
    for i,f in ipairs(v.filters) do
        local y=222+(i-1)*31
        write(c,L+3,y,135,30,f.label,13,sepia)
        write(c,L+141,y,W-169,30,f.value,14,ink,"RIGHT")
        c:icon("Right",L+W-17,y+9,13,rust)
        rule(c,L,y+30,W,.31)
        c:hit(L,y,W,30,f.change,f.tip)
    end
    write(c,L,477,W,18,"Left-click to advance. Right-click to go back.",12,sepia)
    write(c,L,500,W,20,"Saved items",14,rust)
    write(c,L,522,W,24,v.favoriteCost,13,pine)
    c:hit(L,499,W,48,function() v.rewards("favorites") end,v.favoriteTip)
    local first,last=flip(c,v,"supply",v.items,5,R,519)
    if #v.items==0 then empty(c,R,274,"No items match these filters.") end
    for i=first,last do
        local item,y=v.items[i],143+(i-first)*73
        if item.saved then wash(c,R,y,W,72,pine,.105) end
        c:item(R+4,y+11,40,item.id)
        write(c,R+52,y+3,258,23,item.name,15)
        write(c,R+313,y+3,90,23,item.slot,12,sepia,"RIGHT")
        write(c,R+52,y+26,195,21,item.requirement,12,sepia)
        write(c,R+249,y+26,154,21,item.price,12,rust,"RIGHT")
        write(c,R+52,y+47,207,21,item.gain or item.short or "",12,item.gain and pine or rust)
        c:hit(R+50,y+2,W-50,44,nil,item.tip)
        c:hit(R+50,y+46,211,24,nil,item.tip)
        for j,id in ipairs(item.components or {}) do
            if j <= 2 then c:item(R+263+(j-1)*23,y+48,20,id) end
        end
        button(c,R+314,y+47,93,22,item.saved and "Saved" or "+ Save",function() item.favorite() end,item.saved,item.saved and "Remove from saved items" or "Save item",pine)
        rule(c,R,y+72,W)
    end
end

local function world(c,v)
    if lastQuery ~= v.query then suspect, lastQuery = nil, v.query end
    heading(c,L,"Bounty register")
    heading(c,R,"Field dossier")
    choices(c,L,142,W,v.worldTabs,v.worldTab,function(i) suspect=nil; v.world(i) end)
    search(v,L,181,v.filtered and W-105 or W,28)
    if v.filtered then button(c,L+W-97,181,97,28,"Clear filter",function() suspect=nil; v.world(1) end) end
    local first,last=flip(c,v,"bounty",v.enemies,6,L,519)
    if #v.enemies==0 then
        empty(c,L,267,"No records in this selection.")
        paint(c,"Seal",R+154,212,102,102)
        c:icon("Players",R+184,241,43,ivory)
        empty(c,R,331,"Select a name to open its dossier.")
        return
    end
    local index = suspect and suspect>=first and suspect<=last and suspect or first
    for i=first,last do
        local e,y=v.enemies[i],217+(i-first)*48
        if index==i then wash(c,L,y,W,47,rust,.14) end
        if e.reason then c:icon("ThreatTracker",L+5,y+13,22,rust) end
        write(c,L+32,y+2,211,23,e.name,15,e.reason and rust or ink)
        write(c,L+32,y+25,211,20,e.zone,12,sepia)
        write(c,L+246,y+2,158,23,e.reason or e.result,13,e.reason and rust or pine,"RIGHT")
        write(c,L+246,y+25,158,20,e.when,12,sepia,"RIGHT")
        rule(c,L,y+47,W)
        c:hit(L,y,W,47,function() suspect=i; v.refresh() end,e.tip)
    end
    local e = v.enemies[index]
    paint(c,"Seal",R,143,72,72)
    c:icon(e.reason and "ThreatTracker" or "Players",R+21,163,31,ivory)
    write(c,R+84,149,W-84,30,e.name,20,e.reason and rust or ink)
    write(c,R+84,181,W-84,23,e.identity,14,sepia)
    c:hit(R,142,W,74,nil,e.tip)
    row(c,R,221,"Last seen",e.when)
    row(c,R,245,"Location",e.zone)
    if e.total then
        row(c,R,269,"Encounters",e.total.."   /   "..number(v,e.wins).." wins   /   "..number(v,e.deaths).." deaths",ocean)
    else row(c,R,269,"Outcome",e.result,resultColor(e.result)) end
    button(c,R,301,W,29,"Read encounter history",function() suspect=nil; e.encounters() end,false,e.tip,pine)
    rule(c,R,343,W)
    write(c,R,353,159,25,"Kill on Sight",17,rust)
    write(c,R+162,353,W-162,25,e.reason or "Select a reason to mark",13,sepia,"RIGHT")
    for i,reason in ipairs(v.reasons) do
        local x,y=R+((i-1)%2)*209,385+math.floor((i-1)/2)*30
        button(c,x,y,201,27,reason,function() e.mark(reason) end,reason==e.reason)
    end
    if e.reason then button(c,R,515,W,30,"Remove from Kill on Sight",function() e.mark(nil) end) end
end

local function settings(c,v)
    heading(c,L,"Journal preferences")
    local group = v.groups[v.group]
    heading(c,R,group and group.title or "Preferences")
    for i,g in ipairs(v.groups) do
        local y=143+(i-1)*34
        if i==v.group then wash(c,L,y,W,33,rust,.14) end
        c:icon(g.icon,L+8,y+5,23,i==v.group and rust or sepia)
        write(c,L+44,y,W-80,33,g.title,15,i==v.group and rust or ink)
        c:icon("Right",L+W-22,y+10,13,sepia)
        rule(c,L,y+33,W,.26)
        c:hit(L,y,W,33,function() v.settings(i) end)
    end
    write(c,L,426,W,22,"Move and resize",15,rust)
    choices(c,L,455,W,{"HUD","Alerts","Tracker"},nil,function(i) v.edit(i) end)
    button(c,L,504,W,34,"Choose an interface edition",function() v.go("designs") end,true,nil,pine)
    local first,last=flip(c,v,"settings"..v.group,v.options,6,R,519)
    for i=first,last do
        local o,y=v.options[i],142+(i-first)*61
        local s=o.play and 53 or 0
        local color=o.on==true and pine or o.on==false and sepia or rust
        write(c,R,y+1,231,28,o.label,14)
        write(c,R+235,y+1,W-239-s,28,o.value,14,color,"RIGHT")
        write(c,R,y+29,W-4-s,26,o.detail,12,sepia)
        if o.play then
            c:icon("Play",R+W-35,y+18,20,rust)
            c:hit(R+W-48,y,48,59,function() o.play() end,"Play sound")
        end
        c:hit(R,y,W-s,59,o.change,(o.detail or "").."|n"..(o.value or ""))
        rule(c,R,y+60,W,.33)
    end
end

local function editions(c,v)
    heading(c,L,"Forever PvP")
    heading(c,R,"Choose an edition")
    paint(c,"Chart",L-4,151,W+8,226)
    paint(c,"Seal",L+143,302,124,124)
    c:icon("Maps",L+178,337,54,ivory)
    write(c,L,429,W,34,"Atlas",25,rust,"CENTER")
    empty(c,L,466,"An adventurer's field journal")
    button(c,L+85,511,W-170,30,"Back to the journal",function() chapter(v,1) end)
    local first,last=flip(c,v,"editions",v.designs,4,R,519)
    for i=first,last do
        local d,y=v.designs[i],144+(i-first)*91
        if d.active then wash(c,R,y,W,89,pine,.12) end
        c:icon(d.icon,R+10,y+23,42,d.active and pine or rust)
        write(c,R+66,y+10,240,32,d.title,20)
        write(c,R+66,y+43,W-73,30,d.caption,13,sepia)
        write(c,R+311,y+10,90,32,d.active and "Active" or "Use  >",14,d.active and pine or rust,"RIGHT")
        rule(c,R,y+89,W)
        c:hit(R,y,W,89,function() d.choose() end)
    end
end

local pages = { home=home, maps=maps, history=history, match=match, gear=gear,
                quests=quests, world=world, settings=settings, designs=editions }
function D.draw(canvas,v)
    page.canvas=canvas
    local c=page
    if showRoll ~= v.page then showRoll = nil end
    binding(c,v)
    if showRoll then roll(c,v)
    else (pages[v.page] or home)(c,v) end
end


-- The field strip uses the same leather, ribbon and ink as the book. Its
-- live masthead and score are fixed so the secure call points never shift
-- when a forecast, queue or reputation record appears.
local function strip(c,x,y,w,h,top)
    c:rect(x,y,w,h,top and bark or dark,-6,.96)
    c:rect(x,y+h-1,w,1,gilt,-4,.42)
    c:rect(x,y,2,h,gilt,-4,.68)
    c:rect(x+w-2,y,2,h,gilt,-4,.68)
end

local function tab(c,x,y,w,h,str,fn,tip)
    paint(c,"Bookmark",x,y,w,h,"8F4333",-2)
    write(c,x+3,y,w-9,h,str,12,ivory,"CENTER")
    if fn then c:hit(x,y,w,h,fn,tip) end
end

local function mast(c,h,w)
    strip(c,0,0,w,36,true)
    paint(c,"Seal",3,1,34,34)
    c:icon("Maps",11,9,18,ivory)
    local endSize = h.kind=="result" and 32 or 0
    write(c,42,0,w-153-endSize,34,h.title or "Atlas",14,ivory)
    write(c,w-108-endSize,0,99,34,h.timer or "",13,h.tint or "gold","RIGHT")
    if endSize>0 then
        c:icon("Close",w-27,9,18,"gold")
        if not h.preview then c:hit(w-32,0,31,35,h.dismiss,"Dismiss result") end
    end
    if not h.preview then c:hit(1,0,w-2-endSize,35,h.open,"Open journal") end
    return 36
end

-- A field chart has a fixed grid of secure pins. Only the ink inside a pin
-- changes on capture. Bounds are independent of its owner, timer and forecast.
local function chartPaper(c,w,y,height)
    c:rect(0,y,w,height,"E8CA90",-7)
    paint(c,"Chart",0,y,w,height,nil,-6)
    c:rect(0,y,2,height,bark,-4)
    c:rect(w-2,y,2,height,bark,-4)
end

local function standards(c,h,w,y)
    local half=math.floor(w/2)
    for i,s in ipairs(h.scores or {}) do
        local x=(i-1)*half+5
        local span=half-10
        local color=s.color or "gold"
        paint(c,"Bookmark",x,y+1,span,31,i==1 and "24465C" or "81352C")
        write(c,x+10,y+2,span-80,26,s.label,12,color)
        write(c,x+span-68,y+2,57,26,s.value,15,ivory,"RIGHT")
        local size=(span-24)*math.max(0,math.min(1,s.pct or 0))
        c:rect(x+10,y+27,span-24,2,dark,-2,.76)
        if size>0 then c:rect(x+10,y+27,size,2,color,-1) end
    end
    if not h.preview and h.scoreHit then h.scoreHit(0,y,w,33) end
end

local function pin(c,h,n,x,y,w,height)
    -- Reserve both call slots even on a quiet node.
    local color=n.color or "sub"
    local textW=w-77
    local title=n.name or n.short or ""
    if #title*7>textW then title=n.short or title end
    paint(c,"Bookmark",x+11,y+2,w-11,height-1,"311F15",-4)
    paint(c,"Bookmark",x+11,y,w-11,height-1,"44291D",-3)
    local cy=y+math.floor((height-32)/2)
    c:art("Disc",x,cy,32,32,dark,-2)
    c:art("Disc",x+1,cy+1,30,30,color,-1)
    c:art("Disc",x+3,cy+3,26,26,dark,0)
    if n.icon then c:icon(n.icon,x+6,cy+6,20,color) end
    local mid=math.floor(height/2)
    write(c,x+33,y+1,textW,mid-1,title,12,ivory)
    write(c,x+33,y+mid,textW,height-mid-3,n.status,11,color)
    if n.pct and n.pct>0 then c:rect(x+31,y+height-4,(w-41)*math.min(1,n.pct),2,color,0) end
    if not h.preview and n.bind then n.bind(x,y,w,height) end
end

local function chartControl(c,h,x,y,w,teams)
    local action=teams and h.teams or h.cycle
    local label=teams and "Teams" or h.mode=="Objectives" and "Fold map" or (h.mode or "View").."  >"
    paint(c,"Bookmark",x,y,w,27,teams and "27564D" or "843529",-3)
    write(c,x+3,y,w-9,26,label,12,ivory,"CENTER")
    if not h.preview then c:hit(x,y,w,27,action,teams and "Team composition" or "Change display") end
end

-- Slot order is northwest, northeast, center, southwest, southeast.
-- The orders come from the battleground itself, independent of status
-- icons. Keep the smithy (Basin #2) and the flag (Isles #5) central.
local basinSlots={1,3,4,2,5}
local islandSlots={1,2,4,5,3}
local function tactical(c,h,w,y)
    local nodes=h.mode=="Objectives" and h.nodes or {}
    local count=#nodes
    local span=math.floor((w-26)/2)
    local x1,x2=8,w-8-span
    local center=math.floor((w-span)/2)
    local wing=center-13
    local rows=math.ceil(count/2)
    local dense=count>5
    local middle=count>=3 and count<=5
    local body=dense and (rows*36+37) or count>=4 and 144 or count>0 and 98 or 34
    local bottom=y+34+body
    local height=34+body+(h.estimate and 28 or 0)
    chartPaper(c,w,y,height)
    standards(c,h,w,y)
    local top=y+34
    if dense then
        for i,n in ipairs(nodes) do
            pin(c,h,n,i<=rows and x1 or x2,top+((i-1)%rows)*36,span,35)
        end
    elseif middle then
        local cells={{x1,top+3},{x2,top+3},{center,top+52},{x1,top+101},{x2,top+101}}
        local plan= count==3 and {1,2,3} or {1,2,4,5}
        if count==5 then plan=h.scene=="Isles" and islandSlots or basinSlots end
        for i,n in ipairs(nodes) do
            local point=cells[plan[i]]
            pin(c,h,n,point[1],point[2],span,40)
        end
    elseif count>0 then
        pin(c,h,nodes[1],x1,top+5,span,40)
        if nodes[2] then pin(c,h,nodes[2],x2,top+53,span,40) end
    end
    if middle then
        if count==4 then
            paint(c,"Seal",math.floor(w/2)-20,top+52,40,40)
            c:icon("Maps",math.floor(w/2)-10,top+62,20,ivory)
        end
        chartControl(c,h,7,top+59,wing,false)
        chartControl(c,h,w-7-wing,top+59,wing,true)
    elseif count>0 and not dense then
        chartControl(c,h,x1,top+60,span,false)
        chartControl(c,h,x2,top+12,span,true)
    else
        local size=math.floor(w*.33)
        chartControl(c,h,8,bottom-31,size,false)
        chartControl(c,h,w-8-size,bottom-31,size,true)
        paint(c,"Seal",math.floor(w/2)-16,bottom-34,32,32)
        c:icon("Maps",math.floor(w/2)-8,bottom-26,16,ivory)
    end
    if h.estimate then
        wash(c,5,bottom,w-10,25,"F4DCAA",.94)
        write(c,8,bottom,w-16,25,h.estimate,13,ink,"CENTER")
        if not h.preview and h.estimateHit then h.estimateHit(0,bottom,w,26) end
    end
    return y+height
end

local function gains(c,h,w,y)
    strip(c,0,y,w,38,true)
    local half=math.floor(w/2)
    for i,g in ipairs(h.gains or {}) do
        local x=(i-1)*half
        write(c,x+9,y+1,52,19,g.label,12,"sub")
        write(c,x+63,y+1,half-72,19,g.value,14,"gold","RIGHT")
        write(c,x+9,y+20,half-18,15,g.rate,12,"mint","RIGHT")
        if not h.preview then c:hit(x,y,half,37,nil,g.tip) end
    end
    c:rect(half,y+4,1,30,gilt,-2,.58)
    return y+38
end

local function travel(c,h,w,y)
    strip(c,0,y,w,63)
    write(c,9,y+1,96,23,h.rank,14,"gold")
    write(c,106,y+1,w-114,23,h.progress,12,"sub","RIGHT")
    meter(c,8,y+24,w-16,h.rankPct,"gold")
    if not h.preview then c:hit(0,y,w,30,nil,h.rankTip) end
    local marks=h.marks or {}
    local mw=math.floor((w-105)/math.max(1,#marks))
    write(c,9,y+30,89,14,"Honor",11,"sub")
    write(c,9,y+44,89,17,h.honor,13,ivory)
    for i,m in ipairs(marks) do
        local x=101+(i-1)*mw
        if h.preview then c:icon("Honor",x,y+35,22,"gold")
        elseif m.id then c:item(x,y+35,22,m.id) end
        write(c,x+23,y+32,mw-24,29,m.value,11,"sub","CENTER")
        if not h.preview then c:hit(x+23,y+32,mw-24,29,nil,m.tip) end
    end
    y=y+63
    for _,q in ipairs(h.queues or {}) do
        strip(c,0,y,w,25,true)
        c:icon(q.ready and "Check" or "Clock",8,y+4,16,q.ready and "mint" or gilt)
        write(c,32,y,w-153,24,q.name,12,ivory)
        write(c,w-117,y,109,24,q.time,12,q.ready and "mint" or "gold","RIGHT")
        y=y+25
    end
    return y
end

local function pocketBook(c,h,w,y)
    -- Kills and damage are on the verso. Earnings and hourly rates occupy
    -- the facing leaf, so a long number never has to share a five-cell row.
    local half=math.floor(w/2)
    local height=89
    paint(c,"Binding",0,y,w,height,nil,-6)
    local cw=math.floor((half-28)/3)
    for i,s in ipairs(h.stats or {}) do
        if i<=3 then
            local x=14+(i-1)*cw
            write(c,x,y+7,cw,16,s.label,11,sepia,"CENTER")
            write(c,x,y+23,cw,19,s.value,15,i==3 and rust or pine,"CENTER")
        else
            local t=y+44+(i-4)*18
            write(c,17,t,61,17,s.label,11,sepia)
            write(c,79,t,half-94,17,s.value,13,ink,"RIGHT")
        end
    end
    rule(c,16,y+42,half-30)
    for i,g in ipairs(h.gains or {}) do
        local x,t=half+15,y+7+(i-1)*38
        write(c,x,t,47,18,g.label,12,rust)
        write(c,x+48,t,half-80,18,g.value,15,ink,"RIGHT")
        write(c,x,t+18,half-32,16,g.rate,12,pine,"RIGHT")
        if not h.preview then c:hit(x,t,half-32,35,nil,g.tip) end
    end
    rule(c,half+15,y+42,half-32)
    return y+height
end

local function reputation(c,h,w,y)
    local r=h.rep
    if not r then return y end
    strip(c,0,y,w,29)
    local split=math.floor(w*.5)
    write(c,8,y,split-9,23,r.label,12,"sub")
    write(c,split,y,w-split-72,23,r.value,12,ivory,"RIGHT")
    write(c,w-71,y,63,23,r.gain,12,"mint","RIGHT")
    meter(c,8,y+23,w-16,r.pct,"mint")
    if not h.preview then c:hit(0,y,w,28,nil,r.tip) end
    return y+29
end

function D.hud(c,h)
    local w=h.w or 320
    local live, result=h.kind=="live", h.kind=="result"
    local y=mast(c,h,w)
    if live then y=tactical(c,h,w,y) end
    if live or result then
        if h.small or not h.stats or #h.stats==0 then y=gains(c,h,w,y)
        else y=pocketBook(c,h,w,y) end
        y=reputation(c,h,w,y)
    else
        y=travel(c,h,w,y)
        y=gains(c,h,w,y)
    end
    if result then
        strip(c,0,y,w,31)
        tab(c,4,y+2,126,26,(h.small and "Small" or "Full").."   >",not h.preview and h.cycle or nil,"Change display")
        write(c,134,y,w-144,30,h.result,15,"gold","RIGHT")
        y=y+31
    end
    if live and h.alerts then return h.alerts(y) end
    return y
end

function D.panel(c,p)
    local x,y,w=p.x,p.y,p.w
    strip(c,x,y,w,29,true)
    paint(c,"Seal",x+3,y,29,29)
    write(c,x+4,y,26,28,p.count,12,ivory,"CENTER")
    write(c,x+36,y,w-109,28,p.title,14,"gold")
    if p.toggle then
        tab(c,x+w-70,y+2,65,24,p.muted and "Muted" or "Sound",p.toggle,"Toggle sound")
    end
    return 29
end

function D.alert(c,a)
    local x,y,w=a.x,a.y,a.w
    strip(c,x,y,w,25)
    local offset=a.name and a.name~="" and math.floor(w*.27) or 0
    if offset>0 then write(c,x+7,y,offset-6,23,a.name,12,a.tint or "sub") end
    write(c,x+offset+8,y,w-offset-44,23,a.message,12,ivory)
    write(c,x+w-35,y,28,23,a.seconds,12,"gold","RIGHT")
    if a.pct and a.pct>0 then c:rect(x+3,y+22,(w-6)*math.min(1,a.pct),2,a.tint or gilt,-1) end
    if a.tip then c:hit(x,y,w,25,nil,a.tip) end
    return 25
end

function D.threat(c,t)
    local x,y,w=t.x,t.y,t.w
    strip(c,x,y,w,37,t.selected)
    local color=t.color or ivory
    local flag=t.danger and "red" or t.active and "gold" or "sub"
    c:rect(x+2,y,3,36,flag,-1)
    if t.targeting or t.selected then c:icon("ThreatTracker",x+9,y+9,18,flag) end
    local split = math.floor(w*.5)
    local label=write(c,x+32,y,split-35,19,t.name,13,color)
    write(c,x+split,y,w-split-8,19,t.warning or t.reason or t.ping or "",12,flag,"RIGHT")
    write(c,x+32,y+19,split-35,16,(t.level or "").."  "..(t.class or ""),11,"sub")
    local state=t.targeting and "Targeting you" or t.selected and "Target" or t.active and "Nearby" or ""
    if t.ping and (t.warning or t.reason) then state=t.ping end
    local age=t.age and ("  "..math.floor(t.age).."s") or ""
    write(c,x+split,y+19,w-split-8,16,state..age,11,"sub","RIGHT")
    return 37,label
end



-- Smaller single-page slips use the verso of the same book texture.
local function slip(c,w,h)
    local sheet=c:art("Strip",0,0,w,h,"FFFFFF",-7)
    sheet:SetTexture(path.."Binding.tga")
    sheet:SetTexCoord(0,.5,0,1)
end

D.teamWidth, D.teamHeight = 936, 608
D.compactWidth, D.compactHeight = 428, 448

local function compactTeams(c,v)
    local x,w = 42,v.w-70
    slip(c,v.w,v.h)
    write(c,x,32,w-110,30,v.map,18,ink)
    button(c,x+w-105,34,72,26,"Roster",function() v.toggle() end,true)
    c:icon("Close",x+w-21,38,19,rust)
    c:hit(x+w-30,33,30,27,function() v.close() end,"Close")
    rule(c,x,67,w)
    for i,side in ipairs(v.sides) do
        local u,shade=x+(i-1)*182,i==1 and ocean or rust
        write(c,u,75,173,23,side.label,17,shade,"CENTER")
        write(c,u,99,173,21,side.total.."   /   "..side.average,13,ink,"CENTER")
    end
    rule(c,x,126,w)
    for i,class in ipairs(v.classes) do
        local y=130+(i-1)*28
        if class.selected then wash(c,x,y,w,27,pine,.18) end
        write(c,x,y,76,27,class.left,15,ocean,"CENTER")
        write(c,x+77,y,w-154,27,class.label,14,class.selected and pine or ink,"CENTER")
        write(c,x+w-76,y,76,27,class.right,15,rust,"CENTER")
        c:hit(x,y,w,27,function() class.choose() end,"Filter roster by class")
        rule(c,x,y+27,w,.25)
    end
    write(c,x,388,w,24,"Choose a class to open the roster.",12,sepia,"CENTER")
end

local function muster(c,v,i,side,x)
    local w,shade=375,i==1 and ocean or rust
    paint(c,"Bookmark",x,82,160,43,shade)
    write(c,x+10,84,133,38,side.label,18,ivory,"CENTER")
    write(c,x+169,84,w-169,19,side.total.." players",14,shade,"RIGHT")
    write(c,x+169,104,w-169,19,side.average,13,sepia,"RIGHT")
    for j,class in ipairs(v.classes) do
        local u,y=x+((j-1)%3)*126,134+math.floor((j-1)/3)*30
        wash(c,u,y,122,27,shade,class.selected and .94 or .10)
        write(c,u+6,y,83,27,class.label,12,class.selected and ivory or ink)
        write(c,u+90,y,26,27,i==1 and class.left or class.right,13,class.selected and ivory or shade,"RIGHT")
        c:hit(u,y,122,27,function() class.choose() end,"Toggle class filter")
    end
    local first,last,prev,nextPage = v.slice(i,12)
    if #side.rows==0 then
        write(c,x,310,w,28,"No names to display.",14,sepia,"CENTER")
    end
    for j=first,last do
        local r,y=side.rows[j],235+(j-first)*24
        if r.heading then
            wash(c,x,y,w,23,shade,.17)
            c:icon(r.folded and "Plus" or "Minus",x+5,y+5,14,shade)
            write(c,x+27,y,w-32,23,r.name,14,shade)
            c:hit(x,y,w,23,r.toggle,r.tip)
        else
            if r.own then c:icon("Check",x+4,y+4,15,pine) end
            write(c,x+27,y,w-135,23,r.name,13,r.own and pine or ink)
            write(c,x+w-106,y,101,23,r.rank and "Rank "..r.rank or "",12,sepia,"RIGHT")
            c:hit(x,y,w,23,nil,r.tip)
        end
        rule(c,x,y+23,w,.24)
    end
    button(c,x,532,83,28,"<  Prev",prev)
    write(c,x+89,532,w-178,28,#side.rows>0 and (first.." – "..last.."  /  "..#side.rows) or "—",12,sepia,"CENTER")
    button(c,x+w-83,532,83,28,"More  >",nextPage)
end

function D.teams(c,v)
    if v.compact then compactTeams(c,v); return end
    paint(c,"Binding",0,0,v.w,v.h,nil,-7)
    write(c,51,39,375,34,v.map,22)
    button(c,510,42,99,29,"Fold all",function() v.foldAll(true) end)
    button(c,616,42,99,29,"Expand all",function() v.foldAll(false) end)
    button(c,722,42,113,29,"Compact",function() v.toggle() end,true,nil,pine)
    c:icon("Close",858,46,22,rust)
    c:hit(847,40,38,34,function() v.close() end,"Close roster")
    for i,side in ipairs(v.sides) do muster(c,v,i,side,i==1 and 51 or 510) end
end

D.editorWidth, D.editorHeight = 440, 482
function D.editor(c,v)
    local x,w=43,v.w-72
    slip(c,v.w,v.h)
    write(c,x,32,w-69,37,"Arrange the field kit",20)
    paint(c,"Seal",x+w-54,24,52,52)
    c:icon("Settings",x+w-40,38,24,ivory)
    choices(c,x,81,w,{"HUD","Alerts","Tracker"},v.selected,function(i) v.select(i) end)
    button(c,x,119,197,30,v.map,v.nextMap,false,"Left-click for next map|nRight-click for previous map",pine)
    button(c,x+203,119,w-203,30,v.state,v.nextState,false,"Left-click for next state|nRight-click for previous state",pine)
    write(c,x,155,w,24,"Drag a panel or click a number for precise placement.",12,sepia)
    rule(c,x,181,w)
    for i,f in ipairs(v.fields) do
        local y=185+(i-1)*35
        write(c,x+3,y,149,32,f.label,14)
        if f.edit then
            local adjust=f.change
            button(c,x+154,y+2,37,28,"-",adjust and function() adjust("RightButton") end,false,f.tip)
            wash(c,x+195,y+2,132,28,pine,.12)
            write(c,x+195,y+2,132,28,f.value,14,pine,"CENTER")
            c:hit(x+195,y+2,132,28,function() f.edit(x+195,y+2,132,28) end,f.tip)
            button(c,x+331,y+2,37,28,"+",adjust and function() adjust("LeftButton") end,false,f.tip)
        elseif f.change then
            button(c,x+154,y+2,w-154,28,f.value,f.change,false,f.tip)
        else
            write(c,x+154,y,w-159,32,f.value,14,sepia,"RIGHT")
            if f.tip then c:hit(x+154,y,w-154,32,nil,f.tip) end
        end
        rule(c,x,y+33,w,.25)
    end
    button(c,x,368,178,28,v.grid and "Grid on" or "Grid off",function() v.toggleGrid() end,v.grid,nil,pine)
    button(c,x+187,368,w-187,28,"Reset layout",function() v.reset() end)
    button(c,x,409,178,32,"Cancel",function() v.cancel() end)
    button(c,x+187,409,w-187,32,"Save layout",function() v.save() end,true,nil,pine)
end

if ForeverPvP_RegisterDesign then
    ForeverPvP_RegisterDesign(name,D)
else
    print(name.." requires the matching Forever PvP core.")
end
