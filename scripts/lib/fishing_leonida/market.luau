-- Fishing Leonida | Counter demand. Each instance belongs to one fishing session.
return function(F)
    local M={}
    F.market=M
    local types={
        truck={"BBQ / truck",3,6,130}, cafe={"Cafe",6,12,120},
        seafood={"Seafood",12,20,115}, sushi={"Sushi",6,12,135},
        grocery={"Grocer",20,35,100}, market={"Fish market",35,60,95},
        wholesale={"Wholesale",0,0,85}
    }
    -- Gameplay preferences, not a catalog of confirmed restaurant dishes.
    -- Each line lists the buyer class, everyday fish, then the rotating pool.
    local retail="snapper_r snapper_y mahi grouper_b catfish mackerel bass_lm yellowfin"
    local broad=retail.." grouper_t hogfish cobia drum bass_st porgy grunt snook amberjack bluefin sword"
    local shops={
        ["Palmer Fisheries"]={"wholesale"},
        ["Paul Fisher & Sons"]={"wholesale"},
        ["Kingfishers Dock"]={"market",broad,"permit spade bass_sr"},
        ["Bassrivers Seafood Market"]={"market",broad,"bluegill eel franken"},
        ["Ol' Smokey's Seafood Market"]={"market",broad,"eel herring bass_sr"},
        ["Shrimp & Save"]={"grocery",retail,"grunt porgy hogfish cobia"},
        ["Trotman's Super Market"]={"grocery",retail,"bass_st bluegill drum"},
        ["The Grain of Truth"]={"grocery",retail,"lionfish hogfish snook"},
        ["The Rusty Anchor"]={"seafood","mahi snapper_r snapper_y grouper_b grouper_t","cobia permit catfish"},
        ["Mariana's Cafeteria"]={"cafe","catfish bass_lm bluegill","snapper_r snapper_y"},
        ["The Flying Fish Cafe"]={"seafood","mahi snapper_r snapper_y grouper_b grouper_t","sword cobia"},
        ["Tiptop Seafood"]={"seafood","snapper_r snapper_y grouper_b grouper_t hogfish","cobia amberjack"},
        ["Chang Thai & Sushi"]={"sushi","bluefin yellowfin snapper_r snapper_y eel","mahi lionfish"},
        ["Mason's Shrimp Shack"]={"seafood","snapper_r snapper_y catfish grunt","mackerel porgy"},
        ["Patty's Oysters"]={"seafood","grouper_b grouper_t snapper_r snapper_y","mahi cobia"},
        ["Calypso's Crab House"]={"seafood","snapper_r snapper_y hogfish grouper_b grouper_t","amberjack drum"},
        ["Vivaneau Seafood"]={"seafood","snapper_r snapper_y","grouper_b hogfish"},
        ["Tasty Temaki"]={"sushi","bluefin yellowfin eel snapper_r snapper_y","sword mahi"},
        ["La Madre Cafeteria"]={"cafe","snapper_r snapper_y porgy grunt","mahi mackerel"},
        ["Rosita's Cuban Cafe"]={"cafe","snapper_r snapper_y grouper_b grouper_t mackerel","cobia mahi"},
        ["Seven Seas Seafood"]={"seafood","grouper_b grouper_t mahi sword","bluefin yellowfin"},
        ["Cafe Orquidea"]={"cafe","snapper_r snapper_y mahi","hogfish grouper_b"},
        ["Ningyo Sushi"]={"sushi","bluefin yellowfin eel","snapper_r snapper_y sword"},
        ["Flea Market BBQ Stand"]={"truck","catfish bass_lm","bluegill drum"},
        ["Bareback Bronc BBQ"]={"truck","catfish bass_lm","drum bass_st"}
    }
    local defaults={
        t={"truck","mackerel grunt","mahi catfish"},
        r={"seafood","mahi snapper_r snapper_y grouper_b","cobia catfish permit"},
        m={"market",broad,"eel permit lionfish"}
    }
    local function profile(shop)
        if not shop.own and shops[shop.name] then return shops[shop.name] end
        return defaults[shop.venue] or defaults.m
    end
    local function draw(site,day,salt)
        local seed=17
        for i=1,#site do seed=(seed*131+site:byte(i))%2147483647 end
        seed=(seed+day*7919+salt*104729)%2147483647
        return function(n)
            seed=(seed*48271+1)%2147483647
            return 1+seed%n
        end
    end
    local function special(site,day,pool)
        -- Six-day blocks contain one 1-, 2- and 3-day window in shuffled
        -- order. Some windows intentionally have no special.
        local offset=draw(site,0,1)(6)-1
        local block=math.floor((day+offset)/6)
        local sub=(day+offset)%6
        local lengths={1,2,3}
        local pick=draw(site,block,2)
        for i=3,2,-1 do
            local j=pick(i)
            lengths[i],lengths[j]=lengths[j],lengths[i]
        end
        for i,len in ipairs(lengths) do
            if sub<len then
                local roll=draw(site,block,10+i)
                if roll(100)>55 then return end
                local opts={}
                for k in pool:gmatch("%S+") do opts[#opts+1]=k end
                -- Alternate adjacent windows so the same special never
                -- accidentally runs longer than its advertised duration.
                local offsetKey=draw(site,0,4)(#opts)
                local index=1+(block*3+i+offsetKey)%#opts
                return opts[index],24+roll(16),len-sub
            end
            sub=sub-len
        end
    end
    function M.day(minutes)
        if type(minutes)=="number" and minutes>=300 then return math.floor((minutes-300)/1440) end
    end
    function M.demand(shop,day)
        if not day or not F.buyer(shop) then return end
        local site=F.site(shop)
        local p=profile(shop)
        local t=types[p[1]]
        local q={site=site,day=day,shop=shop,kind=p[1],label=t[1],pct=t[4],keys={},lines={},left=0}
        if p[1]=="wholesale" then q.unlimited=true;return q end
        local sold=F.sales and F.sales.day==day and F.sales.sites[site] or {}
        local function add(key,pct)
            q.keys[#q.keys+1]=key
            q.lines[key]={pct=pct,count=1}
        end
        for k in p[2]:gmatch("%S+") do add(k,t[4]) end
        local k,bonus,days=special(site,day,p[3])
        if k then
            q.special,q.days=k,days
            add(k,t[4]+bonus)
        end
        local roll=draw(site,day,3)
        q.capacity=t[2]-1+roll(t[3]-t[2]+1)
        for _=#q.keys+1,q.capacity do
            local line=q.lines[q.keys[roll(#q.keys)]]
            line.count=line.count+1
        end
        for _,key in ipairs(q.keys) do
            local line=q.lines[key]
            line.left=math.max(0,line.count-(sold[key] or 0))
            q.left=q.left+line.left
        end
        return q
    end
    function M.offer(q,key)
        if q.unlimited then return q.pct,math.huge end
        local line=q.lines[key]
        if line then return line.pct,line.left end
        return nil,0
    end
    function M.reserve(stock,price)
        local held=F.allocate(stock)
        return held
    end
    -- All eligible individuals are selectable. Bulk takes the best paid
    -- fish first within each quota. Stock and the order's fish stay intact.
    function M.quote(q,stock,price,reserved)
        local held=reserved or M.reserve(stock,price)
        local all,eligible,unit,used={}, {}, {}, {}
        local raw,protected,total=0,0,0
        for i,fish in ipairs(stock) do
            if not fish.cooked then
                raw=raw+1
                local pct,left=M.offer(q,fish.key)
                if held[fish] then protected=protected+1
                elseif left>0 then
                    local base=price(fish)
                    if base>0 then
                        unit[fish]=math.max(1,math.floor((base*pct+50)/100))
                        all[#all+1]={f=fish,n=i}
                    end
                end
            end
        end
        table.sort(all,function(a,b)
            if unit[a.f]~=unit[b.f] then return unit[a.f]>unit[b.f] end
            if a.f.grams~=b.f.grams then return a.f.grams>b.f.grams end
            return a.n<b.n
        end)
        for i,item in ipairs(all) do
            local fish=item.f
            all[i]=fish
            local key=fish.key
            local _,left=M.offer(q,key)
            if (used[key] or 0)<left then
                used[key]=(used[key] or 0)+1
                eligible[#eligible+1]=fish
                total=total+unit[fish]
            end
        end
        return {q=q,all=all,list=eligible,unit=unit,used=used,total=total,held=protected,raw=raw}
    end
    -- Revalidate even individual sales against a fresh quote. The caller
    -- saves the returned ledger and inventory together before publishing.
    function M.prepare(quote,stock,list)
        local q=quote.q
        local sites,counts={},{}
        if F.sales and F.sales.day==q.day then
            for site,map in pairs(F.sales.sites) do sites[site]=map end
        end
        local map={}
        for k,n in pairs(sites[q.site] or {}) do map[k]=n end
        for _,fish in ipairs(list) do
            if not quote.unit[fish] then return end
            local key=fish.key
            local _,left=M.offer(q,key)
            counts[key]=(counts[key] or 0)+1
            if counts[key]>left then return end
            if not q.unlimited then map[key]=(map[key] or 0)+1 end
        end
        local remaining,total=F.sale(stock,list,function(f) return quote.unit[f] end)
        if not remaining then return end
        if not q.unlimited then sites[q.site]=map end
        return remaining,total,{day=q.day,sites=sites}
    end
    function M.encode(sales)
        if not sales or not next(sales.sites) then return end
        local groups={}
        for site,map in pairs(sales.sites) do
            local keys={}
            for key,n in pairs(map) do keys[#keys+1]=key.."="..n end
            table.sort(keys)
            groups[#groups+1]=site..":"..table.concat(keys,",")
        end
        table.sort(groups)
        return "^M1,"..sales.day.."/"..table.concat(groups,"/")
    end
    function M.decode(data,catalog)
        local day,body=data:match("^%^M1,(%d+)/(.+)$")
        day=tonumber(day)
        if not day or day>4000000 then return end
        local sales={day=day,sites={}}
        for row in (body.."/"):gmatch("([^/]*)/") do
            local site,fields=row:match("^([%d.,%-]+):(.+)$")
            if not site or not site:match("^%-?%d+%.%d%d,%-?%d+%.%d%d,%-?%d+%.%d%d$") or sales.sites[site] then return end
            local map={}
            for token in (fields..","):gmatch("([^,]*),") do
                local key,n=token:match("^([%w_]+)=(%d+)$")
                n=tonumber(n)
                if not key or not catalog[key] or map[key] or not n or n<1 or n>60 then return end
                map[key]=n
            end
            sales.sites[site]=map
        end
        return sales
    end
    function M.limitText(q)
        if q.unlimited then return "Unlimited" end
        return q.left.."/"..q.capacity.." left"
    end
    function M.rate(key,pct)
        return string.format("$%.2f/lb",math.floor(F.rates[key]*pct+.5)/100)
    end
    function M.wanted(q,key,name)
        local pct,n=M.offer(q,key)
        if not pct then return name.." / Not buying" end
        local status=q.unlimited and "Any" or (n==0 and "Filled" or tostring(n))
        return (q.special==key and "Special  " or "")..name.."  /  "..status.."  /  "..pct.."%"
    end
    function M.lineKeys(q)
        local keys={}
        if q.special then keys[1]=q.special end
        for _,k in ipairs(q.keys) do if q.special~=k then keys[#keys+1]=k end end
        return keys
    end
    -- The phone is read-only apart from explicit GPS selection. All pages
    -- use the same demand and fish allocation as physical counters.
    function M.phone(e)
        local button,caption=e.button,e.caption
        local function view()
            local day=M.day(e.stamp())
            local x,y=e.coords()
            if not day or not x then e.home("Market unavailable");return end
            local sites,seen={},{}
            for _,item in ipairs(F.directory(e.shops(),x,y)) do
                local q=M.demand(item.shop,day)
                if not seen[q.site] then
                    q.distance=item.label:match("    (.+)$") or ""
                    sites[#sites+1]=q
                    seen[q.site]=true
                end
            end
            return day,sites
        end
        local function page(title,day,rows,parent)
            button(rows,"Back",parent)
            rows[1].marketDay=day
            rows[1].marketLedger=F.sales
            rows[1].marketOrder=F.jobs
            rows[1].marketStock=e.stock()
            rows[1].marketCount=#e.stock()
            e.stage(title,rows,parent)
        end
        local function listPage(title,day,items,start,row,go,parent)
            local rows={}
            for i=start,math.min(start+6,#items) do row(rows,items[i]) end
            if start+7<=#items then button(rows,"Next",function() go(start+7) end) end
            if start>1 then button(rows,"Previous",function() go(start-7) end) end
            page(title,day,rows,parent)
        end
        local function detail(shop,parent)
            local day=M.day(e.stamp())
            local q=M.demand(shop,day)
            if not q then return e.home("Buyer unavailable") end
            local function again() detail(shop,parent) end
            local result=M.quote(q,e.stock(),e.price)
            local rows={}
            caption(rows,q.label.."   "..q.pct.."%   "..M.limitText(q))
            if shop.area then table.insert(rows,1,{kind="info",label="Outside in "..shop.area}) end
            button(rows,"Set GPS to counter",function() e.route(shop,again) end)
            caption(rows,"Can sell "..#result.list.." fish   $"..result.total)
            if result.held>0 then caption(rows,result.held.." reserved for order") end
            local revenue={}
            for _,fish in ipairs(result.list) do
                revenue[fish.key]=(revenue[fish.key] or 0)+result.unit[fish]
            end
            local keys=M.lineKeys(q)
            if q.unlimited then
                caption(rows,"All raw species accepted")
                for k in pairs(revenue) do keys[#keys+1]=k end
                table.sort(keys,function(a,b) return e.name(a)<e.name(b) end)
            end
            for _,key in ipairs(keys) do
                local pct,n=M.offer(q,key)
                local extra=key==q.special and ("Special "..q.days.."d / ") or ""
                local qty=q.unlimited and "Unlimited" or n.." left"
                local count,subtotal=result.used[key] or 0,revenue[key] or 0
                local title=e.name(key)
                local function breakdown()
                    local list={}
                    caption(list,shop.name)
                    caption(list,extra..qty)
                    caption(list,M.rate(key,pct).." at "..pct.."%")
                    caption(list,"Can sell "..count.." fish   $"..subtotal)
                    button(list,"Set GPS to counter",function() e.route(shop,breakdown) end)
                    page(title,day,list,again)
                end
                button(rows,title..(count>0 and ("   $"..subtotal) or ""),breakdown,
                    extra..qty.." / "..M.rate(key,pct).." / "..pct.."%")
            end
            page(shop.name,day,rows,parent)
        end
        local function ranked(a,b)
            if a.score~=b.score then return a.score>b.score end
            return a.rank<b.rank
        end
        local function where(parent,start)
            local day,sites=view()
            if not day then return end
            local stock=e.stock()
            local reserved=M.reserve(stock,e.price)
            local items={}
            for i,q in ipairs(sites) do
                local quote=M.quote(q,stock,e.price,reserved)
                if quote.total>0 then
                    items[#items+1]={q=q,rank=i,score=quote.total,n=#quote.list}
                end
            end
            if #items==0 then
                local rows={}
                caption(rows,next(reserved) and "Order fish set aside" or "No eligible fresh fish")
                return page("Where to Sell My Catch",day,rows,parent)
            end
            table.sort(items,ranked)
            local function go(i) where(parent,i) end
            listPage("Where to Sell My Catch",day,items,start,function(rows,item)
                local q=item.q
                button(rows,q.shop.name,function() detail(q.shop,function() go(start) end) end,
                    "$"..item.score.." / "..item.n.." fish / "..q.distance)
            end,go,parent)
        end
        local report
        local function prices(key,parent,start)
            local day,sites=view()
            if not day then return end
            local items={}
            for i,q in ipairs(sites) do
                local pct,n=M.offer(q,key)
                if n>0 then items[#items+1]={q=q,n=n,score=pct,rank=i} end
            end
            table.sort(items,ranked)
            local function go(i) prices(key,parent,i) end
            listPage(e.name(key),day,items,start,function(rows,item)
                local q=item.q
                button(rows,q.shop.name,function() detail(q.shop,function() go(start) end) end,
                    M.rate(key,item.score).." / "..(q.unlimited and "Unlimited" or item.n.." left").." / "..q.distance)
            end,go,parent)
        end
        local function species(start)
            local day,sites=view()
            if not day then return end
            local items={}
            for key in pairs(F.rates) do
                local count,best=0,0
                for _,q in ipairs(sites) do
                    local pct,n=M.offer(q,key)
                    if n>0 then count=count+1;best=math.max(best,pct) end
                end
                if count>0 then items[#items+1]={name=e.name(key),key=key,n=count,pct=best} end
            end
            table.sort(items,function(a,b) return a.name<b.name end)
            listPage("Browse by species",day,items,start,function(rows,item)
                button(rows,item.name,function() prices(item.key,function() species(start) end,1) end,
                    item.n.." buyers / Best "..M.rate(item.key,item.pct))
                rows[#rows].species=item.key
            end,species,report)
        end
        local function specials(start)
            local day,sites=view()
            if not day then return end
            local items={}
            for i,q in ipairs(sites) do
                if q.special and q.lines[q.special].left>0 then
                    items[#items+1]={q=q,rank=i,score=q.lines[q.special].pct}
                end
            end
            table.sort(items,ranked)
            if #items==0 then
                local rows={}
                caption(rows,"No open specials")
                return page("Hot commodities",day,rows,report)
            end
            listPage("Hot commodities",day,items,start,function(rows,item)
                local q=item.q
                button(rows,e.name(q.special).."   +"..(item.score-100).."%",function()
                    detail(q.shop,function() specials(start) end)
                end,q.shop.name.." / "..q.lines[q.special].left.." left")
            end,specials,report)
        end
        report=function()
            local day=M.day(e.stamp())
            if not day then return e.home("Market unavailable") end
            local rows={}
            button(rows,"Hot commodities",function() specials(1) end,"Open specials by premium")
            button(rows,"Browse by species",function() species(1) end,"Best price per pound")
            button(rows,"Where to Sell My Catch",function() where(report,1) end,"Best single-stop payouts")
            button(rows,"Find fish buyers",e.buyers)
            caption(rows,"Demand resets at 5 AM")
            caption(rows,"Rates before trophy & size adjustments")
            page("Market Report",day,rows,e.home)
        end
        return {report=report,where=function() where(e.home,1) end,detail=detail}
    end
end
