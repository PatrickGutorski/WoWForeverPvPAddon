local name,P=...
local UI={}
P.UI=UI
-- Live panels and Edit HUD use the same unscaled dimensions. Panel scale
-- is applied by the frame, never by individual labels or click targets.
UI.hud={
    title=14, body=12, value=13, detail=11, score=16,
    header=28, row=26, gap=4, inset=12, icon=16,
    strip=20, bar=2,
}
local style=UI.hud
style.step=style.row+style.gap
-- Independent secure controls must stay above HUD rows but below Blizzard windows.
function UI.hudLayer(frame,level)
    frame:SetFrameStrata("LOW")
    frame:SetFrameLevel(level)
end
UI.panelIcons={"BattleHUD","BattleAlerts","ThreatTracker"}
local media="Interface\\AddOns\\"..name.."\\Media\\"
local read=P.read
local items=C_Item or {}
local palette={
    bg="0b1220",nav="101929",card="152238",raised="1c2d45",hover="263e59",track="2a405a",
    text="f2f6ff",sub="a9bcd4",dim="839bb9",mint="60e8c1",gold="ffd080",timerGold="e6c58e",red="ff8995",
    blue="83bfff",violet="b8a6ff",active="163e44",dark="101c2e",white="ffffff"
}
-- Use scoreboard field names for both standalone values and inline WoW color codes.
UI.statColors={
    killingBlows="ff994d", honorableKills=palette.mint, deaths=palette.red,
    damageDone=palette.blue, healingDone=palette.mint, honorGained=palette.gold, repGained="d6baff"
}
local colors={}
local function rgb(key)
    local hex=UI.palette and UI.palette[key] or palette[key] or key
    if not colors[hex] then
        colors[hex]={tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255}
    end
    return unpack(colors[hex])
end
UI.rgb=rgb
local function place(obj,x,y,w,h)
    obj:ClearAllPoints()
    obj:SetPoint("TOPLEFT",x,-y)
    obj:SetSize(w,h)
    obj:Show()
end
function UI.canvas(f,square)
    return setmetatable({frame=f,pools={},square=square}, {__index=UI})
end
-- Each canvas grows to the largest view visited, then reuses regions on refresh.
local function nextRegion(self,key,make)
    local pool=self.pools[key]
    if not pool then pool={used=0}; self.pools[key]=pool end
    pool.used=pool.used+1
    if not pool[pool.used] then pool[pool.used]=make(self.frame) end
    return pool[pool.used]
end
function UI:begin()
    for _,pool in pairs(self.pools) do pool.used=0 end
end
function UI:finish()
    for _,pool in pairs(self.pools) do
        for i=pool.used+1,pool.prev or 0 do pool[i]:Hide() end
        pool.prev=pool.used
    end
end
-- HUD and journal share textures. Sample the opaque interior on the HUD
-- so the alpha masks around the journal corners stay outside its bounds.
local inset={Strip=.25,Card=.25,Tile=.25,Dusk=.025,Pines=.025,Basin=.025,Frost=.025,Isles=.025}
local function panelSize(w,h) return w>=64 and h>=64 end
local function texture(f) return f:CreateTexture(nil,"ARTWORK") end
function UI:art(file,x,y,w,h,color,layer,alpha)
    local t=nextRegion(self,"tex",texture)
    place(t,x,y,w,h)
    t:SetDrawLayer("ARTWORK",layer or 1)
    t:SetTexture(media..file..".tga")
    -- Large background fills use the opaque center. UI:card adds the corners.
    local fill=panelSize(w,h) and (file=="Strip" or file=="Tile" or file=="Card")
    local edge=(self.square or fill) and inset[file] or 0
    t:SetTexCoord(edge,1-edge,edge,1-edge)
    t:SetVertexColor(rgb(color or "white"))
    t:SetAlpha(alpha or 1)
    return t
end
-- Keep panel corners at a fixed size. Only stretch the opaque interior of
-- Tile.tga (64 x 64, 10 px radius). Include a small margin around its curve.
local corner,uv=9,12/64
local function panelEdge(ui,x,y,w,color,level,top,bottom)
    ui:art("Tile",x,y,corner,corner,color,level):SetTexCoord(0,uv,top,bottom)
    ui:art("Tile",x+corner,y,w-2*corner,corner,color,level):SetTexCoord(uv,1-uv,top,bottom)
    ui:art("Tile",x+w-corner,y,corner,corner,color,level):SetTexCoord(1-uv,1,top,bottom)
end
function UI:card(x,y,w,h,color,level)
    if not self.square and panelSize(w,h) then
        color,level=color or "card",level or -5
        panelEdge(self,x,y,w,color,level,0,uv)
        panelEdge(self,x,y+h-corner,w,color,level,1-uv,1)
        local middle=self:art("Tile",x,y+corner,w,h-2*corner,color,level)
        middle:SetTexCoord(uv,1-uv,uv,1-uv)
        return middle
    end
    local style=w>h*5 and "Strip" or w>h*1.5 and "Card" or "Tile"
    return self:art(style,x,y,w,h,color or "card",level or -5)
end
function UI:bar(x,y,w,h,fraction,color,trackAlpha,fillAlpha)
    self:art("Strip",x,y,w,h,"track",-2,trackAlpha)
    if fraction and fraction>0 then self:art("Strip",x,y,math.max(2,w*math.min(fraction,1)),h,color or "mint",-1,fillAlpha) end
end
UI.objectiveBarHeight=style.bar
-- Animate only the highlight. Canvas refreshes reuse it without restarting the sweep.
local function moveSweep(f,elapsed)
    f.phase=(f.phase+elapsed/2)%1
    f:SetPoint("TOPLEFT",f.barX+f.travel*f.phase,-f.barY)
    f:SetAlpha(.7*math.min(1,f.phase*8,(1-f.phase)*8))
end
local function makeSweep(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:EnableMouse(false)
    local clear,bright=CreateColor(1,1,1,0),CreateColor(1,1,1,1)
    for i=1,2 do
        local t=f:CreateTexture(nil,"ARTWORK")
        t:SetColorTexture(1,1,1,1)
        t:SetPoint(i==1 and "LEFT" or "RIGHT")
        t:SetSize(28,UI.objectiveBarHeight)
        t:SetGradient("HORIZONTAL",i==1 and clear or bright,i==1 and bright or clear)
    end
    f:SetSize(56,UI.objectiveBarHeight)
    f.phase=0
    f:SetScript("OnUpdate",moveSweep)
    return f
end
function UI:flagSweep(x,y,width)
    local f=nextRegion(self,"sweeps",makeSweep)
    f.barX,f.barY,f.travel=x,y,width-56
    moveSweep(f,0)
    f:Show()
end
local function text(f) return f:CreateFontString(nil,"OVERLAY","GameFontHighlight") end
function UI:label(x,y,w,h,value,size,color,align,shadow)
    local l=nextRegion(self,"text",text)
    place(l,x,y,w,h)
    -- Use Arial Narrow for the tilde and Cyrillic glyphs on Latin clients.
    local fallback=type(value)=="string" and (value:find("~",1,true) or value:find("[\208-\211][\128-\191]"))
    local font=fallback and "Fonts\\ARIALN.TTF" or UI.font or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    l:SetFont(font,size or 13,"")
    l:SetJustifyV("MIDDLE"); l:SetWordWrap(false)
    l:SetJustifyH(align or "LEFT")
    if shadow then
        l:SetShadowColor(0,0,0,.9)
        l:SetShadowOffset(1,-1)
    elseif l.hasBarShadow then
        l:SetShadowOffset(0,0)
    end
    l.hasBarShadow=shadow
    l:SetTextColor(rgb(color or "text"))
    l:SetText(tostring(value or "—"))
    return l
end
-- Only use on ordinary, readable text. Preserve a legible minimum on
-- narrow panels and prefer a familiar abbreviation over tiny lettering.
function UI.fitHudText(label,size,short)
    if not label:IsTruncated() then return end
    if short then
        label:SetText(short)
        if not label:IsTruncated() then return end
    end
    local font,_,flags=label:GetFont()
    if not font then return end
    for smaller=size-1,style.detail,-1 do
        label:SetFont(font,smaller,flags or "")
        if not label:IsTruncated() then break end
    end
end
local function fade(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end
local function enter(self)
    if not self.tip then return end
    GameTooltip:SetOwner(self,type(self.tipAnchor)=="string" and self.tipAnchor or "ANCHOR_CURSOR")
    if type(self.tip)=="function" then self.tip(GameTooltip)
    else GameTooltip:SetText(self.tip,1,1,1,1,true) end
    GameTooltip:Show()
end
function UI.highlight(b)
    local t=b:CreateTexture(nil,"HIGHLIGHT")
    t:SetAllPoints()
    t:SetColorTexture(.55,.84,1,.09)
    b:SetScript("OnEnter",enter)
    b:SetScript("OnLeave",fade)
    b:SetScript("OnHide",fade)
    return t
end
local function hotspot(f)
    local b=CreateFrame("Button",nil,f)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    UI.highlight(b)
    b:SetScript("OnClick",function(self,btn)
        if self.action then fade(self); self.action(btn) end
    end)
    return b
end
function UI:hit(x,y,w,h,fn,tip)
    local b=nextRegion(self,"hits",hotspot)
    b.action,b.tip=fn,tip
    place(b,x,y,w,h)
    if GameTooltip:IsOwned(b) then
        if tip then enter(b) else fade(b) end
    end
    return b
end
function UI:button(x,y,w,h,title,fn,primary)
    self:card(x,y,w,h,primary and "mint" or "raised",-3)
    self:label(x,y,w,h,title,13,primary and "bg" or "text","CENTER")
    return self:hit(x,y,w,h,fn)
end
function UI:icon(name,x,y,size,color)
    return self:art(name,x-size*.16,y-size*.16,size*1.32,size*1.32,color or "sub")
end
function UI:rowIndicator(left,y,height,tint)
    self:art("Strip",left+6,y+3,2,height-6,tint)
end
UI.panelHeaderHeight=style.header
function UI:panelHeader(y,w,icon,title,count,muted)
    local h=UI.panelHeaderHeight
    self:card(0,y,w,h,"raised",-4)
    self:icon(icon,style.inset,y+(h-style.icon)/2,style.icon,muted and "dim" or "mint")
    self:label(34,y,w-100,h,title,style.title,"white")
    self:label(w-60,y,42,h,count,style.value,"text","RIGHT")
    return y+h+style.gap
end
function UI:badge(name,x,y,size,color)
    self:art("Tile",x,y,size,size,color,-2,.14)
    self:icon(name,x+size*.2,y+size*.2,size*.60,color)
end
function UI:metric(x,y,w,h,icon,title,value,foot,color,valueColor)
    self:card(x,y,w,h)
    local top=y+(foot and 10 or 7)
    self:icon(icon,x+10,top+3,16,color)
    self:label(x+31,top,w-37,21,title,12,"sub")
    self:label(x+10,top+21,w-20,30,value,22,valueColor)
    if foot then self:label(x+10,y+h-25,w-20,18,foot,12,color) end
end
local function itemData(key)
    local n,link,q=read(items.GetItemInfo or GetItemInfo,key)
    return n,link,q
end
function UI.itemID(key)
    if type(key)=="number" then return key end
    if not key then return end
    local id=tonumber(key:match("item:(%d+)") or key)
    if id then return id end
    return (read(items.GetItemInfoInstant or GetItemInfoInstant,key))
end
local quality={[0]="999999","ffffff","1eff00","409aff","c480ff","ff9e38","e6cc80","72d5ff"}
local requested={}
function UI.requestItem(id)
    if requested[id] or not items.RequestLoadItemDataByID then return false end
    requested[id]=true
    read(items.RequestLoadItemDataByID,id)
    return true
end
function UI.itemLoaded(id)
    if id and requested[id]==true then
        requested[id]="finished"
        P.analytics.detailRevision=(P.analytics.detailRevision or 0)+1
    end
end
function UI:inventoryIcon(x,y,size,icon,border)
    if border then self:art("Tile",x,y,size,size,border,-2) end
    local t=nextRegion(self,"item",texture)
    place(t,x+2,y+2,size-4,size-4)
    t:SetTexture(icon or 134400)
    t:SetTexCoord(.07,.93,.07,.93)
    t:SetDrawLayer("ARTWORK",1)
    t:SetAlpha(1)
    t:SetDesaturated(false)
    return t
end
function UI:favorite(x,y,saved,click)
    local star=self:inventoryIcon(x,y,24,"Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
    star:SetDesaturated(not saved)
    star:SetAlpha(saved and 1 or .42)
    self:hit(x,y,24,24,click,saved and "Remove from Favorites" or "Add to Favorites")
end
-- Icon-only tiles leave clicks to the surrounding item selector.
function UI:thumbnail(x,y,size,id)
    local n,_,q=itemData(id)
    if not n then UI.requestItem(id) end
    return self:inventoryIcon(x,y,size,read(items.GetItemIconByID or GetItemIcon,id),quality[q] or "track")
end
function UI:item(x,y,size,key,slot,live,borderless)
    local id=UI.itemID(key)
    local icon,n,link,q
    if id then
        n,link,q=itemData(id)
        icon=read(items.GetItemIconByID or GetItemIcon,id)
        if not n then UI.requestItem(id) end
    end
    local border=quality[q] or "track"
    self:inventoryIcon(x,y,size,icon,not borderless and border)
    local savedLink=type(key)=="string" and key:find("|Hitem:") and key or nil
    local function equipped()
        return id and live and slot and read(GetInventoryItemID,"player",slot)==id
    end
    local function click(button)
        if button~="LeftButton" or not IsShiftKeyDown() then return end
        local itemLink=(equipped() and read(GetInventoryItemLink,"player",slot)) or savedLink or link
        if not itemLink and id then
            local _,loadedLink=itemData(id)
            itemLink=loadedLink
        end
        if itemLink then
            if ChatEdit_InsertLink then ChatEdit_InsertLink(itemLink)
            elseif HandleModifiedItemClick then HandleModifiedItemClick(itemLink) end
        end
    end
    if self.readOnly then return n,border end
    local hover=self:hit(x,y,size,size,click,function(tip)
        if equipped() then
            if tip.SetInventoryItem and pcall(tip.SetInventoryItem,tip,"player",slot) then return end
        end
        if id and n then
            local itemLink=savedLink or link
            if pcall(tip.SetHyperlink,tip,itemLink or ("item:"..id)) then return end
        end
        tip:SetText(id and ("Item #"..id) or tostring(key))
        tip:AddLine(id and "Item data unavailable" or "Use an item link or ID to see equipment details.")
    end)
    return n,border,hover.tip,click
end
function UI:equipment(x,y,w,gear,live,links)
    local n=0
    local slots={1,2,3,15,5,9,10,6,7,8,11,12,13,14,16,17,18,4,19}
    for _,slot in ipairs(slots) do
        local id
        if live then id=read(GetInventoryItemID,"player",slot)
        elseif gear then id=gear[slot] end
        if id then
            local step=math.floor(w/19)
            self:item(x+n*step,y,step-4,links and links[slot] or id,slot,live)
            n=n+1
        end
    end
    if n==0 then self:label(x,y,w,30,"No equipment recorded",13,"sub") end
end

-- A solid fill with no implicit rounding, insets or inherited layout.
function UI:rect(x,y,w,h,tint,layer,opacity)
    local t=self:art("Strip",x,y,w,h,tint or "white",layer or -5,opacity)
    t:SetTexCoord(.25,.75,.25,.75)
    return t
end
