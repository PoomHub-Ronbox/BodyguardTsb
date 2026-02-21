-- [[ Bodyguard Ultimate v21 | Hybrid Smooth + Heartbeat Stop Fix ]] --

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

-- ===== Config =====
local SIDE_OFFSET = 2
local BACK_OFFSET = -3.5
local HEIGHT_OFFSET = Vector3.new(0, 2.5, 0) -- ปรับสูงขึ้นนิดหน่อยให้ดูเท่
local TP_RADIUS = 18
local HOVER_AMPLITUDE = 0.7 -- ระยะลอยขึ้นลง
local HOVER_SPEED = 3 -- ความเร็วการกระเพื่อม
local TWEEN_SPEED = 0.15 -- ความสมูทของการเคลื่อนที่

-- ===== Variables =====
local follow = true
local summoned = false
local protecting = false
local dashing = false
local intruderTP = nil
local telekinesisActive = false
local telePoint = nil

-- ตัวแปรควบคุม Loop (ป้องกันสคริปต์ซ้อน)
if _G.BGConnection then _G.BGConnection:Disconnect() end

-- ===== Functions =====
local function getHRP(char) return char and char:FindFirstChild("HumanoidRootPart") end
local function getHumanoid(char) return char and char:FindFirstChildWhichIsA("Humanoid") end

local function smoothMove(targetCFrame)
    local myHRP = getHRP(LocalPlayer.Character)
    if not myHRP or intruderTP then return end -- ถ้ามีศัตรูให้วาร์ปทันที ไม่ต้อง Tween
    local tweenInfo = TweenInfo.new(TWEEN_SPEED, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    TweenService:Create(myHRP, tweenInfo, {CFrame = targetCFrame}):Play()
end

local function equipTool(slot)
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not backpack then return end
    local tools = backpack:GetChildren()
    local tool = tools[tonumber(slot)]
    if tool then
        local humanoid = getHumanoid(LocalPlayer.Character)
        if humanoid then humanoid:EquipTool(tool) end
    end
end

local function resetState()
    local myHRP = getHRP(LocalPlayer.Character)
    if myHRP then myHRP.CFrame = CFrame.new(myHRP.Position) end
    dashing = false
    protecting = false
    intruderTP = nil
end

local function listenToTarget(plr)
    local humanoid = getHumanoid(plr.Character)
    if not humanoid then return end
    local lastHealth = humanoid.Health

    humanoid.HealthChanged:Connect(function(newHealth)
        if follow and summoned then
            protecting = newHealth < lastHealth
            if newHealth <= 20 then
                local targetHRP = getHRP(plr.Character)
                if targetHRP then
                    local bv = Instance.new("BodyVelocity")
                    bv.MaxForce = Vector3.new(1e5,1e5,1e5)
                    bv.Velocity = Vector3.new(0,200,0)
                    bv.Parent = targetHRP
                    game:GetService("Debris"):AddItem(bv,0.3)
                end
            end
        else
            protecting = false
        end
        lastHealth = newHealth
    end)

    plr.Chatted:Connect(function(msg)
        if not follow or not getgenv().BodyguardEnabled then return end
        msg = msg:lower():gsub("%s+","")
        if msg == "summon" then
            summoned = true
        elseif msg == "unsummon" or msg == "invis" then
            summoned = false
            resetState()
        elseif msg == "g" then
            game:GetService("VirtualInputManager"):SendKeyEvent(true, Enum.KeyCode.G, false, game)
        elseif msg == "1" or msg == "2" or msg == "3" or msg == "4" then
            local slot = tonumber(msg)
            equipTool(slot)
            dashing = true
            local myHRP = getHRP(LocalPlayer.Character)
            local targetHRP = getHRP(plr.Character)
            if myHRP and targetHRP then
                local lookVec = targetHRP.CFrame.LookVector
                local forwardPos = targetHRP.Position + lookVec * 4
                myHRP.CFrame = CFrame.new(forwardPos, forwardPos + lookVec)
                task.wait(1.5) -- ลดเวลาลงเล็กน้อยเพื่อให้ต่อเนื่อง
                dashing = false
            end
        end
    end)
end

-- ===== Target Setup =====
local targetName = getgenv().TargetName
local selectedPlayer = Players:FindFirstChild(targetName)
if selectedPlayer then listenToTarget(selectedPlayer) end

-- ===== Heartbeat (Main Loop) =====
_G.BGConnection = RunService.Heartbeat:Connect(function()
    -- เช็คสัญญาณปิดจากภายนอก
    if getgenv().BodyguardEnabled == false then
        _G.BGConnection:Disconnect()
        print("🛑 Bodyguard Heartbeat Stopped.")
        return
    end

    local myHRP = getHRP(LocalPlayer.Character)
    if not myHRP or not follow or not selectedPlayer then return end
    local targetHRP = getHRP(selectedPlayer.Character)
    if not targetHRP then return end

    if not summoned then
        myHRP.CFrame = targetHRP.CFrame * CFrame.new(0, 500, 0)
        return
    end

    -- ตรวจจับ Intruder (ศัตรูเข้าใกล้)
    intruderTP = nil
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr ~= selectedPlayer and plr.Character then
            local otherHRP = getHRP(plr.Character)
            if otherHRP then
                local dist = (otherHRP.Position - targetHRP.Position).Magnitude
                if dist <= TP_RADIUS then
                    intruderTP = otherHRP
                    break
                end
            end
        end
    end

    -- การเคลื่อนที่
    if intruderTP then
        -- ถ้ามีศัตรู: วาร์ปไปหาทันทีและสับของ (โหมดเดิม)
        myHRP.CFrame = CFrame.new(intruderTP.Position + Vector3.new(0,2,0), intruderTP.Position)
        for i=1,4 do equipTool(i) end
    elseif not dashing and not protecting then
        -- ถ้าไม่มีศัตรู: ลอยข้างแบบ Smooth + Hover (โหมดใหม่)
        local hoverY = math.sin(tick() * HOVER_SPEED) * HOVER_AMPLITUDE
        local leftVec = -targetHRP.CFrame.RightVector
        local backVec = targetHRP.CFrame.LookVector * BACK_OFFSET
        local destPos = targetHRP.Position + (leftVec * SIDE_OFFSET) + backVec + HEIGHT_OFFSET + Vector3.new(0, hoverY, 0)
        
        smoothMove(CFrame.new(destPos, destPos + targetHRP.CFrame.LookVector))
    end
end)

print("✅ Bodyguard Ultimate v21 Loaded (Hybrid Smooth Mode)")
