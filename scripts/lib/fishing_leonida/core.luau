-- Fishing Leonida | Phase 1. One story-owned cooler, one ordered list of catches.
-- Keep this module free of global game state. Each host creates its own session.
return function(install,catalogData)
    local F = {capacity=0, tier=0, generation=nil, active=false, mapAttempt=0, nextTry=0}
    -- Shared caps for current catch checks, listing text and persisted overflow.
    F.wells={skivvy=8,airgator=8,bombora=12,lurepredator=20,seaenchantress=24,rhode=30,hemming=36,fortune=54,cretacean=72}
    local validBonus={}
    for _,amount in pairs(F.wells) do validBonus[amount]=true end
    -- Game dollars per whole pound. Five dockside benchmarks, other rates
    -- tuned for play. Trophy bonus is applied once, before dollar rounding.
    local rates={
        snapper_r=5.38,snapper_y=4.50,grouper_b=6.87,mackerel=1.67,mahi=3.32,
        barracuda=1.30,bass_lm=3.50,bass_sr=3.75,bass_st=3.25,bluegill=1.75,
        koi=2.00,catfish=1.60,chubsucker=.60,cobia=3.80,damsel=.50,
        drum=1.40,eel=3.25,moray_g=.65,moray_s=.65,salt=1.20,sweet=1.10,
        franken=2.40,gar=.80,goliath=.55,grouper_t=5.60,grunt=1.40,
        herring=.60,hogfish=6.25,amberjack=1.90,lionfish=5.75,parrot=.90,
        permit=3.20,pickerel=1.35,porgy=2.10,eagleray=.35,sailfish=.95,
        blacktip=1.00,bullshark=.55,hammer=.40,nurse=.40,tiger=.35,
        snook=3.15,spade=1.65,stingray=.45,sunfish=1.50,sword=4.75,
        tarpon=.80,bluefin=6.00,yellowfin=4.25
    }
    F.rates=rates
    function F.marketPrice(key,grams,trophy)
        local rate=rates[key]
        if not rate or grams<=0 then return 0 end
        local dollars=grams/453.59237*rate
        -- Large singles still gain value, with diminishing returns above $100.
        if dollars>100 then dollars=100+50*math.log(1+(dollars-100)/50) end
        return math.max(1,math.floor(dollars*(trophy and 1.2 or 1)+.5))
    end
    F.sizes={10,25,50,100}
    F.prices={50,150,350,800}
    F.names={"Basic","Sportsman","Professional","Commercial"}
    F.key="Fishing Leonida 3"
    F.importKey="Fishing Leonida 2"
    F.previous="Fishing Leonida 1"
    F.oldKey="Fischkorb"
    local function number(n,max)
        return type(n)=="number" and n>=0 and n<=max and n%1==0
    end
    -- Stable IDs are saved. Add new recipes at the end of each rotation.
    local requests={}

    local function request(id,customer,key,count,grams,pct,why)

        requests[id]={id=id,customer=customer,key=key,count=count,grams=grams,pct=pct,why=why}

    end
    request("m1","Dockside market","any",1,0,25,"One fresh catch for the counter.")
    request("m2","Market sampler","any",3,0,35,"Three fish for the weekend crowd.")
    request("m3","Seafood counter","any",1,1000,30,"Something big for the front window.")
    request("r1","The Last Resort","snapper_y",2,0,50,"Two yellowtails for the dinner special.")
    request("r2","Table for Tuna","mahi",1,4000,60,"Six reservations. One empty icebox.")
    request("r3","Bone Appetit","catfish",2,0,50,"Friday fish fry. Bring the catfish.")
    request("r4","The Last Resort","snapper_r",1,2000,60,"The chef wants a whole red snapper.")
    request("r5","Table for Tuna","cobia",1,0,50,"Cobia steaks for the lunch rush.")
    request("r6","Bone Appetit","hogfish",1,1000,60,"Our catch of the day just swam away.")
    request("t1","Fin Diesel Tacos","mackerel",1,0,40,"Need fish for the taco truck.")
    request("t2","Batter Up","grunt",2,0,50,"Two for the fryer. No substitutions.")
    request("t3","Hook & Roll","snapper_y",1,500,50,"Yellowtail wraps are back on the menu.")
    request("t4","Batter Up","bluegill",3,0,55,"Three panfish for the lunch line.")
    request("t5","Fin Diesel Tacos","mahi",1,0,40,"Sold out of mahi before we opened.")
    request("t6","Hook & Roll","porgy",2,0,50,"Small fish. Big sandwich.")
    request("p1","Dale","bass_lm",1,1500,75,"My dating profile needs a better fish.")
    request("p2","Marisol","catfish",1,0,60,"Been craving fried catfish all week.")
    request("p3","Wade","drum",1,3000,75,"Told my boss I was out fishing. Help.")
    request("p4","Bev","bluegill",1,200,75,"My grandson bet me I couldn't catch one.")
    request("p5","Ray","snook",1,0,60,"I owe my neighbor a fish and an apology.")
    request("p6","Lenny","mackerel",1,750,75,"I've got a smoker and a very long weekend.")
    request("u1","Dale","bass_lm",1,2000,400,"She's on her way. I said I caught a monster.")
    request("u2","Marisol","snapper_r",1,1500,400,"The wedding caterer just quit.")
    request("u3","Wade","mahi",1,3500,400,"My boss wants to see the catch. Today.")
    request("u4","Bev","catfish",1,1000,400,"Family reunion. My freezer just died.")
    request("u5","Ray","snook",1,2000,400,"My neighbor is still waiting for that apology.")
    request("u6","Lenny","cobia",1,2000,400,"The smoker is hot. The cooler is empty.")
    request("b1","Bulk order","any",8,0,15,"Stocking up for the weekend. Mixed catch is fine.")
    request("b2","Bulk order","catfish",5,0,20,"Five catfish for a community fish fry.")
    request("b3","Bulk order","snapper_y",6,0,20,"We have a group booking next week.")
    F.venues={r="Seafood restaurant",t="Food truck",m="Fish market"}
    -- Regional leads only. These strings never enter the map or catch code.
    F.areas={
        bass_lm="Fairyland Forest", bluegill="Leonida Keys", catfish="Lake Leonida",
        cobia="Emerald Springs", drum="Port Gellhorn", grunt="Watson Bay",
        hogfish="St. Joseph", mackerel="Watson Bay", mahi="Capri",
        porgy="Grassrivers", snapper_r="Capri", snapper_y="Capri", snook="Washington Beach"
    }
    -- Approximate storefronts from the local map catalog. Zero is a stable
    -- 2D site key, never the height for a prompt or a pedestrian.
    function F.storefronts()
        local list={}
        local function add(name,area,x,y,venue)
            list[#list+1]={name=name,area=area,x=x,y=y,z=0,kind="sell",venue=venue or "r"}
        end
        add("The Rusty Anchor","Key Lento",-2271.6,-5256.9)
        add("Mariana's Cafeteria","Hamlet",-2595.7,-3180.0)
        add("Bassrivers Seafood Market","Watson Bay",-5213.0,-3124.9,"m")
        add("Ol' Smokey's Seafood Market","Watson Bay",-4989.9,-3435.8,"m")
        add("The Flying Fish Cafe","Watson Bay",-4717.3,-3380.2)
        add("Tiptop Seafood","Watson Bay",-4753.5,-3401.6)
        add("Chang Thai & Sushi","Capri",-6702.1,-115.5)
        add("Mason's Shrimp Shack","Port Gellhorn",-6558.1,4331.4)
        add("Patty's Oysters","Port Gellhorn",-6695.7,3772.6)
        add("Trotman's Super Market","Millport",-1124.5,6474.9,"m")
        add("The Grain of Truth","Belville",-1468.6,2788.3,"m")
        add("Calypso's Crab House","La Perle",-1046.6,1603.3)
        add("Vivaneau Seafood","La Perle",-939.7,1268.1)
        add("Tasty Temaki","Tequesta",-918.5,-1067.9)
        add("La Madre Cafeteria","Rockridge",-1208.2,685.9)
        add("Rosita's Cuban Cafe","Little Cuba",-1283.9,394.3)
        add("Seven Seas Seafood","Ocean Beach",1946.9,597.9)
        add("Cafe Orquidea","Ocean Beach",1703.9,1128.9)
        add("Ningyo Sushi","Ocean Beach",1729.5,928.2)
        return list
    end
    function F.inRange(shop,x,y,z,r)
        local d=(shop.x-x)^2+(shop.y-y)^2
        if shop.area then return d<=20^2 end
        return d+(shop.z-z)^2<=r*r
    end
    function F.site(shop)
        return string.format("%.2f,%.2f,%.2f",shop.x,shop.y,shop.z)
    end
    function F.meeting(shop) return shop.name=="Chuck's Tackle & Shot" end
    function F.handoff(shop) return F.meeting(shop) or F.buyer(shop) end
    function F.rush(spec) return spec.kind=="Rush" or spec.id:sub(1,1)=="u" end
    function F.personal(spec) if spec.lines then return spec.individual end; return F.rush(spec) or spec.id:sub(1,1)=="p" end
    function F.orderBuyer(spec,shop)
        if spec.lines or F.personal(spec) or not shop then return spec.customer end
        return shop.name
    end
    local function venue(s) return s.venue or (F.dual(s) and "r" or "m") end
    -- The clock's month index starts at zero. Full days include leap days.
    function F.minutes(y,m,d,h,n)
        if not number(y,9999) or y<1 or not number(m,11) or not number(d,31) or d<1
            or not number(h,23) or not number(n,59) then return end
        local days={31,28,31,30,31,30,31,31,30,31,30,31}
        if y%4==0 and (y%100~=0 or y%400==0) then days[2]=29 end
        if d>days[m+1] then return end
        local a=y-1
        local day=365*a+math.floor(a/4)-math.floor(a/100)+math.floor(a/400)+d-1
        for j=1,m do day=day+days[j] end
        return day*1440+h*60+n
    end
    function F.terms(spec,s)
        if spec.lines then
            local window=spec.closes==24 and "Anytime" or string.format("%02d:00-%02d:00",spec.opens,spec.closes)
            return spec.hours/24,spec.opens,spec.closes,window
        end
        if F.rush(spec) then return .25,0,24,"Rush" end
        if spec.id:sub(1,1)=="b" then return 5,0,24,"Bulk / Anytime" end
        if F.personal(spec) then
            if spec.id=="p2" or spec.id=="p4" or spec.id=="p6" then return 3,17,21,"5-9 PM" end
            return 2,0,24,"Anytime"
        end
        if s and venue(s)=="r" then return 3,6,11,"6-11 AM" end
        if s and venue(s)=="t" then return 2,10,16,"10 AM-4 PM" end
        return 3,0,24,"Anytime"
    end
    function F.window(order,s,now)
        if not now or not order.due then return false,"Checking game time" end
        local left=order.due-now
        if left<=0 then return false,"Order expired" end
        local _,a,b,text=F.terms(order.spec,s)
        local hour=math.floor(now/60)%24
        local open=hour>=a and hour<b
        local remain=left>=1440 and string.format("%dd %dh",math.floor(left/1440),math.floor(left/60)%24)
            or string.format("%dh %02dm",math.floor(left/60),left%60)
        return open,(open and "" or "Closed   ")..text.."   /   "..remain.." left"
    end
    -- Continue reading pre-marketplace contracts and historical receipts.
    F.round=0
    function F.orderRecord(state,token)
        local due
        if token:find("|",1,true) then
            local base,deadline,day,history=token:match("^([^|]+)|(%d+)|(%d+)|([^|]*)$")
            if not base or not number(tonumber(deadline),6000000000) or not number(tonumber(day),4000000) then return false end
            token=base
            if deadline~="0" then due=tonumber(deadline) end
            state.saleDay=tonumber(day)
            state.filled={}
            for row in history:gmatch("[^/]+") do
                local name,site=row:match("^([a-z0-9]+)@(%-?%d+%.%d%d,%-?%d+%.%d%d,%-?%d+%.%d%d)$")
                if not name or not requests[name] or state.filled[row] then return false end
                state.filled[row]=true
            end
        end
        local round,id,site=token:match("^!([0-9]+),([a-z0-9]+),(.+)$")
        round=tonumber(round)
        if state.round or not number(round,99999999) then return false end
        state.round=round
        if id=="none" then return not due and site=="-" end
        if not requests[id] or state.tier==0 then return false end
        local x,y,z=site:match("^(%-?%d+%.%d%d),(%-?%d+%.%d%d),(%-?%d+%.%d%d)$")
        if not x or math.max(math.abs(tonumber(x)),math.abs(tonumber(y)),math.abs(tonumber(z)))>50000 then return false end
        state.order={spec=requests[id],site=site,due=due}
        return true
    end
    function F.orderSuffix(nextState)
        local round,order=F.round,F.order
        if nextState then round,order=nextState.round,nextState.order end
        assert(number(round,99999999))
        local state=nextState or F
        if not order and round==0 and not state.saleDay then return "" end
        local suffix=""
        if state.saleDay or (order and order.due) then
            local list={}
            for k in pairs(state.filled or {}) do list[#list+1]=k end
            table.sort(list)
            suffix=string.format("|%.0f|%d|%s",order and order.due or 0,state.saleDay or 0,table.concat(list,"/"))
        end
        if not order then return ";!"..round..",none,-"..suffix end
        assert(order.spec==requests[order.spec.id])
        return ";!"..round..","..order.spec.id..","..order.site..suffix
    end
    install(F,requests,catalogData)
    function F.level(tier)
        F.tier=tier
        F.capacity=F.sizes[tier] or 0
    end
    -- No writes to the old save. Reject unknown or partial records instead of
    -- silently discarding a species, cooked state, ownership or purchase.
    function F.parse(data,old,catalog)
        local out={tier=0,fish={},earned=0}
        if not data or data=="" then return out end
        if type(data)~="string" or #data>32768 then return nil,"invalid length" end
        local source={}
        for part in (data..";"):gmatch("([^;]*);") do source[#source+1]=part end
        if source[1]~=(old and "1" or "FL1") then return nil,"unknown version" end
        out.earned=tonumber(source[2])
        if not number(out.earned,9007199254740991) then return nil,"invalid earnings" end
        if not old then
            out.tier=tonumber(source[3])
            if not number(out.tier,#F.sizes) then return nil,"invalid cooler" end
        end
        for i=(old and 3 or 4),#source do
            local v=source[i]
            if v=="+well" then
                if old or i~=4 or out.tier==0 then return nil,"bad livewell" end
                out.well=true
            elseif v:sub(1,3)=="%N1" or v:sub(1,3)=="%N2" then
                if old or out.tier==0 or out.net then return nil,"bad net record" end
                local version,x,y,z,t,k,tail=v:match("^%%N([12]),(-?%d+),(-?%d+),(-?%d+),(%d+),(%d+)(.*)$")
                x,y,z,t,k=tonumber(x),tonumber(y),tonumber(z),tonumber(t),tonumber(k)
                if not x or math.abs(x)>3276800 or math.abs(y)>3276800 or math.abs(z)>250000
                    or not number(t,5260000000) or not number(k,11) then return nil,"invalid net" end
                local items={}
                if version=="1" then
                    -- Old sets only stored a timer, never individual unhauled fish.
                    if tail~="" then return nil,"invalid timer net" end
                    k=0
                else
                    while tail~="" do
                        local key,weight,rest=tail:match("^,([%w_]+):(%d+)(.*)$")
                        local grams=tonumber(weight)
                        if not key or not catalog[key] or not number(grams,99999999)
                            or grams<1 or k+#items>=12 then return nil,"invalid net catch" end
                        items[#items+1]={key=key,grams=grams}
                        tail=rest
                    end
                    if k>0 and #items==0 then return nil,"empty partial haul" end
                end
                out.net={x=x/100,y=y/100,z=z/100,start=t,taken=k,items=items}
            elseif v:sub(1,4)=="^M1," then
                if old or out.sales then return nil,"invalid counter ledger" end
                out.sales=F.market.decode(v,catalog)
                if not out.sales then return nil,"invalid counter sales" end
            elseif v:sub(1,1)=="!" then
                if old or i~=#source or not F.orderRecord(out,v) then return nil,"invalid order" end
            elseif v:sub(1,1)=="@" then
                local x,y,z,h=v:match("^@([%d.%-]+),([%d.%-]+),([%d.%-]+),([%d.%-]+)$")
                x,y,z,h=tonumber(x),tonumber(y),tonumber(z),tonumber(h)
                if out.box or not x or not y or not z or not h or math.max(math.abs(x),math.abs(y),math.abs(z),math.abs(h))>50000 then
                    return nil,"invalid position"
                end
                out.box={x=x,y=y,z=z,h=h}
            elseif v=="&car" or v:match("^&car,[%w_]+$") then
                if not out.box or out.box.car then return nil,"invalid vehicle record" end
                out.box.car=true
                if #v>5 then out.box.model=v:sub(6) end
            else
                if old and v:sub(1,1)=="~" then
                    if not out.box then return nil,"missing cooler" end
                    v=v:sub(2)
                end
                local cooked=v:sub(-2)==":c"
                if cooked then v=v:sub(1,-3) end
                local k,g=v:match("^([%w_]+):(%d+)$")
                local grams=tonumber(g)
                if not k or not catalog[k] or not number(grams,99999999) or grams==0 then return nil,"unrecognized catch" end
                out.fish[#out.fish+1]={key=k,grams=grams,cooked=cooked or nil}
            end
        end
        if old and (#out.fish>0 or out.box) then
            out.tier=out.box and 2 or 1
            while out.tier<#F.sizes and F.sizes[out.tier]<#out.fish do out.tier=out.tier+1 end
        end
        if #out.fish>(F.sizes[out.tier] or 0)+(out.well and F.wells.cretacean or 0) or (out.box and out.tier==0) then return nil,"over capacity" end
        return out
    end
    function F.pack(fish,earned,box,nextState,net,sales)
        assert(#fish<=F.capacity+(F.tier>0 and F.wells.cretacean or 0) and (not box or F.tier>0))
        local p={"FL1",tostring(earned),tostring(F.tier)}
        if #fish>F.capacity then p[#p+1]="+well" end
        for i=1,#fish do
            local f=fish[i]
            p[#p+1]=f.key..":"..tostring(f.grams)..(f.cooked and ":c" or "")
        end
        if box then
            p[#p+1]=string.format("@%.2f,%.2f,%.2f,%.3f",box.x,box.y,box.z,box.h)
            if box.mode=="car" then p[#p+1]=box.car_model and "&car,"..box.car_model or "&car" end
        end
        -- One story record holds both fish and gear. A failed haul can never
        -- save one half. nil keeps the current net, false explicitly packs it.
        if net==nil then net=F.net end
        if net then
            assert(F.tier>0 and number(net.start,5260000000) and number(net.taken,11))
            assert(net.items and net.taken+#net.items<=12 and (net.taken==0 or #net.items>0))
            local record=string.format("%%N2,%.0f,%.0f,%.0f,%.0f,%d",math.floor(net.x*100+.5),
                math.floor(net.y*100+.5),math.floor(net.z*100+.5),net.start,net.taken)
            for _,f in ipairs(net.items) do
                assert(not f.cooked and f.key:match("^[%w_]+$") and number(f.grams,99999999) and f.grams>0)
                record=record..","..f.key..":"..tostring(f.grams)
            end
            p[#p+1]=record
        end
        local ledger=F.market.encode(sales or F.sales)
        if ledger then p[#p+1]=ledger end
        local data=table.concat(p,";")..F.orderSuffix(nextState)
        assert(#data<=32768)
        return data
    end
    function F.valid(api,gen)
        if not F.active or gen==nil or gen~=F.generation then return false end
        local ok,g,_,why=pcall(api.save_get,F.key)
        return ok and g==gen and not why
    end
    function F.write(api,gen,fish,earned,box,nextState,net,sales)
        if not F.valid(api,gen) then return false end
        local made,s=pcall(F.pack,fish,earned,box,nextState,net,sales)
        if not made then return false end
        local ok,done=pcall(api.save_set,F.key,gen,s)
        return ok and done==true
    end
    -- Commit the inventory only once. Compensate an exact cash delta if a
    -- synchronous save fails. Stop trading if the wallet result is ambiguous.
    function F.trade(delta,money,commit,current)
        if F.blocked or F.trading or not current() then return false,"Reopen the shop" end
        local first=money(0)
        if not number(first,999999999) or first+delta>999999999 then return false,"Check wallet" end
        if first+delta<0 then return false,"Insufficient funds" end
        F.trading=true
        local function finish(ok,msg) F.trading=false;return ok,msg end
        local ok,after=pcall(money,delta)
        if not ok or after~=first+delta then
            if current() and money(0)==first then return finish(false,"Payment refused") end
            F.blocked=true
            return finish(false,"Check wallet before reloading")
        end
        local ran,done=pcall(commit)
        if ran and done then return finish(true,after) end
        if current() and money(0)==after and money(-delta)==first then return finish(false,"Save refused. Transaction reversed") end
        F.blocked=true
        return finish(false,"Check wallet and reload before trading")
    end
    function F.buy(nextTier,pay,write,valid)
        if nextTier~=F.tier+1 or not F.sizes[nextTier] then return false,"Check cooler tier" end
        local prev=F.tier
        local ok,msg=F.trade(-F.prices[nextTier],pay,function()
            F.level(nextTier)
            return write()
        end,valid)
        if not ok then F.level(prev) end
        return ok,msg
    end
    function F.sale(stock,list,price)
        local remove,total={},0
        for i=1,#list do
            local f=list[i]
            if f.cooked or remove[f] then return nil end
            remove[f]=true
        end
        local left,n={},0
        for i=1,#stock do
            local f=stock[i]
            if remove[f] then
                local v=price(f)
                if not number(v,10000000) or v<1 then return nil end
                total=total+v;n=n+1
            else left[#left+1]=f end
        end
        if n~=#list or n==0 then return nil end
        return left,total
    end
    function F.limit()
        if F.tier>0 and F.extra then
            local ok,n=pcall(F.extra)
            if ok and validBonus[n] then return F.capacity+n end
        end
        return F.capacity
    end
    function F.canKeep(stock)
        return F.active and F.tier>0 and #stock<F.limit()
    end
    -- White fish silhouette, transparent eye and gill line. Raw RGBA lets VISE
    -- bake the same glyph at the title's native scale without a texture file.
    function F.glyph()
        local p={}
        for y=0,63 do
            for x=0,63 do
                local a,b=x-33,y-32
                local body=(a/25)^2+(b/14)^2<=1
                local tail=x>=3 and x<=19 and math.abs(b)<=(20-x)*0.88
                local fin=x>24 and x<41 and y>=10+(x-25)*0.55 and y<=23
                local eye=(x-48)^2+(y-29)^2<=8
                local gill=math.abs(x-41+b*b/32)<1.35 and math.abs(b)<9
                local on=(body or tail or fin) and not (eye or gill)
                p[#p+1]=string.char(255,255,255,on and 255 or 0)
            end
        end
        return table.concat(p)
    end
    local rowName,iconName,styleName="fl_buyer_row","fl_buyer_fish","fl_buyer_style"
    local category="fl_fish_markets"
    local function release(m)
        if F.style then pcall(m.remove_style,styleName);F.style=nil end
        if F.sprite then pcall(m.remove_sprite,iconName);F.sprite=nil end
        if F.category then pcall(m.remove_row,rowName);F.category=nil end
    end
    function F.dual(shop)
        return shop.kind=="cook" and not shop.own and not shop.temp
           and (shop.name=="Flea Market BBQ Stand" or shop.name=="Bareback Bronc BBQ")
    end
    function F.buyer(shop)
        return not F.meeting(shop) and (shop.kind=="sell" or F.dual(shop))
    end
    local function prepare(m,log)
        assert(m and m.style and m.sprite and m.category and m.poi and m.remove_poi,"map provider unavailable")
        -- A custom row without an explicit parent isolates the markers from
        -- ordinary filters. Inherit the title's supported non-waypoint POI.
        local parent=vise.joaat("BLIP_STYLE_SAFEHOUSE")
        assert(type(parent)=="number" and parent~=0 and parent~=0x85C4987B,"invalid POI parent")
        if m.row and m.remove_row then
            local ok,id=pcall(m.row,rowName,{label="Fish Buyers"})
            if ok and type(id)=="number" and id~=0 then F.category=id end
        end
        F.sprite=assert(m.sprite(iconName,{rgba=F.glyph(),width=64,height=64}))
        local opts={parent=parent,sprite=F.sprite,scale=1.0,sprite_color=0xFFFFFF,frame_color=0x232832}
        if F.category then
            opts.category=F.category
            local ok,id=pcall(m.style,styleName,opts)
            if ok and type(id)=="number" and id~=0 then F.style=id
            else
                pcall(m.remove_row,rowName)
                F.category=nil;opts.category=nil
            end
        end
        if not F.style then F.style=assert(m.style(styleName,opts)) end
        assert(type(F.style)=="number" and F.style~=0 and F.style~=0x85C4987B,"invalid POI style")
        -- Keep the sprite on the style. The per-blip sprite setter also resets
        -- the game's overrides and is unnecessary for a custom style.
        assert(m.category(category,{style=F.style}))
        log(string.format("Buyer map parent=%s style=%s sprite=%s row=%s",tostring(parent),tostring(F.style),tostring(F.sprite),tostring(F.category)))
    end
    function F.addMarker(ui,shop,now,log)
        if not F.buyer(shop) or shop.poiId or now<(shop.nextMarker or 0) then return end
        local m=ui.map
        if not F.style then
            if now<F.nextTry then return end
            F.mapAttempt=F.mapAttempt+1
            F.nextTry=now+math.min(60,4*F.mapAttempt)
            local ok,why=pcall(prepare,m,log)
            if not ok then
                if F.mapAttempt<=3 then log("Fish map initialization: "..tostring(why)) end
                if m then release(m) end
                return
            end
        end
        -- map.poi is renewed by GameUI.update after a native handle is lost.
        -- The location list already persists separately, so avoid a second save.
        local ok,id,err=pcall(m.poi,shop.name,{x=shop.x,y=shop.y,z=shop.z},category,
                              {text=shop.name,persist=false})
        if ok and type(id)=="number" and id>0 then
            shop.poiId=id;shop.nextMarker=nil;shop.markerFails=nil
            log("Buyer POI "..id.." / "..shop.name)
        else
            shop.markerFails=(shop.markerFails or 0)+1
            shop.nextMarker=now+math.min(60,5*shop.markerFails)
            if shop.markerFails<=2 then log("Buyer POI refused "..shop.name.." / "..tostring(err or id)) end
        end
    end
    function F.dropMarker(ui,shop)
        if shop.poiId then pcall(ui.map.remove_poi,shop.poiId) end
        shop.poiId=nil;shop.nextMarker=nil;shop.markerFails=nil
    end
    function F.clearMap(ui,shops)
        for i=1,#shops do F.dropMarker(ui,shops[i]) end
        if ui.map then release(ui.map) end
        F.mapAttempt=0;F.nextTry=0
    end
    function F.directory(shops,x,y)
        local list={}
        for i=1,#shops do
            local s=shops[i]
            if F.buyer(s) then
                local d=math.sqrt((s.x-x)^2+(s.y-y)^2)
                local miles=d/1609.344
                local dist=miles<0.10 and string.format("%d ft",math.floor(d*3.28084+.5)) or string.format("%.1f mi",miles)
                list[#list+1]={shop=s,distance=d,label=s.name.."    "..dist}
            end
        end
        table.sort(list,function(a,b)
            if a.distance==b.distance then return a.label<b.label end
            return a.distance<b.distance
        end)
        return list
    end
    return F
end
