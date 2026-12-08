local frames={}
local function frame(parent)
 local f={parent=parent,scripts={},visible=true,width=300,height=400,left=1500,right=1800}
 function f:SetScript(k,v) self.scripts[k]=v end
 function f:HookScript(k,v) local old=self.scripts[k];self.scripts[k]=function(...) if old then old(...) end;v(...) end end
 function f:IsVisible() return self.visible end
 function f:Show() self.visible=true end
 function f:Hide() self.visible=false end
 function f:SetWidth(v) self.width=v end
 function f:SetHeight(v) self.height=v end
 function f:GetWidth() return self.width end
 function f:GetHeight() return self.height end
 function f:GetLeft() return self.left end
 function f:GetRight() return self.right end
 function f:GetParent() return self.parent end
 function f:ClearAllPoints() self.point=nil end
 function f:SetPoint(...) self.point={...} end
 function f:SetText(v) self.text=v end
 function f:GetStringHeight() return math.max(12,math.min(32,math.ceil(#(self.text or '')/40)*12)) end
 function f:CreateFontString() return frame(self) end
 for _,key in ipairs({'SetJustifyH','SetWordWrap','SetFont','SetTextColor','SetFrameStrata','EnableMouse','SetClampedToScreen','SetBackdrop','SetBackdropColor','SetBackdropBorderColor','SetMaxLines'}) do f[key]=function() end end
 frames[#frames+1]=f;return f
end
UIParent=frame();UIParent.width=1920;UIParent.height=1080
CreateFrame=function(_,__,parent) return frame(parent) end
local shift,ctrl,alt=false,false,false
IsShiftKeyDown=function() return shift end
IsControlKeyDown=function() return ctrl end
IsAltKeyDown=function() return alt end
local A={db={},own={},members={},questChainTitles={[1]='Same Name',[2]='Same Name',[3]='Finish'},questRequirements={[1]={'Collect items'},[2]={'Deliver items'}},questEligibility={
 [1]={next=2},[2]={any={1},next=3},[3]={any={2}},
 [10]={next=11},[11]={next=10},[20]={next=21},[21]={uncertain=true},
 [30]={},[31]={any={30}},[32]={any={30}},[40]={all={31,32}},
}}
function A:DisplayText(s) return tostring(s or '') end
function A.secret() return false end
assert(loadfile('QuestChains.lua'))('SimplyPartyQuests',A)
local c=A:BuildQuestChain(2)
assert(c.linear and #c.ids==3 and c.position==2 and c.ids[1]==1 and c.ids[3]==3,'same-name chain lost ID identity/order')
assert(not A:BuildQuestChain(10).linear,'cycle presented as a numbered linear chain')
assert(not A:BuildQuestChain(40).linear,'branches presented as a single mandatory sequence')
assert(not A:BuildQuestChain(20).linked,'uncertain correction shown as verified chain')
assert(not A:BuildQuestChain(999).linked,'unknown quest given invented links')
assert(A:QuestChainModifier()=='SHIFT' and not A:QuestChainKeyDown())
shift=true;assert(A:QuestChainKeyDown());A.db.questChainModifier='CTRL';assert(not A:QuestChainKeyDown());ctrl=true;assert(A:QuestChainKeyDown())
A.db.questChainModifier='ALT';assert(not A:QuestChainKeyDown());alt=true;assert(A:QuestChainKeyDown())
A.db.questChainModifier='OFF';assert(not A:QuestChainKeyDown());A.db.questChainModifier='ALWAYS';assert(A:QuestChainKeyDown())
A.own[2]={};A.members.ty={name='Ty',quests={[2]={}}}
assert(A:QuestChainHolders(2,'ty')=='Ty' and A:QuestChainHolders(1,'ty')=='','guessed earlier completion or mixed owner')
local pane=frame(UIParent);local row=frame(pane)
A:BindQuestChainHover(row,2,'ty',pane);row.scripts.OnEnter(row)
local t=A.chainTooltip
assert(t and t.visible and t.width==300 and t.point[1]=='TOPRIGHT' and t.point[2]==pane,'default did not dock left of pane')
local joined='';for _,line in ipairs(t.lines) do if line.visible then joined=joined..(line.text or '') end end
assert(joined:find('#1',1,true) and joined:find('#2',1,true) and joined:find('Deliver items',1,true),'duplicate titles lack IDs/objective context')
local container=frame();local anchors=0
GameTooltip_SetDefaultAnchor=function(tip,parent) anchors=anchors+1;tip:SetOwner(parent,'ANCHOR_NONE');tip:SetPoint('BOTTOMLEFT',container) end
A.db.questChainPosition='tooltip';A:UpdateQuestChainTooltip()
assert(anchors==1 and t.point[2]==container,'tooltip option ignored game anchor')
container.left=500;A:UpdateQuestChainTooltip();assert(anchors==2 and t.point[2]==container,'moved tooltip container not followed')
A.db.questChainModifier='SHIFT';shift=false;A:UpdateQuestChainTooltip();assert(not t.visible and A.chainHover,'modifier release lost hover context')
shift=true;A:UpdateQuestChainTooltip();assert(t.visible,'modifier press while stationary did not show tooltip')
A:BindQuestChainHover(row,nil);assert(not t.visible and not A.chainHover,'pooled heading retained prior quest tooltip')
A:BindQuestChainHover(row,2,'ty',pane);row.scripts.OnEnter(row);row.scripts.OnHide(row);assert(not A.chainHover and not t.visible)
for i=100,220 do A.questEligibility[i]={next=i+1} end
A.chainGraph=nil;c=A:BuildQuestChain(150);assert(c.truncated and #c.ids<=80,'unbounded graph traversal')
print('PASS: ID-based same-title chains, branch/cycle/uncertainty guards, bounded traversal, owner positions, all modifier modes, compact pane/default-container anchors and pooled hover cleanup')
