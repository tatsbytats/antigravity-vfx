--!strict
-- ReplicatedStorage/Modules/VFXRunner
-- Generic attribute-driven VFX runner honoring EmitCount, EmitDelay, and EmitDuration.

local Debris = game:GetService("Debris")

local VFXRunner = {}

function VFXRunner.GetContainer(): Folder
	local folder = workspace:FindFirstChild("VFX")
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = "VFX"
	created.Parent = workspace
	return created
end

function VFXRunner.PlayAt(template: Instance, targetCFrame: CFrame): (Instance, number)
	local clone = template:Clone()

	for _, desc in clone:GetDescendants() do
		if desc:IsA("ParticleEmitter") then
			desc.Enabled = false
		end
	end

	if clone:IsA("BasePart") then
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanQuery = false
		clone.CanTouch = false
		clone.Transparency = 1
		clone.CFrame = targetCFrame
		clone.Parent = VFXRunner.GetContainer()
	elseif clone:IsA("Attachment") then
		local anchor = Instance.new("Part")
		anchor.Name = template.Name .. "_Anchor"
		anchor.Size = Vector3.one
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.CFrame = targetCFrame
		clone.Parent = anchor
		anchor.Parent = VFXRunner.GetContainer()
		clone = anchor
	end

	local maxCleanupTime = 0.5
	for _, desc in clone:GetDescendants() do
		if desc:IsA("ParticleEmitter") then
			local emitCount = (desc:GetAttribute("EmitCount") :: number?) or 0
			local emitDelay = (desc:GetAttribute("EmitDelay") :: number?) or 0
			local emitDuration = (desc:GetAttribute("EmitDuration") :: number?) or 0
			local emitterEnd = emitDelay + emitDuration + desc.Lifetime.Max
			if emitterEnd > maxCleanupTime then
				maxCleanupTime = emitterEnd
			end

			local function trigger()
				if not desc.Parent then return end
				if emitDuration > 0 then
					desc.Enabled = true
					task.delay(emitDuration, function()
						if desc.Parent then desc.Enabled = false end
					end)
				elseif emitCount > 0 then
					desc:Emit(emitCount)
				else
					desc:Emit(math.max(1, math.round(desc.Rate * 0.25)))
				end
			end

			if emitDelay > 0 then
				task.delay(emitDelay, trigger)
			else
				trigger()
			end
		elseif desc:IsA("Sound") then
			desc:Play()
			if desc.TimeLength > maxCleanupTime then
				maxCleanupTime = desc.TimeLength
			end
		end
	end

	Debris:AddItem(clone, maxCleanupTime + 0.3)
	return clone, maxCleanupTime + 0.3
end

function VFXRunner.StopAndCleanup(effectRoot: Instance)
	local maxLifetime = 0
	for _, desc in effectRoot:GetDescendants() do
		if desc:IsA("ParticleEmitter") then
			desc.Enabled = false
			if desc.Lifetime.Max > maxLifetime then maxLifetime = desc.Lifetime.Max end
		elseif desc:IsA("Beam") then
			desc.Enabled = false
		elseif desc:IsA("Trail") then
			desc.Enabled = false
			if desc.Lifetime > maxLifetime then maxLifetime = desc.Lifetime end
		end
	end
	Debris:AddItem(effectRoot, maxLifetime + 0.25)
end

return VFXRunner
