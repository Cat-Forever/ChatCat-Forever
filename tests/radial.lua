-- Test the native path with non-trivial atlas rectangles, without any game files.
local addonName,base,methods,frames=...
local getInfo,oldOffset=C_Texture.GetAtlasInfo,methods.SetVertexOffset
local ring,lit,dim='gamepad-radial-menu-wheelbg','gamepad-radial-menu-selected','gamepad-radial-menu-disabled'
local info={}
for i,k in ipairs({ring,lit,dim})do
    info[k]={file=100+i,width=i==1 and 480 or 180,height=i==1 and 480 or 200,
        leftTexCoord=.1*i,rightTexCoord=.1*i+.3,topTexCoord=.2,bottomTexCoord=.7}
end
-- The two overlays hit their bottom corners at different angles.
info[dim].width,info[dim].height=154,188
function C_Texture.GetAtlasInfo(k)return info[k] or getInfo(k)end
function methods:SetVertexOffset(i,x,y)
    self.vertices=self.vertices or {}
    self.vertices[i]={x+(i<=2 and -.5 or .5)*self.width,y+(i%2==1 and .5 or -.5)*self.height}
end
local app={art=base.art,channels=base.channels,Favorites=base.Favorites,Drag=base.Drag,
    db={nativeLayout=true,scale=1,opacity=.7,theme=2},ChannelAvailable=function(i)return i~=2 end,
    Browse={Active=function()return false end,Stop=function()end,MenuOpen=function()return false end},Whispers={
        Contacts=function()return {{key='a',name='A',recentRank=1}}end,LatestReady=function()return true end}}
assert(loadfile('Wheel.lua'))(addonName..'Test',app)
local first=#frames+1
local oldCreate,oldIcon,oldManager=CreateFrame,InputIconTextureMixin,InputDeviceIconSetManager
local oldPrompt,exitIcon,footer=InputPromptMixin
InputIconTextureMixin,InputDeviceIconSetManager,InputPromptMixin={},{},{}
function CreateFrame(kind,id,parent,template)
    local frame=oldCreate(kind,id,parent,template)
    if template=='InputIconTextureFrameTemplate' then
        exitIcon=frame
        function frame:SetInputKey(key) self.key=key end
    elseif template=='InputPromptOneIconWithTextTemplate' then
        footer=frame
    end
    return frame
end
app.InitializeWheel();app.ShowWheel(nil,true)
CreateFrame,InputIconTextureMixin,InputDeviceIconSetManager,InputPromptMixin=oldCreate,oldIcon,oldManager,oldPrompt
local w=app.wheel
assert(footer.parent==w and footer.shown and footer.key=='PADRSTICK' and footer.text=='短按编辑 · 长按浏览')
assert(footer.point[2].atlas=='gamepad-radial-menu-bottomtext' and footer.point[4]==0 and footer.point[5]==0)
local function point(deg)
    local a=math.rad(deg)
    w.scripts.OnGamePadStick(w,'Camera',math.cos(a),math.sin(a),1)
end
local function reset()w.scripts.OnGamePadStick(w,'Camera',0,0,0)end
local function nextPage()point(-90);reset()end
local function visible(key)
    local list={}
    for _,t in ipairs(w.textures)do
        if t.shown and (t.atlas==key or t.texture==key) then list[#list+1]=t end
    end
    return list
end
local function near(a,b)assert(math.abs(a-b)<.00001,('%s != %s'):format(a,b))end
local function checkStrip(t,key,angle)
    local spec=info[key]
    assert(t.vertices and not t.masks and #t.uv==8)
    for i,v in ipairs(t.vertices)do
        local u=(t.uv[i*2-1]-spec.leftTexCoord)/(spec.rightTexCoord-spec.leftTexCoord)
        local z=(t.uv[i*2]-spec.topTexCoord)/(spec.bottomTexCoord-spec.topTexCoord)
        assert(u>=0 and z>=0 and u<=1 and z<=1,'UV escaped atlas')
        local sx,sy=(u-.5)*spec.width,(.5-z)*spec.height-(key==ring and 0 or 150)
        local r=math.sqrt(sx*sx+sy*sy)
        local a=math.rad(angle+(i<=2 and 5 or -5))
        near(v[1],r*math.cos(a));near(v[2],r*math.sin(a))
    end
end
-- UV bounds alone missed the original bug. Compare the area of the actual
-- quads with the analytic intersection of a wedge and the inset atlas rect.
local function checkOverlay(parts,key,center,span,scale)
    local spec=info[key]
    local half=(spec.width-1)/2
    local bottom,top=150+(spec.height-1)/2,math.max(0,150-(spec.height-1)/2)
    local slope=math.tan(math.rad(22.5))
    local turn=math.min(bottom,half/slope)
    local expected=slope*(turn^2-top^2)+2*half*(bottom-turn)
    local area,prev=0,22.5
    for _,t in ipairs(parts)do
        local x,y={},{}
        assert(t.texture==spec.file and not t.masks)
        for i,v in ipairs(t.vertices)do
            local u=(t.uv[2*i-1]-spec.leftTexCoord)/(spec.rightTexCoord-spec.leftTexCoord)
            local z=(t.uv[2*i]-spec.topTexCoord)/(spec.bottomTexCoord-spec.topTexCoord)
            x[i],y[i]=(u-.5)*spec.width,150+(z-.5)*spec.height
            assert(math.abs(x[i])<=half+.00001 and y[i]>=top-.00001 and y[i]<=bottom+.00001)
            local off=math.deg(math.atan2(x[i],y[i]))
            local a=math.rad(center+off*span/45)
            local r=math.sqrt(x[i]^2+y[i]^2)*scale
            near(v[1],r*math.cos(a));near(v[2],r*math.sin(a))
            if i==1 then near(off,prev) elseif i==3 then assert(off<prev);prev=off end
        end
        for i,j in ipairs({2,4,1,3}) do area=area+(x[i]*y[j]-x[j]*y[i])/2 end
    end
    near(prev,-22.5);near(math.abs(area),expected)
end
local pieces=visible(101)
assert(#pieces==36 and #visible(102)==0 and #visible(ring)==0)
for i,t in ipairs(pieces) do
    checkStrip(t,ring,85-(i-1)*10)
    local successor=pieces[i%36+1]
    for axis=1,2 do near(t.vertices[3][axis],successor.vertices[1][axis]) end
end
checkOverlay(visible(103),dim,30,40,1)
for i=1,9 do
    local a=70-(i-1)*40
    for _,d in ipairs({-19,0,19})do
        point(a+d)
        local h=visible(102);checkOverlay(h,lit,a,40,1)
        for _,t in ipairs(h)do assert(t.dim==(i==2))end
    end
end
point(-130);reset();assert(#visible(101)==36 and #visible(103)==0) -- whispers
point(70);checkOverlay(visible(102),lit,70,40,1);point(30);assert(#visible(102)==0)
nextPage();nextPage()
assert(#visible(101)==0 and #visible(102)==0 and #visible(103)==0)
local bg=visible(ring);assert(#bg==1 and bg[1].width==480 and bg[1].height==480)
for i=1,8 do
    local a=90-(i-1)*45
    point(a)
    local h=visible(lit)
    if i==2 or i>=7 then assert(#h==0) else
        assert(#h==1);near(h[1].point[4],150*math.cos(math.rad(a)))
        near(h[1].point[5],150*math.sin(math.rad(a)));near(h[1].angle,math.rad(a+90))
    end
end
local before=#w.textures
nextPage();assert(#visible(ring)==0 and #visible(lit)==0 and #visible(101)==36)
app.db.nativeLayout=false;app.RefreshWheel();for _,t in ipairs(pieces)do near(t.alpha,.7)end
point(70);near(visible(102)[1].color[1],.5)
for i=1,4 do nextPage();nextPage()end
assert(#w.textures==before,'wheel assets recreated on switch')
app.HideWheel()
print('PASS: both overlay rectangles cover every corner, all nine directions and default eight-way geometry')
local hub
for i=first,#frames do if frames[i].deleteGlow then hub=frames[i] end end
assert(hub and not hub.plate and hub.deleteLabel.text=='删除' and hub.clearLabel.text=='清空')
assert(exitIcon.key=='PADRSTICK' and exitIcon.point[2]==hub and exitIcon.point[4]==0 and exitIcon.point[5]==0)
assert(#hub.labels==2,'only delete and clear have captions')
assert(hub.deleteLabel.point[5]>0 and hub.clearLabel.point[5]==-hub.deleteLabel.point[5])
local faceCount=0
for _,t in ipairs(hub.textures)do
    if t.texture==101 then
        faceCount=faceCount+1
        for _,v in ipairs(t.vertices)do
            assert(v[1]^2+v[2]^2<=77^2,'editor overlaps main wheel')
        end
    end
end
assert(faceCount==32)
local oldGP,down=C_GamePad,false
C_GamePad={ButtonBindingToIndex=function(key)assert(key=='PADRSTICK');return 0 end,
    GetDeviceMappedState=function()return {buttons={down}}end}
local box={value='保留字',HasFocus=function()return true end,GetText=function(s)return s.value end,
    SetText=function(s,v)s.value=v end}
local function tap()
    down=false;app.PollR3(.1);down=true;app.PollR3(.1);down=false;app.PollR3(.1)
end
local function checkEdit(sign)
    local shown={}
    for _,t in ipairs(hub.textures) do
        if t.texture==102 and t.shown then shown[#shown+1]=t;near(t.color[1],.5) end
    end
    if sign==0 then assert(#shown==0);return end
    checkOverlay(shown,lit,90*sign,180,154/480)
end
app.ShowWheel(box,false);tap();assert(hub.shown and not footer.shown);checkEdit(0)
point(90);checkEdit(1);assert(box.value=='保留字');reset();checkEdit(0);assert(box.value=='保留')
point(-90);checkEdit(-1);point(0);checkEdit(0);reset();assert(box.value=='保留')
point(-90);checkEdit(-1);reset();checkEdit(0);assert(box.value=='')
tap();assert(not hub.shown and footer.shown)
print('PASS: native R3 footer and centered editor icon without exit text')
local artCount=#hub.textures
nextPage();tap();assert(hub.shown and #hub.textures==artCount)
point(90);checkEdit(1);reset();tap();assert(not hub.shown)
app.HideWheel();C_GamePad=oldGP
print('PASS: native R3 half-wheel geometry, highlight tint, cancel, one-character delete and clear on release')
C_Texture.GetAtlasInfo,methods.SetVertexOffset=getInfo,oldOffset
