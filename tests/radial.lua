-- Test the native path with non-trivial atlas rectangles, without any game files.
local addonName,base,methods=...
local getInfo,oldOffset=C_Texture.GetAtlasInfo,methods.SetVertexOffset
local ring,lit,dim='gamepad-radial-menu-wheelbg','gamepad-radial-menu-selected','gamepad-radial-menu-disabled'
local info={}
for i,k in ipairs({ring,lit,dim})do
    info[k]={file=100+i,width=i==1 and 480 or 180,height=i==1 and 480 or 200,
        leftTexCoord=.1*i,rightTexCoord=.1*i+.3,topTexCoord=.2,bottomTexCoord=.7}
end
function C_Texture.GetAtlasInfo(k)return info[k] or getInfo(k)end
function methods:SetVertexOffset(i,x,y)
    self.vertices=self.vertices or {}
    self.vertices[i]={x+(i<=2 and -.5 or .5)*self.width,y+(i%2==1 and .5 or -.5)*self.height}
end
local app={art=base.art,channels=base.channels,Favorites=base.Favorites,Drag=base.Drag,
    db={nativeLayout=true,scale=1,opacity=.7,theme=2},ChannelAvailable=function(i)return i~=2 end,
    Browse={Active=function()return false end,Stop=function()end},Whispers={
        Contacts=function()return {{key='a',name='A',recentRank=1}}end,LatestReady=function()return true end}}
assert(loadfile('Wheel.lua'))(addonName..'Test',app)
app.InitializeWheel();app.ShowWheel(nil,true)
local w=app.wheel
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
local pieces=visible(101)
assert(#pieces==36 and #visible(102)==0 and #visible(103)==4 and #visible(ring)==0)
for i,t in ipairs(pieces) do
    checkStrip(t,ring,85-(i-1)*10)
    local successor=pieces[i%36+1]
    for axis=1,2 do near(t.vertices[3][axis],successor.vertices[1][axis]) end
end
for j,t in ipairs(visible(103))do checkStrip(t,dim,45-(j-1)*10)end
for i=1,9 do
    local a=70-(i-1)*40
    for _,d in ipairs({-19,0,19})do
        point(a+d)
        local h=visible(102);assert(#h==4)
        for j,t in ipairs(h)do checkStrip(t,lit,a+15-(j-1)*10);assert(t.dim==(i==2))end
    end
end
point(-130);reset();assert(#visible(101)==36 and #visible(103)==0) -- whispers
point(70);assert(#visible(102)==4);point(30);assert(#visible(102)==0)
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
C_Texture.GetAtlasInfo,methods.SetVertexOffset=getInfo,oldOffset
print('PASS: native 8/9 dials, closed rim, UV bounds, highlights and disabled wedges, page reuse and opacity')
