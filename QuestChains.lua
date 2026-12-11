local _,A=...
local function valid(id) return type(id)=="number" and id>0 and id%1==0 end
function A:QuestChainGraph()
    if self.chainGraph then return self.chainGraph end
    local g={}
    local function node(id) g[id]=g[id] or {before={},after={},chainBefore={},chainAfter={},parts={}};return g[id] end
    local function edge(a,b,explicit,part)
        if not valid(a) or not valid(b) or a==b then return end
        local ra,rb=self.questEligibility[a],self.questEligibility[b]
        if (ra and ra.uncertain) or (rb and rb.uncertain) then return end
        node(a).after[b]=true;node(b).before[a]=true
        if explicit then node(a).chainAfter[b]=true;node(b).chainBefore[a]=true end
        if part then node(a).parts[b]=true end
    end
    for id,r in pairs(self.questEligibility or {}) do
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
            local parent=(self.questEligibility[q] or {}).parent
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
        -- Branches are related prerequisites/follow-ups, not a fictitious sequence.
        ordered=sorted(set)
        table.sort(ordered,function(a,b) if a==b then return false elseif a==id then return true elseif b==id then return false else return a<b end end)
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
function A:QuestChainTitle(id)
    local own=self.own[id]
    local title=own and own.title
    if not title then
        for _,m in pairs(self.members) do if m.quests and m.quests[id] and m.quests[id].title then title=m.quests[id].title;break end end
    end
    title=title or (self.questChainTitles or {})[id]
    if not title and self.QuestTitle then title=self:QuestTitle(id) end
    return self:DisplayText(title or (self.questChainTitles or {})[id] or ("Quest #"..id))
end
function A:QuestChainHolders(id)
    local names,labels={},{}
    if self.own[id] then names[#names+1]="You";labels[#labels+1]="|cff80ff80You|r" end
    local members={}
    for _,m in pairs(self.members) do
        if m.quests and m.quests[id] then members[#members+1]=self:DisplayText(m.name or m.fullName or "Party member") end
    end
    table.sort(members)
    for _,name in ipairs(members) do names[#names+1]=name;labels[#labels+1]="|cff80c0ff"..name.."|r" end
    return table.concat(names,", "),table.concat(labels,", ")
end
function A:QuestChainPositions(chain)
    local result={};local titles={}
    for _,id in ipairs(chain.ids) do local title=self:QuestChainTitle(id);titles[title]=(titles[title] or 0)+1 end
    local function add(name,quests,own,cached)
        local steps,ids,details={},{},{}
        for i,id in ipairs(chain.ids) do
            if quests and quests[id] then
                steps[#steps+1]=i;ids[#ids+1]=id
                local title=self:QuestChainTitle(id)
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
    for guid,m in pairs(self.members) do members[#members+1]={guid=guid,member=m} end
    table.sort(members,function(a,b)
        local x=self:DisplayText(a.member.name or a.member.fullName or "Party member")
        local y=self:DisplayText(b.member.name or b.member.fullName or "Party member")
        if x==y then return tostring(a.guid)<tostring(b.guid) end
        return x<y
    end)
    for _,entry in ipairs(members) do
        local m=entry.member;add(self:DisplayText(m.name or m.fullName or "Party member"),m.quests,false,m.connected==false)
    end
    return result
end
function A:HideQuestChainTooltip(row)
    if self.chainHover and (not row or self.chainHover.row==row) then self.chainHover=nil end
    if self.chainTooltip and not self.chainHover then self.chainTooltip:Hide() end
end
function A:BindQuestChainHover(row,id,guid,pane)
    if self.chainHover and self.chainHover.row==row and (row.chainQuestID~=id or row.chainOwnerGuid~=guid) then self:HideQuestChainTooltip(row) end
    row.chainQuestID=id;row.chainOwnerGuid=guid;row.chainPane=pane
    if row.IsMouseOver and row:IsMouseOver() and row.IsVisible and row:IsVisible() and id then
        self.chainHover={row=row,id=id,guid=guid,pane=pane}
    end
    if row.chainHoverBound then return end
    row.chainHoverBound=true
    row:HookScript("OnEnter",function(r)
        if not r.chainQuestID then return end
        A.chainHover={row=r,id=r.chainQuestID,guid=r.chainOwnerGuid,pane=r.chainPane}
        A:UpdateQuestChainTooltip()
    end)
    row:HookScript("OnLeave",function(r) A:HideQuestChainTooltip(r) end)
    row:HookScript("OnHide",function(r) A:HideQuestChainTooltip(r) end)
end
function A:UpdateQuestChainTooltip()
    local h=self.chainHover
    if not h or not h.row:IsVisible() or not self:QuestChainKeyDown() then
        if self.chainTooltip then self.chainTooltip:Hide() end
        return
    end
    local t=self.chainTooltip
    if not t then
        t=CreateFrame("Frame",nil,UIParent,"BackdropTemplate");self.chainTooltip=t;t.lines={}
        t:SetFrameStrata("TOOLTIP");t:EnableMouse(false);t:SetClampedToScreen(true)
        t:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",tile=true,tileSize=16,edgeSize=16,insets={left=4,right=4,top=4,bottom=4}})
        t:SetBackdropColor(0.02,0.02,0.02,0.96);t:SetBackdropBorderColor(0.65,0.65,0.65,1)
        -- The default-anchor helper needs only SetOwner and frame geometry.
        -- This shim stores ownership on our frame; no native tooltip is modified.
        function t:SetOwner(owner) self.owner=owner end
        function t:GetOwner() return self.owner end
    end
    h.chain=h.chain or self:BuildQuestChain(h.id)
    local chain=h.chain
    local width=math.max(180,math.min(300,UIParent:GetWidth()-24))
    local maxHeight=math.max(120,UIParent:GetHeight()*0.65)
    t:SetWidth(width)
    local used,y=0,10
    local function line(text,gold,muted,maxLines)
        used=used+1;local f=t.lines[used]
        if not f then f=t:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");t.lines[used]=f;f:SetJustifyH("LEFT");f:SetWordWrap(true);f:SetFont(STANDARD_TEXT_FONT,12,"") end
        f:ClearAllPoints();f:SetPoint("TOPLEFT",10,-y);f:SetWidth(width-20)
        maxLines=maxLines or 2
        if f.SetMaxLines then f:SetMaxLines(maxLines) end
        f:SetText(text);f:SetTextColor(gold and 1 or muted and 0.65 or 0.9,gold and 0.82 or muted and 0.65 or 0.9,gold and 0 or muted and 0.65 or 0.9)
        local height=math.min(maxLines*16,f:GetStringHeight())+4
        if y+height+6>maxHeight then f:Hide();used=used-1;return false end
        f:Show();y=y+height;return true
    end
    line(chain.linear and chain.linked and ("Quest chain · "..chain.position.."/"..#chain.ids) or "Quest chain",true)
    local positions=self:QuestChainPositions(chain)
    local perPlayer=math.max(1,math.min(3,math.floor((maxHeight-140)/(math.max(1,#positions)*100))))
    local showObjectives=maxHeight/math.max(1,#positions)>=95
    for _,position in ipairs(positions) do
        local color=position.own and "|cff80ff80" or "|cff80c0ff"
        if #position.details==0 then
            line(color..position.name..":|r "..position.text)
        else
            local shown=math.min(perPlayer,#position.details)
            for i=1,shown do
                local detail=position.details[i]
                local prefix=i==1 and (color..position.name..":|r ") or "  "
                local more=i==shown and #position.details>shown and (" (+"..(#position.details-shown).." more active)") or ""
                line(prefix..detail.step..": "..detail.title..more..(position.cached and " (cached)" or ""))
                if detail.objective and showObjectives then line("  "..detail.objective,false,true,1) end
            end
        end
    end
    if not chain.linked then
        line(self:QuestChainTitle(h.id),true)
        line("No confirmed chain links in the bundled data.",false,true)
    else
        if not chain.linear then line(chain.hasParts and "Prerequisites / quest parts" or "Related prerequisites / follow-ups",false,true) end
        local count=math.max(1,math.min(10,math.floor((maxHeight-y-90)/110)))
        local start=math.max(1,chain.position-math.floor(count/2));start=math.min(start,math.max(1,#chain.ids-count+1))
        if start>1 then line("… "..(start-1).." earlier steps",false,true) end
        local titles={};for _,id in ipairs(chain.ids) do local name=self:QuestChainTitle(id);titles[name]=(titles[name] or 0)+1 end
        local finish=math.min(#chain.ids,start+count-1)
        for i=start,finish do
            local id=chain.ids[i];local title=self:QuestChainTitle(id)
            local prefix=id==h.id and "> " or ""
            local holders,holderLabels=self:QuestChainHolders(id)
            line(prefix..(chain.linear and (i..". ") or "")..title..((titles[title]>1 or not chain.linear) and (" #"..id) or ""),id==h.id)
            if titles[title]>1 and self.questRequirements and self.questRequirements[id] then line(self:DisplayText(self.questRequirements[id][1] or ""),false,true) end
            if holders~="" then line(holderLabels) end
        end
        if finish<#chain.ids or chain.truncated then line("… more linked quests",false,true) end
    end
    for i=used+1,#t.lines do t.lines[i]:Hide() end
    t:SetHeight(math.min(maxHeight,y+6));t:ClearAllPoints()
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
