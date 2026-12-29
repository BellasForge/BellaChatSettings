-- Configures only persistent chat tabs. No message history, private targets,
-- protected combat functions, channel joins or leaves.
local ADDON, Q = ...
local function say(s) print("|cffb0e3d2BellaChatSettings:|r "..s) end
Q.say=say
local function public(v)
    return not issecretvalue or not issecretvalue(v)
end
local function stringValue(v)
    return public(v) and type(v)=="string"
end
local function numberValue(v)
    return public(v) and type(v)=="number" and v==v
end
local function isOn(v) return public(v) and v~=nil and v~=false and v~=0 end
local function clone(v,seen)
    if not public(v) then return nil end
    if type(v)~="table" then
        if type(v)=="function" or type(v)=="userdata" or type(v)=="thread" then return nil end
        return v
    end
    seen=seen or {}
    if seen[v] then return seen[v] end
    local t={}; seen[v]=t
    for k,x in pairs(v) do
        local key=clone(k,seen)
        if key~=nil then t[key]=clone(x,seen) end
    end
    return t
end
Q.clone=clone
local function rgbHex(h)
    return {math.floor(h/65536)/255,math.floor(h/256)%256/255,h%256/255}
end
local function validRGB(c)
    return type(c)=="table" and numberValue(c[1]) and numberValue(c[2]) and numberValue(c[3])
        and c[1]>=0 and c[1]<=1 and c[2]>=0 and c[2]<=1 and c[3]>=0 and c[3]<=1
end
local function readColor(info)
    if type(info)~="table" then return nil end
    local c={info.r,info.g,info.b}
    if validRGB(c) then return c end
end
local function keys(t)
    local out={}
    for k in pairs(t or {}) do if stringValue(k) then out[#out+1]=k end end
    table.sort(out); return out
end
Q.keys=keys
local function asSet(t)
    local s={}
    for _,v in pairs(t or {}) do if stringValue(v) then s[v]=true end end
    return s
end
local function windowInfo(id)
    if FCF_GetChatWindowInfo then return FCF_GetChatWindowInfo(id) end
    return GetChatWindowInfo(id)
end
local function maxTabs()
    return (Constants and Constants.ChatFrameConstants and Constants.ChatFrameConstants.MaxChatWindows)
        or NUM_CHAT_WINDOWS or 10
end
local function frameOf(id) return _G["ChatFrame"..id] end
Q.frameOf=frameOf
local function tabs()
    local out={}
    for id=1,maxTabs() do
        local frame=frameOf(id)
        if frame and not frame.isTemporary and frame.chatType~="WHISPER" and frame.chatType~="BN_WHISPER" then
            local name,size,r,g,b,a,shown,locked,docked=windowInfo(id)
            if stringValue(name) and name~="" and (id==1 or id==2 or isOn(shown) or isOn(docked)) then
                local color={r,g,b}
                out[#out+1]={id=id,name=name,role=id==1 and "general" or id==2 and "combat" or "custom",
                    color=validRGB(color) and color or nil,
                    alpha=numberValue(a) and a>=0 and a<=1 and a or nil,
                    size=numberValue(size) and size>0 and size or nil,
                    frame=frame}
            end
        end
    end
    return out
end
Q.tabs=tabs
local function findTab(id)
    for _,tab in ipairs(tabs()) do if tab.id==id then return tab end end
end
Q.findTab=findTab
local function frameCall(frame,method,legacy,...)
    if frame[method] then return frame[method](frame,...) end
    if _G[legacy] then return _G[legacy](frame,...) end
    error("Chat function unavailable: "..method)
end
local function groupsOf(tab)
    local frame=tab.frame
    if type(frame.messageTypeList)=="table" then return asSet(frame.messageTypeList) end
    if GetChatWindowMessages then return asSet({GetChatWindowMessages(tab.id)}) end
    return nil
end
Q.groupsOf=groupsOf
local function channelsOf(tab)
    local frame=tab.frame
    if type(frame.channelList)=="table" then return asSet(frame.channelList) end
    if GetChatWindowChannels then
        local raw={GetChatWindowChannels(tab.id)}
        local t={}; for i=1,#raw,2 do if stringValue(raw[i]) then t[raw[i]]=true end end
        return t
    end
    return nil
end
Q.channelsOf=channelsOf
local function normalize(name)
    -- Use the channel name, never a character-local channel number.
    return string.lower(name)
end
local function zoneName(name)
    -- Native zone channels vary with zone / city. Only known system channels
    -- are normalized; custom names containing a dash stay exact.
    local first=name:match("^(.-)%s+%-%s+")
    if first then
        local low=first:lower():gsub("[%s%p]","")
        if low=="general" or low=="trade" or low=="localdefense" or
            low=="worlddefense" or low=="lookingforgroup" or
            low=="tradelocal" or low=="services" or low=="tradeservices" then return low end
    end
    local low=name:lower():gsub("[%s%p]","")
    if low=="general" or low=="trade" or low=="localdefense" or
        low=="worlddefense" or low=="lookingforgroup" or low=="tradelocal" or
        low=="services" or low=="tradeservices" then return low end
end
local function lookupName(set,name)
    if not set then return nil end
    if set[name]~=nil then return set[name] end
    for k,v in pairs(set) do if stringValue(k) and normalize(k)==normalize(name) then return v end end
    local z=zoneName(name)
    if z then
        -- Trade (Services) and Services are two client spellings.
        for k,v in pairs(set) do
            if stringValue(k) then
                local other=zoneName(k)
                if other==z or (z=="tradeservices" and other=="services") or (z=="services" and other=="tradeservices") then return v end
            end
        end
    end
end
local function joinedChannels()
    local out={}
    if not GetChannelList then return out end
    local function collect(...)
        for i=1,select("#",...),3 do
            local id,name,disabled=select(i,...)
            if numberValue(id) and id>0 and stringValue(name) then
                out[#out+1]={id=id,name=name,disabled=isOn(disabled)}
            end
        end
    end
    collect(GetChannelList())
    return out
end
Q.joinedChannels=joinedChannels
local function hasChannel(tab,name)
    return lookupName(channelsOf(tab),name)~=nil
end
Q.hasChannel=hasChannel
-- Regular chat-message registrations are supported by every persistent
-- chat frame, including ChatFrame2. Never change actual combat-engine
-- event registrations or its filter tables.
local function canEditGroup(tab,group)
    local events=ChatTypeGroup and ChatTypeGroup[group]
    if type(events)~="table" then return false end
    for _,event in pairs(events) do
        if stringValue(event) and event:match("^COMBAT_LOG") then return false end
    end
    return true
end
Q.canEditGroup=canEditGroup
local function setGroup(tab,group,on)
    if not canEditGroup(tab,group) then return end
    local current=groupsOf(tab)
    if not current or (not not current[group])==on then return end
    if on then frameCall(tab.frame,"AddMessageGroup","ChatFrame_AddMessageGroup",group)
    else frameCall(tab.frame,"RemoveMessageGroup","ChatFrame_RemoveMessageGroup",group) end
end
Q.setGroup=setGroup
local function setChannel(tab,name,on)
    local current=channelsOf(tab)
    if not current then return end
    local actual
    for k in pairs(current) do
        if normalize(k)==normalize(name) or (zoneName(k) and zoneName(k)==zoneName(name)) then actual=k; break end
    end
    if on and not actual then frameCall(tab.frame,"AddChannel","ChatFrame_AddChannel",name)
    elseif not on and actual then frameCall(tab.frame,"RemoveChannel","ChatFrame_RemoveChannel",actual) end
end
Q.setChannel=setChannel
function Q.setBackground(tab,color)
    if validRGB(color) and FCF_SetWindowColor then FCF_SetWindowColor(tab.frame,color[1],color[2],color[3]) end
end
-- The native setter updates both the saved per-tab opacity and oldAlpha.
-- A queued UI fade can otherwise overwrite a slider drag's visual result.
-- Cancel only fades on this tab's existing cosmetic textures, then set
-- their alpha directly after the native persistence call. Do not switch
-- or show hidden chat frames: showing Combat Log triggers protected
-- Blizzard combat processing via its native OnShow script.
local function opacityTextures(frame)
    local objects,seen={},{}
    local function add(o)
        if o and o.SetAlpha and not seen[o] then
            seen[o]=true;objects[#objects+1]=o
        end
    end
    local name=frame.GetName and frame:GetName()
    if stringValue(name) then
        for _,suffix in pairs(CHAT_FRAME_TEXTURES or {}) do
            if stringValue(suffix) then add(_G[name..suffix]) end
        end
        add(_G[name.."Background"])
    end
    add(frame.Background)
    return objects
end
function Q.setOpacity(tab,a)
    if not numberValue(a) or a<0 or a>1 then return end
    local frame=tab.frame
    local textures=opacityTextures(frame)
    for _,o in ipairs(textures) do
        if UIFrameFadeRemoveFrame then UIFrameFadeRemoveFrame(o) end
    end
    if FCF_SetWindowAlpha then
        FCF_SetWindowAlpha(frame,a) -- native persistent opacity + oldAlpha
    elseif SetChatWindowAlpha then
        SetChatWindowAlpha(tab.id,a)
        frame.oldAlpha=a
    else
        error("Chat background opacity is unavailable on this client.")
    end
    for _,o in ipairs(textures) do o:SetAlpha(a) end
end
function Q.setMessageColor(key,color)
    if ChangeChatColor and ((ChatTypeInfo and ChatTypeInfo[key]) or (ChatAdditionalColors and ChatAdditionalColors[key])) and validRGB(color) then
        ChangeChatColor(key,color[1],color[2],color[3])
    end
end
Q.readColor=readColor
function Q.readMessageColor(key)
    return readColor((ChatTypeInfo and ChatTypeInfo[key]) or (ChatAdditionalColors and ChatAdditionalColors[key]))
end
function Q.setGroupColor(group,key,color)
    Q.setMessageColor(key,color)
    for _,event in pairs(ChatTypeGroup and ChatTypeGroup[group] or {}) do
        if stringValue(event) then Q.setMessageColor(event:gsub("^CHAT_MSG_",""),color) end
    end
end
local function createTab(name)
    if not stringValue(name) then error("Enter a tab name.") end
    name=name:match("^%s*(.-)%s*$")
    if name=="" then error("Enter a tab name.") end
    if #name>48 then error("Choose a shorter tab name.") end
    for _,tab in ipairs(tabs()) do
        if normalize(tab.name)==normalize(name) then error("A tab with that name already exists.") end
    end
    if not FCF_OpenNewWindow then error("Creating tabs is unavailable on this client.") end
    local frame,id=FCF_OpenNewWindow(name,true)
    if not frame then error("No free chat tab. Close an unused tab manually first.") end
    return id or (frame.GetID and frame:GetID())
end
Q.createTab=createTab
local generalGroups = {
    "SAY","EMOTE","YELL","GUILD","OFFICER","GUILD_DISCORD",
    "GUILD_ACHIEVEMENT","ACHIEVEMENT","WHISPER","BN_WHISPER",
    "PARTY","PARTY_LEADER","RAID","RAID_LEADER","RAID_WARNING",
    "INSTANCE_CHAT","INSTANCE_CHAT_LEADER","CURRENCY","MONEY",
    "BG_HORDE","BG_ALLIANCE","BG_NEUTRAL","SYSTEM","ERRORS","IGNORED",
    "CHANNEL","TARGETICONS","BN_INLINE_TOAST_ALERT","PING","COLLECTED_APPEARANCE",
    "MONSTER_SAY","MONSTER_EMOTE","MONSTER_YELL","MONSTER_WHISPER",
    "MONSTER_BOSS_EMOTE","MONSTER_BOSS_WHISPER"
}
local infoGroups = {"COMBAT_XP_GAIN","COMBAT_HONOR_GAIN",
    "COMBAT_FACTION_CHANGE","SKILL","LOOT","PET_INFO","COMBAT_MISC_INFO","CHANNEL"}
local colors = {
    OFFICER=0x62DB9E, GUILD_DISCORD=0x68C5AF, GUILD_ACHIEVEMENT=0xB7F46D,
    DISCORD_PLAYER_NAME=0xB0E3D2, PARTY_LEADER=0x72B7FF,
    RAID_LEADER=0xFFAA33, INSTANCE_CHAT_LEADER=0xFFD18C,
    TRADESKILLS=0xB38A6D, OPENING=0xA3E5D5,
    PET_INFO=0x89BDB2, COMBAT_MISC_INFO=0x9DA9BF
}
local channelColors = {
    trade=0xE6B85C, services=0xC4C55B, tradeservices=0xC4C55B,
    tradelocal=0xFFCAA8, localdefense=0xFF7777, ooc=0xC4CAD6
}

local function legacyProfile(old)
    if type(old)~="table" or not numberValue(old.alpha) or old.alpha<0 or old.alpha>1 then return nil end
    local joined={General=true,Trade=true,LocalDefense=true,Services=true,TradeLocal=true,OOC=true}
    local messageColors={}
    for k,h in pairs(colors) do messageColors[k]=rgbHex(h) end
    local cc={}
    for k,h in pairs(channelColors) do cc[k]=rgbHex(h) end
    return {schema=3,legacy=true,tabs={
        {role="general",name=GENERAL or "General",groups=asSet(generalGroups),channels=clone(joined),color={0,0,0},alpha=old.alpha},
        {role="combat",name=COMBAT_LOG or "Combat Log",color={0,0,0},alpha=old.alpha},
        {role="custom",name="Info",groups=asSet(infoGroups),channels={},color={0,0,0},alpha=old.alpha},
        },joined=joined,messageColors=messageColors,channelColors=cc,
        combat=clone(old.combat),combatVersion=old.combatVersion}
end
function Q.migrate()
    if type(BellaChatSettingsDB)=="table" and BellaChatSettingsDB.schema==3 and type(BellaChatSettingsDB.tabs)=="table" then
        return false
    end
    local old=BellaChatSettingsDB or BellaChatSetupDB
    local migrated=legacyProfile(old)
    if migrated then BellaChatSettingsDB=migrated; return true end
    return false
end
function Q.hasProfile()
    return type(BellaChatSettingsDB)=="table" and BellaChatSettingsDB.schema==3
        and type(BellaChatSettingsDB.tabs)=="table" and #BellaChatSettingsDB.tabs>0
end
local function capture()
    local data={schema=3,tabs={},joined={},messageColors={},channelColors={},classColors={},channelClassColors={}}
    for _,tab in ipairs(tabs()) do
        local record={role=tab.role,name=tab.name,color=clone(tab.color),alpha=tab.alpha,size=tab.size}
        local groups=groupsOf(tab)
        if groups then
            if tab.role=="combat" then
                for group in pairs(groups) do
                    if ChatTypeGroup and ChatTypeGroup[group] and not canEditGroup(tab,group) then
                        groups[group]=nil
                    end
                end
            end
            record.groups=groups
        end
        record.channels=channelsOf(tab)
        data.tabs[#data.tabs+1]=record
    end
    if #data.tabs==0 then error("No persistent chat tabs were readable. Existing profile kept.") end
    for k,v in pairs(ChatTypeInfo or {}) do
        if stringValue(k) and not k:match("^CHANNEL%d+$") then
            local color=readColor(v)
            if color then data.messageColors[k]=color end
            if type(v)=="table" and type(v.colorNameByClass)=="boolean" then data.classColors[k]=v.colorNameByClass end
        end
    end
    for k,v in pairs(ChatAdditionalColors or {}) do
        if stringValue(k) then
            local color=readColor(v)
            if color then data.messageColors[k]=color end
        end
    end
    for _,ch in ipairs(joinedChannels()) do
        data.joined[ch.name]=true
        local info=ChatTypeInfo and ChatTypeInfo["CHANNEL"..ch.id]
        local color=readColor(info)
        if color then data.channelColors[ch.name]=color end
        if type(info)=="table" and type(info.colorNameByClass)=="boolean" then data.channelClassColors[ch.name]=info.colorNameByClass end
    end
    -- Preserve an older Bella profile's combat snapshot for compatibility
    -- only. It is inert: native combat filter state is never read or
    -- applied by this version, and saving creates no new snapshot.
    if Q.hasProfile() and BellaChatSettingsDB.combat then
        data.combat=clone(BellaChatSettingsDB.combat); data.combatVersion=BellaChatSettingsDB.combatVersion
    end
    return data
end
Q.capture=capture
function Q.save()
    local data=capture()
    BellaChatSettingsDB=data -- replace only after a complete snapshot succeeds
    say("Saved "..#data.tabs.." chat tabs. Log out or reload before switching characters.")
    return #data.tabs
end
local function chooseTab(record,used)
    for _,tab in ipairs(tabs()) do
        if not used[tab.id] and ((record.role=="general" and tab.role=="general") or
            (record.role=="combat" and tab.role=="combat") or
            (record.role=="custom" and tab.role=="custom" and normalize(record.name)==normalize(tab.name))) then return tab end
    end
    if record.role=="custom" and FCF_OpenNewWindow then
        local f,id=FCF_OpenNewWindow(record.name,true)
        if f then return findTab(id or (f.GetID and f:GetID())) end
    end
end
local function applyGroups(tab,desired)
    local current=groupsOf(tab)
    if not desired or not current then return end
    for group in pairs(current) do if not desired[group] and ChatTypeGroup and ChatTypeGroup[group] then setGroup(tab,group,false) end end
    for group,on in pairs(desired) do if on then setGroup(tab,group,true) end end
end
local function applyChannels(tab,record,data,joined)
    if not record.channels then return end
    for _,ch in ipairs(joined) do
        if not ch.disabled then
            local desired=lookupName(record.channels,ch.name)
            if desired then setChannel(tab,ch.name,true)
            elseif lookupName(data.joined,ch.name) then setChannel(tab,ch.name,false) end
            -- Unrelated alt-only channels remain untouched.
        end
    end
end
function Q.apply()
    Q.migrate()
    if not Q.hasProfile() then error("Save Settings on your main character first.") end
    local data=BellaChatSettingsDB
    local used,skipped,applied={},0,0
    local joined=joinedChannels()
    for _,record in ipairs(data.tabs) do
        local tab=chooseTab(record,used)
        if tab then
            used[tab.id]=true
            if tab.role~="custom" and record.name and tab.name~=record.name and FCF_SetWindowName then
                FCF_SetWindowName(tab.frame,record.name)
            end
            Q.setBackground(tab,record.color)
            Q.setOpacity(tab,record.alpha)
            if numberValue(record.size) and FCF_SetChatWindowFontSize then
                FCF_SetChatWindowFontSize(nil,tab.frame,record.size)
            end
            applyGroups(tab,record.groups)
            applyChannels(tab,record,data,joined)
            applied=applied+1
        else
            skipped=skipped+1
            say("No available matching or free tab for "..tostring(record.name)..".")
        end
    end
    for k,color in pairs(data.messageColors or {}) do Q.setMessageColor(k,color) end
    if SetChatColorNameByClass then
        for k,v in pairs(data.classColors or {}) do
            if ChatTypeInfo and ChatTypeInfo[k] and type(v)=="boolean" then SetChatColorNameByClass(k,v) end
        end
    end
    for _,ch in ipairs(joined) do
        local color=lookupName(data.channelColors,ch.name)
        if color then Q.setMessageColor("CHANNEL"..ch.id,color) end
        local class=lookupName(data.channelClassColors,ch.name)
        if SetChatColorNameByClass and type(class)=="boolean" then SetChatColorNameByClass("CHANNEL"..ch.id,class) end
    end
    say("Applied "..applied.." chat tabs. Unmatched alt tabs were kept."..(skipped>0 and " "..skipped.." tab(s) could not be created." or ""))
    return applied,skipped
end
function Q.colorPicker(color,onChange,onCancel)
    if not validRGB(color) or not ColorPickerFrame or not ColorPickerFrame.SetupColorPickerAndShow then
        error("The native color picker is unavailable.")
    end
    local orig=clone(color)
    ColorPickerFrame:SetupColorPickerAndShow({
        r=color[1],g=color[2],b=color[3],hasOpacity=false,
        swatchFunc=function()
            if InCombatLockdown and InCombatLockdown() then return end
            local r,g,b=ColorPickerFrame:GetColorRGB()
            onChange({r,g,b})
        end,
        cancelFunc=function()
            if not InCombatLockdown or not InCombatLockdown() then (onCancel or onChange)(orig) end
        end,
    })
end
function Q.guard(fn,...)
    if InCombatLockdown and InCombatLockdown() then say("Run this outside combat."); return false,"In combat" end
    local ok,a,b,c=pcall(fn,...)
    if not ok then say("Stopped: "..tostring(a)); return false,a end
    return true,a,b,c
end
