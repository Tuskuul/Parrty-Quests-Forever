local now=100
GetTime=function() return now end
local units={party1="ty",party2="flair",party3="other",party4="native"}
UnitGUID=function(unit) return units[unit] end
local A={members={}}
function A.public(value,kind) return type(value)==kind end
function A:DisplayText(value) return value end
assert(loadfile('QuestLogSharePicker.lua'))('SimplyPartyQuests',A)
local function member(guid,unit,name,quests,at)
 A.members[guid]={unit=unit,name=name,quests=quests,syncedAt=at,connected=true}
end
member('ty','party1','Ty Plagueshield',{},100)
member('flair','party2','Flair Stormbranch',{[101]={}},100)
member('other','party3','Ty Ashborne',{},100)
member('native','party4','Native Only',{},nil)
local names,text=A:QuestShareMissingMembers(101)
assert(#names==2 and text=='Missing: Ty Ashborne, Ty Plagueshield','ambiguous short names not expanded')
A.members.other.quests[101]={}
names,text=A:QuestShareMissingMembers(101)
assert(#names==1 and names[1]=='Ty Plagueshield' and text=='Missing: Ty','wrong missing roster or shorthand')
A.members.ty.quests[101]={}
names,text=A:QuestShareMissingMembers(101)
assert(#names==0 and text=='','unnecessary status when everyone has the quest')
A.members.ty.quests={};now=221
assert(select(2,A:QuestShareMissingMembers(101))=='','stale log treated as absence')
now=100;A.members.ty.syncedAt=101
assert(select(2,A:QuestShareMissingMembers(101))=='','future timestamp treated as current')
A.members.ty.syncedAt=100;A.members.ty.connected=false
assert(select(2,A:QuestShareMissingMembers(101))=='','offline member treated as missing')
A.members.ty.connected=true;units.party1='replacement'
assert(select(2,A:QuestShareMissingMembers(101))=='','reused unit token attributed to old member')
units.party1='ty'
local function label(height)
 return {GetStringHeight=function() return height end,SetText=function(self,t) self.text=t end,
 SetShown=function(self,v) self.shown=v end}
end
local row={caption=label(28),partyStatus=label(14),ClearAllPoints=function() end,
 SetPoint=function() end,SetHitRectInsets=function(self,_,__,___,bottom) self.bottom=bottom end}
local child={SetHeight=function(self,h) self.height=h end}
A.questSharePicker={scope='offer',quests={{id=101}},rows={row},child=child,selected={[101]=true}}
A:RefreshQuestShareMissingMembers()
assert(row.partyStatus.text=='Missing: Ty' and row.partyStatus.shown and #row.missingNames==1)
assert(child.height==62 and row.bottom==-36,'wrapped title/status rows overlap or cannot be hovered')
A.members.ty.quests[101]={};A:RefreshQuestShareMissingMembers()
assert(not row.partyStatus.shown and #row.missingNames==0 and child.height==44)
assert(A.questSharePicker.selected[101],'status refresh changed selection')
print('PASS: missing-only shorthand, full names, ambiguous names, current synced logs, stale/offline/unit-reuse rejection and live row reflow without selection changes')
