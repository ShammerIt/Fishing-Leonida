-- One snapshot per cooler visit. Selection is by fish identity, never row index.
return function(F)
    local C={}
    local cells={barracuda=0,mahi=1,snapper_r=2,grouper_b=3,snapper_y=4,snook=5,tarpon=6,bluefin=7,yellowfin=8,mackerel=9,sword=10,sailfish=11,bass_lm=12,koi=13,catfish=14,chubsucker=15,bluegill=16,bass_st=17,gar=18,franken=19,pickerel=20,sunfish=21,eel=22,sweet=23,blacktip=24,bullshark=25,tiger=26,hammer=27,nurse=28,eagleray=29,stingray=30,moray_g=31,moray_s=32,cobia=33,amberjack=34,drum=35,damsel=36,parrot=37,lionfish=38,goliath=39,grouper_t=40,bass_sr=41,grunt=42,spade=43,hogfish=44,herring=45,permit=46,porgy=47,salt=48}
    function C.portrait(key)
        local slot=cells[key]
        if not slot then return end
        if slot==48 then return 4,{0,0,1,1} end
        local x,y=slot%3/3,math.floor(slot%12/3)/4
        return math.floor(slot/12),{x+.0015,y+.003,x+1/3-.0015,y+.247}
    end

    function C.visit(stock,name,price)
        local v={stock=stock,jobs=F.jobs,groups={},all={},marks={},count=0,value=0}
        local held=F.allocate(stock)
        local index={}
        for i,f in ipairs(stock) do
            local group=index[f.key]
            if not group then
                group={key=f.key,name=name(f),items={},free={},value=0,grams=0,reserved=0}
                index[f.key]=group
                v.groups[#v.groups+1]=group
            end
            local q={fish=f,group=group,index=i,held=held[f],cooked=f.cooked,grams=f.grams,
                price=f.cooked and 0 or price(f),free=not f.cooked and not held[f]}
            v.all[i]=q
            group.value=group.value+q.price
            group.grams=group.grams+q.grams
            group.items[#group.items+1]=q
            if q.held then group.reserved=group.reserved+1 end
            if q.free then group.free[#group.free+1]=q end
        end
        local function smaller(a,b)
            if a.grams~=b.grams then return a.grams<b.grams end
            return a.index<b.index
        end
        for _,g in ipairs(v.groups) do
            table.sort(g.items,smaller)
            table.sort(g.free,smaller)
        end
        function v.sort(mode)
            table.sort(v.groups,function(a,b)
                if mode==2 and #a.items~=#b.items then return #a.items>#b.items end
                if mode==3 and a.value~=b.value then return a.value>b.value end
                if mode==4 and a.grams~=b.grams then return a.grams>b.grams end
                return a.name<b.name
            end)
        end
        v.sort(1)
        function v.mark(q,on)
            if not q.free or (v.marks[q] or false)==on then return end
            v.marks[q]=on or nil
            local delta=on and 1 or -1
            v.count=v.count+delta
            v.value=v.value+delta*q.price
        end
        function v.current(list)
            if list~=stock or F.jobs~=v.jobs or #list~=#v.all then return false end
            for i,q in ipairs(v.all) do
                local f=list[i]
                if f~=q.fish or f.grams~=q.grams or f.key~=q.group.key or f.cooked~=q.cooked then return false end
            end
            return true
        end
        function v.remaining(list)
            if not v.current(list) or v.count<1 then return end
            local reserved=F.allocate(list)
            local keep={}
            for _,q in ipairs(v.all) do
                if not v.marks[q] then keep[#keep+1]=q.fish
                elseif not q.free or q.fish.cooked or reserved[q.fish] then return end
            end
            if #keep+v.count==#list then return keep end
        end
        return v
    end

    function C.open(ui)
        local v=C.visit(ui.stock(),ui.name,ui.price)
        local stage,button,note=ui.stage,ui.button,ui.note
        local sort,mode=1,false
        local sorts={"Species A-Z","Most caught","Market value","Total weight"}
        local groups,items,review
        local function portrait(rows,key) rows[#rows].species=key end
        local function page(title,rows,parent,focus)
            stage(title,rows,parent)
            if focus then ui.focus(focus) end
        end
        local function summary(g)
            return #g.items.." fish   /   "..ui.weight(g.grams).."   /   $"..g.value
        end
        local function nav(rows,offset,total,go)
            if offset+6<=total then button(rows,"Next page",function() go(offset+6) end) end
            if offset>1 then button(rows,"Previous page",function() go(offset-6) end) end
        end
        local function clear()
            for _,q in ipairs(v.all) do v.mark(q,false) end
        end
        local function selection(rows,back)
            if mode and v.count>0 then
                button(rows,"Review release   /   "..v.count,function() review(back,1) end,
                    "$"..v.value.." market value   /   No payout")
            end
        end
        review=function(back,offset)
            local rows,summaryRows={},{}
            for _,g in ipairs(v.groups) do
                local n,value,grams=0,0,0
                for _,q in ipairs(g.free) do
                    if v.marks[q] then n=n+1;value=value+q.price;grams=grams+q.grams end
                end
                if n>0 then summaryRows[#summaryRows+1]={g=g,n=n,value=value,grams=grams} end
            end
            local function go(i) review(back,i) end
            local function again() go(offset) end
            for i=offset,math.min(#summaryRows,offset+3) do
                local q=summaryRows[i]
                note(rows,q.n.." x "..q.g.name,ui.weight(q.grams).."   /   $"..q.value)
            end
            if offset+4<=#summaryRows then button(rows,"Next page",function() go(offset+4) end)
            else
                button(rows,"Release "..v.count.." fish...",function()
                    local confirm={}
                    note(confirm,"Release "..v.count.." fish?","$"..v.value.." value   /   No payout")
                    note(confirm,"This cannot be undone.")
                    button(confirm,"Keep fish",again)
                    button(confirm,"Confirm release",function()
                        local ok,why=ui.release(v)
                        if ok then ui.restart(v.count.." released") else ui.restart(why) end
                    end)
                    stage("Confirm release",confirm,again)
                end)
            end
            if offset>1 then button(rows,"Previous page",function() go(offset-4) end) end
            button(rows,"Edit selection",back)
            stage("Review   /   "..v.count.." fish   /   $"..v.value,rows,back)
        end
        items=function(g,start,back,focus)
            local rows={}
            local function go(i) items(g,i,back) end
            local function again() go(start) end
            for i=start,math.min(start+5,#g.items) do
                local q=g.items[i]
                local row=#rows+1
                local function stay() items(g,start,back,row) end
                local label=(v.marks[q] and "[x] " or (mode and q.free and "[ ] " or ""))..ui.weight(q.grams)
                local status=q.cooked and "Cooked" or (q.held and "Reserved for "..q.held.customer or "Fresh")
                button(rows,label,function()
                    if mode and q.free then v.mark(q,not v.marks[q]);stay();return end
                    local detail={}
                    note(detail,g.name,ui.weight(q.grams))
                    portrait(detail,g.key)
                    note(detail,status)
                    if not q.cooked then note(detail,"Market value   $"..q.price) end
                    if q.free then
                        button(detail,"Select for release",function() mode=true;v.mark(q,true);stay() end)
                    end
                    button(detail,"Back",stay)
                    stage("Catch details",detail,stay)
                end,status..(q.cooked and "" or "   /   $"..q.price))
                portrait(rows,g.key)
            end
            selection(rows,again)
            if #g.free>0 then
                local marked=0
                for _,q in ipairs(g.free) do if v.marks[q] then marked=marked+1 end end
                local on=marked<#g.free
                button(rows,on and ("Select all available   /   "..#g.free) or "Clear this species",function()
                    mode=true
                    for _,q in ipairs(g.free) do v.mark(q,on) end
                    again()
                end,"Excludes cooked and reserved")
            end
            nav(rows,start,#g.items,go)
            button(rows,"Back",back)
            page(g.name.."   /   "..#g.items,rows,back,focus)
        end
        groups=function(start,focus,status)
            local rows={}
            local function go(i) groups(i) end
            local function again() go(start) end
            local function leave()
                if not mode then return ui.home() end
                clear();mode=false;again()
            end
            if #v.groups==0 then note(rows,"Your cooler is empty")
            else
                selection(rows,again)
                button(rows,mode and "Cancel selection" or "Select fish to release",function()
                    clear();mode=not mode;again()
                end,mode and "Tap a fish to mark or unmark" or "Choose across species")
                button(rows,"Sort   /   "..sorts[sort],function() sort=sort%4+1;v.sort(sort);go(1) end)
                for i=start,math.min(#v.groups,start+5) do
                    local g=v.groups[i]
                    local function back() groups(start,g.key) end
                    local n=0
                    for _,q in ipairs(g.free) do if v.marks[q] then n=n+1 end end
                    button(rows,g.name..(n>0 and ("   ["..n.."]") or ""),function() items(g,1,back) end,
                        summary(g)..(g.reserved>0 and ("   /   "..g.reserved.." held") or ""))
                    portrait(rows,g.key)
                end
                nav(rows,start,#v.groups,go)
            end
            button(rows,"Back",leave)
            local row
            for i,r in ipairs(rows) do if r.species and (not focus or focus==r.species) then row=i;break end end
            page(status or ("Fish cooler   "..#v.all.."/"..F.limit().."   /   "..#v.groups.." species"),rows,leave,row)
        end
        groups(1,nil,ui.status)
    end
    return C
end
