local _,P=...
local read=P.read

-- Localized spell names match all ranks. Group and single-target versions
-- grant the same coverage, including normal and greater blessings.
local spells={
    {"Fortitude",1243,"Power Word: Fortitude",21562,"Prayer of Fortitude"},
    {"Mark",1126,"Mark of the Wild",21849,"Gift of the Wild"},
    {"Intellect",1459,"Arcane Intellect",23028,"Arcane Brilliance"},
}
local blessings={
    {"Might",19740,25782},{"Wisdom",19742,25894},{"Kings",20217,25898},
    {"Sanctuary",20911,25899},{"Light",19977,25890},{"Salvation",1038,25895},
}
local function spellKeys()
    local keys={}
    local function add(key,id,name)
        keys[id],keys[name]=key,key
        local localized=read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,id)
        if localized and localized~="" then keys[localized]=key end
    end
    for _,s in ipairs(spells) do
        add(s[1],s[2],s[3])
        add(s[1],s[4],s[5])
    end
    for _,s in ipairs(blessings) do
        add(s[1],s[2],"Blessing of "..s[1])
        add(s[1],s[3],"Greater Blessing of "..s[1])
    end
    return keys
end

-- Never interpret an inaccessible aura list as a player missing every buff.
local function coverage(unit,keys)
    local buffs={}
    for i=1,80 do
        local name,id
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local aura=C_UnitAuras.GetAuraDataByIndex(unit,i,"HELPFUL")
            if not aura then return buffs end
            name,id=aura.name,aura.spellId
        elseif UnitBuff then
            name=UnitBuff(unit,i)
            if not name then return buffs end
        else return end
        if issecretvalue and (issecretvalue(name) or issecretvalue(id)) then return end
        if not name and not id then return end
        local key=keys[id] or keys[name]
        if key then buffs[key]=true end
    end
end

local function report()
    local raid=read(IsInRaid)
    local count=read(raid and GetNumGroupMembers or GetNumSubgroupMembers) or 0
    if count<(raid and 2 or 1) then return end
    local members,classes={},{}
    for i=raid and 1 or 0,math.min(count,raid and 40 or 4) do
        local unit=i==0 and "player" or (raid and "raid" or "party")..i
        local _,class=read(UnitClass,unit)
        if class and read(UnitIsConnected,unit) and read(UnitIsVisible,unit)
            and not read(UnitIsDeadOrGhost,unit) then
            members[unit]=class
            classes[class]=(classes[class] or 0)+1
        end
    end
    local required=math.min(2,classes.PALADIN or 0)
    if not (classes.PRIEST or classes.DRUID or classes.MAGE or required>0) then return end
    local keys=spellKeys()
    local stam,mark,int,bless=0,0,0,0
    for unit,class in pairs(members) do
        local ok,b=pcall(coverage,unit,keys)
        if ok and b then
            if classes.PRIEST and not b.Fortitude then stam=stam+1 end
            if classes.DRUID and not b.Mark then mark=mark+1 end
            if classes.MAGE and class~="WARRIOR" and class~="ROGUE" and not b.Intellect then int=int+1 end
            if required>0 then
                local have=0
                for _,s in ipairs(blessings) do if b[s[1]] then have=have+1 end end
                if have<required then bless=bless+1 end
            end
        end
    end
    local missing={}
    local function add(name,n)
        if n>0 then missing[#missing+1]=name.." ("..n..")" end
    end
    add("Fortitude",stam)
    add("Mark of the Wild",mark)
    add("Arcane Intellect",int)
    add(required==2 and "Blessings - need 2 different" or "Blessing",bless)
    if #missing>0 then return "Missing buffs (players): "..table.concat(missing,", ") end
end

-- Use the same GUID ordering on every client, independent of raid order
-- and realm names. Never persist other players' bids in match history.
local prefix="FPvPBuff1"
local registered,match,peers,round
local function success(result,kind)
    local codes=Enum and Enum[kind]
    return result==true or result==(codes and codes.Success or 0)
end

local function remaining(m)
    if m and m.waiting and m.startsAt and not m.estimatedStart and not m.engaged
        and not m.ended and not m.buffChecked then return m.startsAt-time() end
end

function P.buffMessage(m,tag,message,channel)
    if tag~=prefix or channel~="INSTANCE_CHAT" or type(message)~="string" then return end
    local left=remaining(m)
    if not left or left>24 or left<10 or m~=match then return end
    local action,id=message:match("^([+-])([%w%-]+)$")
    if id and id~=P.guid then peers[id]=action=="+" or nil end
end

local function announce(action)
    local result=read(C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage,
        prefix,action..P.guid,"INSTANCE_CHAT")
    return success(result,"SendAddonMessageResult")
end

local function anotherSenderHasPriority()
    local raid=read(IsInRaid)
    local count=read(raid and GetNumGroupMembers or GetNumSubgroupMembers) or 0
    for i=1,math.min(count,raid and 40 or 4) do
        local unit=(raid and "raid" or "party")..i
        local id=read(UnitGUID,unit)
        if id and peers[id] and id<P.guid and read(UnitIsConnected,unit) then return true end
    end
    return false
end

function P.checkBuffs(m)
    local left=remaining(m)
    if not left or left<10 or not P.guid then return end
    if left>24 then match=nil; return end
    if match~=m then match,peers,round=m,{},nil end
    if not P.cfg.buffReminder then
        if round then announce("-"); round=nil end
        return
    end
    if not registered then
        local result=read(C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix,prefix)
        registered=success(result,"RegisterAddonMessagePrefixResult")
        if not registered then return end
    end
    -- Repeat the bid for late arrivals. Close entry before the second
    -- broadcast so every candidate has time to hear the other candidates.
    if left>20 then return end
    if left>=15 and not round then
        if announce("+") then round=1 end
    elseif left>=12 and left<15 and round==1 then
        if announce("+") then round=2 end
    elseif left>=11 and left<=12 and round==2 then
        -- A final notice from the likely sender covers missed earlier bids.
        round=3
        if not anotherSenderHasPriority() then announce("+") end
    end
    if left~=10 then return end
    m.buffChecked=true
    if not round or round<2 or anotherSenderHasPriority() then return end
    local text=report()
    if text then read(C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage,text,"INSTANCE_CHAT") end
end
