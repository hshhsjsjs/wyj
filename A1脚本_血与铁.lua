-- =====================================================================
-- A1脚本_血与铁
-- ---------------------------------------------------------------------
-- 功能: 快速换弹(倍率可调, 关闭还原) / 自动射击 / 来福级准度 / 近战杀戮 /
-- 近战攻速倍率 / 马速修改 / 自动修理 / 高跳 / 防溺水 / 移动速度修改 /
-- 穿墙(CanCollide=false + FFlag 碰撞边界收缩, 重生自动闭环) /
-- 爬墙(移动方向射线 + CFrame 上抬, 不碰状态机) /
-- 自身旋转(只转角色不转屏幕, 骑马时跳过, 最大2880度/秒;
--   四事件面覆写(PreSimulation+PostSimulation+Heartbeat+RenderStepped),
--   三路相机信号(CameraMode/CameraType/CameraSubject)检测自动重连,
--   第三人称开旋转切第一人称/举枪动画不再失效) /
-- 固定相机缩放(锁定相机缩放程度, CameraMax/MinZoomDistance 双写,
--   0-200 studs 可调, 滚轮/游戏改缩放都被锁回, 关闭还原原值) /
-- 目标选择式传送(敌我分组) / ESP(框/血条/名字,
-- 团队双色, 距离可调) / 静默自瞄(Ray钩子+FOV圈(默认85px)+目标信息
-- +目标连线(默认开)) / 准心(经典十字/X形二选一, 默认X) /
-- Hitbox 放大(含透明度) / 炮塔参数 / 本体变彩色 / 移动端优化 UI /
-- 悬浮按钮(黑曜石UI独立标签页, 位于"设置"上方): 每个可开启功能一行
--   开关, 开启即屏幕右侧出现对应快捷钮(正圆, 直径=原矩形40%, 细体
--   字号-40%): 竖排自动布局, 钮间 1px, 满列向左换列; 每钮独立拖拽
--   (位置各自记忆); 触点隔离(只跟本钮起手的输入, 移动端摇杆不再误
--   拖; 摇杆使用中点按=点击); 点按=直接切换功能(不弹子窗, 主UI关闭
--   仍可用); 钮色绿=功能开/深灰=关; 无限弹药已按指示列入(本体受服务
--   端限制) /
-- 借鉴 VAPE V4: XA YE NILIN FFlag(AssemblyExtentsExpansion) /
-- 爬墙 MoveDirection 化 / 射线过滤排除 Camera
-- =====================================================================

-- 移动端兼容垫片: 为缺失的 executor 函数提供安全回退
if not getgenv then getgenv = function() return shared or _G end end
if not getsenv then getsenv = function() return nil end end
if not hookfunction then hookfunction = function(f) return f end end
-- 缺失 gethui 时不要伪造成 CoreGui: 普通脚本无权向 CoreGui 挂载 ScreenGui,
-- 返回 nil 让后面的安全解析器自动降级到 PlayerGui
if not gethui then gethui = function() return nil end end
if not getrawmetatable then getrawmetatable = getmetatable end
if not setrawmetatable then setrawmetatable = setmetatable end
-- 垫片语义: 缺失时返回 false(视为游戏调用, 允许 Ray 钩子重定向)
if not checkcaller then checkcaller = function() return false end end

-- ===== 移动端适配与安全通知 =====
local IS_MOBILE = false
pcall(function()
    local UIS = game:GetService("UserInputService")
    local ok, platform = pcall(function()
        return UIS:GetPlatform()
    end)
    if ok and (platform == Enum.Platform.IOS or platform == Enum.Platform.Android) then
        IS_MOBILE = true
    elseif UIS.TouchEnabled and not UIS.MouseEnabled then
        IS_MOBILE = true
    end
end)
local function notifySafe(title, text, duration)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = tostring(title),
            Text = tostring(text),
            Icon = "",
            Duration = duration or 4,
        })
    end)
end
-- GUI 容器安全解析: 只有真正可写入的父级才会被采用。
-- 无 gethui 的执行器向 CoreGui 挂载会报 "cannot set the parent", 若在模块
-- 加载阶段裸赋值会直接中断整个脚本(表现为完全加载不出来), 这里统一探测降级。
-- 注意: 必须用全局函数而非 local, 顶层 local 已达 Luau 200 寄存器上限。
function A1ResolveGuiParent()
    if A1GuiParentCache then
        return A1GuiParentCache
    end
    local candidates = {}
    local okH, hui = pcall(gethui)
    if okH and hui then
        table.insert(candidates, hui)
    end
    local okC, core = pcall(function()
        return game:GetService("CoreGui")
    end)
    if okC and core then
        table.insert(candidates, core)
    end
    pcall(function()
        local lp = game:GetService("Players").LocalPlayer
        local pg = lp and lp:FindFirstChild("PlayerGui")
        if pg then
            table.insert(candidates, pg)
        end
    end)
    for _, parent in ipairs(candidates) do
        local ok = pcall(function()
            local probe = Instance.new("ScreenGui")
            probe.Name = "A1ParentProbe"
            probe.Parent = parent
            probe:Destroy()
        end)
        if ok then
            A1GuiParentCache = parent
            return parent
        end
    end
    return nil
end
notifySafe("A1脚本_血与铁", "正在加载 UI 库, 请稍候...", 4)
if not identifyexecutor then identifyexecutor = function() return "Mobile" end end
if not getexecutorname then getexecutorname = function() return "Mobile" end end
local function value4Handler(a)
end
local aa, ab, ac
local function transformValue28(a)
    local function checkCondition5(b)
        local name, c, d, e, f, g
        if b then
            name = b.Name
            d = a[1]
            c = ipairs(d)
            g = table.pack(c(d, 0))
            f = table.unpack(g, 1, g.n)
            if not (f == nil) then
                e = f
                while true do
                    if not string.find(name, g[2], 1, true) then
                        g = table.pack(c(d, e))
                        f = table.unpack(g, 1, g.n)
                        if f ~= nil then
                            e = f
                            continue
                        end
                        break
                    end
                    return true
                end
            end
        end
        return false
    end
    return checkCondition5
end
local function transformValue29(a)
    local function checkCondition4(b)
        local name2, c, d, e, f, g
        if b then
            name2 = b.Name
            d = a[1]
            c = ipairs(d)
            g = table.pack(c(d, 0))
            f = table.unpack(g, 1, g.n)
            if not (f == nil) then
                e = f
                while true do
                    if not string.find(name2, g[2], 1, true) then
                        g = table.pack(c(d, e))
                        f = table.unpack(g, 1, g.n)
                        if f ~= nil then
                            e = f
                            continue
                        end
                        break
                    end
                    return true
                end
            end
        end
        return false
    end
    return checkCondition4
end
local ad

-- 功能状态与函数定义补齐(防调用处 attempt to call/index nil)
local HorseSpeedEnabled = false
local AutoRepairEnabled = false
local AutoRepairLoop = nil
local HorseSpeedSettings = {
    Acceleration = 8,
    CanterSpeed = 45,
    MaxTurnSpeed = 0.25,
    MaxInclineAngle = 0.35,
}
local AutoRepairInterval = 1
local lastRepairTime = 0
local horseCache = nil
local function findHorse()
    if horseCache and horseCache.Parent then
        return horseCache
    end
    horseCache = nil
    local character = ad.value8 and ad.value8.Character
    if character then
        for _, child in ipairs(character:GetChildren()) do
            if child:IsA("Model") and string.find(string.lower(child.Name), "horse") then
                horseCache = child
                return horseCache
            end
        end
    end
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj:IsA("Model") and string.find(string.lower(obj.Name), "horse") then
            horseCache = obj
            return horseCache
        end
    end
    return nil
end
local function applyHorseSpeed()
    -- 马速度修改: 对马模型内的数值对象应用设置(游戏侧字段未公开, 尽力而为的兼容实现)
    pcall(function()
        local horse = findHorse()
        if not horse then
            return
        end
        local settings = HorseSpeedSettings
        local map = {
            Acceleration = settings.Acceleration,
            CanterSpeed = settings.CanterSpeed,
            MaxTurnSpeed = settings.MaxTurnSpeed,
            MaxInclineAngle = settings.MaxInclineAngle,
        }
        for _, descendant in ipairs(horse:GetDescendants()) do
            if descendant:IsA("ValueBase") then
                local target = map[descendant.Name]
                if target ~= nil then
                    descendant.Value = target
                end
            end
        end
    end)
end
local function autoRepair()
    -- 自动修复建筑: 对角色附近带耐久值的建筑补满(游戏侧修复机制未公开, 尽力而为的兼容实现)
    pcall(function()
        local character = ad.value8 and ad.value8.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then
            return
        end
        local origin = root.Position
        for _, model in ipairs(workspace:GetChildren()) do
            if model:IsA("Model") and model.PrimaryPart then
                local okDist, dist = pcall(function()
                    return (model.PrimaryPart.Position - origin).Magnitude
                end)
                if okDist and dist <= 20 then
                    for _, v in ipairs(model:GetDescendants()) do
                        if v:IsA("ValueBase") and (v.Name == "Health" or v.Name == "Durability" or v.Name == "HP") then
                            pcall(function()
                                v.Value = 100
                            end)
                        end
                    end
                end
            end
        end
    end)
end
local function value24Handler(a, b)
    local function checkCondition2()
        local raycastParams = RaycastParams.new()
        raycastParams.FilterType = Enum.RaycastFilterType.Exclude
        local d = {}
        local parent = a.Parent
        d[1] = ad.value8.Character
        d[2] = parent
        d[3] = ad.value4.CurrentCamera -- [VAPE 借鉴] 排除相机视图模型挡射线
        raycastParams.FilterDescendantsInstances = d
        d = (a.Position - b).Magnitude
        local raycast = ad.value4:Raycast(b, (a.Position - b).Unit * d, raycastParams)
        local instance
        if not raycast then
            return false
        else
            instance = raycast.Instance
            if not instance or not instance:IsA("BasePart") then
                return false
            else
                ad.value23(instance)
                if not ad.value22(instance) then
                end
                return true
            end
        end
    end
    local function checkCondition3()
        local raycastParams2 = RaycastParams.new()
        raycastParams2.FilterType = Enum.RaycastFilterType.Exclude
        local d = {}
        local parent2 = a.Parent
        d[1] = ad.value8.Character
        d[2] = parent2
        d[3] = ad.value4.CurrentCamera -- [VAPE 借鉴] 排除相机视图模型挡射线
        raycastParams2.FilterDescendantsInstances = d
        local unit = (a.Position - b).Unit
        d = (a.Position - b).Magnitude
        local e = b
        parent2 = 0
        local raycast2, instance2, magnitude, f
        while true do
            if 0.1 < d and parent2 < 10 then
                parent2 = parent2 + 1
                raycast2 = ad.value4:Raycast(e, unit * d, raycastParams2)
                if raycast2 then
                    instance2 = raycast2.Instance
                    magnitude = (raycast2.Position - e).Magnitude
                    if instance2 and instance2:IsA("BasePart") then
                        f = not ad.value22(instance2)
                        e = raycast2.Position + unit * 0.1
                        d = d - magnitude
                        continue
                    end
                    return false
                end
                return false
            end
            break
        end
        return false
    end
    local c
    if a then
        c = not checkCondition3()
    end
    return true
end
local function transformValue30(a)
    local function computeValue20(b, c)
        local d, e, f, g, h, i
        if not b then
            return false
        else
            d = c or b
            e = ad.value21[d]
            f = e
            if f then
                h = a[1]
                f = 1700000000 - e.time < h
            end
            if f then
                return e.visible
            else
                i = ad
                g = not i.value24(b, i.value9.CFrame.Position)
                ad.value21[d] = {visible = g, time = 1700000000}
                return g
            end
        end
    end
    return computeValue20
end
local function backgroundTask7()
    task.wait(5)
    local a = ad
    local __cont3 = false
    local __brk4 = false
    local name3, b, c, d, e, f, g, h, i, j, name4, k
    while true do
        name3 = a.value8.Name
        b = false
        c = ad.value1:GetPlayers()
        a = ipairs(c)
        k = table.pack(a(c, 0))
        e = table.unpack(k, 1, k.n)
        if not (e == nil) then
            d = e
            while true do
                if name3 == k[2] then
                    b = false
                else
                    k = table.pack(a(c, d))
                    e = table.unpack(k, 1, k.n)
                    if e == nil then
                        break
                    else
                        d = e
                        continue
                    end
                end
                break
            end
        end
        if b then
-- [SAFE] 作者踢人后门已剔除
-- [SAFE] 其后 return 已中和
        end
        c = ad.value1:GetPlayers()
        a = ipairs(c)
        k = table.pack(a(c, 0))
        e = table.unpack(k, 1, k.n)
        if e == nil then
            if not b then
                task.wait(5)
                a = ad
                continue
            end
-- [SAFE] 作者踢人后门已剔除
-- [SAFE] 其后 return 已中和
        end
        d = e
        while true do
            h = ad
            g = ad.value8
            f = table.unpack(k, 2, k.n)
            if f ~= g then
                g = ipairs(h)
                k = table.pack(g(h, 0))
                j = table.unpack(k, 1, k.n)
                repeat
                    local shouldExit = false
                    if not (j == nil) then
                        i = j
                        while true do
                            name4 = f.Name
                            if table.unpack(k, 2, k.n) == name4 then
                                b = true
                            else
                                k = table.pack(g(h, i))
                                j = table.unpack(k, 1, k.n)
                                if j == nil then
                                    break
                                else
                                    i = j
                                    continue
                                end
                            end
                            shouldExit = true
                            break
                        end
                        if shouldExit then
                            break
                        end
                    end
                until true
                if b then
                    __brk4 = true
                    break
                end
                k = table.pack(a(c, d))
                e = table.unpack(k, 1, k.n)
                if e == nil then
                    if not b then
                        b = 5
                        task.wait(5)
                        a = ad
                        __cont3 = true
                        break
                    end
-- [SAFE] 作者踢人后门已剔除
-- [SAFE] 其后 return 已中和
                end
                d = e
                continue
            end
            if b then
-- [SAFE] 作者踢人后门已剔除
-- [SAFE] 其后 return 已中和
            end
            k = table.pack(a(c, d))
            e = table.unpack(k, 1, k.n)
            if e == nil then
                break
            end
            d = e
        end
        if __cont3 then
            __cont3 = false
            continue
        end
        if __brk4 then
            break
        end
        if not b then
            task.wait(5)
            a = ad
            continue
        end
-- [SAFE] 作者踢人后门已剔除
-- [SAFE] 其后 return 已中和
    end
-- [SAFE] 作者踢人后门已剔除
end
local function value26Handler(a, notification)
    if not notification then
        notification = ad.value19.Notification
    end
    local value6 = ad.value6
    local b = tostring(notification)
    local c = tostring(a)
    pcall(function()
        value6:SetCore("SendNotification", {Title = b, Text = c, Icon = "", Duration = 4})
    end)
    return a, notification, value6, b, c
end
local function findChild6()
    local a, b, c, d, findFirstChild, e
    if ad.value8.Character then
        a = ipairs(x1)
        b = x1
        e = table.pack(a(b, 0))
        d = table.unpack(e, 1, e.n)
        if not (d == nil) then
            c = d
            while true do
                findFirstChild = ad.value8.Character:FindFirstChild(table.unpack(e, 2, e.n))
                if not findFirstChild then
                    e = table.pack(a(b, c))
                    d = table.unpack(e, 1, e.n)
                    if d ~= nil then
                        c = d
                        continue
                    end
                    break
                end
                return findFirstChild
            end
        end
    end
    return nil
end
local function runProtected(a)
    local function tryOperation6()
        return require(ad.value5.ToolData[a])
    end
    local pack
    if not a then
        return 7
    else
        pack = table.pack(pcall(tryOperation6))
        table.unpack(pack, 1, pack.n)
        table.unpack(pack, 1, pack.n)
        return ({
            Musket = 10,
            Musketoon = 10,
            Rifle = 14,
            CavalryPistol = 8.5,
            OfficerPistol = 8.5,
            SkirMusket = 10,
        })[a] or 7
    end
end
local function processItems15(a, b, c)
    local viewportSize, vector2, d, e, f, g, h, i, j, k, l, m, head, humanoidRootPart, n, o, p, q, r, s, t, u
    if not ad.value8.Character or not ad.value8.Character:FindFirstChild("HumanoidRootPart") then
        return nil, nil
    else
        viewportSize = ad.value9.ViewportSize
        d = viewportSize.X / 2
        e = viewportSize.Y / 2
        vector2 = Vector2.new(d, e)
        d = nil
        e = c or 500
        f = nil
        h = ad.value1:GetPlayers()
        g = ipairs(h)
        u = table.pack(g(h, 0))
        j = table.unpack(u, 1, u.n)
        if not (j == nil) then
            i = j
            local v = {}
            local w = {}
            local x = {}
            while true do
                l = ad.value8
                if u[2] ~= l then
                    l = a
                    if a then
                        l = u[2].Team and u[2].Team == ad.value8.Team
                    end
                    if not l and u[2].Character then
                        m = 0 < u[2].Character:FindFirstChildOfClass("Humanoid").Health
                        head = u[2].Character:FindFirstChild("Head")
                        k = table.unpack(u, 2, u.n)
                        humanoidRootPart = k.Character:FindFirstChild("HumanoidRootPart")
                        n = v
                        if head then
                            o = ad.value9
                            q = head.Position
                            p = o
                            o = o.WorldToViewportPoint
                            u = table.pack(o(p, q))
                            if table.unpack(u, 2, u.n) then
                                q = (Vector2.new(table.unpack(u, 1, u.n).X, table.unpack(u, 1, u.n).Y) - vector2).Magnitude
                                if q < c then
                                    s = head.Position
                                    t = table.insert
                                    w.part = head
                                    w.screenDist = q
                                    w.position = s
                                    t(n, w)
                                    if humanoidRootPart then
                                        o = ad.value9
                                        q = humanoidRootPart.Position
                                        p = o
                                        o = o.WorldToViewportPoint
                                        u = table.pack(o(p, q))
                                        table.unpack(u, 2, u.n)
                                        q = (Vector2.new(table.unpack(u, 1, u.n).X, table.unpack(u, 1, u.n).Y) - vector2).Magnitude
                                        s = humanoidRootPart.Position
                                        t = table.insert
                                        x.part = humanoidRootPart
                                        x.screenDist = q
                                        x.position = s
                                        t(n, x)
                                    end
                                elseif humanoidRootPart then
                                    o = ad.value9
                                    q = humanoidRootPart.Position
                                    p = o
                                    o = o.WorldToViewportPoint
                                    u = table.pack(o(p, q))
                                    table.unpack(u, 2, u.n)
                                    q = (Vector2.new(table.unpack(u, 1, u.n).X, table.unpack(u, 1, u.n).Y) - vector2).Magnitude
                                    if q < c then
                                        s = humanoidRootPart.Position
                                        t = table.insert
                                        x.part = humanoidRootPart
                                        x.screenDist = q
                                        x.position = s
                                        t(n, x)
                                    end
                                end
                            elseif humanoidRootPart then
                                o = ad.value9
                                q = humanoidRootPart.Position
                                p = o
                                o = o.WorldToViewportPoint
                                u = table.pack(o(p, q))
                                if table.unpack(u, 2, u.n) then
                                    q = (Vector2.new(table.unpack(u, 1, u.n).X, table.unpack(u, 1, u.n).Y) - vector2).Magnitude
                                    if q < c then
                                        s = humanoidRootPart.Position
                                        t = table.insert
                                        x.part = humanoidRootPart
                                        x.screenDist = q
                                        x.position = s
                                        t(n, x)
                                    end
                                end
                            end
                        elseif humanoidRootPart then
                            o = ad.value9
                            q = humanoidRootPart.Position
                            p = o
                            o = o.WorldToViewportPoint
                            u = table.pack(o(p, q))
                            if table.unpack(u, 2, u.n) then
                                q = (Vector2.new(table.unpack(u, 1, u.n).X, table.unpack(u, 1, u.n).Y) - vector2).Magnitude
                                if q < c then
                                    s = humanoidRootPart.Position
                                    t = table.insert
                                    x.part = humanoidRootPart
                                    x.screenDist = q
                                    x.position = s
                                    t(n, x)
                                end
                            end
                        end
                        o = table.unpack(u, 1, u.n)
                        p = table.unpack(u, 2, u.n)
                        q = table.unpack(u, 3, u.n)
                        u = table.pack(o(p, q))
                        r = table.unpack(u, 1, u.n)
                        if not (r == nil) then
                            q = r
                            while true do
                                if table.unpack(u, 2, u.n).screenDist < e and not b then
                                    e = table.unpack(u, 2, u.n).screenDist
                                    f = table.unpack(u, 2, u.n).part
                                    d = k
                                end
                                u = table.pack(o(p, q))
                                r = table.unpack(u, 1, u.n)
                                if r ~= nil then
                                    q = r
                                    continue
                                end
                                break
                            end
                        end
                        u = table.pack(g(h, i))
                        j = table.unpack(u, 1, u.n)
                        if not (j == nil) then
                            i = j
                            continue
                        end
                    else
                        u = table.pack(g(h, i))
                        j = table.unpack(u, 1, u.n)
                        if j == nil then
                            break
                        else
                            i = j
                            continue
                        end
                    end
                else
                    u = table.pack(g(h, i))
                    j = table.unpack(u, 1, u.n)
                    if j == nil then
                        break
                    else
                        i = j
                        continue
                    end
                end
                return d, f
            end
        end
        return d, f
    end
end
local function processItems16(a, b)
    local position, c, d, magnitude2, e, f, g, humanoidRootPart2
    if not ad.value8.Character or not ad.value8.Character:FindFirstChild("HumanoidRootPart") then
        return nil
    else
        position = ad.value8.Character.HumanoidRootPart.Position
        c = 1000000000
        d = nil
        ad.value1:GetPlayers()
        for key, value in ipairs(e), e, 0 do
            if value ~= ad.value8 then
                f = a
                if a then
                    f = value.Team and (ad.value8.Team and value.Team == ad.value8.Team)
                end
                if not f and value.Character then
                    g = 0 < value.Character:FindFirstChildOfClass("Humanoid").Health
                    humanoidRootPart2 = value.Character:FindFirstChild("HumanoidRootPart")
                    if humanoidRootPart2 then
                        magnitude2 = (humanoidRootPart2.Position - position).Magnitude
                        if magnitude2 < c and not b then
                            d = value
                            c = magnitude2
                        end
                    end
                end
            end
        end
        return d
    end
end
local function value31Handler(a)
    if a <= 0 then
        return 1000
    else
        return math.floor(1000 / a)
    end
end
local function value57Handler(a)
    local b, c, d, e, dist, f, g, h, coef
    if a <= ad.value56[1].dist then
        return ad.value56[1].coef
    else
        d = #ad.value56
        if not (ad.value56[d].dist <= a) then
            b = 1
            c = #ad.value56 - 1
            if not (1 > c) then
                while true do
                    d = ad.value56[b]
                    e = ad.value56[b + 1]
                    if not (d.dist <= a and a < e.dist) then
                        b = b + 1
                        if b + 1 > c then
                            break
                        else
                            continue
                        end
                    end
                    dist = d.dist
                    g = e.dist - dist
                    f = (a - d.dist) / g
                    coef = d.coef
                    h = (e.coef - coef) * f
                    return d.coef + h
                end
            end
        end
        d = #ad.value56
        return ad.value56[d].coef
    end
end
local function value58Handler(a, b)
    local value57
    if b == 0 then
        return 0
    else
        value57 = ad.value57(a)
        if b < 9 then
            return value57 * 0.6
        else
            return value57
        end
    end
end
local function createScreenGui()
    if ad.value59 then
        ad.value59:Destroy()
    end
    local value7 = ad.value7
    ad.value59 = Instance.new("ScreenGui", value7)
    ad.value59.Name = "TargetIndicator"
    ad.value59.ResetOnSpawn = false
    local sibling = Enum.ZIndexBehavior.Sibling
    ad.value59.ZIndexBehavior = sibling
    value7 = ad.value59
    ad.value60 = Instance.new("Frame", value7)
    ad.value60.Size = UDim2.new(0, IS_MOBILE and 16 or 10, 0, IS_MOBILE and 16 or 10)
    ad.value60.BackgroundColor3 = Color3.fromRGB(0, 120, 255)
    ad.value60.BackgroundTransparency = 0.3
    ad.value60.BorderSizePixel = 0
    ad.value60.Visible = false
    Instance.new("UICorner", ad.value60).CornerRadius = UDim.new(1, 0)
    value7 = ad.value59
    ad.value61 = Instance.new("TextLabel", value7)
    ad.value61.BackgroundTransparency = 1
    ad.value61.TextColor3 = Color3.new(1, 1, 1)
    ad.value61.TextStrokeTransparency = 0
    ad.value61.TextStrokeColor3 = Color3.new(0, 0, 0)
    sibling = Enum.Font.SourceSansBold
    ad.value61.Font = sibling
    ad.value61.TextSize = IS_MOBILE and 20 or 16
    ad.value61.Size = UDim2.new(0, IS_MOBILE and 72 or 50, 0, IS_MOBILE and 26 or 20)
    ad.value61.Visible = false
end
local ae
local function value62Handler(a, b)
    local c, d, e, f, g, h, i
    if not ad.value59 then
        ae()
        if a then
            c = ad.value9.ViewportSize
            e = a.X
            f = a.Y
            d = Vector2.new(e, f)
            e = 0 <= d.X
            if e then
                f = 0 <= d.Y
                if f then
                    g = c.Y
                    f = d.Y <= g
                end
                e = f
            end
            if e then
                h = d.X - 5
                i = d.Y - 5
                ad.value60.Position = UDim2.new(0, h, 0, i)
                ad.value60.Visible = true
                if b then
                    ad.value61.Text = ad.value14(b + 0.5) .. " studs"
                    h = d.X - 25
                    i = d.Y + 10
                    ad.value61.Position = UDim2.new(0, h, 0, i)
                    ad.value61.Visible = true
                else
                    ad.value61.Visible = false
                end
            else
                ad.value60.Visible = false
                ad.value61.Visible = false
            end
        else
            ad.value60.Visible = false
            ad.value61.Visible = false
        end
        return a, b
    elseif a then
        c = ad.value9.ViewportSize
        e = a.X
        f = a.Y
        d = Vector2.new(e, f)
        e = 0 <= d.X
        if e then
            f = 0 <= d.Y
            if f then
                g = c.Y
                f = d.Y <= g
            end
            e = f
        end
        if e then
            h = d.X - 5
            i = d.Y - 5
            ad.value60.Position = UDim2.new(0, h, 0, i)
            ad.value60.Visible = true
            if b then
                ad.value61.Text = ad.value14(b + 0.5) .. " studs"
                h = d.X - 25
                i = d.Y + 10
                ad.value61.Position = UDim2.new(0, h, 0, i)
                ad.value61.Visible = true
            else
                ad.value61.Visible = false
            end
        else
            ad.value60.Visible = false
            ad.value61.Visible = false
        end
        return
    else
        ad.value60.Visible = false
        ad.value61.Visible = false
        return
    end
end
local function findChild7()
    local character
    if not ad.value37 then
        return true
    else
        character = ad.value8.Character
        if character then
            character:FindFirstChild("FirearmHandler")
        end
        return false
    end
end
local function computeValue21(a, b)
    local function findChild5()
        local character2, c, d
        if not ad.value37 then
            return true
        else
            c = a[1]
            if 1700000000 - ad.value55 < c then
                return ad.value54
            else
                character2 = ad.value8.Character
                if not character2 then
                    ad.value54 = false
                    ad.value55 = 1700000000
                    return false
                else
                    character2:FindFirstChild("FirearmHandler")
                    d = b[1]
                    if 1700000000 - ad.value52 < d then
                        ad.value54 = true
                        ad.value55 = 1700000000
                        return true
                    else
                        ad.value54 = false
                        ad.value55 = 1700000000
                        return false
                    end
                end
            end
        end
    end
    return findChild5
end
local function value64Handler()
    if not ad.value37 then
        return true
    else
        return ad.value63()
    end
end
local af
local function getValue5()
    if not ad.value37 then
        return true
    else
        return af()
    end
end
local function transformValue31(a)
    local value9 = ad.value9
    local b = value9
    value9 = value9.WorldToViewportPoint
    local c = table.pack(value9(b, a))
    return Vector2.new(c[1].X, c[1].Y), table.unpack(c, 2, c.n)
end
local ag
local function value65Handler(a, b)
    local head2, humanoidRootPart3, c, position3
    if not a then
        return nil
    else
        head2 = a:FindFirstChild("Head")
        humanoidRootPart3 = a:FindFirstChild("HumanoidRootPart")
        if humanoidRootPart3 then
            if select(2, ag(humanoidRootPart3.Position)) then
                position3 = ad.value9.CFrame.Position
                c = not ad.value24(humanoidRootPart3, position3)
            end
            return head2
        end
        return head2
    end
end
local function processItems17()
    local a = ad.value1:GetPlayers()
    local b = ipairs(a)
    local c = table.pack(b(a, 0))
    local d = table.unpack(c, 1, c.n)
    local e = {}
    local humanoidRootPart4, f, value8, character3, g, insert
    if not (d == nil) then
        f = d
        local h = {}
        while true do
            value8 = ad.value8
            if c[2] ~= value8 then
                if not (c[2].Team and (ad.value8.Team and c[2].Team == ad.value8.Team)) then
                    character3 = c[2].Character
                    g = character3:FindFirstChildOfClass("Humanoid")
                    humanoidRootPart4 = character3:FindFirstChild("HumanoidRootPart")
                    if g then
                        g = 0 < g.Health and humanoidRootPart4
                    end
                    if g then
                        insert = table.insert
                        h.Character = character3
                        h.Player = table.unpack(c, 2, c.n)
                        insert(e, h)
                        c = table.pack(b(a, f))
                        d = table.unpack(c, 1, c.n)
                        if not (d == nil) then
                            f = d
                            continue
                        end
                    else
                        c = table.pack(b(a, f))
                        d = table.unpack(c, 1, c.n)
                        if d == nil then
                            break
                        else
                            f = d
                            continue
                        end
                    end
                else
                    c = table.pack(b(a, f))
                    d = table.unpack(c, 1, c.n)
                    if d == nil then
                        break
                    else
                        f = d
                        continue
                    end
                end
            else
                c = table.pack(b(a, f))
                d = table.unpack(c, 1, c.n)
                if d == nil then
                    break
                else
                    f = d
                    continue
                end
            end
            return e
        end
    end
    return e
end
local ah
local function computeValue22(a, b)
    local function processItems14()
        local humanoidRootPart5, viewportSize2, x, y, vector22, c, d, e, value11, f, humanoid, g, h, i, j, k, value35, l, m, n, o, p, q
        if not ad.value8.Character then
            return nil, nil
        else
            humanoidRootPart5 = ad.value8.Character:FindFirstChild("HumanoidRootPart")
            if not humanoidRootPart5 then
                return nil, nil
            else
                viewportSize2 = ad.value9.ViewportSize
                x = viewportSize2.X
                y = viewportSize2.Y
                vector22 = Vector2.new(x * 0.5, y * ad.value40)
                c = nil
                d = ad.value38 + 1
                e = nil
                value11 = ad.value11()
                repeat
                    local shouldExit = false
                    if ad.value50 and ad.value50.Character then
                        f = ad.value50.Character
                        humanoid = f:FindFirstChildOfClass("Humanoid")
                        if humanoid and 0 < humanoid.Health then
                            g = ad.value51
                            if g and f == g.Parent then
                                h = humanoidRootPart5.Position
                                i = f:FindFirstChild("HumanoidRootPart") and f.HumanoidRootPart.Position or Vector3.new(0, 0, 0)
                                value35 = ad.value35
                                if (h - i).Magnitude <= value35 and not ad.value36 then
                                    k = g.Position
                                    q = table.pack(ag(k))
                                    if q[2] and (q[1] - vector22).Magnitude <= ad.value38 then
                                        return {
                                            Character = f,
                                            Player = ad.value50,
                                        }, g
                                    else
                                        ad.value50 = nil
                                        ad.value51 = nil
                                        g = a
                                        humanoid = g[1](g, nil, i, table.unpack(q, 1, q.n))
                                        f = ipairs(humanoid)
                                        q = table.pack(f(humanoid, 0))
                                        h = table.unpack(q, 1, q.n)
                                        if not (h == nil) then
                                            g = h
                                            while true do
                                                i = table.unpack(q, 2, q.n)
                                                j = i.Character
                                                k = j.FindFirstChild
                                                l = (humanoidRootPart5.Position - (k(j, "HumanoidRootPart") and j.HumanoidRootPart.Position or Vector3.new(0, 0, 0))).Magnitude
                                                if ad.value35 >= l then
                                                    m = j:FindFirstChild(ad.value34)
                                                    n = ad.value36
                                                    if n then
                                                        i = table.unpack(q, 2, q.n)
                                                        n = not ah(m, i.Player)
                                                    end
                                                    if not n then
                                                        n = m.Position
                                                        q = table.pack(ag(n))
                                                        if table.unpack(q, 2, q.n) then
                                                            o = (table.unpack(q, 1, q.n) - vector22).Magnitude
                                                            p = ad.value38 < o
                                                            if not p and o < d then
                                                                c = i
                                                                d = o
                                                                e = m
                                                            end
                                                        end
                                                        q = table.pack(f(humanoid, g))
                                                        h = table.unpack(q, 1, q.n)
                                                        if not (h == nil) then
                                                            g = h
                                                            continue
                                                        end
                                                    else
                                                        q = table.pack(f(humanoid, g))
                                                        h = table.unpack(q, 1, q.n)
                                                        if h == nil then
                                                            break
                                                        else
                                                            g = h
                                                            continue
                                                        end
                                                    end
                                                else
                                                    q = table.pack(f(humanoid, g))
                                                    h = table.unpack(q, 1, q.n)
                                                    if h == nil then
                                                        break
                                                    else
                                                        g = h
                                                        continue
                                                    end
                                                end
                                                shouldExit = true
                                                break
                                            end
                                            if shouldExit then
                                                break
                                            end
                                        end
                                        if c then
                                            ad.value50 = c.Player
                                            ad.value51 = e
                                            b[1] = value11
                                            return c, e
                                        else
                                            ad.value50 = nil
                                            ad.value51 = nil
                                            return nil, nil
                                        end
                                    end
                                end
                            end
                        end
                        ad.value50 = nil
                        ad.value51 = nil
                    end
                    humanoid = a[1]()
                    f = ipairs(humanoid)
                    q = table.pack(f(humanoid, 0))
                    h = table.unpack(q, 1, q.n)
                    if not (h == nil) then
                        g = h
                        while true do
                            i = table.unpack(q, 2, q.n)
                            j = i.Character
                            k = j.FindFirstChild
                            l = (humanoidRootPart5.Position - (k(j, "HumanoidRootPart") and j.HumanoidRootPart.Position or Vector3.new(0, 0, 0))).Magnitude
                            if ad.value35 >= l then
                                m = j:FindFirstChild(ad.value34)
                                n = ad.value36
                                if n then
                                    i = table.unpack(q, 2, q.n)
                                    n = not ah(m, i.Player)
                                end
                                if not n then
                                    n = m.Position
                                    q = table.pack(ag(n))
                                    if table.unpack(q, 2, q.n) then
                                        o = (table.unpack(q, 1, q.n) - vector22).Magnitude
                                        p = ad.value38 < o
                                        if not p and o < d then
                                            c = i
                                            d = o
                                            e = m
                                        end
                                    end
                                    q = table.pack(f(humanoid, g))
                                    h = table.unpack(q, 1, q.n)
                                    if not (h == nil) then
                                        g = h
                                        continue
                                    end
                                else
                                    q = table.pack(f(humanoid, g))
                                    h = table.unpack(q, 1, q.n)
                                    if h == nil then
                                        break
                                    else
                                        g = h
                                        continue
                                    end
                                end
                            else
                                q = table.pack(f(humanoid, g))
                                h = table.unpack(q, 1, q.n)
                                if h == nil then
                                    break
                                else
                                    g = h
                                    continue
                                end
                            end
                            break
                        end
                    end
                until true
                if c then
                    ad.value50 = c.Player
                    ad.value51 = e
                    b[1] = value11
                    return c, e
                else
                    ad.value50 = nil
                    ad.value51 = nil
                    return nil, nil
                end
            end
        end
    end
    return processItems14
end
local function computeValue23(a, b)
    local function getValue4()
        local value10 = ad.value10()
        local value47
        if value10 - ad.value48 < a[1] then
            value47 = ad.value47
            return ad.value46, value47
        else
            ad.value48 = value10
            if ad.value64() then
                b[1]()
            end
            ad.value46 = nil
            ad.value47 = nil
            return nil, nil
        end
    end
    return getValue4
end
local ai
local function value66Handler()
    local function getHumanoidRootPart3(a, b)
        local c, d, humanoidRootPart6, e, magnitude3, f, g
        if not checkcaller then
            if ad.value32 then
                g = table.pack(ai())
                ad.value45 = table.unpack(g, 1, g.n)
                if ad.value64(table.unpack(g, 4, g.n)) and (g[1] and g[2]) then
                    c = false
                    d = g[2].Position
                    if g[1].Character then
                        humanoidRootPart6 = g[1].Character:FindFirstChild("HumanoidRootPart")
                        d = humanoidRootPart6.Position
                        e = (a - humanoidRootPart6.Position).Magnitude
                        magnitude3 = humanoidRootPart6.Velocity.Magnitude
                        if ad.value41 then
                            f = 0
                            if e <= 50 then
                                f = 4
                            end
                            if ad.value13(1, 100) <= f then
                                c = true
                            end
                        end
                        if not c and 0.5 < magnitude3 then
                            ad.value53 = d
                        end
                    end
                    if not c then
                        e = b.Magnitude
                        b = (d - a).Unit * e
                    end
                end
            else
                ad.value45 = nil
            end
        end
        return ad.value44(a, b)
    end
    if not ad.value43 then
        ad.value44 = hookfunction(Ray.new, getHumanoidRootPart3)
        ad.value43 = true
    end
end
local function updateState11()
    local value44
    if ad.value43 then
        value44 = ad.value44
        hookfunction(Ray.new, value44)
        ad.value43 = false
        ad.value44 = nil
    end
end
local aj
local function value67Handler()
    local function onRenderStepped6(a)
        local b
        local function getHumanoidRootPart2()
            local character4 = ad.value8.Character
            local p = character4
            if character4 then
                p = character4:FindFirstChild("HumanoidRootPart")
            end
            local vector3, x2, q, z
            if p then
                x2 = b.X
                q = p.Position.Y
                z = b.Z
                vector3 = Vector3.new(x2, q, z)
                q = p.Position
                p.CFrame = CFrame.new(q, vector3)
            end
        end
        local c = ad
        local d, e, f, position4, g, h, i, j, k, l, m, value62, n, o
        if not ad.value32 or ad.value33 then
            ad.value49:Disconnect()
            ad.value49 = nil
            return a
        else
            d = aj()
            o = table.pack(ai())
            ad.value45 = table.unpack(o, 1, o.n)
            f = table.unpack(o, 1, o.n)
            e = table.unpack(o, 1, o.n)
            if e then
                c = table.unpack(o, 2, o.n)
                f = c and d
            end
            if f then
                c = table.unpack(o, 2, o.n)
                position4 = c.Position
                b = position4
                e = table.unpack(o, 1, o.n)
                if e.Character then
                    e = table.unpack(o, 1, o.n)
                    g = e.Character:FindFirstChild("HumanoidRootPart")
                    k = g.Position
                    h = (ad.value9.CFrame.Position - k).Magnitude
                    i = g.Velocity.Magnitude
                    if 0 < i then
                        j = h / ad.value42
                        k = ad.value58(h, i)
                        b = position4 + g.Velocity * j * k
                    end
                end
                g = (b - ad.value9.CFrame.Position).Unit
                i = ad.value9.CFrame.Position
                j = ad.value9.CFrame.Position + g
                h = CFrame.new(i, j)
                j = math
                m = ad.value9.FieldOfView
                i = math.atan(j.tan(j.rad(m) / 2) * (ad.value40 - 0.5) * 2)
                j = h * CFrame.Angles(i, 0, 0)
                l = math.clamp
                m = ad.value9.CFrame.LookVector
                if math.acos(l(m:Dot(j.LookVector), -1, 1)) < 0.002 then
                    ad.value9.CFrame = j
                else
                    n = ad
                    k = math.clamp(1 - math.exp(-ad.value39 * 20 * a), 0, 1)
                    l = n.value9.CFrame:Lerp(j, k)
                    n.value9.CFrame = l
                end
                pcall(getHumanoidRootPart2)
                k = ag
                o = table.pack(ag(b))
                l = table.unpack(o, 2, o.n)
                if l then
                    m = (ad.value9.CFrame.Position - b).Magnitude
                    value62 = ad.value62
                    k = table.unpack(o, 1, o.n)
                    value62(k, m)
                    return a, d, e, c, f, position4, b, g, h, i, j, k, l, m
                else
                    ad.value62(nil)
                    return a, d, e, c, f, position4, b, g, h, i, j, k, l
                end
            else
                b = nil
                ad.value62(nil)
                return a, d, e, c, f
            end
        end
    end
    if ad.value49 then
        ad.value49:Disconnect()
        ad.value49 = nil
    else
        ad.value49 = ad.value2.RenderStepped:Connect(onRenderStepped6)
    end
end
local function updateState12()
    local function onRenderStepped5()
        local value32 = ad.value32
        local a, b, c, magnitude4, value622, position5, d
        if not value32 then
            ad.value68:Disconnect()
            ad.value68 = nil
            return
        else
            d = table.pack(ai())
            ad.value45 = table.unpack(d, 1, d.n)
            a = table.unpack(d, 1, d.n)
            b = a
            if b then
                value32 = table.unpack(d, 2, d.n)
                b = value32
            end
            if b then
                b = ag
                value32 = table.unpack(d, 2, d.n)
                c = value32.Position
                d = table.pack(b(c))
                c = table.unpack(d, 2, d.n)
                if c then
                    position5 = value32.Position
                    magnitude4 = (ad.value9.CFrame.Position - position5).Magnitude
                    value622 = ad.value62
                    b = table.unpack(d, 1, d.n)
                    value622(b, magnitude4)
                    return a, value32, b, c, magnitude4
                else
                    ad.value62(nil)
                    return a, value32, b, c
                end
            else
                ad.value62(nil)
                return a, value32
            end
        end
    end
    if ad.value68 then
        ad.value68:Disconnect()
        ad.value68 = nil
    else
        ad.value68 = ad.value2.RenderStepped:Connect(onRenderStepped5)
    end
end
local ak
local function transformValue32(a)
    local function disconnect4(value32, ...)
        ad.value32 = value32
        if value32 then
            ak()
            return value32
        end
        ad.value45 = nil
        ad.value46 = nil
        ad.value47 = nil
        ad.value50 = nil
        ad.value51 = nil
        local b
        if ad.value49 then
            ad.value49:Disconnect()
            ad.value49 = nil
            ad.value68:Disconnect()
            ad.value68 = nil
            ad.value62(nil)
            a[1](select(2, ...))
            return value32
        else
            b = ad
        end
        x4 = b.value68
        if x4 then
            ad.value62(nil)
            a[1](select(2, ...))
            return value32
        end
        if x4 then
            ad.value67(select(2, ...))
            ak(select(2, ...))
            return value32
        end
        ak(select(2, ...))
        return value32
    end
    return disconnect4
end
local function disconnect5(value33, ...)
    ad.value33 = value33
    if ad.value32 then
        ad.value49:Disconnect()
        ad.value49 = nil
        ad.value67(select(2, ...))
        ad.value68:Disconnect()
        ad.value68 = nil
        ak(select(2, ...))
        return value33
    else
        return
    end
end
local function getValue6()
    return nil
end
local function value86Handler()
    return nil
end
local function checkCondition6()
    return false
end
local function performTask4()
end
local function performTask5()
end
local function transformValue33(a)
    local team
    if a == ad.value45 then
        return Color3.fromRGB(0, 255, 0)
    else
        team = a.Team
        if team and team.TeamColor then
            return team.TeamColor.Color
        else
            return Color3.fromRGB(255, 255, 255)
        end
    end
end
local function checkCondition7(a, b)
    local team2 = a.Team
    local team3 = b.Team
    if team2 then
        team2 = team3 and team2 == team3
    end
    if team2 then
        return true
    else
        return false
    end
end
local function transformValue34(a)
    local function checkCondition(b)
        local value82
        if b == ad.value8 then
            return false
        elseif not ad.value88 then
            return false
        else
            value82 = ad.value8
            return not a[1](b, value82)
        end
    end
    return checkCondition
end
local function findChild8(a)
    return a:FindFirstChild("UpperTorso") or a:FindFirstChild("Torso")
end
local function isInstanceOf(a)
    local b, c, d, e, f, name5, g
    if a:IsA("BasePart") then
        b = a.Parent
        while b do
            if not (b:IsA("Accessory") or b:IsA("Tool")) then
                b = b.Parent
                continue
            end
            return false
        end
        c = ipairs(x5)
        d = x5
        g = table.pack(c(d, 0))
        f = table.unpack(g, 1, g.n)
        if not (f == nil) then
            e = f
            while true do
                name5 = a.Name
                if g[2] ~= name5 then
                    g = table.pack(c(d, e))
                    f = table.unpack(g, 1, g.n)
                    if f ~= nil then
                        e = f
                        continue
                    end
                    break
                end
                return true
            end
        end
    end
    return false
end
local function createBoxHandleAdornment(adornee, color3)
    local boxHandleAdornment = Instance.new("BoxHandleAdornment")
    boxHandleAdornment.Size = adornee.Size * 1.01
    boxHandleAdornment.AlwaysOnTop = true
    boxHandleAdornment.ZIndex = 5
    boxHandleAdornment.Transparency = 0.7
    boxHandleAdornment.Color3 = color3
    boxHandleAdornment.Adornee = adornee
    -- BoxHandleAdornment 优先挂 Camera; 无权限时再退回安全 GUI 父级
    local okCamera = pcall(function()
        boxHandleAdornment.Parent = game:GetService("Workspace").CurrentCamera
    end)
    if not okCamera or not boxHandleAdornment.Parent then
        pcall(function()
            boxHandleAdornment.Parent = ad.value7
        end)
    end
    return boxHandleAdornment
end
local al, am, an
local function computeValue24(a, b)
    local function addBillboardGui(c)
        local character5, d, e, f, g, h, i, j, boxes, k
        if not a[1](c) then
            return
        else
            character5 = c.Character
            if character5 then
                local l = {
                    boxes = {},
                }
                d = l
                ad.value91[c] = l
                if not ad.value90 then
                    g = character5:GetDescendants()
                    f = ipairs(g)
                    k = table.pack(f(g, 0))
                    i = table.unpack(k, 1, k.n)
                    if not (i == nil) then
                        h = i
                        while true do
                            if an(table.unpack(k, 2, k.n)) and k[2]:IsA("BasePart") then
                                j = b[1](table.unpack(k, 2, k.n), al(c))
                                boxes = d.boxes
                                table.insert(boxes, j)
                                k = table.pack(f(g, h))
                                i = table.unpack(k, 1, k.n)
                                if not (i == nil) then
                                    h = i
                                    continue
                                end
                            else
                                k = table.pack(f(g, h))
                                i = table.unpack(k, 1, k.n)
                                if i == nil then
                                    break
                                else
                                    h = i
                                    continue
                                end
                            end
                            break
                        end
                    end
                    e = am(character5)
                    f = Instance.new("BillboardGui")
                    g = UDim2.new
                    h = 0
                    i = 6
                else
                    am(character5)
                    return
                end
                f.Size = g(h, i, h, i)
                f.Adornee = e
                f.AlwaysOnTop = true
                f.Parent = ad.value7
                g = Instance.new("Frame", f)
                g.Size = UDim2.new(1, 0, 1, 0)
                g.BackgroundColor3 = al(c)
                g.BorderSizePixel = 0
                Instance.new("UICorner", g).CornerRadius = UDim.new(1, 0)
                h = Instance.new("UIStroke", g)
                h.Color = Color3.fromRGB(0, 0, 0)
                h.Thickness = 1.5
                h.Transparency = 0
                d.dotGui = f
                d.dot = g
                d.stroke = h
                d.chest = e
                return
            end
        end
    end
    return addBillboardGui
end
local function destroy(a)
    local b = ad.value91[a]
    local c, d, e, f, g
    if b then
        d = b.boxes
        c = ipairs(d)
        g = table.pack(c(d, 0))
        f = table.unpack(g, 1, g.n)
        if not (f == nil) then
            e = f
            while true do
                g[2]:Destroy()
                g = table.pack(c(d, e))
                f = table.unpack(g, 1, g.n)
                if f ~= nil then
                    e = f
                    continue
                end
                break
            end
        end
        e = f
        if b.dotGui then
            b.dotGui:Destroy()
            ad.value91[a] = nil
            return a, b
        else
            c = ad.value91
            c[a] = nil
            return a, b, c, nil, e, table.unpack(g, 1, g.n)
        end
    else
        return
    end
end
local ao
local function transformValue35(a)
    local function getPlayers2()
        local value91 = ad.value91
        local b = next(value91, nil)
        local c, d
        if b == nil then
            if ad.value88 then
                ad.value1:GetPlayers()
            else
                return
            end
        else
            d = b
            ao(b)
            while true do
                b = next(value91, d)
                if b ~= nil then
                    d = b
                    ao(b)
                    continue
                end
                break
            end
            d = b
            value91 = ad
            c = ad.value88
            if c then
                ad.value1:GetPlayers()
            else
                return c, value91, d, b, nil
            end
        end
        local e = table.pack(ipairs(ad.value1:GetPlayers()))
        c = table.unpack(e, 1, e.n)
        value91 = table.unpack(e, 2, e.n)
        d = table.unpack(e, 3, e.n)
        e = table.pack(c(value91, d))
        b = table.unpack(e, 1, e.n)
        if not (b == nil) then
            d = b
            while true do
                if a[1](table.unpack(e, 2, e.n)) then
                    ad.value92(table.unpack(e, 2, e.n))
                    e = table.pack(c(value91, d))
                    b = table.unpack(e, 1, e.n)
                    if b == nil then
                        d = b
                    else
                        d = b
                        continue
                    end
                else
                    e = table.pack(c(value91, d))
                    b = table.unpack(e, 1, e.n)
                    if b == nil then
                        break
                    else
                        d = b
                        continue
                    end
                end
                return c, value91, d, table.unpack(e, 1, e.n)
            end
        end
        return c, value91, b, table.unpack(e, 1, e.n)
    end
    return getPlayers2
end
local function transformValue36(a)
    local function updateState10()
        local function transformValue27(b)
            local function getPlayers()
                task.wait(2)
                local c = ad
                local __cont1 = false
                local d, e, f, g
                while true do
                    if c.value88 then
                        c = ad.value1:GetPlayers()
                        d = ipairs(c)
                        g = table.pack(d(c, 0))
                        f = table.unpack(g, 1, g.n)
                        if f == nil then
                            task.wait(2)
                            c = ad
                            continue
                        end
                        e = f
                        while true do
                            if not b[1](table.unpack(g, 2, g.n)) then
                                g = table.pack(d(c, e))
                                f = table.unpack(g, 1, g.n)
                                if f == nil then
                                    break
                                end
                                e = f
                                continue
                            end
                            if not ad.value91[table.unpack(g, 2, g.n)] then
                                ad.value92(table.unpack(g, 2, g.n))
                                g = table.pack(d(c, e))
                                f = table.unpack(g, 1, g.n)
                                if f == nil then
                                    task.wait(2)
                                    c = ad
                                    __cont1 = true
                                    break
                                end
                                e = f
                                continue
                            end
                            g = table.pack(d(c, e))
                            f = table.unpack(g, 1, g.n)
                            if f == nil then
                                break
                            end
                            e = f
                        end
                        if __cont1 then
                            __cont1 = false
                            continue
                        end
                        task.wait(2)
                        c = ad
                        continue
                    end
                    task.wait(2)
                    c = ad
                end
            end
            return getPlayers
        end
        local value93
        if ad.value93 then
            value93 = ad.value93
            task.cancel(value93)
        end
        ad.value93 = task.spawn(transformValue27(a))
    end
    return updateState10
end
local function transformValue37(a)
    local function getHumanoid()
        local b, value912, c, d, e, f, g, value12, h, boxes2, i, j, k, l
        if not ad.value88 then
            return
        else
            b = next
            value912 = ad.value91
            e = next(value912)
            if not (e == nil) then
                while true do
                    if not e or not e.Character then
                        ao(e)
                        e = next(value912, e)
                        if not (e == nil) then
                            continue
                        end
                    else
                        f = e.Character:FindFirstChildOfClass("Humanoid")
                        if not f or f.Health <= 0 then
                            ao(e)
                            e = next(value912, e)
                            if not (e == nil) then
                                continue
                            end
                        else
                            a[1](e)
                            e = next(value912, e)
                            if e == nil then
                                break
                            else
                                continue
                            end
                        end
                    end
                    break
                end
            end
            b = next
            value912 = ad.value91
            l = table.pack(next(value912, nil))
            d = next(value912)
            if not (d == nil) then
                while true do
                    e = l[2].chest
                    f = table.unpack(l, 1, l.n)
                    if e then
                        e = l[2].dotGui
                    end
                    if e then
                        g = 5.5 + (ad.value9.CFrame.Position - l[2].chest.Position).Magnitude / 10000 * 0.003
                        value12 = ad.value12(g, 5.5, 6)
                        l[2].dotGui.Size = UDim2.new(0, value12, 0, value12)
                        if l[2].dot then
                            l[2].dot.BackgroundColor3 = al(f)
                        end
                        if l[2].boxes then
                            boxes2 = l[2].boxes
                            h = ipairs(boxes2)
                            l = table.pack(h(boxes2, 0))
                            j = table.unpack(l, 1, l.n)
                            if not (j == nil) then
                                i = j
                                while true do
                                    if table.unpack(l, 2, l.n) then
                                        k = al(f)
                                        table.unpack(l, 2, l.n).Color3 = k
                                    end
                                    l = table.pack(h(boxes2, i))
                                    j = table.unpack(l, 1, l.n)
                                    if j ~= nil then
                                        i = j
                                        continue
                                    end
                                    break
                                end
                            end
                            d = next(value912, d)
                            if d == nil then
                                c = d
                            else
                                continue
                            end
                        else
                            d = next(value912, d)
                            if d == nil then
                                break
                            else
                                continue
                            end
                        end
                    else
                        d = next(value912, d)
                        if d == nil then
                            break
                        else
                            continue
                        end
                    end
                    return b, value912, c, table.unpack(l, 1, l.n)
                end
            end
            return b, value912, d, next(value912)
        end
    end
    return getHumanoid
end
local function processItems18()
    local a, b, c, d, e
    if ad.value8.Character then
        b = ad.value8.Character:GetChildren()
        a = ipairs(b)
        e = table.pack(a(b, 0))
        d = table.unpack(e, 1, e.n)
        if not (d == nil) then
            c = d
            while true do
                if not e[2]:FindFirstChild("ToolName") then
                    e = table.pack(a(b, c))
                    d = table.unpack(e, 1, e.n)
                    if d ~= nil then
                        c = d
                        continue
                    end
                    break
                end
                return table.unpack(e, 2, e.n).ToolName.Value
            end
        end
    end
    return nil
end
local function transformValue38(a)
    local function processItems13()
        local position6, b, c, d, e, f, g, value83, humanoidRootPart7, magnitude5, character6, h, i
        if not ad.value8.Character or not ad.value8.Character:FindFirstChild("HumanoidRootPart") then
            return nil
        else
            position6 = ad.value8.Character.HumanoidRootPart.Position
            b = nil
            c = a[1] + 1
            e = ad.value1:GetPlayers()
            d = ipairs(e)
            i = table.pack(d(e, 0))
            g = table.unpack(i, 1, i.n)
            if not (g == nil) then
                f = g
                local j = {}
                while true do
                    value83 = ad.value8
                    if i[2] ~= value83 and i[2].Character then
                        if not (i[2].Team and ad.value8.Team == i[2].Team) then
                            i[2].Character:FindFirstChild("Humanoid")
                            humanoidRootPart7 = i[2].Character:FindFirstChild("HumanoidRootPart")
                            magnitude5 = (humanoidRootPart7.Position - position6).Magnitude
                            if magnitude5 <= a[1] and magnitude5 < c then
                                character6 = i[2].Character
                                c = magnitude5
                                h = j
                                j.Player = table.unpack(i, 2, i.n)
                                h.Character = character6
                                h.RootPart = humanoidRootPart7
                                b = h
                            end
                        end
                    end
                    i = table.pack(d(e, f))
                    g = table.unpack(i, 1, i.n)
                    if g ~= nil then
                        f = g
                        continue
                    end
                    break
                end
            end
            return b
        end
    end
    return processItems13
end
local ap
local function transformValue39(a)
    local function getHumanoidRootPart(b)
        local c, d
        local function fireServer()
            local position7 = d.Position
            local e = ad.value8.Character[c]
            local requestDamage = ad.value5.Requests.RequestDamage
            local f = {}
            f[1] = unpack({
                [1] = d,
                [2] = position7,
                [3] = e,
                [4] = "Melee",
            })
            requestDamage:FireServer(ap(f))
            return position7, e, requestDamage, f
        end
        c = not b
        if not c then
            d = b.Character
            c = not d
        end
        if c then
            c = false
            return false
        else
            d = a
            c = a[1]()
            d = not c or not ad.value8.Character:FindFirstChild(c)
            if d then
                d = false
                return false
            else
                d = b.Character
                d = d:FindFirstChild("HumanoidRootPart")
                d = b.Character
                d = d:FindFirstChild("Torso")
                return false
            end
        end
    end
    return getHumanoidRootPart
end
local aq
local function transformValue40(a)
    local function updateState9()
        local function transformValue26(b)
            local function updateState8()
                local value112, value98, c, d
                if not b[1] then
                    ad.value95:Disconnect()
                    ad.value95 = nil
                    return
                else
                    ad.value8.Character:FindFirstChild("HumanoidRootPart")
                    value112 = ad.value11()
                    if value112 - ad.value97 >= 0.1 then
                        ad.value97 = value112
                        value98 = ad.value98()
                        c = value98
                        if c then
                            d = ad
                            c = d.value94 <= value112 - d.value96
                        end
                        if c then
                            c = aq(value98)
                        end
                        if c then
                            ad.value96 = value112
                        end
                        return
                    end
                end
            end
            return updateState8
        end
        if ad.value95 then
            ad.value95:Disconnect()
            ad.value95 = nil
        end
        ad.value95 = ad.value2.RenderStepped:Connect(transformValue26(a))
    end
    return updateState9
end
local function transformValue41(a)
    local function disconnect3()
        a[1] = false
        if ad.value95 then
            ad.value95:Disconnect()
            ad.value95 = nil
        end
    end
    return disconnect3
end
local function processItems19()
    local a = ad.value1:GetPlayers()
    local b = ipairs(a)
    local c = table.pack(b(a, 0))
    local d = table.unpack(c, 1, c.n)
    local e = {}
    local f, h
    if not (d == nil) then
        f = d
        while true do
            h = ad.value8
            if c[2] ~= h and (c[2].Character and c[2].Character:FindFirstChild("HumanoidRootPart")) then
                h = c[2].Character:FindFirstChild("Humanoid")
                if h and 0 < h.Health then
                    if not (c[2].Team and ad.value8.Team == c[2].Team) then
                        table.insert(e, table.unpack(c, 2, c.n))
                        c = table.pack(b(a, f))
                        d = table.unpack(c, 1, c.n)
                        if not (d == nil) then
                            f = d
                            continue
                        end
                    else
                        c = table.pack(b(a, f))
                        d = table.unpack(c, 1, c.n)
                        if d == nil then
                            break
                        else
                            f = d
                            continue
                        end
                    end
                else
                    c = table.pack(b(a, f))
                    d = table.unpack(c, 1, c.n)
                    if d == nil then
                        break
                    else
                        f = d
                        continue
                    end
                end
            else
                c = table.pack(b(a, f))
                d = table.unpack(c, 1, c.n)
                if d == nil then
                    break
                else
                    f = d
                    continue
                end
            end
            return e
        end
    end
    return e
end
local function transformValue42(a)
    local function connectEvents4(value100)
        local function transformValue25(b)
            local function getValue3()
                local c = not ad.value99 or not ad.value100
                local humanoidRootPart8, humanoidRootPart9, d, e, vector32, f, g, h
                if c then
                    ad.value99 = false
                    if ad.value101 then
                        ad.value101:Disconnect()
                        ad.value101 = nil
                        return c
                    else
                        return
                    end
                elseif not ad.value8.Character then
                    return
                else
                    humanoidRootPart8 = ad.value8.Character:FindFirstChild("HumanoidRootPart")
                    humanoidRootPart9 = ad.value100.Character:FindFirstChild("HumanoidRootPart")
                    if not (not humanoidRootPart8 or not humanoidRootPart9) then
                        g = ad
                        d = math.sin(1700000000 * g.value103) * g.value102
                        f = -b[1]
                        e = humanoidRootPart9.CFrame.LookVector * f
                        vector32 = Vector3.new(0, d, 0)
                        g = humanoidRootPart9.Position + e + vector32
                        h = humanoidRootPart9.Position + vector32
                        humanoidRootPart8.CFrame = CFrame.new(g, h)
                        return
                    end
                end
            end
            return getValue3
        end
        if not (not value100 or not value100.Character) then
            ad.value100 = value100
            ad.value99 = true
            ad.value101 = ad.value2.RenderStepped:Connect(transformValue25(a))
            return
        end
    end
    return connectEvents4
end
local function disconnect6()
    ad.value99 = false
    ad.value100 = nil
    if ad.value101 then
        ad.value101:Disconnect()
        ad.value101 = nil
    end
end
local function runProtected2(a, b)
    local function tryOperation5()
        return require(ad.value5.ToolData[a])
    end
    local c = table.pack(pcall(tryOperation5))
    local d
    if c[1] then
        d = table.unpack(c, 2, c.n)
        if not ad.value105[a] then
            local e = {
                ReloadWalkSpeed = d.Properties.ReloadWalkSpeed,
                PresentWalkSpeed = d.Properties.PresentWalkSpeed,
                MakeReadyWalkSpeed = d.Properties.MakeReadyWalkSpeed,
            }
            ad.value105[a] = e
        end
        d.Properties.ReloadWalkSpeed = b
        d.Properties.PresentWalkSpeed = b
        d.Properties.MakeReadyWalkSpeed = b
        return
    else
        table.unpack(c, 1, c.n)
        return a, b, table.unpack(c, 1, c.n)
    end
end
local function runProtected3(a)
    local function tryOperation4()
        return require(ad.value5.ToolData[a])
    end
    local b, c, d
    if ad.value105[a] then
        d = table.pack(pcall(tryOperation4))
        table.unpack(d, 1, d.n)
        b = table.unpack(d, 2, d.n)
        c = ad.value105[a].ReloadWalkSpeed
        b.Properties.ReloadWalkSpeed = c
        c = ad.value105[a].PresentWalkSpeed
        b.Properties.PresentWalkSpeed = c
        c = ad.value105[a].MakeReadyWalkSpeed
        b.Properties.MakeReadyWalkSpeed = c
        return
    end
end
local function computeValue25(a, b)
    local function processItems12(c)
        local d, e, f, g, h, i
        d = {
            [1] = "Musket",
            [2] = "Musketoon",
            [3] = "Rifle",
            [4] = "SkirMusket",
            [5] = "OfficerPistol",
            [6] = "CavalryPistol",
        }
        if c then
            e = ipairs(d)
            f = d
            i = table.pack(e(f, 0))
            h = table.unpack(i, 1, i.n)
            if not (h == nil) then
                g = h
                while true do
                    a[1](i[2], 16)
                    i = table.pack(e(f, g))
                    h = table.unpack(i, 1, i.n)
                    if h ~= nil then
                        g = h
                        continue
                    end
                    break
                end
            end
        else
            e = ipairs(d)
            f = d
            i = table.pack(e(f, 0))
            h = table.unpack(i, 1, i.n)
            if not (h == nil) then
                g = h
                while true do
                    b[1](table.unpack(i, 2, i.n))
                    i = table.pack(e(f, g))
                    h = table.unpack(i, 1, i.n)
                    if h ~= nil then
                        g = h
                        continue
                    end
                    break
                end
            end
        end
        return c, {
            [1] = "Musket",
            [2] = "Musketoon",
            [3] = "Rifle",
            [4] = "SkirMusket",
            [5] = "OfficerPistol",
            [6] = "CavalryPistol",
        }, e, f, h, table.unpack(i, 1, i.n)
    end
    return processItems12
end
-- 换弹钩子: ad.value107 = 换弹倍率(1=原速, 越大越快, 默认1.2);
-- 游戏内 DetermineAnimationSpeedBuffCoefficient 返回"动画时长系数"
-- (1=原速, <1=更快), 故钩子返回 1/倍率。
-- 关闭时还原游戏原始函数(仅当环境里仍是本钩子时才还原, 防误覆盖新环境);
-- 钩子为共享引用, 重钩幂等, 原件只在"当前函数不是本钩子"时刷新(换武器后环境重建)
local A1ReloadOrigFn = nil
local function A1ReloadHookFn()
    local m = tonumber(ad.value107) or 1
    if m < 0.1 then m = 0.1 end
    return 1 / m
end

local function connectEvents7()
    local function findChild4()
        local c = ad.value8.Character and ad.value8.Character:FindFirstChild("FirearmHandler")
        local d
        if c then
            -- getsenv 在 RenderStepped 循环内被调用, 必须 pcall(防角色重生瞬间报错刷屏)
            local okGet, env = pcall(getsenv, c)
            d = okGet and env or nil
            if d and d.DetermineAnimationSpeedBuffCoefficient then
                local cur = d.DetermineAnimationSpeedBuffCoefficient
                if cur ~= A1ReloadHookFn and type(cur) == "function" then
                    A1ReloadOrigFn = cur -- 刷新原始函数(换武器/重装后环境会重建)
                end
                d.DetermineAnimationSpeedBuffCoefficient = A1ReloadHookFn
            end
        end
    end
    local a
    local function onRenderStepped4()
        if ad.value106 then
            a()
        end
    end
    a = ad.value108
    local b
    if a then
        -- 关闭: 断开重钩轮询 + 还原游戏原始函数
        a = ad.value108
        b = a
        a = a.Disconnect
        a(b)
        local c = ad.value8.Character and ad.value8.Character:FindFirstChild("FirearmHandler")
        if c then
            local okGet, env = pcall(getsenv, c)
            if okGet and env and A1ReloadOrigFn
                and env.DetermineAnimationSpeedBuffCoefficient == A1ReloadHookFn then
                env.DetermineAnimationSpeedBuffCoefficient = A1ReloadOrigFn
            end
        end
        a = not ad.value106
        return
    else
        a = findChild4
        findChild4()
        ad.value108 = ad.value2.RenderStepped:Connect(onRenderStepped4)
        return a
    end
end
local function findChild9()
    local function getValue()
        return 0
    end
    local a = ad.value8.Character and ad.value8.Character:FindFirstChild("FirearmHandler")
    local b, increasedAccuracy
    if a then
        -- getsenv 对非 LocalScript/已销毁脚本会报错, pcall 包裹
        local okGet, env = pcall(getsenv, a)
        b = okGet and env or nil
        if b and b.DetermineAccuracyBuffCoefficient then
            b.DetermineAccuracyBuffCoefficient = getValue
            increasedAccuracy = ad.value19.IncreasedAccuracy
            ad.value26("来福级准度已启用", increasedAccuracy)
            return a, b
        end
    end
    pcall(function()
        ad.value26(ad.value19.NoWeapon, ad.value19.Error)
    end)
end
local function runProtected4()
    local function tryOperation2()
        return require(ad.value5.ArtilleryData.FieldGun)
    end
    local function tryOperation3()
        return require(ad.value5.ArtilleryData.Howitzer)
    end
    local a, b, c, d, e
    if not ad.value109 then
        return
    else
        b = tryOperation2
        e = table.pack(pcall(tryOperation2))
        table.unpack(e, 1, e.n)
        a = table.unpack(e, 1, e.n)
        e = table.pack(pcall(tryOperation3))
        if table.unpack(e, 1, e.n) then
            c = table.unpack(e, 2, e.n)
            d = ad.value110 / 500
            c.Properties.TurnSpeed = d
            c.Properties.Shell = true
            d = ad.value110
            c.Properties.MaxInclineAngle = d
            return
        else
            table.unpack(e, 1, e.n)
            return a, b, table.unpack(e, 1, e.n)
        end
    end
end
local function value115Handler(a)
    local character7 = ad.value8.Character
    local cavalryMeleeWeaponHandler, b, c, d, toolName, e, f, g, animations, h, i, j, k, l, m, n, o, p, q, r, s, t, u, v, w, x, y
    if character7 then
        character7:FindFirstChild("MeleeWeaponHandler")
        cavalryMeleeWeaponHandler = character7:FindFirstChild("CavalryMeleeWeaponHandler")
        if not (not cavalryMeleeWeaponHandler or not cavalryMeleeWeaponHandler:IsA("LocalScript")) then
            y = table.pack(pcall(getsenv, cavalryMeleeWeaponHandler))
            b = table.unpack(y, 1, y.n)
            d = not b or not y[2]
            if d then
                return a, character7, cavalryMeleeWeaponHandler, table.unpack(y, 1, y.n)
            else
                c = table.unpack(y, 2, y.n)
                toolName = c.ToolName
                if not toolName then
                    return a, character7, cavalryMeleeWeaponHandler, table.unpack(y, 1, y.n)
                else
                    -- require 模块加载失败会报错, pcall 包裹(与 runProtected2/4 一致)
                    local okReq, toolData = pcall(require, ad.value5.ToolData[toolName])
                    e = okReq and toolData or nil
                    if not e or not e.Animations then
                        return a, character7, cavalryMeleeWeaponHandler, table.unpack(y, 1, y.n)
                    elseif a then
                        if not ad.value113[toolName] then
                            ad.value113[toolName] = {}
                            g = e.Animations
                            f = pairs(g)
                            y = table.pack(f(g, nil))
                            if not (table.unpack(y, 1, y.n) == nil) then
                                j = table.unpack(y, 1, y.n)
                                ad.value113[toolName][j] = {}
                                l = table.unpack(y, 2, y.n)
                                y = table.pack(ipairs(l))
                                local z = {}
                                local ct = {}
                                local cu = {}
                                while true do
                                    k = ipairs(l)
                                    y = table.pack(k(l, 0))
                                    n = table.unpack(y, 1, y.n)
                                    if not (n == nil) then
                                        m = n
                                        while true do
                                            p = table.unpack(y, 1, y.n)
                                            ad.value113[toolName][j][p] = ct
                                            r = table.unpack(y, 2, y.n)
                                            q = ipairs(r)
                                            y = table.pack(q(r, 0))
                                            t = table.unpack(y, 1, y.n)
                                            if not (t == nil) then
                                                s = t
                                                while true do
                                                    v = ad.value113[toolName][j][p]
                                                    w = table.unpack(y, 2, y.n).Duration
                                                    x = table.unpack(y, 2, y.n).Wait
                                                    cu.Duration = w
                                                    cu.Wait = x
                                                    v[table.unpack(y, 1, y.n)] = cu
                                                    y = table.pack(q(r, s))
                                                    t = table.unpack(y, 1, y.n)
                                                    if t ~= nil then
                                                        s = t
                                                        continue
                                                    end
                                                    break
                                                end
                                            end
                                            y = table.pack(k(l, m))
                                            n = table.unpack(y, 1, y.n)
                                            if n ~= nil then
                                                m = n
                                                continue
                                            end
                                            break
                                        end
                                    end
                                    y = table.pack(f(g, j))
                                    if not (table.unpack(y, 1, y.n) == nil) then
                                        j = table.unpack(y, 1, y.n)
                                        ad.value113[toolName][j] = z
                                        l = table.unpack(y, 2, y.n)
                                        y = table.pack(ipairs(l))
                                        continue
                                    end
                                    break
                                end
                            end
                            f = pairs
                            g = next
                            animations = e.Animations
                            y = table.pack(g(animations, nil))
                            i = table.unpack(y, 1, y.n)
                            if not (i == nil) then
                                h = i
                                while true do
                                    k = table.unpack(y, 1, y.n)
                                    l = ad.value15(k, "Ready")
                                    if not l then
                                        m = not ad.value15(k, "Attack")
                                        l = ad.value15(k, "End")
                                    end
                                    if l then
                                        f = ipairs
                                        n = table.unpack(y, 2, y.n)
                                        y = table.pack(f(n))
                                        while true do
                                            m = table.unpack(y, 1, y.n)
                                            n = table.unpack(y, 2, y.n)
                                            o = table.unpack(y, 3, y.n)
                                            y = table.pack(m(n, o))
                                            p = table.unpack(y, 1, y.n)
                                            if not (p == nil) then
                                                o = p
                                                while true do
                                                    f = ipairs
                                                    s = table.unpack(y, 2, y.n)
                                                    r = ipairs(s)
                                                    y = table.pack(r(s, 0))
                                                    u = table.unpack(y, 1, y.n)
                                                    if not (u == nil) then
                                                        t = u
                                                        while true do
                                                            if table.unpack(y, 2, y.n).Duration then
                                                                f = "Duration"
                                                                w = table.unpack(y, 2, y.n).Duration / 1 -- 一次性除法停用, 由 A1Swing 模块接管(可重入+可还原)
                                                                table.unpack(y, 2, y.n).Duration = w
                                                            end
                                                            if table.unpack(y, 2, y.n).Wait then
                                                                f = "Wait"
                                                                w = table.unpack(y, 2, y.n).Wait / 1 -- 一次性除法停用, 由 A1Swing 模块接管
                                                                table.unpack(y, 2, y.n).Wait = w
                                                            end
                                                            y = table.pack(r(s, t))
                                                            u = table.unpack(y, 1, y.n)
                                                            if u ~= nil then
                                                                t = u
                                                                continue
                                                            end
                                                            break
                                                        end
                                                    end
                                                    y = table.pack(m(n, o))
                                                    p = table.unpack(y, 1, y.n)
                                                    if p ~= nil then
                                                        o = p
                                                        continue
                                                    end
                                                    break
                                                end
                                            end
                                            y = table.pack(g(animations, h))
                                            i = table.unpack(y, 1, y.n)
                                            if i == nil then
                                                return a, character7, cavalryMeleeWeaponHandler, b, c, d, toolName, e, f, g, animations, i, table.unpack(y, 1, y.n)
                                            else
                                                h = i
                                                k = table.unpack(y, 1, y.n)
                                                l = ad.value15(k, "Ready")
                                                if not l then
                                                    m = not ad.value15(k, "Attack")
                                                    l = ad.value15(k, "End")
                                                end
                                                if l then
                                                    f = ipairs
                                                    n = table.unpack(y, 2, y.n)
                                                    y = table.pack(f(n))
                                                    continue
                                                end
                                                break
                                            end
                                        end
                                        y = table.pack(g(animations, h))
                                        i = table.unpack(y, 1, y.n)
                                        if i == nil then
                                            return a, character7, cavalryMeleeWeaponHandler, b, c, d, toolName, e, f, g, animations, i, table.unpack(y, 1, y.n)
                                        else
                                            h = i
                                            continue
                                        end
                                    end
                                    i = next
                                    j = animations
                                    h = next(j, h)
                                    if h == nil then
                                        return a, character7, cavalryMeleeWeaponHandler, b, c, d, toolName, e, f, g, animations, h, i, j
                                    else
                                        k = h
                                        l = ad.value15(k, "Ready")
                                        if not l then
                                            m = not ad.value15(k, "Attack")
                                            l = ad.value15(k, "End")
                                        end
                                        if l then
                                        j = j[k]
                                            f = ipairs
                                            y = table.pack(ipairs(j))
                                            while true do
                                                m = ipairs(j)
                                                n = j
                                                y = table.pack(m(n, 0))
                                                p = table.unpack(y, 1, y.n)
                                                if not (p == nil) then
                                                    o = p
                                                    while true do
                                                        f = ipairs
                                                        s = table.unpack(y, 2, y.n)
                                                        r = ipairs(s)
                                                        y = table.pack(r(s, 0))
                                                        u = table.unpack(y, 1, y.n)
                                                        if not (u == nil) then
                                                            t = u
                                                            while true do
                                                                if table.unpack(y, 2, y.n).Duration then
                                                                    f = "Duration"
                                                                    w = table.unpack(y, 2, y.n).Duration / 1 -- 一次性除法停用, 由 A1Swing 模块接管(可重入+可还原)
                                                                    table.unpack(y, 2, y.n).Duration = w
                                                                end
                                                                if table.unpack(y, 2, y.n).Wait then
                                                                    f = "Wait"
                                                                    w = table.unpack(y, 2, y.n).Wait / 1 -- 一次性除法停用, 由 A1Swing 模块接管
                                                                    table.unpack(y, 2, y.n).Wait = w
                                                                end
                                                                y = table.pack(r(s, t))
                                                                u = table.unpack(y, 1, y.n)
                                                                if u ~= nil then
                                                                    t = u
                                                                    continue
                                                                end
                                                                break
                                                            end
                                                        end
                                                        y = table.pack(m(n, o))
                                                        p = table.unpack(y, 1, y.n)
                                                        if p ~= nil then
                                                            o = p
                                                            continue
                                                        end
                                                        break
                                                    end
                                                end
                                                y = table.pack(g(animations, h))
                                                i = table.unpack(y, 1, y.n)
                                                if i == nil then
                                                    return a, character7, cavalryMeleeWeaponHandler, b, c, d, toolName, e, f, g, animations, i, table.unpack(y, 1, y.n)
                                                else
                                                    h = i
                                                    k = table.unpack(y, 1, y.n)
                                                    l = ad.value15(k, "Ready")
                                                    if not l then
                                                        m = not ad.value15(k, "Attack")
                                                        l = ad.value15(k, "End")
                                                    end
                                                    if l then
                                                        f = ipairs
                                                        n = table.unpack(y, 2, y.n)
                                                        y = table.pack(f(n))
                                                        continue
                                                    end
                                                    break
                                                end
                                            end
                                            y = table.pack(g(animations, h))
                                            i = table.unpack(y, 1, y.n)
                                            if i == nil then
                                                return a, character7, cavalryMeleeWeaponHandler, b, c, d, toolName, e, f, g, animations, i, table.unpack(y, 1, y.n)
                                            else
                                                h = i
                                                continue
                                            end
                                        end
                                        y = table.pack(g(animations, h))
                                        i = table.unpack(y, 1, y.n)
                                        if i ~= nil then
                                            h = i
                                            continue
                                        end
                                        break
                                    end
                                end
                            end
                        else
                            f = pairs
                            g = pairs(animations)
                            y = table.pack(g(animations, nil))
                            i = table.unpack(y, 1, y.n)
                            if not (i == nil) then
                                h = i
                                local __cont2 = false
                                local __brk3 = false
                                while true do
                                    k = table.unpack(y, 1, y.n)
                                    l = ad.value15(k, "Ready")
                                    if not l then
                                        m = not ad.value15(k, "Attack")
                                        l = ad.value15(k, "End")
                                    end
                                    if l then
                                        f = ipairs
                                        j = table.unpack(y, 2, y.n)
                                        y = table.pack(f(j))
                                        m = table.unpack(y, 1, y.n)
                                        n = table.unpack(y, 2, y.n)
                                        o = table.unpack(y, 3, y.n)
                                        y = table.pack(m(n, o))
                                        p = table.unpack(y, 1, y.n)
                                        if not (p == nil) then
                                            o = p
                                            while true do
                                                f = ipairs
                                                s = table.unpack(y, 2, y.n)
                                                r = ipairs(s)
                                                y = table.pack(r(s, 0))
                                                u = table.unpack(y, 1, y.n)
                                                if not (u == nil) then
                                                    t = u
                                                    while true do
                                                        if table.unpack(y, 2, y.n).Duration then
                                                            f = "Duration"
                                                            w = table.unpack(y, 2, y.n).Duration / 1 -- 一次性除法停用, 由 A1Swing 模块接管(可重入+可还原)
                                                            table.unpack(y, 2, y.n).Duration = w
                                                        end
                                                        if table.unpack(y, 2, y.n).Wait then
                                                            f = "Wait"
                                                            w = table.unpack(y, 2, y.n).Wait / 1 -- 一次性除法停用, 由 A1Swing 模块接管
                                                            table.unpack(y, 2, y.n).Wait = w
                                                        end
                                                        y = table.pack(r(s, t))
                                                        u = table.unpack(y, 1, y.n)
                                                        if u ~= nil then
                                                            t = u
                                                            continue
                                                        end
                                                        break
                                                    end
                                                end
                                                y = table.pack(m(n, o))
                                                p = table.unpack(y, 1, y.n)
                                                if p ~= nil then
                                                    o = p
                                                    continue
                                                end
                                                break
                                            end
                                        end
                                        y = table.pack(g(animations, h))
                                        i = table.unpack(y, 1, y.n)
                                        if i == nil then
                                            return a, character7, cavalryMeleeWeaponHandler, b, c, d, toolName, e, f, g, animations, i, table.unpack(y, 1, y.n)
                                        else
                                            h = i
                                            continue
                                        end
                                    end
                                    y = table.pack(next(animations, h))
                                    i = table.unpack(y, 1, y.n)
                                    if i == nil then
                                        return a, character7, cavalryMeleeWeaponHandler, b, c, d, toolName, e, f, g, animations, i, table.unpack(y, 1, y.n)
                                    else
                                        h = i
                                        while true do
                                            k = table.unpack(y, 1, y.n)
                                            l = ad.value15(k, "Ready")
                                            if not l then
                                                m = not ad.value15(k, "Attack")
                                                l = ad.value15(k, "End")
                                            end
                                            if l then
                                                f = ipairs
                                                j = table.unpack(y, 2, y.n)
                                                y = table.pack(f(j))
                                                m = table.unpack(y, 1, y.n)
                                                n = table.unpack(y, 2, y.n)
                                                o = table.unpack(y, 3, y.n)
                                                y = table.pack(m(n, o))
                                                p = table.unpack(y, 1, y.n)
                                                if not (p == nil) then
                                                    o = p
                                                    while true do
                                                        f = ipairs
                                                        s = table.unpack(y, 2, y.n)
                                                        r = ipairs(s)
                                                        y = table.pack(r(s, 0))
                                                        u = table.unpack(y, 1, y.n)
                                                        if not (u == nil) then
                                                            t = u
                                                            while true do
                                                                if table.unpack(y, 2, y.n).Duration then
                                                                    f = "Duration"
                                                                    w = table.unpack(y, 2, y.n).Duration / 1 -- 一次性除法停用, 由 A1Swing 模块接管(可重入+可还原)
                                                                    table.unpack(y, 2, y.n).Duration = w
                                                                end
                                                                if table.unpack(y, 2, y.n).Wait then
                                                                    f = "Wait"
                                                                    w = table.unpack(y, 2, y.n).Wait / 1 -- 一次性除法停用, 由 A1Swing 模块接管
                                                                    table.unpack(y, 2, y.n).                                                                          Wait = w
                                                                end
                                                                y = table.pack(r(s, t))
                                                                u = table.unpack(y, 1, y.n)
                                                                if u ~= nil then
                                                                    t = u
                                                                    continue
                                                                end
                                                                break
                                                            end
                                                        end
                                                        y = table.pack(m(n, o))
                                                        p = table.unpack(y, 1, y.n)
                                                        if p ~= nil then
                                                            o = p
                                                            continue
                                                        end
                                                        break
                                                    end
                                                end
                                                y = table.pack(g(animations, h))
                                                i = table.unpack(y, 1, y.n)
                                                if i == nil then
                                                    return a, character7, cavalryMeleeWeaponHandler, b, c, d, toolName, e, f, g, animations, i, table.unpack(y, 1, y.n)
                                                else
                                                    h = i
                                                    __cont2 = true
                                                    break
                                                end
                                            end
                                            i = next
                                            j = animations
                                            h = next(j, h)
                                            if h == nil then
                                                return a, character7, cavalryMeleeWeaponHandler, b, c, d, toolName, e, f, g, animations, h, i, j
                                            else
                                                k = h
                                                l = ad.value15(k, "Ready")
                                                if not l then
                                                    m = not ad.value15(k, "Attack")
                                                    l = ad.value15(k, "End")
                                                end
                                                if l then
                                                    break
                                                end
                                                i = next(j, h)
                                                if i ~= nil then
                                                    h = i
                                                    continue
                                                end
                                                __brk3 = true
                                                break
                                            end
                                        end
                                        if __cont2 then
                                            __cont2 = false
                                            continue
                                        end
                                        if __brk3 then
                                            break
                                        end
                                        j = j[k]
                                        f = ipairs
                                        m = ipairs(j)
                                        n = j
                                        y = table.pack(m(n, 0))
                                        p = table.unpack(y, 1, y.n)
                                        if not (p == nil) then
                                            o = p
                                            while true do
                                                f = ipairs
                                                table.unpack(y, 2, y.n)
                                                r = ipairs(s)
                                                y = table.pack(r(s, 0))
                                                u = table.unpack(y, 1, y.n)
                                                if not (u == nil) then
                                                    t = u
                                                    while true do
                                                        if table.unpack(y, 2, y.n).Duration then
                                                            f = "Duration"
                                                            w = table.unpack(y, 2, y.n).Duration / 1 -- 一次性除法停用, 由 A1Swing 模块接管(可重入+可还原)
                                                            table.unpack(y, 2, y.n).Duration = w
                                                        end
                                                        if table.unpack(y, 2, y.n).Wait then
                                                            f = "Wait"
                                                            w = table.unpack(y, 2, y.n).Wait / 1 -- 一次性除法停用, 由 A1Swing 模块接管
                                                            table.unpack(y, 2, y.n).Wait = w
                                                        end
                                                        y = table.pack(r(s, t))
                                                        u = table.unpack(y, 1, y.n)
                                                        if u ~= nil then
                                                            t = u
                                                            continue
                                                        end
                                                        break
                                                    end
                                                end
                                                y = table.pack(m(n, o))
                                                p = table.unpack(y, 1, y.n)
                                                if p ~= nil then
                                                    o = p
                                                    continue
                                                end
                                                break
                                            end
                                        end
                                        y = table.pack(g(animations, h))
                                        i = table.unpack(y, 1, y.n)
                                        h = i
                                    end
                                end
                            end
                        end
                        return a, character7, cavalryMeleeWeaponHandler, b, c, d, toolName, e, f, g, animations, i, table.unpack(y, 1, y.n)
                    else
                        return a, character7, cavalryMeleeWeaponHandler, table.unpack(y, 1, y.n)
                    end
                end
            end
        end
    end
end
local function updateState13()
    local function backgroundTask6()
        local function tryOperation()
            ad.value115(true)
        end
        local a
        if ad.value111 then
            task.wait(2)
            a = ad
            while true do
                if a.value111 then
                    pcall(tryOperation)
                end
                if ad.value111 then
                    task.wait(2)
                    a = ad
                    continue
                end
                break
            end
        end
    end
    local value114
    if ad.value114 then
        value114 = ad.value114
        task.cancel(value114)
        ad.value114 = nil
    else
        ad.value114 = task.spawn(backgroundTask6)
    end
end
local function updateState14()
    local value1142
    if ad.value114 then
        value1142 = ad.value114
        task.cancel(value1142)
        ad.value114 = nil
    end
end
local function findChild10()
    local character8 = ad.value8.Character
    local a
    if not character8 then
        return false
    else
        a = character8:FindFirstChild("MeleeWeaponHandler") ~= nil
        return character8:FindFirstChild("CavalryMeleeWeaponHandler") ~= nil
    end
end
local function processItems20()
    local a = ad.value1:GetPlayers()
    local b = ipairs(a)
    local c = table.pack(b(a, 0))
    local d = table.unpack(c, 1, c.n)
    local e = {}
    local f, g, humanoid2, h, head3, insert2, i
    if not (d == nil) then
        f = d
        local j = {}
        while true do
            g = ad.value8
            if c[2] ~= g then
                g = ad.value117 and (ad.value8.Team and c[2].Team == ad.value8.Team)
                if not g and c[2].Character then
                    humanoid2 = c[2].Character:FindFirstChildOfClass("Humanoid")
                    if humanoid2 and 0 < humanoid2.Health then
                        h = c[2].Character:FindFirstChild("HumanoidRootPart")
                        head3 = c[2].Character:FindFirstChild("Head")
                        insert2 = table.insert
                        -- 混淆器把条目表提到循环外共用(i=j),
                        -- 列表所有元素指向同一张表 -> 只剩最后一个玩家的数据,
                        -- 命中框实际只扩最后一名玩家。改为每条目独立建表。
                        i = {Character = c[2].Character, RootPart = h, Head = head3}
                        insert2(e, i)
                        c = table.pack(b(a, f))
                        d = table.unpack(c, 1, c.n)
                        if not (d == nil) then
                            f = d
                            continue
                        end
                    else
                        c = table.pack(b(a, f))
                        d = table.unpack(c, 1, c.n)
                        if d == nil then
                            break
                        else
                            f = d
                            continue
                        end
                    end
                else
                    c = table.pack(b(a, f))
                    d = table.unpack(c, 1, c.n)
                    if d == nil then
                        break
                    else
                        f = d
                        continue
                    end
                end
            else
                c = table.pack(b(a, f))
                d = table.unpack(c, 1, c.n)
                if d == nil then
                    break
                else
                    f = d
                    continue
                end
            end
            return e
        end
    end
    return e
end
local ar
local function updateState15()
    local function onStepped()
        local a, b, c, d, e, f, g, value118, canCollide, h
        if not ad.value116 then
            return
        else
            a = ar()
            b = ipairs(a)
            c = a
            h = table.pack(b(c, 0))
            e = table.unpack(h, 1, h.n)
            if not (e == nil) then
                d = e
                while true do
                    f = h[2].Head or h[2].RootPart
                    if f and f:IsA("BasePart") then
                        g = ad.value122
                        -- 每部件仅首次保存独立原始尺寸(防尺寸叠加增长/恢复串扰)
                        if not g[f] then
                            g[f] = {Size = f.Size, CanCollide = f.CanCollide, Transparency = f.Transparency}
                        end
                        value118 = ad.value118
                        g = ad.value12(value118, 1, 7.5)
                        f.Size = ad.value122[f].Size + Vector3.new(g, g, g)
                        -- 透明度滑条此前只存 ad.value119 从不应用 -> "hit透明度没用"
                        f.Transparency = ad.value119
                        f.CanCollide = false
                    end
                    -- 每 120 个物理步清理已销毁部件的死条目(持引用会阻止 GC)
                    ad.A1SweepTick = (ad.A1SweepTick or 0) + 1
                    if ad.A1SweepTick % 120 == 0 then
                        for deadPart in pairs(ad.value122) do
                            if not deadPart.Parent then
                                ad.value122[deadPart] = nil
                            end
                        end
                    end
                    h = table.pack(b(c, d))
                    e = table.unpack(h, 1, h.n)
                    if e ~= nil then
                        d = e
                        continue
                    end
                    break
                end
            end
            return a, b, c, e, table.unpack(h, 1, h.n)
        end
    end
    if ad.value121 then
        ad.value121:Disconnect()
    end
    ad.value121 = ad.value2.Stepped:Connect(onStepped)
end
local function disconnect7()
    if ad.value121 then
        ad.value121:Disconnect()
        ad.value121 = nil
    end
    local value122 = ad.value122
    local b = pairs(value122)
    value122 = select(2, pairs(value122))
    a = table.pack(b(value122, nil))
    local d, e, f
    if not (table.unpack(a, 1, a.n) == nil) then
        local g = {}
        while true do
            f = table.unpack(a, 1, a.n)
            if f and f.Parent then
                f.Size = table.unpack(a, 2, a.n).Size
                f.CanCollide = table.unpack(a, 2, a.n).CanCollide
                f.Transparency = table.unpack(a, 2, a.n).Transparency or f.Transparency
            end
            d = f
            e = table.unpack(a, 2, a.n)
            c = f
            if c ~= nil then
                f = d
                if d and f.Parent then
                    f.Size = e.Size
                    f.CanCollide = e.CanCollide
                    f.Transparency = e.Transparency or f.Transparency
                end
                a = table.pack(b(value122, c))
                if table.unpack(a, 1, a.n) ~= nil then
                    continue
                end
                break
            end
            ad.value122 = g
            return ad, g, g, d, e
        end
    end
    c = {}
    ad.value122 = c
    return ad, c, c, table.unpack(a, 1, a.n)
end
local function findChild11(a)
    local b = ad.value8.Character and ad.value8.Character:FindFirstChild("Drowning") or ad.value8.PlayerGui:FindFirstChild("Drowning")
    local c
    if b then
        -- getsenv 对非 LocalScript/已销毁脚本会报错, pcall 包裹
        local okGet, env = pcall(getsenv, b)
        c = okGet and env or nil
        if c then
            if a then
                if not ad.value124.WalkSpeed then
                    ad.value124.WalkSpeed = c.DrownWalkSpeed
                    ad.value124.Damage = c.DrownDamage
                end
                c.DrownWalkSpeed = 16
                c.DrownDamage = 0
                return
            elseif ad.value124.WalkSpeed then
                c.DrownWalkSpeed = ad.value124.WalkSpeed
                c.DrownDamage = ad.value124.Damage
                return
            else
                c.DrownWalkSpeed = 8
                c.DrownDamage = 25
                return
            end
        end
    end
end
local function getValue7()
    local a
    local function backgroundTask5()
        local y2 = a.Velocity.Y
        local d = ad.value126 - y2
        a:ApplyImpulse(Vector3.new(0, d, 0) * a.AssemblyMass)
    end
    local character9 = ad.value8.Character
    local humanoid3, b, getState, c
    if character9 then
        a = "Humanoid"
        humanoid3 = character9:FindFirstChildOfClass("Humanoid")
        b = not humanoid3
        a = character9:FindFirstChild("HumanoidRootPart")
        if not b then
            b = not a
        end
        if not b then
            getState = humanoid3:GetState()
            c = getState == Enum.HumanoidStateType.Running or getState == Enum.HumanoidStateType.Landed
            if c then
                humanoid3:ChangeState(Enum.HumanoidStateType.Jumping)
                task.delay(0, backgroundTask5)
                return character9, humanoid3, b, a, getState, c
            else
                return
            end
        end
    end
end
local function transformValue43(a)
    local function updateState7()
        local function transformValue24(b)
            local function computeValue19(c, d)
                local space = Enum.KeyCode.Space
                local position8, e, f, g, h, y3
                if c.KeyCode == space then
                    if ad.value125 then
                        b[1]()
                        return c, d
                    else
                        return
                    end
                else
                    e = Enum.UserInputType.Touch
                    if c.UserInputType == e and ad.value128 then
                        position8 = c.Position
                        space = ad.value128.AbsolutePosition
                        e = ad.value128.AbsoluteSize
                        f = space.X <= position8.X
                        if f then
                            g = space.Y <= position8.Y
                            if g then
                                y3 = e.Y
                                h = space.Y + y3
                                g = position8.Y <= h
                            end
                            f = g
                        end
                        if f and ad.value125 then
                            b[1]()
                            return c, d, position8, space, e, f
                        end
                    end
                    return
                end
            end
            return computeValue19
        end
        local touchControlFrame
        if ad.value127 then
            ad.value127:Disconnect()
            -- PC/无 TouchGui 时下标可能为 nil, 判空防整段功能中断
            local A1TG = ad.value8.PlayerGui:FindFirstChild("TouchGui")
            touchControlFrame = A1TG and A1TG:FindFirstChild("TouchControlFrame")
            if touchControlFrame then
                ad.value128 = touchControlFrame:FindFirstChild("JumpButton")
                if ad.value128 then
                    ad.value128.Visible = true
                end
            end
        else
            ad.value8.PlayerGui:FindFirstChild("TouchGui")
        end
        ad.value127 = ad.value3.InputBegan:Connect(transformValue24(a))
    end
    return updateState7
end
local function disconnect8()
    ad.value125 = false
    if ad.value127 then
        ad.value127:Disconnect()
        ad.value127 = nil
    end
end
local function transformValue44(a)
    -- 穿墙: 每步关角色全部碰撞 + 限速缓降, 关闭时按快照还原原始 CanCollide
    -- [VAPE 借鉴] Phase FFlag 模式叠加(双保险): setfflag 可用时把角色物理
    -- 碰撞边界收缩(AssemblyExtentsExpansionStudHundredth = -10000), 与
    -- CanCollide=false 叠加, 厚墙/动态墙体也能稳定穿透; 关闭时恢复 Roblox
    -- 默认值 30(与 VAPE V4 同款恢复值)。setfflag 缺失或报错时仅跑 CanCollide
    -- 方案, 行为与原来完全一致; 恢复值 30 即 Roblox 出厂默认(0.3 格扩展)
    local snap = {}
    local function setFFlagPhase(on)
        if type(setfflag) ~= "function" then return false end
        local ok = pcall(setfflag, "AssemblyExtentsExpansionStudHundredth", on and "-10000" or "30")
        return ok and true or false
    end
    local function setCollide(on)
        local ch = ad.value8 and ad.value8.Character
        if not ch then return end
        for _, v in ipairs(ch:GetDescendants()) do
            if v:IsA("BasePart") then
                if on then
                    local orig = snap[v]
                    if orig ~= nil then
                        v.CanCollide = orig
                    end
                else
                    if snap[v] == nil then snap[v] = v.CanCollide end
                    v.CanCollide = false
                end
            end
        end
    end
    local function transformValue23(b)
        local function transformValue22(c)
            local function performTask2()
                -- [加固] 整段 pcall: 角色重生瞬间 Character 可能已被替换/销毁,
                -- GetDescendants/Velocity 读取报错会中断 Stepped 链(穿墙静默失效)
                pcall(function()
                    setCollide(false)
                    -- 缓降: 全关碰撞后人会往下掉, 限制下沉速度(可配合高跳/移动使用)
                    local ch = ad.value8 and ad.value8.Character
                    local root = ch and ch:FindFirstChild("HumanoidRootPart")
                    if root and root.Velocity.Y < -8 then
                        root.Velocity = Vector3.new(root.Velocity.X, -8, root.Velocity.Z)
                    end
                end)
            end
            return performTask2
        end
        a[1] = b
        if ad.value129 then
            ad.value129:Disconnect()
            if b then
                ad.value129 = ad.value2.Stepped:Connect(transformValue22(a))
                setFFlagPhase(true)
            else
                ad.value129 = nil
                setCollide(true)
                setFFlagPhase(false)
                snap = {}
            end
            return b
        elseif b then
            ad.value129 = ad.value2.Stepped:Connect(transformValue22(a))
            setFFlagPhase(true)
            return
        else
            ad.value129 = nil
            setCollide(true)
            setFFlagPhase(false)
            snap = {}
            return
        end
    end
    return transformValue23
end
local function updateState16()
    local function onPreSimulation2()
        local a, humanoid4, b, moveDirection, c, y4, d, value131
        if not ad.value130 then
            return
        else
            a = ad.value8.Character
            if a then
                humanoid4 = a:FindFirstChildOfClass("Humanoid")
                b = a:FindFirstChild("HumanoidRootPart")
                if humanoid4 and b then
                    moveDirection = humanoid4.MoveDirection
                    if 0 < moveDirection.Magnitude then
                        d = ad.value131
                        c = moveDirection.X * d
                        y4 = b.Velocity.Y
                        value131 = ad.value131
                        d = moveDirection.Z * value131
                        b.Velocity = Vector3.new(c, y4, d)
                    end
                end
                return
            end
        end
    end
    if ad.value132 then
        ad.value132:Disconnect()
    end
    ad.value132 = ad.value2.PreSimulation:Connect(onPreSimulation2)
end
local function updateState17()
    local humanoid5
    if ad.value132 then
        ad.value132:Disconnect()
        ad.value132 = nil
        humanoid5 = ad.value8.Character:FindFirstChildOfClass("Humanoid")
        if humanoid5 then
            humanoid5.WalkSpeed = 16
        end
    end
end
local function updateState18()
    -- 爬墙: 腰/脚两道射线检测近似垂直面, 命中则切 Climbing 状态并每步
    -- 直接抬升 CFrame(不依赖速度, 不被地面吸附清零); 射线参数复用,
    -- FilterType 优先 Exclude(旧客户端回退 Blacklist)
    local rayParams = RaycastParams.new()
    local okFilter = pcall(function()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
    end)
    if not okFilter then
        pcall(function()
            rayParams.FilterType = Enum.RaycastFilterType.Blacklist
        end)
    end
    local lastT = os.clock()
    local function onPreSimulation()
        if not ad.value133 then
            return
        end
        -- [加固] 整段 pcall: 角色重生瞬间 Character/Humanoid 被替换, 或射线
        -- 参数异常时, 单帧报错不中断 PreSimulation 链(爬墙静默失效)
        pcall(function()
        local a = ad.value8.Character
        if not a then
            return
        end
        local humanoid6 = a:FindFirstChildOfClass("Humanoid")
        local c = a:FindFirstChild("HumanoidRootPart")
        if not humanoid6 or not c then
            return
        end
        local now = os.clock()
        local dt = now - lastT
        lastT = now
        if dt <= 0 or dt > 0.25 then
            dt = 1 / 60
        end
        -- [VAPE 借鉴] 排除 Camera: 相机下视图模型会挡住射线(第一人称时射线几乎
        -- 从相机出发, 必中视图模型); CurrentCamera 为 nil 时只过滤角色
        -- [VAPE 借鉴] 过滤表含其他玩家: 贴身时他人身体不挡爬墙判定
        -- (每帧重建, 与 VAPE Spider 同款; 人数上限 20 防 GC 压力)
        -- [加固] 逐项判空再入表: 数组含 nil 洞时 Roblox Raycast 直接报错
        -- "Unable to cast nil to Object"(角色未就绪/无相机时爬墙静默死亡)
        local filter = {}
        if a then table.insert(filter, a) end
        if ad.value4.CurrentCamera then table.insert(filter, ad.value4.CurrentCamera) end
        local others = 0
        for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
            if pl ~= ad.value8 and pl.Character and others < 20 then
                table.insert(filter, pl.Character)
                others = others + 1
            end
        end
        rayParams.FilterDescendantsInstances = filter
        -- [VAPE 借鉴] CollisionGroup 跟随角色: 防误命中不同碰撞组(新版 API, pcall)
        pcall(function() rayParams.CollisionGroup = c.CollisionGroup end)
        -- [VAPE 借鉴] 射线方向用 MoveDirection(移动方向)而非 LookVector(面朝):
        -- 移动端摇杆横推/侧移贴墙时 LookVector 不朝墙 -> 爬不了的根因;
        -- MoveDirection 为 0(不动)时不爬, 与 VAPE Spider 默认模式语义一致
        -- 起点两档: 腰位(HipHeight-0.5, R15/R6 自适应) + HRP 中心
        local moveDir = humanoid6.MoveDirection or Vector3.new(0, 0, 0)
        local hip = tonumber(humanoid6.HipHeight) or 2
        local hit = false
        for _, h in ipairs({ hip - 0.5, 0 }) do
            local origin = c.Position + Vector3.new(0, h, 0)
            local res = ad.value4:Raycast(origin, moveDir * 2.5, rayParams)
            if res and math.abs(res.Normal.Y) < 0.2 then
                hit = true
                break
            end
        end
        if hit then
            -- [VAPE 借鉴] 不 ChangeState(Climbing): 无 Truss 部件时状态机会
            -- 与 CFrame 覆写互相打架(抽搐/卡住/偶发失效); VAPE 默认 Velocity
            -- 模式同样不碰状态机, 仅靠位移上抬
            -- 直接抬升 CFrame: 站立/悬空都能爬, 不被地面吸附或状态机清零
            c.CFrame = c.CFrame + Vector3.new(0, 18 * dt, 0)
        end
        end)
    end
    if ad.value134 then
        ad.value134:Disconnect()
    end
    ad.value134 = ad.value2.PreSimulation:Connect(onPreSimulation)
end
local function disconnect9()
    ad.value133 = false
    if ad.value134 then
        ad.value134:Disconnect()
        ad.value134 = nil
    end
end
local function connectEvents8_legacy()
    local a
    local function onInputBegan2(i)
        local mouseButton1 = Enum.UserInputType.MouseButton1
        if i.UserInputType == mouseButton1 then
            a = true
        end
    end
    local function onInputEnded3(i)
        local mouseButton12 = Enum.UserInputType.MouseButton1
        if i.UserInputType == mouseButton12 then
            a = false
        end
    end
    local value3
    local function connectEvents2(i)
        local j, k
        local function disconnect2()
            j = false
            if k then
                k:Disconnect()
                k = nil
            end
        end
        local l, m, n
        local function onInputBegan(q)
            local function onInputChanged(s)
                local t = j
                local u, v
                if t then
                    v = Enum.UserInputType.MouseMovement
                    u = s.UserInputType == v
                    if not u then
                        v = Enum.UserInputType.Touch
                        u = s.UserInputType == v
                    end
                    t = u
                end
                local scale, w, scale2, x
                if t then
                    u = s.Position - m
                    scale = n.X.Scale
                    x = u.X
                    w = n.X.Offset + x
                    scale2 = n.Y.Scale
                    x = n.Y.Offset + u.Y
                    l.Position = UDim2.new(scale, w, scale2, x)
                end
            end
            local mouseButton13 = Enum.UserInputType.MouseButton1
            local r = q.UserInputType == mouseButton13
            if not r then
                mouseButton13 = Enum.UserInputType.Touch
                r = q.UserInputType == mouseButton13
            end
            if r then
                j = true
                m = q.Position
                n = l.Position
                k = value3.InputChanged:Connect(onInputChanged)
            end
        end
        local o
        local function onInputEnded(q)
            local mouseButton14 = Enum.UserInputType.MouseButton1
            local r = q.UserInputType == mouseButton14
            if not r then
                mouseButton14 = Enum.UserInputType.Touch
                r = q.UserInputType == mouseButton14
            end
            if r then
                o()
                return q
            else
                return
            end
        end
        local function onInputEnded2(q)
            local mouseButton15 = Enum.UserInputType.MouseButton1
            local r = q.UserInputType == mouseButton15
            if not r then
                mouseButton15 = Enum.UserInputType.Touch
                r = q.UserInputType == mouseButton15
            end
            if r then
                o()
                return q
            else
                return
            end
        end
        local isA = i.IsA
        l = i
        j = i
        m = "TextButton"
        local p = isA(i, "TextButton")
        if p then
            j = i.Parent
            n = "Frame"
            m = j
            j = j.IsA(m, "Frame")
            m = i.Parent
            j = m.Parent
            if j then
                j = i.Parent.Parent
                n = "Frame"
                m = j
                j = j.IsA(m, "Frame")
            end
            p = j
        end
        if p then
            j = i.Parent
            l = j.Parent
        end
        j = false
        m = nil
        n = nil
        k = nil
        o = disconnect2
        i.InputBegan:Connect(onInputBegan)
        i.InputEnded:Connect(onInputEnded)
        value3.InputEnded:Connect(onInputEnded2)
        return i, isA, l, p, false, nil, nil, nil, o
    end
    local b
    local function connectEvents3(i, j, k, l, m)
        local n
        local function onMouseEnter()
            n = true
        end
        local function onMouseLeave()
            n = false
        end
        local function onMouseButton1Down4()
        end
        local function onMouseButton1Up2()
        end
        local function onRenderStepped3()
            if n then
                i.BackgroundColor3 = l
            else
                i.BackgroundColor3 = j
            end
        end
        local o
        local function onChanged()
            o.BackgroundColor3 = i.BackgroundColor3
        end
        n = false
        i.MouseEnter:Connect(onMouseEnter)
        i.MouseLeave:Connect(onMouseLeave)
        i.MouseButton1Down:Connect(onMouseButton1Down4)
        i.MouseButton1Up:Connect(onMouseButton1Up2)
        local p = m
        if m then
            p = typeof(m) == "table" and 0 < #m
        end
        if p then
            for key, value in pairs(m), m do
                o = value
                i.Changed:Connect(onChanged)
            end
        end
        b.RenderStepped:Connect(onRenderStepped3)
        return i, j, k, l, m, false, false, p
    end
    local c, d, doorsEnhancedUI, e, f, g, h
    local function window2(i, j)
        local frame3, k, l, m
        local function toggle(p, q, r)
            local s, t
            local function onMouseButton1Down3()
                s = not s
                local u = s and Color3.new(0, 1, 0) or Color3.new(1, 0, 0)
                t.TextColor3 = u
                r(s)
                return t, u
            end
            local function set(u)
                s = u
                local v = u
                if u then
                    v = Color3.new(0, 1, 0)
                end
                if not v then
                    v = Color3.new(1, 0, 0)
                end
                t.TextColor3 = v
                r(s)
                return u, t, v
            end
            s = q or false
            t = "Frame"
            local frame5 = Instance.new("Frame", k)
            frame5.LayoutOrder = l + 1
            frame5.Size = UDim2.new(0.96, 0, 0, 24)
            frame5.BorderSizePixel = 0
            frame5.BackgroundTransparency = 1
            t = Instance.new("TextButton", frame5)
            t.LayoutOrder = 0
            t.TextScaled = true
            t.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
            t.Text = tostring(p)
            t.TextColor3 = s and Color3.new(0, 1, 0) or Color3.new(1, 0, 0)
            t.Size = UDim2.new(1, 0, 1, 0)
            t.FontFace = f
            t.BorderSizePixel = 0
            t.AutoButtonColor = false
            hovercolor(t, Color3.fromRGB(35, 35, 40), Color3.fromRGB(45, 45, 50), Color3.fromRGB(25, 25, 30))
            l = l + 1
            m = m + 24 + 3
            k.Size = UDim2.new(1, 0, 0, m)
            frame3.Size = UDim2.new(0.08, 0, 0, m + 32)
            Instance.new("UICorner", t).CornerRadius = UDim.new(0, 5)
            t.MouseButton1Down:Connect(onMouseButton1Down3)
            return {set = set}
        end
        local n
        local function slider(p, q, r, s, t, u, v)
            local function transformValue20(cw)
                return math.floor(cw + 0.5)
            end
            local w, x, y, z
            local function transformValue21(cw)
                local cx
                if v then
                    cx = y(cw / s) * s
                else
                    cx = ad.value14(cw / s) * s
                end
                local cy = (cx - q) / (r - q)
                x.Position = UDim2.new(cy, 0, 0.5, 0)
                w.Text = tostring(p) .. " [" .. tostring(ad.value14(cx * 100) / 100) .. "]"
                z = cx
                u(cx)
                return cw, cx, cy
            end
            local ct, cu
            local function onMouseButton1Down2()
                local function processItems11(...)
                    local cw = a and (n and c)
                    local cx, cy, cz, da, db
                    if cw then
                        cx = ct.AbsolutePosition
                        cy = ct.AbsoluteSize
                        db = cx.X
                        cz = d.X - db
                        db = cz / cy.X
                        da = ad.value12(db, 0, 1)
                        db = da * r + (1 - da) * q
                        cu(db)
                        while true do
                            ad.value16(select(2, ...))
                            cw = a and (n and c)
                            cx = not cw
                            if not cx then
                                cx = ct.AbsolutePosition
                                cy = ct.AbsoluteSize
                                db = cx.X
                                cz = d.X - db
                                db = cz / cy.X
                                da = ad.value12(db, 0, 1)
                                db = da * r + (1 - da) * q
                                cu(db)
                                continue
                            end
                            break
                        end
                        return cw, cx, cy, cz, da, db
                    end
                end
                a = true
                ad.value17(processItems11)
            end
            local cv
            local function onMouseButton1Up()
                cv = false
                a = false
            end
            local function onTouchEnded()
                if a or cv then
                    cv = false
                    a = false
                end
            end
            local function get()
                return z
            end
            local function setvalue(cw)
                cu(cw)
                return cw
            end
            w = k
            local frame6 = Instance.new("Frame", k)
            frame6.LayoutOrder = l + 1
            w = 0.96
            ct = 0
            x = 0
            frame6.Size = UDim2.new(0.96, 0, 0, 29)
            frame6.BorderSizePixel = 0
            frame6.BackgroundTransparency = 1
            w = "Frame"
            ct = frame6
            local frame7 = Instance.new("Frame", frame6)
            frame7.LayoutOrder = 0
            ct = 35
            x = 35
            frame7.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
            ct = 1
            x = 0
            y = 0
            frame7.Size = UDim2.new(1, 0, 1, 0)
            frame7.BorderSizePixel = 0
            ct = "TextLabel"
            x = frame7
            w = Instance.new("TextLabel", frame7)
            w.TextScaled = true
            x = 35
            y = 40
            ct = Color3.fromRGB(35, 35, 40)
            w.BackgroundColor3 = ct
            x = tostring(p)
            y = " ["
            cv = t
            cu = tostring(t)
            cv = "]"
            z = cu .. "]"
            ct = x .. " [" .. z
            w.Text = ct
            x = 255
            y = 255
            w.TextColor3 = Color3.fromRGB(255, 255, 255)
            x = 1
            y = 0.7
            z = 0
            w.Size = UDim2.new(1, 0, 0.7, 0)
            w.FontFace = h
            w.BorderSizePixel = 0
            x = "Frame"
            ct = Instance.new("Frame", frame7)
            y = 255
            z = 255
            ct.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            y = 0
            z = 0.05
            cu = 0
            ct.Size = UDim2.new(0.9, 0, 0.05, 0)
            y = 0
            z = 0.8
            cu = 0
            ct.Position = UDim2.new(0.05, 0, 0.8, 0)
            ct.BorderSizePixel = 0
            y = ct
            x = Instance.new("ImageLabel", ct)
            y = 0.5
            z = 0.5
            x.AnchorPoint = Vector2.new(0.5, 0.5)
            x.BackgroundTransparency = 1
            y = 0.055
            z = 0
            cu = 5
            cv = 0
            x.Size = UDim2.new(0.055, 0, 5, 0)
            y = 0
            z = 0
            cu = 0.5
            cv = 0
            x.Position = UDim2.new(0, 0, 0.5, 0)
            x.Image = "rbxassetid://6755657357"
            x.BorderSizePixel = 0
            y = "TextButton"
            z = frame7
            local textButton4 = Instance.new("TextButton", frame7)
            textButton4.BackgroundTransparency = 1
            textButton4.Text = ""
            z = 1
            cu = 0
            cv = 1
            textButton4.Size = UDim2.new(1, 0, 1, 0)
            l = l + 1
            z = m + 24 + 3
            m = z + 5
            y = k
            cu = 1
            cv = 0
            y.Size = UDim2.new(1, 0, 0, m)
            y = frame3
            cu = 0.08
            cv = 0
            y.Size = UDim2.new(0.08, 0, 0, m + 32)
            z = "UICorner"
            cu = frame7
            y = Instance.new("UICorner", frame7)
            cu = 0
            cv = 5
            y.CornerRadius = UDim.new(0, 5)
            y = transformValue20
            z = nil
            cu = transformValue21
            cv = false
            textButton4.MouseButton1Down:Connect(onMouseButton1Down2)
            textButton4.MouseButton1Up:Connect(onMouseButton1Up)
            value3.TouchEnded:Connect(onTouchEnded)
            cu(t)
            -- 兼容黑曜石包装表的 SetValue/SetText 调用方式:
            -- UI 层同步矩阵(换弹/ESP/马速等)全部使用 .SetValue 点调用,
            -- legacy 路径若无此方法, 黑曜石加载失败回退时同步直接报错中断回调链
            return {
                get = get,
                setvalue = setvalue,
                SetValue = setvalue,
                SetText = function() end,
            }
        end
        local function button(p, q)
            local function onMouseButton1Down()
                q()
            end
            local frame8 = Instance.new("Frame", k)
            frame8.LayoutOrder = l + 1
            frame8.Size = UDim2.new(0.96, 0, 0, 24)
            frame8.BorderSizePixel = 0
            frame8.BackgroundTransparency = 1
            local textButton5 = Instance.new("TextButton", frame8)
            textButton5.LayoutOrder = 0
            textButton5.TextScaled = true
            textButton5.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
            textButton5.Text = tostring(p)
            textButton5.TextColor3 = Color3.fromRGB(255, 255, 255)
            textButton5.Size = UDim2.new(1, 0, 1, 0)
            textButton5.FontFace = f
            textButton5.BorderSizePixel = 0
            textButton5.AutoButtonColor = false
            hovercolor(textButton5, Color3.fromRGB(35, 35, 40), Color3.fromRGB(45, 45, 50), Color3.fromRGB(25, 25, 30))
            l = l + 1
            m = m + 24 + 3
            k.Size = UDim2.new(1, 0, 0, m)
            frame3.Size = UDim2.new(0.08, 0, 0, m + 32)
            Instance.new("UICorner", textButton5).CornerRadius = UDim.new(0, 5)
            textButton5.MouseButton1Down:Connect(onMouseButton1Down)
            return textButton5
        end
        local function label(p)
            local frame9 = Instance.new("Frame", k)
            frame9.LayoutOrder = l + 1
            frame9.Size = UDim2.new(0.96, 0, 0, 24)
            frame9.BorderSizePixel = 0
            frame9.BackgroundTransparency = 1
            local textLabel = Instance.new("TextLabel", frame9)
            textLabel.LayoutOrder = 0
            textLabel.TextScaled = true
            textLabel.BackgroundTransparency = 1
            textLabel.Text = tostring(p)
            textLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
            textLabel.Size = UDim2.new(1, 0, 1, 0)
            textLabel.FontFace = f
            textLabel.BorderSizePixel = 0
            l = l + 1
            m = m + 24 + 3
            k.Size = UDim2.new(1, 0, 0, m)
            frame3.Size = UDim2.new(0.08, 0, 0, m + 32)
        end
        local function hide()
            frame3.Visible = false
        end
        local function show()
            -- 恢复窗口时同步恢复 ScreenGui(delete2 关闭时置 Enabled=false,
            -- 仅置 frame3.Visible 无法让内容重新渲染)
            frame3.Visible = true
            pcall(function() doorsEnhancedUI.Enabled = true end)
        end
        local function delete()
            n = false
            frame3:Destroy()
        end
        n = true
        frame3 = Instance.new("Frame", doorsEnhancedUI)
        local o
        if j then
            k = -120
            l = 0
            o = UDim2.new(0.5, -120, 0.02, 0)
        else
            k = 0
            l = 0
            o = UDim2.new(e * 0.085 + 0.016, 0, 0.009, 0)
            e = e + 1
        end
        frame3.Position = o
        k = 15
        frame3.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
        frame3.BorderSizePixel = 0
        if j then
            k = 0
            l = 32
            frame3.Size = UDim2.new(0.08, 0, 0, 32)
        else
            k = 0
            l = 0
            frame3.Size = UDim2.new(0.08, 0, 0.0335, 0)
        end
        frame3.Visible = true
        frame3.Active = true
        frame3.Selectable = true
        k = frame3
        local frame4 = Instance.new("Frame", frame3)
        k = 55
        l = 60
        frame4.BackgroundColor3 = Color3.fromRGB(55, 55, 60)
        k = 1
        l = 0
        m = 32
        frame4.Size = UDim2.new(1, 0, 0, 32)
        frame4.BorderSizePixel = 0
        k = "TextButton"
        local textButton3 = Instance.new("TextButton", frame4)
        textButton3.TextScaled = true
        textButton3.Text = tostring(i)
        l = 255
        m = 255
        textButton3.TextColor3 = Color3.fromRGB(255, 255, 255)
        l = 0
        m = 1
        textButton3.Size = UDim2.new(1, 0, 1, 0)
        textButton3.FontFace = g
        textButton3.BorderSizePixel = 0
        textButton3.BackgroundTransparency = 1
        textButton3.AutoButtonColor = true
        l = frame3
        k = Instance.new("Frame", frame3)
        k.Name = "ContentFrame"
        l = 15
        m = 15
        k.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
        l = 1
        m = 0
        k.Size = UDim2.new(1, 0, 0, 0)
        l = 0
        m = 0
        k.Position = UDim2.new(0, 0, 0, 32)
        k.BorderSizePixel = 0
        k.ClipsDescendants = true
        l = "UIListLayout"
        m = k
        local uIListLayout = Instance.new("UIListLayout", k)
        uIListLayout.HorizontalAlignment = "Center"
        m = 0
        l = UDim.new(0, 3)
        uIListLayout.Padding = l
        m = Enum.SortOrder
        l = m.LayoutOrder
        uIListLayout.SortOrder = l
        l = Instance.new
        m = "UICorner"
        l("UICorner", frame3)
        l = Instance.new
        m = "UICorner"
        l("UICorner", frame4)
        l = Instance.new
        m = "UICorner"
        l("UICorner", k)
        l = 0
        m = 0
        k.Size = UDim2.new(1, 0, 0, 0)
        frame3.Size = UDim2.new(0.08, 0, 0, 32)
        draggable(frame3)
        draggable(textButton3)
        return {
            toggle = toggle,
            slider = slider,
            button = button,
            label = label,
            hide = hide,
            show = show,
            delete = delete,
            frame = frame3,
            initPos = o,
        }
    end
    local function delete2()
        c = false
        -- 关闭采用隐藏语义(保留实例, 悬浮球重开 UI 可随时恢复)
        pcall(function() doorsEnhancedUI.Enabled = false end)
    end
    c = true
    a = false
    d = ad.value8
    b = d
    d = d.GetMouse(b)
    b = ad.value2
    value3 = ad.value3
    e = "ScreenGui"
    f = ad.value7
    doorsEnhancedUI = Instance.new("ScreenGui", f)
    doorsEnhancedUI.Name = "DoorsEnhancedUI"
    doorsEnhancedUI.ResetOnSpawn = false
    e = 0
    g = "rbxasset://fonts/families/SourceSansPro.json"
    h = Enum.FontWeight.Regular
    f = Font.new("rbxasset://fonts/families/SourceSansPro.json", h, Enum.FontStyle.Normal)
    h = "rbxasset://fonts/families/SourceSansPro.json"
    local normal = Enum.FontStyle.Normal
    g = Font.new("rbxasset://fonts/families/SourceSansPro.json", normal.FontWeight.Bold, normal)
    local normal2 = Enum.FontStyle.Normal
    h = Font.new("rbxasset://fonts/families/SourceSansPro.json", normal2.FontWeight.Medium, normal2)
    value3.InputBegan:Connect(onInputBegan2)
    value3.InputEnded:Connect(onInputEnded3)
    draggable = connectEvents2
    hovercolor = connectEvents3
    return {window = window2, delete = delete2}
end

-- ===== 黑曜石(Obsidian) UI 适配层 =====
-- 背景: 原 connectEvents8 自研 UI 框架为 PC 布局(0.08 缩放窗宽/横向排布/24px 行高/无滚动),
-- 移动端不可用。本适配层完整保留原 window2(title, isSettings) 接口与返回表结构
-- (toggle/slider/button/label/hide/show/delete/frame/initPos), 底层换成黑曜石 UI 库
-- (自带移动端触控/滚动/拖拽/悬浮开关), computeValue26 中的全部 UI 接线零改动。
-- 多源回退: raw.githubusercontent 在部分网络/移动执行器下不可达,
-- 依次尝试 GitHub 直连、jsDelivr CDN 与上游官方库源
local OBSIDIAN_REPOS = {
    "https://raw.githubusercontent.com/ATLASTEAM01/Obsidian/main/",
    "https://cdn.jsdelivr.net/gh/ATLASTEAM01/Obsidian@main/",
    "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/",
}
local OBSIDIAN_TIMEOUT = 12
local obsidianLoad = loadstring or load
local ObsidianLib = nil
local ObsidianErr = nil
local ObsidianWindow = nil
local ObsidianTabs = nil

-- 兼容只提供全局 HttpGet / 仅提供 game:HttpGet 的执行器
-- (全局函数: 顶层 local 已达 200 寄存器上限)
function A1HttpGet(url)
    local ok, res = pcall(function()
        return game:HttpGet(url)
    end)
    if ok and type(res) == "string" and #res > 0 then
        return res
    end
    local ok2, res2 = pcall(function()
        return HttpGet(url)
    end)
    if ok2 and type(res2) == "string" and #res2 > 0 then
        return res2
    end
    return nil, tostring(ok and res or ok2 and res2)
end

local function obsidianFetch(path)
    local lastErr = nil
    for _, repo in ipairs(OBSIDIAN_REPOS) do
        for attempt = 1, 2 do
            local res, err = A1HttpGet(repo .. path)
            if res and #res > 1000 then
                return res
            end
            lastErr = err or "响应内容过短"
            task.wait(0.2 * attempt)
        end
    end
    error("HttpGet 失败: " .. tostring(lastErr), 0)
end

-- 布尔归一化: 部分 UI 回调传入控件对象/字符串而非纯布尔值,
-- 直接用于判定会导致"开关显示关闭但功能实际开启"。统一转成 boolean。
local function A1toBoolLocal(v)
    if type(v) == "boolean" then return v end
    if v == nil then return false end
    if type(v) == "table" then
        if v.Value ~= nil then return not not v.Value end
        if v.Enabled ~= nil then return not not v.Enabled end
        if v.Checked ~= nil then return not not v.Checked end
        return false
    end
    if type(v) == "string" then return v == "true" or v == "on" or v == "1" end
    return not not v
end

-- 主窗口回中 (开启功能 / 重开 UI 时回到默认位置)
local function A1RecenterMain()
    pcall(function()
        local screenGui = ObsidianLib and ObsidianLib.ScreenGui
        local main = screenGui and screenGui:FindFirstChild("Main")
        if main then
            main.Position = UDim2.new(
                0.5, -main.AbsoluteSize.X / 2,
                0.5, -main.AbsoluteSize.Y / 2
            )
        end
    end)
end

-- 库源码补丁: 主窗口仅右上角区域可拖动 (含 MoveIcon, 约 110x52 逻辑像素)
local function A1PatchDrag(src)
    if type(src) ~= "string" then
        return src
    end
    local anchor = "        StartPos = Input.Position\n        FramePos = UI.Position\n        Dragging = true\n"
    local found = string.find(src, anchor, 1, true)
    if not found then
        return src
    end
    local guard = [[        StartPos = Input.Position
        FramePos = UI.Position
        if IsMainWindow then
            -- 仅右上角区域可拖动主窗口
            local A1Scale = Library.DPIScale or 1
            local A1Right = UI.AbsolutePosition.X + UI.AbsoluteSize.X
            local A1Bottom = UI.AbsolutePosition.Y + 92 * A1Scale
            if Input.Position.X < A1Right - 110 * A1Scale or Input.Position.Y > A1Bottom then
                return
            end
        end
        Dragging = true
]]
    return string.sub(src, 1, found - 1) .. guard .. string.sub(src, found + #anchor)
end

-- 脚本加载即后台预下载 UI 库, 避免 UI 构建时干等主线程
task.spawn(function()
    local ok, err = pcall(function()
        local chunk = obsidianLoad(A1PatchDrag(obsidianFetch("Library.lua")))
        if not chunk then
            error("loadstring 失败", 0)
        end
        local lib = chunk()
        if type(lib) ~= "table" or type(lib.CreateWindow) ~= "function" then
            error("黑曜石库结构异常", 0)
        end
        ObsidianLib = lib
    end)
    if not ok then
        ObsidianErr = tostring(err)
    end
end)

local function waitObsidian(timeout)
    local deadline = os.clock() + (timeout or OBSIDIAN_TIMEOUT)
    while true do
        if ObsidianLib then
            return ObsidianLib
        end
        if ObsidianErr then
            return nil, ObsidianErr
        end
        if os.clock() >= deadline then
            return nil, "加载超时"
        end
        task.wait(0.1)
    end
end

local function connectEvents8_impl()
    local lib, loadErr = waitObsidian(OBSIDIAN_TIMEOUT)
    if not lib then
        error("库加载失败: " .. tostring(loadErr), 0)
    end

    local L = (ad and ad.value19) or {}
    local okWin, win = pcall(function()
        return lib:CreateWindow({
            Title = "A1脚本_血与铁",
            Footer = "移动端优化版 2.0.25",
            Center = true,
            AutoShow = true,
            MobileButtonsSide = "Left",
            Size = UDim2.fromOffset(720, 560),
        })
    end)
    if not okWin then
        pcall(function()
            lib:Unload()
        end)
        error("CreateWindow 失败: " .. tostring(win), 0)
    end
    ObsidianWindow = win

    local okTabs, tabs = pcall(function()
        return {
            Main = ObsidianWindow:AddTab("主页", "house"),
            GUN = ObsidianWindow:AddTab("枪械", "crosshair"),
            Tool = ObsidianWindow:AddTab("工具", "hammer"),
            Player = ObsidianWindow:AddTab("玩家", "user"),
            Quick = ObsidianWindow:AddTab("悬浮按钮", "layout-grid"),
            Settings = ObsidianWindow:AddTab("设置", "settings"),
        }
    end)
    if not okTabs then
        pcall(function()
            lib:Unload()
        end)
        error("AddTab 失败: " .. tostring(tabs), 0)
    end
    ObsidianTabs = tabs

    -- 主题/配置管理插件(可选): 异步加载, 失败不影响主 UI
    task.spawn(function()
        pcall(function()
            local themeMgr = obsidianLoad(obsidianFetch("addons/ThemeManager.lua"))()
            local saveMgr = obsidianLoad(obsidianFetch("addons/SaveManager.lua"))()
            if type(themeMgr) ~= "table" or type(saveMgr) ~= "table" then
                return
            end
            themeMgr:SetLibrary(lib)
            saveMgr:SetLibrary(lib)
            saveMgr:IgnoreThemeSettings()
            saveMgr:SetFolder("A1/Configs")
            saveMgr:BuildConfigSection(ObsidianTabs.Settings)
            themeMgr:ApplyToTab(ObsidianTabs.Settings)
            pcall(function()
                saveMgr:LoadAutoloadConfig()
            end)
        end)
    end)

    local idxCounter = 0
    local function nextIdx(kind)
        idxCounter = idxCounter + 1
        return "A1_" .. kind .. "_" .. idxCounter
    end

    local shownWins = {}
    local allWins = {}
    local function refreshLibraryToggle()
        -- 所有分组都被隐藏时自动收起窗口; 任一分组恢复时自动展开(移动端防误触)
        -- 用标志表实时统计(不用增减计数器, 避免 hide/show 不对称导致计数漂移)
        local visible = 0
        for _, flag in pairs(shownWins) do
            if flag then
                visible = visible + 1
            end
        end
        pcall(function()
            ObsidianLib:Toggle(visible > 0)
        end)
    end

    local function window2(title, isSettings, side)
        local tab = ObsidianTabs.Main
        if isSettings then
            tab = ObsidianTabs.Settings
        else
            local t = tostring(title)
            if t == tostring(L.GUN or "GUN") then
                tab = ObsidianTabs.GUN
            elseif t == tostring(L.Tool or "Tool") or t == tostring(L.ToolExtra or "载具") then
                tab = ObsidianTabs.Tool
            elseif t == tostring(L.Player or "Player") or t == tostring(L.PlayerExtra or "玩家·更多")
                or t == "传送目标选择" then -- 传送目标选择窗归"玩家"页
                tab = ObsidianTabs.Player
            elseif t == tostring(L.SilentAim or "静默自瞄")
                or t == tostring(L.SilentAimDisplay or "静默自瞄·显示") then
                tab = ObsidianTabs.GUN
            elseif t == tostring(L.QuickButtons or "悬浮按钮")
                or t == "Quick Buttons" or t == "悬浮按钮" then
                tab = ObsidianTabs.Quick
            end
        end
        local okGb, gb = pcall(function()
            if side == "right" then
                return tab:AddRightGroupbox(tostring(title))
            end
            return tab:AddLeftGroupbox(tostring(title))
        end)
        if not okGb then
            local okGb2, gb2 = pcall(function()
                if side == "right" then
                    return ObsidianTabs.Main:AddRightGroupbox(tostring(title))
                end
                return ObsidianTabs.Main:AddLeftGroupbox(tostring(title))
            end)
            if not okGb2 then
                error("groupbox 创建失败: " .. tostring(gb2), 0)
            end
            gb = gb2
        end

        local frameState = {Visible = true, Position = UDim2.new(0.5, 0, 0.02, 0)}
        local recenterPending = false
        local function scheduleRecenter()
            if recenterPending then
                return
            end
            recenterPending = true
            task.defer(function()
                recenterPending = false
                pcall(function()
                    local screenGui = ObsidianLib and ObsidianLib.ScreenGui
                    local main = screenGui and screenGui:FindFirstChild("Main")
                    if main then
                        main.Position = UDim2.new(
                            0.5, -main.AbsoluteSize.X / 2,
                            0.5, -main.AbsoluteSize.Y / 2
                        )
                    end
                end)
            end)
        end
        -- frame 代理: 兼容原代码对 frame.Visible / frame.Position 的直接读写
        local frameProxy = setmetatable({}, {
            __index = function(_, key)
                if key == "Visible" or key == "Position" then
                    return frameState[key]
                end
                return nil
            end,
            __newindex = function(_, key, value)
                if key == "Visible" then
                    frameState.Visible = value
                    pcall(function()
                        gb.Holder.Visible = value
                    end)
                elseif key == "Position" then
                    frameState.Position = value
                    scheduleRecenter()
                else
                    rawset(frameProxy, key, value)
                end
            end,
        })

        local shown = true
        local win = {}
        shownWins[win] = true
        function win.show()
            shown = true
            shownWins[win] = true
            refreshLibraryToggle()
            frameState.Visible = true
            pcall(function()
                gb.Holder.Visible = true
            end)
            A1RecenterMain()
        end
        function win.hide()
            shown = false
            shownWins[win] = false
            refreshLibraryToggle()
            frameState.Visible = false
            pcall(function()
                gb.Holder.Visible = false
            end)
        end
        function win.delete()
            win.hide()
        end
        -- 供脚本查询窗口自身显隐状态(回退路径无此方法时调用处短路)
        function win.isVisible()
            return shown
        end

        function win.toggle(text, default, callback)
            local okT, obj = pcall(function()
                return gb:AddToggle(nextIdx("toggle"), {
                    Text = tostring(text),
                    Default = default and true or false,
                    Callback = function(value)
                        value = A1toBoolLocal(value)
                        if value then
                            A1RecenterMain()
                        end
                        if callback then
                            callback(value)
                        end
                    end,
                })
            end)
            if not okT then
                return {set = function() end}
            end
            return {
                set = function(value)
                    pcall(function()
                        obj:SetValue(value and true or false)
                    end)
                end,
            }
        end

        function win.slider(text, minV, maxV, step, default, callback, isFloat)
            minV = tonumber(minV) or 0
            maxV = tonumber(maxV) or 100
            step = tonumber(step) or 1
            if step <= 0 then
                step = 1
            end
            local decimals = 0
            if step < 1 then
                decimals = math.ceil(-math.log10(step))
                if decimals < 0 then
                    decimals = 0
                elseif decimals > 6 then
                    decimals = 6
                end
            end
            local function snap(value)
                value = tonumber(value) or minV
                local snapped
                if isFloat then
                    snapped = math.floor(value / step + 0.5) * step
                else
                    snapped = math.floor(value / step) * step
                end
                snapped = tonumber(string.format("%." .. decimals .. "f", snapped)) or snapped
                if snapped < minV then
                    snapped = minV
                elseif snapped > maxV then
                    snapped = maxV
                end
                return snapped
            end
            local okS, obj = pcall(function()
                return gb:AddSlider(nextIdx("slider"), {
                    Text = tostring(text),
                    Default = snap(default),
                    Min = minV,
                    Max = maxV,
                    Rounding = decimals,
                    Callback = function(value)
                        if callback then
                            callback(snap(value))
                        end
                    end,
                })
            end)
            if not okS then
                return {
                    SetValue = function() end,
                    SetText = function() end,
                    setvalue = function() end,
                    get = function() return minV end,
                }
            end
            -- 返回表同时兼容 {get, setvalue} 与 SetValue/SetText 两种调用方式
            return {
                SetValue = function(v)
                    pcall(function()
                        obj:SetValue(snap(v))
                    end)
                end,
                SetText = function(t)
                    pcall(function()
                        obj:SetText(t)
                    end)
                end,
                setvalue = function(v)
                    pcall(function()
                        obj:SetValue(snap(v))
                    end)
                end,
                get = function()
                    return obj.Value
                end,
            }
        end

        function win.button(text, callback)
            local okB, obj = pcall(function()
                return gb:AddButton(nextIdx("button"), {
                    Text = tostring(text),
                    Func = function()
                        if callback then
                            callback()
                        end
                    end,
                })
            end)
            if not okB then
                return {SetText = function() end}
            end
            return obj
        end

        function win.label(text, doesWrap)
            local okLb, obj = pcall(function()
                return gb:AddLabel(tostring(text), doesWrap and true or false)
            end)
            if not okLb then
                return nil
            end
            return obj
        end

        table.insert(allWins, win)
        return {
            toggle = win.toggle,
            slider = win.slider,
            button = win.button,
            label = win.label,
            hide = win.hide,
            show = win.show,
            delete = win.delete,
            isVisible = win.isVisible,
            frame = frameProxy,
            initPos = frameState.Position,
        }
    end

    local function delete2()
        -- 关闭 UI: 隐藏全部分组并收起窗口(保留库实例与悬浮球, 可随时恢复)
        pcall(function()
            for _, w in ipairs(allWins) do
                w:hide()
            end
            ObsidianLib:Toggle(false)
        end)
    end

    return {window = window2, delete = delete2}
end

-- connectEvents8 会被 UI 初始化闭包以 h.value1 = a[1] 同步调用,
-- 任何错误都会中断整个初始化链。这里整体 pcall 防护 + 两级兜底,
-- 保证无论网络/库版本出任何问题, 都返回可用的 {window, delete} 框架表。
local function connectEvents8()
    local ok, result = pcall(connectEvents8_impl)
    if ok and type(result) == "table" and type(result.window) == "function" then
        pcall(A1FBBuild) -- 悬浮快捷钮列(专区控制显隐, 不开主UI也能点按切功能, 三条路径统一构建)
        return result
    end
    local reason = ok and "返回结构异常" or tostring(result)
    -- 兜底1: 自研 UI(PC 布局, 功能完整)
    local okLegacy, legacy = pcall(connectEvents8_legacy)
    if okLegacy and type(legacy) == "table" and type(legacy.window) == "function" then
        notifySafe("A1脚本_血与铁 警告", "黑曜石UI不可用, 回退自研UI: " .. tostring(reason), 8)
        pcall(A1FBBuild)
        return legacy
    end
    -- 兜底2: 空框架(功能全部可用, 仅无界面)
    notifySafe("A1脚本_血与铁 警告", "UI加载失败, 脚本功能仍可正常使用: " .. tostring(reason), 10)
    warn("[A1脚本_血与铁] UI加载失败: " .. tostring(reason))
    pcall(A1FBBuild) -- 此路径下快捷钮由专区预配置驱动, 构建以备交互
    local function stubWindow()
        return {
            toggle = function() return {set = function() end} end,
            slider = function()
                return {
                    SetValue = function() end,
                    SetText = function() end,
                    setvalue = function() end,
                    get = function() return 0 end,
                }
            end,
            button = function() return {SetText = function() end} end,
            label = function() return nil end,
            hide = function() end,
            show = function() end,
            delete = function() end,
            frame = setmetatable({}, {__index = function() return nil end}),
            initPos = UDim2.new(),
        }
    end
    return {window = stubWindow, delete = function() end}
end

-- =====================================================================
-- 悬浮快捷按钮模块 A1FB: 黑曜石UI"悬浮按钮"专区的屏幕端部分
--   专区内每个功能一行开关: 开启 = 屏幕右侧出现该功能快捷钮, 关闭 = 消失;
--   独立 ScreenGui, 主UI窗口关闭后快捷钮仍可点按切换功能。
-- 钮形: 正圆(直径=原矩形宽 40%: PC22/移动26px), 字体换细(Gotham)且
--   字号缩小 40%(PC8/移动9px) —— 按用户指示 2026-10-24。
-- 布局: 右侧边缘竖排自动布局, 钮间 1px, 满列自动向左换列; 每钮独立
--   拖拽(不再整列), 拖后位置各自记忆, 未拖过的仍走自动布局。
-- 触控修复: 拖拽只跟随"本钮起手的那路输入"(触屏按 InputObject 同一
--   实例匹配, 鼠标按类型匹配) —— 移动端摇杆/其他触点不再把钮甩到
--   左下角; 摇杆移动中点按快捷钮 = 点击不拖拽。
-- 交互: InputBegan 起手 -> 本路输入位移超阈值(触8px/鼠6px)才算拖 ->
--   InputEnded 未移动则触发点击: 点按 = 直接切换功能(A1FB_Quiet 静默);
--   钮色跟随功能状态(绿=开, 深灰=关, 每 30 帧同步刷新)。
-- =====================================================================
A1FBGui = nil      -- ScreenGui(构建一次, 幂等)
A1FBVis = {}       -- k -> bool: 专区开关(该功能快捷钮是否显示)
A1FBBtns = {}      -- k -> TextButton: 当前显示的快捷钮
A1FBPos = {}       -- k -> {x=,y=}: 独立拖拽后的自定义位(关再开沿用)
A1FBAnchor = nil   -- {x=,y=}: 自动布局锚点(右上)
A1FB_Quiet = false -- 快捷钮静默旗标: true 时 UI 功能回调不弹设置子窗(点按直切)
A1FBDrags = {}     -- 活动拖拽列表(每路输入一条, 多指可同时拖不同钮)
A1FBSyncTick = 0

-- 规格: 正圆小钮(原矩形 40% 大小), 细字体字号 -40%, 1px 间距
A1FBSpec = {
    d = IS_MOBILE and 26 or 22,   -- 圆径 = 原矩形钮宽的 40%
    txt = IS_MOBILE and 9 or 8,   -- 字号 = 原字号缩小 40%
    gap = 1,
    margin = 8,
    on = Color3.fromRGB(76, 175, 80),
    off = Color3.fromRGB(55, 54, 59),
    txtColor = Color3.fromRGB(245, 245, 245),
}

-- 功能清单(n=钮文字缩写, t=专区行名, k=键, g=读, s=写; 数组序即列顺序)
-- 无限弹药: 按用户指示直接列入(实际效果受服务端限制, 不影响开关本体)
A1FBFeats = {
    { n = "静默", t = "静默自瞄",     k = "aim",      g = function() return A1Silent.getEnabled() end,   s = function(v) A1Silent.setEnabled(v) end },
    { n = "Hit",  t = "Hitbox 放大",  k = "hitbox",   g = function() return A1FeatState.hitbox end,     s = function(v) A1FeatSet("hitbox", v) end },
    { n = "ESP",  t = "ESP",          k = "esp",      g = function() return A1ESP.getEnabled() end,     s = function(v) A1ESP.setEnabled(v) end },
    { n = "团检", t = "团队检测",     k = "team",     g = function() return A1ESP.getTeamCheck() end,   s = function(v) A1ESP.setTeamCheck(v); pcall(function() A1Silent.setTeamCheck(v) end) end },
    { n = "旋转", t = "自身旋转",     k = "spin",     g = function() return A1Spin.getEnabled() end,    s = function(v) A1Spin.setEnabled(v) end },
    { n = "缩放", t = "固定相机缩放", k = "zoom",     g = function() return A1Zoom.getEnabled() end,    s = function(v) A1Zoom.setEnabled(v) end },
    { n = "换弹", t = "快速换弹",     k = "reload",   g = function() return A1Reload.getEnabled() end,  s = function(v) A1Reload.setEnabled(v) end },
    { n = "弹药", t = "无限弹药",     k = "ammo",     g = function() return A1FeatState.ammo end,       s = function(v) A1FeatSet("ammo", v) end },
    { n = "攻速", t = "近战攻速",     k = "swing",    g = function() return A1Swing.getEnabled() end,   s = function(v) A1Swing.setEnabled(v) end },
    { n = "彩虹", t = "本体变彩色",   k = "rainbow",  g = function() return A1Rainbow.getEnabled() end, s = function(v) A1Rainbow.setEnabled(v) end },
    { n = "杀戮", t = "近战杀戮",     k = "aura",     g = function() return A1FeatState.aura end,       s = function(v) A1FeatSet("aura", v) end },
    { n = "炮塔", t = "炮塔转速",     k = "turret",   g = function() return A1FeatState.turret end,     s = function(v) A1FeatSet("turret", v) end },
    { n = "穿墙", t = "穿墙",         k = "noclip",   g = function() return A1FeatState.noclip end,     s = function(v) A1FeatSet("noclip", v) end },
    { n = "爬墙", t = "爬墙",         k = "climb",    g = function() return A1FeatState.climb end,      s = function(v) A1FeatSet("climb", v) end },
    { n = "高跳", t = "高跳",         k = "highjump", g = function() return A1FeatState.highjump end,   s = function(v) A1FeatSet("highjump", v) end },
    { n = "移速", t = "移速修改",     k = "speed",    g = function() return A1FeatState.speed end,      s = function(v) A1FeatSet("speed", v) end },
    { n = "防溺", t = "防溺水",       k = "drown",    g = function() return A1FeatState.drown end,      s = function(v) A1FeatSet("drown", v) end },
    { n = "传送", t = "传送",         k = "tp",       g = function() return A1Teleport.getEnabled() end,s = function(v) A1Teleport.setEnabled(v) end },
}

function A1FBFind(k)
    for i = 1, #A1FBFeats do
        if A1FBFeats[i].k == k then return A1FBFeats[i] end
    end
    return nil
end

function A1FBViewport()
    local vx, vy = 1280, 720
    pcall(function()
        local cam = game:GetService("Workspace").CurrentCamera
        local vp = cam and cam.ViewportSize
        if vp then vx, vy = vp.X or vx, vp.Y or vy end
    end)
    return vx, vy
end

function A1FBDefaultAnchor()
    local vpX, vpY = A1FBViewport()
    return {
        x = math.max(A1FBSpec.margin, vpX - A1FBSpec.d - 8),
        y = math.floor(vpY * 0.28),
    }
end

-- 自动布局: 未拖过的钮从锚点竖排(1px 间距, 满列换列); 拖过的用自定义位
function A1FBLayout()
    if not A1FBGui then return end
    local vpX, vpY = A1FBViewport()
    local spec = A1FBSpec
    local a = A1FBAnchor
    if not a then
        a = A1FBDefaultAnchor()
        A1FBAnchor = a
    end
    local x, y = a.x, a.y
    local y0 = a.y
    for i = 1, #A1FBFeats do
        local k = A1FBFeats[i].k
        local btn = A1FBBtns[k]
        if btn then
            local p = A1FBPos[k]
            if p then
                btn.Position = UDim2.new(0, p.x, 0, p.y) -- 独立拖拽记忆位
            else
                if y + spec.d > vpY - spec.margin then
                    x = x - spec.d - spec.gap
                    y = y0
                    if x < spec.margin then x = spec.margin end
                end
                btn.Position = UDim2.new(0, x, 0, y)
                y = y + spec.d + spec.gap
            end
        end
    end
end

function A1FBColor(k)
    local btn = A1FBBtns[k]
    if not btn then return end
    local f = A1FBFind(k)
    local on = false
    if f then pcall(function() on = f.g() and true or false end) end
    btn.BackgroundColor3 = on and A1FBSpec.on or A1FBSpec.off
end

-- A1 样式圆钮工厂(正圆/深灰底/白字/Gotham 细体, Active 吞输入)
function A1FBkButton(f)
    if not A1FBGui then return nil end
    local spec = A1FBSpec
    local ok, b = pcall(function()
        local b = Instance.new("TextButton", A1FBGui)
        b.Name = "A1FB_" .. f.k
        b.Size = UDim2.new(0, spec.d, 0, spec.d)
        b.BackgroundColor3 = spec.off
        b.Text = f.n
        b.TextColor3 = spec.txtColor
        b.TextSize = spec.txt
        b.Font = Enum.Font.Gotham
        b.AutoButtonColor = false
        b.BorderSizePixel = 0
        b.Active = true
        Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
        return b
    end)
    if not ok or not b then return nil end
    -- 起手记账: 记录这路输入的 InputObject, 之后只跟随这一路(触点隔离)
    b.InputBegan:Connect(function(input)
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
        local bx, by = 0, 0
        local pos = b.Position
        if pos then bx = pos.X.Offset or 0; by = pos.Y.Offset or 0 end
        table.insert(A1FBDrags, {
            itype = t,
            input = input,
            btn = b,
            feat = f,
            sx = input.Position.X,
            sy = input.Position.Y,
            bx = bx,
            by = by,
            moved = false,
        })
    end)
    return b
end

-- 专区开关回调: 建/删对应快捷钮并重排
function A1FBSetVis(k, vis)
    A1FBVis[k] = vis and true or false
    local f = A1FBFind(k)
    if not f then return end
    if A1FBVis[k] then
        if not A1FBBtns[k] and A1FBGui then
            local b = A1FBkButton(f)
            if b then A1FBBtns[k] = b end
        end
    else
        if A1FBBtns[k] then
            pcall(function() A1FBBtns[k]:Destroy() end)
            A1FBBtns[k] = nil
        end
    end
    A1FBLayout()
    A1FBColor(k)
end

-- 点按快捷钮: 直接切换功能(静默旗标包裹, 不弹设置子窗) + 颜色即时刷新
function A1FBTap(f)
    if type(f) ~= "table" then return end
    pcall(function()
        local cur = false
        pcall(function() cur = f.g() and true or false end)
        A1FB_Quiet = true
        pcall(function() f.s(not cur) end)
        A1FB_Quiet = false
    end)
    A1FBColor(f.k)
end

function A1FBBuild()
    if A1FBGui then return end
    local okg, gui = pcall(function()
        local g = Instance.new("ScreenGui")
        g.Name = "A1FloatButtons"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 100 -- 高优先级: 置于游戏HUD/其他UI之上, 触控不被遮挡
        pcall(function() g.Parent = A1ResolveGuiParent() end)
        if not g.Parent then
            pcall(function() g.Parent = game:GetService("CoreGui") end)
        end
        if not g.Parent then
            local lp = game:GetService("Players").LocalPlayer
            local pg = lp and lp:FindFirstChild("PlayerGui")
            if pg then g.Parent = pg end
        end
        return g
    end)
    if not okg or not gui or not gui.Parent then return end
    A1FBGui = gui

    local UIS = game:GetService("UserInputService")
    local RS = game:GetService("RunService")

    -- 拖拽跟随: 只处理与本钮起手同一输入的位移
    --   触屏: InputObject 同一实例匹配(摇杆触点被天然隔离);
    --   鼠标: MouseButton1 起手 <-> MouseMovement 位移(单鼠等价匹配)
    UIS.InputChanged:Connect(function(input)
        if #A1FBDrags == 0 then return end
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then return end
        for i = #A1FBDrags, 1, -1 do
            local d = A1FBDrags[i]
            local hit = false
            if t == Enum.UserInputType.Touch then
                hit = (d.input == input)
            else
                hit = (d.itype == Enum.UserInputType.MouseButton1)
            end
            if hit then
                local dx = input.Position.X - d.sx
                local dy = input.Position.Y - d.sy
                if not d.moved then
                    local thr = (d.itype == Enum.UserInputType.Touch) and 8 or 6
                    if math.abs(dx) < thr and math.abs(dy) < thr then
                        -- 未超阈值: 容差内, 不判定为拖
                    else
                        d.moved = true
                    end
                end
                if d.moved then
                    -- 独立拖拽: 只动这一颗, 钳制屏内, 记忆自定义位
                    local vpX, vpY = A1FBViewport()
                    local spec = A1FBSpec
                    local nx = math.clamp(d.bx + dx, spec.margin, vpX - spec.d - spec.margin)
                    local ny = math.clamp(d.by + dy, spec.margin, vpY - spec.d - spec.margin)
                    d.btn.Position = UDim2.new(0, math.floor(nx), 0, math.floor(ny))
                    if d.feat and d.feat.k then
                        A1FBPos[d.feat.k] = { x = math.floor(nx), y = math.floor(ny) }
                    end
                end
            end
        end
    end)

    -- 松手: 同一输入匹配; 未移动 = 点击(摇杆使用中点按同样生效)
    UIS.InputEnded:Connect(function(input)
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
        for i = #A1FBDrags, 1, -1 do
            local d = A1FBDrags[i]
            local hit
            if t == Enum.UserInputType.Touch then
                hit = (d.input == input)
            else
                hit = (d.itype == Enum.UserInputType.MouseButton1)
            end
            if hit then
                table.remove(A1FBDrags, i)
                if not d.moved and d.feat then
                    A1FBTap(d.feat)
                end
            end
        end
    end)

    -- 状态颜色同步: 每 30 帧(约0.5s)刷新(主 UI 切换功能后钮色自动跟上)
    RS.Heartbeat:Connect(function()
        A1FBSyncTick = A1FBSyncTick + 1
        if A1FBSyncTick < 30 then return end
        A1FBSyncTick = 0
        for i = 1, #A1FBFeats do
            local k = A1FBFeats[i].k
            if A1FBBtns[k] then A1FBColor(k) end
        end
    end)

    -- 视口变化自动重排(仅影响未拖过的钮; 拖过的保留自定义位)
    pcall(function()
        local cam = game:GetService("Workspace").CurrentCamera
        if cam and cam.GetPropertyChangedSignal then
            cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() A1FBLayout() end)
        end
    end)
end
;(function() -- [R14] 模块作用域改用 IIFE: do 块同样占用外层寄存器, Luau 200 上限下脚本整体编译失败(无UI无提示的根因)
-- =====================================================================
-- 扩展模块: Drawing 系 ESP + 静默自瞄(Ray) + 本体变彩色 + 近战速度/传送/旋转
-- 通过 A1ESP / A1Silent / A1Rainbow / A1Swing / A1Teleport / A1Spin 接口表与 UI 交互
-- ESP: 方框/血条/名字 + 团队检测(Team.Color), 无可见性隐藏, 属性写入经 pcall 包裹
-- 自瞄: Ray.new 钩子重定向 + FOV 筛选 + 穿墙/队友检测 + 目标连线/FOV 圈/准心
-- 本体变彩色: Highlight 包裹本地角色, 彩虹色持续循环
-- =====================================================================
local A1Players = game:GetService("Players")
local A1RunService = game:GetService("RunService")
local A1UserInput = game:GetService("UserInputService")
local A1Workspace = game:GetService("Workspace")
local A1LocalPlayer = A1Players.LocalPlayer
local A1CheckCaller = checkcaller or function() return true end
local A1HookFunc = hookfunction

-- 颜色预设
local A1ColorPresets = {
    {name = "白色", color = Color3.fromRGB(255, 255, 255)},
    {name = "红色", color = Color3.fromRGB(255, 60, 60)},
    {name = "绿色", color = Color3.fromRGB(60, 255, 100)},
    {name = "蓝色", color = Color3.fromRGB(60, 150, 255)},
    {name = "黄色", color = Color3.fromRGB(255, 230, 0)},
    {name = "紫色", color = Color3.fromRGB(180, 60, 255)},
    {name = "青色", color = Color3.fromRGB(0, 255, 230)},
    {name = "粉色", color = Color3.fromRGB(255, 100, 200)},
    {name = "橙色", color = Color3.fromRGB(255, 150, 0)},
    {name = "灰色", color = Color3.fromRGB(150, 150, 150)},
}

-- 瞄准部位(删除"自选自瞄方式", 仅保留部位选择; 方式固定为 Ray)
local A1PartNames = {"头部", "身体", "自动"}
local A1PartKeys = {"Head", "Body", "Auto"}

-- 配置表(声明必须早于所有引用它们的闭包)
-- ESP 配置: 默认关 / 默认距离 2000 / 可见性不检测 / 团队颜色开 / 细度 0.8
local ESP_THIN = 0.8
local BOX_THICKNESS_BASE = 1
local BOX_OUTLINE_BASE   = 3
local NAME_SIZE_BASE     = 14
local A1EspCfg = {
    Enabled = false,            -- 默认关闭
    Box = true,                 -- 框
    HealthBar = true,           -- 血量
    Name = true,                -- 名称
    TeamCheck = true,           -- 队伍检测
    TeamColorEnabled = true,    -- 团队颜色(优先于自选色)
    MaxDistance = 3000,         -- 默认 3000 格(用户要求)
    ColorIndex = 1,             -- 白色(无队伍时回退色)
    -- 兼容字段, 默认细度 0.8
    BoxThickness          = BOX_THICKNESS_BASE * ESP_THIN,
    BoxOutlineThickness   = BOX_OUTLINE_BASE   * ESP_THIN,
    NameSize              = NAME_SIZE_BASE     * ESP_THIN,
    NameOutline           = true,
    HealthThickness       = 2,
    HealthOutlineThickness= 4,
    Skeleton              = false,  -- 骨骼(默认关)
    SkeletonThickness     = 1,
    DetailScale           = ESP_THIN, -- UI 细度滑条: 同步上述三个粗细/字号
}
-- 本体变彩色配置(彩虹 Highlight)
local A1RainbowCfg = {
    Enabled = false,
    Speed = 1, -- 每秒循环圈数
}
local A1SilentCfg = {
    Enabled = false,
    FOV = 85, -- 默认 FOV 圈 85px(用户指示 2026-10-23: FOV范围默认调整为85)
    MaxDistance = 500,
    HitChance = 100,
    HeadshotRate = 100,
    TargetPartIndex = 1, -- 头部
    WallCheck = true,    -- 默认开启
    TeamCheck = true,    -- 默认开启
    TargetLine = true,   -- 目标连线默认开启(用户指示 2026-10-23)
    InfoPanel = true, -- 静默自瞄目标信息面板: 目标名/距离/血量
    FOVCircle = true,
    CircleColorIndex = 1, -- 白色
    CircleRainbow = true, -- FOV圈彩色变换(默认开启)
    FixedFOV = true,
    FixedFOVY = 220, -- 固定FOV高度 220(用户指示 2026-10-23: 原230, 且删除其调整滑条)
    Crosshair = false,
    CrosshairSize = 6,
    CrosshairX = true, -- X形准心(对角线, 用户指示 2026-10-23); 关闭则用经典十字
}
local A1SilentPart = A1SilentCfg.TargetPartIndex
local function A1CurrentPartKey()
    return A1PartKeys[A1SilentPart] or "Head"
end

-- 布尔规范化: 部分 UI 库回调会传入控件对象/字符串而非纯布尔值,
-- 直接赋给配置会导致 if not Config.X 判定失效(开关显示与实控不符)。统一转成 boolean。
local function A1toBool(v)
    if type(v) == "boolean" then return v end
    if v == nil then return false end
    if type(v) == "table" then
        if v.Value ~= nil then return not not v.Value end
        if v.Enabled ~= nil then return not not v.Enabled end
        if v.Checked ~= nil then return not not v.Checked end
        return false
    end
    if type(v) == "string" then return v == "true" or v == "on" or v == "1" end
    return not not v
end

-- ESP/目标连线为 Drawing 系;
-- FOV 圈/准心仍为 ScreenGui Frame 系(渲染循环逐帧刷新 Size/Position/Color)。

-- ===== 功能开关全局注册设施(悬浮独立按钮用, 用户指示 2026-10-23) =====
-- UI 构建区的局部切换函数(穿墙/爬墙/高跳/速度等无模块 API 的功能)经
-- A1RegisterFeat 包装: 记录布尔状态到 A1FeatState 供悬浮按钮读取,
-- 并原样转发给原函数(UI 行为零变化)。模块 API 功能(A1Silent 等)
-- 不需要走这里, 悬浮按钮直接调其 setEnabled/getEnabled。
-- 注意: 必须用全局表/函数, 顶层 local 已达 Luau 200 寄存器上限。
A1FeatState = {}
A1Feats = {}
A1FeatSets = {} -- 快捷菜单专用: 与 UI 开关同一包装(记录 A1FeatState 后再转发),
-- 避免悬浮钮直调 A1Feats[key] 裸函数绕过状态记录(功能切了但按钮颜色/状态不同步)
function A1RegisterFeat(key, fn)
    A1Feats[key] = fn
    A1FeatState[key] = false
    local wrapper = function(v)
        v = A1toBool(v)
        A1FeatState[key] = v
        return fn(v)
    end
    A1FeatSets[key] = wrapper
    return wrapper
end
-- UI 局部功能统一设置入口(悬浮便捷按钮用): 经包装器记录状态;
-- UI 未构建(空框架路径)时兜底直调裸函数
function A1FeatSet(key, v)
    if type(A1FeatSets) == "table" and type(A1FeatSets[key]) == "function" then
        return A1FeatSets[key](v)
    end
    if type(A1Feats) == "table" and type(A1Feats[key]) == "function" then
        return A1Feats[key](v)
    end
end

local function A1Camera()
    local cam = A1Workspace.CurrentCamera
    if not cam then
        cam = A1Workspace:FindFirstChildWhichIsA("Camera")
    end
    return cam
end

local function A1IsAlive(player)
    if not player or not player.Character then return false end
    local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
    return humanoid ~= nil and humanoid.Health > 0
end

local function A1GetRootPart(character)
    if not character then return nil end
    return character:FindFirstChild("HumanoidRootPart")
        or character:FindFirstChild("Torso")
        or character:FindFirstChild("LowerTorso")
end

local function A1GetHead(character)
    return character and character:FindFirstChild("Head")
end

local function A1IsSameTeam(player)
    if not A1LocalPlayer.Team or not player.Team then return false end
    return player.Team == A1LocalPlayer.Team
end

-- 可见性射线参数复用(模块级单例, 避免每玩家每轮/每次调用新建 RaycastParams 造成 GC 压力)
local A1VisParams = RaycastParams.new()
A1VisParams.FilterType = Enum.RaycastFilterType.Exclude

local function A1IsVisible(target, character)
    if not target then return false end
    local cam = A1Camera()
    if not cam then return true end
    local origin = cam.CFrame.Position
    local direction = target.Position - origin
    -- 复用模块级 RaycastParams(仅改过滤表), 避免每次调用新建造成 GC 压力
    -- 本地角色未就绪时过滤表含 nil, workspace:Raycast 直接报错;
    -- 自瞄 Ray 钩子内调用无 pcall, 会顺着钩子炸进游戏线程
    -- [VAPE 借鉴] 过滤表排除 Camera: 第一人称下视线起点就是相机位置,
    -- 挂在相机下的视图模型(手臂/枪械)会挡住射线, 目标被误判为不可见
    local A1Filter = {A1LocalPlayer.Character, character}
    if not A1Filter[1] then table.remove(A1Filter, 1) end
    if cam then table.insert(A1Filter, cam) end
    A1VisParams.FilterDescendantsInstances = A1Filter
    local hit = A1Workspace:Raycast(origin, direction, A1VisParams)
    return not hit or hit.Instance:IsDescendantOf(character)
end

local function A1GetAimPosition()
    if A1SilentCfg.FixedFOV then
        local cam = A1Camera()
        local viewport = cam and cam.ViewportSize or Vector2.new(1920, 1080)
        return Vector2.new(viewport.X / 2, A1SilentCfg.FixedFOVY)
    else
        return A1UserInput:GetMouseLocation()
    end
end

-- =====================================================================
-- ESP 绘制: Drawing 系(每玩家 4 条框线 + 4 条描边 + 血条/血底 + 名字)
-- =====================================================================
local function A1NewDrawing(drawType)
    if type(Drawing) ~= "table" or not Drawing.new then return nil end
    local ok, drawing = pcall(function() return Drawing.new(drawType) end)
    return ok and drawing or nil
end
local function A1SetProp(obj, key, value)
    if not obj then return false end
    local ok = pcall(function() obj[key] = value end)
    return ok
end
-- 数值/布尔规范化(配置可能被 UI 传入控件对象)
local function A1Num(v, fallback)
    if type(v) == "number" then return v end
    if type(v) == "string" then return tonumber(v) or fallback end
    if type(v) == "table" then
        for _, key in ipairs({"Value", "Current", "Data", "Min"}) do
            if type(v[key]) == "number" then return v[key] end
        end
    end
    return fallback
end

local A1EspObjects = {}

local A1BoneR15 = {
    {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
    {"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
    {"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}
local A1BoneR6 = {
    {"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
    {"Torso", "Left Leg"}, {"Torso", "Right Leg"},
}

local function A1CreateEspObjects()
    local esp = {}
    esp.BoxOutline = {}
    esp.Box = {}
    for i = 1, 4 do
        esp.BoxOutline[i] = A1NewDrawing("Line")
        if esp.BoxOutline[i] then
            A1SetProp(esp.BoxOutline[i], "Thickness", A1Num(A1EspCfg.BoxOutlineThickness, 2.4))
            A1SetProp(esp.BoxOutline[i], "Color", Color3.fromRGB(0, 0, 0))
            A1SetProp(esp.BoxOutline[i], "Visible", false)
        end
        esp.Box[i] = A1NewDrawing("Line")
        if esp.Box[i] then
            A1SetProp(esp.Box[i], "Thickness", A1Num(A1EspCfg.BoxThickness, 0.8))
            A1SetProp(esp.Box[i], "Visible", false)
        end
    end
    esp.HealthOutline = A1NewDrawing("Line")
    if esp.HealthOutline then
        A1SetProp(esp.HealthOutline, "Thickness", A1Num(A1EspCfg.HealthOutlineThickness, 4))
        A1SetProp(esp.HealthOutline, "Color", Color3.fromRGB(0, 0, 0))
        A1SetProp(esp.HealthOutline, "Visible", false)
    end
    esp.HealthBar = A1NewDrawing("Line")
    if esp.HealthBar then
        A1SetProp(esp.HealthBar, "Thickness", A1Num(A1EspCfg.HealthThickness, 2))
        A1SetProp(esp.HealthBar, "Visible", false)
    end
    esp.Name = A1NewDrawing("Text")
    if esp.Name then
        A1SetProp(esp.Name, "Size", A1Num(A1EspCfg.NameSize, 11.2))
        A1SetProp(esp.Name, "Center", true)
        A1SetProp(esp.Name, "Outline", A1EspCfg.NameOutline and true or false)
        A1SetProp(esp.Name, "Color", Color3.fromRGB(255, 255, 255))
        A1SetProp(esp.Name, "Visible", false)
    end
    esp.Skeleton = {}
    for i = 1, 14 do
        esp.Skeleton[i] = A1NewDrawing("Line")
        if esp.Skeleton[i] then
            A1SetProp(esp.Skeleton[i], "Thickness", A1Num(A1EspCfg.SkeletonThickness, 1))
            A1SetProp(esp.Skeleton[i], "Visible", false)
        end
    end
    return esp
end

local function A1EachDrawing(esp, fn)
    if not esp then return end
    if esp.Box then for i = 1, 4 do if esp.Box[i] then fn(esp.Box[i]) end end end
    if esp.BoxOutline then for i = 1, 4 do if esp.BoxOutline[i] then fn(esp.BoxOutline[i]) end end end
    if esp.Skeleton then for i = 1, 14 do if esp.Skeleton[i] then fn(esp.Skeleton[i]) end end end
    local others = {esp.HealthOutline, esp.HealthBar, esp.Name}
    for i = 1, 3 do if others[i] then fn(others[i]) end end
end
local function A1RemoveEspObjects(esp)
    if not esp then return end
    A1EachDrawing(esp, function(obj) pcall(function() obj:Remove() end) end)
end
local function A1HideEspObjects(esp)
    if not esp then return end
    A1EachDrawing(esp, function(obj) pcall(function() obj.Visible = false end) end)
end
local function A1HideAllEsp()
    for _, esp in pairs(A1EspObjects) do A1HideEspObjects(esp) end
end

for _, player in ipairs(A1Players:GetPlayers()) do
    if player ~= A1LocalPlayer then A1EspObjects[player] = A1CreateEspObjects() end
end
A1Players.PlayerAdded:Connect(function(player)
    if player ~= A1LocalPlayer and not A1EspObjects[player] then
        A1EspObjects[player] = A1CreateEspObjects()
    end
end)
A1Players.PlayerRemoving:Connect(function(player)
    if A1EspObjects[player] then
        A1RemoveEspObjects(A1EspObjects[player])
        A1EspObjects[player] = nil
    end
end)


-- ESP 渲染主函数
local function A1RenderEsp()
    if not A1EspCfg.Enabled then A1HideAllEsp(); return end

    local validPlayers = {}
    for _, player in ipairs(A1Players:GetPlayers()) do validPlayers[player] = true end
    for player, esp in pairs(A1EspObjects) do
        if not validPlayers[player] then
            A1RemoveEspObjects(esp)
            A1EspObjects[player] = nil
        end
    end


    local cam = A1Camera()
    if not cam then A1HideAllEsp(); return end
    local myChar = A1LocalPlayer.Character
    local myRoot = myChar and A1GetRootPart(myChar)

    local maxDistance  = A1Num(A1EspCfg.MaxDistance, 3000)
    local showBox      = A1EspCfg.Box and true or false
    local showHealth   = A1EspCfg.HealthBar and true or false
    local showName     = A1EspCfg.Name and true or false
    local showSkeleton = A1EspCfg.Skeleton and true or false
    local teamColorOn  = A1EspCfg.TeamColorEnabled and true or false
    local boxThick     = A1Num(A1EspCfg.BoxThickness, 0.8)
    local outlineThick = A1Num(A1EspCfg.BoxOutlineThickness, 2.4)
    local nameSize     = A1Num(A1EspCfg.NameSize, 11.2)
    local boneThick    = A1Num(A1EspCfg.SkeletonThickness, 1)
    local baseColor    = (A1ColorPresets[A1EspCfg.ColorIndex] or A1ColorPresets[1]).color

    for player, esp in pairs(A1EspObjects) do
        local ok = pcall(function()
            local function skip() A1HideEspObjects(esp) end

            local ready = esp.Box and esp.Box[1] and esp.Box[2] and esp.Box[3] and esp.Box[4]
                and esp.BoxOutline and esp.BoxOutline[1] and esp.BoxOutline[2]
                and esp.BoxOutline[3] and esp.BoxOutline[4]
                and esp.HealthBar and esp.HealthOutline and esp.Name
            if not ready then return skip() end

            if player == A1LocalPlayer or not player.Parent then return skip() end
            local character = player.Character
            if not character or not A1IsAlive(player) then return skip() end
            if A1EspCfg.TeamCheck and A1IsSameTeam(player) then return skip() end

            local rootPart = A1GetRootPart(character)
            local head = A1GetHead(character)
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            if not rootPart or not head or not humanoid then return skip() end

            local dist3D = myRoot and (rootPart.Position - myRoot.Position).Magnitude
                or (rootPart.Position - cam.CFrame.Position).Magnitude
            if dist3D > maxDistance then return skip() end

            local headPos = head.Position
            local feetPos = rootPart.Position - Vector3.new(0, 3, 0)
            local topPos  = headPos + Vector3.new(0, 0.5, 0)

            local rootScreen, rootOnScreen = cam:WorldToViewportPoint(rootPart.Position)
            local headScreen = cam:WorldToViewportPoint(topPos)
            local feetScreen = cam:WorldToViewportPoint(feetPos)
            if not rootOnScreen or rootScreen.Z <= 0 then return skip() end


            local color = baseColor
            if teamColorOn and player.TeamColor then color = player.TeamColor.Color end

            local boxTop, boxBottom = headScreen.Y, feetScreen.Y
            local boxHeight = math.abs(boxBottom - boxTop)
            local boxWidth = boxHeight * 0.6
            local centerX = rootScreen.X

            if showBox then
                esp.Box[1].From = Vector2.new(centerX - boxWidth / 2, boxTop)
                esp.Box[1].To   = Vector2.new(centerX + boxWidth / 2, boxTop)
                esp.Box[2].From = Vector2.new(centerX + boxWidth / 2, boxTop)
                esp.Box[2].To   = Vector2.new(centerX + boxWidth / 2, boxBottom)
                esp.Box[3].From = Vector2.new(centerX + boxWidth / 2, boxBottom)
                esp.Box[3].To   = Vector2.new(centerX - boxWidth / 2, boxBottom)
                esp.Box[4].From = Vector2.new(centerX - boxWidth / 2, boxBottom)
                esp.Box[4].To   = Vector2.new(centerX - boxWidth / 2, boxTop)
                for i = 1, 4 do
                    esp.Box[i].Color = color
                    esp.Box[i].Thickness = boxThick
                    esp.Box[i].Visible = true
                    esp.BoxOutline[i].From = esp.Box[i].From
                    esp.BoxOutline[i].To   = esp.Box[i].To
                    esp.BoxOutline[i].Thickness = outlineThick
                    esp.BoxOutline[i].Visible = true
                end
            else
                for i = 1, 4 do esp.Box[i].Visible = false; esp.BoxOutline[i].Visible = false end
            end

            if showHealth then
                local maxHp = humanoid.MaxHealth > 0 and humanoid.MaxHealth or 100
                local hpRatio = math.clamp(humanoid.Health / maxHp, 0, 1)
                local hHeight = boxHeight * hpRatio
                esp.HealthBar.Visible = true
                esp.HealthBar.Color = Color3.fromHSV(hpRatio / 2.5, 0.89, 0.75)
                esp.HealthBar.From = Vector2.new(centerX - boxWidth / 2 - 6, boxBottom)
                esp.HealthBar.To   = Vector2.new(centerX - boxWidth / 2 - 6, boxBottom - hHeight)
                esp.HealthOutline.Visible = true
                esp.HealthOutline.From = Vector2.new(centerX - boxWidth / 2 - 6, boxTop)
                esp.HealthOutline.To   = Vector2.new(centerX - boxWidth / 2 - 6, boxBottom)
            else
                esp.HealthBar.Visible = false
                esp.HealthOutline.Visible = false
            end

            if showName then
                esp.Name.Visible = true
                esp.Name.Text = player.DisplayName
                esp.Name.Position = Vector2.new(centerX, boxTop - math.max(12, nameSize + 4))
                esp.Name.Size = nameSize
                esp.Name.Color = color
            else
                esp.Name.Visible = false
            end

            if esp.Skeleton then
                local bones = character:FindFirstChild("Torso") and A1BoneR6 or A1BoneR15
                if showSkeleton then
                    for i, bone in ipairs(bones) do
                        local line = esp.Skeleton[i]
                        if line then
                            local p1 = character:FindFirstChild(bone[1])
                            local p2 = character:FindFirstChild(bone[2])
                            local drawable = false
                            if p1 and p2 then
                                local s1, o1 = cam:WorldToViewportPoint(p1.Position)
                                local s2, o2 = cam:WorldToViewportPoint(p2.Position)
                                if o1 and o2 and s1.Z > 0 and s2.Z > 0 then
                                    line.From = Vector2.new(s1.X, s1.Y)
                                    line.To   = Vector2.new(s2.X, s2.Y)
                                    line.Color = color
                                    line.Thickness = boneThick
                                    drawable = true
                                end
                            end
                            line.Visible = drawable
                        end
                    end
                else
                    for i = 1, 14 do
                        if esp.Skeleton[i] then esp.Skeleton[i].Visible = false end
                    end
                end
                for i = (showSkeleton and #bones or 0) + 1, 14 do
                    if esp.Skeleton[i] then esp.Skeleton[i].Visible = false end
                end
            end
        end)
        if not ok then A1HideEspObjects(esp) end
    end
end
-- =====================================================================
-- 静默自瞄: 目标获取 + Ray.new 钩子(方式固定 Ray)
-- =====================================================================
local A1IsTargeting = false

local function A1GetTarget()
    if A1IsTargeting then return nil end
    A1IsTargeting = true
    -- 重入标志必须任何路径都复位(防报错后标志卡死, 自瞄失效)
    local okA1T, resA1T = pcall(function()
    local closestPart, closestDistance = nil, math.huge
    local cam = A1Camera()
    if cam then
        local aimPoint = A1GetAimPosition()
        local cameraPos = cam.CFrame.Position
        for _, player in ipairs(A1Players:GetPlayers()) do
            if player ~= A1LocalPlayer and A1IsAlive(player)
                and not (A1SilentCfg.TeamCheck and A1IsSameTeam(player)) then
                local character = player.Character
                local rootPart = A1GetRootPart(character)
                local head = A1GetHead(character)
                if rootPart and head then
                    local dist3D = (rootPart.Position - cameraPos).Magnitude
                    if dist3D <= A1SilentCfg.MaxDistance then
                        local checkPart = rootPart
                        if A1CurrentPartKey() == "Head" then
                            checkPart = head
                        end
                        local screenPos, onScreen = cam:WorldToViewportPoint(checkPart.Position)
                        if onScreen then
                            local screenDistance = (Vector2.new(screenPos.X, screenPos.Y) - aimPoint).Magnitude
                            if screenDistance <= A1SilentCfg.FOV and screenDistance < closestDistance then
                                local canSee = true
                                if A1SilentCfg.WallCheck then
                                    -- 本函数经 Ray 钩子调用, 无 pcall 保护:
                                    -- 射线一报错就炸进游戏线程, 且重入标志永久卡死
                                    local okVis, visRes = pcall(A1IsVisible, checkPart, character)
                                    canSee = okVis and visRes or false
                                end
                                if canSee then
                                    if A1CurrentPartKey() == "Auto" then
                                        if math.random(1, 100) <= A1SilentCfg.HeadshotRate then
                                            closestPart = head
                                        else
                                            closestPart = rootPart
                                        end
                                    else
                                        closestPart = checkPart
                                    end
                                    closestDistance = screenDistance
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return closestPart
    end)
    A1IsTargeting = false
    if not okA1T then return nil end
    return resA1T
end

local A1OriginalRay = nil
local A1RayHooked = false

local function A1SetupRayHook()
    if not A1HookFunc or A1RayHooked then return A1RayHooked end
    local function hookedRay(origin, direction)
        if A1SilentCfg.Enabled and not A1CheckCaller() and not A1IsTargeting
            and math.random(1, 100) <= A1SilentCfg.HitChance then
            local target = A1GetTarget()
            if target then
                direction = (target.Position - origin).Unit * direction.Magnitude
            end
        end
        return A1OriginalRay(origin, direction)
    end
    local ok, orig = pcall(A1HookFunc, Ray.new, hookedRay)
    if ok and orig then
        A1OriginalRay = orig
        A1RayHooked = true
    end
    return A1RayHooked
end

-- =====================================================================
-- FOV 圆圈 / 准心 / 目标连线 GUI 
-- =====================================================================
local A1FovGui = Instance.new("ScreenGui")
A1FovGui.Name = "A1FovGui"
A1FovGui.IgnoreGuiInset = true
A1FovGui.ResetOnSpawn = false
-- gethui/CoreGui 无写入权限时降级 PlayerGui; 全部失败也绝不中断加载
do
    local parent = A1ResolveGuiParent()
    if parent then
        pcall(function()
            A1FovGui.Parent = parent
        end)
    end
end

local A1FovFrame = Instance.new("Frame", A1FovGui)
A1FovFrame.Name = "A1FovFrame"
A1FovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
A1FovFrame.Size = UDim2.fromOffset(A1SilentCfg.FOV * 2, A1SilentCfg.FOV * 2)
A1FovFrame.BackgroundTransparency = 1
A1FovFrame.Visible = false
Instance.new("UICorner", A1FovFrame).CornerRadius = UDim.new(1, 0)
local A1FovStroke = Instance.new("UIStroke", A1FovFrame)
A1FovStroke.Thickness = 1
A1FovStroke.Color = Color3.fromRGB(255, 255, 255)
A1FovStroke.Transparency = 0.5

-- 准心圆点(Frame + UICorner 圆形)
local A1DrawCircle = Instance.new("Frame", A1FovGui)
A1DrawCircle.Name = "A1CrossDot"
A1DrawCircle.AnchorPoint = Vector2.new(0.5, 0.5)
A1DrawCircle.Size = UDim2.fromOffset(6, 6)
A1DrawCircle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
A1DrawCircle.BorderSizePixel = 0
A1DrawCircle.Visible = false
Instance.new("UICorner", A1DrawCircle).CornerRadius = UDim.new(1, 0)

-- 准心十字(两条 1px 细 Frame)
local A1CrossLine1 = Instance.new("Frame", A1FovGui)
local A1CrossLine2 = Instance.new("Frame", A1FovGui)
A1CrossLine1.Name = "A1CrossH" -- 横线
A1CrossLine2.Name = "A1CrossV" -- 竖线
for _, line in ipairs({A1CrossLine1, A1CrossLine2}) do
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    line.BorderSizePixel = 0
    line.Visible = false
end
-- 准心X形(两条 1px 细 Frame, Rotation ±45 绕锚点旋转成对角线)
-- [用户指示 2026-10-23] 显示准心添加 X 形准心; 与经典十字二选一(A1SilentCfg.CrosshairX)
local A1CrossLineX1 = Instance.new("Frame", A1FovGui)
local A1CrossLineX2 = Instance.new("Frame", A1FovGui)
A1CrossLineX1.Name = "A1CrossX1"
A1CrossLineX2.Name = "A1CrossX2"
for _, line in ipairs({A1CrossLineX1, A1CrossLineX2}) do
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    line.BorderSizePixel = 0
    line.Visible = false
end
A1CrossLineX1.Rotation = 45
A1CrossLineX2.Rotation = -45

-- 目标连线: 准心 -> 目标 黄色线(Drawing Line)
local A1TargetLine = A1NewDrawing("Line")
if A1TargetLine then
    A1TargetLine.Thickness = 1
    A1TargetLine.Color = Color3.fromRGB(255, 255, 0)
    A1TargetLine.Visible = false
end

-- =====================================================================
-- 静默自瞄目标信息面板 
-- ScreenGui 挂 LocalPlayer.PlayerGui(ResetOnSpawn=false 不随重生清空)
-- =====================================================================
local A1InfoGui = Instance.new("ScreenGui")
A1InfoGui.Name = "A1InfoGui"
A1InfoGui.IgnoreGuiInset = true
A1InfoGui.ResetOnSpawn = false
do
    local okP = pcall(function()
        local pg = A1LocalPlayer and A1LocalPlayer:FindFirstChild("PlayerGui")
        if pg then A1InfoGui.Parent = pg end
    end)
    if not A1InfoGui.Parent then
        pcall(function() A1InfoGui.Parent = game:GetService("CoreGui") end)
    end
end

local A1InfoFrame = Instance.new("Frame", A1InfoGui)
A1InfoFrame.Name = "InfoFrame"
A1InfoFrame.Size = UDim2.new(0, 180, 0, 70)
A1InfoFrame.Position = UDim2.new(1, -190, 0.5, -35) -- 右侧居中
A1InfoFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
A1InfoFrame.BackgroundTransparency = 0.2
A1InfoFrame.BorderSizePixel = 0
A1InfoFrame.Visible = false
A1InfoFrame.Active = true
Instance.new("UICorner", A1InfoFrame).CornerRadius = UDim.new(0, 6)

local A1InfoText = Instance.new("TextLabel", A1InfoFrame)
A1InfoText.Name = "InfoText"
A1InfoText.Size = UDim2.new(1, -10, 1, -10)
A1InfoText.Position = UDim2.new(0, 5, 0, 5)
A1InfoText.BackgroundTransparency = 1
A1InfoText.Font = Enum.Font.Gotham
A1InfoText.TextSize = 12
A1InfoText.TextColor3 = Color3.fromRGB(255, 255, 255)
A1InfoText.TextXAlignment = Enum.TextXAlignment.Left
A1InfoText.TextYAlignment = Enum.TextYAlignment.Top
A1InfoText.Text = ""

-- 可拖拽(鼠标左键 + 触控; InputChanged/InputEnded 均做类型与判空保护)
do
    local dragging = false
    local dragStart = Vector2.new(0, 0)
    local startPos = A1InfoFrame.Position
    A1InfoFrame.InputBegan:Connect(function(input)
        if input and (input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = true
            dragStart = input.Position
            startPos = A1InfoFrame.Position
        end
    end)
    A1UserInput.InputChanged:Connect(function(input)
        if not dragging then return end
        if not input or not input.Position then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = input.Position - dragStart
        -- UDim2 为 X/Y 嵌套结构(各含 Scale/Offset), 拖动偏移按嵌套字段计算
        A1InfoFrame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end)
    A1UserInput.InputEnded:Connect(function(input)
        if input and (input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
        end
    end)
end

-- =====================================================================
-- 接口表(UI 层只面对这两个表)
-- =====================================================================
local A1EspToggleObj = nil
local A1EspSyncing = false
local function A1EspSyncUI(v)
    if A1EspToggleObj and not A1EspSyncing then
        A1EspSyncing = true
        pcall(function() A1EspToggleObj.set(v) end)
        A1EspSyncing = false
    end
end

A1ESP = {
    attachToggle = function(obj) A1EspToggleObj = obj end,
    isSyncing = function() return A1EspSyncing end,
    setEnabled = function(v)
        v = A1toBool(v)
        -- Drawing 系无容器概念: Drawing.new 失败时 A1EspObjects 为空表,
        -- 渲染层已 pcall 兜底; 此处只切开关 + 同步 UI, 关闭时立即隐藏全部 Drawing 对象
        A1EspCfg.Enabled = v
        A1EspSyncUI(v)
        if not v then A1HideAllEsp() end
        return v
    end,
    getEnabled = function() return A1EspCfg.Enabled end,
    setMaxDistance = function(v)
        -- Drawing 系无 gui.MaxDistance; 距离在 A1RenderEsp 内按配置逐帧判断
        -- 上限 2000(游戏实际有效距离仅~500, 3000/20000 无意义)
        A1EspCfg.MaxDistance = math.clamp(tonumber(v) or A1EspCfg.MaxDistance, 50, 20000)
    end,
    getMaxDistance = function() return A1EspCfg.MaxDistance end,
    setDetail = function(v)
        -- 细度滑条同步三件套: 框粗/描边粗/字号(渲染层每帧读配置)
        v = math.clamp(tonumber(v) or ESP_THIN, 0.2, 2)
        A1EspCfg.DetailScale = v
        A1EspCfg.BoxThickness = BOX_THICKNESS_BASE * v
        A1EspCfg.BoxOutlineThickness = BOX_OUTLINE_BASE * v
        A1EspCfg.NameSize = NAME_SIZE_BASE * v
    end,
    getDetail = function() return A1EspCfg.DetailScale or ESP_THIN end,
    setBox = function(v) A1EspCfg.Box = A1toBool(v) end,
    getBox = function() return A1EspCfg.Box end,
    setHealthBar = function(v) A1EspCfg.HealthBar = A1toBool(v) end,
    getHealthBar = function() return A1EspCfg.HealthBar end,
    setName = function(v) A1EspCfg.Name = A1toBool(v) end,
    getName = function() return A1EspCfg.Name end,
    setTeamCheck = function(v) A1EspCfg.TeamCheck = A1toBool(v) end,
    getTeamCheck = function() return A1EspCfg.TeamCheck end,
    setTeamColor = function(v) A1EspCfg.TeamColorEnabled = A1toBool(v) end,
    getTeamColor = function() return A1EspCfg.TeamColorEnabled end,
    cycleColor = function()
        A1EspCfg.ColorIndex = A1EspCfg.ColorIndex % #A1ColorPresets + 1
        return A1ColorPresets[A1EspCfg.ColorIndex].name
    end,
    getColorName = function() return A1ColorPresets[A1EspCfg.ColorIndex].name end,
}

local A1SilentToggleObj = nil
local A1SilentSyncing = false
local function A1SilentSyncUI(v)
    if A1SilentToggleObj and not A1SilentSyncing then
        A1SilentSyncing = true
        pcall(function() A1SilentToggleObj.set(v) end)
        A1SilentSyncing = false
    end
end

A1Silent = {
    attachToggle = function(obj) A1SilentToggleObj = obj end,
    isSyncing = function() return A1SilentSyncing end,
    setEnabled = function(v)
        v = A1toBool(v)
        A1SilentCfg.Enabled = v
        A1SilentSyncUI(v)
        if v then
            A1SetupRayHook()
        else
            A1FovFrame.Visible = false
            if A1TargetLine then A1TargetLine.Visible = false end
            if A1DrawCircle then A1DrawCircle.Visible = false end
            if A1CrossLine1 then A1CrossLine1.Visible = false end
            if A1CrossLine2 then A1CrossLine2.Visible = false end
            if A1CrossLineX1 then A1CrossLineX1.Visible = false end
            if A1CrossLineX2 then A1CrossLineX2.Visible = false end
            -- 关闭自瞄时立即隐藏目标信息面板(不等下一帧渲染)
            if A1InfoFrame then A1InfoFrame.Visible = false end
        end
        return v
    end,
    getEnabled = function() return A1SilentCfg.Enabled end,
    setFOV = function(v) A1SilentCfg.FOV = tonumber(v) or A1SilentCfg.FOV end,
    getFOV = function() return A1SilentCfg.FOV end,
    setMaxDistance = function(v) A1SilentCfg.MaxDistance = tonumber(v) or A1SilentCfg.MaxDistance end,
    getMaxDistance = function() return A1SilentCfg.MaxDistance end,
    setHitChance = function(v) A1SilentCfg.HitChance = tonumber(v) or A1SilentCfg.HitChance end,
    getHitChance = function() return A1SilentCfg.HitChance end,
    setHeadshotRate = function(v) A1SilentCfg.HeadshotRate = tonumber(v) or A1SilentCfg.HeadshotRate end,
    getHeadshotRate = function() return A1SilentCfg.HeadshotRate end,
    cycleTargetPart = function()
        A1SilentPart = A1SilentPart % #A1PartNames + 1
        A1SilentCfg.TargetPartIndex = A1SilentPart
        return A1PartNames[A1SilentPart]
    end,
    getTargetPartName = function() return A1PartNames[A1SilentPart] or "头部" end,
    setWallCheck = function(v) A1SilentCfg.WallCheck = A1toBool(v) end,
    getWallCheck = function() return A1SilentCfg.WallCheck end,
    setTeamCheck = function(v) A1SilentCfg.TeamCheck = A1toBool(v) end,
    getTeamCheck = function() return A1SilentCfg.TeamCheck end,
    setTargetLine = function(v) A1SilentCfg.TargetLine = A1toBool(v) end,
    getTargetLine = function() return A1SilentCfg.TargetLine end,
    setInfoPanel = function(v) A1SilentCfg.InfoPanel = A1toBool(v) end,
    getInfoPanel = function() return A1SilentCfg.InfoPanel end,
    setFOVCircle = function(v) A1SilentCfg.FOVCircle = A1toBool(v) end,
    getFOVCircle = function() return A1SilentCfg.FOVCircle end,
    cycleCircleColor = function()
        A1SilentCfg.CircleColorIndex = A1SilentCfg.CircleColorIndex % #A1ColorPresets + 1
        return A1ColorPresets[A1SilentCfg.CircleColorIndex].name
    end,
    getCircleColorName = function() return A1ColorPresets[A1SilentCfg.CircleColorIndex].name end,
    setCircleRainbow = function(v) A1SilentCfg.CircleRainbow = A1toBool(v) end,
    getCircleRainbow = function() return A1SilentCfg.CircleRainbow end,
    setFixedFOV = function(v) A1SilentCfg.FixedFOV = A1toBool(v) end,
    getFixedFOV = function() return A1SilentCfg.FixedFOV end,
    setFixedFOVY = function(v) A1SilentCfg.FixedFOVY = tonumber(v) or A1SilentCfg.FixedFOVY end,
    getFixedFOVY = function() return A1SilentCfg.FixedFOVY end,
    setCrosshair = function(v) A1SilentCfg.Crosshair = A1toBool(v) end,
    getCrosshair = function() return A1SilentCfg.Crosshair end,
    setCrosshairSize = function(v) A1SilentCfg.CrosshairSize = tonumber(v) or A1SilentCfg.CrosshairSize end,
    getCrosshairSize = function() return A1SilentCfg.CrosshairSize end,
    setCrosshairX = function(v) A1SilentCfg.CrosshairX = A1toBool(v) end,
    getCrosshairX = function() return A1SilentCfg.CrosshairX end,
}

-- =====================================================================
-- 本体变彩色: Highlight 包裹本地角色, 彩虹色持续循环(默认关闭)
-- =====================================================================
local A1RainbowToggleObj = nil
local A1RainbowSyncing = false
local function A1RainbowSyncUI(v)
    if A1RainbowToggleObj and not A1RainbowSyncing then
        A1RainbowSyncing = true
        pcall(function() A1RainbowToggleObj.set(v) end)
        A1RainbowSyncing = false
    end
end

local A1RainbowHL = nil    -- 当前 Highlight 实例
local A1RainbowBound = nil -- 当前被包裹的角色

local function A1RainbowDestroy()
    if A1RainbowHL then
        pcall(function() A1RainbowHL:Destroy() end)
    end
    A1RainbowHL = nil
    A1RainbowBound = nil
end

local function A1RainbowEnsure(char)
    if not char then return end
    if A1RainbowHL and A1RainbowBound == char and A1RainbowHL.Parent then return end
    A1RainbowDestroy()
    local ok, hl = pcall(function()
        local h = Instance.new("Highlight")
        h.Name = "A1RainbowHighlight"
        h.Adornee = char
        h.FillColor = Color3.fromRGB(255, 0, 0)
        h.OutlineColor = Color3.fromRGB(255, 0, 0)
        h.FillTransparency = 0.55
        h.OutlineTransparency = 0
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent = char
        return h
    end)
    if ok then
        A1RainbowHL = hl
        A1RainbowBound = char
    end
end

local function A1RainbowUpdate()
    local char = A1LocalPlayer and A1LocalPlayer.Character
    if not char then return end
    A1RainbowEnsure(char)
    if not A1RainbowHL then return end
    local hue = (tick() * A1RainbowCfg.Speed) % 1
    local c = Color3.fromHSV(hue, 1, 1)
    A1RainbowHL.FillColor = c
    A1RainbowHL.OutlineColor = c
end

-- 角色重生: 旧 Highlight 随角色销毁, 新角色在下一帧 Ensure 时重建
A1LocalPlayer.CharacterAdded:Connect(function()
    A1RainbowHL = nil
    A1RainbowBound = nil
end)

A1Rainbow = {
    attachToggle = function(obj) A1RainbowToggleObj = obj end,
    isSyncing = function() return A1RainbowSyncing end,
    setEnabled = function(v)
        v = A1toBool(v)
        A1RainbowCfg.Enabled = v
        A1RainbowSyncUI(v)
        if not v then
            A1RainbowDestroy()
        elseif A1LocalPlayer and A1LocalPlayer.Character then
            A1RainbowEnsure(A1LocalPlayer.Character)
        end
        return v
    end,
    getEnabled = function() return A1RainbowCfg.Enabled end,
}

-- =====================================================================
-- 主渲染循环(整体 pcall 保护 + 连续错误熔断, 防单帧错误刷屏/卡死)
-- =====================================================================
local A1RenderBody = function()
    local cam = A1Camera()

    -- 本体变彩色(彩虹 Highlight)
    if A1RainbowCfg.Enabled then
        A1RainbowUpdate()
    end

    -- FOV 圆圈
    local showFOV = A1SilentCfg.Enabled and A1SilentCfg.FOVCircle
    A1FovFrame.Visible = showFOV and true or false
    if cam then
        A1FovFrame.Size = UDim2.fromOffset(A1SilentCfg.FOV * 2, A1SilentCfg.FOV * 2)
        A1FovFrame.Position = A1SilentCfg.FixedFOV
            and UDim2.new(0.5, 0, 0, A1SilentCfg.FixedFOVY)
            or UDim2.new(0.5, 0, 0.5, 0)
        -- FOV圈彩色变换(默认开): 随时间循环色相; 关闭时用预设色
        if A1SilentCfg.CircleRainbow then
            A1FovStroke.Color = Color3.fromHSV((tick() * 0.15) % 1, 0.85, 1)
        else
            A1FovStroke.Color = A1ColorPresets[A1SilentCfg.CircleColorIndex].color
        end
        A1FovStroke.Thickness = 1
        A1FovStroke.Transparency = 0.5
    end

    -- 准心(圆点 + 十字) 
    local aimPos = A1GetAimPosition()
    local crossSize = A1SilentCfg.CrosshairSize
    local showCH = A1SilentCfg.Enabled and A1SilentCfg.Crosshair
    local chColor = A1SilentCfg.CircleRainbow and Color3.fromHSV((tick() * 0.15) % 1, 0.85, 1)
        or A1ColorPresets[A1SilentCfg.CircleColorIndex].color
    if A1DrawCircle then
        A1DrawCircle.Position = UDim2.fromOffset(aimPos.X, aimPos.Y)
        A1DrawCircle.Size = UDim2.fromOffset(crossSize, crossSize)
        A1DrawCircle.BackgroundColor3 = chColor
        A1DrawCircle.Visible = showCH and true or false
    end
    if A1CrossLine1 and A1CrossLine2 then
        A1CrossLine1.BackgroundColor3 = chColor
        A1CrossLine2.BackgroundColor3 = chColor
        if showCH and not A1SilentCfg.CrosshairX then
            A1CrossLine1.Size = UDim2.fromOffset(crossSize * 2, 1)
            A1CrossLine1.Position = UDim2.fromOffset(aimPos.X, aimPos.Y)
            A1CrossLine2.Size = UDim2.fromOffset(1, crossSize * 2)
            A1CrossLine2.Position = UDim2.fromOffset(aimPos.X, aimPos.Y)
            A1CrossLine1.Visible = true
            A1CrossLine2.Visible = true
        else
            A1CrossLine1.Visible = false
            A1CrossLine2.Visible = false
        end
    end
    -- X形准心(用户指示 2026-10-23): 两条 ±45° 对角线, 与经典十字二选一
    if A1CrossLineX1 and A1CrossLineX2 then
        A1CrossLineX1.BackgroundColor3 = chColor
        A1CrossLineX2.BackgroundColor3 = chColor
        if showCH and A1SilentCfg.CrosshairX then
            A1CrossLineX1.Size = UDim2.fromOffset(crossSize * 2, 1)
            A1CrossLineX1.Position = UDim2.fromOffset(aimPos.X, aimPos.Y)
            A1CrossLineX2.Size = UDim2.fromOffset(crossSize * 2, 1)
            A1CrossLineX2.Position = UDim2.fromOffset(aimPos.X, aimPos.Y)
            A1CrossLineX1.Visible = true
            A1CrossLineX2.Visible = true
        else
            A1CrossLineX1.Visible = false
            A1CrossLineX2.Visible = false
        end
    end

    -- 目标连线 / 目标信息面板 
    local currentTarget = nil
    if A1SilentCfg.Enabled and (A1SilentCfg.TargetLine or A1SilentCfg.InfoPanel) then
        currentTarget = A1GetTarget()
    end
    if A1TargetLine then
        if currentTarget and A1SilentCfg.TargetLine and cam then
            local sp, onScreen = cam:WorldToViewportPoint(currentTarget.Position)
            if onScreen and sp.Z > 0 then
                A1TargetLine.From = aimPos
                A1TargetLine.To = Vector2.new(sp.X, sp.Y)
                A1TargetLine.Visible = true
            else
                A1TargetLine.Visible = false
            end
        else
            A1TargetLine.Visible = false
        end
    end

    -- 目标信息面板: 目标名/距离/血量, 无目标时隐藏
    if A1InfoFrame then
        local infoStr = nil
        if currentTarget and cam then
            local targetChar = currentTarget.Parent
            local targetPlayer = nil
            if targetChar then
                for _, pl in ipairs(A1Players:GetPlayers()) do
                    if pl ~= A1LocalPlayer and pl.Character == targetChar then
                        targetPlayer = pl
                        break
                    end
                end
            end
            if targetPlayer then
                local dist, hp = 0, 0
                pcall(function()
                    local myChar = A1LocalPlayer and A1LocalPlayer.Character
                    local myRoot = myChar and A1GetRootPart(myChar)
                    local tpRoot = A1GetRootPart(targetChar)
                    if myRoot and tpRoot then
                        dist = (myRoot.Position - tpRoot.Position).Magnitude
                    end
                    local hum = targetChar:FindFirstChildOfClass("Humanoid")
                    if hum then hp = hum.Health end
                end)
                infoStr = "目标: " .. tostring(targetPlayer.DisplayName or targetPlayer.Name)
                    .. "\n距离: " .. tostring(math.floor(dist + 0.5)) .. "m"
                    .. "\n血量: " .. tostring(math.floor(hp))
            end
        end
        if infoStr then
            if A1InfoText.Text ~= infoStr then A1InfoText.Text = infoStr end
            A1InfoFrame.Visible = true
        else
            A1InfoFrame.Visible = false
        end
    end

    -- ESP(Drawing 系, 每帧渲染)
    local okEsp, errEsp = pcall(A1RenderEsp)
    if not okEsp then
        warn("[A1脚本_血与铁] ESP 渲染异常, 本帧强制隐藏: " .. tostring(errEsp))
        A1HideAllEsp()
    end
end

local A1RenderConn = nil
local A1RenderErrCount = 0
local A1RenderLastErr = nil
-- 熔断恢复: 原逻辑连续 8 帧同一错误即永久断开渲染循环,
-- 一旦遇到瞬时/间歇错误(角色重生瞬间/实例竞态), ESP/自瞄/彩虹全部永久失效
-- (与"ESP 完全没用"症状吻合)。改为: 熔断后冷却 3 秒自动重连,
-- 累计熔断达上限才彻底停止(持久性错误最终仍会停, 不会无限重连刷屏)。
local A1RenderBreakCount = 0
local A1_RENDER_MAX_BREAKS = 5
local A1_RENDER_COOLDOWN = 3
local function A1Notify(title, text, dur)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = title, Text = text, Icon = "", Duration = dur,
        })
    end)
end

-- =====================================================================
-- 近战挥砍速度模块 A1Swing
-- 快照武器动画原始 Duration/Wait, 按倍率(ad.value112)重除;
-- 调倍率先还原再重除(当前武器立即生效), 换武器/重生 0.5s 轮询自动跟进,
-- 关闭时还原默认攻速
-- =====================================================================
;(function() -- [R14] 改用 IIFE: do 块不释放顶层寄存器, Luau 200 上限下整个脚本编译失败(表现为无UI无任何提示)
local A1SwingCfg = { Enabled = false }
local A1SwingSnaps = {}    -- [toolName] = { {step=, dur=, wait=}, ... } 原始值快照
local A1SwingApplied = {}  -- [toolName] = true 已按当前倍率除过
local A1SwingThread = nil

local function A1SwingMult()
    local m = tonumber(ad.value112) or 1
    if m < 0.1 then m = 0.1 end
    return m
end

-- 遍历 Animations: 名字含 Ready/Attack/End 的动画, 兼容"数组层/无数组层"两种结构
local function A1SwingWalk(toolModule, fn)
    local anims = toolModule and toolModule.Animations
    if type(anims) ~= "table" then return end
    for animName, list in pairs(anims) do
        local nm = tostring(animName)
        local hit = nm:find("Ready", 1, true) or nm:find("Attack", 1, true) or nm:find("End", 1, true)
        if hit and type(list) == "table" then
            for _, maybeStep in ipairs(list) do
                if type(maybeStep) == "table" then
                    if maybeStep.Duration ~= nil or maybeStep.Wait ~= nil then
                        fn(maybeStep)
                    else
                        for _, step in ipairs(maybeStep) do
                            if type(step) == "table" and (step.Duration ~= nil or step.Wait ~= nil) then
                                fn(step)
                            end
                        end
                    end
                end
            end
        end
    end
end

local function A1SwingCurrentTool()
    local char = A1LocalPlayer and A1LocalPlayer.Character
    if not char then return nil end
    for _, name in ipairs({"MeleeWeaponHandler", "CavalryMeleeWeaponHandler"}) do
        local h = char:FindFirstChild(name)
        if h and h:IsA("LocalScript") then
            local okG, env = pcall(getsenv, h)
            if okG and type(env) == "table" and type(env.ToolName) == "string" and #env.ToolName > 0 then
                return env.ToolName
            end
        end
    end
    return nil
end

local function A1SwingToolModule(toolName)
    if type(toolName) ~= "string" then return nil end
    local ok, mod = pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        return require(rs.ToolData[toolName])
    end)
    return ok and type(mod) == "table" and mod or nil
end

local function A1SwingApply(toolName)
    local mod = A1SwingToolModule(toolName)
    if not mod then return end
    local snap = A1SwingSnaps[toolName]
    if not snap then
        snap = {}
        A1SwingWalk(mod, function(step)
            table.insert(snap, { step = step, dur = step.Duration, wait = step.Wait })
        end)
        A1SwingSnaps[toolName] = snap
    end
    local m = A1SwingMult()
    for _, rec in ipairs(snap) do
        if rec.dur ~= nil then rec.step.Duration = rec.dur / m end
        if rec.wait ~= nil then rec.step.Wait = rec.wait / m end
    end
    A1SwingApplied[toolName] = true
end

local function A1SwingRestoreAll()
    for toolName, snap in pairs(A1SwingSnaps) do
        for _, rec in ipairs(snap) do
            if rec.dur ~= nil then rec.step.Duration = rec.dur end
            if rec.wait ~= nil then rec.step.Wait = rec.wait end
        end
        A1SwingApplied[toolName] = nil
    end
end

local function A1SwingPoll()
    while A1SwingCfg.Enabled do
        local tool = A1SwingCurrentTool()
        if tool and not A1SwingApplied[tool] then
            A1SwingApply(tool)
        end
        task.wait(0.5)
    end
end

A1Swing = {
    setEnabled = function(v)
        v = A1toBool(v)
        A1SwingCfg.Enabled = v
        if v then
            local tool = A1SwingCurrentTool()
            if tool then A1SwingApply(tool) end
            if A1SwingThread then
                pcall(task.cancel, A1SwingThread)
                A1SwingThread = nil
            end
            A1SwingThread = task.spawn(A1SwingPoll)
            A1Notify("近战速度", "已启用: 攻速 x" .. string.format("%.2g", A1SwingMult()), 4)
        else
            if A1SwingThread then
                pcall(task.cancel, A1SwingThread)
                A1SwingThread = nil
            end
            A1SwingRestoreAll()
            A1Notify("近战速度", "已关闭, 已还原默认攻速", 4)
        end
        return v
    end,
    reapply = function()
        -- 倍率滑条变化: 还原全部 -> 按新倍率重套(当前武器立即生效)
        A1SwingRestoreAll()
        if A1SwingCfg.Enabled then
            local tool = A1SwingCurrentTool()
            if tool then A1SwingApply(tool) end
        end
    end,
    getEnabled = function() return A1SwingCfg.Enabled end,
}
end)()

-- =====================================================================
-- 换弹速度模块 A1Reload(数据层三层落地, 替代失效的环境钩子单点方案)
-- 日志+报告实证: 换弹由动画状态机进度驱动(RequestCartridge/Removal 插在
-- 动画中段), 8.042s 全程无其他动画插入; 游戏内有换弹速度天赋
-- (MusicianReloadSpeed/ArtilleryOfficerReloadSpeed)证明系数机制存在。
-- 旧方案只钩 FirearmHandler 环境的 DetermineAnimationSpeedBuffCoefficient,
-- 该函数疑为脚本内 local 函数不在 getsenv 环境表 -> 钩子静默失效
-- (用户反馈"换弹没用")。故改为从 ToolData 数据层三层并落:
--   层1(保留): connectEvents7 的 DetermineAnimationSpeedBuffCoefficient 环境钩子
--   层2: Properties.AnimationTimeCoefficient = 1/倍率
--        (火炮 AnimationTimeCoefficient 同款路径; 语义"动画时长系数", <1=更快)
--   层3: Animations 中 /Reload/i 状态逐段 Duration/Wait /= 倍率
--        (近战攻速 A1Swing 同款机制; 换弹全程由动画时长驱动, 缩放即整体加速)
-- 对 6 种火器(Musket/Musketoon/Rifle/SkirMusket/OfficerPistol/
-- CavalryPistol, 即原脚本自带枪表全集)ToolData 模块一次性写入
-- (require 缓存=游戏实时数据); 全部适用, 无枪种例外;
-- 首次修改前快照原值, 关闭/倍率变化可完整还原(可重入+可还原);
-- 0.5s 漂移自愈轮询: 游戏装备/重生/天赋 Buff 若重写 ToolData 值,
-- 检测系数/时长与期望偏差>1e-6 即从快照重除 -> 无需重置角色两次
-- =====================================================================
;(function() -- [R14] IIFE: 释放顶层寄存器
local A1ReloadCfg = { Enabled = false }
local A1ReloadGuns = { "Musket", "Musketoon", "Rifle", "SkirMusket", "OfficerPistol", "CavalryPistol" }
local A1ReloadSnaps = {}   -- [gun] = { props = {atc=原值|nil}, anims = { {step=,dur=,wait=}, ... } }
local A1ReloadApplied = {} -- [gun] = true 已快照并已按当前倍率应用
local A1ReloadThread = nil

local function A1ReloadMult()
    local m = tonumber(ad.value107) or 1
    if m < 0.1 then m = 0.1 end
    return m
end

local function A1ReloadToolModule(gunName)
    if type(gunName) ~= "string" then return nil end
    -- ToolData[gun] 为 ModuleScript, require 缓存=游戏实时数据(改的是同一张表)
    local ok, mod = pcall(function()
        return require(ad.value5.ToolData[gunName])
    end)
    return ok and type(mod) == "table" and mod or nil
end

-- 遍历 Animations: 名字含 "reload"(大小写不敏感)的状态, 覆盖
-- PresentFireToReloadRecover / ReloadRecoverToReloadStage1 / ReloadStage1ToReloadStage2 /
-- ReloadStage2ToShoulderRecoverVariant* 等全部换弹链路(日志实证命名);
-- 兼容"数组层/无数组层"两种结构(与 A1SwingWalk 一致)
local function A1ReloadWalk(toolModule, fn)
    local anims = toolModule and toolModule.Animations
    if type(anims) ~= "table" then return end
    for animName, list in pairs(anims) do
        local nm = tostring(animName):lower()
        if nm:find("reload", 1, true) and type(list) == "table" then
            for _, maybeStep in ipairs(list) do
                if type(maybeStep) == "table" then
                    if maybeStep.Duration ~= nil or maybeStep.Wait ~= nil then
                        fn(maybeStep)
                    else
                        for _, step in ipairs(maybeStep) do
                            if type(step) == "table" and (step.Duration ~= nil or step.Wait ~= nil) then
                                fn(step)
                            end
                        end
                    end
                end
            end
        end
    end
end

-- 从快照原值重算(幂等): 倍率变化无需先还原, 直接从原值重除
local function A1ReloadApplySnap(gun, snap)
    local mod = A1ReloadToolModule(gun)
    if not mod then return false end
    local m = A1ReloadMult()
    if snap.props.atc ~= nil and type(mod.Properties) == "table" then
        mod.Properties.AnimationTimeCoefficient = snap.props.atc / m
    end
    for _, rec in ipairs(snap.anims) do
        if rec.dur ~= nil then rec.step.Duration = rec.dur / m end
        if rec.wait ~= nil then rec.step.Wait = rec.wait / m end
    end
    A1ReloadApplied[gun] = true
    return true
end

local function A1ReloadApply(gun)
    if A1ReloadApplied[gun] then return true end
    local mod = A1ReloadToolModule(gun)
    if not mod then return false end
    local snap = { props = {}, anims = {} }
    local props = mod.Properties
    if type(props) == "table" and props.AnimationTimeCoefficient ~= nil then
        snap.props.atc = props.AnimationTimeCoefficient
    end
    A1ReloadWalk(mod, function(step)
        table.insert(snap.anims, { step = step, dur = step.Duration, wait = step.Wait })
    end)
    A1ReloadSnaps[gun] = snap
    return A1ReloadApplySnap(gun, snap)
end

local function A1ReloadRestoreAll()
    for gun, snap in pairs(A1ReloadSnaps) do
        local mod = A1ReloadToolModule(gun)
        if mod then
            if snap.props.atc ~= nil and type(mod.Properties) == "table" then
                mod.Properties.AnimationTimeCoefficient = snap.props.atc
            end
            for _, rec in ipairs(snap.anims) do
                if rec.dur ~= nil then rec.step.Duration = rec.dur end
                if rec.wait ~= nil then rec.step.Wait = rec.wait end
            end
        end
        A1ReloadApplied[gun] = nil
    end
end

local function A1ReloadPoll()
    while A1ReloadCfg.Enabled do
        -- 整体 pcall: 轮询线程绝不因单次错误静默死亡(死亡后不再自愈,
        -- 表现为"换弹时好时坏, 重置角色两次才好")
        pcall(function()
            local m = A1ReloadMult()
            for _, gun in ipairs(A1ReloadGuns) do
                local snap = A1ReloadSnaps[gun]
                if not snap then
                    A1ReloadApply(gun) -- 首次/失败重试
                else
                    -- 漂移自愈: 游戏可能在装备/重生/天赋Buff时重写这些值,
                    -- 与期望不符则从快照原值重除 —— 无需重置角色, 0.5s 内自动恢复
                    -- (对应用户反馈"有时候需要角色重置两次才能再用换弹速度")
                    local mod = A1ReloadToolModule(gun)
                    if mod then
                        local drifted = false
                        if snap.props.atc ~= nil and type(mod.Properties) == "table" then
                            local cur = mod.Properties.AnimationTimeCoefficient
                            if type(cur) ~= "number" or math.abs(cur - snap.props.atc / m) > 1e-6 then
                                drifted = true
                            end
                        end
                        if not drifted then
                            for _, rec in ipairs(snap.anims) do
                                if rec.dur ~= nil then
                                    local curD = rec.step.Duration
                                    if type(curD) ~= "number" or math.abs(curD - rec.dur / m) > 1e-6 then
                                        drifted = true
                                        break
                                    end
                                end
                            end
                        end
                        if drifted then
                            A1ReloadApplySnap(gun, snap)
                        end
                    end
                end
            end
        end)
        task.wait(0.5)
    end
end

A1Reload = {
    setEnabled = function(v)
        v = A1toBool(v)
        A1ReloadCfg.Enabled = v
        if v then
            for _, gun in ipairs(A1ReloadGuns) do
                A1ReloadApply(gun)
            end
            if A1ReloadThread then
                pcall(task.cancel, A1ReloadThread)
                A1ReloadThread = nil
            end
            A1ReloadThread = task.spawn(A1ReloadPoll)
            A1Notify("换弹速度", "已启用: 换弹 x" .. string.format("%.2g", A1ReloadMult()) .. " (动画时长系数+换弹动画时长三层落地)", 4)
        else
            if A1ReloadThread then
                pcall(task.cancel, A1ReloadThread)
                A1ReloadThread = nil
            end
            A1ReloadRestoreAll()
            A1Notify("换弹速度", "已关闭, 已还原原速换弹", 4)
        end
        return v
    end,
    reapply = function()
        -- 倍率滑条变化: 每把枪从快照原值按新倍率重除(幂等, 立即生效)
        if not A1ReloadCfg.Enabled then return end
        for gun, snap in pairs(A1ReloadSnaps) do
            A1ReloadApplySnap(gun, snap)
        end
    end,
    getEnabled = function() return A1ReloadCfg.Enabled end,
    getMultiplier = function() return A1ReloadMult() end,
}
end)()

-- =====================================================================
-- 传送模块 A1Teleport: 目标选择式
-- 敌对/我方分组(按 Team 判定), "昵称(用户名)"显示;
-- 每帧贴身跟随(目标身后3格面向目标), 目标死亡/离开/取消选择自动切换;
-- 未选择直接开启 = 自动全选敌方
-- =====================================================================
;(function() -- [R14] 改用 IIFE: do 块不释放顶层寄存器, Luau 200 上限下整个脚本编译失败(表现为无UI无任何提示)
local A1TpCfg = { Enabled = false, Selected = {} }
local A1TpConn = nil
local A1TpCur = nil

local function A1TpIsEnemy(plr)
    if plr.Team and A1LocalPlayer.Team == plr.Team then return false end
    return true
end

local function A1TpValid(plr)
    if plr == A1LocalPlayer then return false end
    local ch = plr.Character
    if not ch then return false end
    local root = ch:FindFirstChild("HumanoidRootPart")
    local hum = ch:FindFirstChildOfClass("Humanoid")
    return root ~= nil and hum ~= nil and hum.Health > 0
end

local function A1TpDisplayName(plr)
    local dn = tostring(plr.DisplayName or "")
    local un = tostring(plr.Name or "")
    if dn ~= "" and dn ~= un then
        return dn .. "(" .. un .. ")"
    end
    return un
end

local function A1TpTargets()
    local list = {}
    for _, plr in ipairs(A1Players:GetPlayers()) do
        if plr ~= A1LocalPlayer and A1TpCfg.Selected[plr] and A1TpValid(plr) then
            table.insert(list, plr)
        end
    end
    return list
end

local function A1TpStep()
    local list = A1TpTargets()
    if #list == 0 then
        if A1TpCur then
            A1TpCur = nil
            A1Notify("传送", "已无有效目标(死亡/离开/被取消选择)", 4)
        end
        return
    end
    if not table.find(list, A1TpCur) then
        A1TpCur = list[1] -- 当前目标失效: 切换到下一个已选目标
    end
    local myChar = A1LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local thChar = A1TpCur.Character
    local thRoot = thChar and thChar:FindFirstChild("HumanoidRootPart")
    if myRoot and thRoot then
        local behind = thRoot.CFrame.LookVector * -3
        myRoot.CFrame = CFrame.new(thRoot.Position + behind, thRoot.Position)
    end
end

A1Teleport = {
    setEnabled = function(v)
        v = A1toBool(v)
        A1TpCfg.Enabled = v
        if v then
            local n = 0
            for _ in pairs(A1TpCfg.Selected) do n = n + 1 end
            if n == 0 then
                for _, plr in ipairs(A1Players:GetPlayers()) do
                    if plr ~= A1LocalPlayer and A1TpIsEnemy(plr) then
                        A1TpCfg.Selected[plr] = true
                        n = n + 1
                    end
                end
                if n > 0 then
                    A1Notify("传送", "未选目标, 已自动全选 " .. n .. " 名敌方玩家", 5)
                end
            end
            if n == 0 then
                A1Notify("传送", "没有可传送的目标", 4)
                A1TpCfg.Enabled = false
                return false
            end
            A1TpCur = nil
            if A1TpConn then A1TpConn:Disconnect() end
            A1TpConn = A1RunService.RenderStepped:Connect(function()
                pcall(A1TpStep)
            end)
        else
            if A1TpConn then
                A1TpConn:Disconnect()
                A1TpConn = nil
            end
            A1TpCur = nil
        end
        return v
    end,
    getEnabled = function() return A1TpCfg.Enabled end,
    isSelected = function(plr) return A1TpCfg.Selected[plr] == true end,
    setSelected = function(plr, v)
        if A1toBool(v) then
            A1TpCfg.Selected[plr] = true
        else
            A1TpCfg.Selected[plr] = nil
        end
    end,
    togglePlayer = function(plr)
        if A1TpCfg.Selected[plr] then
            A1TpCfg.Selected[plr] = nil
            return false
        end
        A1TpCfg.Selected[plr] = true
        return true
    end,
    selectAllEnemies = function()
        local n = 0
        for _, plr in ipairs(A1Players:GetPlayers()) do
            if plr ~= A1LocalPlayer and A1TpIsEnemy(plr) then
                A1TpCfg.Selected[plr] = true
                n = n + 1
            end
        end
        return n
    end,
    clearAll = function() A1TpCfg.Selected = {} end,
    isEnemy = A1TpIsEnemy,
    displayName = A1TpDisplayName,
}

A1Players.PlayerRemoving:Connect(function(plr)
    A1TpCfg.Selected[plr] = nil
end)
end)()

-- =====================================================================
-- =====================================================================
-- 自身旋转模块 A1Spin: 逐帧覆写本地角色偏航角(只转角色本体, 屏幕/相机
-- 绝对不跟着转 —— 相机偏航始终由玩家输入独占, 与 VAPE SpinBot 行为一致)
-- 开启期间 Humanoid.AutoRotate = false(走路转向力不影响朝向, 关闭还原);
-- 速度 10-2880 度/秒可调(默认 180, 上限 2880); 只改朝向, 位置仍由物理决定
-- [用户指示 2026-10-22] 第一人称/骑马/走路/站立所有状态只转角色本体
-- [用户指示 2026-10-23] 开枪/举枪/第一人称下旋转被停用(状态仍开启)的根治:
-- 游戏控制器在这些场景覆写角色朝向 + 每帧重置 AutoRotate=true, 单点写入
-- 必被吃。故升级为四事件面持续覆写(不再依赖时序竞争):
--   ① PreSimulation(贴近物理步): 累加角度 + 覆写
--   ② PostSimulation(物理后):   再覆写(治在 PostSimulation 写朝向的控制器)
--   ③ Heartbeat:                再覆写 + 每帧强制 AutoRotate=false
--                                (游戏每帧重置 AutoRotate 也无法抢回朝向)
--   ④ RenderStepped(相机更新后): 再覆写(治 BindToRenderStep 朝向写入)
-- 另: Heartbeat 计数每 2 帧(≈0.033s)检测 CameraMode/CameraType/
-- CameraSubject 三路相机信号(切第一人称不一定改 CameraMode, 也可能只改
-- CameraType/CameraSubject), 一旦变化即 Rebind: 四条覆写连接整体断开
-- 重连(重新排到游戏控制器新连接之后) + AutoRotate 立即重设 + 30 帧
-- RenderStepped 爆发覆写度过窗口期
-- [用户指示 2026-10-23] "固定视角"已按用户最终定义重做为固定相机缩放
-- (锁定相机缩放程度, 见 A1Zoom 模块); 本模块只管连续旋转, 不再有
-- 锁定朝向模式(旧 FixedAngle/锁定偏航角整套已删除)
-- [骑马保护] Humanoid.Sit = true(坐骑/座位)时跳过 CFrame 覆写: 坐骑 weld
-- 与逐帧 CFrame 覆写互相打架会抖动/弹飞角色, 此时不转(屏幕本来也不转)
-- =====================================================================
;(function() -- [R14] 改用 IIFE: do 块不释放顶层寄存器, Luau 200 上限下整个脚本编译失败(表现为无UI无任何提示)
local A1SpinCfg = { Enabled = false, Speed = 180 }
local A1SpinConns = {}      -- 覆写连接组(4 条, Rebind 时整体断开重连)
local A1SpinAngle = 0
local A1SpinAutoRot = nil
-- 相机信号检测(2026-10-23): 见模块头注释
local A1SpinWatchConn = nil
local A1SpinWatchTick = 0
local A1SpinSigM, A1SpinSigT, A1SpinSigS = nil, nil, nil
local A1SpinBurst = 0        -- Rebind 后爆发覆写剩余帧数
local A1SpinBurstConn = nil

-- 统一覆写: 连续旋转, 骑马跳过
local function A1SpinApply()
    local ch = A1LocalPlayer.Character
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    if hum then
        local okSit, sitting = pcall(function() return hum.Sit end)
        if okSit and sitting then return end -- 骑马不转
    end
    root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(A1SpinAngle), 0)
end

-- 断开全部覆写连接(Rebind/关闭共用)
local function A1SpinDisconnectAll()
    for i = #A1SpinConns, 1, -1 do
        pcall(function() A1SpinConns[i]:Disconnect() end)
        A1SpinConns[i] = nil
    end
end

-- 连接四条覆写连接(四事件面, 见模块头注释)
local function A1SpinConnectAll()
    -- ① PreSimulation: 晚于 RenderStepped 相机更新, 贴近物理步写入; 累加角度
    table.insert(A1SpinConns, A1RunService.PreSimulation:Connect(function(dt)
        pcall(function()
            local step = tonumber(dt)
            if not step or step <= 0 or step > 0.25 then step = 1 / 60 end
            A1SpinAngle = (A1SpinAngle + (A1SpinCfg.Speed or 180) * step) % 360
            A1SpinApply()
        end)
    end))
    -- ② PostSimulation: 物理步之后(治 PostSimulation 写朝向的控制器)
    table.insert(A1SpinConns, A1RunService.PostSimulation:Connect(function()
        pcall(A1SpinApply)
    end))
    -- ③ Heartbeat: 再覆写 + 每帧维护 AutoRotate=false(治游戏每帧重置)
    table.insert(A1SpinConns, A1RunService.Heartbeat:Connect(function()
        pcall(function()
            local ch = A1LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if hum then hum.AutoRotate = false end
        end)
        pcall(A1SpinApply)
    end))
    -- ④ RenderStepped: 相机更新之后再覆写(治 BindToRenderStep 写入)
    table.insert(A1SpinConns, A1RunService.RenderStepped:Connect(function()
        pcall(A1SpinApply)
    end))
end

-- Rebind: 相机信号变化时整体重连 + AutoRotate 重设 + 爆发覆写
local function A1SpinRebind()
    if not A1SpinCfg.Enabled then return end
    A1SpinDisconnectAll()
    A1SpinConnectAll()
    local ch = A1LocalPlayer.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if hum then pcall(function() hum.AutoRotate = false end) end
    if A1SpinBurstConn then A1SpinBurstConn:Disconnect() A1SpinBurstConn = nil end
    A1SpinBurst = 30
    A1SpinBurstConn = A1RunService.RenderStepped:Connect(function()
        if A1SpinBurst > 0 then
            A1SpinBurst = A1SpinBurst - 1
            pcall(A1SpinApply)
            if A1SpinBurst <= 0 and A1SpinBurstConn then
                A1SpinBurstConn:Disconnect()
                A1SpinBurstConn = nil
            end
        end
    end)
end

A1Spin = {
    setEnabled = function(v)
        v = A1toBool(v)
        A1SpinCfg.Enabled = v
        if v then
            local ch = A1LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if hum then
                A1SpinAutoRot = hum.AutoRotate
                hum.AutoRotate = false
            end
            A1SpinDisconnectAll()
            A1SpinConnectAll()
            -- 相机信号检测: 每 2 帧一次(≈0.033s), 三路信号(CameraMode/
            -- CameraType/CameraSubject)任一变化即 Rebind
            if A1SpinWatchConn then A1SpinWatchConn:Disconnect() A1SpinWatchConn = nil end
            A1SpinWatchTick = 0
            A1SpinSigM, A1SpinSigT, A1SpinSigS = nil, nil, nil -- 重建基准(开启瞬间不触发)
            A1SpinWatchConn = A1RunService.Heartbeat:Connect(function()
                A1SpinWatchTick = A1SpinWatchTick + 1
                if A1SpinWatchTick < 2 then return end
                A1SpinWatchTick = 0
                pcall(function()
                    local m = A1LocalPlayer.CameraMode
                    local cam = A1Workspace.CurrentCamera
                    local t = cam and cam.CameraType
                    local s = cam and cam.CameraSubject
                    if A1SpinSigM ~= nil and (m ~= A1SpinSigM or t ~= A1SpinSigT or s ~= A1SpinSigS) then
                        A1SpinRebind()
                    end
                    A1SpinSigM, A1SpinSigT, A1SpinSigS = m, t, s
                end)
            end)
            A1Notify("自身旋转", "已开启: " .. tostring(A1SpinCfg.Speed) .. " 度/秒(只转角色不转屏幕, 开枪/举枪/切换视角持续旋转)", 4)
        else
            A1SpinDisconnectAll()
            if A1SpinWatchConn then
                A1SpinWatchConn:Disconnect()
                A1SpinWatchConn = nil
            end
            if A1SpinBurstConn then
                A1SpinBurstConn:Disconnect()
                A1SpinBurstConn = nil
            end
            local ch = A1LocalPlayer.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if hum and A1SpinAutoRot ~= nil then
                hum.AutoRotate = A1SpinAutoRot
            end
            A1SpinAutoRot = nil
        end
        return v
    end,
    setSpeed = function(v)
        A1SpinCfg.Speed = tonumber(v) or 180
        if A1SpinCfg.Speed < 10 then A1SpinCfg.Speed = 10 end
        if A1SpinCfg.Speed > 2880 then A1SpinCfg.Speed = 2880 end
    end,
    getSpeed = function() return A1SpinCfg.Speed end,
    getEnabled = function() return A1SpinCfg.Enabled end,
}

A1LocalPlayer.CharacterAdded:Connect(function(ch)
    -- 重生: 若旋转仍在开启状态, 对新人形关闭自动转向(否则走路力会抢回朝向)
    if A1SpinCfg.Enabled then
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.AutoRotate = false
        end
    end
end)
end)()

-- =====================================================================
-- 固定相机缩放模块 A1Zoom(用户指示 2026-10-23, "固定视角"最终定义):
-- 固定视角 = 固定相机缩放(锁定相机缩放程度), 与角色朝向无关。
-- 把 LocalPlayer.CameraMaxZoomDistance 与 CameraMinZoomDistance 同时
-- 锁定为 0-200(studs)的固定值: 滚轮/游戏脚本改缩放都会被下一帧写回,
-- 相机与角色距离恒定 = 缩放程度固定; 关闭还原原值(可重入+可还原)。
-- RenderStepped + Heartbeat 双事件写入, 不依赖时序竞争
-- =====================================================================
;(function()
local A1ZoomCfg = { Enabled = false, Distance = 50 }
local A1ZoomOrigMax, A1ZoomOrigMin = nil, nil
local A1ZoomConns = {}

local function A1ZoomApply()
    pcall(function() A1LocalPlayer.CameraMaxZoomDistance = A1ZoomCfg.Distance end)
    pcall(function() A1LocalPlayer.CameraMinZoomDistance = A1ZoomCfg.Distance end)
end

A1Zoom = {
    setEnabled = function(v)
        v = A1toBool(v)
        A1ZoomCfg.Enabled = v
        if v then
            if A1ZoomOrigMax == nil then
                pcall(function() A1ZoomOrigMax = A1LocalPlayer.CameraMaxZoomDistance end)
                pcall(function() A1ZoomOrigMin = A1LocalPlayer.CameraMinZoomDistance end)
            end
            for _, c in ipairs(A1ZoomConns) do pcall(function() c:Disconnect() end) end
            A1ZoomConns = {}
            table.insert(A1ZoomConns, A1RunService.RenderStepped:Connect(function()
                pcall(A1ZoomApply)
            end))
            table.insert(A1ZoomConns, A1RunService.Heartbeat:Connect(function()
                pcall(A1ZoomApply)
            end))
            A1ZoomApply()
            A1Notify("固定相机缩放", "已固定: " .. tostring(A1ZoomCfg.Distance) .. " studs(滚轮/游戏改缩放都会被锁回)", 4)
        else
            for _, c in ipairs(A1ZoomConns) do pcall(function() c:Disconnect() end) end
            A1ZoomConns = {}
            if A1ZoomOrigMax ~= nil then
                pcall(function() A1LocalPlayer.CameraMaxZoomDistance = A1ZoomOrigMax end)
            end
            if A1ZoomOrigMin ~= nil then
                pcall(function() A1LocalPlayer.CameraMinZoomDistance = A1ZoomOrigMin end)
            end
            A1ZoomOrigMax, A1ZoomOrigMin = nil, nil
            A1Notify("固定相机缩放", "已关闭, 已还原原缩放范围", 4)
        end
        return v
    end,
    setDistance = function(v)
        v = tonumber(v) or 50
        if v < 0 then v = 0 end
        if v > 200 then v = 200 end
        A1ZoomCfg.Distance = v
        if A1ZoomCfg.Enabled then A1ZoomApply() end
    end,
    getDistance = function() return A1ZoomCfg.Distance end,
    getEnabled = function() return A1ZoomCfg.Enabled end,
}
end)()

local function A1RenderGuard()
    if A1RenderConn then return end
    A1RenderConn = A1RunService.RenderStepped:Connect(function()
        local ok, err = pcall(A1RenderBody)
        if ok then
            A1RenderErrCount = 0
            return
        end
        if err == A1RenderLastErr then
            A1RenderErrCount = A1RenderErrCount + 1
        else
            A1RenderLastErr = err
            A1RenderErrCount = 1
        end
        if A1RenderErrCount >= 8 then
            -- 同一错误连续 8 帧: 断开渲染循环进入冷却, 冷却后自动重连
            if A1RenderConn then A1RenderConn:Disconnect() end
            A1RenderConn = nil
            A1RenderErrCount = 0
            A1RenderLastErr = nil
            A1RenderBreakCount = A1RenderBreakCount + 1
            if A1RenderBreakCount >= A1_RENDER_MAX_BREAKS then
                A1Notify("A1脚本_血与铁", "渲染循环连续出错已自动停止: " .. tostring(err), 8)
                return
            end
            A1Notify("A1脚本_血与铁", "渲染出错, " .. A1_RENDER_COOLDOWN .. "秒后自动恢复("
                .. A1RenderBreakCount .. "/" .. A1_RENDER_MAX_BREAKS .. "): " .. tostring(err), 5)
            task.delay(A1_RENDER_COOLDOWN, function()
                A1RenderGuard()
            end)
        end
    end)
end
A1RenderGuard()
end)() -- 模块作用域结束

local function computeValue26(a, b, c, d, e, f)
    -- 其他分组滑条双向同步共享状态(单锁防递归)
    local sldSync = false
    local slds = {}
    local function computeValue18(...)
        local g
        local function findChild3()
            local p = ad.value8.Character
            local artilleryToolHandler, q, value13
            if p then
                artilleryToolHandler = p:FindFirstChild("ArtilleryToolHandler")
                if artilleryToolHandler then
                    -- getsenv 在 RenderStepped 循环内被调用, pcall 防角色重生瞬间报错刷屏
                    local okGet, env = pcall(getsenv, artilleryToolHandler, "LocalScript")
                    if okGet and env then
                        q = env
                        if q and q.ToolData and q.ToolData.Properties then
                            value13 = g.value13
                            q.ToolData.Properties.AnimationTimeCoefficient = value13
                        end
                    end
                end
                return
            end
        end
        local h
        local function updateState6()
            local function onRenderStepped2()
                if g.value12 then
                    h()
                end
            end
            if g.value14 then
                g.value14:Disconnect()
                g.value14 = nil
                g.value14 = ad.value2.RenderStepped:Connect(onRenderStepped2)
            end
        end
        local i
        local function disconnect(value12, ...)
            g.value12 = value12
            if value12 then
                h()
                i(select(2, ...))
                return value12
            elseif g.value14 then
                g.value14:Disconnect()
                g.value14 = nil
                return value12
            else
                return
            end
        end
        local function processItems2()
            local p, q, r, s, t, u, v, position9, w, x
            if #g.value3 == 0 then
                return
            else
                p = 0
                q = 0
                s = g.value3
                r = ipairs(s)
                x = table.pack(r(s, 0))
                u = table.unpack(x, 1, x.n)
                if not (u == nil) then
                    t = u
                    while true do
                        if x[2].frame and x[2].frame.Visible then
                            position9 = x[2].frame.Position
                            w = position9.X.Scale + 0.08
                            if p < w then
                                p = w
                            end
                            if q == 0 then
                                q = position9.Y.Scale
                            end
                        end
                        x = table.pack(r(s, t))
                        u = table.unpack(x, 1, x.n)
                        if u ~= nil then
                            t = u
                            continue
                        end
                        break
                    end
                end
                r = p + 0.005
                t = g.value3
                s = ipairs(t)
                x = table.pack(s(t, 0))
                v = table.unpack(x, 1, x.n)
                if not (v == nil) then
                    u = v
                    while true do
                        if table.unpack(x, 2, x.n).frame.Visible then
                            table.unpack(x, 2, x.n).frame.Position = UDim2.new(r, 0, q, 0)
                            r = r + 0.085
                        end
                        x = table.pack(s(t, u))
                        v = table.unpack(x, 1, x.n)
                        if v ~= nil then
                            u = v
                            continue
                        end
                        break
                    end
                end
                return p, q, r, s, t, v, table.unpack(x, 1, x.n)
            end
        end
        local function processItems3()
            local p = g.value3
            local q = ipairs(p)
            local r = table.pack(q(p, 0))
            local s = table.unpack(r, 1, r.n)
            local t, value63, visible
            if not (s == nil) then
                t = s
                while true do
                    value63 = g.value6
                    visible = r[2].frame.Visible
                    value63[r[2]] = visible
                    r = table.pack(q(p, t))
                    s = table.unpack(r, 1, r.n)
                    if s ~= nil then
                        t = s
                        continue
                    end
                    break
                end
            end
            return q, p, s, table.unpack(r, 1, r.n)
        end
        local function processItems4()
            local p = g.value3
            local q = ipairs(p)
            local r = table.pack(q(p, 0))
            local s = table.unpack(r, 1, r.n)
            local t
            if not (s == nil) then
                t = s
                while true do
                    -- 黑曜石适配层不写 g.value6 状态表, 补充窗口自身可见状态查询
                    if g.value6[r[2]] or (r[2].isVisible and r[2].isVisible()) then
                        r[2].show(table.unpack(r, 4, r.n))
                    else
                        r[2].hide(table.unpack(r, 4, r.n))
                    end
                    r = table.pack(q(p, t))
                    s = table.unpack(r, 1, r.n)
                    if s ~= nil then
                        t = s
                        continue
                    end
                    break
                end
            end
            return q, p, s, table.unpack(r, 1, r.n)
        end
        local j, k
        local function processItems5(...)
            local p = g.value3
            local q = ipairs(p)
            local r = table.pack(q(p, 0))
            local s = table.unpack(r, 1, r.n)
            local t
            if not (s == nil) then
                t = s
                while true do
                    r[2].show(table.unpack(r, 4, r.n))
                    r = table.pack(q(p, t))
                    s = table.unpack(r, 1, r.n)
                    if s ~= nil then
                        t = s
                        continue
                    end
                    break
                end
            end
            t = s
            local u
            if g.value9 then
                q = ipairs(p)
                r = table.pack(q(p, 0))
                s = table.unpack(r, 1, r.n)
                if not (s == nil) then
                    t = s
                    while true do
                        u = table.unpack(r, 2, r.n)
                        u.hide(table.unpack(r, 4, r.n))
                        g.value6[u] = false
                        r = table.pack(q(p, t))
                        s = table.unpack(r, 1, r.n)
                        if s ~= nil then
                            t = s
                            continue
                        end
                        break
                    end
                end
                g.value9 = false
                g.value8 = true
                g.value7.Visible = false
                j(false, s, table.unpack(r, 1, r.n))
            else
                k(p, t, table.unpack(r, 1, r.n))
                g.value8 = true
                if g.value7 then
                    g.value7.Visible = false
                end
                j(select(2, ...))
            end
        end
        local l
        local function processItems6()
            l()
            local p = g.value3
            local q = ipairs(p)
            local r = table.pack(q(p, 0))
            local s = table.unpack(r, 1, r.n)
            local t
            if not (s == nil) then
                t = s
                while true do
                    r[2].hide(table.unpack(r, 4, r.n))
                    r = table.pack(q(p, t))
                    s = table.unpack(r, 1, r.n)
                    if s ~= nil then
                        t = s
                        continue
                    end
                    break
                end
            end
            q = ipairs(p)
            r = table.pack(q(p, 0))
            s = table.unpack(r, 1, r.n)
            if not (s == nil) then
                t = s
                while true do
                    table.unpack(r, 2, r.n).hide(table.unpack(r, 4, r.n))
                    r = table.pack(q(p, t))
                    s = table.unpack(r, 1, r.n)
                    if s ~= nil then
                        t = s
                        continue
                    end
                    break
                end
            end
            g.value8 = false
            p = g
            q = g.value7
            if q then
                q = g.value7
                p = true
                q.Visible = true
            end
            return q, p, s, table.unpack(r, 1, r.n)
        end
        local m, n
        local function value15Handler()
            if g.value8 then
                n()
            else
                m()
            end
        end
        local function processItems7()
            local lighting = game:GetService("Lighting")
            lighting.FogEnd = 100000
            local getDescendants = lighting.GetDescendants
            lighting.FogStart = 100000
            local p = getDescendants(lighting)
            local q = ipairs(p)
            local r = table.pack(q(p, 0))
            local s = table.unpack(r, 1, r.n)
            local t
            if not (s == nil) then
                t = s
                while true do
                    if r[2]:IsA("Atmosphere") then
                        r[2]:Destroy()
                        r = table.pack(q(p, t))
                        s = table.unpack(r, 1, r.n)
                        if not (s == nil) then
                            t = s
                            continue
                        end
                    else
                        r = table.pack(q(p, t))
                        s = table.unpack(r, 1, r.n)
                        if s == nil then
                            break
                        else
                            t = s
                            continue
                        end
                    end
                    ad.value26("除雾已启用", "优化")
                    return lighting, getDescendants
                end
            end
            ad.value26("除雾已启用", "优化")
            return lighting, getDescendants
        end
        local function processItems8()
            local p, value64, q, r, s
            if g.value8 then
                l()
                value64 = g.value3
                p = ipairs(value64)
                s = table.pack(p(value64, 0))
                r = table.unpack(s, 1, s.n)
                if not (r == nil) then
                    q = r
                    while true do
                        s[2].hide(table.unpack(s, 4, s.n))
                        s = table.pack(p(value64, q))
                        r = table.unpack(s, 1, s.n)
                        if r ~= nil then
                            q = r
                            continue
                        end
                        break
                    end
                end
                p = ipairs(value64)
                s = table.pack(p(value64, 0))
                if not (table.unpack(s, 1, s.n) == nil) then
                q = table.unpack(s, 1, s.n)
                    table.unpack(s, 2, s.n).hide(table.unpack(s, 4, s.n))
                    while true do
                        s = table.pack(p(value64, q))
                        q = table.unpack(s, 1, s.n)
                        if not (q == nil) then
                            table.unpack(s, 2, s.n).hide(table.unpack(s, 4, s.n))
                            continue
                        end
                        break
                    end
                end
                p = next
                value64 = g.value6
                if not (next(value64, nil) == nil) then
                    g.value6[next(value64)] = false
                    r = next(value64, nil)
                    q = r
                    if not (q == nil) then
                        g.value6[r] = false
                        s = table.pack(p(value64, q))
                        q = table.unpack(s, 1, s.n)
                        while true do
                            g.value6[table.unpack(s, 1, s.n)] = false
                            s = table.pack(p(value64, q))
                            r = table.unpack(s, 1, s.n)
                            if r ~= nil then
                                q = r
                                continue
                            end
                            break
                        end
                    end
                end
                g.value8 = false
                g.value9 = true
                g.value7.Visible = true
                ad.value26("UI已缩小")
            else
                ad.value26("UI已处于隐藏状态")
            end
        end
        local function processItems9()
            local p = g.value3
            local q = ipairs(p)
            local r = table.pack(q(p, 0))
            local s = table.unpack(r, 1, r.n)
            local t
            if not (s == nil) then
                t = s
                while true do
                    if r[2].frame and r[2].initPos then
                        r[2].frame.Position = r[2].initPos
                    end
                    r = table.pack(q(p, t))
                    s = table.unpack(r, 1, r.n)
                    if s ~= nil then
                        t = s
                        continue
                    end
                    break
                end
            end
            j(p, s, table.unpack(r, 1, r.n))
            ad.value26("UI位置已重置")
        end
        local function processItems10()
            g.value17 = not g.value17
            local p, q, r, s, value162, t
            if g.value17 then
                q = g.value3
                p = ipairs(q)
                t = table.pack(p(q, 0))
                s = table.unpack(t, 1, t.n)
                if not (s == nil) then
                    r = s
                    while true do
                        value162 = g.value16
                        if t[2] ~= value162 then
                            t[2].hide(table.unpack(t, 4, t.n))
                            t = table.pack(p(q, r))
                            s = table.unpack(t, 1, t.n)
                            if not (s == nil) then
                                r = s
                                continue
                            end
                        else
                            t = table.pack(p(q, r))
                            s = table.unpack(t, 1, t.n)
                            if s == nil then
                                break
                            else
                                r = s
                                continue
                            end
                        end
                        break
                    end
                end
                q = g.value4
                p = pairs(q)
                t = table.pack(p(q, nil))
                s = table.unpack(t, 1, t.n)
                if not (s == nil) then
                    r = s
                    while true do
                        if table.unpack(t, 2, t.n) then
                            table.unpack(t, 2, t.n).hide(table.unpack(t, 4, t.n))
                            t = table.pack(p(q, r))
                            s = table.unpack(t, 1, t.n)
                            if not (s == nil) then
                                r = s
                                continue
                            end
                        else
                            t = table.pack(p(q, r))
                            s = table.unpack(t, 1, t.n)
                            if s == nil then
                                break
                            else
                                r = s
                                continue
                            end
                        end
                        ad.value26("UI已隐藏")
                        return
                    end
                end
                ad.value26("UI已隐藏")
            else
                q = g.value3
                p = ipairs(q)
                t = table.pack(p(q, 0))
                s = table.unpack(t, 1, t.n)
                if not (s == nil) then
                    r = s
                    while true do
                        table.unpack(t, 2, t.n).show(table.unpack(t, 4, t.n))
                        t = table.pack(p(q, r))
                        s = table.unpack(t, 1, t.n)
                        if s ~= nil then
                            r = s
                            continue
                        end
                        break
                    end
                end
                ad.value26("UI已显示")
            end
        end
        local function processItems11()
            ad.value26("A1脚本_血与铁 已加载")
            ad.value26("ESP: Drawing系(框/血条/名字, 团队双色, 默认3000格); 自瞄: Ray+FOV圈(默认85px)+目标信息+目标连线(默认开); 准心十字/X二选一(X默认); 换弹倍率单滑条(默认1.2, 全6种火器适用, 开关可还原, 动画系数+时长三层落地+漂移自愈); 固定相机缩放(0-200 studs, 滚轮/游戏改缩放都被锁回); 悬浮按钮(独立专区置于设置上方: 每功能一开关, 开=右侧圆形快捷钮(原40%/细字), 1px间距自动布局, 每钮独立可拖+触点隔离(摇杆不误拖), 点按直切, 含无限弹药行); 三路相机信号(模式/类型/主体)变化后旋转自动重连; 近战攻速/穿墙/爬墙/传送选择/自身旋转已修; Hitbox扩展1-7.5; 无限弹药已列入开关行(v16)")
        end
        local function computeValue6(p, q)
            local function updateState5(...)
                as(false)
                ba(false)
                ad.value106 = false
                p[1](select(2, ...))
                aw(select(2, ...))
                ad.value109 = false
                ad.value111 = false
                ad.value115(false)
                if A1Swing then
                    A1Swing.setEnabled(false) -- 近战速度还原
                end
                if A1Reload then
                    A1Reload.setEnabled(false) -- 换弹速度还原(ToolData 三层原值)
                end
                be(select(2, ...))
                HorseSpeedEnabled = false
                AutoRepairEnabled = false
                if AutoRepairLoop then
                    AutoRepairLoop:Disconnect()
                    AutoRepairLoop = nil
                end
                ad.value116 = false
                bg(select(2, ...))
                ad.value88 = false
                au(select(2, ...))
                if A1ESP then
                    A1ESP.setEnabled(false)
                end
                if A1Silent then
                    A1Silent.setEnabled(false)
                end
                if A1Rainbow then
                    A1Rainbow.setEnabled(false)
                end
                ad.value123 = false
                bh(false)
                ad.value125 = false
                bj(select(2, ...))
                az(select(2, ...))
                bk(false)
                ad.value130 = false
                q[1](select(2, ...))
                ad.value133 = false
                bn(select(2, ...))
                if A1Teleport then
                    A1Teleport.setEnabled(false) -- 传送停止
                end
                if A1Spin then
                    A1Spin.setEnabled(false) -- 自身旋转停止并还原朝向
                end
                ad.value28 = false
                ad.value27 = false
                if g.value14 then
                    g.value14:Disconnect()
                    g.value14 = nil
                    ad.value59:Destroy()
                    ad.value59 = nil
                end
                g.value1.delete(select(2, ...))
                if g.value7 then
                    g.value7.Visible = true
                end
                g.value8 = false
                ad.value26("UI已关闭")
            end
            return updateState5
        end
        local function transformValue13(p)
            ba(p)
            return p
        end
        local function transformValue14(p)
            local function computeValue5(value106, ...)
                ad.value106 = value106
                -- 换弹速度数据层接管: 开启即对6种火器ToolData三层写入, 关闭完整还原
                if A1Reload then
                    A1Reload.setEnabled(A1toBool(value106))
                end
                p[1]()
                -- [用户指示 2026-10-23] 换弹倍率滑条只保留主页那一个:
                -- 原"快速换弹设置"子窗滑条与双向同步机制(reloadSync/reloadSlds)整体删除,
                -- 主页滑条直写 ad.value107 + A1Reload.reapply, 不再创建子窗口
                return value106
            end
            return computeValue5
        end
        local function computeValue8(value27, ...)
            local function backgroundTask2()
                local function findChild2(...)
                    local v = ad.value8.Character
                    local firearmHandler, w, bulletFire
                    if v then
                        firearmHandler = v:FindFirstChild("FirearmHandler")
                        if firearmHandler then
                            -- getsenv 在 task.spawn 后台任务内, pcall 防静默杀死任务
                            local okGet, env = pcall(getsenv, firearmHandler)
                            w = okGet and env or nil
                            if w and w.BulletFire then
                                bulletFire = w.BulletFire
                                -- setupvalue 为执行器扩展, 标准 Luau 的 debug 表没有该函数
                                if type(debug) == "table" and type(debug.setupvalue) == "function" then
                                    debug.setupvalue(bulletFire, 1, true)
                                end
                                w.PlayAnimation("PresentReady", "PresentFire")
                                w.BulletFire(select(2, ...))
                                return
                            end
                            return
                        end
                    end
                end
                local u
                if ad.value28 and ad.value27 then
                    pcall(findChild2)
                    u = ad.value29 / 1000
                    task.wait(u)
                    while true do
                        if ad.value28 and ad.value27 then
                            pcall(findChild2)
                            u = ad.value29 / 1000
                            task.wait(u)
                            continue
                        end
                        break
                    end
                end
            end
            local function updateState4(value30)
                local u = ad
                ad.value30 = value30
                u.value29 = u.value31(value30)
            end
            ad.value27 = value27
            local p, q, r, s, value30, t
            if value27 then
                ad.value28 = true
                r = ad.value30
                ad.value29 = ad.value31(r)
                task.spawn(backgroundTask2)
                if not g.value4.autoshoot then
                    t = ad
                    s = " " .. ad.value19.Settings
                    q = ad.value19.AutoShoot .. s
                    p = g.value1.window(q, true)
                    r = g.value2
                    table.insert(r, p)
                    g.value4.autoshoot = p
                    r = g.value5
                    table.insert(r, p)
                    g.value6[p] = false
                    r = t.value19.FireRate
                    value30 = t.value30
                    p.slider(r, 1, 100, 1, value30, updateState4)
                    j(select(2, ...))
                else
                    r = g
                    g.value4.autoshoot:show()
                    p = r.value4.autoshoot
                    r.value6[p] = true
                    j(select(3, ...))
                end
                return value27, p
            else
                ad.value28 = false
                if g.value4.autoshoot then
                    r = g
                    g.value4.autoshoot:hide()
                    r.value6[r.value4.autoshoot] = false
                    j(select(3, ...))
                end
                s = " " .. ad.value19.Disabled
                q = ad.value19.AutoShoot .. s
                ad.value26(q, ad.value19.GUN)
                return value27
            end
        end
        local function performTask()
            bb()
        end
        local function computeValue9(p, q, r)
            local function computeValue4(s, ...)
                local function transformValue9(y)
                    local function updateState3(z)
                        if sldSync then return end
                        sldSync = true
                        y[1] = z
                        if slds.killMainRange then slds.killMainRange.SetValue(z) end
                        sldSync = false
                    end
                    return updateState3
                end
                local function setValue94(value94)
                    if sldSync then return end
                    sldSync = true
                    ad.value94 = value94
                    if slds.killMainCd then slds.killMainCd.SetValue(value94) end
                    sldSync = false
                end
                p[1] = s
                local t, u, v, w, x
                if s then
                    q[1]()
                    -- [A1FB_Quiet] 悬浮快捷钮静默: 点按直切功能, 不构建/不显示本设置子窗
                    if A1FB_Quiet then return s end
                    if not g.value4.killaura then
                        w = " " .. ad.value19.Settings
                        u = ad.value19.KillAura .. w
                        t = g.value1.window(u, true)
                        v = g.value2
                        table.insert(v, t)
                        g.value4.killaura = t
                        v = g.value5
                        table.insert(v, t)
                        g.value6[t] = false
                        u = transformValue9(r)
                        w = ad.value19.AttackRange
                        x = r[1]
                        slds.killWinRange = t.slider(w, 1, 14, 1, x, u)
                        w = ad.value19.AttackCooldown
                        x = ad.value94
                        slds.killWinCd = t.slider(w, 0.6, 1.5, 0.1, x, setValue94, true)
                        j(select(2, ...))
                        return s, t, u
                    else
                        v = g
                        g.value4.killaura:show()
                        t = v.value4.killaura
                        v.value6[t] = true
                        j(select(3, ...))
                        return s, t
                    end
                else
                    aw()
                    if g.value4.killaura then
                        v = g
                        g.value4.killaura:hide()
                        t = v.value4.killaura
                        v.value6[t] = false
                        j(select(3, ...))
                        return s, t
                    else
                        return s
                    end
                end
            end
            return computeValue4
        end
        local function computeValue10(value109, ...)
            local function transformValue8(value110)
                if sldSync then return value110 end
                sldSync = true
                ad.value110 = value110
                bc()
                if slds.turretMain then slds.turretMain.SetValue(value110) end
                sldSync = false
                return value110
            end
            ad.value109 = value109
            local p, q, r, s, value110, t
            if value109 then
                bc()
                -- [A1FB_Quiet] 悬浮快捷钮静默: 点按直切功能, 不构建/不显示本设置子窗
                if A1FB_Quiet then return value109 end
                if not g.value4.turret then
                    t = ad
                    s = " " .. ad.value19.Settings
                    q = ad.value19.TurretRotate .. s
                    p = g.value1.window(q, true)
                    r = g.value2
                    table.insert(r, p)
                    g.value4.turret = p
                    r = g.value5
                    table.insert(r, p)
                    g.value6[p] = false
                    r = t.value19.TurretSpeed
                    value110 = t.value110
                    slds.turretWin = p.slider(r, 1, 350, 1, value110, transformValue8)
                    j(select(2, ...))
                else
                    r = g
                    g.value4.turret:show()
                    p = r.value4.turret
                    r.value6[p] = true
                    j(select(3, ...))
                end
                return value109, p
            elseif g.value4.turret then
                r = g
                g.value4.turret:hide()
                p = r.value4.turret
                r.value6[p] = false
                j(select(3, ...))
                return value109, p
            else
                return
            end
        end
        local function computeValue11(value111, ...)
            local function transformValue7(value112)
                if sldSync then return value112 end
                sldSync = true
                ad.value112 = value112
                if ad.value111 and A1Swing then
                    -- 调倍率立即重应用(还原 -> 按新倍率重除)
                    A1Swing.reapply()
                end
                if slds.swingMain then slds.swingMain.SetValue(value112) end
                sldSync = false
                if ad.value111 then
                    return value112
                else
                    return
                end
            end
            ad.value111 = value111
            ad.value115(value111)
            -- 近战速度接管: 开启立即按当前倍率应用, 关闭还原默认攻速
            if A1Swing then
                A1Swing.setEnabled(value111)
            end
            local p, q, r, s, value1122, t
            if value111 then
                bd(select(2, ...))
                if not g.value4.fastswing then
                    t = ad
                    s = " " .. ad.value19.Settings
                    q = ad.value19.FastSwing .. s
                    p = g.value1.window(q, true)
                    r = g.value2
                    table.insert(r, p)
                    g.value4.fastswing = p
                    r = g.value5
                    table.insert(r, p)
                    g.value6[p] = false
                    r = t.value19.SwingFactor
                    value1122 = t.value112
                    slds.swingWin = p.slider(r, 1, 5, 0.1, value1122, transformValue7)
                    j(select(2, ...))
                else
                    r = g
                    g.value4.fastswing:show()
                    p = r.value4.fastswing
                    r.value6[p] = true
                    j(select(3, ...))
                end
                return value111, p
            else
                be(select(2, ...))
                if g.value4.fastswing then
                    r = g
                    g.value4.fastswing:hide()
                    p = r.value4.fastswing
                    r.value6[p] = false
                    j(select(3, ...))
                    return value111, p
                else
                    return value111
                end
            end
        end
        local function computeValue12(p, ...)
            local function horseSubCb(key, mainKey)
                return function(v)
                    if sldSync then return v end
                    sldSync = true
                    HorseSpeedSettings[key] = v
                    applyHorseSpeed()
                    if slds[mainKey] then slds[mainKey].SetValue(v) end
                    sldSync = false
                    return v
                end
            end
            local transformValue3 = horseSubCb("Acceleration", "horseMainAcc")
            local transformValue4 = horseSubCb("CanterSpeed", "horseMainCanter")
            local transformValue5 = horseSubCb("MaxTurnSpeed", "horseMainTurn")
            local transformValue6 = horseSubCb("MaxInclineAngle", "horseMainClimb")
            HorseSpeedEnabled = p
            local q, r, s, t, u
            if p then
                applyHorseSpeed()
                if not g.value4.horsespeed then
                    t = " " .. ad.value19.Settings
                    r = ad.value19.HorseSpeed .. t
                    q = g.value1.window(r, true)
                    s = g.value2
                    table.insert(s, q)
                    g.value4.horsespeed = q
                    s = g.value5
                    table.insert(s, q)
                    g.value6[q] = false
                    s = ad.value19.HorseAcceleration
                    u = HorseSpeedSettings.Acceleration
                    slds.horseWinAcceleration = q.slider(s, 1, 20, 1, u, transformValue3)
                    s = ad.value19.HorseCanter
                    u = HorseSpeedSettings.CanterSpeed
                    slds.horseWinCanterSpeed = q.slider(s, 10, 100, 1, u, transformValue4)
                    s = ad.value19.HorseTurn
                    u = HorseSpeedSettings.MaxTurnSpeed
                    slds.horseWinMaxTurnSpeed = q.slider(s, 0.01, 0.5, 0.01, u, transformValue5)
                    s = ad.value19.HorseClimb
                    u = HorseSpeedSettings.MaxInclineAngle
                    slds.horseWinMaxInclineAngle = q.slider(s, 0.01, 0.5, 0.01, u, transformValue6)
                    j(select(2, ...))
                else
                    s = g
                    g.value4.horsespeed:show()
                    q = s.value4.horsespeed
                    s.value6[q] = true
                    j(select(3, ...))
                end
                return p, q
            elseif g.value4.horsespeed then
                s = g
                g.value4.horsespeed:hide()
                q = s.value4.horsespeed
                s.value6[q] = false
                j(select(3, ...))
                return p, q
            else
                return
            end
        end
        local function computeValue13(p, ...)
            local function onRenderStepped()
                local value103, u
                if AutoRepairEnabled then
                    value103 = ad.value10()
                    u = g
                    if u.value10 <= value103 - u.value11 then
                        g.value11 = value103
                        autoRepair()
                        return value103
                    end
                end
            end
            local function setValue10(value10)
                if sldSync then return end
                sldSync = true
                g.value10 = value10
                if slds.repairMain then slds.repairMain.SetValue(value10) end
                sldSync = false
            end
            AutoRepairEnabled = p
            local q, r, s, t, value102
            if p then
                if not g.value4.autorepair then
                    AutoRepairLoop = ad.value2.RenderStepped:Connect(onRenderStepped)
                    t = " " .. ad.value19.Settings
                    r = ad.value19.AutoRepair .. t
                    q = g.value1.window(r, true)
                    s = g.value2
                    table.insert(s, q)
                    g.value4.autorepair = q
                    s = g.value5
                    table.insert(s, q)
                    g.value6[q] = false
                    s = ad.value19.RepairInterval
                    value102 = g.value10
                    slds.repairWin = q.slider(s, 0.1, 2, 0.1, value102, setValue10)
                    j(select(2, ...))
                    return p, q
                else
                    if AutoRepairLoop then
                        AutoRepairLoop:Disconnect()
                    end
                    AutoRepairLoop = ad.value2.RenderStepped:Connect(onRenderStepped)
                    s = g
                    g.value4.autorepair:show()
                end
                q = s.value4.autorepair
                s.value6[q] = true
            else
                if AutoRepairLoop then
                    AutoRepairLoop:Disconnect()
                    AutoRepairLoop = nil
                    s = g
                    g.value4.autorepair:hide()
                else
                    return
                end
                q = s.value4.autorepair
                s.value6[q] = false
            end
            j(select(3, ...))
            return p, q
        end
        local o
        local function computeValue14(p, ...)
            local function transformValue2(value13)
                if sldSync then return value13 end
                sldSync = true
                g.value13 = value13
                if g.value12 then
                    h()
                end
                if slds.rammerMain then slds.rammerMain.SetValue(value13) end
                sldSync = false
                if g.value12 then
                    return value13
                else
                    return
                end
            end
            o(p)
            local q, r, s, t, value132
            if p then
                if not g.value4.rammerspeed then
                    t = " " .. ad.value19.Settings
                    r = ad.value19.RammerSpeed .. t
                    q = g.value1.window(r, true)
                    s = g.value2
                    table.insert(s, q)
                    g.value4.rammerspeed = q
                    s = g.value5
                    table.insert(s, q)
                    g.value6[q] = false
                    s = ad.value19.RammerSpeedValue
                    value132 = g.value13
                    slds.rammerWin = q.slider(s, 0.01, 0.8, 0.01, value132, transformValue2)
                    j(select(2, ...))
                else
                    s = g
                    g.value4.rammerspeed:show()
                    q = s.value4.rammerspeed
                    s.value6[q] = true
                    j(select(3, ...))
                end
                return p, q
            elseif g.value4.rammerspeed then
                s = g
                g.value4.rammerspeed:hide()
                q = s.value4.rammerspeed
                s.value6[q] = false
                j(select(3, ...))
                return p, q
            else
                return p
            end
        end
        local function computeValue15(value116, ...)
            local function setValue117(value117)
                ad.value117 = value117
            end
            local function setValue118(value118)
                ad.value118 = value118
            end
            local function setValue119(value119)
                ad.value119 = value119
            end
            local function computeValue3(value120, ...)
                ad.value120 = value120
                if ad.value116 then
                    bg()
                    bf(select(2, ...))
                    return value120
                else
                    return
                end
            end
            ad.value116 = value116
            local p, q, r, s, t, u
            if value116 then
                bf()
                -- [A1FB_Quiet] 悬浮快捷钮静默: 点按直切功能, 不构建/不显示本设置子窗
                if A1FB_Quiet then return value116 end
                if not g.value4.hitbox then
                    u = ad
                    s = " " .. ad.value19.Settings
                    q = ad.value19.HitBox .. s
                    p = g.value1.window(q, true)
                    r = g.value2
                    table.insert(r, p)
                    g.value4.hitbox = p
                    r = g.value5
                    table.insert(r, p)
                    g.value6[p] = false
                    r = u.value19.TeamCheck
                    s = u.value117
                    p.toggle(r, s, setValue117)
                    r = u.value19.ExpandSize
                    t = u.value118
                    p.slider(r, 1, 7.5, 0.5, t, setValue118)
                    r = ad.value19.HitboxTransparency
                    t = ad.value119
                    p.slider(r, 0, 1, 0.05, t, setValue119)
                    r = ad.value19.OnlyMelee
                    s = ad.value120
                    p.toggle(r, s, computeValue3)
                    j(select(2, ...))
                else
                    r = g
                    g.value4.hitbox:show()
                    p = r.value4.hitbox
                    r.value6[p] = true
                    j(select(3, ...))
                end
                return value116, p
            else
                bg()
                if g.value4.hitbox then
                    r = g
                    g.value4.hitbox:hide()
                    p = r.value4.hitbox
                    r.value6[p] = false
                    j(select(3, ...))
                    return value116, p
                else
                    return value116
                end
            end
        end
        local function computeValue16(value88, ...)
            -- 由模块同步 UI 时触发的回调直接短路, 防止递归
            if A1ESP and A1ESP.isSyncing and A1ESP.isSyncing() then
                return value88
            end
            value88 = A1toBoolLocal(value88)
            local p, q, r, s
            if value88 then
                A1ESP.setEnabled(true)
                if not g.value4.esp then
                    t = nil
                    s = " " .. ad.value19.Settings
                    q = ad.value19.ESP .. s
                    p = g.value1.window(q, true)
                    r = g.value2
                    table.insert(r, p)
                    g.value4.esp = p
                    r = g.value5
                    table.insert(r, p)
                    g.value6[p] = false
                    -- ESP 控件(框/血条/名字, 距离可调)
                    p.toggle(ad.value19.EspBox, A1ESP.getBox(), function(v) A1ESP.setBox(v) end)
                    p.toggle(ad.value19.EspHealthBar, A1ESP.getHealthBar(), function(v) A1ESP.setHealthBar(v) end)
                    p.toggle(ad.value19.EspName, A1ESP.getName(), function(v) A1ESP.setName(v) end)
                    -- 可见性检测不提供开关(ESP 无条件显示)
                    -- 团队双颜色: 团队颜色(默认开, 优先) + ESP自选色(无队伍时回退)
                    p.toggle("团队颜色(优先)", A1ESP.getTeamColor(), function(v) A1ESP.setTeamColor(v) end)
                    local espColorBtn = p.button("ESP颜色: " .. tostring(A1ESP.getColorName()), function()
                        local nm = A1ESP.cycleColor()
                        pcall(function() espColorBtn:SetText("ESP颜色: " .. tostring(nm)) end)
                    end)
                    p.slider("ESP整体细度(%)", 20, 200, 5, math.floor((A1ESP.getDetail() or 0.8) * 100), function(v)
                        A1ESP.setDetail((tonumber(v) or 80) / 100)
                    end)
                    -- ESP 最大显示距离(默认2000, 滑条 50-2000)
                    p.slider("ESP最大显示距离(格)", 50, 20000, 10, A1ESP.getMaxDistance(), function(v)
                        A1ESP.setMaxDistance(v)
                    end)
                    -- 队友检测开关已移到"玩家"主分组(直接可见)
                    j(select(2, ...))
                else
                    r = g
                    g.value4.esp:show()
                    p = r.value4.esp
                    r.value6[p] = true
                    j(select(3, ...))
                end
            else
                -- ESP 为 Drawing 系: 渲染走模块级常驻 A1RenderConn, 无自有线程,
                -- 关闭时无需 cancel 任何 task
                A1ESP.setEnabled(false)
                if g.value4.esp then
                    g.value4.esp:hide()
                    g.value6[g.value4.esp] = false
                end
                j(select(3, ...))
            end
            return value88, p
        end
        local function transformValue15(value123)
            ad.value123 = value123
            bh(value123)
            return value123
        end
        local function computeValue17(value125, ...)
            local function setValue126(value126)
                ad.value126 = value126
            end
            ad.value125 = value125
            local p, q, r, s, value126, t
            if value125 then
                bi()
                -- [A1FB_Quiet] 悬浮快捷钮静默: 点按直切功能, 不构建/不显示本设置子窗
                if A1FB_Quiet then return value125 end
                if not g.value4.highjump then
                    t = ad
                    s = " " .. ad.value19.Settings
                    q = ad.value19.HighJump .. s
                    p = g.value1.window(q, true)
                    r = g.value2
                    table.insert(r, p)
                    g.value4.highjump = p
                    r = g.value5
                    table.insert(r, p)
                    g.value6[p] = false
                    p.label("触发键: 空格 / 触摸跳跃按钮")
                    r = t.value19.JumpPower
                    value126 = t.value126
                    p.slider(r, 10, 200, 1, value126, setValue126)
                    j(select(2, ...))
                else
                    r = g
                    g.value4.highjump:show()
                    p = r.value4.highjump
                    r.value6[p] = true
                    j(select(3, ...))
                end
                return value125, p
            else
                bj()
                if g.value4.highjump then
                    r = g
                    g.value4.highjump:hide()
                    p = r.value4.highjump
                    r.value6[p] = false
                    j(select(3, ...))
                    return value125, p
                else
                    return value125
                end
            end
        end
        local function transformValue16(p)
            -- 传送(A1Teleport 模块): 目标选择式(敌我分组, 昵称(用户名)),
            -- 未选择直接开 = 自动全选敌方; 目标死亡/离开自动切换
            if A1Teleport then
                A1Teleport.setEnabled(p)
            else
                if p then
                    local q = ax()
                    if 0 < #q then
                        ay(q[1])
                    else
                        ad.value26("没有可传送的目标")
                    end
                else
                    az()
                end
            end
            return p
        end
        local function transformValue17(p)
            bk(p)
            return p
        end
        local function transformValue18(p)
            local function computeValue2(value130, ...)
                local function setValue131(value131)
                    ad.value131 = value131
                end
                ad.value130 = value130
                local q, r, s, t, value1312, u
                if value130 then
                    bl()
                    -- [A1FB_Quiet] 悬浮快捷钮静默: 点按直切功能, 不构建/不显示本设置子窗
                    if A1FB_Quiet then return value130 end
                    if not g.value4.speedmod then
                        u = ad
                        t = " " .. ad.value19.Settings
                        r = ad.value19.SpeedMod .. t
                        q = g.value1.window(r, true)
                        s = g.value2
                        table.insert(s, q)
                        g.value4.speedmod = q
                        s = g.value5
                        table.insert(s, q)
                        g.value6[q] = false
                        s = u.value19.SpeedValue
                        value1312 = u.value131
                        q.slider(s, 1, 100, 1, value1312, setValue131)
                        j(select(2, ...))
                    else
                        s = g
                        g.value4.speedmod:show()
                        q = s.value4.speedmod
                        s.value6[q] = true
                        j(select(3, ...))
                    end
                    return value130, q
                else
                    p[1]()
                    if g.value4.speedmod then
                        s = g
                        g.value4.speedmod:hide()
                        q = s.value4.speedmod
                        s.value6[q] = false
                        j(select(3, ...))
                        return value130, q
                    else
                        return value130
                    end
                end
            end
            return computeValue2
        end
        local function transformValue19(value133)
            ad.value133 = value133
            if value133 then
                bm()
            else
                bn()
            end
            return value133
        end
        local function connectEvents()
            local pureFloatingBall, textButton6
            if not g.value7 then
                pureFloatingBall = Instance.new("ScreenGui")
                pureFloatingBall.Name = "PureFloatingBall"
                pureFloatingBall.Parent = ad.value7
                pureFloatingBall.ResetOnSpawn = false
                pureFloatingBall.IgnoreGuiInset = true
                textButton6 = Instance.new("TextButton")
                textButton6.Size = UDim2.new(0, IS_MOBILE and 52 or 35, 0, IS_MOBILE and 52 or 35)
                textButton6.Position = UDim2.new(0.01, 0, 0.01, 0)
                textButton6.BackgroundColor3 = Color3.fromRGB(55, 54, 59)
                textButton6.Text = "GUI"
                textButton6.TextColor3 = Color3.fromRGB(245, 245, 245)
                textButton6.TextSize = IS_MOBILE and 18 or 22
                textButton6.Font = Enum.Font.GothamBold
                textButton6.AutoButtonColor = false
                textButton6.Parent = pureFloatingBall
                Instance.new("UICorner", textButton6).CornerRadius = UDim.new(0, IS_MOBILE and 14 or 10)
                textButton6.Active = false
                textButton6.MouseButton1Click:Connect(g.value15)
                g.value7 = textButton6
                g.value7.Visible = false
            end
        end
        h = {}
        o = a
        h.value1 = a[1]()
        h.value2 = {}
        h.value3 = {}
        h.value4 = {}
        h.value5 = {}
        h.value6 = {}
        h.value7 = nil
        h.value8 = true
        h.value9 = false
        h.value10 = 0.2
        h.value11 = 0
        h.value12 = false
        h.value13 = 0.5
        h.value14 = nil
        g = h
        h = findChild3
        i = updateState6
        o = disconnect
        j = processItems2
        l = processItems3
        k = processItems4
        m = processItems5
        n = processItems6
        g.value15 = value15Handler
        local mainMenu = ad.value19.MainMenu
        g.value16 = g.value1.window(mainMenu)
        mainMenu = g.value2
        local value16 = g.value16
        table.insert(mainMenu, value16)
        mainMenu = g.value3
        value16 = g.value16
        table.insert(mainMenu, value16)
        -- 主页左列: 功能类(删除"缩小UI"-无效; 删除"重置UI位置"-已被"开启功能自动回中"取代)
        mainMenu = ad.value19.FogRemoval
        g.value16.button(mainMenu, processItems7)
        mainMenu = ad.value19.A1Script
        g.value16.button(mainMenu, processItems11)
        g.value17 = false
        -- 主页右列: 窗口操作(左右分栏, 除枪械组外都有)
        local homeExtra = g.value1.window(ad.value19.HomeExtra, false, "right")
        local heReg = g.value2
        table.insert(heReg, homeExtra)
        heReg = g.value3
        table.insert(heReg, homeExtra)
        homeExtra.button(ad.value19.CloseUI, computeValue6(b, c))
        mainMenu = ad.value19.GUN
        local window = g.value1.window(mainMenu)
        value16 = g.value2
        table.insert(value16, window)
        value16 = g.value3
        table.insert(value16, window)
        value16 = ad.value19.ShootWalk
        window.toggle(value16, false, transformValue13)
        value16 = ad.value19.FastReload
        window.toggle(value16, false, transformValue14(b))
        -- 换弹倍率(x)滑条(唯一, 用户指示 2026-10-23): 1=原速, 越大越快;
        -- 直写 ad.value107 并立即重应用三层(原二级设置窗滑条与同步机制已删除)
        window.slider(ad.value19.ReloadMultiplier, 1, 5, 0.1, ad.value107 or 1.2, function(mv)
            ad.value107 = mv
            -- 倍率变化: A1Reload 从快照原值按新倍率重除(三层立即生效)
            if A1Reload and A1Reload.getEnabled() then
                A1Reload.reapply()
            end
        end, true)
        value16 = ad.value19.AutoShoot
        window.toggle(value16, false, computeValue8)
        value16 = ad.value19.IncreasedAccuracy
        window.button(value16, performTask)
        -- 静默自瞄(Ray 系): GUN 右侧分组
        do
            local silentWin = g.value1.window(ad.value19.SilentAim, false, "right")
            local silentToggle = silentWin.toggle(ad.value19.SilentAim, false, function(v)
                if A1Silent and A1Silent.isSyncing and A1Silent.isSyncing() then
                    return
                end
                A1Silent.setEnabled(A1toBoolLocal(v))
            end)
            if A1Silent and A1Silent.attachToggle then
                pcall(A1Silent.attachToggle, silentToggle)
            end
            -- FOV 滑条步长 5(用户指示 2026-10-23: 默认85; 原步长10会把85吸附成80)
            silentWin.slider(ad.value19.SilentFOV, 10, 500, 5, A1Silent.getFOV(), function(v)
                A1Silent.setFOV(v)
            end)
            silentWin.slider(ad.value19.MaxDistance, 50, 2000, 50, A1Silent.getMaxDistance(), function(v)
                A1Silent.setMaxDistance(v)
            end)
            silentWin.slider(ad.value19.SilentHitChance, 1, 100, 1, A1Silent.getHitChance(), function(v)
                A1Silent.setHitChance(v)
            end)
            -- 穿墙检测默认开启且不可关(模块内 WallCheck 恒 true)
            silentWin.toggle(ad.value19.TeamCheck, A1Silent.getTeamCheck(), function(v)
                A1Silent.setTeamCheck(v)
            end)
            -- 显示设置: 行数过多, 独立分组换行
            local silentDisp = g.value1.window(ad.value19.SilentAimDisplay, false, "right")
            -- 目标连线: 准心 -> 目标 黄色线, 默认开(用户指示 2026-10-23)
            silentDisp.toggle(ad.value19.SilentTargetLine, A1Silent.getTargetLine(), function(v)
                A1Silent.setTargetLine(v)
            end)
            silentDisp.toggle(ad.value19.SilentFOVCircle, A1Silent.getFOVCircle(), function(v)
                A1Silent.setFOVCircle(v)
            end)
            -- FOV圈彩色变换(默认开启)
            silentDisp.toggle("FOV圈彩色变换", A1Silent.getCircleRainbow(), function(v)
                A1Silent.setCircleRainbow(v)
            end)
            -- 目标信息面板: 目标名/距离/血量, 可拖拽
            silentDisp.toggle("目标信息面板", A1Silent.getInfoPanel(), function(v)
                A1Silent.setInfoPanel(v)
            end)
            -- FOV 圈颜色固定白色(CircleColorIndex=1); 固定FOV高度已定死 220
            -- (用户指示 2026-10-23: FOV高度默认调成220 且删除调整滑条)
            silentDisp.toggle(ad.value19.SilentFixedFOV, A1Silent.getFixedFOV(), function(v)
                A1Silent.setFixedFOV(v)
            end)
            silentDisp.toggle(ad.value19.SilentCrosshair, A1Silent.getCrosshair(), function(v)
                A1Silent.setCrosshair(v)
            end)
            -- X形准心(用户指示 2026-10-23): 开=对角线X, 关=经典十字
            silentDisp.toggle("X形准心", A1Silent.getCrosshairX(), function(v)
                A1Silent.setCrosshairX(v)
            end)
            silentDisp.slider(ad.value19.SilentCrosshairSize, 2, 20, 1, A1Silent.getCrosshairSize(), function(v)
                A1Silent.setCrosshairSize(v)
            end)
        end
        value16 = ad.value19.Tool
        mainMenu = g.value1.window(value16)
        local value2 = g.value2
        table.insert(value2, mainMenu)
        value2 = g.value3
        table.insert(value2, mainMenu)
        -- 战斗类(左列) + 数值滑条直接可见(开关下方一列)
        value2 = ad.value19.KillAura
        mainMenu.toggle(value2, false, A1RegisterFeat("aura", computeValue9(d, e, f)))
        slds.killMainRange = mainMenu.slider(ad.value19.AttackRange, 1, 14, 1, f[1], function(v)
            if sldSync then return end
            sldSync = true
            f[1] = v
            if slds.killWinRange then slds.killWinRange.SetValue(v) end
            sldSync = false
        end)
        slds.killMainCd = mainMenu.slider(ad.value19.AttackCooldown, 0.6, 1.5, 0.1, ad.value94, function(v)
            if sldSync then return end
            sldSync = true
            ad.value94 = v
            if slds.killWinCd then slds.killWinCd.SetValue(v) end
            sldSync = false
        end, true)
        value2 = ad.value19.TurretRotate
        mainMenu.toggle(value2, false, A1RegisterFeat("turret", computeValue10))
        slds.turretMain = mainMenu.slider(ad.value19.TurretSpeed, 1, 350, 1, ad.value110, function(v)
            if sldSync then return end
            sldSync = true
            ad.value110 = v
            pcall(bc) -- 炮塔转速立即重应用(与子设置窗滑条一致)
            if slds.turretWin then slds.turretWin.SetValue(v) end
            sldSync = false
        end)
        value2 = ad.value19.FastSwing
        mainMenu.toggle(value2, false, A1RegisterFeat("swing", computeValue11))
        slds.swingMain = mainMenu.slider(ad.value19.SwingFactor, 1, 5, 0.1, ad.value112, function(v)
            if sldSync then return end
            sldSync = true
            ad.value112 = v
            if ad.value111 and A1Swing then A1Swing.reapply() end -- 挥砍系数立即重应用
            if slds.swingWin then slds.swingWin.SetValue(v) end
            sldSync = false
        end, true)
        -- 载具类(右列"载具"分组): 马速度 4 项 / 自动修复间隔 / 冲撞速度
        local vehicleWin = g.value1.window(ad.value19.ToolExtra, false, "right")
        local vReg = g.value2
        table.insert(vReg, vehicleWin)
        vReg = g.value3
        table.insert(vReg, vehicleWin)
        vehicleWin.toggle(ad.value19.HorseSpeed, false, computeValue12)
        local function horseMainCb(key, apply)
            return function(v)
                if sldSync then return end
                sldSync = true
                HorseSpeedSettings[key] = v
                applyHorseSpeed()
                if slds["horseWin" .. key] then slds["horseWin" .. key].SetValue(v) end
                sldSync = false
            end
        end
        slds.horseMainAcc = vehicleWin.slider(ad.value19.HorseAcceleration, 1, 20, 1, HorseSpeedSettings.Acceleration, horseMainCb("Acceleration"))
        slds.horseMainCanter = vehicleWin.slider(ad.value19.HorseCanter, 10, 100, 1, HorseSpeedSettings.CanterSpeed, horseMainCb("CanterSpeed"))
        slds.horseMainTurn = vehicleWin.slider(ad.value19.HorseTurn, 0.01, 0.5, 0.01, HorseSpeedSettings.MaxTurnSpeed, horseMainCb("MaxTurnSpeed"), true)
        slds.horseMainClimb = vehicleWin.slider(ad.value19.HorseClimb, 0.01, 0.5, 0.01, HorseSpeedSettings.MaxInclineAngle, horseMainCb("MaxInclineAngle"), true)
        vehicleWin.toggle(ad.value19.AutoRepair, false, computeValue13)
        slds.repairMain = vehicleWin.slider(ad.value19.RepairInterval, 0.1, 2, 0.1, g.value10, function(v)
            if sldSync then return end
            sldSync = true
            g.value10 = v
            if slds.repairWin then slds.repairWin.SetValue(v) end
            sldSync = false
        end, true)
        vehicleWin.toggle(ad.value19.RammerSpeed, false, computeValue14)
        slds.rammerMain = vehicleWin.slider(ad.value19.RammerSpeedValue, 0.01, 0.8, 0.01, g.value13, function(v)
            if sldSync then return end
            sldSync = true
            g.value13 = v
            if g.value12 then pcall(h) end -- 冲撞系数立即重应用(与子设置窗滑条一致)
            if slds.rammerWin then slds.rammerWin.SetValue(v) end
            sldSync = false
        end, true)
        value2 = ad.value19.Player
        value16 = g.value1.window(value2)
        local value22 = g.value2
        table.insert(value22, value16)
        value22 = g.value3
        table.insert(value22, value16)
        -- 左列: HitBox(含数值) / ESP(含队友检测开关) / 防溺水
        value22 = ad.value19.HitBox
        value16.toggle(value22, false, A1RegisterFeat("hitbox", computeValue15))
        value16.slider(ad.value19.ExpandSize, 1, 7.5, 0.5, ad.value118, function(v) ad.value118 = v end)
        value16.slider(ad.value19.HitboxTransparency, 0, 1, 0.05, ad.value119, function(v) ad.value119 = v end, true)
        value22 = ad.value19.ESP
        value22 = value16.toggle(value22, A1ESP.getEnabled(), computeValue16)
        if A1ESP and A1ESP.attachToggle then
            pcall(A1ESP.attachToggle, value22)
        end
        -- ESP 默认关闭: 开关初值即 A1ESP.getEnabled=false
        -- ESP 队友检测开关直接可见(服务器端团队颜色默认开启, 无按钮)
        value16.toggle(ad.value19.TeamCheck, A1ESP.getTeamCheck(), function(v) A1ESP.setTeamCheck(v) end)
        -- 本体变彩色: 本地角色彩虹 Highlight 持续变色
        local rainbowToggle = value16.toggle(ad.value19.RainbowBody, A1Rainbow.getEnabled(), function(v)
            if A1Rainbow and A1Rainbow.isSyncing and A1Rainbow.isSyncing() then
                return
            end
            A1Rainbow.setEnabled(A1toBoolLocal(v))
        end)
        if A1Rainbow and A1Rainbow.attachToggle then
            pcall(A1Rainbow.attachToggle, rainbowToggle)
        end
        value22 = ad.value19.AntiDrown
        value16.toggle(value22, false, A1RegisterFeat("drown", transformValue15))
        -- 右列"玩家·更多": 高跳(含数值)/穿墙/速度修改(含数值)/爬墙/
        -- 自身旋转(含速度)/传送(本组最底, 附目标选择)
        local function buildTpSelectWindow()
            -- 传送目标选择窗: 每次打开重建名单(点按钮可刷新);
            -- 敌对/我方分组, 条目为"昵称(用户名)", 开关式勾选
            if g.value4.tpselect then
                pcall(function()
                    g.value4.tpselect.hide()
                end)
            end
            local w = g.value1.window("传送目标选择", false, "right")
            g.value4.tpselect = w
            local enemies, allies = {}, {}
            for _, plr in ipairs(ad.value1:GetPlayers()) do
                if plr ~= ad.value8 then
                    if A1Teleport.isEnemy(plr) then
                        table.insert(enemies, plr)
                    else
                        table.insert(allies, plr)
                    end
                end
            end
            w.label("敌对玩家 (" .. #enemies .. ")")
            if #enemies == 0 then
                w.label("(当前无敌对玩家)")
            end
            for _, plr in ipairs(enemies) do
                w.toggle(A1Teleport.displayName(plr), A1Teleport.isSelected(plr), function(v)
                    A1Teleport.setSelected(plr, v)
                end)
            end
            w.label("我方玩家 (" .. #allies .. ")")
            if #allies == 0 then
                w.label("(当前无我方玩家)")
            end
            for _, plr in ipairs(allies) do
                w.toggle(A1Teleport.displayName(plr), A1Teleport.isSelected(plr), function(v)
                    A1Teleport.setSelected(plr, v)
                end)
            end
            w.button("全选敌方", function()
                local n = A1Teleport.selectAllEnemies()
                ad.value26("传送: 已全选 " .. n .. " 名敌方玩家")
                buildTpSelectWindow()
            end)
            w.button("清空全部选择", function()
                A1Teleport.clearAll()
                buildTpSelectWindow()
            end)
            w.label("说明: 不选直接开传送=自动全选敌方; 目标死亡自动切换; 再点\"传送目标选择\"可刷新名单")
        end
        local playerExtra = g.value1.window(ad.value19.PlayerExtra, false, "right")
        local peReg = g.value2
        table.insert(peReg, playerExtra)
        peReg = g.value3
        table.insert(peReg, playerExtra)
        playerExtra.toggle(ad.value19.HighJump, false, A1RegisterFeat("highjump", computeValue17))
        playerExtra.slider(ad.value19.JumpPower, 10, 200, 1, ad.value126, function(v) ad.value126 = v end)
        playerExtra.toggle(ad.value19.Noclip, false, A1RegisterFeat("noclip", transformValue17))
        playerExtra.toggle(ad.value19.SpeedMod, false, A1RegisterFeat("speed", transformValue18(c)))
        playerExtra.slider(ad.value19.SpeedValue, 1, 100, 1, ad.value131, function(v) ad.value131 = v end)
        playerExtra.toggle(ad.value19.WallClimb, false, A1RegisterFeat("climb", transformValue19))
        -- 自身旋转: 逐帧覆写本地角色偏航角, 速度可调, 不受走路转向力影响;
        -- 只转角色不转屏幕(相机由玩家输入独占), 骑马时跳过
        playerExtra.toggle("自身旋转", false, function(v)
            if A1Spin then A1Spin.setEnabled(v) end
        end)
        playerExtra.slider("旋转速度(度/秒)", 30, 2880, 10, (A1Spin and A1Spin.getSpeed()) or 180, function(v)
            if A1Spin then A1Spin.setSpeed(v) end
        end)
        -- 固定相机缩放(用户指示 2026-10-23 最终定义): "固定视角"= 固定
        -- 相机缩放程度(与角色朝向无关; 旧 FixedAngle 锁定偏航整套已删除):
        -- CameraMax/MinZoomDistance 双写锁定 0-200 studs, RenderStepped+
        -- Heartbeat 双事件面写回(滚轮/游戏改缩放都被锁回), 关闭还原原值
        playerExtra.toggle("固定相机缩放", false, function(v)
            if A1Zoom then A1Zoom.setEnabled(v) end
        end)
        playerExtra.slider("缩放距离(0-200)", 0, 200, 1, (A1Zoom and A1Zoom.getDistance()) or 50, function(v)
            if A1Zoom then A1Zoom.setDistance(v) end
        end)
        -- 传送(本分组最底)
        playerExtra.toggle(ad.value19.Teleport, false, A1RegisterFeat("tp", transformValue16))
        playerExtra.button("传送目标选择", function()
            buildTpSelectWindow()
        end)
        -- 悬浮按钮专区(独立标签页, 此处 g 已就绪): 每个可开启功能一行开关;
        -- 开=屏幕右侧出现对应快捷钮(竖排 1px 间距自动布局, 整列可拖,
        -- 点按直切功能, 移动端触控/桌面鼠标双适配);
        -- 无限弹药: 按用户指示直接列为正式开关行(实际效果受服务端结算限制)
        do
            local fbWin = g.value1.window(ad.value19.QuickButtons or "悬浮按钮")
            local fbReg = g.value2
            table.insert(fbReg, fbWin)
            fbReg = g.value3
            table.insert(fbReg, fbWin)
            for i = 1, #A1FBFeats do
                local f = A1FBFeats[i]
                fbWin.toggle(f.t, A1FBVis[f.k] == true, function(v)
                    A1FBSetVis(f.k, v and true or false)
                end)
            end
            fbWin.label("开启开关 = 屏幕右侧生成对应圆形快捷钮; 快捷钮可独立拖拽; 点按 = 直接切换功能")
        end
        connectEvents(select(2, ...))
        value22 = ad
        ad.value66(select(2, ...))
        local success = ad.value19.Success
        value22.value26(value22.value19.ScriptLoaded, success)
        return g, h, i, o, j, l, k, m, n, window, mainMenu, value16
    end
    return computeValue18
end
local function onCharacterRemoving()
    ad.value45 = nil
    ad.value46 = nil
    ad.value47 = nil
    ad.value50 = nil
    ad.value51 = nil
    -- [VAPE 借鉴] 穿墙 FFlag 生命周期闭环: 角色移除(重生/传送)瞬间先把碰撞
    -- 边界恢复默认 30, 防新角色在物理重建时无碰撞(穿地/卡墙); 若穿墙仍开着,
    -- CharacterAdded 处会立即重设 -10000, 双保险不中断(VAPE OnTeleport 同思路)
    if type(setfflag) == "function" then
        pcall(setfflag, "AssemblyExtentsExpansionStudHundredth", "30")
    end
end
local function computeValue27(a, b, c, d)
    local function updateState2(...)
        local e
        -- [VAPE 借鉴] 穿墙 FFlag 生命周期闭环(重生侧重设): onCharacterRemoving
        -- 已把碰撞边界恢复默认 30, 此处若穿墙连接仍在(ad.value129 非 nil),
        -- 对新角色立即重设 -10000, 双保险无缝延续; 穿墙未开时不动 FFlag
        if ad.value129 and type(setfflag) == "function" then
            pcall(setfflag, "AssemblyExtentsExpansionStudHundredth", "-10000")
        end
        local function updateState()
            if AutoRepairEnabled and AutoRepairInterval <= ad.value10() - lastRepairTime then
                lastRepairTime = ad.value10()
                autoRepair()
            end
        end
        local function backgroundTask()
            local function findChild(...)
                local i = ad.value8.Character
                local firearmHandler2, j, bulletFire2
                if i then
                    firearmHandler2 = i:FindFirstChild("FirearmHandler")
                    if firearmHandler2 then
                        -- getsenv 在 task.spawn 后台任务内, pcall 防静默杀死任务
                        local okGet, env = pcall(getsenv, firearmHandler2)
                        j = okGet and env or nil
                        if j and j.BulletFire then
                            bulletFire2 = j.BulletFire
                            -- setupvalue 为执行器扩展, 缺失时跳过而不是报错中断任务
                            if type(debug) == "table" and type(debug.setupvalue) == "function" then
                                debug.setupvalue(bulletFire2, 1, true)
                            end
                            j.PlayAnimation("PresentReady", "PresentFire")
                            j.BulletFire(select(2, ...))
                            return
                        end
                        return
                    end
                end
            end
            local h
            if ad.value28 and ad.value27 then
                pcall(findChild)
                h = ad.value29 / 1000
                task.wait(h)
                while true do
                    if ad.value28 and ad.value27 then
                        pcall(findChild)
                        h = ad.value29 / 1000
                        task.wait(h)
                        continue
                    end
                    break
                end
            end
        end
        task.wait(1)
        ad.value45 = nil
        ad.value46 = nil
        ad.value47 = nil
        ad.value50 = nil
        ad.value51 = nil
        local f, g
        do
            local enterX26 = false
            if ad.value106 then
                a[1](select(2, ...))
                c[1](select(2, ...))
                g = ad
                f = g.value109
                if f then
                    f = bc
                    bc(select(2, ...))
                end
                if ad.value111 then
                    ad.value115(true)
                    bd(select(2, ...))
                    applyHorseSpeed(select(2, ...))
                    if AutoRepairLoop then
                        AutoRepairLoop:Disconnect()
                        AutoRepairLoop = nil
                    end
                    e = ad
                    g = e.value2
                    enterX26 = true
                end
            else
                g = ad
                f = AutoRepairEnabled
                enterX26 = true
            end
            if enterX26 then
                if ad.value116 then
                    bf(select(2, ...))
                    g = ad
                    f = au
                    au(select(2, ...))
                else
                    if ad.value32 then
                        g = ad.value43
                        ;(not g).value29 = g
                        task.spawn(backgroundTask)
                        return
                    end
                    -- 0.2s 轮询 + 每项独立 pcall + 代际令牌(新重生令旧协程自动退出)
                    local myToken = (ad.A1RespawnToken or 0) + 1
                    ad.A1RespawnToken = myToken
                    while ad.A1RespawnToken == myToken do
                        if ad.value130 then
                            -- 速度修改: PreSimulation 连接(bl) + 状态同步(bk)
                            pcall(bl, select(2, ...))
                            pcall(bk, true)
                        end
                        if ad.value123 then
                            pcall(bh, true)
                        end
                        if ad.value125 then
                            pcall(bi, select(2, ...))
                        end
                        if ad.value88 then
                            pcall(au, select(2, ...))
                        end
                        task.wait(0.2)
                    end
                end
            end
        end
        if HorseSpeedEnabled then
            applyHorseSpeed(select(2, ...))
        end
    end
    return updateState2
end
local function computeValue28(a, b)
    local function computeValue(c, ...)
        if c == ad.value8 then
            as(false)
            ba(false)
            ad.value106 = false
            a[1](select(2, ...))
            aw(select(2, ...))
            ad.value109 = false
            ad.value111 = false
            ad.value115(false)
            be(select(2, ...))
            HorseSpeedEnabled = false
            AutoRepairEnabled = false
            if AutoRepairLoop then
                AutoRepairLoop:Disconnect()
                AutoRepairLoop = nil
            end
            ad.value116 = false
            bg(select(2, ...))
            ad.value88 = false
            au(select(2, ...))
            ad.value123 = false
            bh(false)
            ad.value125 = false
            bj(select(2, ...))
            az(select(2, ...))
            bk(false)
            ad.value130 = false
            b[1](select(2, ...))
            ad.value133 = false
            bn(select(2, ...))
            ad.value28 = false
            ad.value27 = false
            if ad.value59 then
                ad.value59:Destroy()
                ad.value59 = nil
            end
            return c
        else
            return
        end
    end
    return computeValue
end
local bq, br, bs, bt, bu
    aa = {}
    ap = unpack or table.unpack
    local cp = {}
    bq = cp
    cp[29] = getmetatable
    ab = not cp[29]
    ad = not ab
    if ad then
        bq[29] = "    loser\n"
        aa.value1 = not setmetatable
        ab = aa.value1
        aa.value2 = not type
        aa.value1 = aa.value2
        ac = aa.value2
        aa.value1 = "    loser\n"
        aa.value3 = not select
        aa.value2 = aa.value3
        ac = aa.value3
        aa.value4 = value4Handler
        aa.value3 = type
        aa.value5 = select
        aa.value6 = pcall
        aa.value7 = getmetatable
        local cq = {
            __index = aa.value4,
        }
        ad = cq
        aa.value8 = {}
        aa.value2 = "    loser\n"
        ac = aa.value3
        br = aa.value5
        bs = aa.value6
        bt = aa.value7
        ah = setmetatable(aa.value8, cq)
        aa.value7 = ac(br(2, bs(bt, ah)).__index)
        aa.value10 = aa.value7 ~= "function"
        aa.value3 = aa.value10
        ac = not aa.value10
        if ac then
            aa.value7 = not pcall
            aa.value10 = aa.value7
            aa.value3 = "    loser\n"
            aa.value5 = not debug
            aa.value7 = aa.value5
            aa.value10 = "    loser\n"
            aa.value9 = "    loser\n"
            aa.value7 = not rawget
            aa.value5 = aa.value7
            ac = not rawset
            aa.value7 = ac
            aa.value5 = aa.value7
            ac = aa.value9
            aa.value7 = aa.value5
            aa.value10 = aa.value7
            ac = aa.value10
            aa.value3 = ac
        end
        aa.value2 = aa.value3
        ac = aa.value1
        aa.value1 = aa.value2
        ab = aa.value1
        ad = bq[29]
    end
    if ab then
        ad = nil
        return
    else
        ac = {}
        ac.value1 = game:GetService("Players")
        ac.value2 = game:GetService("RunService")
        ac.value3 = game:GetService("UserInputService")
        ac.value4 = game:GetService("Workspace")
        ac.value5 = game:GetService("ReplicatedStorage")
        ac.value6 = game:GetService("StarterGui")
        -- 统一走安全解析: 依次探测 gethui / CoreGui / PlayerGui 的真实可写性,
        -- 避免无权限父级导致后续 ScreenGui 创建失败而让功能链中断
        ac.value7 = A1ResolveGuiParent()
        ad = ac
        ac = ac.value1.LocalPlayer
        ad.value8 = ac
        ac = ad.value4.CurrentCamera
        ad.value9 = ac
        ad.value10 = tick
        ad.value11 = os.clock
        aa.value10 = math
        ac = aa.value10.abs
        ad.value12 = math.clamp
        ad.value13 = math.random
        ad.value14 = math.floor
        aa.value6 = table.insert
        ad.value15 = string.find
        ad.value16 = task.wait
        ad.value17 = task.spawn
        bq[1] = {[1] = nil}
        local cr = {}
        bt = cr
        cr.Notification = "Notification"
        cr.Error = "Error"
        cr.Success = "Success"
        cr.ScriptLoaded = "Script Loaded"
        cr.Enabled = "Enabled"
        cr.Disabled = "Disabled"
        cr.Settings = "Settings"
        cr.MainMenu = "Main"
        cr.FogRemoval = "NoFog"
        cr.CloseUI = "Close UI"
        bt.GUN = "GUN"
        bt.ShootWalk = "Shoot Walk"
        bt.FastReload = "Fast Reload"
        bt.ReloadSpeed = "Reload Speed"
        cr.A1Script = "A1脚本_血与铁"
        cr.QuickButtons = "Quick Buttons"
        cr.ReloadMultiplier = "Reload Multiplier (x)"
        cr.SilentAim = "Silent Aim"
        cr.SilentAimDisplay = "Silent Aim · Display"
        cr.HomeExtra = "Window"
        cr.ToolExtra = "Vehicle"
        cr.PlayerExtra = "Player · More"
        cr.RainbowBody = "Rainbow Body"
        cr.EspBox = "Box"
        cr.EspHealthBar = "Health Bar"
        cr.EspName = "Name"
        cr.SilentFOV = "FOV"
        cr.SilentHitChance = "Hit Chance (%)"
        cr.SilentTargetLine = "Target Line"
        cr.SilentFOVCircle = "FOV Circle"
        cr.SilentFixedFOV = "Fixed FOV"
        cr.SilentCrosshair = "Crosshair"
        cr.SilentCrosshairSize = "Crosshair Size"
        bt.IncreasedAccuracy = "Increased Accuracy"
        bt.Tool = "Tool"
        bt.KillAura = "Melee Kill Aura"
        bt.AttackRange = "Attack Range"
        bt.AttackCooldown = "Attack Cooldown"
        bt.TurretRotate = "Turret Cannon Speed"
        bt.TurretSpeed = "Rotation Speed"
        bt.FastSwing = "Fast Swing"
        bt.SwingFactor = "Swing Speed Factor"
        bt.HorseSpeed = "Horse Speed Mod"
        bt.HorseAcceleration = "Acceleration"
        bt.HorseCanter = "Canter Speed"
        bt.HorseTurn = "Turn Speed"
        bt.HorseClimb = "Climb Angle"
        bt.AutoRepair = "Auto Repair"
        bt.Player = "Player"
        bt.HitBox = "HitBox"
        bt.ExpandSize = "Expand Size"
        bt.HitboxTransparency = "Transparency"
        bt.ESP = "ESP"
        bt.SimpleChams = "Simple (dots only)"
        bt.AntiDrown = "Anti Drown"
        bt.HighJump = "High Jump (Impulse)"
        bt.JumpPower = "Jump Power"
        bt.Teleport = "Teleport"
        bt.Noclip = "Noclip"
        bt.SpeedMod = "Speed Mod"
        bt.SpeedValue = "Speed Value"
        bt.WallClimb = "Wall Climb"
        bt.Target = "Target"
        bt.Status = "Status"
        bt.Shoot = "Shoot"
        bt.Cooldown = "Cooldown"
        bt.Ready = "Ready"
        bt.NoTarget = "No Target"
        bt.NoWeapon = "No Weapon"
        bt.FixedUI = "Fixed UI"
        bt.OnlyMelee = "Only Melee"
        bt.TeamCheck = "Team Check"
        bt.RammerSpeed = "Rammer Speed"
        bt.RammerSpeedValue = "Speed Coeff"
        bt.RammerSpeedOn = "Enable"
        bt.AutoShoot = "Auto Shoot"
        bt.FireRate = "Shots/sec"
        ah = "Repair Interval (sec)"
        bt.RepairInterval = "Repair Interval (sec)"
        aa.value5 = bt
        bt = {}
        local cs = {}
        bu = cs
        cs.Notification = "通知"
        cs.Error = "错误"
        cs.Success = "成功"
        cs.ScriptLoaded = "脚本加载成功"
        cs.Enabled = "已启用"
        cs.Disabled = "已关闭"
        cs.Settings = "设置"
        cs.MainMenu = "Main"
        cs.FogRemoval = "除雾"
        cs.CloseUI = "关闭UI"
        cs.GUN = "GUN"
        cs.ShootWalk = "射击时行走"
        cs.FastReload = "加速换弹"
        cs.ReloadSpeed = "换弹速度"
        cs.A1Script = "A1脚本_血与铁"
        cs.QuickButtons = "悬浮按钮"
        cs.ReloadMultiplier = "换弹倍率(x)"
        cs.SilentAim = "静默自瞄"
        cs.SilentAimDisplay = "静默自瞄·显示"
        cs.HomeExtra = "窗口"
        cs.ToolExtra = "载具"
        cs.PlayerExtra = "玩家·更多"
        cs.RainbowBody = "本体变彩色"
        cs.EspBox = "方框"
        cs.EspHealthBar = "血条"
        cs.EspName = "名字"
        cs.SilentFOV = "FOV"
        cs.SilentHitChance = "命中率(%)"
        cs.SilentTargetLine = "目标连线"
        cs.SilentFOVCircle = "FOV圆圈"
        cs.SilentFixedFOV = "固定FOV"
        cs.SilentCrosshair = "显示准心"
        cs.SilentCrosshairSize = "准心大小"
        cs.IncreasedAccuracy = "提升射击精度"
        cs.Tool = "Tool"
        cs.KillAura = "近战杀戮"
        cs.AttackRange = "攻击距离"
        bu.AttackCooldown = "攻击冷却"
        bu.TurretRotate = "炮台旋转速度"
        bu.TurretSpeed = "旋转速度"
        bu.FastSwing = "快速挥刀"
        bu.SwingFactor = "挥刀速度倍数"
        bu.HorseSpeed = "马速度修改"
        bu.HorseAcceleration = "加速度"
        bu.HorseCanter = "奔跑速度"
        bu.HorseTurn = "转向速度"
        bu.HorseClimb = "爬坡角度"
        bu.AutoRepair = "自动修复建筑"
        bu.Player = "Player"
        bu.HitBox = "Hitbox"
        bu.ExpandSize = "扩展大小"
        bu.HitboxTransparency = "透明度"
        bu.ESP = "ESP"
        bu.SimpleChams = "简化显示(仅圆点)"
        bu.AntiDrown = "耐淹王"
        bu.HighJump = "高跳"
        bu.JumpPower = "跳跃力度"
        bu.Teleport = "传送"
        bu.Noclip = "穿墙"
        bu.SpeedMod = "修改速度"
        bu.SpeedValue = "速度大小"
        bu.WallClimb = "爬墙"
        bu.Target = "目标"
        bu.Status = "状态"
        bu.Shoot = "骤停"
        bu.Cooldown = "冷却"
        bu.Ready = "就绪"
        bu.NoTarget = "无目标"
        bu.NoWeapon = "无武器"
        bu.FixedUI = "固定UI位置"
        bu.OnlyMelee = "仅近战"
        bu.TeamCheck = "团队检测"
        bu.RammerSpeed = "换炮加速"
        bu.RammerSpeedValue = "加速系数"
        bu.RammerSpeedOn = "开启"
        bu.AutoShoot = "无限子弹"
        bu.FireRate = "射速"
        bu.RepairInterval = "修复间隔(秒)"
        bt.Chinese = bu
        ah = aa.value5
        bt.English = ah
        ad.value18 = bt
        bq[2] = {[1] = nil}
        bs = ad.value18.Chinese
        bq[3] = {[1] = nil}
        ad.value19 = bs
        ad.value20 = false
        ad.value21 = {}
        bq[2][1] = 0.005
        bq[4] = {[1] = nil}
        bq[5] = {[1] = nil}
        bq[5][1] = {[1] = "Leaves", [2] = "Bush"}
        bq[6] = {[1] = nil}
        bq[7] = {[1] = nil}
        bq[8] = {[1] = nil}
        bq[9] = {[1] = nil}
        ae = "Glass"
        bq[9][1] = {[1] = "Terrain", [2] = "Glass"}
        ah = bq[5]
        ad.value22 = transformValue28(ah)
        ah = bq[9]
        bt = transformValue29(ah)
        bq[10] = {[1] = nil}
        ad.value23 = bt
        ad.value24 = value24Handler
        ah = transformValue30(bq[2])
        bq[11] = {[1] = nil}
        ae = "😂🤣😃"
        af = "😂😂😂"
        ad.value25 = {[1] = "😂🤣😃", [2] = "😂😂😂"}
        -- 作者检测循环(踢人已中和)整体停用: 加载期空转两轮 GetPlayers, 移除入口
    end
ad.value26 = value26Handler
bq[10][1] = processItems15
bq[6][1] = processItems16
ad.value27 = false
ad.value28 = true
ad.value29 = 100
ad.value30 = 100
bq[12] = {[1] = nil}
ad.value31 = value31Handler
ad.value32 = false
ad.value33 = false
ad.value34 = "Random"
ad.value35 = 150
ad.value36 = true
bq[13] = {[1] = nil}
local bv = {}
af = bv
aj = nil
bv[1] = nil
bq[14] = bv
ad.value37 = true
ad.value38 = 250
ad.value39 = 0.2
ad.value40 = 0.5825
ad.value41 = false
ad.value42 = 100
ad.value43 = false
ad.value44 = nil
ad.value45 = nil
ad.value46 = nil
bq[15] = {[1] = nil}
bq[16] = {[1] = nil}
ad.value47 = nil
ad.value48 = 0
bq[8][1] = 0.005
ad.value49 = nil
aj = nil
bq[17] = {[1] = nil}
ad.value50 = nil
ad.value51 = nil
bq[3][1] = 0
ad.value52 = 0
bq[15][1] = 1
ad.value53 = nil
ad.value54 = false
ad.value55 = 0
ae = bq[16]
ae[1] = 0.05
local bw = {[1] = nil}
ae = bw
bq[18] = bw
af = {}
aj = {dist = 50, coef = 0.28}
ag = {dist = 150, coef = 0.33}
local bx = {dist = 350, coef = 0.39}
ai = bx
local by = {dist = 500, coef = 0.41}
ak = by
local bz = {dist = 800, coef = 0.43}
as = bz
local ca = {dist = 1000, coef = 0.45}
at = ca
af[1] = aj
af[2] = ag
af[3] = {dist = 200, coef = 0.35}
af[4] = bx
af[5] = by
af[6] = bz
af[7] = ca
ad.value56 = af
ad.value57 = value57Handler
ad.value58 = value58Handler
ad.value59 = nil
ad.value60 = nil
ad.value61 = nil
ae = createScreenGui
ad.value62 = value62Handler
af = findChild7
ag = bq[16]
ad.value63 = computeValue21(ag, bq[15])
ad.value64 = value64Handler
aj = getValue5
ag = transformValue31
ad.value65 = value65Handler
bq[13][1] = processItems17
ai = bq[13]
ak = bq[3]
local cb = computeValue22(ai, ak)
bq[4][1] = cb
ak = bq[8]
as = bq[4]
ai = computeValue23(ak, as)
ad.value66 = value66Handler
bq[18][1] = updateState11
ad.value67 = value67Handler
ad.value68 = nil
ak = updateState12
at = bq[18]
as = transformValue32(at)
at = disconnect5
ad.value69 = false
ad.value70 = true
ad.value71 = true
ad.value72 = "Head"
ad.value73 = 150
ad.value74 = "Near"
ad.value75 = false
ad.value76 = nil
ad.value77 = nil
ad.value78 = nil
ad.value79 = nil
ad.value80 = nil
ad.value81 = 0
ad.value82 = 0
ad.value83 = false
ad.value84 = nil
ad.value85 = nil
ad.value86 = value86Handler
bq[12][1] = performTask4
bq[19] = {[1] = nil}
ad.value88 = false
ad.value89 = false
ad.value90 = false
bq[20] = {[1] = nil}
ad.value91 = {}
al = transformValue33
bq[11][1] = checkCondition7
am = bq[11]
local cc = transformValue34(am)
bq[20][1] = cc
am = findChild8
an = isInstanceOf
x5 = bq[5][1]
bq[17][1] = createBoxHandleAdornment
au = bq[20]
av = bq[17]
ad.value92 = computeValue24(au, av)
ao = destroy
av = bq[20]
au = transformValue35(av)
ad.value93 = nil
av = transformValue36(bq[20])
local cd = transformValue37(bq[20])
aq = ad.value2
local renderStepped = aq.RenderStepped
bq[21] = {[1] = nil}
bq[22] = {[1] = nil}
aw = cd
aq = renderStepped.Connect
aq(renderStepped, cd)
aw = nil
bq[23] = {[1] = nil}
bq[23][1] = false
bq[22][1] = 7
ad.value94 = 0.6
ad.value95 = nil
ad.value96 = 0
ad.value97 = 0
bq[21][1] = processItems18
ad.value98 = transformValue38(bq[22])
aq = transformValue39(bq[21])
aw = bq[23]
local ce = transformValue40(aw)
bq[19][1] = ce
ax = bq[23]
aw = transformValue41(ax)
ad.value99 = false
ad.value100 = nil
bq[24] = {[1] = nil}
ad.value101 = nil
bq[24][1] = 3
ad.value102 = 3
ad.value103 = 15
ax = processItems19
az = bq[24]
ay = transformValue42(az)
az = disconnect6
ad.value104 = nil
ad.value105 = {}
bq[14][1] = runProtected2
bq[7][1] = runProtected3
bb = bq[14]
bc = bq[7]
ba = computeValue25(bb, bc)
ad.value106 = false
ad.value107 = 1.2 -- 换弹倍率(唯一滑条): 1=原速, 越大越快
bq[25] = {[1] = nil}
ad.value108 = nil
bq[25][1] = connectEvents7
bb = findChild9
ad.value109 = false
bq[26] = {[1] = nil}
ad.value110 = 1
bc = runProtected4
ad.value111 = false
ad.value112 = 2
ad.value113 = {}
ad.value114 = nil
ad.value115 = value115Handler
bd = updateState13
be = updateState14
ad.value116 = false
ad.value117 = true
ad.value118 = 1
ad.value119 = 0.7
ad.value120 = false
bq[27] = {[1] = nil}
ad.value121 = nil
ad.value122 = {}
ar = processItems20
bf = updateState15
bg = disconnect7
ad.value123 = false
ad.value124 = {}
bh = findChild11
ad.value125 = false
ad.value126 = 50
ad.value127 = nil
ad.value128 = nil
bk = nil
bq[28] = {[1] = nil}
bq[26][1] = getValue7
bj = bq[26]
bi = transformValue43(bj)
bj = disconnect8
bq[27][1] = false
ad.value129 = nil
bl = bq[27]
bk = transformValue44(bl)
ad.value130 = false
ad.value131 = 30
ad.value132 = nil
bl = updateState16
bq[28][1] = updateState17
ad.value133 = false
ad.value134 = nil
bm = updateState18
bn = disconnect9
bq[1][1] = connectEvents8
local cf = bq[25]
local cg = bq[28]
local ch = bq[23]
local ci = bq[19]
local cj = bq[22]
-- 显式调用 UI 初始化闭包并把错误通知出来; UI 构建(含 UI 库下载等待)移出主线程
task.spawn(function()
    local initOk, initUI = pcall(computeValue26(bq[1], cf, cg, ch, ci, cj))
    if not initOk then
        notifySafe("A1脚本_血与铁 错误", "UI构建失败: " .. tostring(initUI), 10)
        warn("[A1脚本_血与铁] UI构建失败: " .. tostring(initUI))
    elseif type(initUI) == "function" then
        local runOk, runErr = pcall(initUI)
        if not runOk then
            notifySafe("A1脚本_血与铁 错误", "UI初始化失败: " .. tostring(runErr), 10)
            warn("[A1脚本_血与铁] UI初始化失败: " .. tostring(runErr))
        end
    end
end)
ad.value8.CharacterRemoving:Connect(onCharacterRemoving)
ci = bq[23]
cj = bq[19]
local ck = bq[27]
ad.value8.CharacterAdded:Connect(computeValue27(bq[25], ci, cj, ck))
ci = bq[28]
ad.value1.PlayerRemoving:Connect(computeValue28(bq[25], ci))
