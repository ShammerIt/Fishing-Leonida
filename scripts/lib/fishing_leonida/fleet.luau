-- Fishing Leonida | private fleet and used-boat offers. No marina mod dependency.
-- Area centres adapted from GTA VI Landmarks Data, gtadb.org and contributors
-- https://map.gtadb.org, CC BY 4.0 https://creativecommons.org/licenses/by/4.0/
-- Rounded search areas only. A berth must be checked against streamed water.
return function(FL,env)
    local B={}
    local models={}
    local groups={{},{},{}}
    local function model(key,name,price,group,well)
        local m={key=key,name=name,price=price,group=group,well=well}
        models[key]=m
        groups[group][#groups[group]+1]=m
    end
    model("skivvy","Lure Predator L20S",1450,1,1)
    model("dinghy","Dingus Como",2200,1,0)
    model("bombora","Bombora S23",5400,1,1)
    model("airgator","Airgator 09",7200,2,1)
    model("lurepredator","Lure Predator L35P",16500,2,1)
    model("hemming","Rugger Hemming",22500,2,1)
    model("cretacean","Rugger Cretacean",49000,3,2)
    model("rhode","Rugger Rhode",29000,2,1)
    model("seaenchantress","Hulls Sea Enchantress",19500,2,1)
    model("fortune","Rugger Fortune",34500,3,2)
    local function commercial(m)
        return m==models.hemming or m==models.cretacean or m==models.fortune
    end
    -- Matches the physical kayak Off the Grid carries and attaches to vehicles.
    local kayak={key="kayak",name="Kayak",hash="0x590417B30B283C70",price=300,well=0,group=0} -- vise-validate: model-hash
    models.kayak=kayak
    -- Surveyed on foot facing the outdoor display. Keep the GPS on the
    -- customer side of the rack, and put the boat on the open pavement.
    local stores={{name="Ray's Watersports",x=-2149.137,y=-5607.070,z=4.816,dx=.3208,dy=.9471}}
    local function atStore(q)
        for _,site in ipairs(stores) do
            if (site.x-q.x)^2+(site.y-q.y)^2<=6^2 and math.abs(site.z-q.z)<2 then return site end
        end
        return false
    end
    -- Player-surveyed point on the seawall. Route to land only.
    -- Actual launch candidates are still checked at the water's edge.
    local gellhorn={name="Gellhorn Seawall",area="Port Gellhorn",x=-6598.188,y=3091.160,z=3.603}
    local ports={
        {name="Brian's Marina",area="Key Lento",x=-2538.6,y=-5858.3},
        {name="Royal Bay Marina",area="Watson Bay",x=-4568.6,y=-3299.9},
        {name="Vice City Marina",area="Shoreline",x=-132.5,y=153.5},
        {name="Vice Beach Marina",area="Ocean Beach",x=1356.7,y=-111.9},
        {name="Abismo Ramp",area="Abismo Key",x=-4904.5,y=-7184.4,trial=true},
        {name="Shoreman Yard",area="Southwind",x=-6380.7,y=-6268.4,trial=true},
        gellhorn,
        {name="Overkeel",area="Lummox",x=-1174.5,y=7619.5,trial=true}
    }
    local lines={"Moving inland. No room for it.","Bought a bigger boat.","Runs fine. Bring your own ice.",
        "Kids moved out. Finally.","Selling to fund my next bad idea.","Retiring from early mornings."}
    local deals={"Wife says it goes today.","My cheating ex bought this.","Divorce final. Price is firm.","The HOA found my driveway."}
    local function num(x,low,high)
        return type(x)=="number" and x>=low and x<=high
    end
    local function integer(x,low,high) return num(x,low,high) and x%1==0 end
    local function dist(a,b) return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2) end
    -- Port Gellhorn coordinates are a search area. The dock can be moved
    -- from the phone without changing a boat receipt or spawning a hull.
    local Gell={site=gellhorn,key="fl_gellhorn_launch_v1",old={x=-7751,y=4659.1}}
    function Gell.inside(q)
        return q and num(q.x,-8200,-5900) and num(q.y,3000,5200)
            and num(q.z,-2,10) and dist(q,Gell.old)>400
    end
    function Gell.load()
        if Gell.loaded then return end
        Gell.loaded=true
        local ok,s=pcall(function() return vise.storage.get(Gell.key) end)
        if ok and type(s)=="string" then
            local x,y,z=s:match("^([%d%.%-]+),([%d%.%-]+),([%d%.%-]+)$")
            local q={x=tonumber(x),y=tonumber(y),z=tonumber(z)}
            if Gell.inside(q) then
                local target=Gell.site
                target.x,target.y,target.z=q.x,q.y,q.z
                target.name,target.trial="Gellhorn Landing",false
            end
        end
    end

    local function port(point)
        Gell.load()
        if not point then return end
        local closest,d
        for _,p in ipairs(ports) do
            local gap=dist(p,point)
            if not d or gap<d then closest,d=p,gap end
        end
        return closest,d
    end
    local function market(day)
        local seed=(day*7919+31271)%2147483647
        local function roll(n)
            seed=seed*48271%2147483647
            return seed%n+1
        end
        local out={}
        local function offer(m)
            local deal=roll(12)==1
            local pct=deal and (39+roll(25)) or (89+roll(21))
            local notes=deal and deals or lines
            out[#out+1]={m=m,day=day,deal=deal,note=notes[roll(#notes)],
                price=math.floor(m.price*pct/1000+.5)*10}
        end
        local a,b=roll(#groups[1]),roll(#groups[2])
        offer(groups[1][a])
        offer(groups[2][b])
        local tier=roll(2)
        local i=tier==1 and a or b
        local n=#groups[tier]
        offer(groups[tier][(i-1+roll(n-1))%n+1])
        if roll(9)==1 then offer(groups[3][1]) elseif roll(6)==1 then offer(groups[3][2]) end
        if #stores>0 then
            out[#out+1]={m=kayak,day=day,deal=false,note="Cheaper than gas. Mostly.",price=kayak.price}
        end
        return out
    end
    local function pieces(s,sep)
        local t={}
        for v in (s..sep):gmatch("([^"..sep.."]*)"..sep) do t[#t+1]=v end
        return t
    end
    local function decode(raw)
        local boats={}
        if raw==nil or raw=="" then return boats end
        if type(raw)~="string" or #raw>8000 then return end
        local rows=pieces(raw,";")
        if (rows[1]~="B1" and rows[1]~="B2" and rows[1]~="B3") or #rows>25 then return end
        local tied=false
        for i=2,#rows do
            local r=pieces(rows[i],",")
            local m=models[r[1]]
            if not m or #r~=(rows[1]=="B3" and 13 or rows[1]=="B2" and 12 or 11) then return end
            local b={m=m,state=r[2],date=tonumber(r[3]),cost=tonumber(r[4]),inv=tonumber(r[5]),
                x=tonumber(r[6]),y=tonumber(r[7]),z=tonumber(r[8]),heading=tonumber(r[9]),
                body=tonumber(r[10]),engine=tonumber(r[11])}
            if (b.state~="owned" and b.state~="paid" and b.state~="pickup"
                and b.state~="stored" and not (m==kayak and b.state=="attached"))
                or not integer(b.date,0,99999999) or not integer(b.cost,0,1000000)
                or not integer(b.inv,-2147483648,4294967295) or not num(b.x,-32768,32768)
                or not num(b.y,-32768,32768) or not num(b.z,-500,2500) or not num(b.heading,-360,360)
                or not num(b.body,0,1) or not num(b.engine,0,1)
                or (b.state~="owned" and not (m~=kayak and b.state=="stored") and b.cost==0) then return end
            if r[12] and r[12]~="-" then
                b.fuel=tonumber(r[12])
                if m==kayak or not num(b.fuel,0,1) then return end
            end
            if r[13] and r[13]~="-" then
                if m==kayak or b.state~="owned" then return end
                if r[13]=="A" or r[13]=="D" then b.moor=r[13]
                else
                    local receipt,y,z=r[13]:match("^T:(%d+):([%-%.%d]+):([%-%.%d]+)$")
                    b.tow,b.yFit,b.zFit=tonumber(receipt),tonumber(y),tonumber(z)
                    if tied or m.group~=1 or not integer(b.tow,0,999999999)
                        or not num(b.yFit,-4,4) or not num(b.zFit,-1,4) then return end
                    tied=true
                end
            end
            boats[#boats+1]=b
        end
        return boats
    end
    local function encode(boats)
        local fields={"B1"}
        for _,b in ipairs(boats) do
            if b.tow or b.moor then fields[1]="B3";break end
            if b.fuel~=nil then fields[1]="B2" end
        end
        for _,b in ipairs(boats) do
            fields[#fields+1]=table.concat({b.m.key,b.state,tostring(b.date),tostring(b.cost),tostring(b.inv),
                string.format("%.3f,%.3f,%.3f,%.6f,%.4f,%.4f",b.x,b.y,b.z,b.heading,b.body,b.engine)},",")
            if fields[1]~="B1" then
                fields[#fields]=fields[#fields]..","..(b.fuel and string.format("%.6f",b.fuel) or "-")
                if fields[1]=="B3" then
                    local placement=b.tow and string.format("T:%d:%.3f:%.3f",b.tow,b.yFit,b.zFit) or b.moor or "-"
                    fields[#fields]=fields[#fields]..","..placement
                end
            end
        end
        local text=table.concat(fields,";")
        if decode(text) then return text end
    end
    local function copy(b)
        local t={}
        for k,v in pairs(b) do t[k]=v end
        return t
    end
    local function read(name,sig,...)
        local ok,a,b,c=pcall(vise.native.call,name,sig,...)
        if ok then return a,b,c end
        return nil
    end
    local function today()
        local y=read("CLOCK::GET_CLOCK_YEAR","->i32")
        local m=read("CLOCK::GET_CLOCK_MONTH","->i32")
        local d=read("CLOCK::GET_CLOCK_DAY_OF_MONTH","->i32")
        if integer(y,1,9999) and integer(m,0,12) and integer(d,1,31) then return y*10000+m*100+d end
    end
    local function dayNumber(stamp)
        if not stamp or stamp==0 then return end
        local minutes=FL.minutes(math.floor(stamp/10000),math.floor(stamp/100)%100,stamp%100,0,0)
        if minutes then return minutes/1440 end
    end
    local function fee(m) return math.floor(m.price*.20+.5) end
    local handles,requests={},{}
    local parking={}
    local arrivals={}
    local dockWatch
    local function clearWatch()
        dockWatch=nil
    end
    local marker,target,collecting,retry,kayakRoute
    -- Locating is a one-trip request. Never persist it with the boat.
    local locating=false
    local function clearRoute(q)
        if not q then return end
        local map=(env.ui and env.ui.map) or env.map
        local api=map and map.destination
        local ok,at=pcall(api and api.get)
        if ok and type(at)=="table" and num(at.x,-32768,32768) and num(at.y,-32768,32768)
            and dist(q,at)<.75 then pcall(api.clear) end
    end
    local function clearKayakRoute()
        clearRoute(kayakRoute)
        kayakRoute=nil
    end
    -- A requested boat pin is independent of the kayak shop and its GPS.
    local beacon
    local function hideBoat(i)
        if not beacon or (i and beacon.i~=i) then return end
        if beacon.pin then pcall(env.ui.remove_blip,beacon.pin) end
        clearRoute(beacon.route)
        beacon=nil
    end
    local function boatPin(i,b,h)
        if not beacon or beacon.i~=i or not env.ui or beacon.route then return end
        -- Some destroyed entities refuse an attached blip. Keep the last-seen
        -- pin stable instead of repeatedly removing and recreating it.
        if h and beacon.pin and beacon.fallback==h then return end
        local dest=h or (tostring(b.x)..","..tostring(b.y))
        if beacon.pin and beacon.dest==dest then return end
        if beacon.pin then pcall(env.ui.remove_blip,beacon.pin) end
        beacon.pin,beacon.dest,beacon.fallback=nil,nil,nil
        local opts={text=b.m.name..(h and "" or " - Last seen"),scale=.9}
        if h then opts.entity=h else opts.coords={x=b.x,y=b.y,z=b.z} end
        local ok,id=pcall(env.ui.blip,opts)
        if ok and type(id)=="number" and id>0 then beacon.pin,beacon.dest=id,dest
        elseif h then
            boatPin(i,b,nil)
            if beacon.pin then beacon.fallback=h end
        end
    end
    local function unmark()
        if marker then pcall(env.ui.remove_blip,marker) end
        marker,target=nil,nil
    end
    local function stopLocating()
        locating=false
        unmark()
        clearKayakRoute()
    end
    local function mark(b,h)
        if not env.ui then return end
        local retail=b.state=="paid"
        if b.state=="stored" or (not retail and not locating) then return unmark() end
        local q=retail and stores[1] or b
        local name=retail and "Kayak pickup - Ray's" or "My kayak"
        local dest=h or (name..tostring(q.x)..","..tostring(q.y))
        if marker and target==dest then return end
        unmark()
        local opts={text=name,scale=.85}
        if h then opts.entity=h else opts.coords={x=q.x,y=q.y,z=q.z} end
        local ok,id=pcall(env.ui.blip,opts)
        if ok and type(id)=="number" and id>0 then marker,target=id,dest
        elseif h then mark(b,nil) end
    end
    local key="Fishing Leonida fleet 1"
    local cache,gen,raw,nextTick
    local finderGen,finderOwned,kayakReading
    local function reset()
        B.deckCandidate=nil
        finderGen,finderOwned=nil,nil
        B.cancelPilot("fleet reset")
        kayakReading=nil
        hideBoat()
        if locating then stopLocating() else unmark() end
        collecting,retry,kayakRoute=nil,nil,nil
        cache,gen,raw,nextTick=nil,nil,nil,nil
        handles,requests={},{}
        parking={}
        arrivals={}
        clearWatch()
    end
    B.reset=reset
    local function load(g)
        if gen~=g then reset() end
        if cache then return cache end
        local ok,id,text,err=pcall(vise.gameui.save_get,key)
        if not ok or id~=g or err then return end
        local data=decode(text)
        if data then
            cache,gen,raw=data,g,text
            for i,b in ipairs(data) do
                if b.tow or b.moor then parking[i]={loaded=true} end
            end
        end
        return cache
    end
    local function store(list,g)
        if not cache or g~=gen or not FL.valid(vise.gameui,g) then return false end
        local ok,id,text,err=pcall(vise.gameui.save_get,key)
        if not ok or err or id~=g or raw~=text then return false end
        local value=encode(list)
        if not value then return false end
        local ran,written=pcall(vise.gameui.save_set,key,g,value)
        if not ran or written~=true then return false end
        cache,raw=list,value
        return true
    end
    local function modelId(m)
        if not m.hash then
            local ok,value=pcall(vise.mm3_64,m.key)
            if ok and type(value)=="string" then m.hash=value end
        end
        return m.hash
    end
    local zero=string.rep(string.char(0),16)
    local function exists(h)
        return type(h)=="string" and #h==16 and h~=zero and vise.native.handle_valid(h)
            and read("ENTITY::DOES_ENTITY_EXIST","h->b",h)==true
    end
    local function same(h,m)
        if not exists(h) then return false end
        local id=read("ENTITY::GET_ENTITY_MODEL","h->u64",h)
        return type(id)=="string" and modelId(m) and id:upper()==m.hash:upper()
    end
    local function pos(h)
        local x,y,z=read("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
        if num(x,-32768,32768) and num(y,-32768,32768) and num(z,-500,2500) then return {x=x,y=y,z=z} end
    end
    local function inventory(h)
        local id=read("INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_VEHICLE","h->i32",h)
        if integer(id,-2147483648,2147483647) and id~=0 and id~=-1
            and read("INVENTORY::_INVENTORY_GET_INVENTORY_IS_VALID","i32->b",id)==true
            and read("INVENTORY::_WORLD_GET_ENTITY_FROM_INVENTORY_ID","i32->h",id)==h then return id end
        return 0
    end
    local function helm(p)
        local h=read("PED::GET_VEHICLE_PED_IS_USING","h,b->h",p,false)
        if exists(h) and read("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",h,-1)==p then return h end
    end
    local function usable(m)
        local id=modelId(m)
        return id and read("STREAMING::IS_MODEL_VALID","u64->b",id)==true
            and (m==kayak or read("VEHICLE::IS_THIS_MODEL_A_BOAT","u64->b",id)==true)
    end
    local function workboat(h)
        if not exists(h) then return end
        local id=read("ENTITY::GET_ENTITY_MODEL","h->u64",h)
        if type(id)~="string" then return end
        id=id:upper()
        for _,m in ipairs({models.hemming,models.cretacean,models.fortune}) do
            if modelId(m) and m.hash:upper()==id then return m end
        end
    end
    local function identify(h)
        for _,group in ipairs(groups) do
            for _,m in ipairs(group) do if same(h,m) and usable(m) then return m end end
        end
    end
    -- Prices are per complete tank in game dollars. No assumption about volume units.
    local tanks={skivvy=28,dinghy=36,bombora=60,airgator=78,lurepredator=110,seaenchantress=130,rhode=150,hemming=180,fortune=270,cretacean=360}
    local fuelReports={}
    local function probeTank(h,m)
        if not tanks[m.key] and not m.readOnly then return end
        local cap,level=buffer.create(16),buffer.create(16)
        buffer.writei32(cap,0,-1)
        buffer.writei32(level,0,-1)
        local ok,ret,err=pcall(vise.native.call,"VEHICLE::_GET_VEHICLE_PETROL_CAPACITY_AND_LEVEL","h,buf,buf->",h,cap,level)
        local c,v=buffer.readf32(cap,0),buffer.readf32(level,0)
        local mode="float"
        if not num(c,1,1000000) and buffer.readi32 then
            local a,b=buffer.readi32(cap,0),buffer.readi32(level,0)
            if integer(a,1,1000000) and integer(b,0,a) then c,v,mode=a,b,"int" end
        end
        local valid=ok and ret~=false and not err and num(c,1,1000000) and num(v,0,c+.0001)
        local state=valid and mode or "unavailable"
        if fuelReports[m.key]~=state then
            fuelReports[m.key]=state
            env.log(string.format("Fuel probe %s %s capacity=%.5g level=%.5g",m.key,state,c,v))
        end
        if valid then return math.min(1,v/c),c,mode end
    end
    local function readTank(h,m)
        local ok,value,capacity,mode=pcall(probeTank,h,m)
        if ok then return value,capacity,mode end
        if fuelReports[m.key]~="error" then
            fuelReports[m.key]="error"
            env.log("Fuel disabled for "..m.key.." "..tostring(value))
        end
    end
    local function setTank(h,m,target)
        if not num(target,0,1) or not same(h,m) then return false end
        local before,c,mode=readTank(h,m)
        if not before then return false end
        local ok,ret,err=pcall(vise.native.call,"VEHICLE::_SET_PETROL_LEVEL_FRACTION","h,f32->",h,target)
        local got,after=readTank(h,m)
        local tol=mode=="int" and 1/c+.0001 or .002
        local accepted=ok and ret~=false and not err and got~=nil and after==c and math.abs(got-target)<=tol
        if not accepted then env.log("Fuel readback failed on "..m.key.." target "..target.." got "..tostring(got)) end
        return accepted,got
    end
    local function restoreTank(h,b)
        if b.fuel==nil or b.m==kayak then return end
        local now=readTank(h,b.m)
        if now and math.abs(now-b.fuel)>.001 then
            if not setTank(h,b.m,b.fuel) then env.log("Could not restore fuel for "..b.m.key) end
        end
    end
    local function photo(h,m)
        if not same(h,m) or read("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false
            or (m~=kayak and read("ENTITY::IS_ENTITY_IN_WATER","h->b",h)~=true) then return end
        local p=pos(h)
        if not p then return end
        p.heading=read("ENTITY::GET_ENTITY_HEADING","h->f32",h)
        if m==kayak then
            if not num(p.heading,-360,360) then return end
            p.inv,p.engine,p.body=inventory(h),1,1
            return p
        end
        p.body=read("VEHICLE::GET_VEHICLE_BODY_HEALTH","h->f32",h)
        p.engine=read("VEHICLE::GET_VEHICLE_ENGINE_HEALTH","h->f32",h)
        if not num(p.heading,-360,360) or not num(p.body,0,1) or not num(p.engine,0,1) then return end
        p.inv=inventory(h)
        return p
    end
    local function byInventory(b)
        if b.inv==0 then return end
        local h=read("INVENTORY::_WORLD_GET_ENTITY_FROM_INVENTORY_ID","i32->h",b.inv)
        if same(h,b.m) and inventory(h)==b.inv then return h end
    end
    local function known(i,b)
        if b.state=="stored" or b.state=="paid" then return end
        if same(handles[i],b.m) and (b.inv==0 or inventory(handles[i])==b.inv) then return handles[i] end
        handles[i]=nil
        local h=byInventory(b)
        if h then
            local q=pos(h)
            if q and (b.m~=kayak or dist(q,b)<35) then handles[i]=h;return h end
        end
    end
    local function sold(o)
        for _,b in ipairs(cache) do
            if b.m==o.m and (b.m==kayak or (b.date==o.day and b.cost>0)) then return true end
        end
        return false
    end
    local function bank(delta)
        local value=read("VISE::_ADD_CASH","u32,i64->i64",0x545AA73A,delta)
        if type(value)=="number" then return value end
        return -1
    end
    local function current(p,g)
        return gen==g and cache and env.player()==p and not env.busy() and vise.story.is_mission_active()==false
            and FL.valid(vise.gameui,g)
    end
    -- A separate receipt keeps the portable unit independent of cooler
    -- tier, fleet changes and the catch format used by previous versions.
    local finderKey="Fishing Leonida sounder 1"
    B.finderPrice=250
    function B.finder(g,refresh)
        if not g then return end
        if not refresh and g==finderGen then return finderOwned end
        finderGen,finderOwned=nil,nil
        local ok,id,value,err=pcall(vise.gameui.save_get,finderKey)
        if not ok or id~=g or err or (value~=nil and value~="" and value~="portable1") then return end
        finderGen,finderOwned=g,value=="portable1"
        return finderOwned
    end
    function B.buyFinder(p,g)
        local function ready()
            return env.player()==p and not env.busy() and not collecting and vise.story.is_mission_active()==false
                and FL.valid(vise.gameui,g)
        end
        if not ready() then return false,"Reopen fishing app" end
        local owns=B.finder(g,true)
        if owns==true then return false,"Already owned" end
        if owns==nil then return false,"Check save" end
        local function commit()
            if not ready() or B.finder(g,true)~=false then return false end
            local ok,done=pcall(vise.gameui.save_set,finderKey,g,"portable1")
            if not ok or done~=true then return false end
            finderGen,finderOwned=g,true
            return true
        end
        local ok,result=FL.trade(-B.finderPrice,bank,commit,ready)
        if ok then env.log("Portable fish finder purchased");return true,"Portable finder ready" end
        return false,result
    end
    local function boatModel(h)
        if not exists(h) then return end
        local id=read("ENTITY::GET_ENTITY_MODEL","h->u64",h)
        if type(id)~="string" then return end
        if id:upper()==kayak.hash:upper() then return kayak end
        if read("VEHICLE::IS_THIS_MODEL_A_BOAT","u64->b",id)~=true then return end
        for _,group in ipairs(groups) do
            for _,m in ipairs(group) do
                if modelId(m) and m.hash:upper()==id:upper() then return m end
            end
        end
        return {key=id,hash=id,readOnly=true}
    end
    local function fuelQuote(p)
        if collecting then return nil,"Finish boat collection" end
        local h=helm(p)
        if not h then kayakReading=nil;return end
        local m=boatModel(h)
        if m==kayak then
            if env.kayakStatus then
                local status=env.kayakStatus(p)
                if kayakReading~=status then
                    kayakReading=status
                    env.log("Kayak fishing / "..status)
                end
            end
            return
        end
        kayakReading=nil
        if not m then return end
        if read("ENTITY::IS_ENTITY_IN_WATER","h->b",h)~=true or read("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false
            or read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)~=false then return nil,"Check boat in water" end
        local level=readTank(h,m)
        if not level then return nil,"Fuel reading unavailable" end
        local info={h=h,m=m,level=level,pct=math.floor(level*100+.5)}
        if m.readOnly then return info,"Gauge only" end
        local point=pos(h)
        local hub,gap=port(point)
        if not hub or not gap then return info,"Check your location" end
        if not num(read("ENTITY::GET_ENTITY_SPEED","h->f32",h),0,1) then return info,"Stop to refuel" end
        if gap<=200 then
            if level>=.995 then return info,"Tank full" end
            info.hub=hub
            info.target=1
            info.cost=math.max(1,math.ceil((1-level)*tanks[m.key]-.0001))
        elseif level<=.150001 then
            info.target=level+.25
            info.cost=100+math.ceil(.5*tanks[m.key])
        else return info,"Top up at a marina" end
        return info
    end
    B.fuelQuote=fuelQuote
    function B.refuel(p,g,offer)
        if not offer or not offer.cost or not load(g) or not current(p,g) or FL.trading or FL.blocked then return "Reopen fuel service" end
        local q,why=fuelQuote(p)
        if not q or not q.cost then return why or "Return to the helm" end
        if q.h~=offer.h or q.m~=offer.m or q.hub~=offer.hub or q.cost~=offer.cost or math.abs(q.level-offer.level)>.005 then
            return "Fuel quote changed"
        end
        local function active() return current(p,g) and helm(p)==q.h and same(q.h,q.m) and not collecting end
        local cash=bank(0)
        if not integer(cash,0,999999999) then return "Check wallet" end
        if cash<q.cost then return "Insufficient funds" end
        local index
        for i,b in ipairs(cache) do
            if b.m==q.m and known(i,b)==q.h then
                if index or requests[i] then return "Check My boats first" end
                index=i
            end
        end
        if not active() then return "Check helm" end
        -- Verify the game accepted the exact refill before touching the wallet.
        local ok,actual=setTank(q.h,q.m,q.target)
        if not ok or not actual or actual<=q.level then
            if (not actual or actual~=q.level) and active() then setTank(q.h,q.m,q.level) end
            return "Refill unconfirmed. No charge"
        end
        local paid,msg=FL.trade(-q.cost,bank,function()
            if not active() then return false end
            if not index then return true end
            local updated=copy(cache)
            updated[index]=copy(cache[index])
            updated[index].fuel=actual
            return store(updated,g)
        end,active)
        if not paid then
            if active() then setTank(q.h,q.m,q.level) end
            return msg or "Check wallet"
        end
        env.log(string.format("Fuel %s %s %.2f to %.2f $%d",q.m.key,q.hub and q.hub.name or "delivery",q.level,actual,q.cost))
        return string.format("Fuel %d%%   /   Paid $%d",math.floor(actual*100+.5),q.cost)
    end
    local function buy(o,p,g)
        if type(vise.native.resolve)=="function" and not vise.native.resolve("VISE::_CREATE_VEHICLE") then
            return false,"Launch unavailable"
        end
        local function valid()
            if not current(p,g) or #cache>=24 or o.day~=today() or sold(o) or not usable(o.m) then return false end
            for _,offer in ipairs(market(o.day)) do
                if o.m==offer.m and o.price==offer.price then return true end
            end
            return false
        end
        if not valid() then return false,"Listing unavailable" end
        local updated=copy(cache)
        updated[#updated+1]={m=o.m,state="paid",date=o.day,cost=o.price,inv=0,x=0,y=0,z=0,heading=0,engine=1,body=1}
        return FL.trade(-o.price,bank,function() return valid() and store(updated,g) end,valid)
    end
    local function register(p,g,h,m)
        if collecting then return false,"Finish collection first" end
        if not current(p,g) or not h or h~=helm(p) or not usable(m) or #cache>=24 then return false,"Check the helm" end
        local q=photo(h,m)
        if not q or not num(read("ENTITY::GET_ENTITY_SPEED","h->f32",h),0,1) then return false,"Stop in the water" end
        local _,gap=port(q)
        if not gap or gap>200 then return false,"Move closer to a marina" end
        if read("VEHICLE::GET_VEHICLE_NUMBER_OF_PASSENGERS","h->i32",h)~=0 then return false,"Disembark passengers" end
        for i,b in ipairs(cache) do
            if known(i,b)==h or (b.m==m and (requests[i] or (q.inv~=0 and q.inv==b.inv)
                or (b.state~="paid" and b.state~="stored" and dist(q,b)<=25))) then
                return false,"Check My boats first"
            end
        end
        local stamp=today()
        if not dayNumber(stamp) then return false,"Check game date" end
        -- Zero purchase cost distinguishes a found hull from a marketplace
        -- purchase. Registration is a fee and never changes the model value.
        q.fuel=readTank(h,m)
        q.m,q.state,q.date,q.cost=m,"owned",stamp,0
        local snapshot=cache
        local updated=copy(cache)
        updated[#updated+1]=q
        local function valid()
            return current(p,g) and cache==snapshot and not collecting and helm(p)==h and same(h,m)
        end
        local paid,why=FL.trade(-fee(m),bank,function() return valid() and store(updated,g) end,valid)
        if not paid then return false,why end
        handles[#updated]=h
        env.log("Registered "..m.name.." #"..#updated.." for $"..fee(m))
        return true,"Registered for $"..fee(m)
    end
    local function bonus(m)
        return FL.wells[m.key] or 0
    end
    local function ray(x,y,z,last,mask,skip,endX,endY)
        local id=read("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE",
            "v3,v3,i32,h,i32->i32",x,y,z,endX or x,endY or y,last,mask,skip,7)
        if type(id)~="number" or id==0 then return nil end
        local hit,point,normal,h=buffer.create(8),buffer.create(16),buffer.create(16),buffer.create(16)
        buffer.writei32(hit,0,-1)
        local state=read("SHAPETEST::GET_SHAPE_TEST_RESULT","i32,buf,buf,buf,buf,b->u32",id,hit,point,normal,h,false)
        if state~=2 then return nil end
        if buffer.readu8(hit,0)==0 then return false end
        if buffer.readu8(hit,0)==1 then return true,buffer.readstring(h,0,16) end
        return nil
    end
    -- Cache a candidate, never the result of a contact check. The player
    -- may have crossed to a different boat without getting behind its helm.
    local function standingHull(p,a,survey)
        local function on(h)
            return exists(h) and read("PED::IS_PED_ON_SPECIFIC_VEHICLE","h,h->b",p,h)==true
        end
        local function accept(h,source)
            B.deckCandidate=h
            return h,source
        end
        if on(B.deckCandidate) then return B.deckCandidate,"verified deck" end
        B.deckCandidate=nil
        local generic=read("PED::IS_PED_ON_VEHICLE","h->b",p)
        if generic~=true and not survey then return nil,"Step onto the boat deck" end
        if generic~=true and survey=="capacity" then
            local hit,h=ray(a.x,a.y,a.z+.1,a.z-1.65,31,p)
            if hit and on(h) then return accept(h,"deck trace") end
            return nil
        end
        local last=read("PLAYER::GET_PLAYERS_LAST_VEHICLE","->h")
        if on(last) then return accept(last,"last vehicle verified") end
        -- A rope pile or crate may intercept the normal all-surface ray.
        -- Vehicle-only collision still requires contact with the specific hull.
        local hit,h=ray(a.x,a.y,a.z+.15,a.z-2.25,2,p)
        if hit and on(h) then return accept(h,"vehicle trace") end
        local found,under=ray(a.x,a.y,a.z+.1,a.z-1.65,31,p)
        if found and on(under) then return accept(under,"deck trace") end
        if survey==true then
            env.log("Deck probe / onVehicle="..tostring(generic).." last="..tostring(exists(last))
                .." vehicleHit="..tostring(hit).." vehicleValid="..tostring(exists(h))
                .." surfaceHit="..tostring(found).." surfaceValid="..tostring(exists(under)))
        end
        if hit and exists(h) then return nil,"Step off gear onto the deck" end
        return nil,"Deck not detected / try bare deck"
    end

    function B.capacity(p)
        if not p then return 0 end
        local h=read("PED::GET_VEHICLE_PED_IS_USING","h,b->h",p,false)
        if not exists(h) or read("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",p,false,false,false)~=true then
            local q=pos(p)
            if not q or read("PED::IS_PED_SWIMMING","h->b",p)~=false then return 0 end
            h=standingHull(p,q,"capacity")
            if not h then return 0 end
        end
        local m=identify(h)
        if not m then return 0 end
        return bonus(m)
    end
    local function empty(h)
        return read("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",h,-1)==zero
            and read("VEHICLE::GET_VEHICLE_NUMBER_OF_PASSENGERS","h->i32",h)==0
    end
    local function near(q,m,r)
        if m==kayak then
            local clear=false
            for _,flags in ipairs({0,70,127}) do
                local h=read("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",q.x,q.y,q.z,r,modelId(m),flags)
                if same(h,m) then return h end
                if h==zero then clear=true end
            end
            if clear then return false end
            return nil
        end
        local h=read("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",q.x,q.y,q.z,r,modelId(m),0)
        if h==zero then return false end
        if same(h,m) then return h end
        return nil
    end
    local function water(q)
        local out=buffer.create(16)
        if read("WATER::GET_WATER_HEIGHT_NO_WAVES","v3,buf->b",q.x,q.y,q.z+3,out)~=true then return end
        local z=buffer.readf32(out,0)
        if num(z,q.z-7,q.z+2) then return z end
    end
    local function kayakSpot(q,retail)
        local dx,dy=-math.sin(q.heading),math.cos(q.heading)
        local base,top,wet
        for _,along in ipairs({0,-.85,.85,-1.7,1.7}) do
            local x,y=q.x+dx*along,q.y+dy*along
            local floor
            local buf=buffer.create(32)
            if read("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,u64->b",x,y,q.z+1.5,buf,0)==true then
                floor=buffer.readf32(buf,0)
            end
            local level=water({x=x,y=y,z=q.z})
            local afloat=level~=nil and (not floor or level>floor+.16)
            local z=afloat and level or floor
            if not num(z,q.z-3.5,q.z+.5) or (retail and afloat) or (wet~=nil and wet~=afloat) then
                return false,"Face clear, level ground"
            end
            wet=afloat
            base=math.min(base or z,z)
            top=math.max(top or z,z)
            if top-base>.32 then return false,"Find a flatter spot" end
            if read("MISC::IS_POSITION_OCCUPIED","v3,f32,b,b,b,b,b,h,b->b",x,y,z+.72,.56,
                false,true,true,true,false,zero,false)~=false then return false,"Move away from traffic and people" end
            for _,side in ipairs({-.38,0,.38}) do
                if ray(x+side*dy,y-side*dx,z+1.2,z+.1,31,zero)~=false then return false,"Clear space for the kayak" end
            end
        end
        q.z=top+(wet and .23 or .345)
        return true
    end
    local function hullSize(m)
        local width,half,height=2,5,3
        if m.group==3 then width,half,height=5,17,14
        elseif m.group==2 and m.key~="airgator" then width,half,height=3,8,7 end
        local lo,hi=buffer.create(16),buffer.create(16)
        if pcall(vise.native.call,"MISC::GET_MODEL_DIMENSIONS","u64,buf,buf->",modelId(m),lo,hi) then
            local l,r=buffer.readf32(lo,0),buffer.readf32(hi,0)
            local aft,bow=buffer.readf32(lo,4),buffer.readf32(hi,4)
            local high=buffer.readf32(hi,8)
            if num(l,-10,-.45) and num(r,.45,10) and num(aft,-35,-1) and num(bow,1,35) then
                if commercial(m) and not m.bounds then
                    m.bounds=string.format("%.1f x %.1f m",bow-aft,r-l)
                    env.log(string.format("Model bounds %s length=%.2f beam=%.2f aft=%.2f bow=%.2f",m.key,bow-aft,r-l,aft,bow))
                end
                width=math.max(-l,r)+.25
                half=math.max(-aft,bow)+.4
            end
            if num(high,1,35) then height=high end
        end
        return {width=width,half=half,height=height}
    end
    local function clear(q,m,size)
        local z=water(q)
        if not z then return false,"Face open water from the dock" end
        local width,half,height=size.width,size.half,size.height
        if near({x=q.x,y=q.y,z=z},m,half+6)~=false then return false,"Check nearby boats" end
        local dx,dy=-math.sin(q.heading),math.cos(q.heading)
        local steps=math.ceil(half/math.min(width,2))
        local depth=m.group==3 and 2.8 or 1.35
        if commercial(m) then
            -- Leave room alongside the beam and at both ends for pedestrians.
            for _,along in ipairs({-half,-half*.5,0,half*.5,half}) do
                local cx,cy=q.x+dx*along,q.y+dy*along
                if read("MISC::IS_POSITION_OCCUPIED","v3,f32,b,b,b,b,b,h,b->b",
                    cx,cy,z+1,width+1.25,false,true,true,false,false,zero,false)~=false then
                    return false,"Clear people and boats from berth"
                end
                -- Vehicle-only check extends below normal draft and above the cabin.
                if ray(cx,cy,z+height+6,z-9,2,zero)~=false then return false,"Check for another hull" end
            end
        end
        -- Test the water column and the actual hull. A large sphere here also
        -- catches the adjacent pier, props and bottom outside the hull.
        for i=-steps,steps do
            local y=half*i/steps
            local cx,cy=q.x+dx*y,q.y+dy*y
            local traffic=read("MISC::IS_POSITION_OCCUPIED","v3,f32,b,b,b,b,b,h,b->b",
                cx,cy,z+.85,math.min(width,1.05),false,true,true,false,false,zero,false)
            if traffic==nil then return false,"Cannot read marina traffic" end
            if traffic~=false then return false,"Boats or people in the way" end
            for _,side in ipairs({-width,0,width}) do
                local x2,y2=cx+side*dy,cy-side*dx
                local level=water({x=x2,y=y2,z=z})
                if not level or math.abs(level-z)>.5 then return false,"More water needed" end
                local hit=ray(x2,y2,z+height+.4,z-depth,31,zero)
                if hit==nil then return false,"Cannot check water depth" end
                if hit then return false,"Shallow or blocked berth" end
            end
            if ray(cx-width*dy,cy+width*dx,z+.45,z+.45,31,zero,cx+width*dy,cy-width*dx)~=false then
                return false,"Obstruction across hull"
            end
        end
        local lanes=math.ceil(width)
        for j=-lanes,lanes do
            local side=width*j/lanes
            local cx,cy=q.x+side*dy,q.y-side*dx
            for _,h in ipairs({-.28,.8}) do
                if ray(cx-half*dx,cy-half*dy,z+h,z+h,31,zero,cx+half*dx,cy+half*dy)~=false then
                    return false,"Obstruction along hull"
                end
            end
        end
        q.z=z+.35
        return true
    end
    -- Search only for an unlaunched purchase. Recovery must use the saved
    -- position. No fleet write or spawn request until a complete check passes.
    local function berth(q,m,p,avoid)
        local heading=read("ENTITY::GET_ENTITY_HEADING","h->f32",p)
        if not num(heading,-360,360) then return false,"Check facing" end
        local size=hullSize(m)
        local gap=math.max(size.half+4,m.group==3 and 24 or (m.group==2 and 13 or 9))
        local lane=math.max(6,2*size.width+3)
        local step=math.max(5,size.half*.65)
        local notes={}
        local reason
        for _,offset in ipairs({{0,0},{0,1},{-1,1},{1,1},{0,2},{-1,2},{1,2},{0,3},{0,4}}) do
            if gap+step*offset[2]>60 then break end
            local x,y,z=read("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",
                p,lane*offset[1],gap+step*offset[2],0)
            if not num(x,-32768,32768) or not num(y,-32768,32768) or not num(z,-500,2500) then return false,"Check position" end
            q.x,q.y,q.z,q.heading=x,y,z,heading
            local ok,why=false,"Move away from last berth"
            if not avoid or dist(q,avoid)>size.half*2+5 then ok,why=clear(q,m,size) end
            if ok then
                env.log(string.format("Berth %s #%d at %.2f %.2f %.2f, half size %.2f x %.2f",
                    m.key,#notes+1,x,y,q.z,size.width,size.half))
                return true
            end
            notes[#notes+1]=why
            if why~="Face open water from the dock" then reason=why end
            if why=="Cannot read marina traffic" or why=="Cannot check water depth" then break end
        end
        env.log("No berth "..m.key.." / "..table.concat(notes," / "))
        return false,reason or notes[1]
    end
    -- The game can put a protected boat straight back after DELETE_VEHICLE.
    -- Use a verified holding position for live boats. A streamed-out boat
    -- still has a normal receipt for a later marina launch.
    local function change(name,sig,...)
        local ok,value,err=pcall(vise.native.call,name,sig,...)
        return ok and value~=false and err==nil
    end
    local function move(h,q)
        return change("ENTITY::SET_ENTITY_COORDS_NO_OFFSET","h,v3,b,b,b,f32->",
            h,q.x,q.y,q.z,false,false,false,0.0)
    end
    local function atPoint(h,q)
        local a=pos(h)
        return a and dist(a,q)<1 and math.abs(a.z-q.z)<1
    end
    -- Older saves used depths below -260. Allow a nearer holding position
    -- and the actual point accepted by the simulation, including a Z clamp.
    local bayLimit=-70
    local function held(h,b)
        return b.z<=bayLimit and atPoint(h,b)
            and read("ENTITY::GET_ENTITY_COLLISION_DISABLED","h->b",h)==true
            and read("ENTITY::IS_ENTITY_VISIBLE","h->b",h)==false
    end
    local function moveToBay(h,q)
        return change("ENTITY::FREEZE_ENTITY_POSITION","h,b->",h,true)
            and change("ENTITY::SET_ENTITY_COLLISION","h,b,b->",h,false,false)
            and change("ENTITY::SET_ENTITY_VISIBLE","h,b->",h,false)
            and move(h,q)
    end
    local function park(h,q)
        return moveToBay(h,q) and held(h,q)
    end
    local function restore(h,q)
        local moved=move(h,q)
        local heading=change("ENTITY::SET_ENTITY_HEADING","h,f32->",h,q.heading)
        local visible=change("ENTITY::SET_ENTITY_VISIBLE","h,b->",h,true)
        local collision=change("ENTITY::SET_ENTITY_COLLISION","h,b,b->",h,true,true)
        local free=change("ENTITY::FREEZE_ENTITY_POSITION","h,b->",h,false)
        return moved and heading and visible and collision and free and atPoint(h,q)
            and read("ENTITY::GET_ENTITY_COLLISION_DISABLED","h->b",h)==false
            and read("ENTITY::IS_ENTITY_VISIBLE","h->b",h)==true
    end
    local function storedUnit(i,b)
        if b.m==kayak or b.state~="stored" then return end
        local h=handles[i]
        if not same(h,b.m) or (b.inv~=0 and inventory(h)~=b.inv) then h=byInventory(b) end
        if not h and b.z<=bayLimit and b.inv==0 then
            local candidate=near(b,b.m,1)
            if candidate and held(candidate,b) then h=candidate end
        end
        -- A missing hull can stream back as a wreck after the receipt was stored.
        if h and b.z>bayLimit and read("ENTITY::IS_ENTITY_DEAD","h->b",h)==true then return end
        if h then return h,held(h,b) end
    end
    local function launch(i,p,g,offshore)
        if not current(p,g) or (not offshore and not env.onFoot(p)) then return false,"Stand at the water's edge" end
        local b=cache[i]
        local a=pos(p)
        if not b or not a or not usable(b.m) then return false,"Boat unavailable" end
        if b.tow then return false,"Unload the trailer first" end
        local stored=b.state=="stored"
        if (stored and b.m==kayak) or collecting then return false,"Check storage first" end
        local original,inBay=storedUnit(i,b)
        if original and not inBay then return false,"Boat found. Reopen My boats" end
        if known(i,b) then return false,"Already in the world" end
        if next(requests) then return false,"Waiting for the last launch" end
        local q=copy(b)
        if b.state=="paid" or stored then
            if b.m==kayak then
                local site=atStore(a)
                if not site then return false,"Go to the outdoor rack at Ray's" end
                if read("PED::IS_PED_SWIMMING","h->b",p)~=false or read("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",p)~=0 then
                    return false,"Stand outside on land"
                end
                q.x,q.y,q.z=site.x-1.85*site.dx,site.y-1.85*site.dy,site.z
                q.heading=math.atan(site.dy/site.dx)
                if math.abs((a.x-q.x)*site.dx+(a.y-q.y)*site.dy)<1.05 and dist(a,q)<2.8 then
                    return false,"Stand closer to the rack"
                end
            else
                local _,d=port(a)
                if not d or d>200 then return false,"Go to a marina first" end
            end
            q.state=stored and "owned" or "pickup"
        else
            if dist(a,b)>65 or dist(a,b)<4 then return false,"Stand 4-65 m from saved spot" end
            if b.moor and b.inv~=0 and read("INVENTORY::_INVENTORY_GET_INVENTORY_IS_VALID","i32->b",b.inv)~=false then
                return false,"Check existing boat ID"
            end
            if b.m~=kayak and near(b,b.m,40)~=false then return false,"Check existing boat nearby" end
        end
        local ok,why
        if b.m==kayak then
            if near(q,kayak,8)~=false then return false,"Check for a kayak nearby" end
            ok,why=kayakSpot(q,b.state=="paid")
        elseif b.state=="paid" or stored then
            local avoid=stored and not original and b.z>bayLimit and b or nil
            ok,why=berth(q,b.m,p,avoid)
        else ok,why=clear(q,b.m,hullSize(b.m)) end
        if not ok then return false,why end
        if not current(p,g) or cache[i]~=b or known(i,b) then return false,"Refresh My boats" end
        local list=copy(cache)
        q.inv=0
        list[i]=q
        if original then
            if storedUnit(i,b)~=original or not held(original,b) or not empty(original)
                or read("ENTITY::IS_ENTITY_ATTACHED","h->b",original)~=false then
                return false,"Check stored boat"
            end
            if not store(cache,g) then return false,"Save unavailable" end
            if not restore(original,q) then
                park(original,b)
                return false,"Launch failed. Check storage"
            end
            q.inv=inventory(original)
            if not store(list,g) then
                park(original,b)
                return false,"Save failed. Check storage"
            end
            handles[i]=original
            read("VEHICLE::SET_VEHICLE_BODY_HEALTH","h,f32->",original,b.body)
            read("VEHICLE::SET_VEHICLE_ENGINE_HEALTH","h,f32->",original,b.engine)
            restoreTank(original,b)
            env.log("Returned original hull #"..i.." "..b.m.name)
            return true,"Boat returned to the water"
        end
        if not store(list,g) then return false,"Save unavailable" end
        requests[i]={at=env.now(),g=g,relaunch=stored,moor=b.moor}
        local done=read("VISE::_CREATE_VEHICLE","u64,v3,f32->i32",modelId(b.m),q.x,q.y,q.z,q.heading)
        if done==0 or done==-1 or done==nil then
            requests[i]=nil
            list=copy(cache);list[i]=b
            store(list,g)
            return false,"Launch refused. Try again"
        end
        env.log(string.format("Launch requested #%d %s from %s at %.1f %.1f %.1f",i,b.m.name,b.state,q.x,q.y,q.z))
        return true,b.m==kayak and (b.state=="paid" and "Look on the pavement by the rack" or "Check the saved spot") or "Look for your boat in the water"
    end
    -- Avoid issuing repeated spawns. An unconfirmed request stays locked
    -- until a fresh load. Never delete or teleport a nearby world boat.
    -- The nearest-vehicle query can miss boats. Match the actual helm on a
    -- single outstanding pickup, including after loading a saved launch.
    local function helmPickup(i,b,h)
        if not h or b.m==kayak or (b.state~="pickup" and not (requests[i] and requests[i].relaunch))
            or not same(h,b.m) then return end
        local q=pos(h)
        if not q or dist(q,b)>25 or math.abs(q.z-b.z)>5 or (b.inv~=0 and inventory(h)~=b.inv) then return end
        for j,other in ipairs(cache) do
            if j~=i and other.m==b.m and other.state~="paid" and other.state~="stored" then
                if known(j,other)==h or dist(other,q)<=25 then return end
            end
        end
        return h
    end
    -- A returning player can see the game stream a second hull between
    -- fleet updates. Observe just one nearby, empty registered Rugger.
    -- Never create, claim, move, hide or delete a contact from this path.
    local function rugger(b)
        return commercial(b.m)
    end
    local function watchDock(i,b,h,p,now,driving)
        if not rugger(b) or b.state~="owned" or requests[i] then return end
        -- Keep a verified overlap protected while boarding and pulling away.
        -- dockFrame rechecks both handles and the separation every frame.
        if dockWatch and dockWatch.i==i and dockWatch.h==h and dockWatch.paired then return end
        if h and h==driving then
            if dockWatch and dockWatch.i==i then clearWatch() end
            arrivals[i]=nil
            return
        end
        local a=pos(p)
        if not a then return end
        local gap=dist(a,b)
        local zone=gap<20 and 1 or gap<65 and 2 or gap<165 and 3 or 4
        local last=arrivals[i]
        if not last or last.zone~=zone or last.h~=h or last.m~=b.m then
            local anchor=h and read("VEHICLE::IS_BOAT_ANCHORED","h->b",h)
            local point=h and pos(h)
            env.log(string.format("Dock #%d %s range %.0f m inv=%s linked=%s anchored=%s savedZ=%.1f liveZ=%s",
                i,b.m.key,gap,tostring(b.inv),tostring(h~=nil),tostring(anchor),b.z,point and string.format("%.1f",point.z) or "?"))
        end
        arrivals[i]={zone=zone,h=h,m=b.m}
        if zone==4 or not h or not empty(h) then
            if dockWatch and dockWatch.i==i then clearWatch() end
            return
        end
        if dockWatch and dockWatch.i~=i and (dockWatch.paired or dockWatch.gap<=gap) then return end
        if not dockWatch or dockWatch.i~=i or dockWatch.h~=h or dockWatch.inv~=b.inv then
            dockWatch={i=i,h=h,inv=b.inv,m=b.m,nextAt=0,p=p}
        end
        dockWatch.gap=gap
    end
    local function protectPair(w,b,now)
        local h,k=w.h,w.contact
        if not same(h,b.m) or not same(k,b.m) or h==k then return false end
        local a,c=pos(h),pos(k)
        if not a or not c or math.abs(a.z-c.z)>65 then return false end
        local gap=dist(a,c)
        if gap>(w.overlap and (b.m==models.hemming and 16 or 30) or 5) then return false end
        if not w.paired then
            if not empty(h) or not empty(k) or read("ENTITY::IS_ENTITY_ATTACHED","h->b",k)~=false then return false end
            local top=a.z>c.z and h or k
            local low=top==h and k or h
            local _,_,vz=read("ENTITY::GET_ENTITY_VELOCITY","h,i32->v3",top,-1)
            local air=read("ENTITY::IS_ENTITY_IN_AIR","h->b",top)
            local wet=read("ENTITY::IS_ENTITY_IN_WATER","h->b",low)
            local dz=math.abs(a.z-c.z)
            if not w.logged or now-w.logged>8 then
                env.log(string.format("Dock contact #%d %s ownZ=%.1f otherZ=%.1f gap=%.1f vz=%s air=%s otherInv=%s",
                    w.i,b.m.key,a.z,c.z,dist(a,c),tostring(vz),tostring(air),tostring(read("INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_VEHICLE","h->i32",k))))
                w.logged=now
            end
            -- The first observed contact can be AT water level. Physics
            -- then throws a hull upward. Do not wait for the return fall.
            local overlap=gap<=2 and dz<=3 and dist(a,b)<=6
                and read("VEHICLE::IS_BOAT_ANCHORED","h->b",h)==true
                and read("ENTITY::IS_ENTITY_IN_WATER","h->b",h)==true
            local falling=wet==true and dz>=1.25 and (air==true or num(vz,-200,-1))
            if not overlap and not falling then return false end
            w.paired,w.overlap=true,overlap
            env.log("Dock guard #"..w.i..(overlap and " anchored overlap " or " falling ")..b.m.key)

        end
        -- Pair only, one frame at a time, even if the registered hull is
        -- the upper one. Other boat traffic, people and the dock stay solid.
        local first=change("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY","h,h,b->",h,k,true)
        local second=change("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY","h,h,b->",k,h,true)
        if not (first and second) and not w.failed then
            w.failed=true
            env.log("Dock guard #"..w.i.." pair collision call rejected")
        end
        return true
    end
    local function dockFrame(p,g,now)
        local w=dockWatch
        if not w then return end
        local b=cache and cache[w.i]
        if p~=w.p or g~=gen or not b or b.state~="owned" or w.m~=b.m or w.inv~=b.inv
            or requests[w.i] or collecting or handles[w.i]~=w.h then return clearWatch() end
        if not w.contact and not w.probe and now<w.nextAt then return end
        if vise.story.is_mission_active()~=false then return clearWatch() end
        if w.probe then
            local state=read("SHAPETEST::GET_SHAPE_TEST_RESULT","i32,buf,buf,buf,buf,b->u32",
                w.probe,w.hit,w.point,w.normal,w.out,false)
            if state==1 and now-w.at<.5 then return end
            w.probe=nil
            if state==2 and buffer.readu8(w.hit,0)==1 then
                w.contact=buffer.readstring(w.out,0,16)
            end
        end
        if w.contact then
            if protectPair(w,b,now) then return end
            w.contact,w.paired,w.overlap=nil,nil,nil
        end
        if now<w.nextAt then return end
        w.nextAt=now+(w.gap<=40 and .04 or w.gap<=70 and .12 or .35)
        local q=pos(w.h)
        if not q or not same(w.h,b.m) or dist(q,b)>18 or not empty(w.h) then return clearWatch() end
        -- Probe a vertical column through the hull, excluding that hull.
        -- At most one asynchronous query in flight. No synchronous scan loop.
        local id=read("SHAPETEST::START_SHAPE_TEST_LOS_PROBE","v3,v3,i32,h,i32->i32",
            q.x,q.y,b.z+60,q.x,q.y,b.z-6,2,w.h,7)
        if type(id)=="number" and id~=0 then
            if not w.hit then
                w.hit,w.point,w.normal,w.out=buffer.create(8),buffer.create(16),buffer.create(16),buffer.create(16)
            end
            buffer.writei32(w.hit,0,-1)
            w.probe,w.at=id,now
        elseif not w.warned then
            w.warned=true
            env.log("Dock guard: asynchronous hull query unavailable")
        end
    end
    -- Moorings and the Crazy Al's boat trailer share the fleet receipt.
    -- Never auto-launch a native docked boat. The game can stream its own
    -- copy long after the inventory lookup and vehicle queries turn empty.
    local Park={readings={}}
    do
        local trailer={key="trailerboats1"}
        local function commit(i,b,q,g)
            if not cache or cache[i]~=b or gen~=g or collecting or requests[i] then return false end
            local list=copy(cache)
            list[i]=q
            return store(list,g)
        end
        local function stopped(h)
            return read("ENTITY::IS_ENTITY_DEAD","h->b",h)==false
                and num(read("ENTITY::GET_ENTITY_SPEED","h->f32",h),0,.45)
        end
        local function linked(h,t)
            return read("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",h,t)==true
        end
        local function loose(h)
            return read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)==false
        end
        local function free(h,p)
            return empty(h) and read("PED::IS_PED_ON_SPECIFIC_VEHICLE","h,h->b",p,h)==false
                and not (env.coolerAboard and env.coolerAboard(h))
        end
        local function afloat(h)
            return read("ENTITY::IS_ENTITY_IN_WATER","h->b",h)==true
                and read("VEHICLE::_IS_BOAT_SINKING","h->b",h)~=true and loose(h)
        end
        local function placement(i,b,h,mode,g)
            local q=photo(h,b.m)
            if not q then return false end
            q.m,q.date,q.cost,q.state=b.m,b.date,b.cost,b.state
            q.moor,q.fuel=mode,readTank(h,b.m) or b.fuel
            if not commit(i,b,q,g) then return false end
            parking[i]=nil
            return true
        end
        function Park.anchor(h,down,g)
            for i,b in ipairs(cache) do
                if b.state=="owned" and not b.tow and known(i,b)==h then
                    return placement(i,b,h,down and "A" or nil,g)
                end
            end
            return true -- Unregistered craft still have the original anchor control.
        end
        function Park.returned(i,b,h,here,request,now)
            local t=parking[i] or {}
            parking[i]=t
            if request and request.moor then t.restore=true end
            if t.loaded and b.moor=="A" then t.restore=true end
            t.loaded=nil
            if here or not empty(h) then t.restore=nil;return end
            if not t.restore or (t.last and now-t.last<5) then return end
            t.last=now
            local a=pos(h)
            if not a or dist(a,b)>9 or math.abs(a.z-b.z)>3 or not stopped(h) or not afloat(h) then return end
            local down=read("VEHICLE::IS_BOAT_ANCHORED","h->b",h)
            if down==false and read("VEHICLE::CAN_ANCHOR_BOAT_HERE","h->b",h)==true then
                change("VEHICLE::SET_BOAT_ANCHOR","h,b->",h,true)
                down=read("VEHICLE::IS_BOAT_ANCHORED","h->b",h)
            end
            if down==true then t.restore=nil;env.log("Verified mooring #"..i) end
        end
        local function missingID(b)
            return b.inv~=0 and read("INVENTORY::_INVENTORY_GET_INVENTORY_IS_VALID","i32->b",b.inv)==false
                and not byInventory(b)
        end
        local function otherHull(i,b,q)
            for j,v in ipairs(cache) do
                if i~=j and v.m==b.m and v.state~="stored" and v.state~="paid" and dist(v,q)<45 then return true end
            end
            for _,flags in ipairs({0,70,127}) do
                if read("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",q.x,q.y,q.z,45,modelId(b.m),flags)~=zero then return true end
            end
            return false
        end
        function Park.missing(i,b,p,g,now)
            local t=parking[i]
            if not t or not t.loaded or b.moor~="A" or collecting or next(requests) then return end
            local a=pos(p)
            local _,gap=port(b)
            -- Offshore only. Require a fresh story load, positive evidence of
            -- a retired world ID, a stable streaming window and a clear hull.
            -- Keep the former restricted dock ineligible for automatic recovery.
            if not a or gap<300 or dist(b,Gell.old)<300 or dist(a,b)<22 or dist(a,b)>63 or math.abs(a.z-b.z)>8 then
                t.since=nil;return
            end
            if t.last and now-t.last<4 then return end
            t.last=now
            if not missingID(b) or otherHull(i,b,b) then t.since=nil;return end
            t.since=t.since or now
            if now-t.since<12 then return end
            t.loaded=nil
            local ok,msg=launch(i,p,g,true)
            if ok then t.restore=true end
            env.log("Offshore recovery #"..i.." "..tostring(msg))
        end
        -- Off the Grid has one boat-trailer order. A new purchase gets a
        -- different receipt, even if the model and delivery site are identical.
        local function order(g)
            local ok,id,s,err=pcall(vise.gameui.save_get,"Rolling Home fleet v1")
            if not ok or g~=id or err or type(s)~="string" or s:sub(1,3)~="F1\n" then return end
            local row=s:match("\n(1|trailerboats1|owned|[^\n]+)\n")
            if not row then return end
            local a=pieces(row,"|")
            local q={x=tonumber(a[8]),y=tonumber(a[9]),z=tonumber(a[10]),heading=tonumber(a[11]),
                inv=tonumber(a[12]),receipt=tonumber(a[13]),m=trailer}
            if num(q.x,-32768,32768) and num(q.y,-32768,32768) and num(q.z,-500,2500)
                and num(q.heading,-7,7) and integer(q.inv,-2147483648,4294967295)
                and integer(q.receipt,0,999999999) then return q end
        end
        local function carrier(r)
            if r.inv~=0 then return byInventory(r) end
            -- Some trailers have no vehicle inventory. Restrict the fallback
            -- to the exact receipt pose, never any trailer near the player.
            local t=near(r,trailer,2)
            if not t then return end
            local a=pos(t)
            local yaw=read("ENTITY::GET_ENTITY_HEADING","h->f32",t)
            if a and dist(a,r)<.65 and math.abs(a.z-r.z)<.95 and num(yaw,-7,7)
                and math.cos(yaw-r.heading)>.987 and inventory(t)==0 then return t end
        end
        local function bind(h,t,q)
            if not change("ENTITY::SET_ENTITY_COLLISION","h,b,b,b->",h,false,true,false) then return false end
            change("ENTITY::ATTACH_ENTITY_TO_ENTITY","h,h,i32,v3,v3,b,b,b,b,i32->",
                h,t,-1,0,q.yFit,q.zFit,0,0,0,false,false,false,false,2)
            if linked(h,t) then return true end
            if loose(h) then change("ENTITY::SET_ENTITY_COLLISION","h,b,b,b->",h,true,true,false) end
            return false
        end
        local function detach(h,t)
            if not linked(h,t) then return false end
            change("ENTITY::DETACH_ENTITY","h,b,b->",h,false,false)
            return loose(h)
        end
        local function rigPose(q,t,h)
            local a=pos(t)
            local yaw=read("ENTITY::GET_ENTITY_HEADING","h->f32",t)
            if not a or not num(yaw,-7,7) then return false end
            q.x,q.y,q.z,q.heading,q.inv=a.x,a.y,a.z,yaw,inventory(h)
            return true
        end
        local function fit(h,t,m)
            local size=hullSize(m)
            local lo,hi=buffer.create(16),buffer.create(16)
            local function bounds(v)
                local ok=pcall(vise.native.call,"MISC::GET_MODEL_DIMENSIONS","u64,buf,buf->",modelId(v),lo,hi)
                if ok then
                    local a,b,z=buffer.readf32(lo,4),buffer.readf32(hi,4),buffer.readf32(lo,8)
                    if num(a,-10,-1) and num(b,1,10) and num(z,-3,0) then return a,b,z end
                end
            end
            local rear,front=bounds(trailer)
            local aft,bow,bottom=bounds(m)
            if rear and aft then
                if bow-aft>front-rear+1.4 or size.width>2.1 then return end
                return math.max(-3,math.min(1,rear-aft-.45)),math.min(2.9,.15-bottom)
            end
            return -1.1,.85
        end
        local function ramp(t)
            local q=pos(t)
            if not q then return false end
            local x,y,z=read("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",t,0,-4,0)
            if not num(x,-32768,32768) then return false end
            local level=water({x=x,y=y,z=z})
            return level and math.abs(level-z)<2.0
        end
        local function launchPoint(t,m)
            local size=hullSize(m)
            local yaw=read("ENTITY::GET_ENTITY_HEADING","h->f32",t)
            if not num(yaw,-7,7) then return end
            for _,gap in ipairs({7,10,13}) do
                local x,y,z=read("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",t,0,-size.half-gap,0)
                if num(x,-32768,32768) then
                    local q={x=x,y=y,z=z,heading=yaw}
                    if clear(q,m,size) then return q end
                end
            end
        end
        local function emptyDeck(t)
            for j=-4,4 do
                local x,y,z=read("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",t,0,j,1)
                if not num(x,-32768,32768) or read("MISC::IS_POSITION_OCCUPIED","v3,f32,b,b,b,b,b,h,b->b",
                    x,y,z,1.25,false,true,true,false,false,t,false)~=false then return false end
            end
            return true
        end
        local function action(i,b,p,g,op,dy,dz)
            if not current(p,g) or not env.onFoot(p) or cache[i]~=b or collecting or next(requests)
                or b.state~="owned" or b.m.group~=1 then return "Stand beside the rig and reopen" end
            local r=order(g)
            if not r or (b.tow and b.tow~=r.receipt) then return "Check Crazy Al's trailer" end
            for j,v in ipairs(cache) do if j~=i and v.tow then return "Trailer already loaded" end end
            local t,h=carrier(r),known(i,b)
            local a,q=pos(p),t and pos(t)
            if b.tow and not h and q and b.inv==0 then
                local candidate=near(q,b.m,6)
                if candidate and linked(candidate,t) then handles[i]=candidate;h=candidate end
            end
            if not q or not a or dist(a,q)>14 or math.abs(a.z-q.z)>5 or not stopped(t) then return "Park beside your boat trailer" end
            if not h or not free(h,p) or not stopped(h) then return "Stop and empty the boat first" end
            local nextBoat=copy(b)
            if not rigPose(nextBoat,t,h) then return "Check trailer position" end
            if op=="load" then
                local live=photo(h,b.m)
                if b.tow or not live or not afloat(h) or dist(live,q)>19 or math.abs(q.z-live.z)>4 or not ramp(t) then
                    return "Back trailer into water near boat"
                end
                if read("VEHICLE::IS_BOAT_ANCHORED","h->b",h)~=false then return "Undock or weigh anchor first" end
                if not emptyDeck(t) then return "Clear people and cargo from rig" end
                nextBoat.tow,nextBoat.moor=r.receipt,nil
                nextBoat.yFit,nextBoat.zFit=fit(h,t,b.m)
                if not nextBoat.yFit then return "Hull too large for trailer" end
                nextBoat.body,nextBoat.engine=live.body,live.engine
                nextBoat.fuel=readTank(h,b.m) or b.fuel
                if not commit(i,b,nextBoat,g) then return "Save busy. Boat left afloat" end
                if not bind(h,t,nextBoat) then
                    if loose(h) then restore(h,live) end
                    commit(i,nextBoat,b,g)
                    return "Attachment failed. Check rig"
                end
                parking[i]={t=t}
                env.log("Loaded #"..i.." on trailer "..r.receipt)
                return "Boat secured to trailer"
            end
            if not b.tow or not linked(h,t) then return "Check trailer connection" end
            if op=="fit" then
                nextBoat.yFit,nextBoat.zFit=b.yFit+dy,b.zFit+dz
                if not num(nextBoat.yFit,-4,4) or not num(nextBoat.zFit,-1,4) then return "Fit limit reached" end
                if not commit(i,b,nextBoat,g) then return "Save busy" end
                if not detach(h,t) or not bind(h,t,nextBoat) then
                    if loose(h) then bind(h,t,b) end
                    commit(i,nextBoat,b,g)
                    return "Check trailer connection"
                end
                parking[i]={t=t}
                return "Fit saved"
            end
            if not ramp(t) then return "Back the trailer into water" end
            local site=launchPoint(t,b.m)
            if not site then return "Need deep clear water behind rig" end
            if not store(cache,g) or not detach(h,t) then return "Check save and trailer" end
            nextBoat.tow,nextBoat.yFit,nextBoat.zFit=nil,nil,nil
            nextBoat.x,nextBoat.y,nextBoat.z,nextBoat.heading=site.x,site.y,site.z,site.heading
            if not restore(h,site) or not commit(i,b,nextBoat,g) then
                bind(h,t,b)
                return "Launch failed. Check trailer"
            end
            parking[i]=nil
            env.log("Unloaded #"..i.." to water")
            return "Boat launched behind trailer"
        end
        -- Spawn missing cargo beside an empty, stationary trailer, never
        -- on top of it. A delayed result stays locked until it is identified.
        local function staging(t,b,p)
            local size=hullSize(b.m)
            local yaw=read("ENTITY::GET_ENTITY_HEADING","h->f32",t)
            if not num(yaw,-7,7) then return end
            for _,side in ipairs({1,-1}) do
                local x,y,z=read("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",t,side*(3+size.width),0,0)
                if not num(x,-32768,32768) then return end
                local q={x=x,y=y,z=z,heading=yaw}
                local clearSite=dist(p,q)>size.half+3
                local floor
                for j=-3,3 do
                    if not clearSite then break end
                    local along=j*size.half/3
                    local cx,cy=x-math.sin(yaw)*along,y+math.cos(yaw)*along
                    local buf=buffer.create(8)
                    if read("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,u64->b",cx,cy,z+3,buf,0)~=true then clearSite=false;break end
                    local ground=buffer.readf32(buf,0)
                    if not num(ground,z-1.6,z+.5) or (floor and math.abs(ground-floor)>.45)
                        or read("WATER::GET_WATER_HEIGHT_NO_WAVES","v3,buf->b",cx,cy,z+2,buf)==true and buffer.readf32(buf,0)>ground-.1
                        or read("MISC::IS_POSITION_OCCUPIED","v3,f32,b,b,b,b,b,h,b->b",
                            cx,cy,ground+1,size.width+.35,false,true,true,true,false,zero,false)~=false then clearSite=false;break end
                    floor=math.max(ground,floor or ground)
                    for _,off in ipairs({-size.width,0,size.width}) do
                        if ray(cx+math.cos(yaw)*off,cy+math.sin(yaw)*off,ground+size.height+3,ground+.18,31,zero)~=false then
                            clearSite=false;break
                        end
                    end
                end
                if clearSite then q.z=floor+.65;return q end
            end
        end
        local function recoverRig(i,b,p,g,now,manual)
            local state=parking[i]
            local r=order(g)
            if not state or not r or b.tow~=r.receipt or collecting or next(requests)
                or not current(p,g) or cache[i]~=b or not env.onFoot(p) then return "Check parked trailer on foot" end
            local a,t=pos(p),carrier(r)
            local v=t and pos(t)
            if not a or not v or dist(a,v)<7 or dist(a,v)>45 or math.abs(v.z-a.z)>5 or not stopped(t)
                or read("VEHICLE::_IS_TRAILER_ATTACHED","h->b",t)~=false
                or read("ENTITY::IS_ENTITY_IN_WATER","h->b",t)~=false then return "Unhitch on land. Stand 7-45 m away" end
            if state.pending or state.attempt or known(i,b) or (b.inv==0 and not manual)
                or (b.inv~=0 and not missingID(b)) or otherHull(i,b,v) then
                if b.inv==0 and not manual then return "Inspect trailer and recover cargo" end
                return "Check existing boat first"
            end
            if not state.since or now-state.since<10 then return "Wait for trailer area to load" end
            -- Check the deck separately. Ignore the trailer, never its cargo.
            if not emptyDeck(t) then return "Check trailer for cargo" end
            local q=staging(t,b,a)
            if not q then return "Clear space alongside trailer" end
            if not store(cache,g) or known(i,b) then return "Check fleet save" end
            state.attempt=true
            local token=read("VISE::_CREATE_VEHICLE","u64,v3,f32->i32",modelId(b.m),q.x,q.y,q.z,q.heading)
            if not token or token==0 or token==-1 then state.attempt=nil;return "Recovery refused" end
            state.pending=q;state.t=t;state.loaded=nil;state.at=now
            env.log("Trailer recovery queued #"..i)
            return "Checking trailer cargo"
        end
        function Park.follow(i,b,p,g,now)
            local state=parking[i] or {}
            parking[i]=state
            local a=pos(p)
            if not a then return end
            local r=order(g)
            if not r or r.receipt~=b.tow then state.note="Check original trailer";return end
            if not state.t and dist(a,r)>100 then state.since=nil;return end
            local t=state.t
            local last=t and same(t,trailer) and pos(t)
            if not t or not same(t,trailer) or (r.inv~=0 and inventory(t)~=r.inv)
                or (r.inv==0 and last and stopped(t) and dist(last,r)>4 and not state.pending) then
                t=carrier(r);state.t=t
            end
            local at=t and pos(t)
            if not at or dist(a,at)>100 then state.since=nil;state.note="Locate trailer at Crazy Al's";return end
            local h=known(i,b)
            if not h and b.inv==0 and not state.pending then
                local candidate=near(at,b.m,6)
                if candidate and linked(candidate,t) then
                    h=candidate;handles[i]=candidate
                end
            end
            if h and state.pending then
                state.pending=nil
                env.log("Original hull returned during trailer recovery #"..i)
            end
            if not h and state.pending then
                local q=state.pending
                if now-state.at>30 then state.note="Inspect rig before reload";return end
                local candidate=near(q,b.m,3)
                local c=candidate and pos(candidate)
                if not c or dist(c,q)>2.2 or math.abs(c.z-q.z)>2 or not free(candidate,p)
                    or not loose(candidate) or not stopped(t) or not stopped(candidate) or dist(at,c)>9 then return end
                for j,v in ipairs(cache) do
                    if j~=i and known(j,v)==candidate then return end
                end
                h=candidate
                handles[i]=h
                change("VEHICLE::SET_VEHICLE_BODY_HEALTH","h,f32->",h,b.body)
                change("VEHICLE::SET_VEHICLE_ENGINE_HEALTH","h,f32->",h,b.engine)
                restoreTank(h,b)
                state.pending=nil
            end
            if not h then
                if not stopped(t) or not env.onFoot(p) then state.since=nil;return end
                state.since=state.since or now
                if state.loaded and not state.attempt and now-state.since>=10 and now>=(state.nextCheck or 0) then
                    state.nextCheck=now+10
                    state.note=recoverRig(i,b,p,g,now,false)
                end
                return
            end
            state.loaded=nil
            if not linked(h,t) then
                local q=pos(h)
                if not q or dist(q,at)>9 or math.abs(at.z-q.z)>4 or not loose(h) or not stopped(h)
                    or not stopped(t) or not free(h,p) or not bind(h,t,b) then
                    state.note="Check detached hull";return
                end
            end
            state.note=nil
            if read("ENTITY::GET_ENTITY_COLLISION_DISABLED","h->b",h)==false then
                change("ENTITY::SET_ENTITY_COLLISION","h,b,b,b->",h,false,true,false)
            end
            local q=copy(b)
            if rigPose(q,t,h) and (q.inv~=b.inv or dist(q,b)>(stopped(t) and .4 or 20)
                or math.cos(q.heading-b.heading)<.96) then commit(i,b,q,g) end
        end
        function Park.menu(rows,i,b,p,g,button,caption,result,again,stage)
            if collecting or requests[i] then return end
            if b.moor then caption(rows,b.moor=="A" and "Anchor saved" or "Mooring saved") end
            if not b.tow and not b.moor then
                local live=known(i,b)
                if live and empty(live) and stopped(live) then
                    button(rows,"Remember dock position",function()
                        if not current(p,g) or cache[i]~=b or known(i,b)~=live or not env.onFoot(p) then
                            return result("Stand beside your boat")
                        end
                        local a,q=pos(p),pos(live)
                        if not a or not q or dist(a,q)>28 or math.abs(a.z-q.z)>8 or not stopped(live)
                            or not free(live,p) or not afloat(live) then return result("Dock and step ashore first") end
                        result(placement(i,b,live,"D",g) and "Dock position saved" or "Check fleet save")
                    end)
                end
            end
            if b.m.group~=1 then return end
            if not b.tow then
                button(rows,"Load on boat trailer",function() result(action(i,b,p,g,"load")) end)
                return
            end
            local state=parking[i] or {}
            caption(rows,state.note or "On boat trailer")
            button(rows,"Launch from trailer",function() result(action(i,b,p,g,"launch")) end)
            local function adjust()
                local entry=cache and cache[i]
                if not entry or entry.m~=b.m or entry.tow~=b.tow then return result("Refresh My boats") end
                local opts={}
                caption(opts,string.format("Forward %.2f m   Height %.2f m",entry.yFit,entry.zFit))
                local function shift(label,y,z)
                    button(opts,label,function()
                        local msg=action(i,entry,p,g,"fit",y,z)
                        if msg=="Fit saved" then adjust() else result(msg) end
                    end)
                end
                shift("Forward",.1,0);shift("Back toward stern",-.1,0)
                shift("Raise",0,.05);shift("Lower",0,-.05)
                button(opts,"Back",again)
                stage("Trailer fit",opts,again)
            end
            button(rows,"Adjust trailer fit",adjust)
            if not known(i,b) and not state.pending then
                button(rows,"Recover trailer cargo",function()
                    local opts={}
                    caption(opts,"Only if the trailer is empty")
                    button(opts,"Back",again)
                    button(opts,"Confirm empty trailer",function() result(recoverRig(i,b,p,g,env.now(),true)) end)
                    stage("Check trailer",opts,again)
                end)
                -- Emergency release for a lost rig. Never remove an entity
                -- or send an unloaded, still-linked boat to storage.
                button(rows,"Missing boat on trailer",function()
                    local opts={}
                    caption(opts,"Inspect the trailer first")
                    button(opts,"Back",again)
                    button(opts,"Store missing boat",function()
                        if not current(p,g) or not env.onFoot(p) or cache[i]~=b or state.pending
                            or known(i,b) or (b.inv~=0 and not missingID(b)) then return result("Check the original boat") end
                        local r=order(g)
                        local a=pos(p)
                        local q=r and r.receipt==b.tow and r or b
                        if not a or dist(a,q)>22 or math.abs(a.z-q.z)>5 or otherHull(i,b,q) then
                            return result("Check saved rig location")
                        end
                        local t=r and r.receipt==b.tow and carrier(r)
                        if t and (not stopped(t) or not emptyDeck(t)) then return result("Inspect trailer first") end
                        local stored=copy(b)
                        stored.tow,stored.yFit,stored.zFit=nil,nil,nil
                        stored.state,stored.inv="stored",0
                        if not commit(i,b,stored,g) then return result("Save busy") end
                        handles[i],parking[i]=nil,nil
                        hideBoat(i)
                        result("Stored. Launch free at a marina")
                    end)
                    stage("Missing cargo",opts,again)
                end)
            end
        end
    end


    -- Reuse the 1.5 second fleet update. No searches, control changes or
    -- extra saves. Keep one previous reading for each registered Rugger.
    function Park.condition(i,b,h,here,now)
        local sinking=read("VEHICLE::_IS_BOAT_SINKING","h->b",h)==true
        local prev=Park.readings[i]
        if prev and (prev.h~=h or prev.inv~=b.inv or prev.g~=gen or now-prev.at>6 or now<prev.at) then prev=nil end
        if not here and not prev and not sinking then return false end
        if not here and prev and prev.sinking and sinking then prev.at=now;return true end
        if not here and prev and now-prev.helm>6 and not sinking then return false end
        local a=pos(h)
        if not a then return sinking end
        local speed=read("ENTITY::GET_ENTITY_SPEED","h->f32",h)
        local body=read("VEHICLE::GET_VEHICLE_BODY_HEALTH","h->f32",h)
        local engine=read("VEHICLE::GET_VEHICLE_ENGINE_HEALTH","h->f32",h)
        local hit=read("ENTITY::HAS_ENTITY_COLLIDED_WITH_ANYTHING","h->b",h)
        local q={h=h,inv=b.inv,g=gen,at=now,helm=here and now or (prev and prev.helm or now),
            speed=speed,body=body,engine=engine,z=a.z,hit=hit,sinking=sinking,here=here}
        Park.readings[i]=q
        local function drop(before,after,limit)
            return type(before)=="number" and type(after)=="number" and before-after>=limit
        end
        local alarm=sinking and not (prev and prev.sinking)
        if alarm or (prev and (prev.here and not here or drop(prev.speed,speed,6)
            or drop(prev.body,body,.05) or drop(prev.engine,engine,.05) or drop(prev.z,a.z,1.5))) then
            local function summary(v)
                if not v then return "unknown" end
                return string.format("z=%.2f m/s=%s body=%s engine=%s contact=%s helm=%s",v.z,
                    tostring(v.speed),tostring(v.body),tostring(v.engine),tostring(v.hit),tostring(v.here))
            end
            env.log(string.format("Hull #%d %s at %.1f %.1f / sinking=%s / %s -> %s",
                i,b.m.key,a.x,a.y,tostring(sinking),summary(prev),summary(q)))
        end
        return sinking
    end

    local function track(i,b,p,g,now,driving)
        if b.tow then
            Park.follow(i,b,p,g,now)
            return
        end
        -- Beyond streaming range keep the last good berth. Do not resolve
        -- the world inventory, read a placeholder or save an unloaded pose.
        if rugger(b) and b.state=="owned" and not requests[i] and not same(driving,b.m) then
            local a=pos(p)
            if a and dist(a,b)>190 then
                if not arrivals[i] or arrivals[i].zone~=4 then
                    env.log("Dock #"..i.." far / suspend hull tracking")
                end
                arrivals[i]={zone=4,m=b.m}
                if dockWatch and dockWatch.i==i then clearWatch() end
                return
            end
        end
        local h=known(i,b)
        watchDock(i,b,h,p,now,driving)
        local request=requests[i]
        if not h and helmPickup(i,b,driving) then
            h=driving
            handles[i],requests[i]=h,nil
            env.log("Matched launch at helm #"..i)
        end
        if not h and request and request.g==g then
            local candidate=near(b,b.m,6)
            if candidate and (empty(candidate) or driving==candidate) and (b.m~=kayak or now-request.at<25) then
                local q=pos(candidate)
                if q and dist(q,b)<(b.m==kayak and 2 or 6) and math.abs(q.z-b.z)<(b.m==kayak and 1.5 or 4) then
                    h=candidate
                    handles[i]=h
                    requests[i]=nil
                    if b.m~=kayak and not request.relaunch and empty(h) and now-request.at<12 then
                        read("VEHICLE::SET_VEHICLE_BODY_HEALTH","h,f32->",h,b.body)
                        read("VEHICLE::SET_VEHICLE_ENGINE_HEALTH","h,f32->",h,b.engine)
                    end
                    env.log("Boat located #"..i)
                end
            elseif now-request.at>25 and not request.warn then
                request.warn=true
                env.log("Launch unconfirmed #"..i..". Inspect water before reload")
            end
        end
        if not h then
            if b.moor and not request then Park.missing(i,b,p,g,now) end
            return
        end
        local here=h==driving
        if b.moor then Park.returned(i,b,h,here,request,now) end
        if not here and not empty(h) then return end
        if request and request.relaunch and request.g==g then
            read("VEHICLE::SET_VEHICLE_BODY_HEALTH","h,f32->",h,b.body)
            read("VEHICLE::SET_VEHICLE_ENGINE_HEALTH","h,f32->",h,b.engine)
        end
        if rugger(b) and b.state=="owned" and not request and Park.condition(i,b,h,here,now) then return end
        if not here and rugger(b) and b.state=="owned" and not request then
            if read("ENTITY::IS_ENTITY_IN_AIR","h->b",h)==true then return end
            local live=pos(h)
            if not live or math.abs(live.z-b.z)>4 then return end
        end
        local q=photo(h,b.m)
        if not q then return end
        if request and request.g==g and requests[i]==nil then restoreTank(h,b) end
        q.fuel=b.fuel
        if here or request then q.fuel=readTank(h,b.m) or b.fuel end
        if b.m~=kayak and b.state=="owned" then
            q.moor=b.moor
            local anchored=read("VEHICLE::IS_BOAT_ANCHORED","h->b",h)
            if anchored==true and not q.moor then q.moor="D" end
            if here and anchored==false and num(read("ENTITY::GET_ENTITY_SPEED","h->f32",h),1,500) then
                q.moor=nil
            end
        end
        local changed=q.fuel and (not b.fuel or math.abs(q.fuel-b.fuel)>=.01 or (q.fuel==0 and b.fuel~=0))
        local claim=(here or b.m==kayak) and b.state=="pickup"
        local state=claim and "owned" or b.state
        if b.m==kayak then
            local linked=read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)
            if linked==true then state="attached" elseif linked==false then state="owned" end
        end
        local moved=dist(q,b)>(b.m==kayak and 1 or (here and 12) or 3)
        if changed or q.moor~=b.moor or state~=b.state or q.inv~=b.inv or moved or math.abs(q.body-b.body)>.02 or math.abs(q.engine-b.engine)>.02
            or (b.m~=kayak and math.abs(q.heading-b.heading)>.35) then
            q.m,q.date,q.cost,q.state=b.m,b.date,b.cost,state
            local list=copy(cache)
            list[i]=q
            if store(list,g) and claim then
                if b.m==kayak then clearKayakRoute() end
                env.log("Claimed boat #"..i.." "..b.m.name)
            end
        end
    end
    local function offerFor(b,h)
        if b.tow then return end
        if b.state=="paid" and b.m~=kayak then return b.cost end
        if b.state=="owned" or b.state=="stored" then
            if b.cost>0 then return math.floor(b.cost*.9+.5) end
            local now,start=dayNumber(today()),dayNumber(b.date)
            if not now or not start then return end
            local held=math.max(0,now-start)
            local rate=math.min(70,20+5*held)
            local q=b
            if h then
                q=photo(h,b.m)
                if not q then return end
            end
            local condition=(q.body+q.engine)/2
            return math.floor(b.m.price*rate*condition/100+.5),held,rate,math.floor(condition*100+.5)
        end
    end
    local function settle(t)
        local function valid()
            return current(t.p,t.g) and cache[t.i]==t.b and not requests[t.i]
        end
        if not valid() then return "Refresh My boats" end
        local list=copy(cache)
        table.remove(list,t.i)
        local ok,msg=FL.trade(t.amount,bank,function() return valid() and store(list,t.g) end,valid)
        if not ok then
            env.log("Fleet transaction stopped #"..t.i.." "..tostring(msg))
            return tostring(msg)
        end
        -- Handles and launch requests are sparse, unlike the saved list.
        for j=t.i,#list+1 do
            handles[j],requests[j]=handles[j+1],requests[j+1]
            parking[j]=parking[j+1]
        end
        hideBoat(t.i)
        if beacon and beacon.i>t.i then beacon.i=beacon.i-1 end
        if t.b.m==kayak then stopLocating();retry=nil end
        local text=(t.b.state=="paid" and "Refunded $" or "Sold for $")..t.amount
        env.log(t.b.m.name.." #"..t.i.." "..text)
        return text
    end
    local function commitStorage(t,missing)
        local list=copy(cache)
        local q=copy(t.snapshot or t.b)
        q.moor=nil
        q.state="stored"
        if q.m==kayak then q.inv=0 end
        list[t.i]=q
        if cache[t.i]~=t.b or not store(list,t.g) then
            env.log("Storage save refused. Ownership retained")
            return "Save failed. Check My boats"
        end
        handles[t.i],requests[t.i]=t.bay and t.h or nil,nil
        if q.m==kayak then retry=nil;stopLocating() else hideBoat(t.i) end
        env.log(q.m.name.." stored #"..t.i..(missing and " (missing)" or (t.bay and " (original held)" or "")))
        return q.m==kayak and "Stored. Free pickup at Ray's" or "Stored. Launch free at a marina"
    end
    local function checkStored(i,b,g)
        local h,inBay=storedUnit(i,b)
        if not h then return end
        if inBay then handles[i]=h;return end
        local point=pos(h)
        if not point then return end
        if b.z<=bayLimit and (handles[i]==h or atPoint(h,b)) and empty(h) and read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)==false
            and not (env.coolerAboard and env.coolerAboard(h))
            and read("PED::IS_PED_ON_SPECIFIC_VEHICLE","h,h->b",env.player(),h)==false then
            if park(h,b) then
                env.log("Reconfirmed original in storage #"..i)
                return
            end
            if point.z>bayLimit then
                point.heading=b.heading
                restore(h,point)
            end
        end
        if point.z<=bayLimit then return end
        local list=copy(cache)
        local q=copy(b)
        q.state="owned"
        q.x,q.y,q.z=point.x,point.y,point.z
        list[i]=q
        if store(list,g) then
            handles[i]=h
            env.log("Recovered original vessel #"..i.." before relaunch")
        end
    end
    local function boatCheck(t,now)
        local h=t.h
        if cache[t.i]~=t.b or t.g~=gen then
            collecting=nil
            return "Check My boats"
        end
        -- Require a sustained disappearance. An invalid handle for a single
        -- frame is not enough, and never substitute a boat from a radius scan.
        local gone=vise.native.handle_valid(h)==false or read("ENTITY::DOES_ENTITY_EXIST","h->b",h)==false
        if gone and not byInventory(t.b) then
            if not t.goneAt then
                t.goneAt=now
                env.log("Storage #"..t.i.." waiting for removal confirmation")
            end
            if now-t.goneAt<4 then return "Verifying removal..." end
            collecting=nil
            t.snapshot,t.bay=t.b,nil
            return commitStorage(t,true)
        end
        t.goneAt=nil
        if not same(h,t.b.m) or (t.b.inv~=0 and inventory(h)~=t.b.inv) then
            collecting=nil
            env.log("Boat identity changed during storage #"..t.i)
            return "Boat changed. Check My boats"
        end
        local point=pos(h)
        local hidden=read("ENTITY::IS_ENTITY_VISIBLE","h->b",h)==false
        local noCollision=read("ENTITY::GET_ENTITY_COLLISION_DISABLED","h->b",h)==true
        local clear=empty(h) and read("PED::IS_PED_ON_SPECIFIC_VEHICLE","h,h->b",t.p,h)==false
            and read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)==false
            and not (env.coolerAboard and env.coolerAboard(h))
        if not t.logged or now>=t.untilAt then
            env.log(string.format("Storage #%d requested Z %.1f actual %s hidden=%s collisionOff=%s empty=%s",
                t.i,t.snapshot.z,point and string.format("%.2f %.2f %.2f",point.x,point.y,point.z) or "unknown",
                tostring(hidden),tostring(noCollision),tostring(clear)))
            t.logged=true
        end
        if clear and not t.removing and hidden and noCollision and point and point.z<=bayLimit and dist(point,t.snapshot)<1 then
            t.snapshot.x,t.snapshot.y,t.snapshot.z=point.x,point.y,point.z
            collecting=nil
            local message=commitStorage(t,false)
            if cache[t.i]==t.b then restore(h,t.b) end
            return message
        end
        if clear and now<t.untilAt then return t.removing and "Verifying removal..." or "Checking storage..." end
        -- The boat may be pinned to the water. Fall back to normal game
        -- collection once, after revalidating the hull and writable receipt.
        if clear and not t.removing and current(t.p,t.g) and store(cache,t.g) then
            local buf=buffer.fromstring(h)
            t.removing,t.untilAt=true,now+4
            env.log("Storage #"..t.i.." using normal vehicle removal")
            local ok,v,err=pcall(vise.native.call,"VEHICLE::DELETE_VEHICLE","buf->",buf)
            if ok and v~=false and not err then
                if (vise.native.handle_valid(h)==false or read("ENTITY::DOES_ENTITY_EXIST","h->b",h)==false)
                    and not byInventory(t.b) then t.goneAt=now end
                return "Verifying removal..."
            end
        end
        collecting=nil
        restore(h,t.b)
        env.log("Storage not confirmed #"..t.i..". Kept registration")
        return clear and "Not stored. Check boat" or "Clear the boat first"
    end
    -- A collection is tied to the exact handle displayed at confirmation.
    -- Do not look up a replacement by proximity, even if it looks identical.
    local function finishStorage(now)
        local t=collecting
        if not t then return end
        if t.bay then return boatCheck(t,now) end
        if vise.native.handle_valid(t.h)~=false and read("ENTITY::DOES_ENTITY_EXIST","h->b",t.h)~=false then
            if now<t.untilAt then return "Checking collection..." end
            collecting=nil
            env.log("Collection refused by game #"..t.i)
            if t.amount then return "Still parked. No sale" end
            return "Still parked. Try storage again"
        end
        if t.amount then
            collecting=nil
            handles[t.i]=nil
            return settle(t)
        end
        collecting=nil
        return commitStorage(t,false)
    end
    local function returnBoat(i,b,h,p,g,amount)
        if not current(p,g) or collecting or cache[i]~=b or requests[i] or not amount
            or offerFor(b,h)~=amount or FL.blocked or FL.trading then return "Refresh My boats" end
        local t={i=i,b=b,h=h,p=p,g=g,amount=amount}
        if b.state=="stored" then
            local unit,inBay=storedUnit(i,b)
            if unit and not inBay then return "Boat found. Reopen My boats" end
            if unit then
                if not empty(unit) or read("ENTITY::IS_ENTITY_ATTACHED","h->b",unit)~=false
                    or not num(bank(0),0,999999999-amount) or not store(cache,g) then return "Check storage and bank" end
                t.h,t.untilAt=unit,env.now()+4
                collecting=t
                pcall(vise.native.call,"VEHICLE::DELETE_VEHICLE","buf->",buffer.fromstring(unit))
                return finishStorage(env.now())
            end
        end
        if b.state=="paid" or b.state=="stored" then return settle(t) end
        local function problem()
            if not current(p,g) or cache[i]~=b or not h or known(i,b)~=h then return "Locate your boat first" end
            local a,q=pos(p),pos(h)
            if not a or not q or dist(a,q)>35 or math.abs(a.z-q.z)>8 then return "Stand near your boat" end
            if not env.onFoot(p) or not empty(h) or read("PED::IS_PED_ON_SPECIFIC_VEHICLE","h,h->b",p,h)~=false
                then return "Everyone must step off" end
            if env.coolerAboard and env.coolerAboard(h) then return "Remove the fish cooler first" end
            if read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)~=false
                or not num(read("ENTITY::GET_ENTITY_SPEED","h->f32",h),0,1) then return "Stop and unload the boat" end
        end
        local reason=problem()
        if reason then return reason end
        if not num(bank(0),0,999999999-amount) then return "Check bank balance" end
        if not store(cache,g) then return "Save busy. Boat left parked" end
        local buf=buffer.fromstring(h)
        local ok,v,err=pcall(vise.native.call,"ENTITY::SET_ENTITY_AS_MISSION_ENTITY","h,b,b->",h,true,true)
        if not ok or v==false or err or problem() then return "Could not collect boat" end
        local now=env.now()
        t.untilAt=now+4
        collecting=t
        pcall(vise.native.call,"VEHICLE::DELETE_VEHICLE","buf->",buf)
        return finishStorage(now)
    end
    -- Evaluate only for an explicit storage request, never in the tracking loop.
    local function wreckStatus(h,m)
        if not h or m==kayak or not same(h,m) then return end
        if read("ENTITY::IS_ENTITY_DEAD","h->b",h)==true then return "destroyed" end
        if read("VEHICLE::_IS_BOAT_SINKING","h->b",h)==true then return "sinking" end
        local point=pos(h)
        if point and point.z>bayLimit then
            local out=buffer.create(16)
            if read("WATER::GET_WATER_HEIGHT_NO_WAVES","v3,buf->b",point.x,point.y,point.z+30,out)==true then
                local level=buffer.readf32(out,0)
                if num(level,point.z+2,point.z+30) then return "submerged" end
            end
        end
        if not photo(h,m) then return "unreadable" end
    end
    local function collectBoat(i,p,g,b,h,wreck)
        if not b or b.tow or (cache and cache[i] and cache[i].tow) then return "Unload trailer first" end
        if not current(p,g) or collecting or not cache[i] or b.m==kayak
            or (b.state~="owned" and b.state~="pickup") then return "Refresh My boats" end
        -- Tracking can save a fresh position while a drifting boat's
        -- confirmation is open. Require the same physical boat in that case.
        if cache[i]~=b then
            local updated=cache[i]
            if not h or updated.m~=b.m or updated.date~=b.date or updated.cost~=b.cost
                or updated.state~=b.state or known(i,updated)~=h then return "Refresh My boats" end
            b=updated
        end
        local pending=requests[i]
        if pending and env.now()-pending.at<25 then return "Waiting for launch. Try shortly" end
        local t={i=i,b=b,g=g,h=h}
        if known(i,b)~=h then return "Boat changed. Reopen My boats" end
        if not h then
            -- Lost receipt recovery is separate from physical collection.
            -- Never delete a same-model boat found by a radius search.
            if same(helm(p),b.m) then return "Check your boat at the helm" end
            if byInventory(b) then return "Boat found. Reopen My boats" end
            return commitStorage(t,true)
        end
        local function problem()
            if not current(p,g) or cache[i]~=b or known(i,b)~=h then return "Check boat identity" end
            if not empty(h) or read("PED::IS_PED_ON_SPECIFIC_VEHICLE","h,h->b",p,h)~=false then
                return "Everyone must step off"
            end
            if env.coolerAboard and env.coolerAboard(h) then return "Remove the fish cooler first" end
            if read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)~=false then return "Detach your boat first" end
        end
        local reason=problem()
        if reason then return reason end
        if wreck then
            local status=wreckStatus(h,b.m)
            if not status or (status=="unreadable" and wreck~="unreadable") then return "Recheck boat condition" end
            if not env.onFoot(p) then return "Step ashore to report a wreck" end
            -- Release only the receipt. A wreck is never a reusable storage hull.
            local q=copy(b)
            local point=pos(h)
            if point then q.x,q.y=point.x,point.y end
            q.inv,q.z=0,0
            t.snapshot=q
            env.log("Wreck report #"..i.." "..b.m.name.." "..status)
            return commitStorage(t,true)
        end
        local q=photo(h,b.m)
        if not q then return "Reopen storage to report sunk" end
        q.fuel=readTank(h,b.m) or b.fuel
        q.m,q.date,q.cost,q.state=b.m,b.date,b.cost,b.state
        t.snapshot=q
        local list=copy(cache)
        list[i]=t.snapshot or b
        if not store(list,g) then return "Save busy. Boat left in place" end
        b=list[i]
        t.b=b
        local ok,v,err=pcall(vise.native.call,"ENTITY::SET_ENTITY_AS_MISSION_ENTITY","h,b,b->",h,true,true)
        if not ok or v==false or err or problem() then return "Could not collect boat" end
        local bay=copy(q)
        local used={}
        for _,other in ipairs(cache) do
            if other.state=="stored" then used[other.z]=true end
        end
        bay.z=-100
        while used[bay.z] do bay.z=bay.z-4 end
        if not moveToBay(h,bay) then
            restore(h,q)
            env.log("Could not verify storage #"..i.." "..b.m.name)
            return "Boat not stored. Check location"
        end
        t.snapshot,t.bay,t.untilAt,t.p=bay,true,env.now()+2,p
        collecting=t
        return finishStorage(env.now())
    end
    local function sendToStorage(i,p,g,h)
        if not current(p,g) or collecting or requests[i] or not env.onFoot(p) then return "Stand on foot and try again" end
        local b=cache[i]
        local function ready()
            if not b or b.m~=kayak or b.state~="owned" or not h or handles[i]~=h
                or not same(h,kayak) or (b.inv~=0 and inventory(h)~=b.inv) then return false end
            local a,q=pos(p),pos(h)
            return a and q and dist(a,q)<=25 and math.abs(a.z-q.z)<6 and empty(h)
                and read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)==false
                and num(read("ENTITY::GET_ENTITY_SPEED","h->f32",h),0,.6)
        end
        if not ready() then return "Stand near your unloaded kayak" end
        -- Require a writable, current receipt before touching the physical boat.
        if not store(cache,g) then return "Save busy. Kayak left parked" end
        local buf=buffer.fromstring(h)
        if not current(p,g) or not ready() then return "Check your kayak first" end
        local ok,v,err=pcall(vise.native.call,"ENTITY::SET_ENTITY_AS_MISSION_ENTITY","h,b,b->",h,true,true)
        if not ok or v==false or err or not ready() then return "Could not collect kayak" end
        local now=env.now()
        collecting={i=i,b=b,g=g,h=h,untilAt=now+3}
        pcall(vise.native.call,"VEHICLE::DELETE_VEHICLE","buf->",buf)
        return finishStorage(now)
    end
    local function requestPickup(i,p,g)
        if not current(p,g) or collecting or requests[i] then return "Check My boats first" end
        local b=cache[i]
        if not b or b.m~=kayak or b.state~="stored" then return "Check My boats first" end
        local list=copy(cache)
        local q=copy(b)
        q.state,q.inv,q.x,q.y,q.z,q.heading="paid",0,0,0,0,0
        list[i]=q
        if not store(list,g) then return "Save busy. Still in storage" end
        mark(q,nil)
        return "Ready at Ray's Watersports"
    end
    local function updateKayak(i,p,g,now,driving)
        local b=cache[i]
        local h=handles[i]
        if locating and h then
            local a,q=pos(p),pos(h)
            if driving==h or (a and q and dist(a,q)<=5 and math.abs(a.z-q.z)<4) then
                stopLocating()
            end
        end
        mark(b,h)
        if h or b.state~="owned" or requests[i] or collecting then retry=nil;return end
        local a=pos(p)
        if not a or dist(a,b)>65 or dist(a,b)<4 or math.abs(a.z-b.z)>12 or not env.onFoot(p)
            or read("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",p)~=0 then retry=nil;return end
        if not retry then retry=now+9 end
        if now<retry then return end
        retry=now+20
        local ok,why=launch(i,p,g)
        if ok then env.log("Recovered kayak at saved position") end
    end
    -- Earlier free registrations had no date. Start their ownership clock
    -- on the first valid load, without retroactive billing.
    local function dateExisting(g)
        local list
        for i,b in ipairs(cache) do
            if b.date==0 and b.cost==0 and (b.state=="owned" or b.state=="stored") then
                local stamp=today()
                if not dayNumber(stamp) then return end
                list=list or copy(cache)
                list[i]=copy(b)
                list[i].date=stamp
            end
        end
        if list then store(list,g) end
    end
    function B.tick(p,g,now)
        if g~=gen then reset() end
        if dockWatch then
            local ok,why=pcall(dockFrame,p,g,now)
            if not ok then clearWatch();env.log("Dock guard paused "..tostring(why)) end
        end
        if nextTick and now<nextTick then return end
        nextTick=now+(collecting and .25 or 1.5)
        if not p or not load(g) or #cache==0 or not current(p,g) then return end
        if not collecting then dateExisting(g) end
        if collecting then
            local t=collecting
            local message=finishStorage(now)
            if t.statusRow and message then t.statusRow.label=message end
            if not collecting and t.amount then env.log("Fleet collection #"..t.i.." "..message) end
        end
        local driving=helm(p)
        for i,b in ipairs(cache) do
            if not collecting or collecting.i~=i then
                checkStored(i,b,g)
                if b.state~="paid" and b.state~="stored" then track(i,b,p,g,now,driving) end
                if beacon and beacon.i==i then
                    local h=known(i,cache[i])
                    if h and driving==h then hideBoat(i) else boatPin(i,cache[i],h) end
                end
                if b.m==kayak then updateKayak(i,p,g,now,driving) end
            end
        end
    end
    -- Check the occupied hull, never a nearby boat. Only probe the deck
    -- beneath a standing player who the game reports is on a vehicle.
    local function netHull(p,rod,survey)
        local h=helm(p)
        if h then return h end
        if rod and read("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",p,false,false,false)==true then
            local seat=read("PED::GET_VEHICLE_PED_IS_USING","h,b->h",p,false)
            if exists(seat) then return seat end
        end
        if not survey and not B.deckCandidate and read("PED::IS_PED_ON_VEHICLE","h->b",p)~=true then return end
        if read("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",p,false,false,false)~=false
            or read("PED::IS_PED_SWIMMING","h->b",p)~=false then return nil,"Stand on the deck" end
        local a=pos(p)
        if not a then return nil,"Check player position" end
        local deck,why=standingHull(p,a,survey)
        if not deck then return nil,why end
        if rod then return deck,why end
        local _,y=read("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS","h,v3->v3",deck,a.x,a.y,a.z)
        if num(y,-40,0) then return deck end
    end
    -- At most once per sweep, verify the boat actually carrying the
    -- angler. Casting from a deck permits a verified deck anywhere on it.
    function B.sonarStation(p,g,rod)
        if collecting then return nil,nil,"Finish storage" end
        local h=rod and netHull(p,true) or helm(p)
        if not h then return nil,nil,"Take helm or fish aboard" end
        local m=boatModel(h)
        if not m then return nil,nil,"Board a boat" end
        if not commercial(m) and not B.finder(g) then
            return nil,nil,"Portable finder needed"
        end
        if not num(read("ENTITY::GET_ENTITY_SPEED","h->f32",h),0,8) then return nil,nil,"Slow below 18 mph" end
        if read("ENTITY::IS_ENTITY_IN_WATER","h->b",h)~=true
            or read("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false
            or read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)~=false then return nil,nil,"Use a free boat in water" end
        local q=pos(h)
        if not q then return nil,nil,"Check position" end
        local _,gap=port(q)
        if gap and gap<200 then return nil,nil,"Leave marina (200 m)" end
        local z=water(q)
        if z then return {x=q.x,y=q.y,z=z},h end
        return nil,nil,"No water reading"
    end
    -- Supervised, straight course only. Every command expires next frame.
    -- Turning off never has to clear a player task, brake or reposition a boat.
    local function waterAhead(a,fx,fy)
        local q=pos(a.h)
        if not q then return "No boat position" end
        local _,gap=port(q)
        if not gap or gap<=200 then return "Marina zone" end
        local depth=a.m.group==3 and 3 or 1.5
        local reach=(a.m.group==3 and 18 or 9)+a.speed*3
        local x,y=q.x+fx*reach,q.y+fy*reach
        local z=water({x=x,y=y,z=q.z})
        if not z or math.abs(z-q.z)>5 then return "No clear water ahead" end
        local bottom=ray(x,y,z+1,z-depth,31,a.h)
        if bottom==nil then return "Depth check failed" end
        if bottom then return "Shallow or blocked ahead" end
        local path=ray(q.x,q.y,z+.7,z+.7,31,a.h,x,y)
        if path==nil then return "Path check failed" end
        if path then return "Obstacle ahead" end
    end
    local function course(h)
        local x,y=read("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",h)
        if not num(x,-1,1) or not num(y,-1,1) then return end
        local length=math.sqrt(x*x+y*y)
        if length<.8 then return end
        return x/length,y/length
    end
    local function trigger(axis,button)
        local ok,value=pcall(vise.input.pad_axis,axis)
        local has,pressed=pcall(vise.input.pad_is_down,button)
        if has and pressed==true then return 1 end
        if ok and num(value,0,1.01) then return math.min(value,1) end
        if has and pressed==false then return 0 end
    end
    -- Reuse the fuel tick for low-rate diagnostics, even if Right never
    -- reaches the gesture handler. Nothing here changes vehicle controls.
    local lastReport,reportedHull
    function B.pilotReading(h,m,now)
        if not commercial(m) then return end
        if h==reportedHull and lastReport and now>=lastReport and now-lastReport<15 then return end
        lastReport,reportedHull=now,h
        if not m.bounds then hullSize(m) end
        local speed=read("ENTITY::GET_ENTITY_SPEED","h->f32",h)
        local mph=num(speed,0,200) and math.floor(speed*2.23694+.5)
        env.log("Helm / "..m.key.." mph="..tostring(mph).." pad="..tostring(vise.input.pad_connected())
            .." R2="..tostring(trigger("RT","R2")))
    end
    local function driveChannel()
        for _,name in ipairs({"INPUT_VEH_ACCELERATE","INPUT_VEH_BOAT_ACCELERATE"}) do
            local hash=vise.joaat(name)
            local value=read("PAD::GET_CONTROL_NORMAL","i32,u32->f32",0,hash)
            if num(value,.08,1.01) then return hash,math.min(1,value),name end
        end
        for _,name in ipairs({"INPUT_VEH_ACCELERATE","INPUT_VEH_BOAT_ACCELERATE"}) do
            local hash=vise.joaat(name)
            local value=read("PAD::GET_CONTROL_UNBOUND_NORMAL","i32,u32->f32",0,hash)
            if num(value,.08,1.01) then return hash,math.min(1,value),name.." unbound" end
        end
    end
    -- Keep the engine flag scoped to one confirmed hull and one cruise.
    -- Never force a running engine off during cleanup.
    function B.cancelPilot(reason)
        local a=B.pilot
        B.pilot=nil
        if not a then return end
        if (a.bias or a.keep) and same(a.h,a.m) then
            if a.bias then change("VEHICLE::SET_VEHICLE_STEER_BIAS","h,f32->",a.h,0) end
            if a.keep then change("VEHICLE::SET_VEHICLE_KEEP_ENGINE_ON_WHEN_ABANDONED","h,b->",a.h,false) end
        end
        if a.engaged and reason then env.log("Pilot ended / "..reason) end
    end
    local function exitPressed()
        local ok,pressed=pcall(vise.input.pad_is_down,"TRIANGLE")
        return (ok and pressed==true) or vise.input.is_down("F")
    end
    local function deckState(a,p)
        if not same(a.h,a.m) or read("ENTITY::IS_ENTITY_DEAD","h->b",p)~=false
            or read("PED::IS_PED_SWIMMING","h->b",p)~=false then return "lost" end
        local seat=read("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",a.h,-1)
        if seat~=zero and seat~=p then return "other" end
        local using=read("PED::GET_VEHICLE_PED_IS_USING","h,b->h",p,false)
        if exists(using) and using~=a.h then return "lost" end
        if seat==zero and read("PED::IS_PED_ON_SPECIFIC_VEHICLE","h,h->b",p,a.h)==true
            and read("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",p,false,false,false)==false then
            return "deck"
        end
        return "gap"
    end
    -- Assist only a moving hull. Helm throttle normally does the work.
    -- Keep the same bounded acceleration across variable frame rates.
    local function cruiseDrive(a,now,dt,forward)
        local diff=a.speed-forward
        if not a.walking and math.abs(diff)<.35 then return true end
        if now<(a.nextDrive or 0) then return true end
        local elapsed=math.min(.15,math.max(0,now-(a.lastDrive or (now-dt))))
        a.lastDrive,a.nextDrive=now,now+.045
        local target=forward+math.max(-2*elapsed,math.min(1.6*elapsed,diff*.55))
        if not change("VEHICLE::SET_VEHICLE_FORWARD_SPEED","h,f32,b->",a.h,target,false) then
            return false
        end
        if not a.walking and not a.assisted then
            a.assisted=true
            env.log(string.format("Pilot speed assist / %.1f of %.1f mph",forward*2.23694,a.speed*2.23694))
        end
        return true
    end
    -- A positive error means the desired bow direction lies to starboard.
    -- Dampen small oscillations using the measured change in heading error.
    local function rudder(a,err,dt)
        local rate=0
        if a.prevError and dt>.001 and dt<.25 then
            rate=(err-a.prevError)/dt
        end
        a.prevError=err
        if math.abs(err)<.012 then return 0 end
        local gain=math.max(0,math.min(2.4,2+.35*rate/err))
        local limit=a.walking and .18 or .32
        return math.max(-limit,math.min(limit,err*gain))
    end
    function B.steer(p,g,now,down)
        local a=B.pilot
        local function stop(reason)
            B.cancelPilot()
            if reason then
                local detail=""
                if a and a.started then
                    detail=string.format(" / %s %.1fs / %.1f of %.1f mph / error %.1f deg",
                        a.walking and "deck" or "helm",now-a.started,(a.forward or 0)*2.23694,
                        a.speed*2.23694,a.drift or 0)
                end
                env.log("Pilot off / "..reason..detail)
            end
            return reason
        end
        if not a and not down then return end
        local h=helm(p)
        if collecting or (a and (a.p~=p or a.g~=g or (h and a.h~=h))) then return stop() end
        if a and now-a.last>.45 then return stop("Pilot interrupted") end
        local dt=a and now-a.last or 0
        local walking=false
        if not h then
            if not a or not a.engaged then return stop() end
            if down then return stop("Pilot canceled") end
            if not vise.input.pad_connected() then return stop("Controller disconnected") end
            local state=deckState(a,p)
            if state=="other" then return stop("Helm occupied") end
            if state=="lost" then return stop("Left the boat") end
            if state=="gap" then
                -- No movement writes while the seat and deck disagree.
                if a.walking or not a.exitUntil or now>a.exitUntil then return stop("Left the boat") end
                a.last=now
                return "Pilot standby / Checking deck"
            end
            if not a.walking then
                a.walking=true
                a.check=0
                a.deckAt=now
                env.log("Pilot deck confirmed / "..a.m.key)
            end
            walking,h=true,a.h
        elseif a and a.walking then
            return stop("Back at helm")
        end
        if not a then
            local m=workboat(h)
            if not m then return end
            local speed=read("ENTITY::GET_ENTITY_SPEED","h->f32",h)
            if num(speed,0,1.25) then env.log("Pilot tap / stopped or below net speed");return end
            if not vise.input.pad_connected() or not vise.input.pad_axis then env.log("Pilot tap / controller axes unavailable");return end
            local rt=trigger("RT","R2")
            local mph=num(speed,0,200) and math.floor(speed*2.23694+.5)
            env.log("Pilot tap / "..m.key.." mph="..tostring(mph).." RT="..tostring(rt))
            if not mph then return stop("Check boat speed") end
            if not num(speed,2,8) then return stop("Pilot 5-17 mph / Now "..mph.." mph") end
            if not num(rt,.08,1) then return stop("Hold R2 while tapping right") end
            a={p=p,g=g,h=h,m=m,pressed=now,last=now}
            -- Record the active throttle while held. Some game contexts
            -- mask native vehicle controls during the second D-pad tap.
            a.throttle,a.power,a.channel=driveChannel()
            B.pilot=a
        end
        a.last=now
        if not vise.input.pad_connected() then return stop("Controller disconnected") end
        -- Two short taps reserve the long press for the native switcher.
        -- Sample the throttle on the second press, but never drive until
        -- both taps have ended and the player has released R2.
        if not a.speed then
            if a.pressed then
                if now-a.pressed>.30 then return stop("Use quick right taps") end
                if down then return end
                a.pressed=nil
                if not a.second then
                    if not num(trigger("RT","R2"),.08,1) then return stop("Keep R2 held") end
                    a.tapUntil=now+.75
                    return "Tap right again for autopilot"
                end
            else
                if now>a.tapUntil then
                    env.log("Pilot tap expired / no second tap")
                    return stop()
                end
                if not num(trigger("RT","R2"),.08,1) then return stop("Keep R2 held") end
                if not down then return "Tap right again for autopilot" end
                a.second=true
                a.pressed=now
                local id,power,channel=driveChannel()
                if id then a.throttle,a.power,a.channel=id,power,channel end
                env.log("Pilot second tap / "..tostring(a.channel).." power="..tostring(a.power))
                if not a.throttle then
                    env.log("Pilot: R2 detected but neither native throttle channel responded")
                    return stop("Throttle input unavailable")
                end
                return "Release R2"
            end
            if read("VEHICLE::IS_BOAT_ANCHORED","h->b",h)==true then return stop("Weigh anchor first") end
            a.x,a.y=course(h)
            local vx,vy=read("ENTITY::GET_ENTITY_VELOCITY","h,i32->v3",h,-1)
            if not a.x or not num(vx,-30,30) or not num(vy,-30,30) then return stop("Check forward speed") end
            a.speed=vx*a.x+vy*a.y
            if not num(a.speed,2,8) then return stop("Cruise forward at 5-17 mph") end
            a.axis=vise.joaat("INPUT_VEH_MOVE_LR")
            a.wait=now+2.5
            a.check=0
        elseif down then return stop("Pilot canceled") end
        if not walking then
            if a.engaged and exitPressed() and not a.exitUntil then
                a.exitUntil=now+3.5
                env.log("Pilot / helm exit requested")
            end
            if a.exitUntil and now>a.exitUntil then a.exitUntil=nil end
            local lx,lt,rt=vise.input.pad_axis("LX"),trigger("LT","L2"),trigger("RT","R2")
            if not num(lx,-.20,.20) then return stop("Manual steering") end
            if not num(lt,0,.08) then return stop("Manual brake") end
            if not num(rt,0,1) or vise.input.is_down("S") or vise.input.is_down("W") or vise.input.is_down("A")
                or vise.input.is_down("D") or vise.input.is_down("SPACE") then return stop("Manual helm") end
            if a.wait then
                if now>a.wait then return stop("Release R2 sooner") end
                if rt>.08 then return "Release R2" end
                a.wait=nil
                env.log("Pilot R2 released / checking course")
            elseif rt>.08 then return stop("Manual throttle") end
        end
        local fx,fy=course(h)
        if not fx then return stop("Heading unavailable") end
        local dot=fx*a.x+fy*a.y
        a.drift=math.deg(math.acos(math.max(-1,math.min(1,dot))))
        if dot<.96 then return stop("Heading changed") end
        if read("ENTITY::IS_ENTITY_IN_WATER","h->b",h)~=true then return stop("Boat out of water") end
        if read("VEHICLE::IS_BOAT_ANCHORED","h->b",h)==true then return stop("Boat anchored") end
        local running=read("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING","h->b",h)
        if not walking and running~=true then
            if a.engaged and a.exitUntil then return "Pilot standby / Checking deck" end
            return stop("Engine off at helm")
        end
        -- Ignore heave. The release frame and later samples use the same
        -- horizontal bow component, including when the player is on deck.
        local vx,vy=read("ENTITY::GET_ENTITY_VELOCITY","h,i32->v3",h,-1)
        if not num(vx,-30,30) or not num(vy,-30,30) then return stop("Check boat motion") end
        local speed=vx*fx+vy*fy
        local previous=a.forward
        a.forward=speed
        if speed<math.max(.75,a.speed*.31) then return stop("Boat slowed or obstructed") end
        if speed>a.speed+2.5 then return stop("Overspeed") end
        if previous and previous-speed>math.max(1,a.speed*.25)
            and read("ENTITY::HAS_ENTITY_COLLIDED_WITH_ANYTHING","h->b",h)==true then return stop("Hull impact") end
        if speed<a.speed*.55 then
            if not a.slowSince then
                a.check=0
                a.slowSince=now
            elseif now-a.slowSince>2.5 then return stop("Unable to regain speed") end
        else
            a.slowSince=nil
        end
        if now>=a.check then
            a.check=now+(walking and .35 or .65)
            if not same(h,a.m) or read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)~=false
                or read("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false
                or read("VEHICLE::_IS_BOAT_SINKING","h->b",h)==true then return stop("Check hull") end
            local hazard=waterAhead(a,fx,fy)
            if hazard then return stop(hazard) end
            a.tank=readTank(h,a.m)
            if a.tank and a.tank<=.01 then return stop("Low fuel") end
        end
        if walking then
            if running~=true then
                -- A single restart is allowed only during the seat exit on
                -- a previously running, fueled, healthy boat in open water.
                if a.bias then
                    if not change("VEHICLE::SET_VEHICLE_STEER_BIAS","h,f32->",h,0) then return stop("Check deck steering") end
                    a.bias=false
                end
                if a.restart then
                    if now-a.restart<.85 then return "Pilot / Starting engine" end
                    return stop("Engine stopped on deck")
                end
                if running~=false or now-a.deckAt>2 or not num(a.tank,.011,1)
                    or not num(read("VEHICLE::GET_VEHICLE_ENGINE_HEALTH","h->f32",h),.1,10000) then
                    return stop("Check deck engine")
                end
                a.restart=now
                env.log("Pilot / restoring running engine after exit")
                if not change("VEHICLE::SET_VEHICLE_ENGINE_ON","h,b,b,b->",h,true,true,false) then
                    return stop("Engine restart failed")
                end
                return "Pilot / Starting engine"
            end
        end
        local steer=rudder(a,fy*a.x-fx*a.y,dt)
        local mph=math.floor(speed*2.23694+.5)
        if walking then
            -- Use the hull's steering input, never the player's walking axis.
            if steer~=0 or a.bias then
                if not change("VEHICLE::SET_VEHICLE_STEER_BIAS","h,f32->",h,steer) then
                    return stop("Deck steering unavailable")
                end
                a.bias=steer~=0
            end
            if not cruiseDrive(a,now,dt,speed) then return stop("Deck cruise unavailable") end
            if not a.deckLive then a.deckLive=true;env.log("Pilot deck cruise / "..a.m.key) end
            return string.format("Deck cruise / %d mph / Right to cancel",mph)
        end
        local throttle=math.max(0,math.min(1,a.power+.25*(a.speed-speed)))
        if steer~=0 then
            if read("PAD::SET_CONTROL_VALUE_NEXT_FRAME","i32,u32,f32->b",0,a.axis,steer)~=true then return stop("Steering unavailable") end
        end
        if read("PAD::SET_CONTROL_VALUE_NEXT_FRAME","i32,u32,f32->b",0,a.throttle,throttle)~=true then return stop("Throttle unavailable") end
        if not cruiseDrive(a,now,dt,speed) then return stop("Speed assist unavailable") end
        if not a.engaged then
            a.started=now
            a.engaged=true
            a.keep=change("VEHICLE::SET_VEHICLE_KEEP_ENGINE_ON_WHEN_ABANDONED","h,b->",a.h,true)
            env.log(string.format("Pilot on / %s at %.1f mph",a.m.key,a.speed*2.23694))
        end
        return string.format("Autopilot / %d mph / Heading hold",mph)
    end
    -- Coordinates are relative to the hull, never a world location.
    -- Until calibrated, allow the working area around the middle of the aft deck.
    local winches={}
    local function winchKey(m) return "fl_winch_"..m.key end
    local function winchPoint(p,h,m)
        if not h or helm(p) or read("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",p,false,false,false)~=false then return end
        local a=pos(p)
        if not a then return end
        local x,y,z=read("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS","h,v3->v3",h,a.x,a.y,a.z)
        if num(x,-9,9) and num(y,-35,0) and num(z,-4,15) then return {x=x,y=y,z=z,h=h,m=m} end
    end
    local function winchCentre(m)
        if not winches[m.key] then
            local c=m==models.hemming and {x=.906,y=-1.817,z=1.099,r=1.65} or m==models.fortune and {x=-.503,y=-7.928,z=2.739,r=1.65} or {x=-.620,y=-3.866,z=2.297,r=1.65}
            local ok,s=pcall(function() return vise.storage.get(winchKey(m)) end)
            if ok and type(s)=="string" then
                local a=pieces(s,",")
                local x,y,z=tonumber(a[1]),tonumber(a[2]),tonumber(a[3])
                if #a==3 and num(x,-9,9) and num(y,-35,0) and num(z,-4,15) then c={x=x,y=y,z=z,r=1.65,saved=true} end
            end
            winches[m.key]=c
        end
        return winches[m.key]
    end
    -- On demand only. Never present conservative spawn-clearance estimates as measurements.
    function B.deckInfo(p,at)
        local m=at and at.m or workboat(netHull(p,true))
        if not m then return end
        if not m.bounds then hullSize(m) end
        local c=winchCentre(m)
        local detail=m.bounds or "Size unavailable"
        local point=string.format("%s X%.1f Y%.1f",c.saved and "Saved" or "Default",c.x,c.y)
        return m.name,detail,point
    end
    function B.winchPoint(p)
        local h,source=netHull(p,true,true)
        if not h then return nil,source end
        local m=workboat(h)
        if not m then return nil,"Use a commercial fishing boat" end
        if read("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",p,false,false,false)~=false then return nil,"Leave the helm or seat" end
        if not num(read("ENTITY::GET_ENTITY_SPEED","h->f32",h),0,1.25) then return nil,"Slow to a stop" end
        local q=winchPoint(p,h,m)
        if not q then return nil,"Move aft toward the stern" end
        return q,source
    end
    function B.setWinch(p,g,expected,resetFit)
        if not expected or not FL.valid(vise.gameui,g) or env.player()~=p or vise.story.is_mission_active()~=false then return "Check boat first" end
        local q=B.winchPoint(p)
        if not q or q.h~=expected.h or q.m~=expected.m or dist(q,expected)>.9 or math.abs(q.z-expected.z)>.9 then return "Stand still beside winch" end
        local value=resetFit and "default" or string.format("%.3f,%.3f,%.3f",q.x,q.y,q.z)
        local key=winchKey(q.m)
        local ok,stored=pcall(function()
            vise.storage.set(key,value)
            return vise.storage.get(key)==value
        end)
        if not ok or not stored then return "Could not save winch position" end
        winches[q.m.key]=nil
        env.log("Winch "..q.m.key.." / "..value)
        return resetFit and "Default winch restored" or "Winch position saved"
    end
    local function atWinch(p,h,m)
        local q=winchPoint(p,h,m)
        if not q then return false end
        local c=winchCentre(m)
        return dist(q,c)<=c.r and (not c.z or math.abs(c.z-q.z)<1.3)
    end

    function B.netStation(p,net,probe)
        if collecting then return nil,"Finish boat collection first" end
        local h=netHull(p)
        if not h then return nil,"Walk to the aft winch" end
        local m=workboat(h)
        if not m then return nil,"Use a Rugger winch" end
        if read("ENTITY::IS_ENTITY_IN_WATER","h->b",h)~=true or read("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false
            or read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)~=false then return nil,"Use a free boat in water" end
        if not num(read("ENTITY::GET_ENTITY_SPEED","h->f32",h),0,1.25) then return nil,"Slow to a stop" end
        local a=pos(h)
        if not a then return nil,"Check boat location" end
        if net then
            local range=m==models.cretacean and 45 or m==models.fortune and 35 or 22
            if dist(a,net)>range or math.abs(a.z-net.z)>7 then return nil,"Get within "..range.." m of buoy" end
            if not atWinch(p,h,m) then return nil,"Walk to the aft winch" end
            return a,nil,h
        end
        local _,gap=port(a)
        if gap and gap<200 then return nil,"Move 200 m from marina" end
        if not atWinch(p,h,m) then return nil,"Walk to the aft winch" end
        -- Dimensions, water and clearance checks are only needed on activation.
        if probe then return a,nil,h end
        local reach=hullSize(m).half+4
        local x,y,z=read("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",h,0,-reach,0)
        if not num(x,-32768,32768) or not num(y,-32768,32768) or not num(z,a.z-6,a.z+6) then
            return nil,"Cannot find stern"
        end
        local q={x=x,y=y,z=z}
        if math.abs(dist(q,a)-reach)>3 then return nil,"Check stern clearance" end
        q.z=water(q)
        if not q.z or math.abs(q.z-a.z)>6 then return nil,"Need water behind boat" end
        if read("MISC::IS_POSITION_OCCUPIED","v3,f32,b,b,b,b,b,h,b->b",x,y,q.z+.5,1.3,
            false,true,true,true,false,h,false)~=false then return nil,"Clear the stern" end
        return q,nil,h
    end
    local function location(p)
        return port(pos(p))
    end
    local function equipment(m)
        if commercial(m) then return "Fishing net   /   Livewell +"..bonus(m) end
        if m==kayak then return "Carry by hand or rack on a vehicle" end
        if bonus(m)>0 then return "Livewell   +"..bonus(m).." fish aboard" end
        return "Bring your own fish cooler"
    end
    local function gps(q,isKayak)
        local map=(env.ui and env.ui.map) or env.map
        local api=map and map.destination
        local ok,value=pcall(api and api.set_coords,{x=q.x,y=q.y,z=q.z or 0})
        if ok and value then
            kayakRoute=isKayak and {x=q.x,y=q.y} or nil
            if beacon and beacon.route then beacon=nil end
        end
        return ok and value and "GPS route set" or "GPS unavailable"
    end
    -- Older live collections discarded the ID. Only the player at the helm
    -- can explicitly reconnect a matching returned hull near the old spot.
    local function returned(b,h)
        if b.m==kayak or b.state~="stored" or b.inv~=0 or b.z<=bayLimit or not same(h,b.m) then return false end
        local q=pos(h)
        return q and dist(q,b)<=35 and math.abs(q.z-b.z)<8
    end
    local function reconnect(i,h,p,g)
        if cache and cache[i] and cache[i].tow then return false end
        if not current(p,g) or not h or helm(p)~=h then return false end
        local b=cache[i]
        if not b or b.state=="paid" or (b.state=="stored" and not returned(b,h)) or collecting or known(i,b) then return false end
        local q=photo(h,b.m)
        if not q or dist(q,b)>(b.state=="stored" and 35 or 25) then return false end
        for j,v in ipairs(cache) do
            if known(j,v)==h or (j~=i and q.inv~=0 and v.inv==q.inv) then return false end
        end
        local list=copy(cache)
        q.fuel=readTank(h,b.m) or b.fuel
        q.moor=b.moor
        q.m,q.date,q.cost,q.state=b.m,b.date,b.cost,"owned"
        list[i]=q
        if not store(list,g) then return false end
        handles[i],requests[i]=h,nil
        return true
    end
    function Gell.set(p,g,from)
        local q=pos(p)
        if not current(p,g) or not Gell.inside(q) or dist(q,from)>3 or not env.onFoot(p)
            or read("PED::IS_PED_ON_VEHICLE","h->b",p)~=false
            or read("PED::IS_PED_SWIMMING","h->b",p)~=false
            or read("INTERIOR::GET_INTERIOR_FROM_ENTITY","h->i32",p)~=0 then
            return "Stand on the dock and retry"
        end
        local wet=false
        for _,ahead in ipairs({12,24,36}) do
            local x,y,z=read("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",p,0,ahead,0)
            if num(x,-32768,32768) and num(y,-32768,32768) and num(z,-2,10)
                and water({x=x,y=y,z=z}) then wet=true;break end
        end
        if not wet then return "Face water from a dock" end
        local value=string.format("%.2f,%.2f,%.2f",q.x,q.y,q.z)
        local ok,stored=pcall(function()
            vise.storage.set(Gell.key,value)
            return vise.storage.get(Gell.key)==value
        end)
        if not ok or not stored then return "Launch point not saved" end
        Gell.site.x,Gell.site.y,Gell.site.z=q.x,q.y,q.z
        Gell.site.name,Gell.site.trial="Gellhorn Landing",false
        env.log("Port Gellhorn landing saved "..value)
        return "Gellhorn landing saved"
    end

    function B.page(p,g,stage,button,caption,home,which)
        local function message(text,parent)
            local rows={}
            caption(rows,text)
            button(rows,"Back",parent or home)
            stage("Marina",rows,parent or home)
        end
        if not load(g) or not current(p,g) then return message("Fleet save unavailable") end
        if not collecting then dateExisting(g) end
        local fleet,marketPage
        local fleetBack=home
        local function marinas(rows,done)
            Gell.load()
            for _,hub in ipairs(ports) do
                local point=hub
                button(rows,point.name,function() done(gps(point)) end,
                    (point.trial and "Test / " or "")..point.area)
            end
        end
        local function boat(i)
            local b=cache[i]
            if not b then return fleet() end
            checkStored(i,b,g)
            b=cache[i]
            local rows={}
            local live=known(i,b)
            local nearest,gap=location(p)
            if b.fuel then caption(rows,"Last fuel reading   "..math.floor(b.fuel*100+.5).."%") end
            local function again() boat(i) end
            local function result(text)
                local out={}
                caption(out,text)
                if beacon and beacon.i==i then
                    button(out,"Clear boat marker",function() hideBoat(i);again() end)
                end
                if collecting and collecting.i==i then collecting.statusRow=out[1] end
                button(out,"My boats",fleet)
                stage(b.m.name,out,fleet)
            end
            caption(rows,equipment(b.m))
            if b.state=="owned" and b.m~=kayak then
                Park.menu(rows,i,b,p,g,button,caption,result,again,stage)
            end
            if b.state=="stored" and b.m==kayak then
                caption(rows,"In storage   /   Pickup is free")
                button(rows,"Request pickup at Ray's",function() result(requestPickup(i,p,g)) end)
            elseif collecting and collecting.i==i then
                caption(rows,"Checking collection...")
                collecting.statusRow=rows[#rows]
            elseif b.state=="paid" and b.m==kayak then
                caption(rows,"Paid   /   Store pickup")
                local at=pos(p)
                if at and atStore(at) then
                    caption(rows,"Stand by the outdoor rack")
                    button(rows,"Collect kayak",function()
                        local _,why=launch(i,p,g)
                        result(why)
                    end)
                end
                for _,location in ipairs(stores) do
                    local point=location
                    button(rows,point.name,function() result(gps(point,true)) end,"GPS")
                end
            elseif b.state=="paid" or b.state=="stored" then
                caption(rows,b.state=="stored" and "Stored   /   Free marina launch" or "Paid   /   Collect at any marina")
                local helmBoat=helm(p)
                if returned(b,helmBoat) then
                    button(rows,"Reconnect returned boat",function()
                        if not current(p,g) or cache[i]~=b then return result("Refresh My boats") end
                        result(reconnect(i,helmBoat,p,g) and "Reconnected. No fee" or "Check saved location")
                    end)
                elseif gap and gap<=200 then
                    caption(rows,"Stand on dock facing open water")
                    button(rows,"Launch here",function()
                        if not current(p,g) or cache[i]~=b then return result("Refresh My boats") end
                        local _,why=launch(i,p,g)
                        result(why)
                    end)
                end
                caption(rows,"Choose a stop for GPS")
                marinas(rows,result)
            else
                if b.m==kayak then
                    caption(rows,b.state=="pickup" and "Checking for kayak" or "Owned kayak")
                else
                    caption(rows,b.state=="pickup" and "Take the helm to claim" or ("Registered boat #"..i))
                    caption(rows,string.format("Hull %d%%    Engine %d%%",math.floor(b.body*100+.5),math.floor(b.engine*100+.5)))
                end
                if b.m==kayak then
                    if locating then
                        button(rows,"Hide kayak marker",function()
                            stopLocating()
                            result("Kayak marker hidden")
                        end)
                    else
                        button(rows,"Locate kayak",function()
                            if not current(p,g) or not cache[i] or cache[i].m~=kayak or collecting
                                or cache[i].state=="stored" or cache[i].state=="paid" then
                                return result("Check My boats first")
                            end
                            local boat=cache[i]
                            local h=known(i,boat)
                            locating=true
                            mark(boat,h)
                            local status=gps((h and pos(h)) or boat,true)
                            result(marker and (h and "Kayak marked" or "Last position marked") or status)
                        end)
                    end
                else
                    local function locate(routeOnly)
                        local entry=cache[i]
                        if not current(p,g) or not entry or entry.m~=b.m or entry.state=="stored"
                            or entry.state=="paid" then return result("Refresh My boats") end
                        local h=known(i,entry)
                        local point=(h and pos(h)) or entry
                        hideBoat()
                        if routeOnly then
                            local status=gps(point)
                            if status=="GPS route set" then beacon={i=i,route={x=point.x,y=point.y}} end
                            return result(status)
                        end
                        beacon={i=i}
                        boatPin(i,entry,h)
                        if not beacon.pin then beacon=nil;return result("Marker unavailable") end
                        result((h and not beacon.fallback) and "Boat marked" or "Last known spot marked")
                    end
                    if beacon and beacon.i==i then
                        button(rows,"Hide boat marker",function() hideBoat(i);again() end)
                    end
                    if not beacon or beacon.i~=i or beacon.route then
                        button(rows,"Locate boat",function() locate(false) end)
                    end
                    if not beacon or beacon.i~=i or not beacon.route then
                        button(rows,"Route to boat",function() locate(true) end)
                    end
                    if not b.tow then button(rows,"Send to storage",function()
                        if not current(p,g) or not cache[i] or cache[i].m~=b.m then return result("Refresh My boats") end
                        local entry=cache[i]
                        local h=known(i,entry)
                        local confirm={}
                        caption(confirm,"#"..i.."  "..entry.m.name)
                        local wreck=wreckStatus(h,entry.m)
                        caption(confirm,wreck and "Recover wreck to storage?" or (h and "Collect empty boat now?" or "Recover missing boat?"))
                        if wreck=="unreadable" then caption(confirm,"Only report if actually sunk") end
                        if wreck then caption(confirm,"Wreck stays in the water") end
                        if not h then caption(confirm,"Untracked boats may remain") end
                        caption(confirm,"Paint and cargo may change")
                        caption(confirm,"Free launch at any marina")
                        button(confirm,"Back",again)
                        button(confirm,wreck and "Report sunk" or "Confirm storage",function()
                            local status=collectBoat(i,p,g,entry,h,wreck)
                            env.log("Storage result #"..i.." "..entry.m.key.." / "..tostring(status))
                            result(status)
                        end)
                        stage("Boat storage",confirm,again)
                    end) end
                end
                if b.m==kayak and b.state=="attached" then
                    caption(rows,live and "Set down before storage" or "Check carrier before recovery")
                elseif b.m==kayak and b.state=="owned" and live then
                    button(rows,"Send to storage",function()
                        local confirm={}
                        caption(confirm,"Collect this kayak now?")
                        caption(confirm,"Free pickup later at Ray's")
                        button(confirm,"Back",again)
                        button(confirm,"Confirm storage",function() result(sendToStorage(i,p,g,live)) end)
                        stage("Kayak storage",confirm,again)
                    end)
                end
                if not live and not b.tow then
                    local h=helm(p)
                    if h and same(h,b.m) then
                        button(rows,"Confirm this is my boat",function()
                            result(reconnect(i,h,p,g) and "Boat reconnected" or "Check saved location")
                        end)
                    elseif not requests[i] then
                        button(rows,"Recover at last position",function()
                            local confirm={}
                            caption(confirm,"Only if the boat is missing.")
                            caption(confirm,"Paint and cargo may change.")
                            button(confirm,"Back",again)
                            button(confirm,b.m==kayak and "Recover kayak" or "Recover in clear water",function()
                                local _,why=launch(i,p,g)
                                result(why)
                            end)
                            stage("Recovery",confirm,again)
                        end)
                    else caption(rows,b.m==kayak and "Checking for kayak" or "Check the water for your boat") end
                end
            end
            local amount,held,rate,condition=offerFor(b,live)
            if amount and not collecting and not requests[i] then
                local cancel=b.state=="paid"
                local action=cancel and "Cancel order" or (b.m==kayak and "Sell kayak" or "Sell boat")
                button(rows,action,function()
                    if not current(p,g) or cache[i]~=b then return result("Refresh My boats") end
                    local confirm={}
                    caption(confirm,"#"..i.."  "..b.m.name)
                    if held then
                        caption(confirm,string.format("Value $%d   /   %d day%s",b.m.price,held,held==1 and "" or "s"))
                        caption(confirm,string.format("Rate %d%%   /   Condition %d%%",rate,condition))
                    elseif not cancel then
                        caption(confirm,"Paid $"..b.cost.."   /   90%")
                    end
                    caption(confirm,(cancel and "Full refund   $" or "Sale price   $")..amount)
                    if b.state=="owned" then caption(confirm,"Unload gear and step ashore") end
                    button(confirm,"Back",again)
                    button(confirm,cancel and "Confirm cancellation" or "Confirm sale",function()
                        result(returnBoat(i,b,live,p,g,amount))
                    end)
                    stage(action,confirm,again)
                end,"$"..amount)
            end
            button(rows,"Back",fleet)
            stage(b.m.name,rows,fleet)
        end
        fleet=function()
            local rows={}
            button(rows,"Marketplace",marketPage,"Browse boats and kayaks")
            if beacon then button(rows,"Clear boat marker",function() hideBoat();fleet() end) end
            for i,b in ipairs(cache) do
                local index=i
                local status=b.state=="paid" and "Paid" or (b.state=="pickup" and "Claim" or "Owned")
                if b.state=="stored" then status="Stored" end
                if b.tow then status="Trailer" elseif b.moor then status=b.moor=="A" and "Anchored" or "Moored" end
                if b.state=="paid" and b.m==kayak then status="Pickup" end
                button(rows,"#"..index.."  "..b.m.name,function() boat(index) end,status)
            end
            local h=helm(p)
            local m=h and identify(h)
            if m then
                local anchored=read("VEHICLE::IS_BOAT_ANCHORED","h->b",h)
                if m~=kayak and type(anchored)=="boolean" then
                    button(rows,anchored and "Weigh anchor" or "Drop anchor",function()
                        if not current(p,g) or helm(p)~=h or not same(h,m) then return message("Return to helm",fleet) end
                        if read("VEHICLE::IS_BOAT_ANCHORED","h->b",h)~=anchored then return message("Check anchor status",fleet) end
                        if read("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false or read("ENTITY::IS_ENTITY_ATTACHED","h->b",h)~=false
                            or read("VEHICLE::_IS_BOAT_SINKING","h->b",h)==true
                            or read("ENTITY::IS_ENTITY_IN_WATER","h->b",h)~=true
                            or not num(read("ENTITY::GET_ENTITY_SPEED","h->f32",h),0,1) then
                            return message("Stop in the water",fleet)
                        end
                        if not anchored and read("VEHICLE::CAN_ANCHOR_BOAT_HERE","h->b",h)~=true then
                            return message("Cannot anchor here",fleet)
                        end
                        local ok=change("VEHICLE::SET_BOAT_ANCHOR","h,b->",h,not anchored)
                        local after=read("VEHICLE::IS_BOAT_ANCHORED","h->b",h)
                        env.log("Manual anchor "..m.key.." requested="..tostring(not anchored).." read="..tostring(after))
                        if not ok or after~=(not anchored) then return message("Anchor unconfirmed",fleet) end
                        if not Park.anchor(h,after,g) then return message("Anchor changed. Save busy",fleet) end
                        message(after and "Anchor down" or "Anchor raised",fleet)
                    end)
                end
                local fuel,reason=fuelQuote(p)
                local function service()
                    local q,why=fuelQuote(p)
                    if not q then return message(why or "Return to helm",fleet) end
                    local detail={}
                    caption(detail,q.m.name.."   /   "..q.pct.."%")
                    if q.cost then
                        caption(detail,q.hub and q.hub.name or "Emergency delivery")
                        caption(detail,q.hub and "Fill tank to 100%" or "Add 25% of tank")
                        button(detail,"Confirm   $"..q.cost,function()
                            message(B.refuel(p,g,q),fleet)
                        end)
                    else caption(detail,why or "Check helm") end
                    button(detail,"Back",fleet)
                    stage("Fuel service",detail,fleet)
                end
                button(rows,"Fuel service",service,fuel and (fuel.pct.."%") or reason)
                button(rows,"Register current boat",function()
                    local confirm={}
                    caption(confirm,m.name)
                    caption(confirm,"Standard value   $"..m.price)
                    caption(confirm,"Registration 20%   $"..fee(m))
                    caption(confirm,"Stop solo at a marina")
                    caption(confirm,"Avoid boats saved by other mods.")
                    button(confirm,"Back",fleet)
                    button(confirm,"Confirm registration   $"..fee(m),function()
                        local _,why=register(p,g,h,m)
                        message(why,fleet)
                    end)
                    stage("Boat registration",confirm,fleet)
                end,"$"..fee(m))
            else caption(rows,"Register from the helm at a marina") end
            local function stopsPage()
                local stops={}
                marinas(stops,function(text) message(text,stopsPage) end)
                local from=pos(p)
                if Gell.inside(from) and env.onFoot(p) then
                    button(stops,"Set Gellhorn launch here",function()
                        local confirm={}
                        caption(confirm,"Use this public dock?")
                        caption(confirm,"Stand facing open water")
                        button(confirm,"Back",stopsPage)
                        button(confirm,"Save landing",function()
                            message(Gell.set(p,g,from),stopsPage)
                        end)
                        stage("Port Gellhorn",confirm,stopsPage)
                    end,"Save this dock for GPS")
                end
                button(stops,"Back",fleet)
                stage("Marinas   /   Set GPS",stops,fleet)
            end
            button(rows,"Marinas",stopsPage)
            button(rows,"Back",fleetBack)
            stage("My boats    "..#cache.."/24",rows,fleetBack)
        end
        marketPage=function()
            local rows={}
            local day=today()
            if not day then return message("Game date unavailable",fleet) end
            for _,listing in ipairs(market(day)) do
                local o=listing
                if sold(o) then caption(rows,o.m.name..(o.m==kayak and "   /   My boats" or "   SOLD"))
                else
                    local function listingPage()
                        local detail={}
                        caption(detail,o.note)
                        detail[1].listing=o.m.key
                        caption(detail,equipment(o.m))
                        caption(detail,o.m==kayak and ("Pickup at "..stores[1].name) or "Collect at a marina")
                        if o.deal then caption(detail,"Typical price   $"..o.m.price) end
                        button(detail,"Buy for $"..o.price,function()
                            local confirm={}
                            caption(confirm,o.m.name)
                            caption(confirm,"Bank balance   $"..bank(0))
                            button(confirm,"Back",listingPage)
                            button(confirm,"Confirm purchase   $"..o.price,function()
                                local ok,why=buy(o,p,g)
                                if ok then env.log("Boat purchase "..o.m.name.." $"..o.price);boat(#cache)
                                else message(tostring(why),listingPage) end
                            end)
                            stage("Confirm purchase",confirm,listingPage)
                        end)
                        button(detail,"Back",marketPage)
                        stage(o.m.name,detail,marketPage)
                    end
                    button(rows,(o.deal and "Deal   " or "")..o.m.name,listingPage,"$"..o.price)
                    rows[#rows].boat=o.m.key
                end
            end
            button(rows,"Back",fleet)
            stage("Marketplace   /   New stock daily",rows,fleet)
        end
        if which=="market" then marketPage() else fleet() end
    end
    return B
end
