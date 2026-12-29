local root="BellaChatSettings"
local canceled={}
local function makeChat(id,name,color,alpha,groups,channels)
    local f={id=id,name=name,color=color,alpha=alpha,size=14,messageTypeList=groups or {},channelList=channels or {},shown=true}
    function f:GetID() return self.id end
    function f:GetName() return "ChatFrame"..self.id end
    local function texture()
        return {alpha=alpha,pendingFade=true,SetAlpha=function(self,a) self.alpha=a end}
    end
    f.Background=texture()
    _G["ChatFrame"..id.."Background"]=f.Background
    _G["ChatFrame"..id.."TopTexture"]=texture()
    function f:AddMessageGroup(k) table.insert(self.messageTypeList,k) end
    function f:RemoveMessageGroup(k) for i=#self.messageTypeList,1,-1 do if self.messageTypeList[i]==k then table.remove(self.messageTypeList,i) end end end
    function f:AddChannel(k) table.insert(self.channelList,k) end
    function f:RemoveChannel(k) for i=#self.channelList,1,-1 do if self.channelList[i]==k then table.remove(self.channelList,i) end end end
    _G["ChatFrame"..id]=f
    return f
end
NUM_CHAT_WINDOWS=10
function FCF_GetChatWindowInfo(id)
    local f=_G["ChatFrame"..id]
    if not f then return "",12,0,0,0,0,false end
    return f.name,f.size,table.unpack({f.color[1],f.color[2],f.color[3],f.alpha,f.shown,false,true})
end
-- Lua only expands final return; explicit values for WoW mock:
function FCF_GetChatWindowInfo(id)
    local f=_G["ChatFrame"..id]
    if not f then return "",12,0,0,0,0,false end
    return f.name,f.size,f.color[1],f.color[2],f.color[3],f.alpha,f.shown,false,true
end
local created=0
function FCF_OpenNewWindow(name,blank)
    assert(blank==true)
    for i=3,NUM_CHAT_WINDOWS do
        if not _G["ChatFrame"..i] then
            created=created+1
            return makeChat(i,name,{0,0,0},.25),i
        end
    end
end
function FCF_SetWindowColor(f,r,g,b) f.color={r,g,b} end
CHAT_FRAME_TEXTURES={"Background","TopTexture"}
function UIFrameFadeRemoveFrame(o) canceled[o]=(canceled[o] or 0)+1;o.pendingFade=false end
function FCF_SetWindowAlpha(f,a)
    for _,suffix in ipairs(CHAT_FRAME_TEXTURES) do
        _G[f:GetName()..suffix]:SetAlpha(a)
    end
    f.alpha=a;f.oldAlpha=a
end
function FCF_SetWindowName(f,name) f.name=name end
function FCF_SetChatWindowFontSize(_,f,size) f.size=size end
local channels={1,"General - Elwynn Forest",false,2,"Trades",false,3,"Custom main",false}
function GetChannelList() return table.unpack(channels) end
ChatTypeGroup={SAY={"CHAT_MSG_SAY"},EMOTE={},GUILD={},LOOT={},MONEY={},CHANNEL={},WHISPER={},RAID={},PARTY={},SYSTEM={},COMBAT_ENGINE={"COMBAT_LOG_EVENT"}}
ChatTypeInfo={SAY={r=.9,g=.8,b=.7},EMOTE={r=.2,g=.3,b=.4},GUILD={r=.1,g=.6,b=.2},
    CHANNEL1={r=.1,g=.2,b=.3},CHANNEL2={r=.3,g=.4,b=.5},CHANNEL3={r=.7,g=.8,b=.9},CHANNEL4={r=.4,g=.5,b=.6}}
function ChangeChatColor(k,r,g,b) ChatTypeInfo[k]={r=r,g=g,b=b} end
function ResetChatColors() error("must not reset all colors") end
function UnitName() error("must not capture character name") end
function issecretvalue() return false end
local combat=false
function InCombatLockdown() return combat end
-- Forbidden global reads/writes are errors: even a read is disallowed.
local forbidden={Blizzard_CombatLog_Filters=true,Blizzard_CombatLog_CurrentSettings=true,
    COMBATLOG_FILTER_VERSION=true,COMBATLOG_EVENT_LIST=true,COMBATLOG_DEFAULT_SETTINGS=true,
    C_CombatLog=true,Blizzard_CombatLog_QuickButton_OnClick=true}
local nativeReads,nativeWrites=0,0
setmetatable(_G,{
    __index=function(_,k)
        if forbidden[k] then nativeReads=nativeReads+1;error("Forbidden native combat read: "..k) end
    end,
    __newindex=function(t,k,v)
        if forbidden[k] then nativeWrites=nativeWrites+1;error("Forbidden native combat write: "..k) end
        rawset(t,k,v)
    end
})
local function filter(name) return {name=name,settings={fullText=false},filters={}} end
GENERAL_CHAT_DOCK={}
function FCFDock_GetSelectedWindow(dock) return dock.current end
function FCFDock_SelectWindow() error("must not programmatically switch windows") end
function FCF_SelectDockFrame() error("must not programmatically switch windows") end
local reloaded
function ReloadUI() reloaded=true end
SlashCmdList={}
local frames={}
local methods={}
for _,k in ipairs({"Hide","Show","SetPoint","SetSize","SetJustifyH","SetWordWrap","SetAutoFocus","SetMaxLetters","ClearFocus","SetMinMaxValues","SetValueStep","SetObeyStepOnDrag","SetThumbTexture","SetAllPoints"}) do methods[k]=function() end end
function methods:SetSize(w,h) self.width=w;self.height=h end
function methods:SetPoint(...) self.points=self.points or {};self.points[#self.points+1]={...} end
function methods:SetText(t) self.text=t end
function methods:SetDefaultText(t) self.defaultText=t end
function methods:OverrideText(t) self.text=t end
function methods:SetupMenu(build)
    assert(self.template=="WowStyle1DropdownTemplate")
    assert(type(build)=="function")
    self.menuBuilder=build
end
function methods:GetText() return self.text or "" end
function methods:SetTexture(t) self.texture=t end
function methods:SetHeight(h) self.height=h end
function methods:SetTextColor(r,g,b) self.textRGB={r,g,b} end
function methods:SetColorTexture(r,g,b,a) self.rgba={r,g,b,a} end
function methods:SetScript(key,fn) self[key]=fn end
function methods:RegisterEvent(event) self.event=event end
function methods:UnregisterEvent() self.event=nil end
function methods:Enable() self.enabled=true end
function methods:Disable() self.enabled=false end
function methods:SetValue(v)
    self.value=v
    if self.OnValueChanged then self.OnValueChanged(self,v) end
end
function methods:GetValue() return self.value end
function methods:CreateFontString() return CreateFrame("FontString",nil,self) end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function CreateFrame(kind,name,parent,template)
    local f=setmetatable({kind=kind,name=name,parent=parent,template=template,enabled=true},{__index=methods})
    frames[#frames+1]=f
    return f
end
local category,opened
Settings={RegisterCanvasLayoutCategory=function(panel,name)
        assert(name=="Bella's Chat Settings" and panel.name==name);return {id=19,panel=panel,GetID=function(self)return self.id end}
    end,RegisterAddOnCategory=function(c) category=c end,OpenToCategory=function(id) opened=id end}
local lastMenu
local function menu(label)
    local m={label=label,children={},enabled=true}
    local function item(self,name,check,choose)
        local it=menu(name);it.check=check;it.choose=choose;self.children[#self.children+1]=it;return it
    end
    function m:CreateTitle(name) return item(self,name) end
    function m:CreateButton(name,choose) return item(self,name,nil,choose) end
    function m:CreateCheckbox(name,check,choose) return item(self,name,check,choose) end
    function m:CreateRadio(name,check,choose) return item(self,name,check,choose) end
    function m:SetEnabled(v) self.enabled=v end
    return m
end
MenuUtil={CreateContextMenu=function(owner,build) lastMenu=menu("Root");build(owner,lastMenu);return lastMenu end}
local pickerArgs, pickRGB
ColorPickerFrame={SetupColorPickerAndShow=function(_,v) pickerArgs=v end,GetColorRGB=function()return table.unpack(pickRGB)end}
local function button(text)
    for _,f in ipairs(frames) do
        if (f.kind=="Button" or f.kind=="DropdownButton") and f.text and f.text:find(text,1,true) then return f end
    end
    error("No button "..text)
end
local function node(m,name)
    for _,n in ipairs(m.children) do if n.label==name then return n end end
    error("No node "..name)
end
local function click(text)
    local b=button(text)
    if b.kind=="DropdownButton" then
        assert(b.template=="WowStyle1DropdownTemplate" and b.menuBuilder)
        lastMenu=menu("Root")
        b.menuBuilder(b,lastMenu)
    else b.OnClick(b) end
    return lastMenu
end
local function editbox() for _,f in ipairs(frames) do if f.kind=="EditBox" then return f end end end
local function slider() for _,f in ipairs(frames) do if f.kind=="Slider" then return f end end end
local function boot(old)
    frames={};category=nil;opened=nil
    BellaChatSettingsDB=old
    BellaChatSetupDB=nil
    SlashCmdList={}
    local ns={}
    assert(loadfile(root.."/BellaChatSettings.lua"))("BellaChatSettings",ns)
    assert(loadfile(root.."/Options.lua"))("BellaChatSettings",ns)
    for _,f in ipairs(frames) do if f.event=="ADDON_LOADED" then f.OnEvent(f,"ADDON_LOADED","BellaChatSettings");break end end
    assert(category)
    local portrait,icon,heading,notice,subhead
    for _,f in ipairs(frames) do
        if f.kind=="Texture" and f.texture and f.texture:find("BellaPortrait.tga",1,true) then portrait=f end
        if f.kind=="Texture" and f.texture and f.texture:find("Icon.tga",1,true) then icon=f end
        if f.kind=="FontString" and f.text=="Bella's Chat Settings |TInterface\\AddOns\\BellaChatSettings\\BellaMoonStars.tga:32:32|t" then heading=f end
        if f.kind=="FontString" and f.text=="Note: Combat options in Combat Log must be configured in the game's chat settings." then notice=f end
        if f.kind=="FontString" and f.text=="Main Character" then subhead=f end
    end
    assert(portrait==nil)
    assert(icon==nil) -- the bubble remains the TOC icon, not a second header logo
    assert(heading.textRGB[1]==241/255 and subhead.textRGB[1]==215/255 and notice.textRGB[1]==172/255)
    assert(heading.points[2][4]==-20 and notice.points[1][5]<-91)
    SlashCmdList.BELLACHATSETTINGS("")
    assert(opened==19)
    return ns
end
local main=makeChat(1,"My main tab",{.1,.2,.3},.42,{"SAY","GUILD"},{"General - Elwynn Forest","Custom main"})
local log=makeChat(2,"My log",{.2,.3,.4},.60)
local guild=makeChat(3,"Guild goodies",{.3,.4,.5},.72,{"GUILD","LOOT"},{"Trades"})
GENERAL_CHAT_DOCK.current=guild
local q=boot(nil)
assert(button("Guild goodies").kind=="DropdownButton")
assert(button("Background Color").text=="Background Color")
-- Slider targets currently displayed tab on panel open, not other tabs.
slider():SetValue(31)
assert(guild.alpha==.31 and guild.oldAlpha==.31 and guild.Background.alpha==.31)
assert(canceled[guild.Background] and not guild.Background.pendingFade)
assert(main.alpha==.42 and log.alpha==.60)
assert(main.Background.pendingFade and log.Background.pendingFade)
assert(nativeReads==0 and nativeWrites==0)
local exactNote=false
for _,frame in ipairs(frames) do
    if frame.text=="Note: Combat options in Combat Log must be configured in the game's chat settings." then exactNote=true end
end
assert(exactNote)
assert(not button("Apply Settings").enabled)
local name=editbox()
name:SetText("New Chat")
click("Create Tab")
assert(ChatFrame4 and ChatFrame4.name=="New Chat")
assert(button("New Chat").kind=="DropdownButton")
assert(button("Message Channels").kind=="DropdownButton")
assert(button("Message Colors").kind=="DropdownButton")
assert(button("Background").kind=="Button")
click("Background")
assert(pickerArgs and pickerArgs.hasOpacity==false)
pickRGB={.6,.5,.4};pickerArgs.swatchFunc()
assert(ChatFrame4.color[1]==.6)
pickerArgs.cancelFunc()
assert(ChatFrame4.color[1]==0)
pickRGB={.6,.5,.4};pickerArgs.swatchFunc()
slider():SetValue(87)
assert(ChatFrame4.alpha==.87 and ChatFrame4.oldAlpha==.87)
assert(ChatFrame4.Background.alpha==.87)
assert(canceled[ChatFrame4.Background] and not ChatFrame4.Background.pendingFade)
assert(ChatFrame1.alpha==.42 and ChatFrame2.alpha==.60 and ChatFrame3.alpha==.31)
local previewOK=false
for _,frame in ipairs(frames) do
    if frame.kind=="Texture" and frame.rgba and frame.rgba[1]==.6 and frame.rgba[4]==.87 then previewOK=true end
end
assert(previewOK,"opacity preview failed")
local m=click("Message Channels")
node(node(m,"Additional message groups"),"Loot").choose()
assert(q.groupsOf(q.findTab(4)).LOOT)
node(node(m,"Joined channels"),"General - Elwynn Forest").choose()
assert(q.hasChannel(q.findTab(4),"General - Elwynn Forest"))
m=click("Message Colors")
local entry=node(m,"Additional message groups")
for _,n in ipairs(entry.children) do assert(not n.label:find("#",1,true)) end
node(entry,"Say").choose()
pickRGB={.24,.35,.46};pickerArgs.swatchFunc()
assert(ChatTypeInfo.SAY.r==.24)
m=click("New Chat")
node(m,"My log").choose()
assert(button("My log").text=="My log")
assert(button("Message Channels").kind=="DropdownButton")
assert(button("Message Colors").enabled)
m=click("Message Channels")
node(node(m,"Additional message groups"),"Loot").choose()
assert(q.groupsOf(q.findTab(2)).LOOT)
node(node(m,"Joined channels"),"General - Elwynn Forest").choose()
assert(q.hasChannel(q.findTab(2),"General - Elwynn Forest"))
local engine=node(node(m,"Additional message groups"),"Combat engine (native settings)")
assert(not engine.enabled)
engine.choose() -- disabled UI also defensively guarded
assert(not q.groupsOf(q.findTab(2)).COMBAT_ENGINE)
assert(nativeReads==0 and nativeWrites==0)
click("Save Settings")
assert(BellaChatSettingsDB.schema==3 and #BellaChatSettingsDB.tabs==4)
assert(BellaChatSettingsDB.tabs[4].alpha==.87)
assert(BellaChatSettingsDB.messageColors.SAY[1]==.24)
assert(BellaChatSettingsDB.channelColors["General - Elwynn Forest"][1]==.1)
assert(BellaChatSettingsDB.combat==nil and nativeReads==0 and nativeWrites==0)
local snap=BellaChatSettingsDB
-- Swap to an alt: channel numbers differ, custom unmatched tab stays, no source custom channel available.
makeChat(1,"General",{.9,.9,.9},.1,{"EMOTE","SAY"},{"General - Stormwind City","Alt only"})
makeChat(2,"Combat Log",{.9,.9,.9},.1)
makeChat(3,"Keep alt tab",{.7,.6,.5},.9,{"RAID"},{"Alt only"})
ChatFrame4=nil
channels={3,"General - Stormwind City",false,1,"Trades",false,4,"Alt only",false}

ChatTypeInfo.CHANNEL4={r=.9,g=.8,b=.7}
local ok,count,skipped=q.guard(q.apply)
assert(ok and count==4 and skipped==0)
assert(ChatFrame1.name=="My main tab" and ChatFrame1.alpha==.42)
assert(ChatFrame2.name=="My log" and ChatFrame2.color[1]==.2)
assert(ChatFrame3.name=="Keep alt tab" and ChatFrame3.alpha==.9)
assert(ChatFrame4.name=="Guild goodies" and ChatFrame5.name=="New Chat")
assert(ChatFrame5.alpha==.87 and ChatFrame5.color[1]==.6)
assert(q.hasChannel(q.findTab(1),"Alt only"))
assert(q.hasChannel(q.findTab(1),"General - Stormwind City"))
assert(ChatTypeInfo.CHANNEL3.r==.1 and ChatTypeInfo.CHANNEL4.r==.9)
assert(q.groupsOf(q.findTab(2)).LOOT and q.hasChannel(q.findTab(2),"General - Stormwind City"))
assert(nativeReads==0 and nativeWrites==0)
assert(BellaChatSettingsDB==snap)
local oldCreated=created;q.apply();assert(created==oldCreated)
q.apply();assert(nativeReads==0 and nativeWrites==0)
combat=true
local oldAlpha=ChatFrame1.alpha
assert(not q.guard(q.setOpacity,q.findTab(1),.1))
assert(ChatFrame1.alpha==oldAlpha)
combat=false
-- Migrate v2 without resetting or overwriting actual live tabs on load.
local legacy={alpha=.63,combat={filters={filter("Legacy")},currentFilter=1},combatVersion=4.3,character="legacy-name"}
q=boot(legacy)
assert(BellaChatSettingsDB.schema==3 and BellaChatSettingsDB.legacy and #BellaChatSettingsDB.tabs==3)
assert(BellaChatSettingsDB.tabs[1].alpha==.63 and BellaChatSettingsDB.character==nil)
assert(ChatFrame1.alpha==oldAlpha)
assert(BellaChatSettingsDB.combat.filters[1].name=="Legacy")
q.save()
assert(BellaChatSettingsDB.combat.filters[1].name=="Legacy")
assert(nativeReads==0 and nativeWrites==0)
click("Reload UI")
assert(reloaded)
print("PASS: native menu callbacks, tab creation, color picker/Cancel, opacity, channels, color edits, ordinary messages on Combat Log and zero native combat reads/writes, generic capture/apply, alt-only preservation, channel ID remapping, idempotence, inert legacy combat snapshot, in-combat guard and legacy migration.")
