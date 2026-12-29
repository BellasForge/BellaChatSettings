local ADDON,Q=...
local DISPLAY_NAME="Bella's Chat Settings"
local ASSET="Interface\\AddOns\\BellaChatSettings\\"
local CATEGORY_NAME=DISPLAY_NAME
local TITLE_TEXT=DISPLAY_NAME.." |T"..ASSET.."BellaMoonStars.tga:32:32|t"
local GOLD={241/255,210/255,150/255}
local LAVENDER={215/255,199/255,232/255}
local MUTED={172/255,163/255,180/255}
local BLUE={122/255,183/255,255/255}
local panel,category,selectedID,status,feedback,saveButton,applyButton,tabButton,colorButton,channelButton,colorsButton,slider,opacityLabel,previewOverlay
local updating=false
local function text(parent,font,x,y,value,right,color)
    local f=parent:CreateFontString(nil,"ARTWORK",font)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    f:SetPoint("TOPRIGHT",parent,"TOPRIGHT",-(right or 20),y)
    f:SetJustifyH("LEFT"); f:SetWordWrap(true); f:SetText(value)
    local c=color or MUTED; f:SetTextColor(c[1],c[2],c[3])
    return f
end
local function button(parent,x,y,w,label,callback)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetSize(w,25); b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y); b:SetText(label)
    b:SetScript("OnClick",callback); return b
end
-- Menus use the same native WoW dropdown widget as BellaFrames.
-- Override the caption so multiple checked options never concatenate into
-- a long string or replace the purpose of the menu.
local function dropdownText(d,label)
    d:SetDefaultText(label)
    d:OverrideText(label)
end
local function dropdown(parent,x,y,w,label,build)
    local d=CreateFrame("DropdownButton",nil,parent,"WowStyle1DropdownTemplate")
    d:SetSize(w,30); d:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    dropdownText(d,label)
    d:SetupMenu(build)
    return d
end
local function enable(b,on)
    if on then b:Enable() else b:Disable() end
end
local function trimLabel(s)
    s=tostring(s or ""):gsub("_"," "):lower():gsub("^%l",string.upper)
    return s
end
local function shownLabel(group,desc)
    if desc and type(desc.text)=="string" then return desc.text end
    local label=_G[group]
    if type(label)=="string" then return label end
    return trimLabel(group)
end
local function selected()
    local t=selectedID and Q.findTab(selectedID)
    if t then return t end
    -- Prefer the dock's currently displayed tab when opening the settings,
    -- without ever programmatically switching/showing native chat windows.
    if GENERAL_CHAT_DOCK and FCFDock_GetSelectedWindow then
        local f=FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)
        if f and f.GetID then
            local active=Q.findTab(f:GetID())
            if active then selectedID=active.id; return active end
        end
    end
    local list=Q.tabs(); if list[1] then selectedID=list[1].id; return list[1] end
end
local function updatePreview(tab,alpha)
    if not previewOverlay then return end
    local c=tab and tab.color
    if c then
        previewOverlay:SetColorTexture(c[1],c[2],c[3],alpha or tab.alpha or 0)
    else previewOverlay:SetColorTexture(0,0,0,0) end
end
local function refresh()
    if not panel then return end
    local db=BellaChatSettingsDB
    if Q.hasProfile() then
        local label="Saved profile: "..#db.tabs.." chat tabs."
        if db.legacy then label=label.." Imported from previous version; Save Settings to capture the actual current layout." end
        status:SetText("|cffb0e3d2"..label.."|r")
        enable(applyButton,true)
    else
        status:SetText("|cffffca9bNo profile yet. Start on your main character.|r")
        enable(applyButton,false)
    end
    local t=selected()
    local available=t~=nil
    enable(tabButton,available); enable(colorButton,available); enable(channelButton,available); enable(colorsButton,available)
    enable(slider,available and t.alpha~=nil)
    dropdownText(tabButton,t and t.name or "No chat tabs")
    colorButton:SetText("Background Color")
    dropdownText(channelButton,"Message Channels")
    updating=true
    slider:SetValue(t and t.alpha and math.floor(t.alpha*100+.5) or 0)
    opacityLabel:SetText("Background opacity: "..math.floor(slider:GetValue()+.5).."%")
    updatePreview(t,t and t.alpha)
    updating=false
end
local function act(fn,success,...)
    local ok,a,b,c=Q.guard(fn,...)
    if feedback then
        feedback:SetText(ok and "|cffb0e3d2"..(type(success)=="function" and success(a,b,c) or (success or "Change saved.")).."|r"
            or "|cffff8888"..tostring(a).."|r")
    end
    refresh()
    return ok,a,b,c
end
local function submenu(menu,label)
    return menu:CreateButton(label)
end
local function checkbox(menu,label,checked,toggle)
    return menu:CreateCheckbox(label,checked,toggle)
end
local function radio(menu,label,checked,choose)
    menu:CreateRadio(label,checked,choose)
end
local function pickTab(_,root)
    root:CreateTitle("Select a chat tab")
    for _,tab in ipairs(Q.tabs()) do
        local id=tab.id
        radio(root,tab.name,function() return selectedID==id end,function() selectedID=id; refresh() end)
    end
end
local function editBackground()
    local tab=selected()
    if not tab or not tab.color then return end
    act(function()
        Q.colorPicker(tab.color,function(c)
            Q.setBackground(tab,c); refresh()
        end)
    end,"Choose a color in WoW's color picker.")
end
local function optionGroups()
    local out,seen={},{}
    for _,def in ipairs({
        {"Player Messages","CHAT_CONFIG_CHAT_LEFT"},
        {"Combat / Loot","CHAT_CONFIG_OTHER_COMBAT"},
        {"Player vs. Player","CHAT_CONFIG_OTHER_PVP"},
        {"Other / System","CHAT_CONFIG_OTHER_SYSTEM"},
        {"Creature Messages","CHAT_CONFIG_CHAT_CREATURE_LEFT"},
    }) do
        local rows={}
        for _,desc in ipairs(_G[def[2]] or {}) do
            local group=desc.type
            local alias={BG_SYSTEM_HORDE="BG_HORDE",BG_SYSTEM_ALLIANCE="BG_ALLIANCE",BG_SYSTEM_NEUTRAL="BG_NEUTRAL"}
            group=alias[group] or group
            if group and ChatTypeGroup and ChatTypeGroup[group] and not seen[group] then
                rows[#rows+1]={group=group,colorKey=desc.type,label=shownLabel(desc.type,desc)}
                seen[group]=true
            end
        end
        if #rows>0 then out[#out+1]={label=def[1],rows=rows} end
    end
    local rest={}
    for _,group in ipairs(Q.keys(ChatTypeGroup)) do
        if not seen[group] then rest[#rest+1]={group=group,colorKey=group,label=shownLabel(group)} end
    end
    if #rest>0 then out[#out+1]={label="Additional message groups",rows=rest} end
    return out
end
local function messageMenu(root,tab)
    root:CreateTitle("Message groups for "..tab.name)
    for _,section in ipairs(optionGroups()) do
        local m=submenu(root,section.label)
        for _,row in ipairs(section.rows) do
            local key=row.group
            local supported=Q.canEditGroup(tab,key)
            local item=checkbox(m,row.label..(supported and "" or " (native settings)"),function()
                local g=Q.groupsOf(tab); return g and g[key] or false
            end,function()
                if supported then
                    act(function()
                        local g=Q.groupsOf(tab)
                        Q.setGroup(tab,key,not (g and g[key]))
                    end,"Message group updated. Save Settings to copy it to alts.")
                end
            end)
            if not supported and item.SetEnabled then item:SetEnabled(false) end
        end
    end
    local m=submenu(root,"Joined channels")
    for _,channel in ipairs(Q.joinedChannels()) do
        local ch=channel
        local item=m:CreateCheckbox(ch.name,function() return Q.hasChannel(tab,ch.name) end,function()
            if not ch.disabled then act(function() Q.setChannel(tab,ch.name,not Q.hasChannel(tab,ch.name)) end,
                "Channel visibility updated. Save Settings to copy it to alts.") end
        end)
        if ch.disabled and item.SetEnabled then item:SetEnabled(false) end
    end
end
local function chatColorMenu(_,root)
        root:CreateTitle("Message colors (shared by chat tabs)")
        local function colorEntry(menu,label,key,group)
            local c=Q.readMessageColor(key)
            if c then
                menu:CreateButton(label,function()
                    act(function()
                        Q.colorPicker(c,function(nextColor)
                            if group then Q.setGroupColor(group,key,nextColor) else Q.setMessageColor(key,nextColor) end
                        end)
                    end,"Choose a message color; Save Settings when finished.")
                end)
                return true
            end
        end
        local seen={}
        for _,section in ipairs(optionGroups()) do
            local m=submenu(root,section.label)
            for _,row in ipairs(section.rows) do
                if colorEntry(m,row.label,row.colorKey,row.group) then seen[row.colorKey]=true end
            end
        end
        local joined=submenu(root,"Joined channels")
        for _,ch in ipairs(Q.joinedChannels()) do
            local key="CHANNEL"..ch.id
            colorEntry(joined,ch.name,key); seen[key]=true
        end
        local extra=submenu(root,"Additional colors")
        for _,k in ipairs(Q.keys(ChatTypeInfo)) do
            if not seen[k] and not k:match("^CHANNEL%d+$") then
                if colorEntry(extra,shownLabel(k),k) then seen[k]=true end
            end
        end
        for _,k in ipairs(Q.keys(ChatAdditionalColors)) do
            if not seen[k] then colorEntry(extra,shownLabel(k),k) end
        end
end
local function openMessages(_,root)
    local t=selected()
    if t then messageMenu(root,t) end
end
local function makePanel()
    panel=CreateFrame("Frame",nil,UIParent);panel.name=CATEGORY_NAME;panel:Hide()
    local background=panel:CreateTexture(nil,"BACKGROUND")
    background:SetAllPoints(panel);background:SetColorTexture(25/255,25/255,25/255,1)
    text(panel,"GameFontNormalLarge",20,-13,TITLE_TEXT,nil,GOLD)
    local divider=panel:CreateTexture(nil,"ARTWORK")
    divider:SetPoint("TOPLEFT",panel,"TOPLEFT",20,-51)
    divider:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-20,-51)
    divider:SetHeight(1);divider:SetColorTexture(241/255,210/255,150/255,.24)
    status=text(panel,"GameFontHighlight",20,-58,"",nil,BLUE)
    text(panel,"GameFontNormalLarge",20,-109,"Main Character",nil,LAVENDER)
    text(panel,"GameFontHighlight",20,-133,"Configure your chat settings, then save a profile to copy to alt characters.")
    text(panel,"GameFontNormalSmall",20,-157,"Note: Combat options in Combat Log must be configured in the game's chat settings.")
    local name=CreateFrame("EditBox",nil,panel,"InputBoxTemplate")
    name:SetSize(195,25);name:SetPoint("TOPLEFT",panel,"TOPLEFT",25,-194)
    name:SetAutoFocus(false);name:SetMaxLetters(48)
    local function create()
        local ok,id=act(function() return Q.createTab(name:GetText()) end,"Chat tab created.")
        if ok then selectedID=id;name:SetText("");name:ClearFocus();refresh() end
    end
    name:SetScript("OnEnterPressed",create);name:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    button(panel,230,-194,145,"Create Tab",create)
    text(panel,"GameFontNormalSmall",25,-222,"Enter a name for the new chat tab.")
    tabButton=dropdown(panel,20,-247,205,"Select tab",pickTab)
    colorButton=button(panel,235,-247,180,"Background Color",editBackground)
    opacityLabel=text(panel,"GameFontHighlight",25,-280,"Background opacity",nil,BLUE)
    text(panel,"GameFontNormalSmall",264,-280,"Preview",120)
    local preview=CreateFrame("Frame",nil,panel)
    preview:SetSize(78,18);preview:SetPoint("TOPLEFT",panel,"TOPLEFT",336,-277)
    for i=0,5 do
        local tile=preview:CreateTexture(nil,"BACKGROUND")
        tile:SetSize(13,18);tile:SetPoint("TOPLEFT",preview,"TOPLEFT",i*13,0)
        local shade=(i%2==0) and .25 or .7
        tile:SetColorTexture(shade,shade,shade,1)
    end
    previewOverlay=preview:CreateTexture(nil,"ARTWORK");previewOverlay:SetAllPoints(preview)
    local ok,s=pcall(CreateFrame,"Slider","BellaChatSettingsOpacitySlider",panel,"OptionsSliderTemplate")
    if not ok or not s then s=CreateFrame("Slider","BellaChatSettingsOpacitySlider",panel);s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal") end
    slider=s
    slider:SetSize(375,18);slider:SetPoint("TOPLEFT",panel,"TOPLEFT",25,-302)
    slider:SetMinMaxValues(0,100);slider:SetValueStep(1)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    for _,suffix in ipairs({"Text","Low","High"}) do local label=_G["BellaChatSettingsOpacitySlider"..suffix];if label then label:SetText("") end end
    slider:SetScript("OnValueChanged",function(_,v)
        opacityLabel:SetText("Background opacity: "..math.floor(v+.5).."%")
        if not updating then
            local tab=selected()
            if tab then
                local applied=Q.guard(Q.setOpacity,tab,v/100)
                if applied then updatePreview(tab,v/100)
                else refresh() end
            end
        end
    end)
    channelButton=dropdown(panel,20,-332,205,"Message Channels",openMessages)
    colorsButton=dropdown(panel,235,-332,180,"Message Colors",chatColorMenu)
    saveButton=button(panel,20,-367,205,"Save Settings",function()
        act(Q.save,function(count) return "Saved "..count.." tabs. Log out or reload before switching characters." end)
    end)
    text(panel,"GameFontNormalLarge",20,-416,"Alt Character",nil,LAVENDER)
    text(panel,"GameFontHighlight",20,-440,"Apply the saved profile to this character. This includes all chat tabs, colors, channels and backgrounds.")
    applyButton=button(panel,20,-478,205,"Apply Settings",function()
        act(Q.apply,function(count,skipped)
            return "Applied "..count.." tabs."..(skipped>0 and (" "..skipped.." skipped.") or "")
        end)
    end)
    button(panel,235,-478,180,"Reload UI",function()
        Q.guard(function() if ReloadUI then ReloadUI() end end)
    end)
    feedback=text(panel,"GameFontHighlight",20,-511,"",nil,BLUE)
    panel:SetScript("OnShow",function() selectedID=nil;refresh() end)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        category=Settings.RegisterCanvasLayoutCategory(panel,CATEGORY_NAME)
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(panel)
    else Q.say("The Options API is unavailable. Use /bellachatsettings save or apply.") end
    refresh()
end
local function open()
    if category and category.GetID and Settings and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID())
    elseif panel and InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel);InterfaceOptionsFrame_OpenToCategory(panel)
    else Q.say("/bellachatsettings save or apply") end
end
local function slash(msg)
    local command=(msg or ""):lower():match("^%s*(%S+)")
    if command=="save" then act(Q.save,"Profile saved. Log out or reload before switching characters.")
    elseif command=="apply" then act(Q.apply,"Profile applied.")
    else open() end
end
SLASH_BELLACHATSETTINGS1="/bellachatsettings"
SlashCmdList.BELLACHATSETTINGS=slash
if SlashCmdList.BELLACHATSETUP then SlashCmdList.BELLACHATSETUP=slash
else SLASH_BELLACHATSETTINGS2="/bellachat" end
local event=CreateFrame("Frame")
event:RegisterEvent("ADDON_LOADED")
event:SetScript("OnEvent",function(self,_,addon)
    if addon~=ADDON then return end
    self:UnregisterEvent("ADDON_LOADED")
    local migrated=Q.migrate()
    makePanel()
    if migrated then Q.say("Imported the previous profile. Save Settings to capture your actual current chat setup.") end
end)
