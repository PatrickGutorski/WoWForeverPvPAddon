local name = ...
local D = {
    title = "Guide", icon = "Ranks", caption = "Plan your next objective",
    width = 1024, height = 640, font = "Fonts\\ARIALN.TTF",
    palette = {
        bg = "101519", nav = "161E23", card = "1B242A", raised = "253239",
        hover = "38515A", track = "10181D", active = "204346", dark = "080E11",
        text = "E6EDEB", sub = "B0C0C4", dim = "85989D", white = "FFFFFF",
        mint = "63E3CC", gold = "F6C36C", red = "FA877B", blue = "80BDFF", violet = "CAB0FF",
    },
}

local floor, min, max = math.floor, math.min, math.max
local pages = {}
local charactersOpen = false
local ink, line, zebra = "060A0D", "344249", "1F2A30"
local function num(v, n)
    if n ~= nil then return v.digits(n) end
end

local function clock(v, seconds)
    if seconds ~= nil then return v.clock(seconds) end
end

local function unit(n, total)
    if n and total and total > 0 then return max(0, min(1, n / total)) end
    return 0
end

local function faction(n)
    if n == 1 then return "Alliance", "blue" end
    if n == 0 then return "Horde", "red" end
    return "Unknown", "sub"
end

local function panel(c, x, y, w, h, color)
    c:rect(x, y, w, h, ink, -8)
    c:rect(x+1, y+1, w-2, h-2, color or "card", -7)
    c:rect(x+1, y+1, w-2, 1, line, -6)
end

local function scene(c, file, x, y, w, h)
    c:art(file, x+1, y+1, w-2, h-2, "white", -5, .82)
    c:rect(x+1, y+1, w-2, h-2, "08181D", -4, .45)
end

local function button(c, x, y, w, h, title, action, selected, tip, icon)
    local color = selected and "mint" or action and "text" or "dim"
    c:rect(x, y, w, h, ink, -3)
    c:rect(x+1, y+1, w-2, h-2, selected and "active" or action and "raised" or "nav", -2)
    c:rect(x+1, y+1, w-2, 1, selected and "mint" or line, -1)
    if icon then
        c:icon(icon, x+(title and 9 or floor((w-16)/2)), y+floor((h-16)/2), 16, color)
    end
    if title then
        local left = icon and 28 or 4
        c:label(x+left, y, w-left-4, h, title, 14, color, "CENTER")
    end
    if action or tip then c:hit(x, y, w, h, action, tip) end
end

local function segments(c, x, y, w, h, list, selected, pick)
    for i, label in ipairs(list) do
        local a, b = floor((i-1)*w/#list), floor(i*w/#list)
        button(c, x+a, y, b-a, h, label, function() pick(i) end, selected == i)
    end
end

local function toggle(c, x, y, w, label, value, action, tip)
    c:rect(x, y, w, 30, "raised")
    c:rect(x+8, y+7, 16, 16, ink, -3)
    if value then c:icon("Check", x+8, y+7, 16, "mint") end
    c:label(x+31, y, w-36, 30, label, 14, value and "mint" or "sub")
    c:hit(x, y, w, 30, function() action() end, tip)
end

local function heading(c, x, y, w, title, color)
    c:label(x, y, w, 24, title, 13, color or "sub")
end

local function metric(c, x, y, w, title, value, color)
    c:label(x+4, y, w-8, 20, title, 12, "sub", "CENTER")
    c:label(x+4, y+20, w-8, 28, value, 20, color or "text", "CENTER")
end

local function metrics(c, x, y, w, values)
    for i, col in ipairs(values) do
        local a, b = floor((i-1)*w/#values), floor(i*w/#values)
        if i > 1 then c:rect(x+a, y+5, 1, 38, line, -2) end
        metric(c, x+a, y, b-a, col[1], col[2], col[3])
    end
end

local function pager(c, x, y, first, last, total, prev, nextPage)
    local range = total == 0 and "0" or (first.." - "..last.." / "..total)
    c:label(x, y, 132, 28, range, 13, "sub", "RIGHT")
    button(c, x+142, y, 30, 28, nil, prev and function() prev() end, false, nil, "Left")
    button(c, x+174, y, 30, 28, nil, nextPage and function() nextPage() end, false, nil, "Right")
end

local function empty(c, x, y, w, h, title, hint)
    local my = y + floor(h/2)
    c:label(x+10, my-24, w-20, 25, title, 17, "text", "CENTER")
    c:label(x+10, my+1, w-20, 24, hint, 14, "sub", "CENTER")
end

local chapters = {
    { "home", "Overview", "Overview" }, { "maps", "Battlegrounds", "Maps" },
    { "history", "History", "History" }, { "quests", "Quests", "Ledger" },
    { "gear", "Rewards", "Gear" }, { "world", "Rivals", "ThreatTracker" },
    { "settings", "Settings", "Settings" },
}

-- The compass and the selected chapter share the same north marker.
local function compass(c, x, y)
    c:art("Disc", x+2, y+2, 34, 34, "mint", -4)
    c:art("Disc", x+3, y+3, 32, 32, "nav", -3)
    c:rect(x, y+18, 38, 2, "mint", -2)
    c:rect(x+18, y, 2, 38, "mint", -2)
    c:art("Disc", x+7, y+7, 24, 24, "nav", -1)
    for i = 0, 3 do
        c:rect(x+18-i, y+6+i*3, 2+2*i, 3, "gold", 1)
        c:rect(x+18-i, y+29-i*3, 2+2*i, 3, "mint", 1)
    end
end

local function header(c, v)
    c:rect(0, 0, v.w, 50, "nav", -8)
    c:rect(0, 49, v.w, 1, ink, -7)
    compass(c, 14, 6)
    c:label(61, 3, 119, 18, "FOREVER PVP", 12, "mint")
    c:label(61, 21, 119, 25, "Guide", 22, "text")
    -- Keep the title free of buttons so the frame can be dragged from here.
    for y = 17, 33, 4 do
        c:rect(166, y, 2, 2, line, -2)
        c:rect(171, y, 2, 2, line, -2)
    end

    local tint = "text"
    for _, ch in ipairs(v.characters) do
        if ch.selected then local _, color = faction(ch.team) tint = color end
    end
    panel(c, 188, 8, 244, 34, charactersOpen and "active" or "raised")
    c:icon("Characters", 199, 16, 18, tint)
    c:label(226, 8, 118, 34, v.name, 16, "text")
    c:label(344, 8, 58, 34, v.offline and "OFFLINE" or "LIVE", 12, v.offline and "gold" or "mint", "RIGHT")
    c:icon("Right", 409, 18, 14, "dim")
    c:hit(188, 8, 244, 34, function()
        charactersOpen = not charactersOpen and v.page
        v.refresh()
    end, "Choose character")
    segments(c, 448, 8, 472, 34, v.periods, v.period, v.setPeriod)
    button(c, 934, 8, 36, 34, nil, function() charactersOpen = false v.go("designs") end,
        not charactersOpen and v.page == "designs", "Choose interface")
    c:rect(944, 17, 7, 7, "mint", 1)
    c:rect(953, 17, 7, 7, "blue", 1)
    c:rect(944, 26, 7, 7, "gold", 1)
    c:rect(953, 26, 7, 7, "violet", 1)
    button(c, 974, 8, 36, 34, nil, function() charactersOpen = false v.close() end, false, "Close", "Close")

    local page = v.page == "match" and "history" or v.page
    c:rect(0, 50, v.w, 39, ink, -8)
    for i, ch in ipairs(chapters) do
        local active = not charactersOpen and ch[1] == page
        local x, width = floor((i-1)*v.w/#chapters), floor(i*v.w/#chapters)
        width = width - x
        c:rect(x, 50, width-1, 38, active and "active" or "card", -7)
        if active then c:rect(x, 86, width-1, 2, "mint", -4) end
        c:icon(ch[3], x+13, 61, 16, active and "mint" or "dim")
        c:label(x+36, 50, width-42, 38, ch[2], 15, active and "mint" or "text")
        c:hit(x, 50, width-1, 38, function()
            charactersOpen = false
            if ch[1] == "maps" then v.map(nil)
            elseif ch[1] == "history" then v.history(nil)
            else v.go(ch[1]) end
        end)
    end
end

local function characters(c, v)
    panel(c, 14, 102, 996, 524)
    c:label(34, 116, 640, 32, "Choose character", 22, "text")
    button(c, 850, 116, 140, 32, "Back", function() charactersOpen = false v.refresh() end, false, nil, "Left")
    local a, b, prev, nextPage = v.slice("guideCharacters", v.characters, 21)
    for i = a, b do
        local ch = v.characters[i]
        local x, y = 34+320*((i-a)%3), 166+57*floor((i-a)/3)
        local side, color = faction(ch.team)
        panel(c, x, y, 312, 51, ch.selected and "active" or "raised")
        c:rect(x+1, y+1, 3, 49, color, -4)
        c:icon("Characters", x+16, y+14, 22, color)
        c:label(x+50, y+4, 216, 24, ch.name, 17, "text")
        c:label(x+50, y+28, 216, 18, side, 13, color)
        c:icon(ch.selected and "Check" or "Right", x+278, y+17, 16, ch.selected and "mint" or "sub")
        c:hit(x, y, 312, 51, function() charactersOpen = false ch.choose() end)
    end
    pager(c, 786, 582, a, b, #v.characters, prev, nextPage)
end

function pages.designs(c, v)
    panel(c, 14, 102, 996, 524)
    c:label(34, 116, 640, 32, "Choose interface", 22, "text")
    button(c, 850, 116, 140, 32, "Back", function() v.back() end, false, nil, "Left")
    local a, b, prev, nextPage = v.slice("guideDesigns", v.designs, 4)
    local scenes = { "Pines", "Frost", "Isles", "Dusk" }
    for i = a, b do
        local d = v.designs[i]
        local x, y = 34+482*((i-a)%2), 166+199*floor((i-a)/2)
        panel(c, x, y, 474, 190, d.active and "active" or "raised")
        scene(c, scenes[i-a+1], x, y, 474, 122)
        c:icon(d.icon, x+20, y+66, 34, d.active and "mint" or "text")
        c:label(x+68, y+64, 388, 40, d.title, 26, "white", "LEFT", true)
        c:label(x+20, y+122, 308, 66, d.caption, 16, "text")
        c:label(x+332, y+122, 120, 66, d.active and "ACTIVE" or "SELECT  >", 14, d.active and "mint" or "gold", "RIGHT")
        c:hit(x, y, 474, 190, function() d.choose() end)
    end
    if #v.designs > 4 then pager(c, 786, 582, a, b, #v.designs, prev, nextPage) end
end

local function records(c, v, x, y, w, bests)
    panel(c, x, y, w, 264)
    c:icon("Ranks", x+16, y+14, 16, "gold")
    heading(c, x+42, y+10, w-58, "PERSONAL BESTS", "gold")
    for i, record in ipairs(bests) do
        local ry = y+44+(i-1)*43
        local m = record.match
        c:rect(x+1, ry, w-2, 42, i%2 == 1 and zebra or "card")
        c:label(x+18, ry, w-187, 42, record.label, 15, "sub")
        c:label(x+w-167, ry, 126, 42, record.value, 17, m and "text" or "dim", "RIGHT")
        if m then
            c:icon("Right", x+w-30, ry+14, 14, "mint")
            c:hit(x+1, ry, w-2, 42, function() v.match(m) end, m.map.."  |  "..(m.ended and v.stamp(m.ended) or "Open match"))
        end
    end
    if #bests == 0 then empty(c, x, y+44, w, 216, "No records yet", "Finish a match to see your bests.") end
end

local function mark(c, x, y, entry)
    if entry.id then c:item(x, y, 22, entry.id) end
    c:label(x+26, y, 48, 22, entry.marks, 15, "gold")
end

local function performance(c, v, x, y, w, s)
    local wait = s.q and s.q > 0 and s.wait and floor(s.wait/s.q)
    metrics(c, x, y, w, {
        {"HONOR", num(v, s.h), "gold"}, {"HONOR / HR", num(v, s.hour)},
        {"RP", num(v, s.rp), "mint"}, {"RP / HR", num(v, s.rpHour)},
        {"TIME PLAYED", clock(v, s.sec)}, {"AVG. QUEUE", clock(v, wait or nil)},
    })
end

local function recordStrip(c, v, x, y, w, source)
    local games = source.games
    c:label(x, y, 160, 20, source.lifetime and "LIFETIME RECORD" or "PERIOD RECORD", 12, "sub")
    c:label(x, y+20, 160, 28, games and num(v, games).." matches" or nil, 18, "text")
    local left, width = x+176, w-176
    c:label(left, y, 114, 28, source.wins and num(v, source.wins).." wins" or nil, 15, "mint")
    c:label(left+114, y, width-228, 28, source.rate, 17, "text", "CENTER")
    c:label(left+width-114, y, 114, 28, source.losses and num(v, source.losses).." losses" or nil, 15, "red", "RIGHT")
    c:rect(left, y+34, width, 8, "track")
    local won = floor(width*unit(source.wins, games))
    local lost = min(width-won, floor(width*unit(source.losses, games)))
    if won > 0 then c:rect(left, y+34, won, 8, "mint", -2) end
    if lost > 0 then c:rect(left+width-lost, y+34, lost, 8, "red", -2) end
end

-- Choose what to work on before opening the full report. Keep the chosen
-- activity when returning from a catalog, quest, or map comparison.
local track = 1
local function nextObjective(c, v)
    c:icon("Ranks", 34, 120, 17, "gold")
    heading(c, 62, 116, 196, "NEXT OBJECTIVE", "gold")
    segments(c, 267, 113, 325, 29, {"Rank", "Weekly quest", "Queue"}, track, function(i)
        track = i
        v.refresh()
    end)
    local title, detail, note, tip, nextLabel, open, icon
    if track == 1 then
        local goal = v.goal
        title = goal.reward or goal.title
        detail, note, tip = goal.progress, goal.estimate or "Earn rank points from battles and quests.", v.rankTip
        if v.rank == 14 then note = "Review gear available at your rank." end
        nextLabel, open, icon = "Rank rewards", function() v.rewards("ranks") end, "Gear"
    elseif track == 2 then
        local current
        for _,q in ipairs(v.quests) do if q.current then current = q break end end
        title = current and "Week "..current.week.."    /    "..current.title or "Field of Honor"
        detail = current and current.status.."    •    "..current.reward or v.questSummary
        note = "Wizzik Dustfizz    •    Gadgetzan, Tanaris"
        tip = title.."|n"..detail.."|n"..note
        nextLabel, open, icon = "Quest log", function() v.go("quests") end, "Field"
    else
        title = "Choose a battleground"
        detail, note = "Honor    "..v.bestHonor, "Rank points    "..v.bestRP
        tip = (v.queued and "Includes queue time" or "Play time only").."|nCompare both rates and sample sizes."
        nextLabel, open, icon = "Compare rates", function() v.map(nil) end, "Maps"
    end
    c:label(34, 146, 558, 34, title, 22, "white", "LEFT", true)
    c:label(34, 180, 558, 23, detail, 16, "text", "LEFT", true)
    c:label(34, 208, 402, 30, note, 15, "gold", "LEFT", true)
    button(c, 450, 207, 142, 31, nextLabel, open, true, tip, icon)
    c:hit(19, 144, 582, 61, open, tip)
    c:hit(34, 208, 402, 30, open, tip)
end

function pages.home(c, v)
    panel(c, 14, 102, 996, 152)
    scene(c, "Citadel", 14, 102, 996, 152)
    c:rect(15, 103, 596, 150, "091519", -3, .46)
    c:rect(15, 103, 3, 150, "gold", -2)
    nextObjective(c, v)

    c:rect(612, 103, 397, 150, "091519", -3, .69)
    c:label(630, 114, 165, 32, v.rank and "Rank "..v.rank or "Unranked", 22, "text")
    local progress = v.step and v.threshold and (num(v, v.step).." / "..num(v, v.threshold).." RP")
    c:label(795, 114, 196, 32, progress, 15, "mint", "RIGHT")
    c:bar(630, 151, 361, 8, unit(v.step, v.threshold), "mint")
    metrics(c, 620, 177, 380, {{"HONOR", num(v, v.honor), "gold"}, {"TOTAL RP", num(v, v.rp)}, {"WEEKLY RP", v.weekly}})
    c:hit(612, 103, 397, 150, nil, v.rankTip)

    panel(c, 14, 264, 996, 88)
    recordStrip(c, v, 32, 283, 442, v)
    c:rect(490, 276, 1, 64, line)
    performance(c, v, 497, 283, 506, v.s)
    c:hit(14, 264, 996, 88, function() v.history(nil) end, "Open match history|n"..v.performanceTip)

    panel(c, 14, 362, 598, 264)
    heading(c, 32, 372, 210, "BATTLEGROUNDS", "mint")
    c:label(242, 372, 164, 24, "REPUTATION", 12, "sub")
    c:label(408, 372, 78, 24, "WIN RATE", 12, "sub", "CENTER")
    c:label(514, 372, 76, 24, "MARKS", 12, "sub")
    for i, entry in ipairs(v.maps) do
        local y = 406+54*(i-1)
        c:rect(15, y, 596, 53, i%2 == 1 and zebra or "card")
        scene(c, entry.scene, 15, y, 212, 53)
        c:label(32, y, 186, 53, entry.name, 16, "white", "LEFT", true)
        c:label(242, y+5, 151, 25, entry.tier, 15, "text")
        c:bar(242, y+34, 145, 5, entry.rep or 0, "mint")
        c:label(408, y, 78, 53, entry.rate, 16, "text", "CENTER")
        mark(c, 514, y+15, entry)
        c:icon("Right", 582, y+19, 14, "mint")
        c:hit(15, y, 488, 53, function() v.map(entry) end, entry.detail)
        c:hit(576, y, 34, 53, function() v.map(entry) end, "Open battleground")
    end
    records(c, v, 622, 362, 388, v.bests)
end

local function mapTabs(c, v, y, action)
    local function tab(x, w, entry)
        local selected = entry and v.focus and entry.name == v.focus.name or not entry and not v.focus
        button(c, x, y, w, 35, entry and entry.name or "All battlegrounds", function() action(entry) end, selected)
    end
    tab(14, 183)
    for i, entry in ipairs(v.maps) do tab(197+203*(i-1), 203, entry) end
end

local function detail(c, v, entry)
    panel(c, 14, 147, 996, 130)
    scene(c, entry.scene, 14, 147, 996, 130)
    c:rect(15, 148, 994, 128, "08181D", -3, .35)
    c:label(32, 162, 490, 32, entry.name, 24, "white", "LEFT", true)
    c:label(32, 202, 232, 24, entry.tier, 16, "mint")
    c:label(264, 202, 238, 24, entry.amount, 15, "text", "RIGHT")
    c:bar(32, 235, 470, 7, entry.rep or 0, "mint")
    c:hit(14, 147, 504, 130, nil, entry.detail)
    heading(c, 572, 183, 132, "MARKS", "gold")
    mark(c, 572, 215, entry)
    button(c, 772, 167, 216, 37, "Reputation rewards", function() v.rewards("maps", entry) end, true, nil, "Gear")
    button(c, 772, 214, 216, 37, "View matches", function() v.history(entry) end, false, nil, "History")
    panel(c, 14, 287, 996, 65)
    recordStrip(c, v, 32, 295, 442, entry)
    performance(c, v, 497, 295, 506, entry.summary)
    panel(c, 14, 362, 598, 264)
    heading(c, 32, 372, 286, "PERFORMANCE", "mint")
    toggle(c, 407, 370, 184, "Include queue time", v.queued, v.toggleQueue)
    metrics(c, 22, 415, 582, {
        {"HONOR / HR", num(v, entry.rates.hour), "gold"}, {"HONOR SAMPLES", num(v, entry.rates.honorN)},
        {"RP / HR", num(v, entry.rates.rpHour), "mint"}, {"RP SAMPLES", num(v, entry.rates.rpN)},
    })
    c:rect(32, 481, 560, 1, line)
    heading(c, 32, 501, 554, "OBJECTIVES")
    c:label(32, 532, 554, 40, entry.objectives, 16, "text")
    c:hit(32, 532, 554, 40, nil, entry.objectives)
    button(c, 32, 580, 188, 30, "Compare rates", function() v.map(nil) end, false, nil, "Left")
    records(c, v, 622, 362, 388, entry.bests)
end

function pages.maps(c, v)
    mapTabs(c, v, 102, v.map)
    if v.focus then return detail(c, v, v.focus) end
    panel(c, 14, 147, 996, 78)
    heading(c, 32, 156, 362, "BEST HONOR / HR", "gold")
    heading(c, 414, 156, 362, "BEST RP / HR", "mint")
    c:label(32, 180, 362, 32, v.bestHonor, 18, "text")
    c:label(414, 180, 362, 32, v.bestRP, 18, "text")
    toggle(c, 800, 171, 190, "Include queue time", v.queued, v.toggleQueue)
    panel(c, 14, 235, 996, 391)
    local columns = {
        {32, 220, "BATTLEGROUND"}, {270, 166, "REPUTATION"}, {444, 84, "MARKS"},
        {535, 76, "WIN RATE"}, {625, 84, "QUEUE"}, {721, 120, "HONOR / HR"}, {860, 110, "RP / HR"},
    }
    for _, col in ipairs(columns) do heading(c, col[1], 242, col[2], col[3]) end
    local maxHonor, maxRP = 1, 1
    for _, entry in ipairs(v.maps) do
        maxHonor, maxRP = max(maxHonor, entry.rates.hour or 0), max(maxRP, entry.rates.rpHour or 0)
    end
    for i, entry in ipairs(v.maps) do
        local y, rates = 274+(i-1)*87, entry.rates
        c:rect(15, y, 994, 86, i%2 == 1 and zebra or "card")
        scene(c, entry.scene, 15, y, 238, 86)
        c:label(32, y+11, 212, 34, entry.name, 18, "white", "LEFT", true)
        c:label(32, y+46, 212, 24, entry.games and num(v, entry.games)..(entry.lifetime and " lifetime games" or " games") or nil, 14, "text")
        c:label(270, y+10, 162, 24, entry.tier, 15, "mint")
        c:bar(270, y+39, 144, 5, entry.rep or 0, "mint")
        c:label(270, y+49, 162, 22, entry.amount, 13, "sub")
        mark(c, 444, y+32, entry)
        c:label(535, y, 76, 86, entry.rate, 17, "text")
        c:label(625, y, 84, 86, entry.queue, 16, "text")
        c:label(721, y+16, 120, 32, num(v, rates.hour), 18, "text")
        c:bar(721, y+54, 110, 5, unit(rates.hour, maxHonor), "gold")
        c:label(860, y+16, 110, 32, num(v, rates.rpHour), 18, "text")
        c:bar(860, y+54, 100, 5, unit(rates.rpHour, maxRP), "mint")
        c:icon("Right", 980, y+35, 16, "mint")
        local open = function() v.map(entry) end
        c:hit(15, y, 420, 86, open, entry.detail)
        c:hit(470, y, 539, 86, open, "View records, objectives and rewards")
    end
end

local function resultColor(result)
    return result == "Win" and "mint" or result == "Loss" and "red" or "sub"
end

-- Columns declare the boundary once for both the heading and every row.
local function cells(c, cols, y, h, values, colors)
    for i, col in ipairs(cols) do
        local value = col[3]
        if values then value = values[i] end
        c:label(col[1], y, col[2], h, value, values and 15 or 12,
            colors and colors[i] or (values and "text" or "sub"), col[4] or "RIGHT")
    end
end

local function stripe(c, y, h, index)
    c:rect(15, y, 994, h-1, index%2 == 0 and zebra or "card")
end

local timelineOpen = false
function pages.history(c, v)
    mapTabs(c, v, 102, v.history)
    local a, b, prev, nextPage = v.slice("guideHistory", v.matches, 11)
    segments(c, 14, 147, 288, 33, v.results, v.result, v.setResult)
    c:label(320, 147, 420, 33, "~ Estimated honor     + Joined late", 14, "sub")
    pager(c, 804, 149, a, b, #v.matches, prev, nextPage)
    panel(c, 14, 190, 996, 436)
    local cols = {
        {32, 132, "ENDED", "LEFT"}, {168, 186, "BATTLEGROUND", "LEFT"}, {360, 64, "RESULT", "LEFT"},
        {430, 64, "QUEUE"}, {501, 69, "TIME"}, {576, 42, "KB"}, {624, 42, "HK"},
        {672, 44, "DTH"}, {722, 84, "DAMAGE"}, {810, 82, "HEALING"}, {896, 73, "HONOR"},
    }
    cells(c, cols, 192, 34)
    if #v.matches == 0 then empty(c, 14, 226, 996, 400, "No matches found", "Try another map, result or period.") end
    for i = a, b do
        local m, y = v.matches[i], 226+(i-a)*36
        stripe(c, y, 36, i-a)
        local tint = resultColor(m.result)
        c:rect(15, y, 3, 35, tint, -4)
        cells(c, cols, y, 36, {
            m.ended and v.stamp(m.ended), m.map, (m.result or "Unknown")..(m.joinedLate and " +" or ""),
            clock(v, m.wait), clock(v, m.duration), m.killingBlows, m.honorableKills, m.deaths,
            num(v, m.damageDone), num(v, m.healingDone), v.honorText(m),
        }, {[1]="sub", [3]=tint, [4]="sub", [11]="gold"})
        c:icon("Right", 981, y+11, 14, "mint")
        c:hit(15, y, 994, 35, function() timelineOpen = false v.match(m) end, "Review match")
    end
end

function pages.match(c, v)
    local m = v.m
    button(c, 14, 102, 98, 34, "Back", function() v.back() end, false, nil, "Left")
    if not m then return empty(c, 14, 150, 996, 440, "Match unavailable", "Choose another match from history.") end
    c:label(130, 102, 288, 34, m.map, 22, "text")
    c:label(420, 102, 154, 34, (m.result or "Unknown")..(m.joinedLate and "   /   Late join" or ""), 17, resultColor(m.result))
    c:label(580, 102, 244, 34, m.ended and v.stamp(m.ended), 15, "sub", "RIGHT")
    c:label(832, 102, 178, 34, "Details   ?", 15, "mint", "RIGHT")
    c:hit(120, 102, 890, 34, nil, v.matchTip)
    panel(c, 14, 146, 996, 67)
    metrics(c, 20, 155, 984, {
        {"DURATION", clock(v, m.duration)}, {"QUEUE", clock(v, m.wait)}, {"KB", m.killingBlows},
        {"HK", m.honorableKills}, {"DEATHS", m.deaths}, {"DAMAGE", num(v, m.damageDone)},
        {"HEALING", num(v, m.healingDone)}, {"HONOR", v.honorText(m), "gold"},
        {"RP", num(v, m.rp), "mint"}, {"REP", num(v, m.repGained)},
    })
    c:hit(14, 146, 996, 67, nil, v.matchTip)
    segments(c, 14, 223, 260, 32, {"Roster", "Timeline"}, timelineOpen and 2 or 1,
        function(i) timelineOpen = i == 2 v.refresh() end)
    if not timelineOpen then segments(c, 298, 223, 303, 32, v.teams, v.team, v.setTeam) end
    local rows = timelineOpen and v.timeline or v.roster
    local a, b, prev, nextPage = v.slice(timelineOpen and "guideTimeline" or "guideRoster", rows, 9)
    pager(c, 804, 225, a, b, #rows, prev, nextPage)
    panel(c, 14, 265, 996, 296)
    local cols = timelineOpen and {{32, 100, "TIME", "LEFT"}, {142, 844, "EVENT", "LEFT"}} or {
        {32, 216, "PLAYER", "LEFT"}, {252, 108, "TEAM", "LEFT"}, {365, 65, "KB"},
        {438, 67, "HK"}, {512, 77, "DEATHS"}, {598, 121, "DAMAGE"},
        {728, 121, "HEALING"}, {858, 128, "HONOR"},
    }
    cells(c, cols, 267, 30)
    for i = a, b do
        local r, y = rows[i], 297+(i-a)*29
        stripe(c, y, 29, i-a)
        if timelineOpen then
            c:rect(122, y+10, 7, 7, "mint", -2)
            cells(c, cols, y, 29, {r.when, r.text}, {"mint"})
            c:hit(15, y, 994, 28, nil, r.text)
        else
            local team, color = faction(r.faction)
            cells(c, cols, y, 29, {r.name, team, r.killingBlows, r.honorableKills, r.deaths,
                num(v, r.damageDone), num(v, r.healingDone), num(v, r.honorGained)}, {[2]=color, [8]="gold"})
            c:hit(15, y, 994, 28, nil, r.tip)
        end
    end
    if #rows == 0 then empty(c, 14, 297, 996, 250, "No "..(timelineOpen and "events" or "players").." recorded", "This match has no data for this view.") end
    panel(c, 14, 571, 996, 55)
    heading(c, 32, 586, 114, "LOADOUT")
    if #v.loadout == 0 then c:label(150, 571, 820, 55, "No equipment recorded", 14, "dim") end
    local pitch = min(42, floor(842/max(1, #v.loadout)))
    for i, id in ipairs(v.loadout) do c:item(150+(i-1)*pitch, 582, min(32, pitch-2), id) end
end

function pages.quests(c, v)
    panel(c, 14, 102, 996, 112)
    scene(c, "Dusk", 14, 102, 996, 112)
    heading(c, 34, 114, 664, "LEVEL 60    /    GADGETZAN, TANARIS", "gold")
    c:label(34, 139, 662, 34, "Wizzik Dustfizz", 24, "white", "LEFT", true)
    c:label(34, 174, 662, 25, v.questSummary, 16, "text", "LEFT", true)
    button(c, 792, 130, 192, 34, "Show on map", function() v.questMap() end, true, nil, "Maps")
    c:label(792, 165, 192, 26, "51.8, 27.2", 15, "text", "CENTER")
    local a, b, prev, nextPage = v.slice("guideQuests", v.quests, 8)
    panel(c, 14, 224, 996, 402)
    local cols = {{51, 82, "WEEK", "LEFT"}, {140, 370, "QUEST", "LEFT"}, {518, 289, "REWARD", "LEFT"}, {812, 172, "STATUS"}}
    cells(c, cols, 226, 34)
    for i = a, b do
        local q, y = v.quests[i], 260+(i-a)*40
        local color = q.color or "sub"
        if q.current then c:rect(15, y, 994, 39, "active") else stripe(c, y, 40, i-a) end
        c:rect(31, y, 1, 40, line, -3)
        c:rect(28, y+16, 7, 7, q.current and "gold" or color, -2)
        cells(c, cols, y, 40, {q.week, q.title, q.reward, q.status}, {q.current and "gold" or "sub", "text", "gold", color})
        c:hit(15, y, 994, 39, function() v.questMap() end, q.title.."|n"..(q.reward or "").."|nFind Wizzik Dustfizz")
    end
    if #v.quests == 0 then empty(c, 14, 262, 996, 316, "No quests available", "Check with Wizzik Dustfizz in Gadgetzan.") end
    c:label(32, 586, 732, 28, "Select a quest to locate the quest giver.", 14, "sub")
    pager(c, 786, 586, a, b, #v.quests, prev, nextPage)
end

function pages.gear(c, v)
    v.search(14, 102, 235, 32)
    button(c, 257, 102, 124, 32, "Reset filters", function() v.resetFilters() end)
    button(c, 398, 102, 150, 32, "Rank gear", function() v.rewards("ranks") end, v.scope=="ranks", nil, "Ranks")
    button(c, 552, 102, 150, 32, "Honor gear", function() v.rewards("honor") end, v.scope=="honor", nil, "Honor")
    button(c, 706, 102, 150, 32, "Sets", function() v.rewards("sets") end, v.scope=="sets", nil, "Gear")
    button(c, 860, 102, 150, 32, "Favorites", function() v.rewards("favorites") end, v.scope=="favorites", v.favoriteTip, "Check")
    for i, filter in ipairs(v.filters) do
        local x, y = 14+250*((i-1)%4), 144+38*floor((i-1)/4)
        panel(c, x, y, 246, 36, "raised")
        c:label(x+10, y, 88, 36, filter.label, 13, "sub")
        c:label(x+98, y, 122, 36, filter.value, 15, "mint", "RIGHT")
        c:icon("Right", x+226, y+12, 12, "dim")
        c:hit(x, y, 246, 36, filter.change, filter.tip)
    end
    local a, b, prev, nextPage = v.slice("guideGear", v.items, 6)
    panel(c, 14, 226, 996, 400)
    local cols = {{72, 254, "ITEM", "LEFT"}, {335, 209, "REQUIREMENT", "LEFT"}, {550, 274, "COST", "LEFT"},
                  {837, 87, "PARTS", "LEFT"}, {936, 54, "SAVE", "CENTER"}}
    cells(c, cols, 228, 32)
    for i = a, b do
        local item, y = v.items[i], 260+(i-a)*53
        stripe(c, y, 53, i-a)
        if item.id then c:item(28, y+8, 36, item.id) end
        c:label(72, y+3, 254, 24, item.name, 16, "text")
        c:label(72, y+27, 254, 21, item.slot, 13, "sub")
        c:label(335, y+3, 209, 24, item.requirement, 14, "text")
        if item.gain then c:label(335, y+27, 209, 21, item.gain, 13, "mint") end
        c:label(550, y+3, 274, 24, item.price, 14, "gold")
        if item.short then c:label(550, y+27, 274, 21, item.short, 13, "red") end
        c:hit(68, y, 762, 52, nil, item.tip)
        for j, id in ipairs(item.components) do c:item(837+(j-1)*35, y+11, 30, id) end
        button(c, 946, y+9, 34, 34, nil, function() item.favorite() end, item.saved,
            item.saved and "Remove from favorites" or "Save to favorites", item.saved and "Check" or "Plus")
    end
    if #v.items == 0 then empty(c, 14, 260, 996, 318, "No rewards found", "Change a filter or search for another item.") end
    c:label(32, 586, 275, 28, "Left or right click to cycle a filter.", 14, "sub")
    c:label(313, 586, 455, 28, v.favoriteCost, 15, "gold", "RIGHT")
    c:hit(313, 586, 455, 28, nil, v.favoriteTip)
    pager(c, 786, 586, a, b, #v.items, prev, nextPage)
end

-- Keep only a row identifier while the reason chooser is open.
local markGUID
local function chooseReason(c, v, enemy)
    panel(c, 14, 147, 996, 479)
    heading(c, 40, 172, 700, "KILL ON SIGHT", "red")
    c:label(40, 203, 700, 41, enemy.name, 26, enemy.color or "text")
    c:label(40, 248, 700, 26, enemy.identity, 16, "sub")
    c:label(40, 286, 700, 30, enemy.reason and "Current reason   /   "..enemy.reason or "Choose a reason to flag this player.", 16, "text")
    button(c, 822, 173, 160, 34, "Cancel", function() markGUID = nil v.refresh() end, false, nil, "Left")
    local function apply(reason)
        markGUID = nil
        enemy.mark(reason)
    end
    for i, reason in ipairs(v.reasons) do
        local x, y = 40+475*((i-1)%2), 342+48*floor((i-1)/2)
        button(c, x, y, 467, 42, reason, function() apply(reason) end, enemy.reason == reason)
    end
    if enemy.reason then button(c, 40, 556, 222, 38, "Remove from Kill on Sight", function() apply(nil) end, false, nil, "Minus") end
end

function pages.world(c, v)
    segments(c, 14, 102, 442, 34, v.worldTabs, v.worldTab, function(i) markGUID = nil v.world(i) end)
    if markGUID then
        for _, enemy in ipairs(v.enemies) do
            if enemy.guid == markGUID then return chooseReason(c, v, enemy) end
        end
        markGUID = nil
    end
    if v.filtered then button(c, 470, 102, 208, 34, "Clear player filter", function() v.world(1) end, false, nil, "Close") end
    v.search(734, 102, 276, 34)
    local a, b, prev, nextPage = v.slice("guideWorld"..v.worldTab, v.enemies, 9)
    panel(c, 14, 147, 996, 479)
    local rival = v.worldTab == 3
    heading(c, 32, 153, 230, "PLAYER")
    if rival then
        heading(c, 267, 153, 96, "TOTAL")
        heading(c, 368, 153, 94, "WINS")
        heading(c, 470, 153, 86, "DEATHS")
    else
        heading(c, 267, 153, 219, "LAST SEEN")
        heading(c, 492, 153, 114, "RESULT")
    end
    heading(c, 611, 153, 236, "KILL ON SIGHT")
    heading(c, 862, 153, 134, "ACTIONS")
    for i = a, b do
        local enemy, y = v.enemies[i], 183+(i-a)*44
        stripe(c, y, 44, i-a)
        c:label(32, y+1, 230, 23, enemy.name, 16, enemy.color or "text")
        c:label(32, y+24, 230, 18, enemy.identity, 13, "sub")
        if rival then
            c:label(267, y, 96, 44, enemy.total, 16, "text")
            c:label(368, y, 94, 44, enemy.wins, 16, "mint")
            c:label(470, y, 86, 44, enemy.deaths, 16, "red")
        else
            c:label(267, y+1, 219, 23, enemy.zone, 15, "text")
            c:label(267, y+24, 219, 18, enemy.when, 13, "sub")
            c:label(492, y, 114, 44, enemy.result, 15, resultColor(enemy.result))
        end
        c:label(611, y, 236, 44, enemy.reason, 15, enemy.reason and "red" or "dim")
        local open = function() enemy.encounters() end
        c:hit(15, y, 835, 43, open, enemy.tip)
        button(c, 862, y+6, 79, 31, enemy.reason and "Edit" or "Flag",
            function() markGUID = enemy.guid v.refresh() end, false, "Choose a Kill on Sight reason")
        button(c, 948, y+6, 38, 31, nil, open, false, "View encounters", "History")
    end
    if #v.enemies == 0 then empty(c, 14, 183, 996, 396, "No players found", "Check your search or browse another list.") end
    c:label(32, 586, 730, 28, "Select a player to review encounters. Flag a player to add them to Kill on Sight.", 14, "sub")
    pager(c, 786, 586, a, b, #v.enemies, prev, nextPage)
end

function pages.settings(c, v)
    panel(c, 14, 102, 213, 524)
    heading(c, 30, 114, 182, "PREFERENCES", "mint")
    for i, group in ipairs(v.groups) do
        button(c, 26, 150+(i-1)*41, 189, 39, group.title, function() v.settings(i) end, v.group == i, nil, group.icon)
    end
    button(c, 26, 568, 189, 44, "Choose interface", function() v.go("designs") end, false, nil, "Overview")
    panel(c, 237, 102, 773, 64)
    heading(c, 253, 122, 140, "EDIT POSITIONS")
    for i, label in ipairs({"Battle HUD", "Alerts", "Threat tracker"}) do
        button(c, 403+(i-1)*200, 116, 192, 36, label, function() v.edit(i) end, false, nil, "MoveCursor")
    end
    panel(c, 237, 176, 773, 450)
    local a, b, prev, nextPage = v.slice("guideOptions"..v.group, v.options, 8)
    for i = a, b do
        local opt, y = v.options[i], 183+(i-a)*49
        c:rect(238, y, 771, 48, (i-a)%2 == 0 and zebra or "card")
        local color = opt.on and "mint" or opt.on == false and "dim" or "gold"
        c:label(254, y+3, 472, 23, opt.label, 16, "text")
        c:label(254, y+26, 472, 20, opt.detail, 13, "sub")
        local right = opt.play and 949 or 993
        if opt.change then c:rect(734, y+7, right-734, 34, opt.on and "active" or "raised", -3) end
        c:label(741, y+7, right-748, 34, opt.value, 14, color, "CENTER")
        c:hit(239, y, right-239, 48, opt.change, opt.label.."|n"..(opt.detail or "").."|n"..(opt.value or ""))
        if opt.play then button(c, 958, y+7, 35, 34, nil, function() opt.play() end, false, "Play sample", "Play") end
    end
    c:label(253, 586, 498, 28, "Left click to change an option. Right click to cycle back.", 14, "sub")
    pager(c, 786, 586, a, b, #v.options, prev, nextPage)
end

function D.draw(c, v)
    if charactersOpen and charactersOpen ~= v.page then charactersOpen = false end
    if v.page ~= "match" then timelineOpen = false end
    if v.page ~= "world" or charactersOpen then markGUID = nil end
    header(c, v)
    if charactersOpen then return characters(c, v) end
    return (pages[v.page] or pages.home)(c, v)
end

-- Combat frames use fixed origins for every protected interaction.
local function hudTitle(c, h, w, live, result)
    panel(c, 0, 0, w, 36, "nav")
    if h.scene then scene(c, h.scene, 0, 0, w, 36) end
    c:rect(1, 1, 3, 34, result and resultColor(h.result) or "mint", -2)
    local right = w-6
    if live or result then
        local wide = w >= 460
        local cycleW = wide and 80 or 26
        local cycleLabel = result and (h.small and "Expand" or "Collapse") or h.mode
        local function control(x, width, title, action, tip, icon)
            if h.preview then
                if icon then c:icon(icon, x+5, 10, 16, "sub")
                else c:label(x, 5, width, 26, title, 13, "text", "CENTER") end
            else
                button(c, x, 5, width, 26, title, action and function() action() end, false, tip, icon)
            end
        end
        right = right-26
        if live then control(right, 26, nil, h.teams, "Team composition", "Players")
        else control(right, 26, nil, h.dismiss, "Dismiss result", "Close") end
        right = right-cycleW-3
        local icon
        if not wide then icon = h.small and "Plus" or "Right" end
        control(right, cycleW, wide and cycleLabel or nil, h.cycle, "Change combat view", icon)
        right = right-6
    end
    local timerW = min(158, floor(right*.44))
    c:label(11, 0, right-11-timerW, 36, h.title or "Forever PvP", 15, "white", "LEFT", true)
    c:label(right-timerW, 0, timerW, 36, h.timer or "", 14, h.tint or "mint", "RIGHT", true)
    if not h.preview and h.open then c:hit(1, 1, right-1, 34, function() h.open() end, "Open journal") end
    return 36
end

local function scoreLine(c, h, w, y)
    c:rect(0, y, w, 40, "nav", -8)
    local half = floor(w/2)
    for i, score in ipairs(h.scores or {}) do
        local left = i == 1
        local x, width = left and 8 or half+3, half-11
        local labelW = floor(width*.47)
        local color = score.color or (left and "blue" or "red")
        c:label(left and x or x+width-labelW, y, labelW, 28, score.label, 14, color, left and "LEFT" or "RIGHT")
        c:label(left and x+labelW or x, y, width-labelW, 28, score.value, 17, "white", left and "RIGHT" or "LEFT")
        c:rect(x, y+29, width, 5, "track")
        local filled = floor(width*unit(score.pct, 1))
        if filled > 0 then c:rect(left and x+width-filled or x, y+29, filled, 5, color, -2) end
    end
    if not h.preview and h.scoreHit then h.scoreHit(0, y, w, 40) end
    return y+40
end

local function nodeList(c, h, w, y)
    local nodes = h.nodes or {}
    local cols = #nodes > 8 and 2 or 1
    local rows = math.ceil(#nodes/cols)
    local width = floor(w/cols)
    local stacked = width < 222
    local height = stacked and 37 or 27
    if rows == 0 then return y end
    c:rect(0, y, w, rows*height, ink, -8)
    for i, n in ipairs(nodes) do
        local col, row = floor((i-1)/rows), (i-1)%rows
        local x, top = col*width, y+row*height
        local color = n.color or "sub"
        local writable = width-44
        c:rect(x+1, top, width-2, height-1, row%2 == 0 and "card" or zebra, -7)
        c:rect(x+1, top, 2, height-1, color, -5)
        if n.icon then c:icon(n.icon, x+8, top+floor((height-16)/2), 16, color) end
        if stacked then
            c:label(x+29, top+1, writable-30, 17, n.short or n.name, 13, "text")
            c:label(x+29, top+18, writable-30, 16, n.status, 12, color)
        else
            local split = floor((writable-30)*.53)
            c:label(x+29, top, split, height-2, width < 300 and n.short or n.name, 14, "text")
            c:label(x+29+split, top, writable-32-split, height-2, n.status, 13, color, "RIGHT")
        end
        local pct = floor((writable-6)*unit(n.pct, 1))
        if pct > 0 then c:rect(x+4, top+height-3, pct, 2, color, -2) end
        if not h.preview and n.bind then n.bind(x, top, width, height) end
    end
    return y+rows*height
end

local function gains(c, h, w, y)
    local list = h.gains or {}
    if #list == 0 then return y end
    local height = h.small and 26 or 43
    c:rect(0, y, w, height, "nav", -8)
    for i, gain in ipairs(list) do
        local x, right = floor(w*(i-1)/#list), floor(w*i/#list)
        local width, tint = right-x, i == 1 and "gold" or "mint"
        if i > 1 then c:rect(x, y+4, 1, height-8, line, -2) end
        c:label(x+9, y, 52, 24, gain.label, 13, tint)
        c:label(x+61, y, width-70, 24, gain.value, 16, "text", "RIGHT")
        if not h.small then c:label(x+9, y+24, width-18, 17, gain.rate, 13, "sub", "RIGHT") end
        if not h.preview then c:hit(x, y, width, height, nil, gain.tip) end
    end
    return y+height
end

local function idle(c, h, w, y)
    c:rect(0, y, w, 66, "card", -8)
    c:label(9, y, 94, 30, h.rank, 16, "text")
    c:label(103, y, w-112, 30, h.progress, 14, "mint", "RIGHT")
    c:bar(9, y+31, w-18, 5, h.rankPct or 0, "mint")
    c:label(9, y+38, 90, 28, "Honor", 14, "gold")
    c:label(99, y+38, w-108, 28, h.honor, 15, "gold", "RIGHT")
    if not h.preview then c:hit(0, y, w, 66, nil, h.rankTip) end
    y = y+66
    local marks = h.marks or {}
    if #marks > 0 then
        c:rect(0, y, w, 32, zebra, -8)
        for i, m in ipairs(marks) do
            local x, right = floor((i-1)*w/#marks), floor(i*w/#marks)
            if m.id and not h.preview then c:item(x+7, y+6, 20, m.id)
            else c:icon("Honor", x+7, y+6, 20, "gold") end
            c:label(x+30, y, right-x-34, 32, m.value, 14, "text")
            if not h.preview then c:hit(x+29, y, right-x-29, 32, nil, m.tip) end
        end
        y = y+32
    end
    for _, q in ipairs(h.queues or {}) do
        c:rect(0, y, w, 25, q.ready and "active" or "card", -8)
        c:icon(q.ready and "Check" or "Clock", 8, y+5, 15, q.ready and "mint" or "sub")
        c:label(30, y, w-143, 25, q.name, 14, q.ready and "mint" or "text")
        c:label(w-111, y, 102, 25, q.time, 14, q.ready and "mint" or "gold", "RIGHT")
        y = y+25
    end
    return y
end

local function combatSummary(c, h, w, y)
    local stats, rep = h.stats or {}, h.rep
    if #stats > 0 then
        c:rect(0, y, w, 42, "card", -8)
        for i, stat in ipairs(stats) do
            local x, right = floor((i-1)*w/#stats), floor(i*w/#stats)
            c:label(x, y+1, right-x, 18, stat.label, 12, "sub", "CENTER")
            c:label(x, y+19, right-x, 21, stat.value, 14, stat.color or "text", "CENTER")
        end
        y = y+42
    end
    if rep then
        c:rect(0, y, w, 35, zebra, -8)
        local left = floor(w*.45)
        c:label(9, y, left-9, 25, rep.label, 13, "text")
        c:label(left, y, w-left-80, 25, rep.value, 13, "sub", "RIGHT")
        c:label(w-80, y, 71, 25, rep.gain, 13, "mint", "RIGHT")
        c:bar(9, y+26, w-18, 4, rep.pct or 0, "mint")
        if not h.preview then c:hit(0, y, w, 35, nil, rep.tip) end
        y = y+35
    end
    return y
end

function D.hud(c, h)
    h = h or {}
    local w, live, result = h.w or 320, h.kind == "live", h.kind == "result"
    local y = hudTitle(c, h, w, live, result)
    if live then
        y = scoreLine(c, h, w, y)
        if h.mode == "Objectives" then y = nodeList(c, h, w, y) end
        if h.estimate then
            c:rect(0, y, w, 26, "active", -8)
            c:label(6, y, w-12, 26, h.estimate, 14, "mint", "CENTER")
            if not h.preview and h.estimateHit then h.estimateHit(0, y, w, 26) end
            y = y+26
        end
    elseif result then
        c:rect(0, y, w, 30, "nav", -8)
        c:label(6, y, w-12, 30, h.result, 18, resultColor(h.result), "CENTER")
        y = y+30
    else
        y = idle(c, h, w, y)
    end
    if (live or result) and not h.small then y = combatSummary(c, h, w, y) end
    y = gains(c, h, w, y)
    c:rect(0, y, w, 1, ink, -2)
    y = y+1
    if live and h.alerts then return h.alerts(y) end
    return y
end

function D.panel(c, p)
    local x, y, w = p.x, p.y, p.w
    local threats = p.title == "Threat Tracker"
    local tint = threats and "red" or "gold"
    panel(c, x, y, w, 28, "nav")
    c:rect(x+1, y+1, 3, 26, tint, -2)
    c:icon(threats and "ThreatTracker" or "BattleAlerts", x+9, y+6, 16, tint)
    c:label(x+32, y, w-132, 28, p.title, 14, "text")
    c:label(x+w-100, y, 36, 28, p.count, 14, tint, "RIGHT")
    if p.toggle then
        button(c, x+w-57, y+3, 53, 22, p.muted and "Muted" or "Sound",
            function() p.toggle() end, not p.muted, "Toggle sound")
    end
    return 28
end

function D.alert(c, a)
    local x, y, w = a.x, a.y, a.w
    local hasName = a.name and a.name ~= ""
    local tint = a.tint or "gold"
    c:rect(x, y, w, 28, "card", -8)
    local nameW = hasName and min(112, floor(w*.28)) or 0
    if hasName then c:label(x+8, y, nameW, 25, a.name, 13, tint) end
    c:label(x+8+nameW, y, w-nameW-53, 25, a.message, 14, "text")
    c:label(x+w-43, y, 36, 25, a.seconds and math.ceil(a.seconds).."s" or "", 13, "sub", "RIGHT")
    c:bar(x, y+25, w, 3, a.pct or 0, tint)
    if a.tip then c:hit(x, y, w, 28, nil, a.tip) end
    return 28
end

function D.threat(c, t)
    local x, y, w = t.x, t.y, t.w
    local left = floor(w*.52)
    local tint = t.danger and "red" or t.targeting and "gold" or t.active and "mint" or "dim"
    c:rect(x, y, w, 40, t.selected and "active" or "card", -8)
    c:rect(x, y, 3, 39, tint, -2)
    c:label(x+8, y+1, 28, 20, t.level, 13, "sub")
    local label = c:label(x+38, y+1, left-38, 20, t.name, 15, t.color or "text")
    c:label(x+8, y+21, left-8, 17, t.class or "", 12, "sub")
    local state = t.warning or t.ping or (t.targeting and "Targeting you") or (t.active and "Nearby") or (floor(t.age or 0).."s ago")
    c:label(x+left, y+1, w-left-9, 20, state, 14, tint, "RIGHT")
    local note = t.reason or (t.targeting and (t.warning or t.ping) and "Targeting you") or (t.warning and t.ping) or ""
    c:label(x+left, y+21, w-left-9, 17, note, 12, t.reason and "red" or "sub", "RIGHT")
    c:rect(x, y+39, w, 1, ink, -2)
    return 40, label
end

D.teamWidth, D.teamHeight = 1008, 536
D.compactWidth, D.compactHeight = 368, 420

-- Shared comparison scale keeps the bars meaningful across the two factions.
local function composition(c, v, x, y)
    local w, peak = 348, 1
    panel(c, x, y, w, 356)
    for i, side in ipairs(v.sides) do
        local left = x+10+(i-1)*172
        local color = side.tint or "sub"
        c:rect(left, y+7, 156, 2, color, -3)
        c:label(left, y+12, 118, 26, side.label, 17, color)
        c:label(left+118, y+12, 38, 26, side.total, 18, "text", "RIGHT")
        c:label(left, y+39, 156, 25, side.average, 14, "sub")
    end
    for _, cl in ipairs(v.classes) do
        if type(cl.left) == "number" then peak = max(peak, cl.left) end
        if type(cl.right) == "number" then peak = max(peak, cl.right) end
    end
    for i, cl in ipairs(v.classes) do
        local top = y+72+(i-1)*31
        c:rect(x+1, top, w-2, 30, cl.selected and "active" or i%2 == 1 and zebra or "card")
        if cl.selected then
            c:rect(x+1, top, 3, 30, "mint", -2)
            c:rect(x+w-4, top, 3, 30, "mint", -2)
        end
        c:label(x+9, top, 30, 30, cl.left, 15, "text", "CENTER")
        c:label(x+117, top, 114, 30, cl.label, 15, cl.color or "text", "CENTER")
        c:label(x+w-39, top, 30, 30, cl.right, 15, "text", "CENTER")
        c:rect(x+43, top+12, 71, 6, "track", -4)
        c:rect(x+w-114, top+12, 71, 6, "track", -4)
        if type(cl.left) == "number" and cl.left > 0 then
            local length = max(1, floor(71*cl.left/peak))
            c:rect(x+114-length, top+12, length, 6, v.sides[1].tint or "blue", -2)
        end
        if type(cl.right) == "number" and cl.right > 0 then
            local length = max(1, floor(71*cl.right/peak))
            c:rect(x+w-114, top+12, length, 6, v.sides[2].tint or "red", -2)
        end
        c:hit(x+1, top, w-2, 30, function() cl.choose() end, cl.selected and "Clear class filter" or "Show "..cl.label.." players")
    end
end

local function roster(c, v, id, x)
    local side, y, width = v.sides[id], 54, 310
    panel(c, x, y, width, 472)
    c:label(x+15, y+3, 190, 38, side.label, 17, side.tint or "text")
    c:label(x+206, y+3, 88, 38, "RANK", 12, "sub", "RIGHT")
    local a, b, prev, nextPage = v.slice(id, 13)
    for i = a, b do
        local r, top = side.rows[i], y+42+(i-a)*29
        c:rect(x+1, top, width-2, 28, r.heading and "raised" or r.own and "active" or (i-a)%2 == 0 and zebra or "card")
        if r.heading then
            c:icon(r.folded and "Plus" or "Minus", x+12, top+7, 14, "sub")
            c:label(x+35, top, width-52, 28, r.name, 14, r.color or "text")
            c:hit(x+1, top, width-2, 28, function() r.toggle() end, r.tip)
        else
            if r.own then c:rect(x+1, top, 3, 28, "mint", -2) end
            c:label(x+20, top, 210, 28, r.name, 15, r.color or "text")
            c:label(x+233, top, 61, 28, r.rank, 14, "sub", "RIGHT")
            c:hit(x+1, top, width-2, 28, nil, r.tip)
        end
    end
    if #side.rows == 0 then empty(c, x, y+42, width, 377, "No players to show", "Choose another class or clear the filter.") end
    pager(c, x+90, y+431, a, b, #side.rows, prev, nextPage)
end

function D.teams(c, v)
    local w = v.w
    c:rect(0, 0, w, v.h, "bg", -8)
    panel(c, 0, 0, w, 44, "nav")
    scene(c, v.scene, 0, 0, w, 44)
    c:icon("Players", 12, 12, 20, "mint")
    c:label(41, 0, w-130, 44, v.map, 18, "white", "LEFT", true)
    button(c, w-76, 7, 30, 30, nil, function() v.toggle() end, false,
        v.compact and "View full rosters" or "Compact overview", v.compact and "Plus" or "Minus")
    button(c, w-40, 7, 30, 30, nil, function() v.close() end, false, "Close", "Close")
    composition(c, v, v.compact and 10 or 330, 54)
    if v.compact then return end
    roster(c, v, 1, 10)
    roster(c, v, 2, 688)
    panel(c, 330, 420, 348, 106)
    c:label(344, 428, 320, 22, "Select a class to filter both teams.", 14, "text", "CENTER")
    c:label(344, 450, 320, 22, "Select the same class again to clear the filter.", 13, "sub", "CENTER")
    button(c, 342, 480, 158, 34, "Collapse all", function() v.foldAll(true) end, false, nil, "Minus")
    button(c, 508, 480, 158, 34, "Expand all", function() v.foldAll(false) end, false, nil, "Plus")
end

D.editorWidth, D.editorHeight = 408, 468

local function previewChoice(c, x, title, value, action)
    panel(c, x, 94, 191, 55, "raised")
    c:label(x+11, 99, 164, 18, title, 12, "sub")
    c:label(x+11, 117, 153, 26, value, 15, "text")
    c:icon("Right", x+166, 123, 13, "mint")
    c:hit(x, 94, 191, 55, action, "Left click for next, right click for previous")
end

function D.editor(c, v)
    c:rect(0, 0, v.w, v.h, "bg", -8)
    panel(c, 0, 0, v.w, 44, "nav")
    scene(c, v.scene, 0, 0, v.w, 44)
    c:icon("MoveCursor", 13, 12, 20, "mint")
    c:label(44, 0, 342, 44, "Edit combat layout", 19, "white", "LEFT", true)
    segments(c, 10, 52, 388, 34, {"Battle HUD", "Alerts", "Threat tracker"}, v.selected, v.select)
    previewChoice(c, 10, "PREVIEW MAP", v.map, v.nextMap)
    previewChoice(c, 207, "PREVIEW STATE", v.state, v.nextState)
    panel(c, 10, 157, 388, 198)
    for i, field in ipairs(v.fields) do
        local y = 161+(i-1)*38
        c:rect(11, y, 386, 37, i%2 == 1 and zebra or "card")
        c:label(22, y, 150, 37, field.label, 15, "text")
        if field.edit then
            local function change(direction)
                if field.change then return function() field.change(direction) end end
            end
            c:hit(11, y, 185, 37, nil, field.tip)
            button(c, 204, y+4, 33, 29, nil, change("RightButton"), false, "Decrease", "Minus")
            c:rect(241, y+4, 107, 29, "track", -2)
            c:label(244, y+4, 101, 29, field.value, 16, "mint", "CENTER")
            c:hit(241, y+4, 107, 29, function() field.edit(241, y+4, 107, 29) end, "Click to enter a value")
            button(c, 352, y+4, 33, 29, nil, change("LeftButton"), false, "Increase", "Plus")
        else
            if field.change then c:rect(175, y+4, 210, 29, "raised", -2) end
            c:label(180, y+4, 200, 29, field.value, 15, field.change and "mint" or "sub", "CENTER")
            c:hit(11, y, 386, 37, field.change, field.tip)
        end
    end
    c:label(10, 356, 388, 26, "Drag a panel or click a number for precise placement.", 13, "sub", "CENTER")
    toggle(c, 10, 383, 190, "Show grid", v.grid, v.toggleGrid)
    button(c, 208, 383, 190, 30, "Reset layout", function() v.reset() end)
    button(c, 10, 421, 190, 37, "Cancel", function() v.cancel() end)
    button(c, 208, 421, 190, 37, "Save layout", function() v.save() end, true, nil, "Check")
end

if ForeverPvP_RegisterDesign then
    ForeverPvP_RegisterDesign(name, D)
else
    print(name.." requires the matching Forever PvP core.")
end
