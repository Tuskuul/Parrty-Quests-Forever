local frames={}
local now=0
local mouseFoci={}
GetMouseFoci=function() return mouseFoci end
local function mouseScript(key,callback)
 return function(self,...)
  if key=='OnEnter' then mouseFoci={self}
  elseif key=='OnLeave' and mouseFoci[1]==self then mouseFoci={} end
  return callback(self,...)
 end
end
GetTime=function() return now end
local function frame(parent)
 local f={parent=parent,scripts={},visible=true,width=300,height=400,left=1500,right=1800}
 function f:SetScript(k,v) self.scripts[k]=v and mouseScript(k,v) end
 function f:HookScript(k,v) local old=self.scripts[k];self.scripts[k]=mouseScript(k,function(...) if old then old(...) end;v(...) end) end
 function f:IsVisible() return self.visible end
 function f:Show() self.visible=true end
 function f:Hide() self.visible=false end
 function f:SetWidth(v) self.width=v end
 function f:SetSize(w,h) self.width=w;self.height=h end
 function f:SetHeight(v) self.height=v end
 function f:GetWidth() return self.width end
 function f:GetHeight() return self.height end
 function f:GetLeft() return self.left end
 function f:GetRight() return self.right end
 function f:GetParent() return self.parent end
 function f:ClearAllPoints() self.point=nil end
 function f:SetPoint(...) self.point={...} end
 function f:SetText(v) self.text=v end
 function f:GetStringHeight()
  local text=(self.text or ''):gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r','')
  local size=self.fontSize or 13
  return math.max(size,math.ceil(#text*size*0.5/math.max(1,self.width))*size)
 end
 function f:SetScrollChild(child) self.scrollChild=child end
 function f:SetVerticalScroll(value) self.offset=value end
 function f:GetVerticalScroll() return self.offset or 0 end
 function f:EnableMouse(v) self.mouseEnabled=v end
 function f:EnableMouseWheel(v) self.wheelEnabled=v end
 function f:IsMouseOver() return self.mouseOver==true end
 function f:CreateFontString() return frame(self) end
 for _,key in ipairs({'SetJustifyH','SetWordWrap','SetFont','SetTextColor','SetFrameStrata','SetClampedToScreen','SetBackdrop','SetBackdropColor','SetBackdropBorderColor','SetMaxLines'}) do f[key]=function() end end
 function f:SetMaxLines(n) self.maxLines=n end
 function f:SetFont(_,size) self.fontSize=size end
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
assert(A:QuestChainHolders(2,'ty')=='You, Ty' and A:QuestChainHolders(1,'ty')=='','omitted observer/other holders or guessed earlier completion')
-- Party positions compare everyone even when hovering one member's row.
A.members.other={name='Other',quests={[3]={}}}
local positions=A:QuestChainPositions(c)
assert(positions[1].name=='You' and positions[1].text=='Step 2/3')
assert(positions[2].name=='Other' and positions[2].text=='Step 3/3')
assert(positions[3].name=='Ty' and positions[3].text=='Step 2/3')
A.members.other.quests={[1]={},[3]={}}
positions=A:QuestChainPositions(c);assert(positions[2].text=='Steps 1, 3/3','multiple active steps collapsed to a guessed furthest step')
A.members.other.quests={};positions=A:QuestChainPositions(c);assert(positions[2].text=='No known active step','absence mislabeled as completion')
A.members.other=nil
A.own[999]={};local unknown=A:QuestChainPositions(A:BuildQuestChain(999));assert(unknown[1].text=='Active: #999','missing chain metadata presented as step 1/1');A.own[999]=nil
local pane=frame(UIParent);local row=frame(pane)
A:BindQuestChainHover(row,2,'ty',pane);row.scripts.OnEnter(row)
local t=A.chainTooltip
assert(t and t.visible and t.width==300 and t.point[1]=='TOPRIGHT' and t.point[2]==pane,'default did not dock left of pane')
local joined='';for _,line in ipairs(t.lines) do if line.visible then joined=joined..(line.text or '') end end
local named=A:QuestChainTooltipEntries(c,2);local found=false
for i,entry in ipairs(named) do
 if entry.text:find('You:',1,true) then
  assert(entry.role=='player' and named[i+1].text:find('Same Name #2',1,true),'player/quest rows are not clearly grouped')
  found=true
 end
end
assert(found)
assert(positions[1].details[1].title=='Same Name #2' and positions[1].details[1].objective=='Deliver items','same-name active quest lacks identity/objective')
assert(joined:find('You:',1,true) and joined:find('Ty:',1,true) and joined:find('Step 2/3',1,true),'party comparison missing from member hover')
assert(joined:find('#1',1,true) and joined:find('#2',1,true) and joined:find('Deliver items',1,true),'duplicate titles lack IDs/objective context')
local container=frame();local anchors=0
GameTooltip_SetDefaultAnchor=function(tip,parent) anchors=anchors+1;tip:SetOwner(parent,'ANCHOR_NONE');tip:SetPoint('BOTTOMLEFT',container) end
A.db.questChainPosition='tooltip';A:UpdateQuestChainTooltip()
assert(anchors==1 and t.point[2]==container,'tooltip option ignored game anchor')
container.left=500;A:UpdateQuestChainTooltip();assert(anchors==2 and t.point[2]==container,'moved tooltip container not followed')
A.db.questChainModifier='SHIFT';shift=false;A:UpdateQuestChainTooltip();assert(not t.visible and A.chainHover,'modifier release lost hover context')
shift=true;A:UpdateQuestChainTooltip();assert(t.visible,'modifier press while stationary did not show tooltip')
A:BindQuestChainHover(row,nil);assert(not t.visible and not A.chainHover,'pooled heading retained prior quest tooltip')
A:BindQuestChainHover(row,2,'ty',pane);row.scripts.OnEnter(row);row:Hide();A:UpdateQuestChainTooltip();assert(not A.chainHover and not t.visible);row:Show()
for i=100,220 do A.questEligibility[i]={next=i+1} end
A.chainGraph=nil;c=A:BuildQuestChain(150);assert(c.truncated and #c.ids<=80,'unbounded graph traversal')
-- Real bundled data: explicit chain links win over sibling unlock prerequisites.
local B={own={[604]={}},members={yuri={name='Yuri',quests={[597]={}}}},db={}}
for _,file in ipairs({'QuestEligibility.lua','QuestChainData.lua','QuestChainTitles.lua','QuestChains.lua'}) do assert(loadfile(file))('SimplyPartyQuests',B) end
function B:DisplayText(s) return tostring(s or '') end
local blood=B:BuildQuestChain(604)
assert(blood.linear and #blood.ids==5 and blood.position==4,'explicit chain diluted by sibling unlocks')
for i,id in ipairs({595,597,599,604,608}) do assert(blood.ids[i]==id) end
positions=B:QuestChainPositions(blood)
assert(positions[1].text=='Step 4/5' and positions[2].text=='Step 2/5')
-- A different chain verifies this is a general graph rule, not a quest-ID fix.
B.own={[13]={}};B.members.yuri.quests={[12]={}}
local militia=B:BuildQuestChain(13)
assert(militia.linear and #militia.ids==3 and militia.position==2)
positions=B:QuestChainPositions(militia)
assert(positions[1].text=='Step 2/3' and positions[2].text=='Step 1/3')
-- Green Hills parent parts stay together without pulling in Tiger/Raptor siblings.
B.own={[338]={},[196]={}}
B.members.yuri.quests={[338]={},[187]={},[191]={},[194]={},[339]={}}
local green=B:BuildQuestChain(338);local linked={}
for _,id in ipairs(green.ids) do linked[id]=true end
assert(not green.linear and green.hasParts and linked[338] and linked[339] and linked[342])
assert(not linked[185] and not linked[187] and not linked[191] and not linked[196],'shared hub expanded into unrelated sibling chains')
positions=B:QuestChainPositions(green)
assert(#positions[1].details==1 and positions[1].details[1].title=='The Green Hills of Stranglethorn')
assert(#positions[2].details==2 and positions[2].details[2].title=='Chapter I','chapter status lost')
local chapter=B:BuildQuestChain(339);local chapterIDs={};for _,id in ipairs(chapter.ids) do chapterIDs[id]=true end
assert(chapter.hasParts and chapterIDs[338] and chapterIDs[340] and chapterIDs[342] and not chapterIDs[185],'chapter hover lost sibling parts or included unrelated hub quests')
-- Five-player, smaller UI-space layout keeps the comparison inside the tooltip.
UIParent.height=768
A.members={ty={name='Ty Plagueshield',quests={[2]={}}}}
for i=1,3 do A.members['member'..i]={name='Long Party Member '..i,quests={[2]={}}} end
A.db.questChainModifier='ALWAYS';A:BindQuestChainHover(row,2,'ty',pane);row.scripts.OnEnter(row)
assert(A.chainTooltip.height<=768*0.65 and A.chainTooltip.width<=300)
assert(A.chainTooltip.scroll.scrollChild==A.chainTooltip.child and A.chainTooltip.child.parent==A.chainTooltip.scroll,'content is not clipped by a scroll viewport')
local allText=''
for _,label in ipairs(A.chainTooltip.lines) do
 if label.visible then
  allText=allText..label.text
  local bottom=-(label.point[5] or 0)+label:GetStringHeight()
  assert(bottom<=A.chainTooltip.contentHeight,'text extends below scroll content bounds')
 end
end
for _,name in ipairs({'You:','Ty Plagueshield:','Long Party Member 1:','Long Party Member 2:','Long Party Member 3:'}) do
 assert(allText:find(name,1,true),'compact layout omitted a player comparison: '..name)
end
-- Long chains render every retained step; wheel and native scrollbar offsets
-- survive ordinary refreshes instead of resetting on every tooltip tick.
A:BindQuestChainHover(row,150,nil,pane);row.scripts.OnEnter(row)
t=A.chainTooltip
assert(t.maxScroll>0 and t.mouseEnabled and t.scroll.wheelEnabled,'long chain is not interactively scrollable')
local chain=A:BuildQuestChain(150);local entries=A:QuestChainTooltipEntries(chain,150);local quests=0
for _,entry in ipairs(entries) do if entry.role=='quest' or entry.role=='current' then quests=quests+1 end end
assert(quests==#chain.ids,'long chain steps were condensed away')
A:ScrollQuestChain(-2);assert(t.scroll:GetVerticalScroll()==96)
A:UpdateQuestChainTooltip();assert(t.scroll:GetVerticalScroll()==96,'normal tick reset scrolling')
t.scroll:SetVerticalScroll(37.5);A:UpdateQuestChainTooltip();assert(t.scroll:GetVerticalScroll()==37.5,'native scrollbar offset was reset')
t.scroll:SetVerticalScroll(96);A.own[150]={};A:UpdateQuestChainTooltip();assert(t.scroll:GetVerticalScroll()==96,'live party data refresh reset scrolling')
row.mouseOver=true;local context=A.chainHover;A:BindQuestChainHover(row,150,nil,pane);A:UpdateQuestChainTooltip()
assert(A.chainHover==context and t.scroll:GetVerticalScroll()==96,'same-row redraw reset the hover context')
row.chainQuestID=nil;row.chainOwnerGuid=nil;row:Hide();row:Show();A:BindQuestChainHover(row,150,nil,pane);A:UpdateQuestChainTooltip()
assert(A.chainHover==context and t.scroll:GetVerticalScroll()==96,'standalone hide/rebind redraw reset scrolling')
row.mouseOver=false
A:ScrollQuestChain(-100000);assert(t.scroll:GetVerticalScroll()==t.maxScroll)
A:ScrollQuestChain(100000);assert(t.scroll:GetVerticalScroll()==0)
-- Crossing the small gap into the tooltip keeps it alive; release dismisses.
row.scripts.OnLeave(row);now=now+0.4;t.mouseOver=true;t.scripts.OnEnter(t);A:UpdateQuestChainTooltip()
now=now+2;A:UpdateQuestChainTooltip();assert(t.visible and A.chainHover,'tooltip closed while scrolling over it')
A.db.questChainModifier='SHIFT';shift=false;A:UpdateQuestChainTooltip();assert(not A.chainHover and not t.visible,'modifier release did not dismiss interactive panel')
shift=true;A:BindQuestChainHover(row,150,nil,pane);row.scripts.OnEnter(row);row.scripts.OnLeave(row)
t.mouseOver=false;now=now+1.1;A:UpdateQuestChainTooltip();assert(not A.chainHover and not t.visible,'hover panel stayed open after leaving both areas')
-- Moving to another quest starts at the top; closing the source dismisses it.
A:BindQuestChainHover(row,2,nil,pane);row.scripts.OnEnter(row);assert(t.scroll:GetVerticalScroll()==0)
row:Hide();A:UpdateQuestChainTooltip();assert(not A.chainHover and not t.visible)
-- Relative badges use the corrected progression and actual active IDs.
local arugal=B:BuildQuestChain(99)
assert(arugal.linear and #arugal.ids==6 and arugal.ids[1]==421 and arugal.ids[6]==98298,'corrected Arugal chain was discarded by acceptance uncertainty')
B.own={[423]={}};B.members.yuri.quests={[99]={}}
positions=B:QuestChainPositions(arugal)
assert(positions[2].comparison.state=='ahead' and positions[2].comparison.delta==2 and positions[2].comparison.label=='2 steps ahead')
B.members.yuri.quests={[422]={}};positions=B:QuestChainPositions(arugal)
assert(positions[2].comparison.label=='1 step behind')
B.members.yuri.quests={[423]={}};positions=B:QuestChainPositions(arugal)
assert(positions[2].comparison.label=='Same point')
B.members.yuri.quests={[98298]={}};positions=B:QuestChainPositions(arugal)
assert(positions[2].details[1].title:find("Arugal's Folly",1,true) and positions[2].comparison.label=='3 steps ahead','Forever-added step not ranked/named')
local labels=B:QuestChainTooltipEntries(arugal,99);local badge=false
for _,entry in ipairs(labels) do if entry.role=='player' and entry.text:find('[3 steps ahead]',1,true) then badge=true end end
assert(badge,'relative badge omitted from player heading')
B.members.yuri.quests={};assert(not B:QuestChainPositions(arugal)[2].comparison,'absence guessed as before/after the player')
B.members.yuri.quests={[99]={}};B.members.yuri.connected=false
assert(not B:QuestChainPositions(arugal)[2].comparison,'offline cached state claimed a live relative position')
B.members.yuri.connected=true
B.own={[423]={},[424]={}};B.members.yuri.quests={[99]={}}
assert(B:QuestChainPositions(arugal)[2].comparison.label=='1 step ahead','multiple active entries did not use furthest known stage')
-- Parallel parts occupy the same progression stage, rather than an ID order.
B.own={[339]={}};B.members.yuri.quests={[341]={}}
local parts=B:BuildQuestChain(338)
assert(B:QuestChainPositions(parts)[2].comparison.label=='Same point','parallel chapters were given an invented direction')
print('PASS: all-party comparison, explicit-chain priority, multiple active steps, real chain regressions; ID-based same-title chains, branch/cycle/uncertainty guards, bounded traversal, owner positions, all modifier modes, compact pane/default-container anchors and pooled hover cleanup')
-- Chat snapshots compare the actual viewer with a publisher outside the party.
B.own={[423]={}};B.members.yuri.quests={[98298]={}}
local ownBefore,membersBefore=B.own,B.members
local snapshot={owner='Publisher-Realm',quests={[99]={title="Arugal's Folly"}},created=123}
positions=B:QuestChainPositions(arugal,snapshot)
assert(#positions==2 and positions[2].name=='Publisher-Realm' and positions[2].comparison.label=='2 steps ahead')
assert(B:SharedQuestChainComparison(99).label=='2 steps behind','recipient badge reversed the viewer perspective')
assert(B:QuestChainHolders(99,snapshot)=='Publisher-Realm','snapshot holder omitted or current party leaked in')
B.own={[98298]={}};assert(B:SharedQuestChainComparison(99).label=='1 step ahead','second viewer reused sender comparison')
B.own={[99]={}};assert(B:SharedQuestChainComparison(99).label=='Same point')
B.own={};assert(not B:SharedQuestChainComparison(99),'absent quest guessed as behind')
B.own=ownBefore;B.ownReadError=true;assert(not B:SharedQuestChainComparison(99),'unreadable own log used for badge');B.ownReadError=nil
assert(B.own==ownBefore and B.members==membersBefore and snapshot.quests[99] and not snapshot.quests[423],'snapshot comparison mutated logs')
local entries=B:QuestChainTooltipEntries(arugal,99,snapshot)
local publisher=false
for _,entry in ipairs(entries) do
 assert(not entry.text:find('Yuri',1,true),'party state leaked into external snapshot hover')
 if entry.role=='player' and entry.text:find('Publisher-Realm',1,true) then publisher=true end
end
assert(publisher,'publisher missing from shared hover')
-- Reusing one row for the same quest in another snapshot dismisses old context.
row:Show();A:BindQuestChainHover(row,2,nil,pane,snapshot);row.scripts.OnEnter(row)
assert(A.chainHover.snapshot==snapshot)
local another={owner='Someone else',quests={[2]={}}}
A:BindQuestChainHover(row,2,nil,pane,another);assert(not A.chainHover or A.chainHover.snapshot==another,'old publisher context survived pooled row reuse')
row.scripts.OnEnter(row);assert(A.chainHover.snapshot==another)
print('PASS: recipient-relative shared badges, external snapshot owner/holders, unknown/unreadable guards, no source mutation and pooled snapshot identity')

-- Bag overlap and missing OnLeave must never reactivate stale quest data.
A:HideQuestChainTooltip();row:Show();A.db.questChainModifier='SHIFT';shift=false
A:BindQuestChainHover(row,2,nil,pane);row.scripts.OnEnter(row)
assert(A.chainHover and not t.visible,'unmodified row hover should wait for Shift')
local bagItem=frame(UIParent);mouseFoci={bagItem};row.mouseOver=true
shift=true;A:UpdateQuestChainTooltip()
assert(not A.chainHover and not t.visible,'Shift over bags activated stale quest without OnLeave')
A:BindQuestChainHover(row,2,nil,pane)
assert(not A.chainHover,'redraw geometrically hovered a covered quest row')
-- Releasing then pressing modifiers over a bag never revives an old panel.
mouseFoci={row};row.scripts.OnEnter(row);assert(t.visible)
shift=false;A:UpdateQuestChainTooltip();assert(not t.visible)
mouseFoci={bagItem};shift=true;A:UpdateQuestChainTooltip()
assert(not A.chainHover and not t.visible)
-- A hidden tooltip's rectangle cannot keep stale state alive.
mouseFoci={row};shift=false;row.scripts.OnEnter(row);t.mouseOver=true
mouseFoci={bagItem};shift=true;A:UpdateQuestChainTooltip()
assert(not A.chainHover and not t.visible,'hidden tooltip retained unrelated cursor focus')
t.mouseOver=false
-- True focus still opens after a stationary modifier press and covers children.
shift=false;mouseFoci={row};row.scripts.OnEnter(row)
shift=true;A:UpdateQuestChainTooltip();assert(t.visible)
local scrollThumb=frame(t.scroll);mouseFoci={scrollThumb};row.scripts.OnLeave(row)
now=now+2;A:UpdateQuestChainTooltip();assert(t.visible,'scrollbar child focus did not retain open chain')
shift=false;A:UpdateQuestChainTooltip();assert(not A.chainHover and not t.visible)
-- Non-Shift modes obey the same current-focus requirement.
for _,mode in ipairs({'CTRL','ALT','ALWAYS'}) do
 A.db.questChainModifier=mode;ctrl=false;alt=false;mouseFoci={row};row.scripts.OnEnter(row)
 mouseFoci={bagItem};ctrl=true;alt=true;now=now+2;A:UpdateQuestChainTooltip()
 if A.chainHover then now=now+2;A:UpdateQuestChainTooltip() end
 assert(not A.chainHover and not t.visible,'unrelated focus retained '..mode..' panel')
end
print('PASS: missed leave, covered rows, hidden panel, unrelated modifier activation, stationary hover and scrollbar-child focus')

-- Missing/forbidden focus information fails closed; older focus APIs work.
local currentFoci=GetMouseFoci
GetMouseFoci=function() error('focus temporarily unavailable') end
assert(not A:QuestChainHasMouseFocus(row),'failed focus query guessed a hover')
GetMouseFoci=function() return {} end
assert(not A:QuestChainHasMouseFocus(row),'empty focus guessed a hover')
local forbidden=frame();function forbidden:GetParent() error('forbidden frame') end
GetMouseFoci=function() return {forbidden} end
assert(not A:QuestChainHasMouseFocus(row),'forbidden focus parent escaped guard')
GetMouseFoci=nil;GetMouseFocus=function() return row end
assert(A:QuestChainHasMouseFocus(row),'legacy focus API could not identify row')
GetMouseFocus=nil
function row:IsMouseMotionFocus() return true end
assert(A:QuestChainHasMouseFocus(row),'motion-focus fallback could not identify row')
function row:IsMouseMotionFocus() return false end
row.mouseOver=true
assert(not A:QuestChainHasMouseFocus(row),'geometric hit overrode motion focus')
GetMouseFoci=currentFoci
