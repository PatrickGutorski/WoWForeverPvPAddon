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

function P.checkBuffs(m)
    if not P.cfg.buffReminder or m.buffChecked or not m.waiting or m.estimatedStart
        or not m.startsAt or m.startsAt-time()~=10 or m.engaged or m.ended then return end
    m.buffChecked=true
    local text=report()
    if text then read(C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage,text,"INSTANCE_CHAT") end
end
