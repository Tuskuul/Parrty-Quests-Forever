unpack=unpack or table.unpack
local locked,now=false,100
GetTime=function() return now end
InCombatLockdown=function() return locked end
local nativeAccess,foreignWrites=0,0
local secure=false
local runSnippet
local function widget(kind,foreign)
 local w={shown=true,width=420,height=500,scale=1,scroll=0,scripts={},kind=kind or 'Frame',foreign=not not foreign}
 local function write(self) assert(not (locked and self.native and not secure),'addon changed native visibility during combat');if self.foreign then foreignWrites=foreignWrites+1;error('Questie frame mutated') end end
 function w:SetScript(k,v) write(self);self.scripts[k]=v end
 function w:HookScript(k,v) write(self);self.scripts[k]=v end
 function w:RegisterEvent() write(self) end
 function w:IsShown() return self.shown end
 function w:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
 function w:GetParent() return self.parent end
 function w:SetParent(parent)
  write(self);local visible=self:IsVisible();self.parent=parent
  if not visible and self:IsVisible() then
   local wrap=self.wrapShow;local allow,message
   if wrap then allow,message=runSnippet(wrap.body,wrap.control,self) end
   if allow~=false and self.scripts.OnShow then self.scripts.OnShow(self) end
   if wrap and wrap.postBody and message~=nil then runSnippet(wrap.postBody,wrap.control,self) end
  end
 end
 function w:SetAllPoints(target) write(self);self.allPoints=target end
 function w:SetNormalFontObject(font) self.normalFont=font end
 function w:GetFontString() return self.fontString end
 function w:Show()
  write(self);local changed=not self.shown;self.shown=true
  if changed then
   local wrap=self.wrapShow;local allow,message
   if wrap then allow,message=runSnippet(wrap.body,wrap.control,self) end
   if allow~=false and self.scripts.OnShow then self.scripts.OnShow(self) end
   if wrap and wrap.postBody and message~=nil then runSnippet(wrap.postBody,wrap.control,self) end
  end
 end
 function w:Hide() write(self);local changed=self.shown;self.shown=false;if changed and self.wrapHide then runSnippet(self.wrapHide.body,self.wrapHide.control,self) end end
 function w:SetShown(v) if v then self:Show() else self:Hide() end end
 function w:SetSize(x,y) write(self);self.width=x;self.height=y end
 function w:SetWidth(x) write(self);self.width=x end
 function w:SetHeight(x) write(self);self.height=x end
 function w:GetWidth() return self.width end
 function w:GetHeight() return self.height end
 function w:SetScale(x) write(self);self.scale=x end
 function w:GetEffectiveScale() return self.scale end
 function w:GetScale() return self.scale end
 function w:SetAttribute(k,v) assert(not locked or secure,'combat attribute write');self.attrs=self.attrs or {};self.attrs[k]=v end
 function w:GetAttribute(k) return self.attrs and self.attrs[k] end
 function w:SetFrameRef(k,v) self.refs=self.refs or {};self.refs[k]=v end
 function w:GetFrameRef(k) return self.refs and self.refs[k] end
 function w:SetAlpha(v) write(self);self.alpha=v end
 function w:GetAlpha() return self.alpha or 1 end
 function w:GetEffectiveAlpha() return self.alpha or 1 end
 function w:GetBackdrop() return self.backdrop end
 function w:SetBackdrop(v) write(self);self.backdrop=v;self.backdropWrites=(self.backdropWrites or 0)+1 end
 function w:SetBackdropColor(...) write(self);self.backdropColor={...} end
 function w:GetBackdropColor() if self.backdropColor then return table.unpack(self.backdropColor) end end
 function w:SetBackdropBorderColor(...) write(self);self.borderColor={...} end
 function w:GetBackdropBorderColor() if self.borderColor then return table.unpack(self.borderColor) end end
 function w:GetScript(k) return self.scripts[k] end
 function w:GetLeft() return self.left end
 function w:GetRight() return self.left and self.left+self.width end
 function w:GetTop() return self.top end
 function w:GetBottom() return self.top and self.top-self.height end
 function w:ClearAllPoints() write(self);self.point=nil end
 function w:SetPoint(...) write(self);self.point={...};self.anchorWrites=(self.anchorWrites or 0)+1 end
 function w:SetVerticalScroll(x) write(self);self.scroll=x end
 function w:GetVerticalScroll() return self.scroll or 0 end
 function w:CreateTexture() write(self);return widget('Texture') end
 function w:CreateFontString() write(self);return widget('FontString') end
 function w:GetFont() return table.unpack(self.font or {'NativeFont',13,''}) end
 function w:SetFont(...) write(self);self.font={...};self.fontWrites=(self.fontWrites or 0)+1 end
 function w:SetText(t) write(self);self.text=t end
 function w:GetFrameLevel() return 1 end
 return setmetatable(w,{__index=function(_,name)
  if not name:match('^[A-Z]') then return nil end
  if name:match('^Set') or name:match('^Enable') then return function(self) write(self) end end
  return function() end
 end})
end

runSnippet=function(body,control,frame,newstate)
 local previous=secure;secure=true
 local ok,a,b=pcall(assert(load(body,'restricted snippet','t',setmetatable({self=frame or control,control=control,newstate=newstate},{__index=_G}))))
 secure=previous;assert(ok,a);return a,b
end
CreateFrame=function(kind) return widget(kind) end
RegisterStateDriver=function(control) control.registered=true end
local wraps=0
SecureHandlerWrapScript=function(frame,script,control,body,postBody)
 wraps=wraps+1
 frame[script=='OnShow' and 'wrapShow' or 'wrapHide']={control=control,body=body,postBody=postBody}
end
securecallfunction=function(fn,...) return fn(...) end
local messages={}
DEFAULT_CHAT_FRAME={AddMessage=function(_,v) messages[#messages+1]=v end}
UIParent=widget();UIParent.width=1800;UIParent.height=1000
ObjectiveTrackerFrame=widget();local native=ObjectiveTrackerFrame
native.parent=UIParent;native.native=true;native.left=1200;native.top=850;native.width=300
native.Header=widget();native.Header.MinimizeButton=widget()

local root='.'
local A={}
for _,name in ipairs({'Core.lua','QuestChains.lua','QuestieCompatibility.lua','TrackerIntegration.lua','PartyControls.lua','Settings.lua','TrackerTabs.lua','QuestieDock.lua','PluginAPI.lua'}) do
 assert(loadfile(root..'/'..name))('SimplyPartyQuests',A)
end
SlashCmdList={}
hooksecurefunc=function(t,k,fn) local before=t[k];t[k]=function(...) local result=table.pack(before(...));fn(...);return table.unpack(result,1,result.n) end end
local UI={frame=widget(),head=widget(),list=widget(),empty=widget(),totalPanel=widget(),zoneTitle=widget(),zoneLvl=widget(),count=widget(),stubs={widget()},topRowH=30}
UI.frame.top=850;UI.frame.width=320
function UI.frame:GetFrameStrata() return 'HIGH' end
function UI:Render()
 self.renders=(self.renders or 0)+1;self.list:Show();self.totalPanel:Show();self.empty:Show();self.stubs[1]:Show()
 self.zoneTitle:SetText('THE BARRENS');self.frame:SetHeight(300)
end
function UI:Toggle() self.frame:SetShown(not self.frame:IsShown()) end
UI.Kit={C={card={0,0,0,0.6},activeBg={0,0.2,0.3,0.7},head={0,0,0,0.8},accent={0,1,1,1},text={1,1,1,1}},Backdrop=function(f,c) f.skin=c end}
Questline={UI=UI,db={maxHeight=0.8,selZone='The Barrens',totalShown=true}}
A.db={displayMode='blizzard',defaultTrackerLayout='tabs',trackerTab='objectives',combatAutoHide=true}
A:NormalizeSavedSettings();A.members={};A.window=widget()
function A:ReleaseNativeCombatControl() end
local builds=0
function A:BuildTrackerEntries() builds=builds+1;return {{kind='quest',title='Quest sample'}},1 end
function A:RenderTrackerSidebar(entries,count) assert(count==1);self.sidebar.contentHeight=420;self:SizeTrackerSidebar() end
local P={};assert(loadfile('qa/companions/PartyQuestlineForever/Core.lua'))('PartyQuestlineForever',P)
PartyQuestlineForeverDB={tab='objectives'};P.db=PartyQuestlineForeverDB
P:Tick();assert(P.ready and not P.lastError,P.lastError)
assert(P.bar.shown and not A.sidebar.shown,'solo tabs not reachable')
assert(A.sidebar.parent==UI.frame and native.parent==UIParent,'foreign root was reparented')
assert(not A:NativeTrackerWritesAllowed() and not A:NativeCombatControlsAllowed())
P:Select('party');assert(not P.lastError,P.lastError)
assert(A.sidebar.shown and not UI.list.shown and not UI.totalPanel.shown and builds==1)
assert(UI.zoneTitle.text=='PARTY QUESTS' and UI.frame.height==30+A.sidebar.height)
for i=1,12 do UI:Render();assert(not UI.list.shown and not UI.totalPanel.shown and not UI.empty.shown and not UI.stubs[1].shown,'native render flashed objectives') end
assert(builds==1,'unnecessary quest rebuild')
UI.frame.width=380;A:TrackerIntegrationTick();assert(A.sidebar.width==380 and builds==2)
UI.frame.scale=0.7;assert(A.sidebar.parent==UI.frame and A.sidebar.scale==1,'scale inheritance broken')
locked=true;P:Select('objectives');assert(P.pending=='objectives' and P:IsParty())
A:TrackerIntegrationTick();assert(A.sidebar.viewCollapsed and not A.sidebar.scroll.shown)
A:SetViewCollapsed(false);assert(A.sidebar.scroll.shown,'combat manual expand failed')
P:Select('party');assert(P.pending==nil,'switch-back did not cancel queued change')
P:Select('objectives');locked=false;A:TrackerIntegrationTick()
assert(not P:IsParty() and not A.sidebar.shown and UI.list.shown and UI.totalPanel.shown)
assert(Questline.db.selZone=='The Barrens' and Questline.db.totalShown,'Questline preferences changed')
A:SetViewShown(true);assert(P:IsParty() and A.sidebar.shown)
locked=true;A:TrackerIntegrationTick();locked=false;A:TrackerIntegrationTick();assert(not A.sidebar.viewCollapsed,'combat collapse persisted')
UI.frame:Hide();assert(not A.sidebar:IsVisible(),'party pane survived minimization')
A:ToggleTabbedTracker();assert(UI.frame.shown and not P:IsParty(),'minimap toggle failed')
assert(A.db.trackerTab=='objectives' and A.db.defaultTrackerLayout=='tabs','base view preferences overwritten')
assert(not PartyQuestsForeverAPI.RegisterTrackerPlugin('OtherCompanion',1),'companion conflict accepted')
assert(wraps==0,'native secure scripts wrapped')
print('PASS: one PQF engine; independent saved tab; shared Questline viewport; render suppression; size and scale inheritance; queued/cancelled combat switches; combat collapse/restore; minimize/toggle; native roots and saved layout untouched')
