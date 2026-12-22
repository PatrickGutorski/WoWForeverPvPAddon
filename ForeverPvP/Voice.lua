local addon,P=...
local queue,busy={},false

local soundHandle
function P.announcementsMuted()
    return P.cfg.announcementsMuted or P.cfg.voiceVolume==0 or not (P.cfg.playerVoice or P.cfg.gameVoice)
end

function P.toggleAnnouncementAudio()
    if P.announcementsMuted() then
        P.cfg.announcementsMuted=false
        if P.cfg.voiceVolume==0 then P.cfg.voiceVolume=100 end
        if not (P.cfg.playerVoice or P.cfg.gameVoice) then
            P.cfg.playerVoice,P.cfg.gameVoice,P.cfg.pingOnly=true,true,true
        end
    else
        P.cfg.announcementsMuted=true
        queue={}
        if soundHandle and StopSound then StopSound(soundHandle) end
        soundHandle=nil
    end
end

local function playAlert(path)
    local _,handle=PlaySoundFile(path,"SFX")
    soundHandle=handle
end

local function voice()
    return P.cfg.femaleVoice and "Female" or "Male"
end

local function clipPath(selected,word)
    local level=P.cfg.voiceVolume or 100
    local folder="Interface\\AddOns\\"..addon.."\\Media\\Voices\\"
    local file=selected.."\\"..word:lower():gsub("[^a-z0-9]","")
    if word=="Ping" then file="ping" end
    if level==100 then return folder..file..".wav" end
    return folder..level.."\\"..file..".ogg"
end

function P.lineMuted(scene,name,action)
    local muted=P.cfg.mutedVoiceLines
    return muted and muted[scene.."|"..name.."|"..action]
end

local function playNext()
    local call=queue[1]
    if not call then busy=false; return end
    if P.cfg.pingOnly or P.cfg.voiceVolume==0 or P.lineMuted(call.scene,call.name,call.action)
        or call.match~=(P.preview or P.d.live) or call.match.result or not P.cfg[call.category]
        or (call.index==1 and time()-call.at>=10) then
        table.remove(queue,1)
        return playNext()
    end
    local word=call.words[call.index]
    local duration=P.voiceClips[call.voice][word]
    if not duration then table.remove(queue,1); return playNext() end
    playAlert(clipPath(call.voice,word))
    call.index=call.index+1
    if call.index>#call.words then table.remove(queue,1) end
    busy=true
    C_Timer.After(duration+.04,playNext)
end

local function enqueue(m,category,name,action,words)
    if not P.cfg[category] or not PlaySoundFile or not C_Timer or not C_Timer.After or #queue>=8 then return end
    if P.announcementsMuted() then return end
    local selected=voice()
    local scene=P.objectives.scene(m.map)
    if scene and P.lineMuted(scene,name,action) then return end
    if P.cfg.pingOnly then
        if m==(P.preview or P.d.live) and not m.result then
            playAlert(clipPath(selected,"Ping"))
        end
        return
    end
    -- Prefer a single recording so the speaker can carry intonation across the call.
    local phrase=table.concat(words," ")
    if P.voiceClips[selected][phrase] then
        words={phrase}
    end
    queue[#queue+1]={scene=scene,name=name,action=action,match=m,category=category,words=words,index=1,at=time(),voice=selected}
    if not busy then playNext() end
end

function P.speakCall(m,category,...)
    local words={...}
    local name=words[1]
    local action=words[#words]
    if action=="Defenders" and #words==3 and tonumber(words[2]) and tonumber(words[2])<=5 then
        action=words[2].." defenders"
    elseif action=="Defenders" and words[2]=="5" and words[3]=="or more" then
        action="5+ defenders"
    end
    enqueue(m,category,name,action,words)
end

local routes={Mid="Midfield",Ramp="Ramp",GY="Graveyard",Tun="Tunnel",FR="Flag room",Roof="Roof"}
P.routeLines={"Midfield","Ramp","Graveyard","Tunnel","Flag room","Roof"}
local function routeWords(tag)
    -- Wheel calls have complete recordings. Compose other recognized chat variants.
    if P.voiceClips[voice()][tag] then return {tag} end
    local words={}
    for token in tag:gmatch("%S+") do words[#words+1]=routes[token] or token end
    return words
end

local function audioSetting(key)
    local get=C_CVar and C_CVar.GetCVar or GetCVar
    return get and tonumber(get(key))
end

local previewID,previewHandle=0,nil
local function previewWords(words)
    previewID=previewID+1
    local id=previewID
    if P.cfg.pingOnly then words={"Ping"} end
    if previewHandle and StopSound then StopSound(previewHandle) end
    previewHandle=nil
    if audioSetting("Sound_EnableAllSound")==0 then
        print("Forever PvP • Game sound is disabled. Enable Sound in WoW's Audio options, then play the sample again.")
        return
    end
    if audioSetting("Sound_EnableSFX")==0 then
        print("Forever PvP • Enable Sound Effects in WoW's Audio options, then play the sample again.")
        return
    end
    if audioSetting("Sound_MasterVolume")==0 or audioSetting("Sound_SFXVolume")==0 then
        print("Forever PvP • Raise Master Volume and Sound Effects volume in WoW's Audio options.")
        return
    end
    if P.cfg.voiceVolume==0 then
        print("Forever PvP • Raise Announcement volume to hear the sample.")
        return
    end
    local selected=voice()
    local phrase=table.concat(words," ")
    if P.voiceClips[selected][phrase] then words={phrase} end
    local function play(index)
        if id~=previewID or P.cfg.voiceVolume==0 or (P.cfg.pingOnly and words[1]~="Ping") then return end
        local word=words[index]
        local ok,handle
        if PlaySoundFile then ok,handle=PlaySoundFile(clipPath(selected,word),"SFX") end
        if not ok then
            print("Forever PvP • WoW did not confirm sample playback. Check your audio output and restart the client if the voice files were just installed.")
            return
        end
        previewHandle=handle
        if word=="Ping" then return end
        C_Timer.After(P.voiceClips[selected][word]+.04,function()
            if id~=previewID then return end
            previewHandle=nil
            if index<#words then play(index+1) end
        end)
    end
    play(1)
end

function P.playVoiceSample()
    previewWords({"Sample"})
end

function P.previewVoiceLine(name,line)
    if line and (name=="Alliance flag" or name=="Horde flag") then
        local enemy=(name=="Alliance flag")==(P.team==1)
        local carrier=enemy and "EFC" or "FC"
        local home=enemy and "our" or "their"
        local away=enemy and "their" or "our"
        local examples={Midfield="Mid",Ramp="up "..away.." Ramp",Graveyard="out "..home.." GY",
            Tunnel="out "..home.." Tun",["Flag room"]=away.." FR",Roof=away.." Roof"}
        if examples[line] then return previewWords(routeWords(carrier.." "..examples[line])) end
    end
    if name=="Flags reset" then return previewWords({name}) end
    local count=line:match("^(%d+) defenders$")
    if count then return previewWords({name,count,"Defenders"}) end
    if line=="5+ defenders" then return previewWords({name,"5","or more","Defenders"}) end
    if line=="Defenders" then return previewWords({name,"6","Defenders"}) end
    if line=="Incoming" then return previewWords({name,"11","Incoming"}) end
    previewWords({name,line})
end

function P.speakPlayer(m,name,tag)
    if not P.cfg.playerVoice then return end
    local count=tag:match("^(%d+%+?) incoming$") or tag:match("^ATK (%d+%+?)$")
    if count then
        local n=tonumber(count:match("%d+"))
        if count=="5+" and tag:match("incoming$") then
            return P.speakCall(m,"playerVoice",name,"five plus incoming")
        end
        if n>=1 and n<=10 and tag==count.." incoming" and not count:find("+",1,true) then
            return P.speakCall(m,"playerVoice",name,tostring(n).." incoming")
        end
        local words={name}
        if n>19 and n%10~=0 then words[#words+1]=tostring(n-n%10); n=n%10 end
        words[#words+1]=tostring(n)
        if count:find("+",1,true) then words[#words+1]="or more" end
        words[#words+1]=tag:match("^ATK") and "Defenders" or "Incoming"
        P.speakCall(m,"playerVoice",unpack(words))
    else
        local lane=tag:match("^E?FC ") and tag:match("(%a+)$")
        if routes[lane] then
            return enqueue(m,"playerVoice",name,routes[lane],routeWords(tag))
        end
        P.speakCall(m,"playerVoice",name,tag)
    end
end
