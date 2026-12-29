local _,A=...
local function valid(id) return type(id)=="number" and id>0 and id%1==0 end
function A:QuestChainGraph()
    if self.chainGraph then return self.chainGraph end
    local g={}
    local data=self.questChainData or self.questEligibility or {}
    local function node(id) g[id]=g[id] or {before={},after={},chainBefore={},chainAfter={},parts={}};return g[id] end
    local function edge(a,b,explicit,part)
        if not valid(a) or not valid(b) or a==b then return end
        local ra,rb=data[a],data[b]
        if (ra and ra.uncertain) or (rb and rb.uncertain) then return end
        node(a).after[b]=true;node(b).before[a]=true
        if explicit then node(a).chainAfter[b]=true;node(b).chainBefore[a]=true end
        if part then node(a).parts[b]=true end
    end
    for id,r in pairs(data) do
        if not r.uncertain then
            if valid(r.next) then edge(id,r.next,true) end
            if valid(r.parent) then edge(r.parent,id,false,true) end
            for _,key in ipairs({"all","any"}) do
                for _,previous in ipairs(r[key] or {}) do edge(previous,id) end
            end
        end
    end
    self.chainGraph=g;return g
end
local function sorted(set)
    local out={};for id in pairs(set or {}) do out[#out+1]=id end;table.sort(out);return out
end
function A:BuildQuestChain(id)
    local g=self:QuestChainGraph();local set={[id]=true};local queue={id};local truncated=false
    -- Explicit nextQuestInChain links identify the chain; prerequisite-only
    -- side quests unlocked by its first step do not become numbered stages.
    local n=g[id]
    local explicit=n and (next(n.chainBefore)~=nil or next(n.chainAfter)~=nil)
    local function rawSides(q)
        local node=g[q]
        if not node then return {},{} end
        if explicit then return node.chainBefore,node.chainAfter end
        return node.before,node.after
    end
    -- Parent/part metadata is a real quest family, unlike a shared quest-hub
    -- prerequisite. Include sibling parts when hovering any chapter.
    if not explicit then
        local family={id};local at=1
        while at<=#family do
            local q=family[at];at=at+1
            local linked={}
            for child in pairs((g[q] or {}).parts or {}) do linked[child]=true end
            local parent=((self.questChainData or self.questEligibility or {})[q] or {}).parent
            if valid(parent) and g[parent] and g[parent].parts[q] then linked[parent]=true end
            for _,other in ipairs(sorted(linked)) do
                if not set[other] then
                    if #queue>=80 then truncated=true
                    else set[other]=true;queue[#queue+1]=other;family[#family+1]=other end
                end
            end
        end
    end
    local seeds={};for _,q in ipairs(queue) do seeds[#seeds+1]=q end
    -- Walk ancestors and descendants independently. Turning around at an
    -- ancestor incorrectly includes unrelated sibling quests at the same hub.
    for _,direction in ipairs({"before","after"}) do
        local pending,visited={},{};local at=1
        for _,q in ipairs(seeds) do pending[#pending+1]=q;visited[q]=true end
        while at<=#pending do
            local before,after=rawSides(pending[at]);at=at+1
            for _,other in ipairs(sorted(direction=="before" and before or after)) do
                if not visited[other] then
                    visited[other]=true
                    if set[other] or #queue<80 then
                        if not set[other] then set[other]=true;queue[#queue+1]=other end
                        pending[#pending+1]=other
                    else truncated=true end
                end
            end
        end
    end
    local function sides(q)
        local before,after=rawSides(q);local a,b={},{}
        for key in pairs(before) do if set[key] then a[key]=true end end
        for key in pairs(after) do if set[key] then b[key]=true end end
        return a,b
    end
    local simple=not truncated;local root;local hasParts=false
    for q in pairs(set) do
        local before,after=sides(q)
        if not explicit then for child in pairs((g[q] or {}).parts or {}) do if set[child] then simple=false;hasParts=true end end end
        if #sorted(before)>1 or #sorted(after)>1 then simple=false end
        if not next(before) then if root then simple=false end;root=q end
    end
    local ordered,seen={},{}
    if simple and root then
        while root and not seen[root] do
            seen[root]=true;ordered[#ordered+1]=root
            local _,after=sides(root);root=next(after)
        end
        if #ordered~=#queue then simple=false end
    else simple=false end
    if not simple then
        -- Show dependencies before their children; quest IDs are only a stable
        -- tie breaker, not an invented sequence for branches/parts.
        ordered={};local remaining={};local ready={}
        for q in pairs(set) do local before=sides(q);remaining[q]=#sorted(before);if remaining[q]==0 then ready[#ready+1]=q end end
        table.sort(ready)
        while #ready>0 do
            local q=table.remove(ready,1);ordered[#ordered+1]=q
            local _,after=sides(q)
            for _,child in ipairs(sorted(after)) do
                remaining[child]=remaining[child]-1
                if remaining[child]==0 then ready[#ready+1]=child;table.sort(ready) end
            end
        end
        local emitted={};for _,q in ipairs(ordered) do emitted[q]=true end
        for _,q in ipairs(sorted(set)) do if not emitted[q] then ordered[#ordered+1]=q end end
    end
    local position=1;for i,q in ipairs(ordered) do if q==id then position=i end end
    return {ids=ordered,position=position,linear=simple,truncated=truncated,linked=#ordered>1,hasParts=hasParts}
end
function A:QuestChainModifier()
    local value=self.db and self.db.questChainModifier
    if value=="CTRL" or value=="ALT" or value=="ALWAYS" or value=="OFF" then return value end
    return "SHIFT"
end
function A:QuestChainKeyDown()
    local key=self:QuestChainModifier()
    if key=="ALWAYS" then return true end
    if key=="OFF" then return false end
    local fn=key=="SHIFT" and IsShiftKeyDown or key=="CTRL" and IsControlKeyDown or IsAltKeyDown
    if type(fn)~="function" then return false end
    local ok,value=pcall(fn);return ok and not self.secret(value) and value==true
end
function A:QuestChainTitle(id,snapshot)
    local own=self.own[id]
    local title=own and own.title
    if not title then
        for _,m in pairs(self.members) do if m.quests and m.quests[id] and m.quests[id].title then title=m.quests[id].title;break end end
    end
    title=title or (snapshot and snapshot.quests and snapshot.quests[id] and snapshot.quests[id].title)
    title=title or (self.questChainTitles or {})[id]
    if not title and self.QuestTitle then title=self:QuestTitle(id) end
    return self:DisplayText(title or (self.questChainTitles or {})[id] or ("Quest #"..id))
end
function A:QuestChainHolders(id,snapshot)
    if type(snapshot)~="table" then snapshot=nil end
    local names,labels={},{}
    if self.own[id] then names[#names+1]="You";labels[#labels+1]="|cff80ff80You|r" end
    local members={}
    local sources=snapshot and {{name=snapshot.displayOwner or snapshot.owner or "Shared log",quests=snapshot.quests}} or self.members
    for _,m in pairs(sources) do
        if m.quests and m.quests[id] then members[#members+1]=self:DisplayText(m.name or m.fullName or "Party member") end
    end
    table.sort(members)
    for _,name in ipairs(members) do names[#names+1]=name;labels[#labels+1]="|cff80c0ff"..name.."|r" end
    return table.concat(names,", "),table.concat(labels,", ")
end
function A:QuestChainRanks(chain)
    local ranks={}
    if chain.linear and not chain.truncated then
        for i,id in ipairs(chain.ids) do ranks[id]=i end
        return ranks
    end
    local graph=self:QuestChainGraph();local included={};local incoming={};local ready={}
    for _,id in ipairs(chain.ids) do included[id]=true end
    for _,id in ipairs(chain.ids) do
        local count=0
        for before in pairs((graph[id] or {}).before or {}) do if included[before] then count=count+1 end end
        incoming[id]=count
        if count==0 then ready[#ready+1]=id;ranks[id]=1 end
    end
    local processed=0
    while #ready>0 do
        local id=table.remove(ready);processed=processed+1
        for nextID in pairs((graph[id] or {}).after or {}) do
            if included[nextID] then
                ranks[nextID]=math.max(ranks[nextID] or 1,(ranks[id] or 1)+1)
                incoming[nextID]=incoming[nextID]-1
                if incoming[nextID]==0 then ready[#ready+1]=nextID end
            end
        end
    end
    -- Cyclic/incomplete components cannot supply trustworthy distances.
    if processed~=#chain.ids or chain.truncated then return {} end
    return ranks
end
function A:CompareQuestChainPositions(own,other,chain,ranks)
    if own.cached or other.cached or #own.ids==0 or #other.ids==0 then return nil end
    ranks=ranks or self:QuestChainRanks(chain)
    local function furthest(position)
        local rank
        for _,id in ipairs(position.ids) do
            if not ranks[id] then return nil end
            rank=math.max(rank or 0,ranks[id])
        end
        return rank
    end
    local mine,theirs=furthest(own),furthest(other)
    if not mine or not theirs then
        -- Exact ID identity is still meaningful without inferred history.
        if #own.ids==1 and #other.ids==1 and own.ids[1]==other.ids[1] then return {state="same",delta=0,label="Same point"} end
        return nil
    end
    local delta=theirs-mine
    if delta==0 then return {state="same",delta=0,label="Same point"} end
    local count=math.abs(delta)
    local word=count==1 and "step" or "steps"
    return {state=delta>0 and "ahead" or "behind",delta=delta,label=count.." "..word..(delta>0 and " ahead" or " behind")}
end
function A:SharedQuestChainComparison(id)
    local chain=self:BuildQuestChain(id)
    local own={ids={},cached=self.ownReadError==true}
    for _,questID in ipairs(chain.ids) do if self.own[questID] then own.ids[#own.ids+1]=questID end end
    return self:CompareQuestChainPositions({ids={id}},own,chain)
end
function A:QuestChainPositions(chain,snapshot)
    local result={};local titles={}
    for _,id in ipairs(chain.ids) do local title=self:QuestChainTitle(id,snapshot);titles[title]=(titles[title] or 0)+1 end
    local function add(name,quests,own,cached)
        local steps,ids,details={},{},{}
        for i,id in ipairs(chain.ids) do
            if quests and quests[id] then
                steps[#steps+1]=i;ids[#ids+1]=id
                local title=self:QuestChainTitle(id,snapshot)
                local duplicate=titles[title]>1
                local objective=duplicate and self.questRequirements and self.questRequirements[id] and self.questRequirements[id][1]
                local step=chain.linear and chain.linked and ("Step "..i.."/"..#chain.ids) or "Active quest"
                details[#details+1]={id=id,step=step,title=title..(duplicate and (" #"..id) or ""),objective=objective and self:DisplayText(objective)}
            end
        end
        local text
        if #steps==0 then text=own and not self.ownReadError and "No active step in your log" or "No known active step"
        elseif chain.linear and chain.linked then text=(#steps==1 and "Step " or "Steps ")..table.concat(steps,", ").."/"..#chain.ids
        else
            local labels={};for _,id in ipairs(ids) do labels[#labels+1]="#"..id end
            text="Active: "..table.concat(labels,", ")
        end
        result[#result+1]={name=name,own=own,steps=steps,ids=ids,details=details,cached=cached,text=text..(cached and " (cached)" or "")}
    end
    add("You",self.own,true,self.ownReadError==true)
    local members={}
    local sources=snapshot and {{name=snapshot.displayOwner or snapshot.owner or "Shared log",quests=snapshot.quests}} or self.members
    for guid,m in pairs(sources) do members[#members+1]={guid=guid,member=m} end
    table.sort(members,function(a,b)
        local x=self:DisplayText(a.member.name or a.member.fullName or "Party member")
        local y=self:DisplayText(b.member.name or b.member.fullName or "Party member")
        if x==y then return tostring(a.guid)<tostring(b.guid) end
        return x<y
    end)
    for _,entry in ipairs(members) do
        local m=entry.member;add(self:DisplayText(m.name or m.fullName or "Party member"),m.quests,false,m.connected==false)
    end
    local ranks=self:QuestChainRanks(chain)
    for i=2,#result do result[i].comparison=self:CompareQuestChainPositions(result[1],result[i],chain,ranks) end
    return result
end
function A:QuestChainTooltipEntries(chain,hovered,snapshot)
    local entries={}
    local function add(text,role,gap) entries[#entries+1]={text=text,role=role or "body",gap=gap or 0} end
    add(snapshot and "Shared log comparison" or "Party positions","section")
    if snapshot then add("Owner position is from the shared snapshot.","muted") end
    for _,position in ipairs(self:QuestChainPositions(chain,snapshot)) do
        local color=position.own and "|cff80ff80" or "|cff80c0ff"
        local comparison=position.comparison
        local badge=""
        if comparison then
            local tint=comparison.state=="ahead" and "|cff80ff80" or comparison.state=="behind" and "|cffffbf60" or "|cffdddddd"
            badge=" "..tint.."["..comparison.label.."]|r"
        end
        add(color..position.name..":|r"..badge..(position.cached and " (cached)" or ""),"player",7)
        if #position.details==0 then add("  "..position.text,"muted")
        else
            for _,detail in ipairs(position.details) do
                local step=chain.linear and chain.linked and (detail.step.." — ") or ""
                add("  "..step..detail.title,"body")
                if detail.objective then add("  "..detail.objective,"objective") end
            end
        end
    end
    add(chain.hasParts and "Quest parts / prerequisites" or chain.linear and "Chain steps" or "Related quests","section",14)
    local titles={}
    for _,id in ipairs(chain.ids) do local title=self:QuestChainTitle(id,snapshot);titles[title]=(titles[title] or 0)+1 end
    if not chain.linked then
        add(self:QuestChainTitle(hovered,snapshot),"current",7)
        add("No additional steps listed.","muted")
    else
        for i,id in ipairs(chain.ids) do
            local title=self:QuestChainTitle(id,snapshot)
            local duplicate=titles[title]>1
            local text=(id==hovered and "> " or "")..(chain.linear and (i..". ") or "")..title
            if duplicate or not chain.linear then text=text.." #"..id end
            add(text,id==hovered and "current" or "quest",9)
            local holders,labels=self:QuestChainHolders(id,snapshot)
            if holders~="" then add("  On this quest: "..labels,"holders") end
            local requirements=duplicate and self.questRequirements and self.questRequirements[id]
            if requirements and requirements[1] then add("  "..self:DisplayText(requirements[1]),"objective") end
        end
        if chain.truncated then add("Additional linked quests exceed the 80-quest safety limit.","muted",9) end
    end
    return entries
end
-- Mouse geometry also matches rows covered by bags or other windows. Only
-- actual input focus may start a hover or retain an interactive chain panel.
function A:QuestChainHasMouseFocus(region)
    if not region then return false end
    local focus
    if type(GetMouseFoci)=="function" then
        local ok,regions=pcall(GetMouseFoci)
        if not ok or self.secret(regions) or type(regions)~="table" then return false end
        if self.readable and not self.readable(regions) then return false end
        focus=regions[1]
    elseif type(GetMouseFocus)=="function" then
        local ok,current=pcall(GetMouseFocus)
        if not ok then return false end
        focus=current
    else
        local ok,over=pcall(function() return region:IsMouseMotionFocus() end)
        return ok and not self.secret(over) and over==true
    end
    -- Include the panel's scroll frame and scrollbar children. Do not inspect
    -- forbidden/secret foreign frame ancestry beyond guarded read-only calls.
    for _=1,32 do
        if self.secret(focus) or (type(focus)~="table" and type(focus)~="userdata") then return false end
        if focus==region then return true end
        local ok,parent=pcall(function() return focus:GetParent() end)
        if not ok or self.secret(parent) or parent==focus then return false end
        focus=parent
    end
    return false
end
function A:HideQuestChainTooltip(row)
    if self.chainHover and (not row or self.chainHover.row==row) then self.chainHover=nil end
    if self.chainTooltip and not self.chainHover then self.chainTooltip:Hide() end
end
function A:StartQuestChainHover(row)
    local h=self.chainHover
    if not h or h.row~=row or h.id~=row.chainQuestID or h.guid~=row.chainOwnerGuid or h.snapshot~=row.chainSnapshot then
        h={row=row,id=row.chainQuestID,guid=row.chainOwnerGuid,pane=row.chainPane,snapshot=row.chainSnapshot};self.chainHover=h
    end
    h.pane=row.chainPane;h.leftSource=nil;h.leaveAt=nil
    return h
end
function A:LeaveQuestChainHover(row)
    local h=self.chainHover
    if not h or h.row~=row then return end
    if not self:QuestChainKeyDown() then self:HideQuestChainTooltip(row);return end
    h.leftSource=true;h.leaveAt=GetTime()+1.0
end
function A:BindQuestChainHover(row,id,guid,pane,snapshot)
    if self.chainHover and self.chainHover.row==row and (self.chainHover.id~=id or self.chainHover.guid~=guid or self.chainHover.snapshot~=snapshot) then self:HideQuestChainTooltip(row) end
    row.chainQuestID=id;row.chainOwnerGuid=guid;row.chainPane=pane;row.chainSnapshot=snapshot
    if row.IsVisible and row:IsVisible() and id and self:QuestChainHasMouseFocus(row) then self:StartQuestChainHover(row) end
    if row.chainHoverBound then return end
    row.chainHoverBound=true
    row:HookScript("OnEnter",function(r)
        if not r.chainQuestID then return end
        A:StartQuestChainHover(r);A:UpdateQuestChainTooltip()
    end)
    row:HookScript("OnLeave",function(r) A:LeaveQuestChainHover(r) end)
    -- Visibility is checked by the ticker after transient hide/show redraws;
    -- rebinding the pooled row to another quest still dismisses immediately.
end
function A:ScrollQuestChain(delta)
    local t=self.chainTooltip
    if not t or not t:IsVisible() then return end
    local offset=t.scroll:GetVerticalScroll() or 0
    t.scroll:SetVerticalScroll(math.max(0,math.min(t.maxScroll or 0,offset-delta*48)))
end
function A:UpdateQuestChainTooltip()
    local h=self.chainHover;local t=self.chainTooltip
    if not h then if t then t:Hide() end;return end
    if not h.row:IsVisible() or h.row.chainQuestID~=h.id or h.row.chainOwnerGuid~=h.guid or h.row.chainSnapshot~=h.snapshot then self:HideQuestChainTooltip();return end
    local overRow=self:QuestChainHasMouseFocus(h.row)
    local openPanel=t and t:IsVisible() and t.context==h
    local overPanel=openPanel and self:QuestChainHasMouseFocus(t)
    -- A lost OnLeave or pooled-row redraw must not arm a tooltip elsewhere.
    -- The crossing grace applies only to a panel that was already open.
    if not overRow and not openPanel then self:HideQuestChainTooltip();return end
    if not self:QuestChainKeyDown() then
        if not overRow then self:HideQuestChainTooltip() elseif t then t:Hide() end
        return
    end
    if overRow then h.leftSource=nil;h.leaveAt=nil
    elseif overPanel then h.leftSource=true;h.leaveAt=nil
    else
        h.leftSource=true
        h.leaveAt=h.leaveAt or (GetTime()+1.0)
        if GetTime()>=h.leaveAt then self:HideQuestChainTooltip();return end
    end
    if not t then
        t=CreateFrame("Frame",nil,UIParent,"BackdropTemplate");self.chainTooltip=t;t.lines={}
        t:SetFrameStrata("TOOLTIP");t:EnableMouse(true);t:EnableMouseWheel(true);t:SetClampedToScreen(true)
        t:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",tile=true,tileSize=16,edgeSize=16,insets={left=4,right=4,top=4,bottom=4}})
        t:SetBackdropColor(0.02,0.02,0.02,0.98);t:SetBackdropBorderColor(0.65,0.65,0.65,1)
        t.title=t:CreateFontString(nil,"OVERLAY","GameFontNormal")
        t.title:SetFont(STANDARD_TEXT_FONT,14,"");t.title:SetJustifyH("LEFT");t.title:SetPoint("TOPLEFT",10,-10)
        t.footer=t:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        t.footer:SetFont(STANDARD_TEXT_FONT,11,"");t.footer:SetJustifyH("LEFT");t.footer:SetPoint("BOTTOMLEFT",10,10)
        t.scroll=CreateFrame("ScrollFrame",nil,t,"UIPanelScrollFrameTemplate")
        t.scroll:SetPoint("TOPLEFT",t,"TOPLEFT",10,-34);t.scroll:EnableMouseWheel(true)
        t.child=CreateFrame("Frame",nil,t.scroll);t.scroll:SetScrollChild(t.child)
        local function enter()
            if A.chainHover then A.chainHover.leftSource=true;A.chainHover.leaveAt=nil end
        end
        local function leave()
            if A.chainHover then A.chainHover.leftSource=true;A.chainHover.leaveAt=GetTime()+1.0 end
        end
        t:SetScript("OnEnter",enter);t:SetScript("OnLeave",leave)
        t.scroll:HookScript("OnEnter",enter);t.scroll:HookScript("OnLeave",leave)
        t:SetScript("OnMouseWheel",function(_,delta) A:ScrollQuestChain(delta) end)
        t.scroll:SetScript("OnMouseWheel",function(_,delta) A:ScrollQuestChain(delta) end)
        -- The native default-anchor helper only writes to this owned frame.
        function t:SetOwner(owner) self.owner=owner end
        function t:GetOwner() return self.owner end
    end
    h.chain=h.chain or self:BuildQuestChain(h.id)
    local chain=h.chain
    local width=math.max(180,math.min(300,UIParent:GetWidth()-24))
    local maxHeight=math.max(140,math.min(520,UIParent:GetHeight()*0.65))
    local entries=self:QuestChainTooltipEntries(chain,h.id,h.snapshot)
    local signature={width,maxHeight,h.id,self:QuestChainModifier()}
    for _,entry in ipairs(entries) do signature[#signature+1]=entry.role..":"..entry.text end
    signature=table.concat(signature,"\031")
    local newContext=t.context~=h
    if t.signature~=signature then
        t.signature=signature
        t:SetWidth(width);t.title:SetWidth(width-20);t.footer:SetWidth(width-20)
        t.title:SetText(chain.linear and chain.linked and ("Quest chain · "..chain.position.."/"..#chain.ids) or "Quest chain")
        t.title:SetTextColor(1,0.82,0)
        local contentWidth=width-42;local y=0
        for i,entry in ipairs(entries) do
            local f=t.lines[i]
            if not f then f=t.child:CreateFontString(nil,"OVERLAY","GameFontHighlight");t.lines[i]=f;f:SetJustifyH("LEFT");f:SetWordWrap(true) end
            local role=entry.role;local heading=role=="section" or role=="current"
            local muted=role=="muted" or role=="objective"
            local size=role=="objective" and 12 or 13
            f:SetFont(STANDARD_TEXT_FONT,size,"")
            y=y+entry.gap
            f:ClearAllPoints();f:SetPoint("TOPLEFT",t.child,"TOPLEFT",0,-y);f:SetWidth(contentWidth)
            f:SetText(entry.text);f:SetTextColor(heading and 1 or muted and 0.7 or 0.95,heading and 0.82 or muted and 0.7 or 0.95,heading and 0 or muted and 0.7 or 0.95)
            f:Show();y=y+f:GetStringHeight()+4
        end
        for i=#entries+1,#t.lines do t.lines[i]:Hide() end
        t.contentHeight=math.max(1,y+4);t.child:SetSize(contentWidth,t.contentHeight)
        t.viewportHeight=math.min(math.max(60,maxHeight-64),math.max(60,t.contentHeight))
        t.scroll:SetSize(contentWidth,t.viewportHeight);t:SetHeight(t.viewportHeight+64)
        t.maxScroll=math.max(0,t.contentHeight-t.viewportHeight)
        local key=self:QuestChainModifier()
        local names={SHIFT="Shift",CTRL="Ctrl",ALT="Alt"}
        local scrollHint=key=="ALWAYS" and "Mouse wheel to scroll" or ("Hold "..(names[key] or "modifier").." · Scroll here")
        t.footer:SetText(t.maxScroll>0 and scrollHint or "Players are shown beneath each step")
        t.footer:SetTextColor(0.7,0.7,0.7)
    end
    if newContext then t.context=h;t.scroll:SetVerticalScroll(0)
    else t.scroll:SetVerticalScroll(math.max(0,math.min(t.maxScroll,t.scroll:GetVerticalScroll() or 0))) end
    t:ClearAllPoints()

    if self.db.questChainPosition=="tooltip" and type(GameTooltip_SetDefaultAnchor)=="function" then
        local ok=pcall(GameTooltip_SetDefaultAnchor,t,UIParent)
        if not ok then t:SetPoint("BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-16,16) end
    else
        local pane=h.pane or (h.row.GetParent and h.row:GetParent()) or h.row
        -- Use the visible tracker root instead of its scrolled child when possible.
        if self.sidebar and h.row.IsDescendantOf and h.row:IsDescendantOf(self.sidebar) then pane=self.sidebar
        elseif self.window and h.row.IsDescendantOf and h.row:IsDescendantOf(self.window) then pane=self.window end
        local right=pane.GetRight and pane:GetRight() or UIParent:GetWidth()
        local left=pane.GetLeft and pane:GetLeft() or 0
        local scale=(pane.GetEffectiveScale and pane:GetEffectiveScale() or 1)/(UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1)
        right=right*scale;left=left*scale
        if UIParent:GetWidth()-right>=width+8 then t:SetPoint("TOPLEFT",pane,"TOPRIGHT",6,0)
        elseif left>=width+8 then t:SetPoint("TOPRIGHT",pane,"TOPLEFT",-6,0)
        else t:SetPoint("TOPRIGHT",h.row,"BOTTOMRIGHT",0,-4) end
    end
    t:Show()
end
local ticker=CreateFrame("Frame");local elapsed=0
ticker:SetScript("OnUpdate",function(_,dt)
    if not A.chainHover then return end
    elapsed=elapsed+dt;if elapsed<0.15 then return end;elapsed=0
    A:UpdateQuestChainTooltip()
end)
