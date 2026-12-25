-- Nova: a celestial navigation wheel for Forever PvP.
local name = ...
local D = {
    title = "Nova", caption = "Navigate by starlight", icon = "Season",
    width = 1016, height = 656,
    palette = {
        bg = "080E20", nav = "111B39", card = "152443", raised = "25375D",
        hover = "355281", track = "263755", text = "FFF5E3", sub = "B5C9E6",
        dim = "8EA8CB", mint = "7CE8D5", gold = "FFD697", red = "FF938E",
        blue = "8DCCFF", violet = "C5ACFF", active = "235872", dark = "060C1B",
    }
}

local PATH = "Interface\\AddOns\\" .. name .. "\\"
local floor, max, min = math.floor, math.max, math.min
local function sky(c, file, x, y, w, h, layer, tint, alpha)
    local texture = c:art("Strip", x, y, w, h, tint or "white", layer, alpha or 1)
    texture:SetTexture(PATH .. file .. ".tga")
    texture:SetTexCoord(0, 1, 0, 1)
end

local function label(c, x, y, w, h, value, size, color, align)
    return c:label(x, y, w, h, value, size or 14, color or "text", align or "LEFT", true)
end

local function center(c, x, y, w, h, value, size, color)
    return label(c, x, y, w, h, value, size, color, "CENTER")
end

local function rule(c, x, y, w)
    c:rect(x, y, w, 1, "blue", -2, .25)
end

local function between(a, b)
    return b and (a and (a .. "  |  " .. b) or b) or a
end

local function panel(c, x, y, w, h, color, alpha)
    c:rect(x, y, w, h, color or "nav", -5, alpha or .83)
end

local function action(c, x, y, w, h, text, fn, tip, hot)
    local ink = hot and "gold" or "blue"
    panel(c, x, y, w, h, hot and "45313A" or "1D3155", .91)
    c:rect(x, y + h - 1, w, 1, ink, -1, .7)
    center(c, x + 3, y, w - 6, h, text, 14, fn and ink or "dim")
    if fn or tip then c:hit(x, y, w, h, fn, tip) end
end

local function onClick(fn, arg)
    return function() fn(arg) end
end

local function pin(c, x, y, size, icon, fn, tip, color)
    c:icon(icon, x + 5, y + 5, size - 10, color or "gold")
    if fn or tip then c:hit(x, y, size, size, fn, tip) end
end

local function orb(c, x, y, size, icon, tint)
    sky(c, "Orb", x - size/2, y - size/2, size, size, -1)
    local r = floor(size * .145)
    c:icon(icon, x - r, y - r, r*2, tint or "gold")
end

local function progress(c, x, y, w, fraction, color)
    c:bar(x, y, w, 4, min(1, max(0, fraction or 0)), color or "mint")
end

local function val(v, num)
    return num and v.digits(num) or "-"
end

local function clock(v, seconds)
    return seconds and v.clock(seconds) or "-"
end

local function cycle(index, count, button)
    return (index - 1 + (button == "RightButton" and -1 or 1)) % count + 1
end

local function scalar(c, x, y, w, key, value, color, size)
    center(c, x, y, w, 18, key, 12, "sub")
    center(c, x, y + 19, w, 26, value, size or 18, color or "text")
end

local function empty(c, y, message, x, w)
    center(c, x or 28, y, w or 960, 42, message, 16, "sub")
end

local function pages(c, v, key, rows, capacity, x, y, w)
    local first, last, prev, nextPage = v.slice("nova." .. key, rows, capacity)
    if #rows > capacity then
        pin(c, x, y, 30, "Left", prev, nil, prev and "gold" or "dim")
        pin(c, x + w - 30, y, 30, "Right", nextPage, nil, nextPage and "gold" or "dim")
        center(c, x + 30, y, w - 60, 30, first .. " - " .. last .. " / " .. #rows, 13, "sub")
    end
    return first, last
end

local function backdrop(c, v)
    sky(c, "Aether", 0, 0, v.w, v.h, -8)
    for _, x in ipairs({ 8, v.w - 8 }) do
        for _, y in ipairs({ 8, v.h - 8 }) do
            local sx, sy = x < 10 and 1 or -1, y < 10 and 1 or -1
            c:rect(x + min(0, sx*45), y, 45, 1, "gold", -4, .52)
            c:rect(x, y + min(0, sy*45), 1, 45, "gold", -4, .52)
        end
    end
end

-- Keep only transient selection state, never a character or match record.
local lastPage, choosing, marking
local function dismissPicker(v)
    choosing, marking = nil, nil
    v.refresh()
end

local function close(c, v)
    pin(c, 960, 20, 34, "Close", function()
        if choosing or marking then dismissPicker(v) else v.close() end
    end, (choosing or marking) and "Cancel" or "Close Nova", "sub")
end

local function period(c, v, x, y, w)
    action(c, x, y, w, 34, v.periods[v.period], function(button)
        v.setPeriod(cycle(v.period, #v.periods, button))
    end, "Time range|nClick for next, right-click for previous.")
end

local function character(c, v, x, y, w)
    c:icon("Characters", x + 5, y + 6, 22, "gold")
    label(c, x + 34, y, w - 34, 34, v.name, 16, v.offline and "violet" or "text")
    c:hit(x, y, w, 34, function() choosing = true v.refresh() end, "Select a character")
end

local function heading(c, v, title, noTime)
    orb(c, 52, 45, 80, "Overview")
    local function returnHome()
        if choosing or marking then dismissPicker(v) else v.go("home") end
    end
    c:hit(19, 12, 66, 66, returnHome, "Return")
    c:hit(94, 15, 157, 18, returnHome)
    label(c, 94, 15, 422, 18, "N O V A     /     " .. ((choosing or marking) and "RETURN" or "HOME"), 11, "gold")
    label(c, 93, 34, 452, 36, title, 26)
    if not (choosing or marking) then
        character(c, v, 597, 21, 197)
        if not noTime then period(c, v, 805, 21, 138) end
    end
    close(c, v)
    rule(c, 28, 83, 960)
end

local function characters(c, v)
    heading(c, v, "Choose a character")
    local first, last = pages(c, v, "characters", v.characters, 12, 396, 597, 224)
    for i = first, last do
        local row, j = v.characters[i], i - first
        local x, y = 41 + j%3*317, 110 + floor(j/3)*117
        local alliance = row.team == 1
        local tint = alliance and "blue" or "red"
        c:art(alliance and "AllianceSky" or "HordeSky", x, y, 300, 103, "white", -6, .48)
        orb(c, x + 50, y + 51, 92, row.selected and "Check" or "Characters", tint)
        label(c, x + 98, y + 24, 195, 32, row.name, 19)
        label(c, x + 98, y + 56, 195, 22, alliance and "Alliance" or "Horde", 14, tint)
        c:hit(x, y, 300, 103, function() choosing = nil row.choose() end)
    end
end

local destinations = {
    { "maps",     "Maps",      "Battlegrounds", "Reputation & records", 379, 97 },
    { "history",  "History",   "Match reel",    "Results & rosters",   637, 97 },
    { "gear",     "Gear",      "Armory",        "Gear & wish list",    250, 320 },
    { "world",    "Players",   "Pursuit",       "Enemies & rivals",    766, 320 },
    { "quests",   "Call",      "Contracts",     "Weekly quests",       379, 543 },
    { "settings", "Settings",  "Instruments",   "Settings & layout",   637, 543 },
}

local function home(c, v)
    sky(c, "Glint", 15, 13, 46, 46, 1, "gold")
    label(c, 64, 18, 188, 31, "N O V A", 21, "gold")
    action(c, 824, 20, 120, 32, "Switch UI", onClick(v.go, "designs"))
    close(c, v)
    sky(c, "Orbit", 230, 42, 556, 556, -4)
    for _, route in ipairs(destinations) do
        local target, icon, title, sub, cx, cy = unpack(route)
        local left = cx < 508
        local w = left and cx - 89 or 927 - cx
        local x, align = left and 26 or cx + 63, left and "RIGHT" or "LEFT"
        orb(c, cx, cy, 132, icon)
        label(c, x, cy - 30, w, 32, title, 23, "text", align)
        label(c, x, cy + 3, w, 23, sub, 14, "blue", align)
        c:hit(left and x or cx - 53, cy - 41, w + 116, 82, onClick(v.go, target), title)
    end

    center(c, 420, 184, 176, 20, v.offline and "SAVED CHARACTER" or "CHARACTER", 11, "blue")
    center(c, 392, 205, 232, 32, v.name, 23)
    c:hit(392, 184, 232, 53, function() choosing = true v.refresh() end, "Select a character")
    center(c, 384, 242, 248, 43, v.rank and ("Rank " .. v.rank) or "Unranked", 30, "gold")
    local pct = v.threshold and v.threshold > 0 and v.step and v.step / v.threshold
    progress(c, 390, 293, 236, pct, "gold")
    center(c, 375, 302, 266, 21, val(v, v.rp) .. " RP", 15, "sub")
    c:hit(375, 240, 266, 84, nil, v.rankTip)
    scalar(c, 364, 330, 141, "Honor", val(v, v.honor), "text")
    scalar(c, 511, 330, 141, "Weekly RP", v.weekly, "mint")
    local goal = v.goal or {}
    center(c, 382, 381, 252, 22, goal.title, 15, "gold")
    center(c, 397, 404, 222, 20, goal.progress, 13, "sub")
    if goal.estimate then center(c, 415, 425, 186, 18, goal.estimate, 12, "mint") end
    c:hit(382, 381, 252, 63, onClick(v.rewards, "ranks"), between(goal.title, goal.reward))
    rule(c, 28, 588, 960)
    period(c, v, 29, 600, 147)
    local s = v.s
    c:hit(184, 594, 804, 50, function() v.history(nil) end, "Open the match reel|n"..v.performanceTip)
    for i, pair in ipairs({
        {v.lifetime and "Lifetime games" or "Games", val(v, v.games)},
        {"Wins / Losses", val(v, v.wins) .. " / " .. val(v, v.losses)},
        {"Win rate", v.rate, "mint"}, {"Honor earned", val(v, s.h), "gold"},
        {"RP earned", val(v, s.rp), "violet"}, {"Time played", clock(v, s.sec)},
    }) do
        scalar(c, 184 + (i-1)*134, 594, 134, pair[1], pair[2], pair[3], 16)
    end
end

local function bests(c, v, rows, y)
    label(c, 30, y, 420, 26, "Personal records", 17, "gold")
    label(c, 452, y, 532, 26, "Select a record to open its match", 13, "sub", "RIGHT")
    rule(c, 28, y + 28, 960)
    for i, record in ipairs(rows or {}) do
        local x = 28 + (i - 1)*192
        scalar(c, x, y + 39, 192, record.label, record.value, record.match and "blue" or "sub")
        if record.match then
            c:hit(x, y + 36, 192, 54, onClick(v.match, record.match), record.match.map)
        end
    end
end

local function queue(c, v, x, y, w)
    action(c, x, y, w, 33, v.queued and "With queue time" or "Play time only",
        function() v.toggleQueue() end, "Toggle queue time in hourly rates", v.queued)
end

local function maps(c, v)
    local f = v.focus
    heading(c, v, f and f.name or "Battlegrounds")
    queue(c, v, 802, 98, 186)
    if f then
        action(c, 28, 98, 166, 33, "All battlegrounds", onClick(v.map))
        action(c, 204, 98, 158, 33, "Match reel", onClick(v.history, f))
        action(c, 372, 98, 146, 33, "Rewards", function() v.rewards("maps", f) end, nil, true)
        c:art(f.scene, 28, 145, 960, 128, "white", -6, .63)
        panel(c, 28, 145, 960, 128, "dark", .28)
        label(c, 51, 162, 305, 24, f.tier, 20, "gold")
        label(c, 51, 188, 305, 23, f.amount, 15, "text")
        progress(c, 51, 220, 286, f.rep)
        c:hit(45, 154, 321, 78, nil, f.detail)
        c:item(389, 175, 42, f.id)
        label(c, 445, 174, 139, 43, val(v, f.marks) .. " marks", 18)
        label(c, 605, 156, 354, 28, f.lifetime and "Lifetime wins / losses" or "Wins / losses", 13, "sub", "RIGHT")
        label(c, 605, 187, 354, 35, val(v, f.wins) .. " / " .. val(v, f.losses) .. "     " .. (f.rate or "-"), 25, "mint", "RIGHT")
        center(c, 46, 236, 924, 28, f.objectives, 15)
        local s = f.summary
        for i, stat in ipairs({
            {"Games", val(v, f.games)}, {"Time played", clock(v, s.sec)}, {"Avg. queue", f.queue},
            {"Wait recorded", clock(v, s.wait)}, {"Tracked matches", val(v, s.n)},
            {"Honor", val(v, s.h), "gold"}, {"Honor / hour", val(v, f.rates.hour), "gold"},
            {"Rank points", val(v, s.rp), "violet"}, {"RP / hour", val(v, f.rates.rpHour), "violet"},
            {"Queues sampled", val(v, s.q)},
        }) do
            scalar(c, 28 + (i-1)%5*192, 289 + floor((i-1)/5)*61, 192, stat[1], stat[2], stat[3])
        end
        bests(c, v, f.bests, 435)
        rule(c, 28, 549, 960)
        center(c, 28, 565, 960, 27, (f.rates.honorN or 0) .. " matches with honor rates     /     " .. (f.rates.rpN or 0) .. " with RP rates", 14, "sub")
        center(c, 28, 596, 960, 25, f.detail and f.detail:gsub("|n", "   /   "), 13, "blue")
        return
    end
    label(c, 30, 95, 363, 39, "Best honor    " .. (v.bestHonor or "-"), 14, "gold")
    label(c, 395, 95, 404, 39, "Best RP    " .. (v.bestRP or "-"), 14, "violet")
    for i, map in ipairs(v.maps) do
        local x = 28 + (i-1)*242
        c:art(map.scene, x, 145, 234, 117, "white", -6, .85)
        panel(c, x, 216, 234, 222, "nav", .86)
        center(c, x+3, 220, 228, 37, map.name, 17)
        c:hit(x, 145, 234, 117, onClick(v.map, map), "Open " .. map.name)
        center(c, x+5, 265, 224, 21, between(map.tier, map.amount), 13, "mint")
        progress(c, x+16, 293, 202, map.rep)
        c:hit(x+4, 263, 226, 41, nil, map.detail)
        c:item(x+17, 312, 30, map.id)
        label(c, x+56, 312, 59, 30, val(v, map.marks), 16)
        label(c, x+118, 312, 99, 30, map.rate, 17, "gold", "RIGHT")
        center(c, x+4, 348, 226, 19, val(v, map.wins) .. " W    " .. val(v, map.losses) .. " L    " .. (map.lifetime and "Lifetime" or ""), 13, "sub")
        scalar(c, x+2, 377, 115, "Honor / h", val(v, map.rates.hour), "gold", 16)
        scalar(c, x+117, 377, 115, "RP / h", val(v, map.rates.rpHour), "violet", 16)
        action(c, x, 441, 234, 31, "Explore", onClick(v.map, map))
    end
    bests(c, v, v.bests, 481)
    local s = v.s
    for i, stat in ipairs({{"Matches", val(v, s.n)}, {"Play time", clock(v,s.sec)},
        {"Queue time", clock(v,s.wait)}, {"Honor / h", val(v,s.hour)}, {"RP / h", val(v,s.rpHour)}}) do
        scalar(c, 28 + (i-1)*192, 586, 192, stat[1], stat[2], "text", 15)
    end
end

local function resultColor(result)
    return result == "Win" and "mint" or result == "Loss" and "red" or "gold"
end

local function battleScene(v, match)
    for _, map in ipairs(v.maps) do
        if map.name == match.map then return map.scene end
    end
    return "Dusk"
end

local function poster(c, v, m, x, y)
    local tint = resultColor(m.result)
    local stamp = m.ended and v.stamp(m.ended)
    local scene = c:art(battleScene(v, m), x, y, 312, 149, "white", -6)
    scene:SetTexCoord(.3, 1, 0, 1)
    panel(c, x, y, 312, 37, "dark", .65)
    sky(c, "Glint", x+2, y+1, 34, 34, 1, tint)
    label(c, x+37, y+1, 97, 35, m.result, 18, tint)
    label(c, x+138, y+1, 161, 35, stamp, 13, "text", "RIGHT")
    panel(c, x, y+107, 312, 42, "dark", .72)
    center(c, x+4, y+107, 304, 42, m.map, 20)
    c:rect(x, y+149, 312, 2, tint, -1, .83)
    panel(c, x, y+151, 312, 157, "nav", .89)
    local points = {{"Played", clock(v, m.duration)}, {"Queue", clock(v, m.wait)},
        {"Honor", v.honorText(m), "gold"}, {"RP", val(v, m.rp), "violet"}}
    for i, point in ipairs(points) do
        scalar(c, x+(i-1)*78, y+162, 78, point[1], point[2], point[3], 16)
    end
    rule(c, x+14, y+214, 284)
    scalar(c, x+4, y+221, 100, "Final blows", val(v, m.killingBlows), "blue", 16)
    scalar(c, x+105, y+221, 102, "Honor kills", val(v, m.honorableKills), "mint", 16)
    scalar(c, x+208, y+221, 100, "Deaths", val(v, m.deaths), "red", 16)
    center(c, x+4, y+271, 304, 33, m.joinedLate and "Joined late   /   Inspect" or "Inspect match", 14, "gold")
    c:hit(x, y, 312, 308, onClick(v.match, m), "See roster, equipment and timeline")
end

local function filmstrip(c, v, first, last)
    local count = min(6, #v.matches-(last-first+1))
    if count <= 0 then return end
    label(c, 28, 474, 390, 25, "More battles", 16, "gold")
    label(c, 425, 474, 561, 25, "Select a scene to jump to the match", 13, "sub", "RIGHT")
    panel(c, 28, 505, 960, 126, "dark", .91)
    for i = 0, 39 do
        c:rect(35+i*24, 510, 10, 4, "sub", -2, .53)
        c:rect(35+i*24, 622, 10, 4, "sub", -2, .53)
    end
    for i = 1, count do
        local m = v.matches[(last+i-1)%#v.matches+1]
        local x = 31+(i-1)*160+80*(6-count)
        local tint = resultColor(m.result)
        local scene = c:art(battleScene(v,m), x, 519, 154, 77, "white", -4, .94)
        scene:SetTexCoord(.32, 1, 0, 1)
        c:rect(x, 567, 154, 29, "dark", -3, .7)
        center(c, x+2, 567, 150, 29, m.map, 13)
        center(c, x, 596, 154, 24, between(m.result, m.ended and v.stamp(m.ended)), 11, tint)
        local tip = (m.map or "Match") .. "|n" .. clock(v, m.duration) .. " played   /   " .. (v.honorText(m) or "-") .. " honor"
        c:hit(x, 519, 154, 101, onClick(v.match, m), tip)
    end
end

local function history(c, v)
    heading(c, v, "Match reel")
    action(c, 28, 101, 238, 34, v.focus and v.focus.name or "All battlegrounds", function(button)
        local n = 1
        for i, m in ipairs(v.maps) do
            if v.focus and m.name == v.focus.name then n = i + 1 end
        end
        v.history(v.maps[cycle(n, #v.maps + 1, button)-1])
    end, "Filter by map|nClick for next, right-click for previous.")
    action(c, 278, 101, 130, 34, v.results[v.result], function(button)
        v.setResult(cycle(v.result, #v.results, button))
    end, "Filter by result")
    label(c, 422, 101, 338, 34, #v.matches .. (#v.matches == 1 and " match" or " matches"), 15, "sub")
    local first, last = pages(c, v, "history", v.matches, 3, 765, 103, 223)
    if #v.matches == 0 then empty(c, 292, "No matches for these filters.") return end
    local start = 28+(3-(last-first+1))*162
    for i = first, last do
        poster(c, v, v.matches[i], start+(i-first)*324, #v.matches > 3 and 151 or 214)
    end
    filmstrip(c, v, first, last)
end

local function match(c, v)
    local m = v.m
    heading(c, v, m and m.map or "Match", true)
    action(c, 28, 96, 130, 32, "Match reel", onClick(v.history, v.focus))
    if not m then empty(c, 286, "No match selected.") return end
    local stamp = m.ended and v.stamp(m.ended) or ""
    label(c, 176, 94, 433, 36, (m.result or "Unknown") .. "     " .. stamp .. "     " .. clock(v, m.duration), 17, resultColor(m.result))
    action(c, 615, 96, 167, 32, "Hover for details", nil, v.matchTip, true)
    action(c, 796, 96, 191, 32, v.teams[v.team], function(button)
        v.setTeam(cycle(v.team, #v.teams, button))
    end, "Filter roster by team")
    local own = {{"KB",val(v,m.killingBlows)},{"HK",val(v,m.honorableKills)},{"Deaths",val(v,m.deaths)},
        {"Damage",val(v,m.damageDone)},{"Healing",val(v,m.healingDone)},{"Honor",v.honorText(m)},
        {"RP",val(v,m.rp)},{"Rep",val(v,m.repGained)}}
    panel(c, 28, 143, 960, 60)
    for i, cell in ipairs(own) do scalar(c, 28+(i-1)*120, 151, 120, cell[1], cell[2], "gold", 16) end
    label(c, 28, 218, 278, 22, "Timeline", 16, "gold")
    local first, last = pages(c, v, "timeline", v.timeline, 8, 49, 527, 219)
    if #v.timeline == 0 then empty(c, 330, "No events captured", 28, 278) end
    for i = first, last do
        local t, y = v.timeline[i], 249 + (i-first)*34
        label(c, 28, y, 64, 32, t.when, 13, "blue")
        label(c, 95, y, 211, 32, t.text, 13)
        c:hit(28, y, 278, 32, nil, t.text)
    end
    local cols = {{"Player",151},{"KB",54},{"HK",54},{"Deaths",58},{"Damage",111},{"Healing",107},{"Honor",94}}
    local x = 344
    for _, cell in ipairs(cols) do
        label(c, x, 218, cell[2]-4, 22, cell[1], 12, "sub", x == 344 and "LEFT" or "RIGHT")
        x = x + cell[2]
    end
    first, last = pages(c, v, "roster", v.roster, 10, 549, 527, 230)
    if #v.roster == 0 then empty(c, 330, "No roster captured", 344, 639) end
    for i = first, last do
        local r, y = v.roster[i], 247 + (i-first)*28
        local values = {r.name, r.killingBlows, r.honorableKills, r.deaths, r.damageDone, r.healingDone, r.honorGained}
        local tint = r.faction == 1 and "blue" or "red"
        panel(c, 337, y, 651, 26, tint, .08)
        x = 344
        for j, col in ipairs(cols) do
            label(c, x, y, col[2]-4, 26, j == 1 and values[j] or val(v, values[j]), 13, j == 1 and tint or "text", j == 1 and "LEFT" or "RIGHT")
            x = x + col[2]
        end
        c:hit(337, y, 651, 26, nil, r.tip)
    end
    rule(c, 28, 566, 960)
    label(c, 28, 583, 135, 38, "Equipment", 15, "gold")
    if #v.loadout == 0 then label(c, 177, 583, 774, 38, "No loadout recorded", 14, "sub") end
    local step = min(43, floor(805/max(1,#v.loadout)))
    for i, id in ipairs(v.loadout) do c:item(177+(i-1)*step, 583, step-4, id) end
end

local function quests(c, v)
    heading(c, v, "Weekly contracts", true)
    c:art("Dusk", 28, 99, 960, 103, "white", -6, .69)
    panel(c, 28, 99, 960, 103, "dark", .42)
    label(c, 49, 112, 624, 31, "Wizzik Dustfizz", 23, "gold")
    label(c, 49, 144, 624, 21, "Gadgetzan, Tanaris    /    51.8, 27.2    /    Level 60", 14)
    label(c, 49, 166, 624, 25, v.questSummary, 14, "mint")
    action(c, 754, 131, 207, 38, "Locate on map", function() v.questMap() end)
    local first, last = pages(c, v, "quests", v.quests, 8, 393, 604, 230)
    if #v.quests == 0 then empty(c, 320, "No contracts available") end
    for i = first, last do
        local row, j = v.quests[i], i-first
        local x, y = 28+j%2*486, 218+floor(j/2)*94
        panel(c, x, y, 474, 87, row.current and "active" or "nav", .81)
        sky(c, "Glint", x+17, y+5, 38, 38, 0, row.current and "gold" or "blue")
        center(c, x+2, y+43, 69, 25, "W" .. row.week, 14, "gold")
        label(c, x+75, y+7, 391, 24, row.title, 16)
        label(c, x+75, y+32, 391, 22, row.status, 14, row.color)
        label(c, x+75, y+55, 391, 24, row.reward, 13, "sub")
        c:hit(x, y, 474, 87, nil, row.title .. "|n" .. row.status .. "|n" .. row.reward)
    end
end

-- The armory remembers only a position and item ID, never a data snapshot.
-- Changes to filters and pagination can replace the whole set of sockets.
local featuredIndex, featuredID

local function rewardSocket(c, v, row, index, slot, mid, radius)
    local left = slot%2 == 0
    local level = floor(slot/2)
    local inner = level == 1 or level == 2
    local dx = inner and 238 or 173
    local x = 508 + (left and -dx or dx)
    local y = mid + floor((level-1.5)*radius*.49)
    local tx = left and 28 or x+47
    local span = 433-dx
    local align = left and "RIGHT" or "LEFT"
    local active = index == featuredIndex
    local diameter = active and 111 or 88
    sky(c, "Orb", x-diameter/2, y-diameter/2, diameter, diameter, -1,
        "white", active and 1 or .64)
    if c.thumbnail then
        c:thumbnail(x-18, y-18, 36, row.id)
    else
        c:icon("Gear", x-18, y-18, 36, "gold")
    end
    if row.saved then c:icon("Check", x+11, y+10, 15, "mint") end
    label(c, tx, y-33, span, 24, row.name, 14, active and "gold" or "text", align)
    label(c, tx, y-9, span, 18, row.requirement, 12, "blue", align)
    label(c, tx, y+10, span, 19, row.price, 12, row.short and "red" or "sub", align)
    local tip = (row.tip or row.name or "") .. "|nClick to inspect. Right-click to " ..
        (row.saved and "remove from" or "save to") .. " your wish list."
    c:hit(left and 28 or x-39, y-36, span+86, 72, function(button)
        if button == "RightButton" then
            row.favorite()
        else
            featuredIndex, featuredID = index, row.id
            v.refresh()
        end
    end, tip)
end

local function featuredReward(c, row, mid)
    sky(c, "Orb", 445, mid-173, 126, 126, -1)
    c:item(478, mid-140, 60, row.id)
    center(c, 343, mid-58, 330, 25, row.name, 16, "gold")
    center(c, 352, mid-32, 312, 18, row.slot, 13, "sub")
    center(c, 352, mid-12, 312, 20, row.requirement, 14, "blue")
    center(c, 349, mid+9, 318, 22, row.price, 15, "text")
    if row.gain then center(c, 352, mid+32, 312, 19, row.gain, 13, "mint") end
    if row.short then center(c, 352, mid+52, 312, 19, row.short, 13, "red") end
    c:hit(343, mid-58, 330, 130, nil, row.tip)
    local parts = row.components or {}
    if #parts > 0 then
        local step = min(40, floor(208/#parts))
        for i, id in ipairs(parts) do
            c:item(508-floor(step*#parts/2)+(i-1)*step+2, mid+78, step-4, id)
        end
    else
        center(c, 386, mid+78, 244, 30, "Shift-click the item to link it.", 12, "sub")
    end
    action(c, 410, mid+120, 196, 33, row.saved and "Remove from wish list" or "Save to wish list",
        function() row.favorite() end, nil, true)
end

local function gear(c, v)
    heading(c, v, "Armory", true)
    v.search(28, 98, 256, 32)
    action(c, 295, 98, 131, 32, "Reset filters", function() v.resetFilters() end)
    action(c, 437, 98, 129, 32, "Wish list", onClick(v.rewards, "favorites"), v.favoriteTip, v.scope == "favorites")
    label(c, 578, 98, 410, 32, v.favoriteCost, 14, "gold", "RIGHT")
    c:hit(578, 98, 410, 32, nil, v.favoriteTip)
    local count = #v.filters
    local columns = count > 5 and 4 or max(1, count)
    for i, filter in ipairs(v.filters) do
        local band = floor((i-1)/columns)
        local pitch = floor(968/min(columns, count-band*columns))
        local x, y = 28+(i-1)%columns*pitch, 142+band*45
        panel(c, x, y, pitch-8, 41, "card", .84)
        label(c, x+10, y+3, pitch-28, 15, filter.label, 11, "blue")
        label(c, x+10, y+18, pitch-28, 21, filter.value, 14)
        c:hit(x, y, pitch-8, 41, filter.change, filter.tip)
    end
    local first, last = pages(c, v, "items", v.items, 8, 756, 601, 232)
    if #v.items == 0 then
        empty(c, 329, v.scope == "favorites" and "Your wish list is empty." or "No gear matches this search. Try resetting filters.")
    else
        if not featuredIndex or featuredIndex < first or featuredIndex > last or v.items[featuredIndex].id ~= featuredID then
            featuredIndex, featuredID = first, v.items[first].id
        end
        local radius = count > 5 and 179 or 201
        local mid = 590-radius
        sky(c, "Orbit", 248, mid-radius, 520, radius*2, -6, "white", .83)
        for i = first, last do rewardSocket(c, v, v.items[i], i, i-first, mid, radius) end
        featuredReward(c, v.items[featuredIndex], mid)
    end
    label(c, 28, 601, 121, 32, #v.items .. " items", 14, "sub")
    action(c, 153, 601, 130, 32, "Rank gear", onClick(v.rewards, "ranks"), nil, v.scope == "ranks")
    action(c, 293, 601, 130, 32, "Honor gear", onClick(v.rewards, "honor"), nil, v.scope == "honor")
    action(c, 433, 601, 130, 32, "Armor sets", onClick(v.rewards, "sets"), nil, v.scope == "sets")
    action(c, 573, 601, 165, 32, "Battlegrounds", onClick(v.map), nil, v.scope == "maps")
end

local function reasonPicker(c, v, enemy)
    heading(c, v, "Kill on Sight")
    sky(c, "Orbit", 248, 103, 520, 520, -4)
    center(c, 379, 265, 258, 25, "MARK TARGET", 13, "gold")
    center(c, 369, 292, 278, 42, enemy.name, 23, enemy.color)
    center(c, 371, 341, 274, 32, enemy.reason or "Choose a reason", 15)
    local function mark(reason)
        return function() marking = nil enemy.mark(reason) end
    end
    if enemy.reason then action(c, 416, 390, 184, 34, "Remove mark", mark(), nil, true) end
    action(c, 439, 436, 138, 30, "Cancel", function() dismissPicker(v) end)
    for i, reason in ipairs(v.reasons) do
        local a = (i-.5)*math.pi*2/#v.reasons
        local x, y = 508 + floor(235*math.sin(a)+.5), 365 - floor(235*math.cos(a)+.5)
        local left = x < 508
        local width = min(231, left and x-54 or 962-x)
        local start = left and x-width-35 or x+35
        orb(c, x, y, 81, reason == enemy.reason and "Check" or "Bolt", "red")
        label(c, start, y-20, width, 40, reason, 16, "text", left and "RIGHT" or "LEFT")
        c:hit(left and start or x-32, y-31, width+67, 62, mark(reason))
    end
end

local function world(c, v)
    if marking then
        for _, row in ipairs(v.enemies) do
            if marking == row.guid then reasonPicker(c, v, row) return end
        end
        marking = nil
    end
    heading(c, v, "Pursuit")
    v.search(28, 100, 249, 33)
    action(c, 292, 100, 200, 33, v.worldTabs[v.worldTab] .. "    " .. v.worldTab .. "/" .. #v.worldTabs, function(button)
        v.world(cycle(v.worldTab, #v.worldTabs, button))
    end, "Cycle encounters, Kill on Sight, and rivals")
    if v.filtered then action(c, 507, 100, 173, 33, "Clear player filter", onClick(v.world, 1)) end
    local first, last = pages(c, v, "enemies", v.enemies, 8, 750, 101, 238)
    if #v.enemies == 0 then empty(c, 308, "No targets found in this view.") end
    for i = first, last do
        local row, y = v.enemies[i], 147+(i-first)*59
        local marked = row.reason ~= nil
        local color = marked and "red" or "blue"
        panel(c, 28, y, 960, 55, marked and "362034" or "nav", .86)
        sky(c, "Glint", 30, y+7, 40, 40, 0, color)
        label(c, 78, y+4, 225, 25, row.name, 17, row.color)
        label(c, 78, y+29, 225, 21, row.identity, 13, "sub")
        label(c, 307, y+4, 231, 25, row.zone, 15)
        label(c, 307, y+29, 231, 21, row.when, 13, "sub")
        local record = row.total and (row.total .. " fights   /   " .. val(v,row.wins) .. " W   " .. val(v,row.deaths) .. " D")
        label(c, 548, y+4, 255, 25, record or row.result, 15, color)
        label(c, 548, y+29, 255, 21, row.reason or "", 13, "red")
        c:hit(28, y, 781, 55, function() row.encounters() end, row.tip)
        action(c, 818, y+10, 161, 35, marked and "Edit mark" or "Mark target",
            function() marking = row.guid v.refresh() end, "Choose a Kill on Sight reason", marked)
    end
    label(c, 28, 617, 960, 21, "Select a player for their encounter history.", 13, "sub")
end

local function settings(c, v)
    heading(c, v, "Instruments", true)
    sky(c, "Orbit", 19, 122, 412, 412, -4)
    local current = v.groups[v.group]
    center(c, 121, 274, 208, 31, current and current.title, 20, "gold")
    center(c, 132, 306, 186, 22, "Choose a category", 13, "sub")
    action(c, 150, 349, 150, 34, "Switch UI", onClick(v.go, "designs"))
    for i, group in ipairs(v.groups) do
        local a = (i-1)*2*math.pi/#v.groups
        local x,y = 225+floor(176*math.sin(a)+.5), 328-floor(176*math.cos(a)+.5)
        local tint = i == v.group and "gold" or "blue"
        orb(c, x, y, 76, group.icon, tint)
        center(c, x-46, y+30, 92, 20, group.title, 13, tint)
        c:hit(x-44, y-30, 88, 81, onClick(v.settings, i), group.title)
    end
    center(c, 29, 558, 392, 23, "Move and resize", 14, "sub")
    for i, title in ipairs({"HUD", "Alerts", "Tracker"}) do
        action(c, 29+(i-1)*133, 591, 125, 35, title, onClick(v.edit, i))
    end
    local first, last = pages(c, v, "options." .. v.group, v.options, 8, 769, 598, 217)
    for i = first, last do
        local option, y = v.options[i], 99+(i-first)*61
        panel(c, 451, y, 537, 56, "nav", .86)
        local color = option.on == nil and "gold" or option.on and "mint" or "dim"
        local width = option.play and 486 or 535
        label(c, 463, y+3, 291, 25, option.label, 15)
        label(c, 758, y+3, width-319, 25, option.value, 14, color, "RIGHT")
        label(c, 463, y+29, width-23, 22, option.detail, 12, "sub")
        c:hit(451, y, width, 56, option.change, between(option.label, option.detail))
        if option.play then pin(c, 943, y+8, 38, "Play", function() option.play() end, "Preview") end
    end
    label(c, 454, 598, 308, 30, "Click to change, right-click to reverse.", 12, "sub")
end

local function designs(c, v)
    heading(c, v, "Switch interface", true)
    local first, last = pages(c, v, "designs", v.designs, 4, 395, 589, 226)
    local width = floor(960 / max(1,last-first+1))
    for i = first,last do
        local d = v.designs[i]
        local x = 28 + (i-first)*width
        local mid = x+floor(width/2)
        sky(c, "Orbit", mid-115, 166, 230, 230, -4, "white", d.active and 1 or .59)
        orb(c, mid, 281, 152, d.icon, d.active and "gold" or "blue")
        center(c, x+4, 405, width-8, 35, d.title, 23, d.active and "gold" or "text")
        center(c, x+4, 441, width-8, 28, d.caption, 14, "sub")
        center(c, x+4, 485, width-8, 31, d.active and "Active" or "Select", 15, "mint")
        c:hit(x+4, 166, width-8, 350, function() d.choose() end)
    end
end

local routes = {
    home = home, maps = maps, history = history, match = match, quests = quests,
    gear = gear, world = world, settings = settings, designs = designs,
}

function D.draw(c, v)
    if lastPage ~= v.page then choosing, marking = nil, nil end
    lastPage = v.page
    backdrop(c, v)
    if choosing then characters(c, v) return end
    local paint = routes[v.page] or home
    paint(c, v)
end

-- HUD. The score and clock stay in one place. Variable-height sections follow
-- the objectives so a changed forecast cannot move a secure call button.
local function combatHeading(c, h)
    local w, live, done = h.w, h.kind == "live", h.kind == "result"
    local titleWidth = w - ((live or done) and 139 or 35)
    panel(c, 0, 0, w, 32, "nav", .97)
    if h.scene then c:art(h.scene, 0, 0, w, 32, "white", -4, .3) end
    sky(c, "Glint", 1, 1, 30, 30, -1, "gold")
    label(c, 31, 0, titleWidth, 32, h.title or "Nova", 14)
    if not h.preview and h.open then c:hit(0, 0, titleWidth+32, 32, h.open, "Open Nova") end
    if live or done then
        local mode = live and h.mode or (h.small and "Small" or "Full")
        center(c, w-105, 0, 74, 32, mode, 12, "gold")
        if not h.preview and h.cycle then c:hit(w-105, 0, 74, 32, h.cycle, "Change view") end
        local fn = live and h.teams or h.dismiss
        if h.preview then
            c:icon(live and "Players" or "Close", w-25, 6, 20, "sub")
        else
            pin(c, w-30, 1, 30, live and "Players" or "Close", fn, live and "Teams" or "Dismiss")
        end
    end
    return 32
end

local function score(c, h, y)
    local w, mid = h.w, floor(h.w/2)
    panel(c, 0, y, w, 77, "dark", .94)
    sky(c, "Orb", mid-37, y-8, 74, 74, -1, "white", .59)
    for i, team in ipairs(h.scores or {}) do
        if i <= 2 then
            local x, span = i == 1 and 5 or mid+54, mid-59
            center(c, x, y+1, span, 18, team.label, 12, team.color)
            center(c, x, y+19, span, 24, team.value, 18)
            progress(c, x, y+45, span, team.pct, team.color)
        end
    end
    center(c, mid-53, y+3, 106, 49, h.timer, 15, h.tint or "gold")
    if not h.preview and h.scoreHit then h.scoreHit(0, y, w, 52) end
    if h.estimate then
        center(c, 6, y+53, w-12, 23, h.estimate, 13, "mint")
        if not h.preview and h.estimateHit then h.estimateHit(0, y+53, w, 23) end
    else
        center(c, 6, y+53, w-12, 23, "Awaiting forecast", 11, "dim")
    end
    return y+77
end

-- The clock and personal combat totals share one dial. The two outer
-- instruments leave the middle free for the clock even at the smallest scale.
local function liveDial(c, h, y)
    local w, mid = h.w, floor(h.w/2)
    sky(c, "Aether", 0, y, w, 191, -8)
    sky(c, "Orbit", mid-84, y, 168, 168, -4)
    center(c, mid-49, y+44, 98, 29, h.timer, #(h.timer or "") > 7 and 12 or 19, h.tint or "gold")
    local stats = h.stats or {}
    for i = 1, 3 do
        local stat = stats[i]
        if stat then
            local top = y+74+(i-1)*16
            label(c, mid-36, top, 45, 16, stat.label, 11, "sub")
            label(c, mid+10, top, 26, 16, stat.value, 12, stat.color, "RIGHT")
        end
    end
    local wing = mid-89
    for i = 1, 2 do
        local x = i == 1 and 4 or w-wing-4
        local team = h.scores and h.scores[i]
        if team then
            center(c, x, y+3, wing, 20, team.label, 13, team.color)
            center(c, x, y+23, wing, 26, team.value, 20)
            progress(c, x, y+52, wing, team.pct, team.color)
        end
        local stat = stats[i+3]
        if stat then
            center(c, x, y+61, wing, 18, stat.label, 12, "sub")
            center(c, x, y+79, wing, 21, stat.value, 14, stat.color)
        end
        local gain = h.gains and h.gains[i]
        if gain then
            local ink = i == 1 and "gold" or "violet"
            panel(c, x, y+106, wing, 58, i == 1 and "372934" or "24204C", .78)
            center(c, x, y+106, wing, 18, gain.label, 12, ink)
            center(c, x, y+124, wing, 22, gain.value, 16, "text")
            center(c, x, y+146, wing, 18, gain.rate, 12, ink)
            if not h.preview then c:hit(x, y+106, wing, 58, nil, gain.tip) end
        end
    end
    if not h.preview and h.scoreHit then h.scoreHit(0, y, w, 72) end
    if h.estimate then
        center(c, 5, y+167, w-10, 23, h.estimate, 13, "mint")
        if not h.preview and h.estimateHit then h.estimateHit(0, y+167, w, 23) end
    else
        rule(c, 32, y+179, w-64)
        sky(c, "Glint", mid-12, y+166, 24, 24, -1, "gold")
    end
    return y+191
end

local function objectiveTile(c, h, node, x, y, width, height, dense)
    -- Always leave room for both secure actions. Ownership changes and
    -- countdowns must never move a tile during combat.
    local limit = x+width-44
    local start = x+5
    panel(c, x, y, width, height, "nav", .92)
    c:rect(x, y, width, height, node.color or "blue", -4, .078)
    if node.icon and (not dense or width >= 195) then
        local radius = dense and 9 or 11
        c:icon(node.icon, x+5, y+floor(height/2)-radius, radius*2, node.color)
        start = x+9+2*radius
    end
    local span = limit-start-2
    local labelText = span >= 72 and node.name or node.short
    if dense and span >= 130 then
        local tag = floor(span*.48)
        label(c, start, y, tag, height-2, node.short, 12, node.color)
        label(c, start+tag, y, span-tag, height-2, node.status, 11, "text", "RIGHT")
    else
        local line = floor((height-2)/2)
        label(c, start, y, span, line, labelText, dense and 11 or 13, node.color)
        label(c, start, y+line, span, line, node.status, dense and 11 or 12, "text")
    end
    c:bar(x, y+height-2, limit-x, 2, node.pct or 0, node.color or "blue")
    if not h.preview and node.bind then node.bind(x, y, width, height) end
end

local function objectives(c, h, y)
    local count, w = #(h.nodes or {}), h.w
    if count == 0 then return y end
    local dense = count > 8
    local step = dense and 32 or 43
    local width = floor((w-10)/2)
    local rows = math.ceil(count/2)
    local mid = floor(w/2)
    sky(c, "Aether", 0, y, w, step*rows, -8)
    if count == 5 then
        -- Arathi Basin: the smith sits in the middle of the four flanks.
        local x = floor((w-width)/2)
        rule(c, 11, y+step+20, x-12)
        rule(c, w-x+1, y+step+20, x-12)
        sky(c, "Glint", floor(x/2)-14, y+step+6, 28, 28, -1, "gold")
        sky(c, "Glint", w-floor(x/2)-14, y+step+6, 28, 28, -1, "gold")
        local stops = {{3,0},{x,1},{3,2},{w-width-3,0},{w-width-3,2}}
        if h.scene=="Isles" then stops={{3,0},{w-width-3,0},{3,2},{w-width-3,2},{x,1}} end
        for i, node in ipairs(h.nodes) do
            local at = stops[i]
            objectiveTile(c, h, node, at[1], y+at[2]*step, width, step-3, dense)
        end
    else
        for i, node in ipairs(h.nodes) do
            local x = i%2 == 1 and 3 or w-width-3
            if count%2 == 1 and i == count then x = mid-floor(width/2) end
            objectiveTile(c, h, node, x, y+floor((i-1)/2)*step, width, step-3, dense)
        end
    end
    return y+step*rows
end

local function combatStats(c, h, y)
    local n = #(h.stats or {})
    if n == 0 then return y end
    local w = floor(h.w/n)
    panel(c, 0, y, h.w, 42, "nav", .94)
    for i, stat in ipairs(h.stats) do
        center(c, (i-1)*w, y, w, 18, stat.label, 11, "sub")
        center(c, (i-1)*w, y+18, w, 22, stat.value, 13, stat.color)
    end
    return y+42
end

local function reputation(c, h, y)
    local rep, w = h.rep, h.w
    if not rep then return y end
    local mid = floor(w*.5)
    panel(c, 0, y, w, 29, "dark", .95)
    label(c, 6, y, mid-8, 23, rep.label, 12, "mint")
    label(c, mid, y, w-mid-6, 23, between(rep.value, rep.gain), 12, "sub", "RIGHT")
    progress(c, 6, y+23, w-12, rep.pct)
    if not h.preview then c:hit(0, y, w, 29, nil, rep.tip) end
    return y+29
end

local function idle(c, h, y)
    local w = h.w
    panel(c, 0, y, w, 65, "dark", .94)
    label(c, 7, y, 85, 25, h.rank, 14, "gold")
    label(c, 94, y, w-101, 25, h.progress, 12, "sub", "RIGHT")
    progress(c, 7, y+25, w-14, h.rankPct, "gold")
    if not h.preview then c:hit(0, y, w, 31, nil, h.rankTip) end
    label(c, 7, y+31, 97, 33, h.honor and (h.honor .. " honor"), 13, "gold")
    local cell = floor((w-107)/max(1,#(h.marks or {})))
    for i, mark in ipairs(h.marks or {}) do
        local x = 106+(i-1)*cell
        if h.preview then
            c:icon("Honor", x, y+38, 19, "gold")
        else
            c:item(x, y+38, 19, mark.id)
            c:hit(x+20, y+33, cell-20, 29, nil, mark.tip)
        end
        label(c, x+21, y+33, cell-21, 29, mark.value, 12, "sub")
    end
    y = y+65
    for _, q in ipairs(h.queues or {}) do
        panel(c, 0, y, w, 23, q.ready and "active" or "nav", .93)
        label(c, 7, y, w-116, 23, q.name, 12, "text")
        label(c, w-108, y, 101, 23, q.time, 12, q.ready and "mint" or "gold", "RIGHT")
        y = y+23
    end
    return y
end

local function gains(c, h, y)
    local count = #(h.gains or {})
    if count == 0 then return y end
    local width = floor(h.w/count)
    panel(c, 0, y, h.w, 43, "nav", .94)
    for i, g in ipairs(h.gains) do
        local x = (i-1)*width
        local tint = i == 1 and "gold" or "violet"
        label(c, x+7, y, 53, 22, g.label, 12, "sub")
        label(c, x+62, y, width-69, 22, g.value, 14, tint, "RIGHT")
        center(c, x+3, y+22, width-6, 19, g.rate, 12, "sub")
        if not h.preview then c:hit(x, y, width, 43, nil, g.tip) end
    end
    return y+43
end

function D.hud(c, h)
    if not h or not h.w then return 0 end
    local y = combatHeading(c, h)
    local live, result = h.kind == "live", h.kind == "result"
    if live then
        y = h.small and score(c, h, y) or liveDial(c, h, y)
        if h.mode == "Objectives" then y = objectives(c, h, y) end
    elseif result then
        local split = floor(h.w*.54)
        panel(c, 0, y, h.w, 34, "dark", .94)
        center(c, 0, y, split, 34, h.result, 18, resultColor(h.result))
        center(c, split, y, h.w-split, 34, h.timer, 14, h.tint)
        y = y+34
    else
        y = idle(c, h, y)
    end
    if live or result then
        if result and not h.small then y = combatStats(c, h, y) end
        y = reputation(c, h, y)
    end
    if not live or h.small then y = gains(c, h, y) end
    if live and h.alerts then return h.alerts(y) end
    return y
end

function D.panel(c, p)
    local x,y,w = p.x,p.y,p.w
    panel(c, x, y, w, 28, "nav", .96)
    sky(c, "Glint", x, y, 28, 28, 0, "gold")
    label(c, x+30, y, w-102, 28, p.title, 14, "gold")
    center(c, x+w-72, y, 42, 28, p.count, 13, "blue")
    if p.toggle then
        pin(c, x+w-28, y, 28, p.muted and "Minus" or "Call", p.toggle,
            p.muted and "Enable sound" or "Mute sound", p.muted and "dim" or "mint")
    end
    return 28
end

function D.alert(c, a)
    local x,y,w = a.x,a.y,a.w
    panel(c, x, y, w, 25, "dark", .93)
    local prefix = a.name and a.name ~= "" and (a.name .. "   ") or ""
    label(c, x+6, y, w-47, 22, prefix .. a.message, 13, a.tint)
    label(c, x+w-39, y, 33, 22, a.seconds .. "s", 12, "sub", "RIGHT")
    c:bar(x, y+23, w, 2, a.pct or 0, a.tint or "gold")
    if a.tip then c:hit(x, y, w, 25, nil, a.tip) end
    return 25
end

function D.threat(c, t)
    local x,y,w = t.x,t.y,t.w
    panel(c, x, y, w, 36, t.selected and "active" or t.danger and "422136" or "nav", .93)
    local left = floor(w*.53)
    local tint = t.danger and "red" or t.targeting and "gold" or "blue"
    sky(c, "Glint", x+1, y+6, 24, 24, 0, tint)
    local text = label(c, x+25, y, left-27, 19, t.name, 14, t.color)
    local status = t.warning or t.ping or (t.targeting and "Targeting you") or (t.active and "Nearby") or ((t.age or 0) .. "s ago")
    label(c, x+left, y, w-left-5, 19, status, 12, tint, "RIGHT")
    label(c, x+25, y+19, left-27, 16, between(t.level, t.class), 11, "sub")
    local note = t.reason or (t.warning and t.ping) or (t.targeting and (t.warning or t.ping) and "Targeting you")
    label(c, x+left, y+19, w-left-5, 16, note or "", 11, "red", "RIGHT")
    return 36, text
end

-- A mirrored formation. The class comparison stays visible between the two
-- rosters, and becomes the entire instrument when folded down.
D.teamWidth, D.teamHeight = 1004, 648
D.compactWidth, D.compactHeight = 456, 432

local function formation(c, v, mid, top, width, step)
    local half = floor(width/2)
    local outer = mid-half
    local maxCount = 1
    for _, class in ipairs(v.classes) do
        maxCount = max(maxCount, tonumber(class.left) or 0, tonumber(class.right) or 0)
    end
    for i, class in ipairs(v.classes) do
        local y = top + (i-1)*step
        local room = half-88
        if class.selected then
            panel(c, outer, y, width, step-2, "active", .93)
            c:rect(mid-50, y+step-3, 100, 1, "gold", -1)
        end
        local function wing(count, side, x, tx)
            local length = floor(room*(tonumber(count) or 0)/maxCount)
            c:rect(x, y+floor(step/2)-1, room, 1, "blue", -2, .28)
            if length > 0 then
                local start = side == 1 and x+room-length or x
                c:rect(start, y+floor(step/2)-3, length, 5, v.sides[side].tint, -1, .9)
            end
            center(c, tx, y, 29, step-2, count, 14, v.sides[side].tint)
        end
        wing(class.left, 1, outer+32, outer)
        wing(class.right, 2, mid+56, mid+half-29)
        center(c, mid-55, y, 110, step-2, class.label, 14, class.color)
        c:hit(outer, y, width, step-2, function() class.choose() end,
            class.selected and "Clear class filter" or "Show " .. class.label .. " players")
    end
end

local function rosterWing(c, v, index, x, w)
    local side = v.sides[index]
    local first, last, prev, nextPage = v.slice(index, 18)
    for i = first, last do
        local row, y = side.rows[i], 145+(i-first)*25
        if row.heading then
            panel(c, x, y, w, 24, side.tint, .2)
            c:icon(row.folded and "Plus" or "Minus", x+6, y+4, 16, side.tint)
        elseif row.own then
            panel(c, x, y, w, 24, "gold", .17)
            sky(c, "Glint", x, y, 24, 24, 0, "gold")
        elseif i%2 == 0 then
            panel(c, x, y, w, 24, "nav", .68)
        end
        label(c, x+27, y, w-31-(row.heading and 0 or 57), 24, row.name, 14, row.color or side.tint)
        if not row.heading and row.rank then
            label(c, x+w-59, y, 51, 24, "R " .. row.rank, 12, "gold", "RIGHT")
        end
        if row.toggle or row.tip then c:hit(x, y, w, 24, row.toggle, row.tip) end
    end
    if #side.rows == 0 then empty(c, 315, "No players to show", x, w) end
    if #side.rows > 18 then
        pin(c, x, 599, 30, "Left", prev, nil, prev and "gold" or "dim")
        center(c, x+31, 599, w-62, 30, first .. " - " .. last .. " / " .. #side.rows, 13, "sub")
        pin(c, x+w-30, 599, 30, "Right", nextPage, nil, nextPage and "gold" or "dim")
    end
end

function D.teams(c, v)
    backdrop(c, v)
    local w, mid, compact = v.w, floor(v.w/2), v.compact
    if v.scene then c:art(v.scene, 13, 12, w-26, 54, "white", -6, .35) end
    label(c, 28, 14, compact and 238 or 393, 18, "N O V A     /     TEAMS", 11, "gold")
    label(c, 27, 33, compact and 242 or 415, 30, v.map, compact and 17 or 22)
    action(c, w-181, 21, 119, 34, compact and "Full roster" or "Compact", function() v.toggle() end)
    pin(c, w-52, 21, 34, "Close", function() v.close() end, "Close teams", "sub")
    if compact then
        sky(c, "Orbit", mid-167, 95, 334, 334, -7, "white", .54)
    else
        action(c, 499, 21, 142, 34, "Collapse all", onClick(v.foldAll, true))
        action(c, 651, 21, 142, 34, "Expand all", onClick(v.foldAll, false))
        sky(c, "Orbit", mid-175, 161, 350, 350, -6, "white", .79)
        center(c, mid-141, 103, 282, 29, "Class balance", 20, "gold")
    end
    for i, side in ipairs(v.sides) do
        local wingWidth = compact and 202 or 294
        local x = i == 1 and 21 or w-21-wingWidth
        center(c, x, 77, wingWidth, 27, side.label .. "   " .. side.total, 18, side.tint)
        center(c, x, 105, wingWidth, 21, side.average, 13, "sub")
        rule(c, x, 132, wingWidth)
        if not compact then rosterWing(c, v, i, x, wingWidth) end
    end
    if compact then
        formation(c, v, mid, 142, 402, 27)
        center(c, 23, 389, w-46, 26, "Choose a class to open its roster.", 13, "gold")
    else
        formation(c, v, mid, 214, 342, 27)
        center(c, mid-171, 525, 342, 23, "Choose a class to filter both teams.", 13, "blue")
        center(c, mid-171, 549, 342, 23, "Choose it again to clear the filter.", 13, "sub")
    end
end

D.editorWidth, D.editorHeight = 444, 495
local instruments = {{"HUD", "BattleHUD"}, {"Alerts", "BattleAlerts"}, {"Tracker", "ThreatTracker"}}

local function editorField(c, field, y)
    panel(c, 22, y, 400, 37, "nav", .93)
    label(c, 33, y, 157, 37, field.label, 14, "sub")
    if field.change then
        local function decrease() field.change("RightButton") end
        local function increase() field.change("LeftButton") end
        pin(c, 192, y+2, 33, field.edit and "Minus" or "Left", decrease, field.tip)
        pin(c, 387, y+2, 33, field.edit and "Plus" or "Right", increase, field.tip)
    end
    if field.edit then
        local x, top, w, h = 227, y+3, 158, 31
        c:rect(x, top+h-1, w, 1, "blue", -1, .51)
        center(c, x, top, w, h, field.value, 15, "blue")
        c:hit(x, top, w, h, function() field.edit(x, top, w, h) end, "Enter an exact value")
    else
        local x, w = field.change and 227 or 194, field.change and 158 or 222
        center(c, x, y, w, 37, field.value, 14, field.change and "gold" or "text")
        if field.change or field.tip then c:hit(x, y, w, 37, field.change, field.tip) end
    end
    if field.tip then c:hit(26, y, 164, 37, nil, field.tip) end
end

function D.editor(c, v)
    backdrop(c, v)
    label(c, 23, 16, 258, 31, "Panel placement", 21, "gold")
    action(c, 299, 17, 122, 30, v.grid and "Grid on" or "Grid off",
        function() v.toggleGrid() end, "Toggle grid", v.grid)
    if v.scene then c:art(v.scene, 22, 56, 400, 83, "white", -6, .29) end
    for i, instrument in ipairs(instruments) do
        local mid, chosen = 89+(i-1)*133, i == v.selected
        local tint = chosen and "gold" or "sub"
        orb(c, mid, 85, 71, instrument[2], tint)
        center(c, mid-60, 112, 120, 23, instrument[1], 14, tint)
        if chosen then c:rect(mid-46, 137, 92, 2, "gold", -1) end
        c:hit(mid-62, 56, 124, 84, onClick(v.select, i))
    end
    action(c, 22, 151, 221, 32, v.map, v.nextMap, "Preview map|nClick for next, right-click for previous.")
    action(c, 251, 151, 171, 32, v.state, v.nextState, "Preview state|nClick for next, right-click for previous.")
    for i, field in ipairs(v.fields) do editorField(c, field, 194+(i-1)*41) end
    center(c, 20, 402, 404, 27, "Drag a panel or click a blue value to type.", 13, "sub")
    rule(c, 22, 432, 400)
    action(c, 22, 445, 128, 33, "Reset layout", function() v.reset() end)
    action(c, 180, 445, 108, 33, "Cancel", function() v.cancel() end)
    action(c, 297, 445, 125, 33, "Save", function() v.save() end, nil, true)
end

if ForeverPvP_RegisterDesign then
    ForeverPvP_RegisterDesign(name, D)
else
    print(name .. " requires the matching Forever PvP core.")
end
