-- [[ Bodyguard Ultimate v21 | Tween R6 Smooth Edition ]] --

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

-- ===== Config =====
local SIDE_OFFSET = 2.5
local BACK_OFFSET = -4
local HEIGHT_OFFSET = 2.5 -- ความสูงพื้นฐาน
local HOVER_AMPLITUDE = 0.8 -- ความสูงของการลอยขึ้นลง (Sine Wave)
local HOVER_SPEED = 3 -- ความเร็วในการลอย
local TWEEN_SPEED = 0.15 -- ความเร็วในการตาม (ยิ่งน้อยยิ่งเร็ว)

-- ===== Variables =====
local follow = true
local summoned = false
local targetName = getgenv().TargetName or ""
local selectedPlayer = Players:FindFirstChild(targetName)

-- ===== Functions =====
local function getHRP(char) return char and char:FindFirstChild("HumanoidRootPart") end
local function getHumanoid(char) return char and char:FindFirstChildWhichIsA("Humanoid") end

local function smoothMove(targetCFrame)
    local myHRP = getHRP(LocalPlayer.Character)
    if not myHRP then return end
    
    local tweenInfo = TweenInfo.new(TWEEN_SPEED, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
    TweenService:Create(myHRP, tweenInfo, {CFrame = targetCFrame}):Play()
end

-- ระบบ Equip Tool (คงเดิมจากต้นฉบับ)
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

-- ===== Main Loop =====
RunService.Heartbeat:Connect(function()
    local myHRP = getHRP(LocalPlayer.Character)
    if not myHRP or not follow or not selectedPlayer then return end
    
    local targetHRP = getHRP(selectedPlayer.Character)
    if not targetHRP then return end

    if not summoned then
        -- ถ้ายังไม่เรียก ให้ลอยรอสูงๆ (แบบนิ่งๆ)
        myHRP.CFrame = targetHRP.CFrame * CFrame.new(0, 500, 0)
        return
    end

    -- [[ คำนวณตำแหน่ง Hover แบบเท่ๆ ]]
    -- ใช้ Sine Wave สร้างการเคลื่อนไหวขึ้นลง
    local hoverY = math.sin(tick() * HOVER_SPEED) * HOVER_AMPLITUDE
    
    -- คำนวณ Offset (ซ้าย + หลัง)
    local relativeOffset = Vector3.new(-SIDE_OFFSET, HEIGHT_OFFSET + hoverY, BACK_OFFSET)
    
    -- สร้างเป้าหมาย CFrame (ตำแหน่งข้างหลัง + หันหน้าไปทางเดียวกับเป้าหมาย)
    local targetPos = targetHRP.CFrame * CFrame.new(relativeOffset)
    local finalCFrame = CFrame.new(targetPos.Position, targetPos.Position + targetHRP.CFrame.LookVector)

    -- ใช้ TweenService ในการขยับเพื่อให้ดู Smooth R6
    smoothMove(finalCFrame)

    -- ระบบ Auto Protect (ตรวจสอบคนใกล้)
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr ~= selectedPlayer and plr.Character then
            local otherHRP = getHRP(plr.Character)
            if otherHRP then
                local dist = (otherHRP.Position - targetHRP.Position).Magnitude
                if dist < 15 then -- ระยะตรวจจับศัตรู
                    -- วาร์ปไปหาศัตรูแบบรวดเร็ว
                    myHRP.CFrame = otherHRP.CFrame * CFrame.new(0, 2, 2)
                    equipTool(1) -- เลือกอาวุธช่อง 1 อัตโนมัติ
                end
            end
        end
    end
end)

-- รับคำสั่ง Chatted
if selectedPlayer then
    selectedPlayer.Chatted:Connect(function(msg)
        msg = msg:lower()
        if msg == "summon" then
            summoned = true
            print("🛡️ Bodyguard: พร้อมคุ้มกัน!")
        elseif msg == "unsummon" then
            summoned = false
        elseif msg == "1" or msg == "2" or msg == "3" or msg == "4" then
            equipTool(msg)
        end
    end)
end

print("✅ Bodyguard R6 Smooth-Hover Loaded!")
