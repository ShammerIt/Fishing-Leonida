-- Fishing Leonida | one reusable set net. Only observed swimming fish count.
return function(F,env)
    local N={nextAt=0}
    local winch
    local jumpAction,jumpTail
    local radius,depth,reach=15,15,120
    local function cm(x) return math.floor(x*100+.5) end
    local function remaining(q,n)
        local items={}
        for i=n+1,#q.items do items[#items+1]=q.items[i] end
        return {x=q.x,y=q.y,z=q.z,start=q.start,taken=q.taken+n,items=items}
    end
    local function call(name,sig,...)
        local ok,v,b,c=pcall(vise.native.call,name,sig,...)
        if ok then return v,b,c end
    end
    local function distance(p,q)
        local x,y=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",p,true)
        if type(x)=="number" and type(y)=="number" then return math.sqrt((x-q.x)^2+(y-q.y)^2) end
    end
    local scans,hits,models,eligible,lastReport=0,0,0,0,nil
    local failures,started=0,nil
    local captured={}
    local function inspect(h,q,species)
        if not vise.native.handle_valid(h) or call("ENTITY::DOES_ENTITY_EXIST","h->b",h)~=true then return end
        local s=species or env.species(h)
        if not s then return end
        local x,y,z=call("ENTITY::GET_ENTITY_COORDS","h,b->v3",h,true)
        if type(x)~="number" or type(y)~="number" or type(z)~="number" then return end
        local d2=(x-q.x)^2+(y-q.y)^2
        if not (d2<=radius^2 and z<=q.z+.6 and z>=q.z-depth) then return end
        if call("ENTITY::IS_ENTITY_IN_WATER","h->b",h)~=true
            or call("ENTITY::IS_ENTITY_DEAD","h->b",h)~=false
            or call("ENTITY::IS_ENTITY_ATTACHED","h->b",h)~=false
            or call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",h)~=false then return end
        return s,math.sqrt(d2),math.max(0,q.z-z)
    end
    local function ping(q,phase,j,out)
            local a=phase*math.pi/8+j*math.pi/2
            local r=j==0 and 0 or 9
            local z=q.z-(j==0 and 7 or ((phase+j)%2==0 and 3 or 11))
            return call("PED::GET_CLOSEST_PED","v3,f32,b,b,buf,b,b,b,b->b",
                q.x+r*math.cos(a),q.y+r*math.sin(a),z,j==0 and 17 or 11,true,true,out,false,false,false,false)
    end
    -- Sweep the centre and four overlapping sections at alternating depths.
    -- A nearest-ped result is a candidate only. Check its actual position.
    local function sample(p,g,q,now)
        if q.taken+#q.items>=12 then return end
        if vise.story.is_mission_active()~=false then return end
        scans=scans+1
        started=started or now
        local seen,found={},{}
        local out=buffer.create(16)
        local staged=remaining(q,0)
        for j=0,4 do
            if staged.taken+#staged.items>=12 then break end
            local ok=ping(q,scans,j,out)
            if ok==nil then failures=failures+1 end
            if ok==true then
                local h=buffer.readstring(out,0,16)
                if h~=p and not captured[h] and not seen[h] and vise.native.handle_valid(h) then
                    seen[h]=true
                    hits=hits+1
                    local species=env.species(h)
                    if species then
                        models=models+1
                        local s,d=inspect(h,q,species)
                        if s then
                            eligible=eligible+1
                            local grams=math.max(1,math.floor(1000*(s.min+(s.max-s.min)*math.random()^env.skew)+.5))
                            staged.items[#staged.items+1]={key=s.key,grams=grams}
                            found[#found+1]={h=h,s=s,d=d,grams=grams}
                        end
                    end
                end
            end
        end
        if #found>0 and env.valid(p,g) and F.net==q then
            if env.commit(p,g,q,staged,{}) then
                for _,f in ipairs(found) do
                    captured[f.h]=true
                    if inspect(f.h,q)==f.s then env.landed(f.h) end
                    env.log(string.format("Net caught %s at %.1f m, estimated %d g",f.s.key,f.d,f.grams))
                end
            else env.log("Net save refused. Fish left in water") end
        end
        if not lastReport or now-lastReport>=30 then
            env.log(string.format("Net sweep %.1f %.1f: %d scans / %d contacts / %d fish models / %d eligible / %d query errors",
                q.x,q.y,scans,hits,models,eligible,failures))
            lastReport=now
            for h in pairs(captured) do
                if not vise.native.handle_valid(h) or call("ENTITY::DOES_ENTITY_EXIST","h->b",h)==false then
                    captured[h]=nil
                end
            end
        end
    end
    local pin,prop,model,issued,paused,site
    local rangeToNet,netRoute
    local function distanceText(d)
        if not d then return "Map" end
        return d<1000 and string.format("%.0f m",d) or string.format("%.1f km",d/1000)
    end
    local function sonarFree()
        return not F.net or (site==F.net and rangeToNet~=nil and rangeToNet>reach)
    end
    local function clearNetRoute()
        local q=netRoute
        if not q then return end
        netRoute=nil
        local api=env.ui.map and env.ui.map.destination
        local ok,at=pcall(api and api.get)
        if ok and type(at)=="table" and type(at.x)=="number" and type(at.y)=="number"
            and (q.x-at.x)^2+(q.y-at.y)^2<.75^2 then pcall(api.clear) end
    end
    local function isBuoy(h)
        if not h or not model or not vise.native.handle_valid(h) then return false end
        local id=call("ENTITY::GET_ENTITY_MODEL","h->u64",h)
        return type(id)=="string" and id:upper()==model:upper()
    end
    local function release()
        if prop and isBuoy(prop) then
            call("OBJECT::DELETE_OBJECT","buf->",buffer.fromstring(prop))
        end
        prop,issued=nil,nil
    end
    function N.clear()
        rangeToNet=nil
        clearNetRoute()
        if started then
            env.log(string.format("Net scan summary: %d scans / %d eligible / %d query errors",scans,eligible,failures))
        end
        failures,started=0,nil
        scans,hits,models,eligible,lastReport=0,0,0,0,nil
        if pin then pcall(env.ui.remove_blip,pin) end
        pin,paused,site=nil,nil,nil
        release()
        N.nextAt=0
    end
    local function buoyModel()
        if model~=nil then return model end
        model=false
        for _,key in ipairs({"prop_am_buoy_dock_01a_norope","prop_am_fishing_buoys_01a","prop_am_buoy_hazard_01a"}) do
            local ok,id=pcall(vise.mm3_64,key)
            if ok and type(id)=="string" and call("STREAMING::IS_MODEL_VALID","u64->b",id)==true then
                model=id
                break
            end
        end
        return model
    end
    local function nearby(q)
        for _,mission in ipairs({true,false}) do
            local h=call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE","v3,f32,u64,u64,b->h",
                q.x,q.y,q.z,2.5,model,0,mission)
            if isBuoy(h) then return h end
        end
    end
    function N.tick(p,now,g)
        local q=F.net
        if not q then return end
        if site~=q then
            if site and (site.x~=q.x or site.y~=q.y or site.start~=q.start) then N.clear() end
            site=q
        end
        if not pin then
            local ok,id=pcall(env.ui.blip,{text="Fishing net",coords={x=q.x,y=q.y,z=q.z},scale=.85})
            if ok and type(id)=="number" and id>0 then pin=id end
        end
        local d=distance(p,q)
        rangeToNet=d
        if not d then return end
        if not winch and d<=reach and g and q.taken+#q.items<12 then
            N.nextAt=now+1
            sample(p,g,q,now)
        end
        if d>160 and not issued then
            if prop then release() end
            paused=nil
            return
        end
        if paused or (d>110 and not issued) or not buoyModel() then return end
        if prop and isBuoy(prop) then return end
        prop=nil
        local h=nearby(q)
        if issued then
            if h then
                prop,issued=h,nil
                call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY","h,b,b->",h,true,true)
                call("ENTITY::SET_ENTITY_COLLISION","h,b,b->",h,false,false)
                call("ENTITY::FREEZE_ENTITY_POSITION","h,b->",h,true)
                call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET","h,v3,b,b,b,f32->",h,q.x,q.y,q.z+.12,false,false,false,0.0)
            elseif now-issued>6 then
                -- Leave the blip usable. Never enqueue a wave of replacements.
                issued,paused=nil,true
                env.log("Net buoy unavailable. Map marker retained")
            else N.nextAt=now+.35 end
        elseif h then
            -- Never move or remove a pre-existing dock prop.
            paused=true
        elseif vise.story.is_mission_active()==false then
            local result=call("VISE::_CREATE_OBJECT","u64,v3,b->i32",model,q.x,q.y,q.z+.12,false)
            if type(result)=="number" and result>0 then issued=now;N.nextAt=now+.35
            else paused=true end
        end
    end
    function N.status(p)
        local q=F.net
        if not q then return "Net aboard" end
        local count=#q.items
        local d=distance(p,q)
        local range=distanceText(d)
        local state=q.taken>0 and "Left in net" or q.taken+count>=12 and "Full" or (d and d<=reach and "Fishing" or "Paused")
        return count.." fish / "..state.." / "..range
    end
    local function deploy(p,g)
        if F.net or not env.valid(p,g) then return "Check cooler and boat" end
        local q,reason=F.fleet.netStation(p)
        if not q then return reason end
        local t=env.clock()
        if not t then return "Check game clock" end
        for _,k in ipairs({"x","y","z"}) do q[k]=cm(q[k])/100 end
        q.start,q.taken,q.items=t,0,{}
        if not env.commit(p,g,nil,q,{}) then return "Save failed. Net aboard" end
        N.nextAt=0
        env.log(string.format("Set net %.2f %.2f %.2f at %.0f",q.x,q.y,q.z,t))
        return "Net set behind stern"
    end
    local function haul(p,g,q,pack,release)
        if not q or F.net~=q or not env.valid(p,g) then return "Reopen commercial fishing" end
        if issued then return "Buoy deploying. Try again" end
        local station,why=F.fleet.netStation(p,q)
        if not station then return why end
        local count=#q.items
        if count==0 and not pack then return "No fish yet" end
        if count>0 and pack then return "Fish ready. Haul the net" end
        local take=math.min(count,math.max(0,F.limit()-env.count()))
        if release then
            -- Require a deliberate release hold and a full pull on this same count.
            -- No payout and no changes to the cooler. Save before unpinning.
            if take~=0 or count==0 or count~=release then return "Catch changed. Check net" end
            if not env.commit(p,g,q,nil,{}) then return "Save failed. Net unchanged" end
            N.clear()
            env.log("Released "..count.." from full hold / net packed")
            return count.." released / Net packed"
        end
        if take==0 and count>0 then return "Hold full / "..count.." left in net" end
        local haul,nextNet={},nil
        for i=1,take do haul[i]=q.items[i] end
        if take<count then
            nextNet=remaining(q,take)
        end
        if not env.commit(p,g,q,nextNet,haul) then return "Save failed. Net unchanged" end
        env.log("Net hauled "..take.." fish, "..(count-take).." left")
        if not nextNet then N.clear() end
        if take==0 then return "Empty net packed" end
        return take.." fish / "..(nextNet and (count-take).." left in net" or "Net packed"),haul
    end
    -- This HUD has no menu and never takes control of the boat. Keep the
    -- expensive placement checks on the final pull, not on each frame.
    local okDraw,D=pcall(require,"ui_kit_draw")
    local okLook,L=pcall(require,"ui_kit_look")
    local gameDraw=okDraw and okLook and type(D)=="table" and type(L)=="table" and L.hints~=nil
    local white,ink={248,248,248,1},{8,9,12,1}
    -- Passive sounder. Sample only with the net packed. Never touch catch
    -- state, spawn fish, assign weights, or consume the gameplay RNG.
    local sonar={enabled=true,nextAt=0,history={},phase=0}
    -- sonarStation already sampled the still water surface. Query the
    -- collision floor just below it once per sweep, never from a draw callback.
    local function readDepth(q)
        local hit=buffer.create(16)
        if call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,u64->b",q.x,q.y,q.z-.05,hit,0)~=true then return end
        local bottom=buffer.readf32(hit,0)
        if type(bottom)~="number" then return end
        local meters=q.z-bottom
        if meters>=.10 and meters<=1000 then return meters end
    end
    local function quiet()
        sonar.meters=nil
        if sonar.h then
            sonar.h,sonar.history,sonar.last,sonar.strong=nil,{},nil,false
        end
    end
    local function sonarError(err)
        quiet()
        sonar.enabled=false
        env.log("Sonar offline "..tostring(err))
    end
    local function sound(p,g,now)
        sonar.nextAt=now+1.5
        local q,h=F.fleet.sonarStation(p,g,env.fishing(p))
        if not h then quiet();return end
        if h~=sonar.h or p~=sonar.p or g~=sonar.g or now-sonar.last>3 then quiet() end
        sonar.h,sonar.p,sonar.g,sonar.last=h,p,g,now
        local got,depthM=pcall(readDepth,q)
        sonar.meters=got and depthM or nil
        sonar.phase=(sonar.phase+1)%16
        local sweep={x=q.x,y=q.y,ids={},echoes={}}
        local out=buffer.create(16)
        for j=0,4 do
            if ping(q,sonar.phase,j,out)==true then
                local fish=buffer.readstring(out,0,16)
                if fish~=p and not captured[fish] and not sweep.ids[fish] then
                    local s,_,z=inspect(fish,q)
                    if s then
                        sweep.ids[fish]=true
                        sweep.echoes[#sweep.echoes+1]=z
                    end
                end
            end
        end
        local history=sonar.history
        local prev=history[#history]
        local count=#sweep.echoes
        local strong=false
        if prev and count>=3 and #prev.echoes>=3 and (prev.x-q.x)^2+(prev.y-q.y)^2<=144 then
            local distinct=count
            for fish in pairs(prev.ids) do
                if not sweep.ids[fish] then distinct=distinct+1 end
            end
            strong=distinct>=4
        end
        if strong and not sonar.strong then
            env.log(string.format("Sonar strong return %.1f %.1f / %d then %d",q.x,q.y,#prev.echoes,count))
        end
        sonar.passes=(sonar.passes or 0)+1
        sonar.peak=math.max(sonar.peak or 0,count)
        sonar.hot=(sonar.hot or 0)+(strong and 1 or 0)
        if sonar.passes==40 then
            env.log(string.format("Sonar / 40 sweeps / peak %d of 5 / %d strong",sonar.peak,sonar.hot))
            sonar.passes,sonar.peak,sonar.hot=0,0,0
        end
        sonar.strong=strong
        sweep.strong=strong
        history[#history+1]=sweep
        if #history>10 then table.remove(history,1) end
    end
    -- HUD coordinates are physical pixels. The chart shows the upper 15 m,
    -- newest sweep at right. No inferred seabed or simulated echoes.
    -- The HUD loader caches script-relative PNGs. Disable a failed texture
    -- for the session so an unavailable asset never interrupts the sounder.
    local images={frame="fishing_leonida/sonar_display.png",scan="fishing_leonida/sonar_scanning.png",school="fishing_leonida/sonar_school.png",
        cool="fishing_leonida/sonar_echo.png",hot="fishing_leonida/sonar_echo_hot.png",dial="fishing_leonida/fuel_dial.png",logo="fishing_leonida/sonar_logo.png",fish="fishing_leonida/sonar_fish.png"}
    local function sprite(key,x,y,w,h,r,g,b)
        local file=images[key]
        if not file then return false end
        local ok,result=pcall(vise.ui.draw_image,file,x,y,w,h,r,g,b,1)
        if ok and result~=false then return true end
        images[key]=nil
        env.log("HUD fallback for "..file)
        return false
    end
    -- All marks come from the ten observed sweeps, oldest at left.
    -- Keep the 0 and 15 m icons fully inside the calibrated plot.
    local function display(w,h)
        local width=math.floor(math.min(w*.215,math.max(204,h*256/1080)))
        return width,math.floor(width*184/256+.5)
    end
    local function classicChart()
        local w,h=vise.ui.viewport_size()
        if not w or not h or w<=0 or h<=0 then return end
        local width,height=display(w,h)
        local x,y=math.floor(w*.23),math.floor(h*.948)-height
        local r=width/256
        local function px(v) return math.floor(v*r+.5) end
        local rect,text=vise.ui.draw_rect,vise.ui.draw_text
        if not sprite("frame",x,y,width,height,1,1,1) then
            rect(x,y,width,height,.025,.075,.118,.96,px(9))
            rect(x+px(8),y+px(42),px(240),px(133),.01,.2,.4,1,px(4))
            for i=0,3 do
                local yy=y+px(53+i*37)
                rect(x+px(10),yy,px(204),1,.56,.85,1,.35,0)
                text(x+px(218),yy-8,tostring(5*i),.8,.95,1,1)
            end
        end
        if not sprite("logo",x+px(11),y+px(2),px(112),px(37),1,1,1) then
            text(x+px(10),y+px(11),"BASSHOLE",.40,.96,.89,1)
        end
        local metric=env.metric()
        local value=sonar.meters and string.format("%.1f",sonar.meters*(metric and 1 or 3.28084)) or "--"
        local footer=y+height+2
        rect(x,footer,width,24,.014,.072,.108,.96,4)
        text(x+9,footer+3,"DEPTH   "..value..(metric and " m" or " ft"),.40,.96,.89,1)
        local hot=sonar.strong
        if not sprite(hot and "school" or "scan",x+px(127),y+px(10),px(119),px(23),1,1,1) then
            text(x+px(125),y+px(12),hot and (width<248 and "SCHOOL" or "STRONG SCHOOL") or "SCANNING",1,hot and .72 or 1,.45,1)
        end
        local history=sonar.history
        local fw,fh=px(20),px(16)
        for i,v in ipairs(history) do
            local xx=x+px(10+(10-#history+i-1)*20.4)
            local kind=v.strong and "hot" or "cool"
            for _,z in ipairs(v.echoes) do
                local yy=y+px(45+7.4*z)
                if not sprite(kind,xx,yy,fw,fh,1,1,1) then
                    local red,green,blue=v.strong and 1 or .21,v.strong and .66 or .89,v.strong and .14 or .95
                    if not sprite("fish",xx,yy+px(2),fw,px(12),red,green,blue) then
                        rect(xx,yy+math.floor(fh/2)-2,fw-2,4,red,green,blue,1,2)
                    end
                end
            end
        end
    end
    -- Appearance is per installation, separate from story / fleet / net saves.
    local Looks={id=0,auto=false,key="fl_sonar_look_v1",
        names={"Classic","A   Offshore Performance","B   Night Charter","C   Vice Marine","D   Hybrid"}}
    do
        local ok,v=pcall(function() return vise.storage.get(Looks.key) end)
        if ok and type(v)=="string" then
            local id,mode=v:match("^([0-4]):([01])$")
            if id then Looks.id=tonumber(id);Looks.auto=mode=="1" end
        end
    end
    function Looks.label() return Looks.names[Looks.id+1] end
    function Looks.menu(stage,button,caption,back)
        local function page(focus,notice)
            local list={}
            local function save(id,auto,index)
                Looks.id,Looks.auto,Looks.failed=id,auto,nil
                local v=tostring(id)..(auto and ":1" or ":0")
                local ok,stored=pcall(function()
                    vise.storage.set(Looks.key,v)
                    return vise.storage.get(Looks.key)==v
                end)
                page(index,not (ok and stored) and "Session only / save failed" or nil)
            end
            for i,name in ipairs(Looks.names) do
                local idx=i
                button(list,name,function() save(idx-1,Looks.auto,idx) end,Looks.id==idx-1 and "Selected" or nil)
                if i>1 then list[#list].sonarDesign=i-2 end
                list[#list].focusSonar=i==focus
            end
            button(list,Looks.auto and "Auto range   /   On" or "Auto range   /   Off",function()
                save(Looks.id,not Looks.auto,6)
            end,Looks.auto and "Follows depth to 15 m" or "Fixed at 15 m")
            list[#list].focusSonar=focus==6
            if notice then caption(list,notice) end
            button(list,"Back",back)
            stage("Sonar appearance",list,back)
        end
        page(Looks.id+1)
    end
    function Looks.range()
        local d=sonar.meters
        if not Looks.auto or not d then return 15 end
        if d<=3 then return 3 elseif d<=5 then return 5 elseif d<=10 then return 10 end
        return 15
    end
    local function styledChart()
        local w,h=vise.ui.viewport_size()
        if not w or not h or w<=0 or h<=0 then return true end
        local width,height=display(w,h)
        local function px(v) return math.floor(v*width/256+.5) end
        local x=math.floor(w*.23)
        local y=math.min(math.floor(h*.948)-height,h-px(210))
        local id=Looks.id-1
        local overlay=id==1
        local classic=id<0
        local metric=env.metric()
        local unit=metric and "m" or "ft"
        local d=sonar.meters
        local value=d and string.format("%.1f",metric and d or d*3.28084) or "--"
        local range=Looks.range()
        local rect=vise.ui.draw_rect
        local missing=false
        local function art(name,left,top,wide,tall)
            local key="69_"..name
            if images[key]==nil then images[key]="fishing_leonida/model69/"..name..".png" end
            if not sprite(key,x+px(left),y+px(top),px(wide),px(tall),1,1,1) then
                images[key]=false
                missing=true
            end
        end
        if classic then
            if not sprite("frame",x,y,width,height,1,1,1) then return false end
            if not sprite("logo",x+px(11),y+px(2),px(112),px(37),1,1,1) then return false end
            if not sprite(sonar.strong and "school" or "scan",x+px(127),y+px(10),px(119),px(23),1,1,1) then return false end
            rect(x+px(7),y+px(41),px(242),px(135),.01,.2,.4,1,px(4))
            rect(x,y+height+2,width,24,.014,.072,.108,.96,4)
            vise.ui.draw_text(x+9,y+height+5,"DEPTH   "..value.." "..unit,.40,.96,.89,1)
        else
            art("face"..id,0,0,256,210)
        end
        local top=classic and 43 or 51
        local tall=overlay and 151 or classic and 130 or 118
        local function depth(z) return top+tall*(11+118*z/range)/140 end
        art("axis"..range..unit,classic and 4 or 0,top,classic and 242 or 252,tall)
        if Looks.auto and d and d<=range then
            rect(x+px(9),y+px(depth(d)),px(201),math.max(px(1.5),1),1,.72,.22,.8,0)
        end
        for i,v in ipairs(sonar.history) do
            local xx=x+px(10+(10-#sonar.history+i-1)*20.4)
            for _,z in ipairs(v.echoes) do
                if z>=0 and z<=range then
                    local yy=y+px(depth(z)-8)
                    if not sprite(v.strong and "hot" or "cool",xx,yy,px(20),px(16),1,1,1) then return false end
                end
            end
        end
        if not classic then
            art("trim"..id,0,0,256,210)
            local dx,dy=overlay and 6 or 0,overlay and -119 or 0
            local digit=math.min(12,54/(#value-(value:find(".",1,true) and .57 or 0)))
            local cursor=102+dx
            for j=#value,1,-1 do
                local c=value:sub(j,j)
                local len=c=="." and digit*.43 or digit
                cursor=cursor-len
                art(c=="." and "dot" or c=="-" and "dash" or "n"..c,cursor,178+dy,len,26)
            end
            art("unit"..unit,103+dx,185+dy,16,18)
            art("alert"..(sonar.strong and "1" or "0")..(overlay and "1" or "0"),
                overlay and 10 or 130,overlay and 175 or 179,119,25)
        end
        return not missing
    end
    local function chart()
        if (Looks.id>0 or Looks.auto) and not Looks.failed then
            local ok,shown=pcall(styledChart)
            if ok and shown then return end
            Looks.failed=true
            env.log("Model 69 unavailable, using Classic / "..tostring(shown))
        end
        classicChart()
    end

    -- One cached reading for the gauge and dock quote. Draw calls never
    -- invoke vehicle natives, and the gauge is independent of the net/sonar.
    local fuel,readAt,gasHold,gasReady=nil,0,nil,false
    local function netStrip()
        if not F.net or not fuel or not fuel.m or (fuel.m.key~="hemming" and fuel.m.key~="cretacean" and fuel.m.key~="fortune") then return end
        local w,h=vise.ui.viewport_size()
        if not w or not h or w<620 or h<400 then return end
        local side=math.floor(math.min(w*.18,math.max(136,h*.156)))
        local _,height=display(w,h)
        local x,y=math.floor(w*.23),math.floor(h*.948)-math.max(side,height)-30
        local count=#F.net.items
        local label="NET OUT   "..count.." FISH   /   "..distanceText(site==F.net and rangeToNet or nil)
        local tw=vise.ui.measure_text and vise.ui.measure_text(label)
        vise.ui.draw_rect(x,y,(tw or #label*9)+20,26,.018,.064,.098,.91,3)
        vise.ui.draw_rect(x,y,3,26,1,.69,.22,1,0)
        vise.ui.draw_text(x+10,y+4,label,1,.81,.45,1)
    end
    local function gauge()
        local w,h=vise.ui.viewport_size()
        if not w or not h or w<=0 or h<=0 then return end
        local side=math.floor(math.min(w*.18,math.max(136,h*.156)))
        local size=math.floor(math.min(w*.14,math.max(116,h*.125)))
        local x,y=math.floor(w*.23),math.floor(h*.948)-size
        if sonar.h and sonarFree() then x=x+display(w,h)+math.floor(size*.075) end
        local low=fuel.level<=.150001
        if size>=105 and vise.ui.draw_line and sprite("dial",x,y,size,size,1,1,1) then
            -- Scale spans +/-79 degrees around a pivot 55% down the face.
            local a=math.rad(158*fuel.level-79)
            local u,v=math.sin(a)*size,-math.cos(a)*size
            local cx,cy=x+size*.5,y+size*.55
            local line,box=vise.ui.draw_line,vise.ui.draw_rect
            line(cx,cy,cx+u*.3675,cy+v*.3675,.01,.025,.04,.94,size*.0325)
            line(cx,cy,cx+u*.3675,cy+v*.3675,1,.31,.18,1,size*.02)
            line(cx,cy,cx+u*.205,cy+v*.205,1,.455,.25,1,size*.0275)
            local r=size*.055
            box(cx-r,cy-r,2*r,2*r,.02,.04,.06,1,r)
            r=size*.045
            box(cx-r,cy-r,2*r,2*r,.67,.74,.77,1,r)
            r=size*.035
            box(cx-r,cy-r,2*r,2*r,.14,.21,.26,1,r)
            local label=fuel.pct.."%"
            local tw,th
            if vise.ui.measure_text then tw,th=vise.ui.measure_text(label) end
            vise.ui.draw_text(math.floor(cx-(tw or #label*9)/2+.5),math.floor(y+size*.775-(th or 17)/2+.5),
                label,low and 1 or .57,low and .50 or .93,low and .32 or .87,1)
            return
        end
        -- Older renderers and missing textures retain a usable numeric gauge.
        local width=side
        x,y=math.floor(w*.23),math.floor(h*.948)-26
        if sonar.h and sonarFree() then x=x+display(w,h)+8 end
        vise.ui.draw_rect(x,y,width,26,.018,.064,.098,.91,0)
        vise.ui.draw_text(x+6,y+4,"FUEL "..fuel.pct.."%",1,low and .48 or 1,low and .22 or 1,1)
        local span=width-96
        if span>5 then
            vise.ui.draw_rect(x+88,y+9,span,8,.15,.28,.32,1,0)
            if fuel.level>0 then
                vise.ui.draw_rect(x+88,y+9,math.max(1,span*fuel.level),8,low and 1 or .12,low and .43 or .83,low and .18 or .78,1,0)
            end
        end
    end
    local fallback
    local function draw(label,pad,fraction,notice)
        local H=L.hints
        local x,y=D.width()-math.max(H.right,62),math.min(H.cap_top,974)
        local d=H.button
        if not notice and pad then
            local cx,cy=x-d*.5,y+H.cap*.5
            D.shape("circle",cx-d*.5,cy-d*.5,d,d,ink)
            D.shape("circle",cx-d*.43,cy-d*.43,d*.86,d*.86,white)
            D.line(cx-d*.25,cy,cx+d*.22,cy,d*.08,ink)
            for _,sign in ipairs({-1,1}) do D.line(cx+d*.04,cy+sign*d*.19,cx+d*.24,cy,d*.08,ink) end
            x=x-d-H.word_gap
        end
        local size=D.cap_size(H.cap,"heavy")
        local opts={size=size,face="heavy",capline=true,tracking=H.tracking,align="right",color=ink}
        local o=H.outline
        D.text(label,x-o,y-o,opts);D.text(label,x+o,y-o,opts)
        D.text(label,x-o,y+o,opts);D.text(label,x+o,y+o,opts)
        opts.color=white;D.text(label,x,y,opts)
        if fraction>0 then
            local w=D.measure(label,size,"heavy",H.tracking)
            D.rect(x-w,y+H.cap+6,w,4,ink)
            D.rect(x-w,y+H.cap+6,w*fraction,4,white)
        end
    end
    -- Keep the net controls in the lower-right action stack. All distances
    -- use the same logical HUD units as the game's button hints.
    local track,plate={99,99,100,1},{30,30,40,.91}
    local completed
    local function ring(progress)
        local H=L.hints
        local right=D.width()-math.max(H.right,46)
        local r=math.max(17,math.min(22,H.button*.70))
        local x=right-r
        local bottom=math.min(1013,H.cap_top+H.cap*.5)
        local y=bottom-2.52*r
        local cap=H.cap
        local function disk(cy,radius,color)
            D.shape("circle",x-radius,cy-radius,radius*2,radius*2,color)
        end
        local function word(text,px,cy,height,alignment,outline)
            local opts={size=D.cap_size(height,"heavy"),face="heavy",capline=true,
                tracking=H.tracking,align=alignment,color=ink}
            local top=cy-height*.5
            if outline then
                local o=H.outline
                D.text(text,px-o,top-o,opts);D.text(text,px+o,top-o,opts)
                D.text(text,px-o,top+o,opts);D.text(text,px+o,top+o,opts)
                opts.color=white
            end
            D.text(text,px,top,opts)
        end
        local function button(cy,key,fill)
            disk(cy,r+1.6,ink)
            disk(cy,r,track)
            -- One white stroke growing clockwise from 12 o'clock. The
            -- nested discs cover the inside edge so the icon stays crisp.
            if fill==1 then disk(cy,r,white)
            elseif fill>0 then
                local radius=r*.886
                local sx,sy=x,cy-radius
                for i=1,math.ceil(fill*40) do
                    local theta=math.min(fill,i/40)*math.pi*2
                    local ex,ey=x+math.sin(theta)*radius,cy-math.cos(theta)*radius
                    D.line(sx,sy,ex,ey,r*.224,white)
                    sx,sy=ex,ey
                end
            end
            disk(cy,r*.764,ink)
            disk(cy,r*.63,white)
            if key=="X" then
                local a=r*.305
                D.line(x-a,cy-a,x+a,cy+a,r*.146,ink)
                D.line(x-a,cy+a,x+a,cy-a,r*.146,ink)
            elseif key=="O" then
                disk(cy,r*.427,ink);disk(cy,r*.288,white)
            else
                word(key,x,cy,r*.72,"center",false)
            end
        end
        local op=progress.offer
        local title=op.release and ("RELEASE "..op.release.." FISH") or
            (not op.q and "SET NET" or (op.count==0 and "PACK NET" or "HAUL NET"))
        local headY=y-3.48*r
        local box=4.36*r
        local height=cap*1.27
        D.rect(right-box,headY-r,box,2*r,plate)
        word(tostring(progress.percent).."%",right-box*.5,headY,height,"center",true)
        word(title,right-box-H.word_gap,headY,height,"right",true)
        local endX=x-r-H.word_gap*.80
        button(bottom,progress.keyboard and "C" or "O",0)
        word("CANCEL",endX,bottom,cap,"right",true)
        button(y,progress.keyboard and "G" or "X",progress.fill)
        word(progress.fill==1 and "DONE" or (progress.heavy and "TAP FASTER" or "TAP"),endX,y,cap,"right",true)
    end

    local function render(label,pad,fraction,notice,progress)
        local w,h=vise.ui.viewport_size()
        if type(w)=="number" and type(h)=="number" and w>0 and h>0 then D.set_screen(w,h) end
        D.begin_frame()
        local use=D.backend()=="game"
        local ok,why=true,nil
        if use and progress then ok,why=pcall(ring,progress)
        elseif use then ok,why=pcall(draw,label,pad,fraction,notice) end
        D.end_frame()
        if not ok then error(why) end
        return use
    end
    local function showRing(run)
        if gameDraw then
            local ok,drawn=pcall(render,"",false,0,false,run)
            if ok and drawn then fallback=nil;return end
            if not ok then gameDraw=false;env.log("Winch display fallback "..tostring(drawn)) end
        end
        fallback=run.text.."   "..run.percent.."%"
    end

    local function showHint(label,fraction,notice)
        local pad=vise.input.pad_connected()
        local text=string.upper(label)
        if not notice then text="HOLD TO "..text..(pad and "" or "  [J]") end
        if gameDraw then
            local ok,drawn=pcall(render,text,pad,fraction,notice)
            if ok and drawn then fallback=nil;return end
            if not ok then gameDraw=false;env.log("Net HUD fallback "..tostring(drawn)) end
        end
        fallback=text..((pad and not notice) and "  [D-PAD RIGHT]" or "")
    end
    if vise.ui and vise.ui.on_hud then
        vise.ui.on_hud(function()
            if sonar.h and sonarFree() then
                local ok,err=pcall(chart)
                if not ok then sonarError(err) end
            end
            if fuel then pcall(gauge);if F.net then pcall(netStrip) end end
            if not fallback then return end
            local w,h=vise.ui.viewport_size()
            if not w or not h then return end
            local width=vise.ui.measure_text and vise.ui.measure_text(fallback) or #fallback*9
            local x,y=math.max(6,w-.06*h-width),h*.91
            vise.ui.draw_text(x-1,y-1,fallback,0,0,0,1)
            vise.ui.draw_text(x+1,y+1,fallback,0,0,0,1)
            vise.ui.draw_text(x,y,fallback,1,1,1,1)
        end)
    end
    local offer,hold,armed,receipt,notice
    local nextProbe,untilAt=0,0
    local pilotReady=false
    function N.hide()
        completed=nil
        winch=nil
        if F.fleet then F.fleet.cancelPilot("HUD hidden") end
        pilotReady=false
        quiet()
        fuel,gasHold,gasReady=nil,nil,false
        fallback,offer,hold,armed,notice=nil,nil,nil,false,nil
        nextProbe,untilAt=0,0
    end
    function N.reset()
        jumpTail=nil
        captured={}
        readAt=0
        sonar.nextAt=0
        sonar.passes,sonar.peak,sonar.hot=0,0,0
        N.hide()
        receipt=nil
        N.clear()
    end
    local function choice(p,g)
        local q=F.net
        if F.tier<1 then return end
        local point,_,h=F.fleet.netStation(p,q,true)
        if not point or not h or env.rod(p) then return end
        local t=env.clock()
        if not t then return end
        local count=q and #q.items or 0
        local label=not q and "Deploy fishing net" or (count==0 and "Pack empty net" or "Haul fishing net")
        local release=count>0 and env.count()>=F.limit() and count or nil
        if release then label="Release "..count.." fish and pack net" end
        return {p=p,g=g,h=h,q=q,label=label,count=count,release=release}
    end
    local function sameOffer(a,b)
        return a and b and a.p==b.p and a.g==b.g and a.h==b.h and a.q==b.q and a.label==b.label and a.count==b.count
    end
    local inputs={}
    for _,name in ipairs({"INPUT_JUMP","INPUT_SPRINT","INPUT_MELEE_ATTACK","INPUT_MELEE_ATTACK_LIGHT",
        "INPUT_MELEE_ATTACK_HEAVY","INPUT_MELEE_GRAPPLE","INPUT_RELOAD","INPUT_FRONTEND_CANCEL"}) do
        local ok,id=pcall(vise.joaat,name)
        if ok and type(id)=="number" then
            inputs[#inputs+1]=id
            if name=="INPUT_JUMP" then jumpAction=id end
        end
    end
    local function cross()
        return vise.input.pad_is_down("CROSS")
            or (vise.input.pad_just_pressed and vise.input.pad_just_pressed("CROSS"))
    end
    -- Only jump stays masked after the winch closes. A held X cannot
    -- time out, and another tap during the release interval restarts it.
    local function finishInput(p,g,now)
        local tail=jumpTail
        if not tail then return end
        if tail.p~=p or tail.g~=g or not vise.input.pad_connected()
            or (tail.released and now-tail.released>=.5) then
            jumpTail=nil
            return
        end
        if cross() then tail.released=nil
        elseif not tail.released then tail.released=now end
        call("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,jumpAction,true)
    end
    local function mask()
        for _,id in ipairs(inputs) do call("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,id,true) end
    end
    -- Match phone_comms' short, self-expiring pad shake. Do not stop
    -- other game effects or keep a motor running between winch strokes.
    local function tug(run,effort,slack,now)
        if run.keyboard or run.noShake or now<(run.nextShake or 0) then return end
        local tension=math.min(1,.30*run.load+.70*effort+math.min(.16,slack*1.5))
        local ms=math.floor(55+70*tension)
        local strength=math.floor(60+140*tension)
        run.nextShake=now+ms*.001+.025
        local ok,result,err=pcall(vise.native.call,"PAD::SET_CONTROL_SHAKE","i32,i32,i32->",0,ms,strength)
        if not ok or result==false or err then
            run.noShake=true
            env.log("Winch rumble unavailable")
        end
    end
    local function pull(p,g,now)
        local run=winch
        if not run then return end
        local expected=run.offer
        mask()
        if expected.p~=p or expected.g~=g or expected.q~=F.net or now-run.last>9 or now<run.start
            or vise.input.pad_is_down("CIRCLE") or vise.input.is_down("C") then
            N.hide();return
        end

        local padTap=cross()
        if padTap and jumpAction then
            if not jumpTail then jumpTail={p=p,g=g} end
            jumpTail.released=nil
        elseif jumpTail and not jumpTail.released then jumpTail.released=now end
        local pressed=padTap or vise.input.is_down("G") or (vise.input.just_pressed and vise.input.just_pressed("G"))
        local fresh=pressed and run.ready
        run.ready=not pressed
        if fresh or now>=run.probe then
            run.probe=now+.2
            if not sameOffer(expected,choice(p,g)) then N.hide();return end
        end
        -- Peak progress sets the line tension. A pause loses up to 22
        -- points but never resets the pull. Integrate in seconds, including
        -- only the part of this frame after the ratchet's 45 ms grace.
        local effort=run.best*run.best
        local loss=.070+.030*run.load+(.246+.028*run.load)*effort
        local slip=math.max(0,now-math.max(run.update or run.start,run.last+.045))
        run.update=now
        run.fill=math.max(0,run.best-.22,run.fill-slip*loss)
        if fresh then
            run.keyboard=not padTap or not vise.input.pad_connected()
            tug(run,effort,run.best-run.fill,now)
            run.fill=math.min(1,run.fill+.111-.008*run.load-.014*effort)
            run.best=math.max(run.best,run.fill)
            run.last=now
        end
        if run.fill<1 then
            run.percent=math.floor(run.fill*100)
            run.heavy=run.best>=.55
            run.text=(run.keyboard and "TAP G" or "TAP X")..(run.heavy and " FASTER" or " STEADILY")
                ..(run.keyboard and "   /   C CANCEL" or "   /   O CANCEL")
            showRing(run)
            return
        end
        N.hide()
        if not sameOffer(expected,choice(p,g)) then return end
        local result,fish
        if not expected.q then result=deploy(p,g)
        else result,fish=haul(p,g,expected.q,expected.count==0,expected.release) end
        if fish then
            receipt=fish
            local value=0
            for _,f in ipairs(fish) do value=value+env.price(f) end
            result=result.." / Market $"..value
        end
        notice,untilAt=result,now+2.5
        if F.net~=expected.q then
            run.fill,run.percent,run.text=1,100,"DONE"
            completed={run=run,untilAt=now+.24}
            showRing(run)
        else showHint(notice,0,true) end
    end


    function N.onboard(p,g,now)
        if jumpTail and not winch then finishInput(p,g,now) end
        fallback=nil
        -- A distant net is dormant. Reuse its last range check and switch
        -- the five fish queries back to the boat until we return.
        if not sonarFree() or not sonar.enabled then quiet() end
        local due=sonar.enabled and sonarFree() and now>=sonar.nextAt
        -- Catch a short Right press even when it lands between polls.
        -- Net holds below keep reading continuous button state.
        local right=vise.input.pad_is_down("DPAD_RIGHT")
        if not right and vise.input.pad_just_pressed then
            right=vise.input.pad_just_pressed("DPAD_RIGHT")==true
        end
        if not right then pilotReady=true end
        local fresh=right and pilotReady
        if fresh then
            pilotReady=false
            if fuel and fuel.m and (fuel.m.key=="hemming" or fuel.m.key=="cretacean" or fuel.m.key=="fortune") then
                env.log("Helm Right / "..(offer and "net prompt" or notice and now<untilAt and "notice" or F.fleet.pilot and "pilot pending or active" or "first tap"))
            end
        end
        local pilotProbe=F.fleet.pilot or (fresh and (not notice or now>=untilAt))
        if fresh and offer then nextProbe=now end
        if not winch and not pilotProbe and not due and not offer and not notice and not (fuel and fuel.hub) and now<nextProbe and now<readAt then return end
        if env.occupied(p) then
            if fresh and fuel then env.log("Helm Right / busy or menu open") end
            N.hide()
            nextProbe=now+.3
            sonar.nextAt=math.max(sonar.nextAt,nextProbe)
            readAt=math.max(readAt,nextProbe)
            return
        end
        if now>=readAt then
            readAt=now+1.5
            local ok,data=pcall(F.fleet.fuelQuote,p)
            fuel=ok and data or nil
            if fuel then pcall(F.fleet.pilotReading,fuel.h,fuel.m,now) end
        end
        if due then
            local ok,err=pcall(sound,p,g,now)
            if not ok then sonarError(err) end
        end
        if winch then pull(p,g,now);return end
        if completed then
            if now<completed.untilAt and completed.run.offer.p==p and completed.run.offer.g==g then
                showRing(completed.run);return
            end
            completed=nil
        end
        if notice and now<untilAt then showHint(notice,0,true);return end
        notice=nil
        if now>=nextProbe or (offer and (offer.p~=p or offer.g~=g or offer.q~=F.net)) then
            local nextOffer
            if not (F.fleet.pilot and F.fleet.pilot.engaged) then nextOffer=choice(p,g) end
            if not sameOffer(offer,nextOffer) then hold,armed=nil,false end
            offer=nextOffer
            nextProbe=now+(offer and .35 or .55)
        end
        if pilotProbe and not offer then
            local ok,line=pcall(F.fleet.steer,p,g,now,right)
            if not ok then
                F.fleet.cancelPilot("input error")
                env.log("Pilot unavailable "..tostring(line))
                line="Autopilot unavailable"
            end
            if line then
                if not F.fleet.pilot then notice,untilAt=line,now+1.5 end
                showHint(line,0,true)
                return
            end
        elseif offer then
            F.fleet.cancelPilot("net station")
            if right then pilotReady=false end
        end
        -- Square may already be held during a dock manoeuvre. Require a
        -- fresh press on a visible quote. A live net prompt has priority.
        if not offer and fuel and fuel.hub and fuel.cost then
            local down=vise.input.pad_is_down("SQUARE") or vise.input.is_down("J")
            if not down then gasReady=true;gasHold=nil
            elseif gasReady and not gasHold then gasHold={at=now,q=fuel}
            elseif gasHold and (gasHold.q.h~=fuel.h or gasHold.q.cost~=fuel.cost or gasHold.q.hub~=fuel.hub) then
                gasReady=false;gasHold=nil
            end
            if gasHold and now-gasHold.at>=1.1 then
                local expected=gasHold.q
                N.hide()
                notice,untilAt=F.fleet.refuel(p,g,expected),now+2.5
                readAt=0
                showHint(notice,0,true)
            else
                local key=vise.input.pad_connected() and "SQUARE" or "J"
                showHint("Hold "..key.." to refuel   $"..fuel.cost,gasHold and (now-gasHold.at)/1.1 or 0,true)
            end
            return
        end
        gasHold,gasReady=nil,false
        if not offer then return end
        local down=vise.input.pad_is_down("DPAD_RIGHT") and "pad" or (vise.input.is_down("J") and "key" or nil)
        if not down then armed=true;hold=nil
        elseif armed and not hold then hold={at=now,button=down}
        elseif hold and hold.button~=down then hold=nil;armed=false end
        local fraction=hold and math.min(1,(now-hold.at)/(offer.release and 1.5 or .65)) or 0
        if fraction<1 then
            if hold and hold.button=="pad" and jumpAction then
                call("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,jumpAction,true)
            end
            local suffix=not offer.release and offer.count>0 and (" ("..offer.count..")") or ""
            showHint(offer.label..suffix,fraction,false)
            return
        end
        if not sameOffer(offer,choice(p,g)) then N.hide();return end
        winch={offer=offer,start=now,last=now,probe=now+.2,fill=0,best=0,
            load=offer.count>0 and (.4+.6*math.min(1,offer.count/12)) or 0,keyboard=hold.button=="key",ready=false}
        hold,armed=nil,false
        pull(p,g,now)
    end
    function N.page(p,g,stage,button,caption,home)
        local function show(result,receipt)
            local rows={}
            local q=F.net
            if result then caption(rows,result) end
            if receipt then
                local grams,value,groups,order=0,0,{},{}
                for _,f in ipairs(receipt) do
                    local price=env.price(f)
                    grams,value=grams+f.grams,value+price
                    local entry=groups[f.key]
                    if not entry then
                        entry={key=f.key,name=env.name(f),count=0,weight=0,value=0}
                        groups[f.key]=entry
                        order[#order+1]=entry
                    end
                    entry.count=entry.count+1
                    entry.weight,entry.value=entry.weight+f.grams,entry.value+price
                end
                local function back() show(result,receipt) end
                local function showHaul()
                    local list={}
                    for _,item in ipairs(order) do
                        local function itemPage()
                            local detail={}
                            caption(detail,item.count.." x "..item.name)
                            detail[1].species=item.key
                            caption(detail,"Combined weight   "..env.weight(item.weight))
                            caption(detail,"Market value   $"..item.value)
                            button(detail,"Back",showHaul)
                            stage("Haul breakdown",detail,showHaul)
                        end
                        button(list,item.count.." x "..item.name,itemPage,env.weight(item.weight).." / $"..item.value)
                        list[#list].species=item.key
                    end
                    button(list,"Back",back)
                    stage("Haul / $"..value.." market",list,back)
                end
                button(rows,"View haul",showHaul,env.weight(grams).." / Market $"..value)
            end
            if F.tier<1 then
                caption(rows,"Nets require a fish cooler")
            elseif not q then
                local _,why=F.fleet.netStation(p,nil,true)
                local _,h,reason=F.fleet.sonarStation(p,g,env.fishing(p))
                if env.rod(p) then why="Stow fishing rod" end
                caption(rows,"Net / "..(why or "Ready on board"))
                caption(rows,"Sonar / "..(not sonar.enabled and "Off" or reason or (h and (env.fishing(p) and "Ready for rod" or "Ready at helm") or "Check water")))
                env.log("Commercial check: "..rows[#rows-1].label.." / "..rows[#rows].label)
                caption(rows,"15 m radius / 12 fish max")
                caption(rows,"Stay within 120 m")
                caption(rows,"Hold Right at aft winch")
            else
                caption(rows,N.status(p))
                rows[#rows].netStatus=true
                local _,why=F.fleet.netStation(p,q,true)
                if env.rod(p) then why="Stow fishing rod" end
                local d=distance(p,q)
                local available=d and d>reach
                local status="Paused near net"
                if not sonar.enabled then status="Off"
                elseif available then
                    local _,h,reason=F.fleet.sonarStation(p,g,env.fishing(p))
                    status=reason or (h and "Ready" or "Check water")
                end
                if not why and #q.items>0 and env.count()>=F.limit() then why="Full / Winch to release" end
                caption(rows,why or (#q.items>0 and "Ready to haul" or "Ready to pack"))
                caption(rows,"Sonar / "..status)
                env.log("Commercial check: "..N.status(p).." / "..(why or "At buoy").." / sonar "..status)
                if available then
                    -- A far-away set is paused. Returning gear never adds to the livewell.
                    local count=#q.items
                    local function ready()
                        if not env.valid(p,g) or F.net~=q or #q.items~=count then
                            return "Net changed. Check status"
                        end
                        if issued or winch or F.trading or F.blocked then return "Busy. Try again" end
                        local range=distance(p,q)
                        if not range or not (range>reach and range<math.huge) then return "Check range to buoy" end
                    end
                    button(rows,"Recover distant net",function()
                        local reason=ready()
                        if reason then return show(reason,receipt) end
                        local confirm={}
                        local function back() show(nil,receipt) end
                        caption(confirm,count==0 and "The net is empty" or ("Release "..count.." fish in net?"))
                        if count>0 then caption(confirm,"No payout. Haul to keep fish") end
                        caption(confirm,"Stored catch stays yours")
                        button(confirm,"Keep net deployed",back)
                        button(confirm,count==0 and "Recover empty net" or ("Release "..count.." and recover"),function()
                            local whyNow=ready()
                            if whyNow then return show(whyNow,receipt) end
                            if not env.commit(p,g,q,nil,{}) then return show("Save failed. Net unchanged",receipt) end
                            N.clear()
                            env.log(string.format("Recovered distant net at %.1f, %.1f / %d released",q.x,q.y,count))
                            show(count==0 and "Net aboard" or ("Net aboard / "..count.." released"),receipt)
                        end)
                        stage("Recover net?",confirm,back)
                    end,count==0 and "Empty net" or ("Releases "..count.." fish"))
                end
                button(rows,"Locate fishing net",function()
                    local active=F.net
                    if not active or not env.valid(p,g) or q.x~=active.x or q.y~=active.y or q.start~=active.start then
                        return show("Net changed. Check status",receipt)
                    end
                    local api=env.ui.map and env.ui.map.destination
                    local ok,done=pcall(api and api.set_coords,{x=q.x,y=q.y,z=q.z})
                    if ok and done then netRoute={x=q.x,y=q.y} end
                    show(ok and done and "Buoy GPS set" or "Use Fishing net on map",receipt)
                end,"Set GPS to buoy")
                caption(rows,"Hemming 22 / Fortune 35 / Cretacean 45 m")
            end
            local at,reason=F.fleet.winchPoint(p)
            if at then
                env.log(string.format("Winch preview %s / %.3f,%.3f,%.3f / %s",at.m.key,at.x,at.y,at.z,tostring(reason)))
            elseif reason then
                env.log("Winch unavailable / "..reason)
            end
            local name,size,point=F.fleet.deckInfo(p,at)
            if name then
                caption(rows,name.." / "..size)
                caption(rows,"Winch / "..point)
            end
            if at then
                button(rows,"Set winch here",function()
                    show(F.fleet.setWinch(p,g,at,false),receipt)
                end,"Save for "..at.m.name)
                button(rows,"Reset winch position",function()
                    show(F.fleet.setWinch(p,g,at,true),receipt)
                end)
            end
            if not at and reason then caption(rows,"Winch / "..reason) end
            local owns=F.fleet.finder(g)
            if owns==false then
                button(rows,"Portable fish finder",function()
                    local price=F.fleet.finderPrice
                    local detail={}
                    caption(detail,"One purchase for all boats")
                    caption(detail,"Use on borrowed boats too")
                    caption(detail,"Included on all net boats")
                    button(detail,"Buy finder   $"..price,function()
                        local ok,msg=F.fleet.buyFinder(p,g)
                        if ok then sonar.enabled=true;sonar.nextAt=0 end
                        show(msg,receipt)
                    end)
                    local function back() show(nil,receipt) end
                    button(detail,"Back",back)
                    stage("Portable finder",detail,back)
                end,"$"..F.fleet.finderPrice.." / All boats")
            elseif owns then caption(rows,"Portable finder / Owned")
            else caption(rows,"Check finder save") end
            do
                button(rows,sonar.enabled and "Sonar   /   On" or "Sonar   /   Off",function()
                    sonar.enabled=not sonar.enabled
                    sonar.nextAt=0
                    quiet()
                    show(result,receipt)
                end,"Slow cruise outside net area")
            end
            button(rows,"Sonar appearance",function()
                Looks.menu(stage,button,caption,function() show(nil,receipt) end)
            end,Looks.label())
            button(rows,"Back",home)
            stage("Commercial fishing",rows,home)
        end
        show(nil,receipt)
    end
    return N
end
