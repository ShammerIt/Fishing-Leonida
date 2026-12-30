-- One optional customer at a time. The counter remains usable when a
-- model, a safe pedestrian position or an entity prompt is unavailable.
return function(npc,ui,read,coords,log)
    local R={}
    local item
    local models={Dale="a_m_y_beach_01",Marisol="a_f_y_beach_01",Wade="a_m_m_business_01",
        Bev="a_f_y_beach_01",Ray="a_m_y_skater_01",Lenny="a_m_y_beach_01"}
    local zero=string.rep(string.char(0),16)
    local function near(p,s,r)
        if not p or not s then return false end
        local x,y,z=coords(p)
        return x and (x-s.x)^2+(y-s.y)^2+(z-s.z)^2<=r*r
    end
    local function live(t)
        return t.h and read("ENTITY::DOES_ENTITY_EXIST","h->b",t.h)==true
            and read("ENTITY::IS_ENTITY_DEAD","h->b",t.h)==false and near(t.h,t.s,4)
    end
    local function clear(t)
        if t.prompt then pcall(t.prompt.remove,t.prompt);t.prompt=nil end
        if t.cast then
            if t.h and live(t) then pcall(npc.set_ambient_wander,t.h,{keep_blocking=false}) end
            pcall(t.cast.release_all,t.cast)
            t.cast=nil
        end
        t.h=nil
    end
    function R.stop()
        local t=item
        item=nil
        if t then clear(t) end
    end
    local inner={{1.9,0},{-1.9,0},{0,1.9},{0,-1.9},{1.5,1.5},{-1.5,-1.5}}
    local outer={{2.8,0},{-2.8,0},{0,2.8},{0,-2.8},{2,-2},{-2,2}}
    local function spot(s,attempt)
        for _,off in ipairs(attempt==2 and outer or inner) do
            local x,y=s.x+off[1],s.y+off[2]
            local buf=buffer.create(32)
            if read("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,u64->b",x,y,s.z+1.6,buf,0)==true then
                local z=buffer.readf32(buf,0)
                if math.abs(z-s.z)<1.65 and
                    read("MISC::IS_POSITION_OCCUPIED","v3,f32,b,b,b,b,b,h,b->b",x,y,z+.9,.75,
                        false,true,true,true,false,zero,false)==false then
                    local water=buffer.create(16)
                    local wet=read("WATER::GET_WATER_HEIGHT_NO_WAVES","v3,buf->b",x,y,z+2,water)
                    if wet==false or (wet==true and buffer.readf32(water,0)<z-.1) then
                        return x,y,z
                    end
                end
            end
        end
    end
    local function candidates(x,y,z,r)
        local b=buffer.create(16)
        if read("PED::GET_CLOSEST_PED","v3,f32,b,b,buf,b,b,b,b->b",x,y,z,r,true,true,b,false,false,false,false)==true then
            return {buffer.readstring(b,0,16)}
        end
        return {}
    end
    function R.attending(order)
        return item and item.order==order and item.prompt and live(item)
    end
    function R.near(order,p)
        if not R.attending(order) then return false end
        local x,y,z=coords(item.h)
        return x and near(p,{x=x,y=y,z=z},2.8)
    end
    function R.tick(dt,p,order,s,action)
        if item and (item.order~=order or item.s~=s or item.owner~=p or not near(p,s,55)) then R.stop() end
        if not order or not p or not s then return end
        if not item then
            if not near(p,s,35) then return end
            item={order=order,s=s,owner=p,attempts=0,wait=0}
        end
        if not item.started and item.attempts<3 then
            local t=item
            t.wait=math.max(0,t.wait-dt)
            if t.wait>0 or not near(p,s,({35,18,9})[t.attempts+1]) then return end
            if ui.is_menu_open and ui.is_menu_open() then return end
            t.attempts=t.attempts+1
            local x,y,z=spot(s,t.attempts)
            if not x then
                t.wait=3*t.attempts
                log("Meeting point blocked ("..t.attempts.."/3). Counter available")
                return
            end
            t.started=true
            t.cast=npc.Director.new({default_cleanup_mode="release"})
            t.cast:spawn_async({model=models[order.spec.customer] or "a_m_y_skater_01",
                x=x,y=y,z=z,snap_ground=false,search_radius=1.45,timeout_ms=5000,
                heading=math.atan2(x-s.x,s.y-y),block_non_temp_events=true,mission_entity=true,
                behavior="none",async_candidates=candidates},function(h,why)
                if item~=t then return end
                if not h or h==p then t.failed=true;log("Customer unavailable "..tostring(why));return end
                t.h=h
                if not live(t) then t.failed=true;return end
                local ok,prompt=pcall(ui.prompt_on,h,"Deliver fish to "..order.spec.customer,{x=0,y=0,z=.9},function()
                    if item==t and R.near(order,p) then action(order) end
                end)
                if ok and prompt then t.prompt=prompt;log("Customer ready "..order.spec.customer)
                else t.failed=true;log("Customer prompt unavailable") end
            end)
        end
        local t=item
        if t and t.cast then
            t.cast:tick(dt)
            if t.failed or (t.h and not live(t)) or (t.prompt and not t.prompt:exists()) then clear(t) end
        end
    end
    return R
end
