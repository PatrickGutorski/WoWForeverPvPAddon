local _,P=...
local UI=P.UI
-- The optional addons depend on ForeverPvP and register before PLAYER_LOGIN.
-- Only this addon owns frames, SavedVariables, event handlers and commands.
local original={title="Original",key="original",icon="Overview",caption="Classic overview"}
local choices={original}
local byKey={original=original}
P.designs=choices

function ForeverPvP_RegisterDesign(name,design)
    local key=name:match("^ForeverPvP_(%w+)$")
    if not key or byKey[key:lower()] or P.window then return end
    design.key=key:lower()
    byKey[design.key]=design
    choices[#choices+1]=design
end

-- Keep all canvases (including the HUD editor and dropdowns) and their region
-- pools. Restore base widget methods before a design installs its own versions.
local widgets,stats
local function copy(from,to)
    for k,v in pairs(from) do to[k]=v end
    return to
end
local backgrounds={}
function P.background(texture,key)
    backgrounds[texture]=key
    texture:SetColorTexture(UI.rgb(key))
    return texture
end
local function activate(choice)
    if not widgets then
        widgets,stats=copy(UI,{}),copy(UI.statColors,{})
    else
        for key in pairs(UI) do if widgets[key]==nil then UI[key]=nil end end
        copy(widgets,UI)
        copy(stats,UI.statColors)
    end
    P.design=choice~=original and choice or nil
    UI.palette=choice.palette
    if choice.palette then
        local colors=choice.palette
        UI.statColors.honorGained,UI.statColors.repGained=colors.gold,colors.violet
        UI.statColors.healingDone,UI.statColors.honorableKills=colors.mint,colors.mint
        UI.statColors.deaths,UI.statColors.damageDone=colors.red,colors.blue
    end
    if choice.setup then choice.setup(P) end
    for texture,key in pairs(backgrounds) do texture:SetColorTexture(UI.rgb(key)) end
end

function P.initDesign()
    if #choices==1 then return end
    table.sort(choices,function(a,b)
        if a==original or b==original then return a~=b and a==original end
        return a.key<b.key
    end)
    local selected=byKey[P.cfg.design]
    if not selected then
        if #choices==2 then selected=choices[2]
        else
            selected=original
            print("Forever PvP • Type /fpvp ui to try the installed designs.")
        end
    end
    activate(selected)
end

function P.selectDesign(key)
    local choice=byKey[key:lower()]
    if not choice then
        print("Forever PvP • Design unavailable. Type /fpvp ui for enabled designs.")
        return
    end
    if P.read(InCombatLockdown) then
        print("Forever PvP • Change your design after combat.")
        return
    end
    if choice~=(P.design or original) then activate(choice) end
    P.cfg.design=choice.key
    return true
end
