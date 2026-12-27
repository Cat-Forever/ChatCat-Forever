-- Exercise the actual private tooltips. In the game each GameTooltipTemplate
-- is independently clamped; simulating that matters when an anchor goes offscreen.
local menu,press,tick=...
local main,a,b,model=ChatCatLinksTooltip,ChatCatLinksCompare1,ChatCatLinksCompare2,ChatCatLinksTryOn
local oldW,oldH,oldScale=UIParent:GetWidth(),UIParent:GetHeight(),UIParent:GetScale()
local itemInfo=C_Item.GetItemInfoInstant
local left,slot=500,'INVTYPE_HEAD'
function C_Item.GetItemInfoInstant()return 1,2,3,slot end
function menu:GetLeft()return left end
function menu:GetRight()return left+self:GetWidth()end
function menu:GetTop()return UIParent:GetHeight()-116 end
local function effective(self)return UIParent:GetEffectiveScale()*self:GetScale()end
for _,f in ipairs({main,a,b,model,menu}) do f.GetEffectiveScale=effective end
local function screen(w,h,scale,x)
    UIParent:SetSize(w/scale,h/scale);UIParent:SetScale(scale);left=x
end
-- Coordinates in UIParent units measured down from the top-left corner.
local function rect(f)
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if f==UIParent then return 0,0,w,h end
    if f==menu then return left,116,left+menu:GetWidth(),116+menu:GetHeight() end
    local p=assert(f.point,'missing anchor')
    local l,t,r=rect(p[2])
    local s=f:GetScale()
    local width,height=f:GetWidth()*s,f:GetHeight()*s
    assert(p[1]=='TOPRIGHT' or p[1]=='TOPLEFT')
    assert(p[3]=='TOPRIGHT' or p[3]=='TOPLEFT')
    local x=(p[3]=='TOPRIGHT' and r or l)+(p[4] or 0)*s-(p[1]=='TOPRIGHT' and width or 0)
    local y=t-(p[5] or 0)*s
    if f.clamped~=false then
        x=math.max(0,math.min(x,w-width));y=math.max(0,math.min(y,h-height))
    end
    return x,y-(f.header and 18*s or 0),x+width,y+height
end
function model:GetLeft()return (rect(self))end
function model:GetRight()return (select(3,rect(self)))end
local function separate(f,g)
    local l,t,r,d=rect(f);local x,y,u,v=rect(g)
    assert(r+1<=x or u+1<=l or d+1<=y or v+1<=t,
        ('%s [%.1f,%.1f..%.1f,%.1f] overlaps %s [%.1f,%.1f..%.1f,%.1f]'):format(f.id,l,t,r,d,g.id,x,y,u,v))
end
local function check(count,clearMenu)
    local tips={main,a,b}
    for i,f in ipairs(tips) do
        assert(f.shown==(i<=count))
        if f.shown then
            local l,t,r,d=rect(f)
            assert(l>=0 and t>=0 and r<=UIParent:GetWidth() and d<=UIParent:GetHeight(),f.id..' outside viewport')
            for j=1,i-1 do separate(tips[j],f) end
            if clearMenu then separate(menu,f) end
            if model.shown then separate(model,f) end
        end
    end
end
local function refresh()
    -- Change tab and return to Items so tooltip data is populated afresh.
    press('PADLSHOULDER');press('PADRSHOULDER')
end
screen(1280,720,1,500)
main:SetSize(300,275);a:SetSize(300,290)
refresh();check(2,true)
assert(main:GetScale()==1 and a:GetScale()==1,'stack short tips instead of shrinking text')
-- A delayed native tooltip refresh can change both dimensions with the same item selected.
main:SetSize(310,515);a:SetSize(310,470);tick();tick();tick();check(2,false)
-- The panel is centered. Neither side fits both, but one fits on each side.
screen(1400,800,1,348);tick();check(2,true)
assert(main:GetScale()==1 and a:GetScale()==1)
assert(select(3,rect(main))<left and rect(a)>menu:GetRight())
screen(1280,800,1,16);slot='INVTYPE_FINGER';a:SetSize(248,265);b:SetSize(255,280);main:SetSize(275,360)
refresh();check(3,true)
press('PAD3');check(3,false);press('PAD3');check(3,true)
screen(1280,800,1.25,303);tick();tick();tick();check(3,false)
press('PAD3');check(3,false)
press('PAD1');assert(ChatCatLinksTarget.shown and not main.shown and not a.shown and not b.shown)
press('PAD2');check(3,false);press('PAD3')
-- Plenty of space: all three should return to a single row at full size.
screen(1920,1080,1,16);tick();tick();tick();check(3,true)
assert(main:GetScale()==1 and a:GetScale()==1 and b:GetScale()==1)
assert(select(3,rect(main))<rect(a) and select(3,rect(a))<rect(b))
left=1199;tick();tick();tick();check(3,true)
assert(select(3,rect(b))<rect(a) and select(3,rect(a))<rect(main))
C_Item.GetItemInfoInstant=itemInfo
UIParent:SetSize(oldW,oldH);UIParent:SetScale(oldScale)
for _,f in ipairs({main,a,b,model,menu}) do f.GetEffectiveScale=nil end
menu.GetLeft,menu.GetRight,menu.GetTop,model.GetLeft,model.GetRight=nil,nil,nil,nil,nil
refresh()
print('PASS: viewport-safe Chat Links tooltips on handhelds, two equipped slots, preview, delayed sizing, scale and side changes')
