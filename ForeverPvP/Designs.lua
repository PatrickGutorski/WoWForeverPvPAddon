local _,P=...
local UI=P.UI
-- The sibling addons supply renderers only. Registration finishes before login.
local original={title="Original",key="original",icon="Overview",caption="Classic overview"}
local choices,byKey={original},{original=original}
P.designs=choices

function ForeverPvP_RegisterDesign(name,design,baseKey)
    local key=name:match("^ForeverPvP_(%w+)$")
    if not key or byKey[key:lower()] or P.window then return end
    -- A theme can depend on a loaded sibling for its renderers and geometry.
    -- Fonts, search style and colors belong to the selected theme.
    if baseKey then
        local base=byKey[baseKey]
        if not base then return end
        for field,value in pairs(base) do
            if field~="font" and field~="light" and field~="plainSearch" and design[field]==nil then
                design[field]=value
            end
        end
    end
    for _,field in ipairs({"draw","hud","threat","alert","panel","editor","teams"}) do
        if type(design[field])~="function" then
            print(name.." • Incomplete interface. Update all folders from the same download.")
            return
        end
    end
    design.key=key:lower()
    byKey[design.key]=design
    choices[#choices+1]=design
end

local backgrounds={}
function P.background(texture,key)
    backgrounds[texture]=key
    texture:SetColorTexture(UI.rgb(key))
    return texture
end
local function activate(choice)
    P.design=choice~=original and choice or nil
    UI.palette,UI.font=choice.palette,choice.font
    for texture,key in pairs(backgrounds) do texture:SetColorTexture(UI.rgb(key)) end
    if P.copy then
        P.copy.heading:SetTextColor(UI.rgb("text"))
        P.copy.edit:SetTextColor(UI.rgb("text"))
    end
end
function P.initDesign()
    if #choices==1 then return end
    table.sort(choices,function(a,b)
        if a==original or b==original then return a~=b and a==original end
        return a.key<b.key
    end)
    local selected=byKey[P.cfg.design]
    if not selected then
        selected=#choices==2 and choices[2] or original
        if selected==original then print("Forever PvP • Type /fpvp ui to try the installed designs.") end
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
    if choice~=(P.design or original) then
        activate(choice)
        P.interface.reset()
        P.world.menu:Hide()
        if P.teams then P.teams:Hide() end
    end
    P.cfg.design=choice.key
    return true
end
