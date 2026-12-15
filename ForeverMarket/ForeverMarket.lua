-- Copyright (c) 2026 qip pie - EuPVP. All rights reserved.
-- See LICENSE.txt for license terms.
local addonName = ...
local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local version = getMetadata and getMetadata(addonName or 'ForeverMarket', 'Version') or '0.3.5'
local f=CreateFrame('Frame','ForeverMarketFrame',UIParent,'BackdropTemplate')
f:SetSize(1000,765); f:SetScale(math.min(1,(UIParent:GetHeight()-24)/765,(UIParent:GetWidth()-24)/1000)); f:SetPoint('CENTER'); f:Hide(); f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag('LeftButton'); f:SetScript('OnDragStart',f.StartMoving); f:SetScript('OnDragStop',f.StopMovingOrSizing)
f.title=f:CreateFontString(nil,'OVERLAY','GameFontHighlight'); f.title:SetPoint('TOP',0,-5); f.title:SetText('Forever Market  v'..version); local authorLabel=f:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); authorLabel:SetPoint('TOP',f.title,'BOTTOM',0,-2); authorLabel:SetText('by qip pie - EuPVP'); f:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1}); f:SetBackdropColor(0,0,0,.85); f:SetBackdropBorderColor(.45,.36,.18,1); f.title:SetTextColor(1,.82,.4); local close=CreateFrame('Button',nil,f,'UIPanelCloseButton'); close:SetPoint('TOPRIGHT')
local db,market,selected,opened,pending,lastRequest
local function label(x,y,text) local s=f:CreateFontString(nil,'OVERLAY','GameFontNormal'); s:SetPoint('TOPLEFT',x,y); s:SetText(text); return s end
local status=label(18,-72,'Open the Auction House to scan.')
local function button(x,y,w,text,fn) local b=CreateFrame('Button',nil,f,'UIPanelButtonTemplate'); b:SetSize(w,24); b:SetPoint('TOPLEFT',x,y); b:SetText(text); b:SetScript('OnClick',fn); return b end
local function edit(x,y,w) local e=CreateFrame('EditBox',nil,f,'InputBoxTemplate'); e:SetSize(w,24); e:SetPoint('TOPLEFT',x,y); e:SetAutoFocus(false); return e end
local job
local checkAlarms, purchaseActive, buy, buyAllButton
local activeID,range,refresh,graph
local graphMode="list"
local listModeButton,itemModeButton
local pickedID,pickedName
local refreshing=false
local listRows,rows,points,lines,suggestions={},{},{},{},{}
local listOffset,itemOffset=0,0
local function money(v) if not v then return 'No market data' end; v=math.floor(v+.5);return string.format('%dg %02ds %02dc',math.floor(v/10000),math.floor(v/100)%100,v%100) end
local function nameOf(id) return (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or GetItemInfo(id) or (market.names and market.names[id]) or ('Unknown item '..id) end
local function category(id)
 local _,_,_,_,_,class,sub=GetItemInfo(id)
 return class or 'Unknown',sub
end
local function itemTip(owner,id)
 if not id then return end
 GameTooltip:SetOwner(owner,'ANCHOR_RIGHT');GameTooltip:SetItemByID(id)
 local class,sub=category(id);GameTooltip:AddLine(class..(sub and (' / '..sub) or ''))
 local d=market.latest[id];local m=market.meta and market.meta[id]
 if d and d[1] then GameTooltip:AddLine('Recorded unit price: '..money(d[1].p));local q=0;for _,v in ipairs(d) do q=q+(v.q or 0) end;GameTooltip:AddLine('Available: '..q) end
 GameTooltip:AddLine(m and (m.source..' | '..date('%a %d %b %H:%M',m.t)) or 'Price source/time: legacy or unknown');GameTooltip:Show()
end
local function panel(x,y,w,h) local p=CreateFrame('Frame',nil,f,'BackdropTemplate');p:SetPoint('TOPLEFT',x,y);p:SetSize(w,h);p:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1});p:SetBackdropColor(.06,.06,.06,.6);p:SetBackdropBorderColor(.35,.29,.15,1);return p end
local leftPanel=panel(12,-96,220,655);local rightPanel=panel(242,-96,746,655)
label(24,-108,'Shopping lists');local listName=edit(24,-134,194);listName:SetMaxLetters(60)
local heading=label(256,-108,'Shopping list');local item=edit(258,-140,360);local qty=edit(638,-140,65);qty:SetNumeric(false);qty:SetText('1');label(638,-123,'Quantity')
local placeholder=item:CreateFontString(nil,'OVERLAY','GameFontDisable');placeholder:SetPoint('LEFT',5,0);placeholder:SetText('Search item name...')
local summary=label(256,-404,'');local lastScan=label(580,-72,'Last scan: never');local graphTitle=label(466,-436,'Select an item to view price history');local stats=label(256,-810,'')
local function row(x,y,w,h) local r=CreateFrame('Button',nil,f);r:SetPoint('TOPLEFT',x,y);r:SetSize(w,h);r.bg=r:CreateTexture(nil,'BACKGROUND');r.bg:SetAllPoints();r.bg:SetColorTexture(.55,.39,.12,.45);r.bg:Hide();r:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight','ADD');return r end
local function cell(r,x,w,align) local s=r:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');s:SetPoint('LEFT',x,0);s:SetWidth(w);s:SetJustifyH(align or 'LEFT');s:SetWordWrap(false);return s end
local function selectList(n) selected=n;db.selected=n;activeID=nil;graphMode="list";itemOffset=0;listName:SetText(n);refresh() end
for i=1,17 do local r=row(24,-218-(i-1)*27,194,25);r.text=cell(r,5,184);r:SetScript('OnClick',function(self) if self.key then selectList(self.key) end end);listRows[i]=r end
local function validName() return listName:GetText():match('^%s*(.-)%s*$') end
button(24,-164,94,'New list',function() if not db then return end;local n=validName();if n=='' or db.lists[n] then status:SetText('Enter a new, unique list name');return end;db.lists[n]={};listOffset=0;selectList(n) end)
button(122,-164,96,'Rename',function() if not db then return end;local n=validName();if n=='' or db.lists[n] then status:SetText('Enter a new, unique list name');return end;db.lists[n]=db.lists[selected];db.lists[selected]=nil;for _,m in pairs(db.markets) do if m.alarms and m.alarms.lists then m.alarms.lists[n]=m.alarms.lists[selected];m.alarms.lists[selected]=nil end end;for _,m in pairs(db.markets) do if m.listReset then m.listReset[n]=m.listReset[selected];m.listReset[selected]=nil end end;selectList(n) end)
StaticPopupDialogs.FOREVERMARKET_DELETE={text='Delete shopping list %s?',button1=YES,button2=NO,OnAccept=function(self,data) if not db or not db.lists[data] then return end;db.lists[data]=nil;for _,m in pairs(db.markets) do if m.alarms and m.alarms.lists then m.alarms.lists[data]=nil end end;for _,m in pairs(db.markets) do if m.listReset then m.listReset[data]=nil end end;if not next(db.lists) then db.lists.Default={} end;listOffset=0;selectList(next(db.lists)) end,timeout=0,whileDead=true,hideOnEscape=true}
button(24,-190,194,'Delete selected list',function() if db then StaticPopup_Show('FOREVERMARKET_DELETE',selected,nil,selected) end end)
local function resolve(text) local id=tonumber(text:match('item:(%d+)') or text);if id and id>0 and id%1==0 then return id end;for k in pairs(market.latest) do if nameOf(k):lower()==text:lower() then return k end end;local _,link=GetItemInfo(text);return link and tonumber(link:match('item:(%d+)')) end
local function addItem() if not db then return end;local text=item:GetText():match('^%s*(.-)%s*$');local id=(pickedName==text and pickedID) or resolve(text);if id then id=tonumber(id) or id end;local n=tonumber(qty:GetText());if not id or not n or n<1 or n%1~=0 then status:SetText('Choose a known item name and positive quantity');return end;local l=db.lists[selected];l[id]=(l[id] or 0)+n;activeID=id;pickedID=nil;pickedName=nil;item:SetText('');item:ClearFocus();qty:ClearFocus();refresh();status:SetText('Added '..n..' x '..nameOf(id)) end
button(716,-140,78,'Add',addItem)
button(800,-140,88,'Remove',function() if db and activeID then db.lists[selected][activeID]=nil;activeID=nil;refresh() end end)
item:SetScript('OnEnterPressed',addItem)
label(260,-178,'Item');label(445,-178,'Category');label(555,-178,'Qty');label(620,-178,'Unit price');label(760,-178,'Total price')
for i=1,8 do local r=row(256,-198-(i-1)*24,720,23);r.name=cell(r,25,160);r.category=cell(r,190,95);r.icon=r:CreateTexture(nil,'ARTWORK');r.icon:SetSize(18,18);r.icon:SetPoint('LEFT',3,0);r:SetScript('OnEnter',function(self) itemTip(self,self.id) end);r:SetScript('OnLeave',function() GameTooltip:Hide() end);r.qty=CreateFrame('EditBox',nil,r,'InputBoxTemplate');r.qty:SetSize(60,20);r.qty:SetPoint('LEFT',285,0);r.qty:SetAutoFocus(false);r.qty:SetNumeric(true);r.qty:SetMaxLetters(8);r.qty:SetJustifyH('RIGHT');
local function commit(e) if refreshing or not db or not e.boundID then return end;local l=db.lists[e.boundList];if not l or not l[e.boundID] then return end;local n=tonumber(e:GetText());if n and n>=1 and n%1==0 then if l[e.boundID]~=n then l[e.boundID]=n;refresh() end else e:SetText(tostring(l[e.boundID]));status:SetText('Quantity must be a positive whole number') end end
r.qty:SetScript('OnEditFocusLost',commit);r.qty:SetScript('OnEnterPressed',function(e) e:ClearFocus() end);r.qty:SetScript('OnEscapePressed',function(e) local l=db.lists[e.boundList];if l and l[e.boundID] then e:SetText(tostring(l[e.boundID])) end;e:ClearFocus() end);r.unit=cell(r,355,125,'RIGHT');r.total=cell(r,490,140,'RIGHT');r.buy=CreateFrame('Button',nil,r,'UIPanelButtonTemplate');r.buy:SetSize(76,22);r.buy:SetPoint('LEFT',640,0);r.buy:SetText('Buy');r.buy:GetFontString():SetTextColor(.64,.83,.60);r.buy:SetScript('OnClick',function() if r.id and buy then buy(false,r.id) end end);r:SetScript('OnClick',function(self) if self.id then activeID=self.id;graphMode="item";refresh() end end);rows[i]=r end
local function scroll(delta,which) if which=='list' then listOffset=math.max(0,listOffset-delta) else itemOffset=math.max(0,itemOffset-delta) end;refresh() end
for _,r in ipairs(listRows) do r:EnableMouseWheel(true);r:SetScript('OnMouseWheel',function(_,d) scroll(d,'list') end) end
for _,r in ipairs(rows) do r:EnableMouseWheel(true);r:SetScript('OnMouseWheel',function(_,d) scroll(d,'item') end) end
local plot=panel(316,-612,640,170);local axisTop=label(256,-612,'');local axisBottom=label(256,-770,'');local startLabel=label(316,-786,'');local endLabel=label(790,-786,'')
local graphDetails=label(256,-825,'')
range=7*86400
local rangeButtons,rangeNames={},{}
for i,v in ipairs({{'24h',86400},{'7 days',604800},{'30 days',2592000},{'All time',0}}) do
 local seconds=v[2];rangeNames[seconds]=v[1]
 rangeButtons[seconds]=button(256+(i-1)*100,-458,94,v[1],function() range=seconds;graph(activeID) end)
end
local function graphBounds(h,seconds,now)
 if seconds>0 then return now-seconds,now end
 if #h==0 then return now,now end
 return h[1].t,h[#h].t
end
listModeButton=button(666,-458,145,'List history',function() graphMode='list';graph(activeID) end)
itemModeButton=button(817,-458,145,'Item history',function() graphMode='item';graph(activeID) end)
-- Join observations by exact scan timestamp; never substitute stale or missing prices.
local function listHistory(list,history,cutoff)
 local totals,required={},0
 for id,qty in pairs(list or {}) do
  required=required+1
  local seen={}
  for _,v in ipairs(history[id] or {}) do
   if type(v.t)=='number' and type(v.p)=='number' and v.p>0 and (not cutoff or v.t>cutoff) then seen[v.t]=v.p end
  end
  for t,p in pairs(seen) do
   local a=totals[t] or {t=t,p=0,count=0};totals[t]=a
   a.p=a.p+p*qty;a.count=a.count+1
  end
 end
 local h={}
 if required>0 then for _,v in pairs(totals) do if v.count==required then h[#h+1]=v end end end
 return h
end
for i=1,1000 do local p=CreateFrame('Button',nil,plot);p:SetSize(7,7);p:SetFrameLevel(plot:GetFrameLevel()+2);local t=p:CreateTexture(nil,'ARTWORK');t:SetAllPoints();t:SetColorTexture(.35,.85,.45,1);p:Hide();p:SetScript('OnEnter',function(self) if self.obs then GameTooltip:SetOwner(self,'ANCHOR_TOP');GameTooltip:SetText(date('%a %d %b %Y %H:%M',self.obs.t));GameTooltip:AddLine(money(self.obs.p));if self.obs.q then GameTooltip:AddLine('Available: '..self.obs.q) end;GameTooltip:Show() end end);p:SetScript('OnLeave',function() GameTooltip:Hide() end);points[i]=p;if i<1000 then local l=plot:CreateLine(nil,'ARTWORK');l:SetThickness(2);l:SetColorTexture(.35,.75,.4,1);l:Hide();lines[i]=l end end
graph=function(id) for seconds,b in pairs(rangeButtons) do local chosen=seconds==range;b:SetText(chosen and ('['..rangeNames[seconds]..']') or rangeNames[seconds]);b:GetFontString():SetTextColor(chosen and 1 or .85,chosen and .82 or .85,chosen and .4 or .85) end;for _,p in ipairs(points) do p:Hide() end;for _,l in ipairs(lines) do l:Hide() end;axisTop:SetText('');axisBottom:SetText('');startLabel:SetText('');endLabel:SetText('');stats:SetText('');graphDetails:SetText('');listModeButton:SetEnabled(graphMode~='list');itemModeButton:SetEnabled(graphMode~='item');local source;if graphMode=='list' then graphTitle:SetText((selected or 'Shopping list')..' - estimated total history');source=listHistory(db.lists[selected],market.history,market.listReset and market.listReset[selected]) else if not id then graphTitle:SetText('Select an item to view price history');return end;graphTitle:SetText(nameOf(id)..' - unit price history');source=market.history[id] or {} end;local now=time();local h={};for _,v in ipairs(source) do if v.t and v.p and v.t<=now and (range==0 or v.t>=now-range) then h[#h+1]=v end end;table.sort(h,function(a,b)return a.t<b.t end);local first,last=graphBounds(h,range,now);if range>0 or #h>0 then startLabel:SetText(date('%d %b %H:%M',first));endLabel:SetText(date('%d %b %H:%M',last)) end;if #h==0 then stats:SetText(rangeNames[range]..' | 0 scans | '..(graphMode=='list' and 'No complete list observations' or 'No observations'));return end;local lo,hi,sum=math.huge,0,0;local cheapest;for _,v in ipairs(h) do if v.p<lo then lo=v.p;cheapest=v end;hi=math.max(hi,v.p);sum=sum+v.p end;local px,py;for i=math.max(1,#h-999),#h do local k=i-math.max(1,#h-999)+1;local v=h[i];local x=last==first and 320 or 5+630*(v.t-first)/(last-first);local y=hi==lo and 85 or 5+160*(v.p-lo)/(hi-lo);local p=points[k];p:ClearAllPoints();p:SetPoint('CENTER',plot,'BOTTOMLEFT',x,y);p.obs=v;p:Show();if px then local l=lines[k-1];l:SetStartPoint('BOTTOMLEFT',plot,px,py);l:SetEndPoint('BOTTOMLEFT',plot,x,y);l:Show() end;px,py=x,y end;axisTop:SetText(money(hi));axisBottom:SetText(money(lo));startLabel:SetText(date('%d %b %H:%M',first));endLabel:SetText(date('%d %b %H:%M',last));local avg=sum/#h;local current=h[#h].p;stats:SetText('Low: '..money(lo)..' | Avg: '..money(avg)..' | High: '..money(hi)..' | '..#h..' scans | '..rangeNames[range]);graphDetails:SetText('Cheapest: '..date('%a %d %b %H:%M',cheapest.t)..' | Latest vs avg: '..string.format('%+.1f%%',100*(current/avg-1))..' | Savings vs high: '..money(hi-current)) end
refresh=function() if not db then return end;refreshing=true;local names={};for n in pairs(db.lists) do names[#names+1]=n end;table.sort(names);listOffset=math.min(listOffset,math.max(0,#names-#listRows));for i,r in ipairs(listRows) do local n=names[i+listOffset];r.key=n;if n then r.text:SetText(n);r.bg:SetShown(n==selected);r:Show() else r:Hide() end end;local l=db.lists[selected] or {};local ids={};local total,missing=0,0;for id,n in pairs(l) do ids[#ids+1]=id;local d=market.latest[id];if d and d[1] then total=total+d[1].p*n else missing=missing+1 end end;table.sort(ids,function(a,b)return nameOf(a)<nameOf(b) end);itemOffset=math.min(itemOffset,math.max(0,#ids-#rows));for i,r in ipairs(rows) do local id=ids[i+itemOffset];if r.qty.boundID~=id or r.qty.boundList~=selected then r.qty:ClearFocus() end;r.qty.boundID=id;r.qty.boundList=selected;r.id=id;if id then local d=market.latest[id];local p=d and d[1] and d[1].p;r.name:SetText(nameOf(id));r.category:SetText(category(id));r.icon:SetTexture(GetItemIcon(id));if not r.qty:HasFocus() then r.qty:SetText(tostring(l[id])) end;r.unit:SetText(money(p));r.total:SetText(p and money(p*l[id]) or '--');r.bg:SetShown(id==activeID);r:Show() else r:Hide() end end;heading:SetText(selected);local visible=math.min(#rows,math.max(0,#ids-itemOffset));local footerY=-198-visible*24-3;summary:ClearAllPoints();summary:SetPoint('TOPLEFT',f,'TOPLEFT',256,footerY-4);if buyAllButton then buyAllButton:ClearAllPoints();buyAllButton:SetPoint('TOPLEFT',f,'TOPLEFT',896,footerY);buyAllButton:SetShown(#ids>0) end;summary:SetText('Estimated list total: '..money(total)..(missing>0 and (' | '..missing..' missing prices') or '')..' | '..#ids..' items');lastScan:SetText('Last scan: '..(market.time and date('%a %d %b %H:%M',market.time) or 'never'));graph(activeID);refreshing=false end
StaticPopupDialogs.FM_RESET_HISTORY={text='%s\nShopping lists and latest prices are retained.',button1=YES,button2=NO,timeout=0,whileDead=true,hideOnEscape=true,OnAccept=function(_,data)
 if not data or data.market~=market or job then status:SetText('Cannot reset history while scanning.');return end
 if data.id then market.history[data.id]=nil
 elseif data.list then if not db.lists[data.list] then return end;market.listReset=market.listReset or {};market.listReset[data.list]=time()
 else market.history={};market.listReset={} end
 refresh();status:SetText('Price history reset.')
end}
local function requestReset(kind)
 if not market or job then status:SetText('Finish or cancel the scan before resetting history.');return end
 if kind=='item' then
  if not activeID or not db.lists[selected][activeID] then status:SetText('Select an item first.');return end
  StaticPopup_Show('FM_RESET_HISTORY','Clear history for '..nameOf(activeID)..' in all lists?',nil,{market=market,id=activeID})
 elseif kind=='list' then
  StaticPopup_Show('FM_RESET_HISTORY','Reset combined history for '..selected..' only?',nil,{market=market,list=selected})
 else StaticPopup_Show('FM_RESET_HISTORY','Clear all price history for this market?',nil,{market=market}) end
end
local resetPanel=panel(252,-517,726,116)
local resetTitle=label(262,-523,'Reset price history');resetTitle:SetTextColor(1,.82,.4)
local resetInfo=label(262,-540,'Reset item: clears the selected item history across all lists.');resetInfo:SetTextColor(.85,.85,.85)
local resetListInfo=label(262,-554,'Reset list: resets only the selected list combined graph.');resetListInfo:SetTextColor(.85,.85,.85)
local resetAllInfo=label(262,-568,'Reset all: clears all history for the current market.');resetAllInfo:SetTextColor(.85,.85,.85)
local function resetButton(x,text,kind)
 local b=button(x,-584,145,text,function() requestReset(kind) end)
 local bg=b:CreateTexture(nil,'OVERLAY');bg:SetAllPoints();bg:SetColorTexture(.55,.08,.08,.22)
 b:GetFontString():SetTextColor(1,.65,.65)
 return b
end
local resetItem=resetButton(262,'Reset item','item')
local resetList=resetButton(415,'Reset list','list')
local resetAll=resetButton(568,'Reset all','all')
local resetNote=label(262,-614,'Confirmation required. Shopping lists, quantities and latest prices are preserved.');resetNote:SetTextColor(.65,.65,.65)
local resetExpanded=false
local resetControls={resetPanel,resetTitle,resetInfo,resetListInfo,resetAllInfo,resetItem,resetList,resetAll,resetNote}
local resetMenu
local function layoutResetMenu()
 local height=resetExpanded and 885 or 765
 local offset=resetExpanded and 30 or -90
 f:SetHeight(height)
 f:SetScale(math.min(1,(UIParent:GetHeight()-24)/height,(UIParent:GetWidth()-24)/1000))
 leftPanel:SetHeight(height-110);rightPanel:SetHeight(height-110)
 for _,control in ipairs(resetControls) do control:SetShown(resetExpanded) end
 local function move(control,x,y) control:ClearAllPoints();control:SetPoint('TOPLEFT',f,'TOPLEFT',x,y-offset) end
 move(plot,316,-612);move(axisTop,256,-612);move(axisBottom,256,-770)
 move(startLabel,316,-786);move(endLabel,790,-786);move(stats,256,-810);move(graphDetails,256,-825)
 resetMenu:SetText('Reset pricehistory '..(resetExpanded and '[-]' or '[+]'))
end
resetMenu=button(252,-487,726,'Reset pricehistory [+]',function() resetExpanded=not resetExpanded;layoutResetMenu() end)
layoutResetMenu()
local suggestionBox=CreateFrame('Frame',nil,f,'BackdropTemplate');suggestionBox:SetPoint('TOPLEFT',item,'BOTTOMLEFT',0,-2);suggestionBox:SetSize(360,120);suggestionBox:SetFrameStrata('DIALOG');suggestionBox:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8'});suggestionBox:SetBackdropColor(.08,.08,.08,1);suggestionBox:Hide()
for i=1,5 do local b=CreateFrame('Button',nil,suggestionBox,'UIPanelButtonTemplate');b:SetSize(350,23);b:SetPoint('TOPLEFT',5,-(i-1)*24);b:SetScript('OnClick',function(self) item:SetText(self.itemName);pickedID=self.itemID;pickedName=self.itemName;suggestionBox:Hide();item:ClearFocus();qty:SetFocus() end);b:SetScript('OnEnter',function(self) itemTip(self,self.itemID) end);b:SetScript('OnLeave',function() GameTooltip:Hide() end);suggestions[i]=b end
item:SetScript('OnTextChanged',function(self,user) if user then pickedID=nil;pickedName=nil end;local text=self:GetText():lower();placeholder:SetShown(text=='');suggestionBox:Hide();if not user or not market or #text<2 then return end;local matches={};for id in pairs(market.latest) do local n=nameOf(id);if n:lower():find(text,1,true) then matches[#matches+1]={name=n,id=id} end end;table.sort(matches,function(a,b) return a.name<b.name end);for i,b in ipairs(suggestions) do local m=matches[i];b.itemName=m and m.name;b.itemID=m and m.id;if b.itemName then local c=category(b.itemID);local d=market.latest[b.itemID];b:SetText(b.itemName..' | '..c..' | '..money(d and d[1] and d[1].p));b:Show() else b:Hide() end end;if #matches>0 then suggestionBox:SetHeight(math.min(5,#matches)*24);suggestionBox:Show() end end)
item:SetScript('OnEscapePressed',function(self) suggestionBox:Hide();self:ClearFocus() end)
local progress=CreateFrame('StatusBar',nil,f);progress:SetSize(350,16);progress:SetPoint('TOPLEFT',580,-42);progress:SetStatusBarTexture('Interface\\TargetingFrame\\UI-StatusBar');progress:SetStatusBarColor(.2,.65,.3);progress:SetMinMaxValues(0,100);progress:SetValue(0)
local pct=progress:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');pct:SetPoint('CENTER');pct:SetText('0%')
local debugMode,graphID
local logs={}
local AH=C_AuctionHouse
local function log(msg)
 logs[#logs+1]=date('%H:%M:%S')..' '..msg; if #logs>150 then table.remove(logs,1) end
 if debugMode then print('Forever Market: '..msg) end
end
local function setProgress(v,text) progress:SetValue(v);pct:SetText(text or string.format('%.1f%%',v)) end
local function cancel(msg) job=nil;status:SetText(msg);log(msg) end
local function call(fn,...) local ok,r=pcall(fn,...);if not ok then cancel('API error: '..tostring(r));return false end;return true,r end
local function advance()
 local j=job;if not j then return end
 j.i=j.i+1;j.phase='ready';j.since=GetTime();j.key=nil;j.depth=nil;j.fallback=nil;j.matches=nil
 if j.i>#j.ids then
  market.time=time();market.source='event';refresh();setProgress(100);cancel('Complete: '..j.good..' updated, '..j.bad..' failed');if checkAlarms then checkAlarms(j.stamp) end;return
 end
end
local function save(depth,approx)
 local j=job;local id=j.ids[j.i];table.sort(depth,function(a,b)return a.p<b.p end)
 market.latest[id]=depth;market.meta=market.meta or {};market.meta[id]={t=j.stamp,source='List browse'};market.approx=market.approx or {};market.approx[id]=approx or nil
 if depth[1] then local h=market.history[id] or {};market.history[id]=h;h[#h+1]={t=j.stamp,p=depth[1].p,q=depth[1].q,source='List browse'};while #h>1000 do table.remove(h,1) end end
 j.good=j.good+1;refresh();advance()
end
local function fail(msg) if not job then return end;log(msg);job.bad=job.bad+1;advance() end
local function scan()
 if not opened then status:SetText('Open Auction House first.');return end
 if job or purchaseActive then return end
 local seen,ids={},{};for _,l in pairs(db.lists) do for id in pairs(l) do if not seen[id] then seen[id]=true;ids[#ids+1]=id end end end
 table.sort(ids);if #ids==0 then status:SetText('Add items to a shopping list first.');return end
 job={stamp=time(),ids=ids,i=1,good=0,bad=0,phase='ready',since=GetTime(),started=GetTime()};setProgress(0);log('Shopping list scan: '..#ids..' items')
end
local function fullScan()
 if not opened then status:SetText('Open Auction House first.');return end
 if job or purchaseActive then return end
 job={full=true,phase='fullWait',since=GetTime(),started=GetTime(),data={},keys={},pages=0,count=0,previous=0}
 for _ in pairs(market.latest) do job.previous=job.previous+1 end
 setProgress(0,'Waiting');log('Full browse scan requested')
 if AH.IsThrottledMessageSystemReady() then
  call(AH.SendBrowseQuery,{searchString='',sorts={},filters={},itemClassFilters={}})
 else job.phase='fullReady' end
end
button(18,-40,105,'Scan AH',fullScan)
button(130,-40,95,'Scan lists',scan)
local function fullResult(event, payload)
 local j=job
 if j.phase~='fullWait' then return end
 if event=='AUCTION_HOUSE_BROWSE_RESULTS_UPDATED' and j.pages>0 then return end
 local results=event=='AUCTION_HOUSE_BROWSE_RESULTS_ADDED' and payload or AH.GetBrowseResults()
 if type(results)~='table' then cancel('Invalid browse response');return end
 j.pages=j.pages+1
 for _,r in ipairs(results) do
  local k=r.itemKey;local p,q=r.minPrice,r.totalQuantity
  if k and k.itemID and p and p>0 and q and q>0 then
   local key=table.concat({k.itemID,k.itemLevel or 0,k.itemSuffix or 0,k.battlePetSpeciesID or 0},':')
   j.keys[key]={id=k.itemID,p=p,q=q}
  end
 end
 j.count=0;for _ in pairs(j.keys) do j.count=j.count+1 end
 log(event..' rows='..#results..' unique='..j.count)
 if AH.HasFullBrowseResults() then
  for _,r in pairs(j.keys) do local d=j.data[r.id];if not d then j.data[r.id]={{p=r.p,q=r.q}} else d[1].p=math.min(d[1].p,r.p);d[1].q=d[1].q+r.q end end
  if not next(j.data) then cancel('No browse results; previous prices retained.');return end
  local t=time();market.latest=j.data;market.approx={}
  for id,d in pairs(j.data) do market.approx[id]=true;local h=market.history[id] or {};market.history[id]=h;h[#h+1]={t=t,p=d[1].p,q=d[1].q,source='Full browse'};while #h>1000 do table.remove(h,1) end end
  market.meta={};for id in pairs(j.data) do market.meta[id]={t=t,source='Full browse'} end;market.time=t;market.source='event';refresh();setProgress(100);cancel('Full browse scan complete: '..j.count..' item keys');if checkAlarms then checkAlarms(t) end
 else j.phase='fullMore';j.since=GetTime() end
end
button(232,-40,115,'Copy debug',function()
 if not f.report then local w=CreateFrame('Frame',nil,UIParent,'BackdropTemplate');w:SetSize(700,450);w:SetPoint('CENTER');w:SetFrameStrata('DIALOG');w:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8'});w:SetBackdropColor(0,0,0,.95);local e=CreateFrame('EditBox',nil,w);e:SetAllPoints();e:SetMultiLine(true);e:SetFontObject(ChatFontNormal);e:SetAutoFocus(false);e:SetScript('OnEscapePressed',function() w:Hide() end);w.edit=e;f.report=w end
 f.report:Show();f.report.edit:SetText(table.concat(logs,'\n'));f.report.edit:SetFocus();f.report.edit:HighlightText()
end)
button(354,-40,90,'Cancel',function() cancel('Cancelled; completed items retained.') end)
local worker=CreateFrame('Frame')
worker:SetScript('OnUpdate',function()
 local j=job;if not j then return end
 local now=GetTime();if j.full then
  status:SetText('Browse: '..j.count..' keys | '..math.floor(now-j.started)..'s');local est=j.previous>0 and math.min(95,100*j.count/j.previous) or 0;setProgress(est,j.previous>0 and string.format('~%.0f%%',est) or 'Unknown')
  if now-j.since>120 then cancel('Browse scan timed out; previous prices retained.');return end
  if AH.IsThrottledMessageSystemReady() then
   if j.phase=='fullReady' then j.phase='fullWait';j.since=now;call(AH.SendBrowseQuery,{searchString='',sorts={},filters={},itemClassFilters={}})
   elseif j.phase=='fullMore' then j.phase='fullWait';j.since=now;call(AH.RequestMoreBrowseResults) end
  end;return
 end;local id=j.ids[j.i];local done=j.i-1;local eta=done>0 and math.ceil((now-j.started)*(#j.ids-done)/done) or 0
 setProgress(100*done/#j.ids);status:SetText(string.format('%d/%d %s | %ds',done,#j.ids,j.phase,eta))
 if now-j.since>30 then cancel('Timeout item '..id..' phase '..j.phase);return end
 if not AH.IsThrottledMessageSystemReady() then return end
 if j.phase=='ready' then
  local name=(C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or GetItemInfo(id)
  if not name then if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end;return end
  j.phase='browse';j.since=now;log('Browse '..id..' '..name);call(AH.SendBrowseQuery,{searchString=name,sorts={},filters={},itemClassFilters={}})
 elseif j.phase=='browseMore' then j.phase='browse';j.since=now;call(AH.RequestMoreBrowseResults)
 elseif j.phase=='searchReady' then j.phase='search';j.since=now;log('Search '..id);call(AH.SendSearchQuery,j.key,{},true)
 elseif j.phase=='commodityMore' then j.phase='search';j.since=now;call(AH.RequestMoreCommoditySearchResults,id)
 elseif j.phase=='itemMore' then j.phase='search';j.since=now;call(AH.RequestMoreItemSearchResults,j.key) end
end)
local function result(event,arg)
 local j=job;if not j then return end;if j.full then if event=='AUCTION_HOUSE_BROWSE_RESULTS_UPDATED' or event=='AUCTION_HOUSE_BROWSE_RESULTS_ADDED' then fullResult(event,arg) elseif event=='AUCTION_HOUSE_BROWSE_FAILURE' or event=='AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED' then cancel(event..'; previous prices retained') end;return end;local id=j.ids[j.i]
  if (event=='AUCTION_HOUSE_BROWSE_RESULTS_UPDATED' or event=='AUCTION_HOUSE_BROWSE_RESULTS_ADDED') and j.phase=='browse' then
   local results=event=='AUCTION_HOUSE_BROWSE_RESULTS_ADDED' and arg or AH.GetBrowseResults()
   if type(results)~='table' then cancel('Invalid browse response');return end
   j.matches=j.matches or {}
   for _,r in ipairs(results) do local k=r.itemKey;if k and k.itemID==id and r.minPrice and r.minPrice>0 then
    local key=table.concat({id,k.itemLevel or 0,k.itemSuffix or 0,k.battlePetSpeciesID or 0},':');j.matches[key]={p=r.minPrice,q=r.totalQuantity or 0}
   end end
   if not AH.HasFullBrowseResults() then j.phase='browseMore';j.since=GetTime();return end
   local p,q=nil,0;for _,r in pairs(j.matches) do p=p and math.min(p,r.p) or r.p;q=q+r.q end
   j.matches=nil;save(p and {{p=p,q=q}} or {},true)
  end

end
-- Price alarms and user-confirmed native purchase queue.
do
 local function alarms()
  market.alarms=market.alarms or {items={},lists={}}
  return market.alarms
 end
 local alert=CreateFrame('Frame',nil,UIParent,'BackdropTemplate');alert:SetSize(470,180);alert:SetPoint('CENTER',0,180);alert:SetFrameStrata('DIALOG');alert:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8'});alert:SetBackdropColor(.03,.09,.03,.97);alert:Hide()
 local message=alert:CreateFontString(nil,'OVERLAY','GameFontNormal');message:SetPoint('TOPLEFT',15,-15);message:SetWidth(440);message:SetJustifyH('LEFT')
 local dismiss=CreateFrame('Button',nil,alert,'UIPanelButtonTemplate');dismiss:SetSize(100,24);dismiss:SetPoint('BOTTOM',0,12);dismiss:SetText('Dismiss');dismiss:SetScript('OnClick',function() alert:Hide() end)
 checkAlarms=function(stamp)
  local a=alarms();local hits={}
  local function evaluate(rule,p,name)
   if not p then return end
   local hit=p<=rule.target
   if hit and not rule.hit then hits[#hits+1]=name..': '..money(p)..' (target '..money(rule.target)..')' end
   rule.hit=hit
  end
  local function fresh(id) local m=market.meta and market.meta[id];local d=market.latest[id];if m and m.t==stamp and d and d[1] then return d[1].p end end
  for id,r in pairs(a.items) do evaluate(r,fresh(id),nameOf(id)) end
  for n,r in pairs(a.lists) do local l=db.lists[n];local total=0;local valid=l and next(l);if valid then for id,q in pairs(l) do local p=fresh(id);if not p then valid=false;break end;total=total+p*q end end;if valid then evaluate(r,total,n) end end
  if #hits>0 then for _,v in ipairs(hits) do print('Forever Market low price: '..v) end;message:SetText('Low price alert!\n'..table.concat(hits,'\n',1,math.min(4,#hits))..(#hits>4 and '\nMore alerts in chat.' or ''));alert:Show();if PlaySound and SOUNDKIT then pcall(PlaySound,SOUNDKIT.RAID_WARNING or 8959) end end
 end
 StaticPopupDialogs.FM_ALARM={text='%s\nEnter target in gold (e.g. 0.92). Enter 0 to disable.',button1='Save',button2=CANCEL,hasEditBox=true,timeout=0,whileDead=true,hideOnEscape=true,OnShow=function(self,data) self.editBox:SetText(data.old and tostring(data.old.target/10000) or '');self.editBox:SetFocus() end,OnAccept=function(self,data) local n=tonumber(self.editBox:GetText());if not n or n<0 or n>100000000 then status:SetText('Invalid alarm target');return end;local p=math.floor(n*10000+.5);data.rules[data.key]=p>0 and {target=p,hit=false} or nil;status:SetText(p>0 and ('Alarm saved: '..money(p)) or 'Alarm disabled');refresh() end}
 local function alarm(kind) if not market then return end;local a=alarms();local key=kind=='item' and activeID or selected;if kind=='item' and not activeID then status:SetText('Select an item first');return end;local rules=kind=='item' and a.items or a.lists;StaticPopup_Show('FM_ALARM',kind=='item' and nameOf(key) or key,nil,{rules=rules,key=key,old=rules[key]}) end
 button(256,-430,94,'Item alarm',function() alarm('item') end)
 button(356,-430,96,'List alarm',function() alarm('list') end)
 local queue,at,spent
 local w=CreateFrame('Frame',nil,UIParent,'BackdropTemplate');w:SetSize(480,250);w:SetPoint('CENTER');w:SetFrameStrata('DIALOG');w:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8'});w:SetBackdropColor(0,0,0,.96);w:Hide()
 local text=w:CreateFontString(nil,'OVERLAY','GameFontNormal');text:SetPoint('TOPLEFT',15,-15);text:SetWidth(450);text:SetJustifyH('LEFT')
 local function qb(x,y,label,fn) local b=CreateFrame('Button',nil,w,'UIPanelButtonTemplate');b:SetSize(140,24);b:SetPoint('TOPLEFT',x,y);b:SetText(label);b:SetScript('OnClick',fn);return b end
 local function stop() purchaseActive=nil;w:Hide();queue=nil end
 local function showNext() local r=queue and queue[at];if not r then stop();status:SetText('Purchase queue finished');return end;text:SetText('Purchase queue '..at..' / '..#queue..'\n'..nameOf(r.id)..' x '..r.q..'\nRecorded estimate: '..money(r.p and r.p*r.q)..'\nAvailable gold: '..money(GetMoney())..'\nSearch in the native Auction House, check live price and quantity, and confirm there. Mark done only after buying.');end
 qb(15,-145,'Search item',function() if not opened then stop();return end;local r=queue[at];if not AH.IsThrottledMessageSystemReady() then status:SetText('Auction House busy');return end;local ok,err=pcall(AH.SendBrowseQuery,{searchString=nameOf(r.id),sorts={},filters={},itemClassFilters={}});if not ok then status:SetText(tostring(err)) end end)
 qb(165,-145,'Mark purchased',function() at=at+1;showNext() end)
 qb(315,-145,'Skip',function() at=at+1;showNext() end)
 qb(165,-185,'Cancel queue',stop)
 w:SetScript('OnHide',function() purchaseActive=nil;queue=nil end)
 w:RegisterEvent('AUCTION_HOUSE_CLOSED');w:SetScript('OnEvent',stop)
 buy=function(all,itemID) if not opened or job or purchaseActive then status:SetText('Open AH and finish active scan first');return end;queue={};for id,q in pairs(db.lists[selected]) do if all or id==itemID then local d=market.latest[id];queue[#queue+1]={id=id,q=q,p=d and d[1] and d[1].p} end end;if #queue==0 then status:SetText('Select an item or nonempty list');return end;table.sort(queue,function(a,b)return nameOf(a.id)<nameOf(b.id) end);at=1;purchaseActive=true;w:Show();showNext() end
 buyAllButton=button(896,-404,76,'Buy all',function() buy(true) end);buyAllButton:GetFontString():SetTextColor(.64,.83,.60);buyAllButton:Hide()
end
f:RegisterEvent('AUCTION_HOUSE_BROWSE_RESULTS_ADDED');f:RegisterEvent('AUCTION_HOUSE_BROWSE_FAILURE');f:RegisterEvent('AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED');f:RegisterEvent('ADDON_LOADED');f:RegisterEvent('AUCTION_HOUSE_SHOW');f:RegisterEvent('AUCTION_HOUSE_CLOSED');f:RegisterEvent('AUCTION_HOUSE_BROWSE_RESULTS_UPDATED');f:RegisterEvent('COMMODITY_SEARCH_RESULTS_UPDATED');f:RegisterEvent('ITEM_SEARCH_RESULTS_UPDATED')
f:SetScript('OnEvent',function(_,event,arg)
 if event=='ADDON_LOADED' and arg=='ForeverMarket' then ForeverBuyDB=ForeverBuyDB or {lists={Default={}},markets={}};db=ForeverBuyDB;db.lists=db.lists or {};db.markets=db.markets or {};selected=db.selected or 'Default';db.lists[selected]=db.lists[selected] or {};local key=tostring(GetCurrentRegion())..':'..tostring(GetRealmName())..':'..tostring(UnitFactionGroup('player'));db.markets[key]=db.markets[key] or {latest={},history={}};market=db.markets[key];market.latest=market.latest or {};market.history=market.history or {};listName:SetText(selected);refresh()
 elseif event=='AUCTION_HOUSE_SHOW' then opened=true;f:Show()
 elseif event=='AUCTION_HOUSE_CLOSED' then opened=false;if job then cancel('Auction House closed; scan cancelled.') end
 else local ok,err=pcall(result,event,arg);if not ok then cancel('Result error: '..tostring(err)) end
 end
end)
SLASH_FOREVERBUY1='/fbuy';SLASH_FOREVERBUY2='/fm';SlashCmdList.FOREVERBUY=function(msg) if msg=='debug' then debugMode=not debugMode;print('Forever Market debug: '..tostring(debugMode));return end;if f:IsShown() then f:Hide() else f:Show();refresh() end end
