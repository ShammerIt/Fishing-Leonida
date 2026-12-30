-- Story-owned contracts. A shift changes two slots; deadlines start on acceptance.
return function(F,recipes,catalog)
    local cycle=catalog(function(id,buyer,title,brief,kind,personal,meeting,hours,a,b,floor,pct,lines)
        local count=0
        for _,q in ipairs(lines) do count=count+q.count end
        recipes[id]={id=id,customer=buyer,title=title,why=brief,kind=kind,individual=personal,
            meeting=meeting,hours=hours,opens=a,closes=b,minimum=floor,pct=pct-100,
            lines=lines,count=count,key=lines[1].key,grams=lines[1].grams}
    end)
    F.jobs={}
    F.history={}
    function F.shift(now)
        local hour=math.floor(now/60)%24
        return math.floor((now-300)/1440)*3+((hour>=18 or hour<5) and 2 or (hour>=12 and 1 or 0))
    end
    local function batch(day)
        -- Shuffle ten-day blocks independently. Every brief appears once
        -- per cycle with at least 21 days between consecutive appearances.
        local block=math.floor(day/10)
        local seed=(block*7919+3817)%2147483647
        local indices={1,2,3,4,5,6,7,8,9,10}
        for i=10,2,-1 do
            seed=seed*48271%2147483647
            local j=seed%i+1
            indices[j],indices[i]=indices[i],indices[j]
        end
        return cycle[block%3*10+indices[day%10+1]]
    end
    function F.board(shops,now)
        local shift=F.shift(now)
        local day=math.floor(shift/3)
        local today,yesterday=batch(day),batch(day-1)
        local points,taken,out={},{},{}
        for _,s in ipairs(shops) do
            if F.handoff(s) and not s.area and not points[s.name] then points[s.name]=s end
        end
        for _,job in ipairs(F.jobs) do taken[job.spec.id]=true end
        for i=1,6 do
            local set=i<=2*(1+shift%3) and today or yesterday
            local spec=recipes[set[i]]
            local shop=points[spec.meeting]
            local last=F.history[spec.id]
            if shop and not taken[spec.id] and (not last or now>=last+20160) then
                out[#out+1]={shop=shop,spec=spec,shift=shift}
            end
        end
        return out
    end
    function F.contains(job)
        for _,v in ipairs(F.jobs) do if job==v then return true end end
        return false
    end
    function F.atSite(shop)
        local list={}
        if not F.order then return list end
        local site=F.site(shop)
        for _,job in ipairs(F.jobs) do
            if job.site==site then list[#list+1]=job end
        end
        return list
    end
    function F.blockReason(spec)
        if #F.jobs>=3 then return "Three active orders" end
        local needed=spec.count
        for _,job in ipairs(F.jobs) do
            if job.spec==spec then return "Already accepted" end
            needed=needed+job.spec.count
        end
        if needed>F.capacity then return "Need "..needed.." cooler slots" end
    end
    function F.restoreOrders(state)
        F.round=state.round or 0
        F.jobs=state.jobs or (state.order and {state.order} or {})
        F.order=F.jobs[1]
        F.history=state.history or {}
        F.expired=nil
    end
    -- Build a snapshot first. The host publishes it only after the same
    -- story write as the fish, earned dollars, net and walk-up ledger.
    function F.transition(now,add,remove,paid,expire)
        local jobs,history={},{}
        for key,t in pairs(F.history) do
            if now<t+20160 then history[key]=t end
        end
        for _,v in ipairs(F.jobs) do
            if v==remove or (expire and v.due and v.due<=now) then
                if v.spec.lines then history[v.spec.id]=now end
            elseif expire and not v.due then
                jobs[#jobs+1]={spec=v.spec,site=v.site,due=now+expire(v)*1440}
            else jobs[#jobs+1]=v end
        end
        if add then jobs[#jobs+1]=add end
        return {round=F.round+(paid and 1 or 0),jobs=jobs,order=jobs[1],history=history}
    end
    local legacyRead,legacyWrite=F.orderRecord,F.orderSuffix
    function F.orderRecord(state,token)
        if token:sub(1,4)~="!S1," then return legacyRead(state,token) end
        local count,orders,ledger=token:match("^!S1,(%d+)|([^|]*)|([^|]*)$")
        if not count or tonumber(count)>99999999 or state.round then return false end
        local jobs,seen,history={},{},{}
        if orders~="" then
            for row in (orders.."/"):gmatch("([^/]*)/") do
                local id,time,site=row:match("^([a-z0-9]+):(%d+):(.+)$")
                local x,y,z
                if site then x,y,z=site:match("^(%-?%d+%.%d%d),(%-?%d+%.%d%d),(%-?%d+%.%d%d)$") end
                if not x or not recipes[id] or seen[id] or #jobs>=3 or state.tier==0
                    or tonumber(time)>6000000000 or (time=="0" and recipes[id].lines)
                    or math.max(math.abs(tonumber(x)),math.abs(tonumber(y)),math.abs(tonumber(z)))>50000 then return false end
                jobs[#jobs+1]={spec=recipes[id],site=site,due=tonumber(time)>0 and tonumber(time) or nil}
                seen[id]=true
            end
        end
        if ledger~="" then
            for row in (ledger.."/"):gmatch("([^/]*)/") do
                local id,time=row:match("^(fls%d+):(%d+)$")
                if not recipes[id] or history[id] or seen[id] or tonumber(time)>6000000000 then return false end
                history[id]=tonumber(time)
            end
        end
        state.round,state.jobs,state.order,state.history=tonumber(count),jobs,jobs[1],history
        return true
    end
    function F.orderSuffix(state)
        local t=state or F
        if not t.jobs or (#t.jobs==0 and not next(t.history)) then return legacyWrite(state) end
        local rows,done={},{}
        for _,v in ipairs(t.jobs) do
            assert(recipes[v.spec.id]==v.spec)
            rows[#rows+1]=string.format("%s:%.0f:%s",v.spec.id,v.due or 0,v.site)
        end
        for id,time in pairs(t.history) do done[#done+1]=string.format("%s:%.0f",id,time) end
        table.sort(done)
        return ";!S1,"..t.round.."|"..table.concat(rows,"/").."|"..table.concat(done,"/")
    end
    local function fits(line,fish)
        return not fish.cooked and (line.key=="any" or line.key==fish.key) and fish.grams>=line.grams
    end
    function F.matches(spec,fish)
        for _,line in ipairs(spec.lines or {spec}) do
            if fits(line,fish) then return true end
        end
        return false
    end
    -- Allocate each physical catch once. Earlier deadlines win ties in
    -- demand, then acceptance order. Leave larger specimens for high minima.
    function F.allocate(stock,preview)
        local rows,held,plan={},{},{}
        for i,v in ipairs(F.jobs) do
            rows[i]={spec=v.spec,due=v.due or 0,index=i}
        end
        table.sort(rows,function(a,b)
            if a.due==b.due then return a.index<b.index end
            return a.due<b.due
        end)
        if preview then rows[#rows+1]={spec=preview} end
        for _,row in ipairs(rows) do
            local spec=row.spec
            if not plan[spec] then
                local picks={counts={}}
                plan[spec]=picks
                for n,line in ipairs(spec.lines or {spec}) do
                    local pool={}
                    for i,f in ipairs(stock) do
                        if not held[f] and fits(line,f) then pool[#pool+1]=i end
                    end
                    table.sort(pool,function(i,j)
                        local a,b=stock[i],stock[j]
                        if a.grams==b.grams then return i<j end
                        return a.grams<b.grams
                    end)
                    picks.counts[n]=math.min(#pool,line.count)
                    for i=1,picks.counts[n] do
                        local item=stock[pool[i]]
                        picks[#picks+1]=item
                        held[item]=spec
                    end
                end
            end
        end
        return held,plan
    end
    function F.quote(spec,stock,price)
        local _,plan=F.allocate(stock,spec)
        local chosen=plan[spec]
        if #chosen<spec.count then return chosen end
        local left,base=F.sale(stock,chosen,price)
        if not left then return chosen end
        local amount=math.max(spec.minimum or (F.rush(spec) and 500 or 0),
            base+math.max(1,math.floor(base*spec.pct/100+.5)))
        return chosen,amount,base,left
    end
    function F.includesOrder(list,stock,price)
        local held=F.allocate(stock)
        for _,v in ipairs(list) do if held[v] then return true end end
        return false
    end
end
