local addon,P=...
_G.PartyQuestlineForever=P
local function combat() return InCombatLockdown and InCombatLockdown() end
local function notice(s)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff00e5ffParty Questline Forever:|r "..s) end
end
local api=PartyQuestsForeverAPI
if type(api)~="table" or type(api.RegisterTrackerPlugin)~="function" then
    notice("Update Party Quests Forever to 1.2.0 or later, then reload.");return
end
local Q=Questline
if type(Q)~="table" or type(Q.UI)~="table" or not Q.UI.Kit then
    notice("Questline's UI is unavailable. This test build targets Questline 1.1.17.");return
end
local A,err=api.RegisterTrackerPlugin(addon,1)
if not A then notice((err or "Cannot register companion")..". Disable Party Questie Forever when testing this companion.");return end
P.host=A;P.q=Q;P.ui=Q.UI
local UI=P.ui
local required={"InitTrackerSidebar","BuildTrackerEntries","RenderTrackerSidebar","SizeTrackerSidebar",
    "InvalidateTrackerIntegration","TrackerIntegrationTick","TrackerTabsTick","SetViewCollapsed"}
for _,key in ipairs(required) do
    if type(A[key])~="function" then notice("PQF is missing "..key.."; update it and reload.");return end
end
function P:IsParty() return self.db and self.db.tab=="party" end
function P:Select(tab)
    if tab~="party" and tab~="objectives" then return end
    if combat() then
        self.pending=tab~=self.db.tab and tab or nil
        notice(self.pending and "View change queued until combat ends." or "Queued view change cancelled.")
        return
    end
    self.pending=nil;self.db.tab=tab
    A:InvalidateTrackerIntegration(true)
    -- Keep Questline's own chosen zone, flyout and Total view intact.
    if UI.frame then UI:Render() end
    self:Tick()
end
local originalCollapsed=A.SetViewCollapsed
function A:SetViewCollapsed(value)
    if not P.ready then return originalCollapsed(self,value) end
    if combat() then P.combatCollapsed=not not value else self.db.trackerCollapsed=not not value end
    self:InvalidateTrackerIntegration();P:Tick()
end
-- This provider never drives Blizzard's protected tracker or Questie's frames.
function A:NativeTrackerWritesAllowed() return false end
function A:NativeCombatControlsAllowed() return false end
function A:EffectiveDisplayMode() return "blizzard" end
function A:TrackerTabsRequested() return P.ready==true end
function A:TrackerTabsWanted() return P.ready==true end
function A:SelectTrackerTab(tab) P:Select(tab) end
function A:ToggleTabbedTracker()
    if not P.ready then return end
    if not combat() and UI.frame and not UI.frame:IsShown() then UI:Toggle() end
    P:Select(P:IsParty() and "objectives" or "party")
end
function A:SetViewShown(shown)
    if not P.ready then return end
    if shown and not combat() and UI.frame and not UI.frame:IsShown() then UI:Toggle() end
    P:Select(shown and "party" or "objectives")
end
function A:TrackerTabsReport()
    return "Party Questline Forever: "..(P.ready and (P.db.tab..(P.pending and "; queued="..P.pending or "")) or "waiting for Questline")
end
function P:Build()
    if self.ready or not self.db or not A.db or not UI.frame or not UI.head then return end
    if combat() then return end
    if A.trackerTabs and A.trackerTabs.active and not A:LeaveTrackerTabs() then return end
    if A.ReleaseNativeCombatControl then A:ReleaseNativeCombatControl() end
    if A.RestoreJoinedTrackerHeader then A:RestoreJoinedTrackerHeader() end
    if A.RestoreTrackerJoinVisuals then A:RestoreTrackerJoinVisuals() end
    if A.LeaveQuestieDock then A:LeaveQuestieDock() end
    A:InitTrackerSidebar()
    local f=A.sidebar
    -- Only PQF-owned frames are moved. Questline retains its root and scripts.
    f:SetParent(UI.frame);f:SetScale(1);f:SetFrameStrata(UI.frame:GetFrameStrata())
    f:SetFrameLevel(UI.frame:GetFrameLevel()+6)
    f:SetClampedToScreen(false)
    f:ClearAllPoints();f:SetPoint("TOPLEFT",UI.head,"BOTTOMLEFT",0,-4)
    f.title:Hide();f.headerArt:Hide();f.headerOffset=0
    f.share:ClearAllPoints();f.share:SetPoint("TOPLEFT",f,"TOPLEFT",7,-3)
    f.refresh:ClearAllPoints();f.refresh:SetPoint("LEFT",f.share,"RIGHT",6,0)
    f.settings:ClearAllPoints();f.settings:SetPoint("LEFT",f.refresh,"RIGHT",6,0)
    f.collapse:ClearAllPoints();f.collapse:SetPoint("TOPRIGHT",f,"TOPRIGHT",-5,-5)
    f.scroll:ClearAllPoints();f.scroll:SetPoint("TOPLEFT",f,"TOPLEFT",7,-32)
    f.questiePlain=true;f.questieContentInset=32;f.questieCollapsedHeight=30
    f.trackerBackground:Hide()
    self.surface=CreateFrame("Frame",nil,f,"BackdropTemplate")
    self.surface:SetAllPoints(f);self.surface:SetFrameLevel(f:GetFrameLevel())
    self.surface:EnableMouse(false)
    self.bar=CreateFrame("Frame",nil,UI.frame)
    self.bar:SetSize(UI.frame:GetWidth(),26);self.bar:SetFrameLevel(f:GetFrameLevel()+2)
    self.buttons={}
    for i,key in ipairs({"objectives","party"}) do
        local b=CreateFrame("Button",nil,self.bar,"BackdropTemplate")
        b:SetSize(132,26)
        if i==1 then b:SetPoint("BOTTOMLEFT",self.bar,"BOTTOMLEFT",0,0)
        else b:SetPoint("LEFT",self.buttons[1],"RIGHT",4,0) end
        b.caption=b:CreateFontString(nil,"OVERLAY","GameFontNormal")
        b.caption:SetPoint("CENTER",0,0)
        b.caption:SetText(key=="party" and "Party Quests" or "Objectives")
        b:SetScript("OnClick",function() P:Select(key) end)
        self.buttons[i]=b
    end
    self.ready=true
    local function reserveTabs()
        P.nativeTopRowH=UI.topRowH or 0
        UI.topRowH=P.nativeTopRowH+32
        if Q.ItemBarPlace then Q.ItemBarPlace() end
    end
    reserveTabs()
    if type(UI.PlaceFlyout)=="function" then hooksecurefunc(UI,"PlaceFlyout",reserveTabs) end
    if type(UI.ScrollCards)=="function" then
        hooksecurefunc(UI,"ScrollCards",function() if P:IsParty() then P:Tick() end end)
    end
    hooksecurefunc(UI,"Render",function() if not P.applying then P:Tick() end end)
    -- Hidden native list updates remain hidden even before the post-render hook.
    UI.list:HookScript("OnShow",function(frame) if P:IsParty() then frame:Hide() end end)
    if UI.totalPanel then UI.totalPanel:HookScript("OnShow",function(frame) if P:IsParty() then frame:Hide() end end) end
    A:InvalidateTrackerIntegration(true)
end
function P:Skin()
    local kit=UI.Kit;local C=kit.C
    local parts={tostring(self:IsParty()),tostring(UI.blizz)}
    for _,key in ipairs({"card","activeBg","head","accent","text","border"}) do
        for _,v in ipairs(C[key] or {}) do parts[#parts+1]=tostring(v) end
    end
    local signature=table.concat(parts,":")
    if self.skinSignature==signature then return end
    self.skinSignature=signature
    if kit.Backdrop then kit.Backdrop(self.surface,C.card) end
    local font=UI.zoneTitle and UI.zoneTitle.GetFont and UI.zoneTitle:GetFont() or STANDARD_TEXT_FONT
    for i,b in ipairs(self.buttons) do
        local selected=(i==2)==self:IsParty()
        kit.Backdrop(b,selected and C.activeBg or C.head)
        b.caption:SetFont(font,14,"")
        local color=selected and C.accent or C.text
        b.caption:SetTextColor(color[1],color[2],color[3],1)
    end
end
function P:Tick()
    if self.applying then return end
    self:Build()
    if not self.ready then return end
    self.applying=true
    local ok,why=pcall(self.Apply,self)
    self.applying=nil
    if not ok then
        A.integration.lastError="Questline companion: "..tostring(why)
        if self.lastError~=tostring(why) then self.lastError=tostring(why);notice(self.lastError) end
    end
end
function P:Apply()
    if self.pending and not combat() then
        local nextTab=self.pending;self.pending=nil;self.db.tab=nextTab
        UI:Render();A:InvalidateTrackerIntegration(true)
    end
    local f,s=A.sidebar,A.integration
    local party=self:IsParty()
    self.bar:ClearAllPoints()
    self.bar:SetPoint("BOTTOMLEFT",UI.head,"TOPLEFT",0,(self.nativeTopRowH or 0)+6)
    self.bar:SetWidth(UI.frame:GetWidth());self.bar:Show()
    local w=math.max(1,(UI.frame:GetWidth()-4)/2)
    for _,b in ipairs(self.buttons) do b:SetWidth(w) end
    self:Skin()
    f:SetWidth(UI.frame:GetWidth());f:SetScale(1)
    local inCombat=combat() and true or false
    if inCombat and not self.inCombat then self.combatCollapsed=A.db.combatAutoHide~=false or A.db.trackerCollapsed==true end
    if not inCombat then self.combatCollapsed=nil end
    self.inCombat=inCombat
    f.viewCollapsed=inCombat and self.combatCollapsed or (not inCombat and A.db.trackerCollapsed==true)
    f.heightLimit=math.max(90,math.min(UIParent:GetHeight()*(Q.db.maxHeight or 0.72), (UI.frame:GetTop() or 500)-20)-30)
    local geometry=tostring(f:GetWidth())..":"..tostring(f.heightLimit)
    if self.geometry~=geometry then self.geometry=geometry;s.dirty=true;s.due=nil end
    if party then
        if s.dirty and (not s.due or GetTime()>=s.due) then
            local entries,count=A:BuildTrackerEntries()
            A:RenderTrackerSidebar(entries,count)
            s.entries=entries;s.memberCount=count;s.dirty=false;s.due=nil
        end
        A:SizeTrackerSidebar();A:UpdateTrackerQuestFocus()
        UI.list:Hide();UI.empty:Hide()
        if UI.totalPanel then UI.totalPanel:Hide() end
        for _,stub in ipairs(UI.stubs or {}) do stub:Hide() end
        UI.zoneTitle:SetText("PARTY QUESTS");UI.zoneLvl:SetText("");UI.count:SetText("")
        UI.frame:SetHeight(30+f:GetHeight())
        f.scroll:SetShown(not f.viewCollapsed);f.collapse:Show()
        local atlas=f.viewCollapsed and "ui-questtrackerbutton-secondary-expand" or "ui-questtrackerbutton-secondary-collapse"
        f.collapse.normal:SetAtlas(atlas);f.collapse.pushed:SetAtlas(atlas.."-pressed")
    end
    f:SetShown(party);f.trackerBackground:Hide()
    if A.partyTrackerButton then A.partyTrackerButton:Hide() end
    if A.window then A.window:Hide() end
    s.attached=true;s.status="Questline tabs: "..self.db.tab
end
function A:TrackerTabsTick() P:Tick();return true end
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED");events:RegisterEvent("PLAYER_ENTERING_WORLD");events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent",function(_,event,name)
    if event=="ADDON_LOADED" and name~=addon then return end
    if not P.db then
        PartyQuestlineForeverDB=type(PartyQuestlineForeverDB)=="table" and PartyQuestlineForeverDB or {}
        P.db=PartyQuestlineForeverDB
        if P.db.tab~="party" then P.db.tab="objectives" end
    end
    P:Tick()
end)
SLASH_PARTYQUESTLINEFOREVER1="/pqline"
SlashCmdList.PARTYQUESTLINEFOREVER=function(text)
    text=(text or ""):lower():match("^%s*(.-)%s*$")
    if text=="report" then notice(A:TrackerTabsReport())
    else
        if not combat() and UI.frame and not UI.frame:IsShown() then UI:Toggle() end
        P:Select(text=="objectives" and "objectives" or "party")
    end
end
