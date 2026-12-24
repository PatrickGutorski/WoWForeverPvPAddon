local _,P=...
local I={}
P.itemIndicators=I
local read=P.read
local favorite,entries,badges={},{},{}
local icons={
    Balance="Spell_Nature_StarFall", Feral="Ability_Druid_CatForm",
    Holy="Spell_Holy_HolyBolt", Shadow="Spell_Shadow_ShadowWordPain",
    Retribution="Spell_Holy_AuraOfLight", Elemental="Spell_Nature_Lightning",
    Enhancement="Spell_Nature_LightningShield", Restoration="Spell_Nature_HealingTouch",
}
local star="Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"
local function enabled()
    return P.cfg.itemIndicators~=false
end
local function specIcon(id)
    local spec=P.rewards.specialty[id]
    local texture=icons[spec]
    if spec=="Restoration" and entries[id] and entries[id].class=="SHAMAN" then
        texture="Spell_Nature_MagicImmunity"
    end
    if texture then return "Interface\\Icons\\"..texture end
end
local function tooltip(tip,data)
    if (tip~=GameTooltip and tip~=ItemRefTooltip) or not enabled() or read(tip.IsForbidden,tip) or not tip.AddLine then return end
    local id=read(function() return data.id end)
    if not id then
        local _,link=read(tip.GetItem,tip)
        if type(link)=="string" then id=P.UI.itemID(link) end
    end
    local entry=entries[id]
    if not entry then return end
    local spec=P.rewards.specialty[id]
    local title="Forever PvP"
    if spec then
        if spec=="Holy" or spec=="Restoration" then spec=spec.." (Healing)" end
        local icon=specIcon(id)
        title=title.."  •  "..(icon and "|T"..icon..":14|t " or "")..spec
    elseif entry.class then title=title.."  •  All specs" end
    tip:AddLine(title,.38,.91,.76)
    if entry.rank and entry.rank>0 then tip:AddLine("Requires PvP rank "..entry.rank,.8,.86,.96) end
    if favorite[id] then tip:AddLine("|T"..star..":14|t Favorite",1,.82,.5) end
end

-- Reuse two mouse-transparent textures per item button. A recycled slot
-- must lose both indicators even when it becomes empty or a buyback slot.
local function decorate(button,id)
    local pair=badges[button]
    local icon=specIcon(id)
    local saved=favorite[id]
    if not pair then
        if not icon and not saved then return end
        pair={}
        badges[button]=pair
        pair.star=button:CreateTexture(nil,"OVERLAY",nil,7)
        pair.star:SetPoint("TOPLEFT",0,0)
        pair.star:SetSize(15,15)
        pair.star:SetTexture(star)
        pair.spec=button:CreateTexture(nil,"OVERLAY",nil,6)
        pair.spec:SetPoint("TOPRIGHT",-1,-1)
        pair.spec:SetSize(14,14)
    end
    if saved then pair.star:Show() else pair.star:Hide() end
    if icon then
        pair.spec:SetTexture(icon)
        pair.spec:Show()
    else pair.spec:Hide() end
end

local function bag(frame)
    if not frame or not frame:IsShown() or not frame.EnumerateValidItems then return end
    for _,button in frame:EnumerateValidItems() do
        local id=read(C_Container and C_Container.GetContainerItemID,button:GetBagID(),button:GetID())
        decorate(button,id)
    end
end
local function merchant()
    if not enabled() or not MerchantFrame or not MerchantFrame:IsShown() then return end
    for i=1,MERCHANT_ITEMS_PER_PAGE or 10 do
        local button=_G["MerchantItem"..i.."ItemButton"]
        if button then
            local id
            if MerchantFrame.selectedTab==1 and button:IsShown() then
                local index=button:GetID()
                id=read(GetMerchantItemID,index) or P.UI.itemID(read(GetMerchantItemLink,index))
            end
            decorate(button,id)
        end
    end
end
-- Observe visibility from our own timer. Never run badge work inside
-- Blizzard's bag generation or merchant update call stack.
local visible,tab,page={},nil,nil
local dirty=true
local function update()
    if read(InCombatLockdown) then return end
    if not enabled() then
        if dirty then
            for button in pairs(badges) do decorate(button,nil) end
            dirty=false
        end
        return
    end
    if ContainerFrameUtil_EnumerateContainerFrames then
        for _,frame in ContainerFrameUtil_EnumerateContainerFrames() do
            local shown=frame:IsShown()
            if shown and (dirty or not visible[frame]) then bag(frame) end
            visible[frame]=shown
        end
    end
    if MerchantFrame and MerchantFrame:IsShown() then
        if dirty or tab~=MerchantFrame.selectedTab or page~=MerchantFrame.page then merchant() end
        tab,page=MerchantFrame.selectedTab,MerchantFrame.page
    else
        tab,page=nil,nil
    end
    dirty=false
end
local function loadFavorites()
    favorite={}
    for _,id in ipairs(P.d.favorites or {}) do favorite[id]=true end
end
function I.refresh()
    loadFavorites()
    dirty=true
    update()
end
function I.setup(marks,order)
    -- The journal can show an offline profile. Native UI always belongs to
    -- the logged-in character, including when a different profile is open.
    for _,team in ipairs({1-P.team,P.team}) do
        local book=P.rewards.browser(team,P.reputationIDs,marks,order)
        for id,entry in pairs(book.byID) do entries[id]=entry end
    end
    if TooltipDataProcessor and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item,tooltip)
    elseif GameTooltip and GameTooltip.HookScript then
        GameTooltip:HookScript("OnTooltipSetItem",tooltip)
    end
    local events=CreateFrame("Frame")
    for _,event in ipairs({"BAG_UPDATE_DELAYED","BANKFRAME_OPENED","MERCHANT_SHOW","MERCHANT_UPDATE","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent",function() dirty=true end)
    loadFavorites()
    C_Timer.NewTicker(.2,update)
end
