
-- RagdollPhysics v2
-- Ragdoll Downhill Simulator
-- Articulacoes fisicas com colisao controlada

local RagdollPhysics = {}

local BODY_FRICTION = 0.05
local BODY_ELASTICITY = 0

local SOCKET_ANGLE = 55
local TWIST_ANGLE = 40

local function createConstraint(motor, character)
    local part0 = motor.Part0
    local part1 = motor.Part1

    if not part0 or not part1 then
        return nil
    end

    local attachment0 = Instance.new("Attachment")
    attachment0.Name = "RagdollAttachment0"
    attachment0.CFrame = motor.C0
    attachment0.Parent = part0

    local attachment1 = Instance.new("Attachment")
    attachment1.Name = "RagdollAttachment1"
    attachment1.CFrame = motor.C1
    attachment1.Parent = part1

    local socket = Instance.new("BallSocketConstraint")
    socket.Name = "RagdollSocket"
    socket.Attachment0 = attachment0
    socket.Attachment1 = attachment1

    socket.LimitsEnabled = true
    socket.UpperAngle = SOCKET_ANGLE

    socket.TwistLimitsEnabled = true
    socket.TwistLowerAngle = -TWIST_ANGLE
    socket.TwistUpperAngle = TWIST_ANGLE

    socket.MaxFrictionTorque = 0
    socket.Enabled = false
    socket.Parent = part0

    -- Evita que partes ligadas pela mesma articulacao
    -- colidam uma com a outra.
    local noCollision = Instance.new("NoCollisionConstraint")
    noCollision.Name = "RagdollNoCollision"
    noCollision.Part0 = part0
    noCollision.Part1 = part1
    noCollision.Enabled = false
    noCollision.Parent = character

    return {
        attachment0,
        attachment1,
        socket,
        noCollision
    }
end

function RagdollPhysics.Setup(character)
    local humanoid = character:WaitForChild("Humanoid")
    local root = character:WaitForChild("HumanoidRootPart")

    humanoid.BreakJointsOnDeath = false
    humanoid.RequiresNeck = false

    local motors = {}
    local sockets = {}
    local noCollisions = {}

    local originalProperties = {}

    -- Guarda propriedades originais das partes
    for _, descendant in character:GetDescendants() do
        if descendant:IsA("BasePart") then
            originalProperties[descendant] = {
                CanCollide = descendant.CanCollide,
                PhysicalProperties =
                    descendant.CustomPhysicalProperties
            }
        end
    end

    -- Cria articulacoes fisicas
    for _, descendant in character:GetDescendants() do
        if descendant:IsA("Motor6D")
            and descendant.Name ~= "Root"
            and descendant.Name ~= "RootJoint" then

            table.insert(motors, descendant)

            local objects = createConstraint(
                descendant,
                character
            )

            if objects then
                for _, object in objects do
                    if object:IsA("BallSocketConstraint") then
                        table.insert(sockets, object)

                    elseif object:IsA("NoCollisionConstraint") then
                        table.insert(noCollisions, object)
                    end
                end
            end
        end
    end

    local active = false

    local function setBodyPhysics(enabled)
        for part, properties in originalProperties do
            if not part.Parent then
                continue
            end

            if enabled then
                -- Root nao deve colidir com a pista.
                if part == root then
                    part.CanCollide = false
                else
                    -- Mantem o corpo reagindo ao terreno.
                    part.CanCollide = true
                end

                part.CustomPhysicalProperties =
                    PhysicalProperties.new(
                        0.7,
                        BODY_FRICTION,
                        BODY_ELASTICITY,
                        100,
                        100
                    )
            else
                part.CanCollide = properties.CanCollide
                part.CustomPhysicalProperties =
                    properties.PhysicalProperties
            end
        end
    end

    local function setActive(enabled)
        if active == enabled then
            return
        end

        active = enabled

        if enabled then
            -- Prepara as juntas antes de soltar os motores.
            for _, constraint in noCollisions do
                constraint.Enabled = true
            end

            for _, socket in sockets do
                socket.Enabled = true
            end

            for _, motor in motors do
                motor.Enabled = false
            end

            setBodyPhysics(true)

            humanoid.PlatformStand = true
            humanoid:ChangeState(
                Enum.HumanoidStateType.Physics
            )
        else
            -- Reativa o esqueleto antes de remover
            -- as restricoes fisicas.
            for _, motor in motors do
                motor.Enabled = true
            end

            for _, socket in sockets do
                socket.Enabled = false
            end

            for _, constraint in noCollisions do
                constraint.Enabled = false
            end

            setBodyPhysics(false)

            humanoid.PlatformStand = false
            humanoid:ChangeState(
                Enum.HumanoidStateType.GettingUp
            )
        end
    end

    return {
        SetActive = setActive,

        IsActive = function()
            return active
        end,
    }
end

return RagdollPhysics
