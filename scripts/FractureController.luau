--!strict
-- ReplicatedStorage/VFX/FractureVFX/VFXController (V2 — Refined & Zero-Alloc Optimized)
-- Signature reality-breaking VFX: Spatial Fragments, Flickering Reality Lines,
-- Suspended Time contrast, Spatial Distortion Illusion (layered translucent geometry
-- + ghost parallax duplicates), Stepped Displacement, and Smooth Reconstruction.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FractureController = {}

type MotionClass = "FROZEN_DRIFT" | "INDEPENDENT_SPIN" | "PHASE_SHIFT"

type FragmentState = {
	part: BasePart,
	node: Attachment,
	ghost: BasePart?,
	ghostOffset: Vector3,
	baseSize: Vector3,
	baseTransp: number,
	homeOffset: Vector3,
	homeRot: CFrame,
	stagger: number,
	motionClass: MotionClass,
	rotAxis: Vector3,
	rotSpeed: number,
	driftVec: Vector3,
	shiftOffset: Vector3,
	shiftRot: CFrame,
	shiftStart: number,
	shiftDur: number,
	currentPos: Vector3,
	currentRot: CFrame,
}

type LineState = {
	beam: Beam,
	idxA: number,
	idxB: number,
	nextSwitch: number,
	flickerPhase: number,
	flickerSpeed: number,
	baseWidth: number,
	baseAlpha: number,
}

type PlaneState = {
	part: BasePart,
	homeRot: CFrame,
	rotAxis: Vector3,
	rotSpeed: number,
	baseSize: Vector3,
	baseTransp: number,
	phaseOffset: number,
}

type RingState = {
	anchor: Part,
	attA: Attachment,
	attB: Attachment,
	beams: { Beam },
	tilt: CFrame,
	spinSpeed: number,
	targetRadius: number,
	stagger: number,
}

type PooledRig = {
	root: Folder,
	fragments: { FragmentState },
	lines: { LineState },
	planes: { PlaneState },
	rings: { RingState },
	particleAnchor: Part,
	lightAnchor: Part,
	light: PointLight,
	inUse: boolean,
}

local FRAGMENT_COUNT = 38
local LINE_COUNT = 18
local PLANE_COUNT = 3
local RING_COUNT = 2
local TOTAL_DURATION = 5.45

local WHITE_IRID = Color3.fromRGB(245, 250, 255)
local CYAN_ELEC = Color3.fromRGB(56, 235, 255)
local ULTRAVIOLET = Color3.fromRGB(118, 48, 255)
local CHROME_TINT = Color3.fromRGB(218, 232, 248)
local OBSIDIAN = Color3.fromRGB(10, 10, 16)

-- Pre-cached NumberSequences (10 transparency levels) for zero per-frame Beam allocations
local ALPHA_SEQUENCES: { NumberSequence } = {}
for step = 1, 10 do
	local a = 0.08 + ((step - 1) / 9) * 0.88
	ALPHA_SEQUENCES[step] = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, a),
		NumberSequenceKeypoint.new(0.88, a),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local rigPool: { PooledRig } = {}
local activeRun: { conn: RBXScriptConnection?, rig: PooledRig?, elapsed: number, phase: string, snapEmitted: boolean } = {
	conn = nil,
	rig = nil,
	elapsed = 0,
	phase = "IDLE",
	snapEmitted = false,
}

local function easeOutQuint(t: number): number
	return 1 - math.pow(1 - math.clamp(t, 0, 1), 5)
end

local function easeInOutQuart(t: number): number
	t = math.clamp(t, 0, 1)
	if t < 0.5 then
		return 8 * t * t * t * t
	end
	return 1 - math.pow(-2 * t + 2, 4) / 2
end

local function easeInOutExpo(t: number): number
	t = math.clamp(t, 0, 1)
	if t == 0 or t == 1 then return t end
	if t < 0.5 then
		return math.pow(2, 20 * t - 10) / 2
	end
	return (2 - math.pow(2, -20 * t + 10)) / 2
end

local function getVfxWorkspaceFolder(): Folder
	local folder = workspace:FindFirstChild("VFX")
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = "VFX"
	created.Parent = workspace
	return created
end

local function createRig(): PooledRig
	local vfxFolder = ReplicatedStorage:WaitForChild("VFX"):WaitForChild("FractureVFX")
	local fragTemplates = vfxFolder:WaitForChild("FragmentContainer"):GetChildren()
	local beamTemplate = vfxFolder:WaitForChild("RealityLines"):WaitForChild("FractureBeamTemplate") :: Beam
	local spatialGeo = vfxFolder:WaitForChild("SpatialGeometry")
	local planeTemplate = spatialGeo:WaitForChild("DistortionPlaneTemplate") :: BasePart
	local ringTemplate = spatialGeo:WaitForChild("SpatialRingTemplate") :: Part
	local particleTemplate = vfxFolder:WaitForChild("ParticleLayers"):WaitForChild("FractureParticles") :: Part

	local root = Instance.new("Folder")
	root.Name = "FractureVFX_Instance"

	local rng = Random.new()
	local fragments: { FragmentState } = {}

	for i = 1, FRAGMENT_COUNT do
		local tmpl = fragTemplates[((i - 1) % #fragTemplates) + 1] :: BasePart
		local part = tmpl:Clone()
		part.Name = string.format("Frag_%02d", i)
		part.Transparency = 1

		local scaleX = rng:NextNumber(0.55, 1.35)
		local scaleY = rng:NextNumber(0.50, 1.95)
		local scaleZ = rng:NextNumber(0.50, 1.90)
		local baseSize = Vector3.new(
			math.max(0.08, part.Size.X * scaleX),
			part.Size.Y * scaleY,
			part.Size.Z * scaleZ
		)
		part.Size = baseSize

		if tmpl.Name == "ShardObsidian_Void" then
			part.Color = OBSIDIAN
			part.Reflectance = 0.2
		elseif tmpl.Name == "ShardPrism_Chrome" then
			part.Color = CHROME_TINT
			part.Reflectance = 0.92
		else
			local roll = rng:NextNumber()
			if roll < 0.30 then
				part.Color = WHITE_IRID
			elseif roll < 0.62 then
				part.Color = CYAN_ELEC
			elseif roll < 0.86 then
				part.Color = ULTRAVIOLET
			else
				part.Color = CHROME_TINT
			end
		end

		local node = part:FindFirstChild("Node") :: Attachment
		part.Parent = root

		-- Translucent ghost duplicates on 8 hero shards for spatial parallax illusion
		local ghost: BasePart? = nil
		local ghostOffset = Vector3.zero
		if i % 5 == 0 then
			local g = part:Clone()
			g.Name = part.Name .. "_Ghost"
			g.Material = Enum.Material.ForceField
			g.Color = if (i % 10 == 0) then CYAN_ELEC else ULTRAVIOLET
			g.Size = baseSize * 1.14
			g.Transparency = 1
			g.LocalTransparencyModifier = 0.25
			local gNode = g:FindFirstChild("Node")
			if gNode then gNode:Destroy() end
			g.Parent = root
			ghost = g
			ghostOffset = Vector3.new(
				rng:NextNumber(-0.6, 0.6),
				rng:NextNumber(-0.45, 0.45),
				rng:NextNumber(-0.6, 0.6)
			)
		end

		local motionClass: MotionClass
		if i % 3 == 0 then
			motionClass = "FROZEN_DRIFT"
		elseif i % 4 == 1 then
			motionClass = "PHASE_SHIFT"
		else
			motionClass = "INDEPENDENT_SPIN"
		end

		table.insert(fragments, {
			part = part,
			node = node,
			ghost = ghost,
			ghostOffset = ghostOffset,
			baseSize = baseSize,
			baseTransp = tmpl.Transparency,
			homeOffset = Vector3.zero,
			homeRot = CFrame.identity,
			stagger = 0,
			motionClass = motionClass,
			rotAxis = Vector3.yAxis,
			rotSpeed = 0,
			driftVec = Vector3.zero,
			shiftOffset = Vector3.zero,
			shiftRot = CFrame.identity,
			shiftStart = 2.45,
			shiftDur = 0.4,
			currentPos = Vector3.zero,
			currentRot = CFrame.identity,
		})
	end

	local lines: { LineState } = {}
	for i = 1, LINE_COUNT do
		local beam = beamTemplate:Clone()
		beam.Name = string.format("RealityLine_%02d", i)
		beam.Enabled = false
		beam.Parent = root
		table.insert(lines, {
			beam = beam,
			idxA = 1,
			idxB = 2,
			nextSwitch = 0,
			flickerPhase = rng:NextNumber(0, math.pi * 2),
			flickerSpeed = rng:NextNumber(8, 22),
			baseWidth = rng:NextNumber(0.035, 0.11),
			baseAlpha = rng:NextNumber(0.12, 0.45),
		})
	end

	local planes: { PlaneState } = {}
	for i = 1, PLANE_COUNT do
		local p = planeTemplate:Clone()
		p.Name = "DistortionPlane_" .. i
		p.Transparency = 1
		if i == 2 then
			p.Material = Enum.Material.ForceField
			p.Color = ULTRAVIOLET
		elseif i == 3 then
			p.Material = Enum.Material.Glass
			p.Color = CYAN_ELEC
		end
		p.Parent = root
		table.insert(planes, {
			part = p,
			homeRot = CFrame.Angles(rng:NextNumber(-0.8, 0.8), (i / PLANE_COUNT) * math.pi, rng:NextNumber(-0.5, 0.5)),
			rotAxis = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit,
			rotSpeed = rng:NextNumber(0.12, 0.28) * (if i % 2 == 0 then 1 else -1),
			baseSize = p.Size * rng:NextNumber(0.85, 1.2),
			baseTransp = if i == 2 then 0.78 else 0.84,
			phaseOffset = i * 1.4,
		})
	end

	local rings: { RingState } = {}
	for i = 1, RING_COUNT do
		local r = ringTemplate:Clone()
		r.Name = "SpatialRing_" .. i
		local attA = r:FindFirstChild("RingA") :: Attachment
		local attB = r:FindFirstChild("RingB") :: Attachment
		local beams: { Beam } = {}
		for _, c in ipairs(r:GetChildren()) do
			if c:IsA("Beam") then
				c.Enabled = false
				table.insert(beams, c)
			end
		end
		r.Parent = root
		table.insert(rings, {
			anchor = r,
			attA = attA,
			attB = attB,
			beams = beams,
			tilt = CFrame.Angles(if i == 1 then math.rad(22) else math.rad(-38), i * 1.1, if i == 1 then math.rad(-16) else math.rad(28)),
			spinSpeed = if i == 1 then 0.55 else -0.38,
			targetRadius = if i == 1 then 8.2 else 11.4,
			stagger = (i - 1) * 0.22,
		})
	end

	local particleAnchor = particleTemplate:Clone()
	particleAnchor.Parent = root

	local lightAnchor = Instance.new("Part")
	lightAnchor.Name = "FractureLightAnchor"
	lightAnchor.Size = Vector3.one
	lightAnchor.Transparency = 1
	lightAnchor.Anchored = true
	lightAnchor.CanCollide = false
	lightAnchor.CanQuery = false
	lightAnchor.CanTouch = false
	lightAnchor.CastShadow = false
	lightAnchor.Parent = root

	local light = Instance.new("PointLight")
	light.Color = CYAN_ELEC
	light.Brightness = 0
	light.Range = 28
	light.Shadows = false
	light.Parent = lightAnchor

	return {
		root = root,
		fragments = fragments,
		lines = lines,
		planes = planes,
		rings = rings,
		particleAnchor = particleAnchor,
		lightAnchor = lightAnchor,
		light = light,
		inUse = false,
	}
end

local function acquireRig(): PooledRig
	for _, rig in ipairs(rigPool) do
		if not rig.inUse then
			rig.inUse = true
			return rig
		end
	end
	local rig = createRig()
	rig.inUse = true
	table.insert(rigPool, rig)
	return rig
end

local function releaseRig(rig: PooledRig)
	for _, f in ipairs(rig.fragments) do
		f.part.Transparency = 1
		if f.ghost then f.ghost.Transparency = 1 end
	end
	for _, l in ipairs(rig.lines) do
		l.beam.Enabled = false
		l.beam.Attachment0 = nil
		l.beam.Attachment1 = nil
	end
	for _, pl in ipairs(rig.planes) do
		pl.part.Transparency = 1
	end
	for _, r in ipairs(rig.rings) do
		for _, b in ipairs(r.beams) do
			b.Enabled = false
		end
	end
	for _, desc in ipairs(rig.particleAnchor:GetDescendants()) do
		if desc:IsA("ParticleEmitter") then
			desc.Enabled = false
			desc:Clear()
		end
	end
	rig.light.Brightness = 0
	rig.root.Parent = nil
	rig.inUse = false
end

local function configureFragmentsForRun(rig: PooledRig, originPos: Vector3, rng: Random)
	local clusterAngles = { 0.2, 1.55, 2.9, 4.35, 5.55 }
	for i, f in ipairs(rig.fragments) do
		local cluster = clusterAngles[((i - 1) % #clusterAngles) + 1]
		local azimuth = cluster + rng:NextNumber(-0.55, 0.55)
		local radius = rng:NextNumber(5.2, 12.8)
		local height = rng:NextNumber(-1.8, 6.2)

		if i % 7 == 0 then
			radius *= 1.18
			height += 1.4
		end

		f.homeOffset = Vector3.new(math.cos(azimuth) * radius, height, math.sin(azimuth) * radius)
		f.homeRot = CFrame.Angles(rng:NextNumber(-math.pi, math.pi), rng:NextNumber(-math.pi, math.pi), rng:NextNumber(-math.pi, math.pi))
		f.stagger = rng:NextNumber(0.0, 0.45)

		-- V2 Fix: Pre-position all fragments at compressed pre-fracture vertices so Phase 1 hairline Beams anchor cleanly around the player!
		local preOffset = f.homeOffset * 0.72
		f.part.CFrame = CFrame.new(originPos + preOffset) * f.homeRot
		f.part.Transparency = 1
		if f.ghost then
			f.ghost.CFrame = f.part.CFrame
			f.ghost.Transparency = 1
		end

		local rawAxis = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
		f.rotAxis = if rawAxis.Magnitude > 0.01 then rawAxis.Unit else Vector3.yAxis

		if f.motionClass == "FROZEN_DRIFT" then
			f.rotSpeed = rng:NextNumber(0.03, 0.08) * (if i % 2 == 0 then 1 else -1)
			f.driftVec = Vector3.new(rng:NextNumber(-0.12, 0.12), rng:NextNumber(0.04, 0.18), rng:NextNumber(-0.12, 0.12))
		elseif f.motionClass == "INDEPENDENT_SPIN" then
			f.rotSpeed = rng:NextNumber(0.35, 1.05) * (if i % 2 == 0 then 1 else -1)
			f.driftVec = Vector3.new(rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.2, 0.35), rng:NextNumber(-0.25, 0.25))
		else
			f.rotSpeed = rng:NextNumber(0.12, 0.32)
			f.driftVec = Vector3.zero
			local mode = i % 4
			if mode == 0 then
				f.shiftOffset = f.homeOffset.Unit * rng:NextNumber(1.6, 3.0)
			elseif mode == 1 then
				f.shiftOffset = -f.homeOffset.Unit * rng:NextNumber(1.2, 2.2)
			else
				local tangent = Vector3.new(-f.homeOffset.Z, 0, f.homeOffset.X).Unit
				f.shiftOffset = tangent * rng:NextNumber(-2.6, 2.6) + Vector3.new(0, rng:NextNumber(-1.0, 1.4), 0)
			end
			f.shiftRot = CFrame.fromAxisAngle(f.rotAxis, math.rad(rng:NextNumber(55, 125)))
			f.shiftStart = rng:NextNumber(2.15, 2.95)
			f.shiftDur = rng:NextNumber(0.32, 0.48)
		end

		f.currentPos = preOffset
		f.currentRot = f.homeRot
	end

	for _, l in ipairs(rig.lines) do
		l.idxA = rng:NextInteger(1, FRAGMENT_COUNT)
		l.idxB = ((l.idxA + rng:NextInteger(2, 11) - 1) % FRAGMENT_COUNT) + 1
		l.nextSwitch = rng:NextNumber(0.75, 1.45)
		l.beam.Attachment0 = rig.fragments[l.idxA].node
		l.beam.Attachment1 = rig.fragments[l.idxB].node
		l.beam.Enabled = false
	end
end

function FractureController.Stop()
	if activeRun.conn then
		activeRun.conn:Disconnect()
		activeRun.conn = nil
	end
	if activeRun.rig then
		releaseRig(activeRun.rig)
		activeRun.rig = nil
	end
	activeRun.elapsed = 0
	activeRun.phase = "IDLE"
	activeRun.snapEmitted = false
end

function FractureController.GetState(): { active: boolean, elapsed: number, phase: string, poolSize: number }
	return {
		active = activeRun.rig ~= nil,
		elapsed = math.round(activeRun.elapsed * 100) / 100,
		phase = activeRun.phase,
		poolSize = #rigPool,
	}
end

function FractureController.Play(originCFrame: CFrame): Folder
	if activeRun.rig then
		FractureController.Stop()
	end

	local rig = acquireRig()
	local rng = Random.new()
	local originPos = originCFrame.Position
	configureFragmentsForRun(rig, originPos, rng)

	local vfxWorkspace = getVfxWorkspaceFolder()

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { vfxWorkspace }
	local hit = workspace:Raycast(originPos, Vector3.new(0, -25, 0), rayParams)

	rig.particleAnchor.CFrame = CFrame.new(originPos)
	rig.lightAnchor.CFrame = CFrame.new(originPos + Vector3.new(0, 1.5, 0))
	local groundAtt = rig.particleAnchor:FindFirstChild("Ground")
	if groundAtt and groundAtt:IsA("Attachment") then
		if hit then
			groundAtt.WorldPosition = hit.Position + Vector3.new(0, 0.12, 0)
		else
			groundAtt.Position = Vector3.new(0, -3, 0)
		end
	end

	rig.root.Parent = vfxWorkspace
	activeRun.rig = rig
	activeRun.elapsed = 0
	activeRun.phase = "CRACKS"
	activeRun.snapEmitted = false

	for _, desc in ipairs(rig.particleAnchor:GetDescendants()) do
		if desc:IsA("ParticleEmitter") then
			local emitCount = (desc:GetAttribute("EmitCount") :: number?) or 0
			local emitDelay = (desc:GetAttribute("EmitDelay") :: number?) or 0
			local emitDuration = (desc:GetAttribute("EmitDuration") :: number?) or 0
			task.delay(emitDelay, function()
				if activeRun.rig ~= rig then return end
				if emitDuration > 0 then
					desc.Enabled = true
					task.delay(emitDuration, function()
						if activeRun.rig == rig then
							desc.Enabled = false
						end
					end)
				elseif emitCount > 0 then
					desc:Emit(emitCount)
				end
			end)
		end
	end

	local mainAtt = rig.particleAnchor:FindFirstChild("Main")
	local glintEmitter = mainAtt and mainAtt:FindFirstChild("FractureGlint")

	activeRun.conn = RunService.RenderStepped:Connect(function(dt: number)
		activeRun.elapsed += dt
		local t = activeRun.elapsed

		if t < 0.55 then
			activeRun.phase = "CRACKS"
		elseif t < 1.35 then
			activeRun.phase = "SEPARATION"
		elseif t < 2.40 then
			activeRun.phase = "UNSTABLE"
		elseif t < 3.55 then
			activeRun.phase = "SUSPENDED_TIME"
		elseif t < 4.35 then
			activeRun.phase = "REARRANGE"
		elseif t < TOTAL_DURATION then
			activeRun.phase = "RECONSTRUCTION"
		else
			FractureController.Stop()
			return
		end

		-- V2: Crisp reconstruction snap-back glint pulse right as shards lock back together
		if not activeRun.snapEmitted and t >= 4.88 then
			activeRun.snapEmitted = true
			if glintEmitter and glintEmitter:IsA("ParticleEmitter") then
				glintEmitter:Emit(1)
			end
		end

		-- Ambient cool fracture light envelope
		if t < 0.55 then
			rig.light.Brightness = (t / 0.55) * 2.5
			rig.light.Color = CYAN_ELEC
		elseif t < 4.35 then
			local pulse = 0.5 + 0.5 * math.sin(t * 4.5)
			rig.light.Brightness = 2.6 + pulse * 1.2
			rig.light.Color = CYAN_ELEC:Lerp(ULTRAVIOLET, pulse * 0.65)
		else
			local fade = 1 - math.clamp((t - 4.35) / 0.85, 0, 1)
			rig.light.Brightness = 3.5 * fade
			rig.light.Color = WHITE_IRID
		end

		-- Animate 38 Spatial Fragments + 8 Ghost Parallax Duplicates
		for i, f in ipairs(rig.fragments) do
			local appearT = math.clamp((t - (0.35 + f.stagger)) / 0.55, 0, 1)
			local reconT = math.clamp((t - (4.35 + f.stagger * 0.65)) / 0.68, 0, 1)

			if appearT > 0 then
				local appearEase = easeOutQuint(appearT)
				local reconEase = easeInOutExpo(reconT)

				local sepScale = 0.72 + 0.28 * appearEase
				local posOffset = f.homeOffset * sepScale

				local activeTime = math.max(0, t - 0.55)
				local timeScale = if (t >= 2.40 and t < 3.55 and f.motionClass == "FROZEN_DRIFT") then 0.25 else 1.0
				local floatOffset = f.driftVec * math.sin(activeTime * 1.15 * timeScale + i)
				local spinAngle = activeTime * f.rotSpeed * timeScale
				local rotCF = f.homeRot * CFrame.fromAxisAngle(f.rotAxis, spinAngle)

				if f.motionClass == "PHASE_SHIFT" and t >= f.shiftStart then
					local shiftAlpha = easeInOutQuart(math.clamp((t - f.shiftStart) / f.shiftDur, 0, 1))
					posOffset += f.shiftOffset * shiftAlpha
					rotCF = rotCF:Lerp(rotCF * f.shiftRot, shiftAlpha)
				end

				if t >= 3.55 and t < 4.35 then
					local alignAlpha = easeInOutQuart((t - 3.55) / 0.80)
					posOffset = posOffset:Lerp(f.homeOffset * 0.94, alignAlpha * 0.45)
				end

				if reconT > 0 then
					posOffset = posOffset:Lerp(f.homeOffset * 0.72, reconEase)
					rotCF = rotCF:Lerp(f.homeRot, reconEase)
				end

				local finalCF = CFrame.new(originPos + posOffset) * rotCF
				f.part.CFrame = finalCF
				f.currentPos = posOffset
				f.currentRot = rotCF

				local scaleFactor = 0.25 + 0.75 * appearEase
				local vanishFade = math.clamp((reconT - 0.55) / 0.45, 0, 1)
				if vanishFade > 0 then
					scaleFactor *= (1 - vanishFade * 0.65)
				end
				f.part.Size = f.baseSize * scaleFactor
				f.part.Transparency = math.clamp(1 - (1 - f.baseTransp) * appearEase * (1 - vanishFade), 0, 1)

				if f.ghost then
					local parallax = f.ghostOffset * (1 - reconEase) * (1 + 0.25 * math.sin(t * 3.5 + i))
					f.ghost.CFrame = CFrame.new(originPos + posOffset + parallax) * rotCF
					f.ghost.Size = f.baseSize * (1.14 * scaleFactor)
					f.ghost.Transparency = math.clamp(1 - 0.28 * appearEase * (1 - vanishFade), 0, 1)
				end
			end
		end

		-- Animate 18 Broken Reality Lines (zero per-frame NumberSequence allocation!)
		local lineWindow = t >= 0.18 and t < 4.95
		for idx, l in ipairs(rig.lines) do
			if not lineWindow then
				l.beam.Enabled = false
			else
				if t >= l.nextSwitch and t < 4.20 then
					l.idxA = rng:NextInteger(1, FRAGMENT_COUNT)
					l.idxB = ((l.idxA + rng:NextInteger(2, 10) - 1) % FRAGMENT_COUNT) + 1
					l.beam.Attachment0 = rig.fragments[l.idxA].node
					l.beam.Attachment1 = rig.fragments[l.idxB].node
					l.nextSwitch = t + rng:NextNumber(0.32, 0.75)
				end

				local fA = rig.fragments[l.idxA]
				local fB = rig.fragments[l.idxB]
				local bothVisible = (fA.part.Transparency < 0.95 and fB.part.Transparency < 0.95)
					or (t < 0.85 and idx <= 8)

				local flick = math.sin(t * l.flickerSpeed + l.flickerPhase)
				local reconCutoff = 1 - math.clamp((t - 4.35 - (idx / LINE_COUNT) * 0.35) / 0.25, 0, 1)
				if bothVisible and reconCutoff > 0.05 and flick > -0.55 then
					l.beam.Enabled = true
					local w = l.baseWidth * (0.7 + 0.5 * math.abs(flick)) * reconCutoff
					l.beam.Width0 = w
					l.beam.Width1 = w
					local alpha = math.clamp(1 - (1 - l.baseAlpha) * reconCutoff, 0.08, 0.96)
					local seqIdx = math.clamp(math.round(((alpha - 0.08) / 0.88) * 9) + 1, 1, 10)
					l.beam.Transparency = ALPHA_SEQUENCES[seqIdx]
				else
					l.beam.Enabled = false
				end
			end
		end

		-- Animate 3 Intersecting Translucent SpatialGeometry Planes
		for idx, pl in ipairs(rig.planes) do
			local pIn = easeOutQuint(math.clamp((t - (0.25 + idx * 0.14)) / 0.65, 0, 1))
			local pOut = easeInOutQuart(math.clamp((t - 4.30) / 0.70, 0, 1))
			local vis = pIn * (1 - pOut)
			if vis <= 0.01 then
				pl.part.Transparency = 1
			else
				local rot = pl.homeRot * CFrame.fromAxisAngle(pl.rotAxis, t * pl.rotSpeed)
				local drift = Vector3.new(0, 1.8 + math.sin(t * 0.9 + pl.phaseOffset) * 0.65, 0)
				pl.part.CFrame = CFrame.new(originPos + drift) * rot
				pl.part.Size = pl.baseSize * (0.65 + 0.35 * pIn) * (1 - pOut * 0.4)
				pl.part.Transparency = math.clamp(1 - (1 - pl.baseTransp) * vis, 0, 1)
				local shift = 0.5 + 0.5 * math.sin(t * 1.4 + pl.phaseOffset)
				pl.part.Color = CYAN_ELEC:Lerp(WHITE_IRID, shift * 0.55):Lerp(ULTRAVIOLET, (1 - shift) * 0.35)
			end
		end

		-- Animate 2 Skewed 3D Curved-Beam SpatialRings
		for _, r in ipairs(rig.rings) do
			local rIn = easeOutQuint(math.clamp((t - (0.50 + r.stagger)) / 0.65, 0, 1))
			local rOut = easeInOutExpo(math.clamp((t - 4.35) / 0.65, 0, 1))
			local vis = rIn * (1 - rOut)
			if vis <= 0.02 then
				for _, b in ipairs(r.beams) do b.Enabled = false end
			else
				local radius = (1.5 + (r.targetRadius - 1.5) * rIn) * (1 - rOut * 0.7)
				r.anchor.CFrame = CFrame.new(originPos + Vector3.new(0, 1.6, 0))
					* r.tilt
					* CFrame.Angles(0, t * r.spinSpeed, 0)
				r.attA.Position = Vector3.new(0, 0, -radius)
				r.attB.Position = Vector3.new(0, 0, radius)
				for idx, b in ipairs(r.beams) do
					local sign = if idx == 1 then -1 else 1
					b.Enabled = true
					b.CurveSize0 = radius * 1.33 * sign
					b.CurveSize1 = -radius * 1.33 * sign
					b.Width0 = 0.24 * vis
					b.Width1 = 0.24 * vis
				end
			end
		end
	end)

	return rig.root
end

return FractureController
