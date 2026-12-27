-- Test the native path with non-trivial atlas rectangles, without any game files.
local addonName,base=...
local getInfo=C_Texture.GetAtlasInfo
local ring,lit,dim='gamepad-radial-menu-wheelbg','gamepad-radial-menu-selected','gamepad-radial-menu-disabled'
local info={}
for i,k in ipairs({ring,lit,dim})do
    info[k]={file=100+i,width=i==1 and 480 or 180,height=i==1 and 480 or 200,
        leftTexCoord=.1*i,rightTexCoord=.1*i+.3,topTexCoord=.2,bottomTexCoord=.7}
end
function C_Texture.GetAtlasInfo(k)return info[k] or getInfo(k)end
local app={L=base.L,art=base.art,Links=base.Links,channels=base.channels,Favorites=base.Favorites,Drag=base.Drag,
    db={nativeLayout=true,scale=1,opacity=.7,theme=2},ChannelAvailable=function(i)return i~=2 end,
    Browse={Active=function()return false end,Stop=function()end,MenuOpen=function()return false end},Whispers={
        Contacts=function()return {{key='a',name='A',recentRank=1}}end,LatestReady=function()return true end,
        Apply=function(who)assert(who=='A');return true end}}
assert(loadfile('Wheel.lua'))(addonName..'Test',app)
local oldCreate,oldIcon,oldManager=CreateFrame,InputIconTextureMixin,InputDeviceIconSetManager
local oldPrompt,footer=InputPromptMixin
local pageKeys={}
InputIconTextureMixin,InputDeviceIconSetManager,InputPromptMixin={},{},{}
function CreateFrame(kind,id,parent,template)
    local frame=oldCreate(kind,id,parent,template)
    if template=='InputIconTextureFrameTemplate' then
        assert(parent==app.wheel);pageKeys[#pageKeys+1]=frame
        function frame:SetInputKey(key) self.key=key end
    elseif template=='InputPromptOneIconWithTextTemplate' then
        footer=frame
    end
    return frame
end
app.InitializeWheel();app.ShowWheel(nil,true)
CreateFrame,InputIconTextureMixin,InputDeviceIconSetManager,InputPromptMixin=oldCreate,oldIcon,oldManager,oldPrompt
local w=app.wheel
assert(footer.parent==w and footer.shown and footer.key=='PADRSTICK' and footer.text=='浏览    ↑ 删除    ↓ 清空')
assert(footer.point[2].atlas=='gamepad-radial-menu-bottomtext' and footer.point[4]==0 and footer.point[5]==0)
local function point(deg)
    local a=math.rad(deg)
    w.scripts.OnGamePadStick(w,'Camera',math.cos(a),math.sin(a),1)
end
local function reset()w.scripts.OnGamePadStick(w,'Camera',0,0,0)end
assert(#pageKeys==2 and pageKeys[1].key=='PADLSHOULDER' and pageKeys[2].key=='PADRSHOULDER')
assert(pageKeys[1].point[4]==-24 and pageKeys[2].point[4]==24)
local function visible(key)
    local list={}
    for _,t in ipairs(w.textures)do
        if t.shown and (t.atlas==key or t.texture==key) then list[#list+1]=t end
    end
    return list
end
local function near(a,b)assert(math.abs(a-b)<.00001,('%s != %s'):format(a,b))end
local bg=visible(ring);assert(#bg==1 and bg[1].width==480 and bg[1].height==480)
local before=#w.textures
local function wedge(key,a)
    local parts=visible(key)
    assert(#parts==1 and not parts[1].vertices)
    local t=parts[1]
    near(t.point[4],150*math.cos(math.rad(a)))
    near(t.point[5],150*math.sin(math.rad(a)));near(t.angle,math.rad(a+90))
    return t
end
wedge(dim,45)
for i=1,8 do
    local a=90-(i-1)*45
    for _,d in ipairs({-22,0,22})do
        point(a+d)
        assert(wedge(lit,a).dim==(i==2))
    end
end
point(-90);reset();assert(visible(ring)[1]==bg[1] and #visible(dim)==0) -- whispers
assert(not pageKeys[1].shown and not pageKeys[2].shown and footer.text=='浏览    ↑ 删除    ↓ 清空')
point(90);wedge(lit,90);point(45);assert(#visible(lit)==0)
point(-90);reset();assert(pageKeys[1].shown and pageKeys[2].shown);wedge(dim,45)
app.PreviewFavorites();assert(visible(ring)[1]==bg[1] and #visible(dim)==0)
assert(footer.text=='浏览    ↑ 删除    ↓ 清空    ← 设置')
for i=1,8 do
    local a=90-(i-1)*45
    point(a)
    if i==1 or (i>=4 and i<=6) then wedge(lit,a) else assert(#visible(lit)==0) end
end
app.ShowWheel(nil,true);assert(visible(ring)[1]==bg[1] and #visible(lit)==0 and #visible(101)==0)
app.db.nativeLayout=false;app.RefreshWheel();near(bg[1].alpha,.7)
point(90);near(wedge(lit,90).color[1],.5)
for i=1,4 do app.PreviewFavorites();app.ShowWheel(nil,true)end
assert(#w.textures==before,'wheel assets recreated on switch')
app.HideWheel()
print('PASS: all three pages reuse the native 8-sector ring, overlays, paging icons and contextual R3 prompts')
C_Texture.GetAtlasInfo=getInfo
