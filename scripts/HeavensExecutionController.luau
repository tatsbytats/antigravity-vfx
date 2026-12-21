--!strict
-- ReplicatedStorage/VFX/HeavensExecutionVFX/ExecutionController (V2 — Visually Refined)
-- 7.9-second Anime Ultimate Ability:
--   0.00 - 1.50s : PHASE 1 - DIVINE AWAKENING (Multi-ring halo, 8-point star rune, ground seal, buildup flashes)
--   1.50 - 3.00s : PHASE 2 - CELESTIAL ASCENSION (24-feather articulated wings, 4 ribbons, overhead symbol)
--   3.00 - 4.50s : PHASE 3 - DIVINE SWORD SUMMON (28-stud greatsword + hilt halo + 8 fragments + ground target reticle)
--   4.50 - 4.90s : PHASE 4A - SWORD DESCENT (Anticipation lift + Cubic-In high-speed plummet with twin trails)
--   4.90 - 5.40s : PHASE 4B - MAIN IMPACT (White flash, sky pillar, anime slash, 3 concentric Beam rings, radial streaks, delayed shockwave)
--   5.40 - 7.90s : PHASE 5 - AFTERMATH (Drifting golden feathers, residual blue ground energy, sword dissolve, exact Lighting restore)

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local HeavensExecution = {}

local GOLD = Color3.fromRGB(255, 215, 75)
local PALE_GOLD = Color3.fromRGB(255, 236, 148)
local WHITE = Color3.fromRGB(255, 255, 255)
local ELEC_BLUE = Color3.fromRGB(52, 185, 255)
local ROYAL_BLUE = Color3.fromRGB(26, 62, 195)
local VIOLET = Color3.fromRGB(145, 78, 255)

local TOTAL_DURATION = 7.95

local activeRun: {
	conn: RBXScriptConnection?,
	root: Folder?,
	cc: ColorCorrectionEffect?,
	origBloomInt: number?,
	origExposure: number?,
	elapsed: number,
	phase: string,
} = {
	conn = nil,
	root = nil,
	cc = nil,
	origBloomInt = nil,
	origExposure = nil,
	elapsed = 0,
	phase = "IDLE",
}

local function easeOutQuint(t: number): number
	return 1 - math.pow(1 - math.clamp(t, 0, 1), 5)
end

local function easeInCubic(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * t
end

local function easeOutCubic(t: number): number
	return 1 - math.pow(1 - math.clamp(t, 0, 1), 3)
end

local function getVfxContainer(): Folder
	local f = workspace:FindFirstChild("VFX")
	if f and f:IsA("Folder") then return f end
	local created = Instance.new("Folder")
	created.Name = "VFX"
	created.Parent = workspace
	return created
end

local function makeAnchoredPart(cls: string, name: string, size: Vector3, mat: Enum.Material, color: Color3, transp: number, parent: Instance): BasePart
	local p = Instance.new(cls) :: BasePart
	p.Name = name
	p.Size = size
	p.Material = mat
	p.Color = color
	p.Transparency = transp
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function createRing(template: Part, name: string, colorSeq: ColorSequence, parent: Instance): { anchor: Part, attA: Attachment, attB: Attachment, beams: { Beam } }
	local r = template:Clone()
	r.Name = name
	local attA = r:FindFirstChild("RingA") :: Attachment
	local attB = r:FindFirstChild("RingB") :: Attachment
	local beams: { Beam } = {}
	for _, c in ipairs(r:GetChildren()) do
		if c:IsA("Beam") then
			c.Color = colorSeq
			c.Enabled = false
			table.insert(beams, c)
		end
	end
	r.Parent = parent
	return { anchor = r, attA = attA, attB = attB, beams = beams }
end

local function setRingState(ring: { anchor: Part, attA: Attachment, attB: Attachment, beams: { Beam } }, cf: CFrame, radius: number, width: number, enabled: boolean)
	ring.anchor.CFrame = cf
	ring.attA.Position = Vector3.new(0, 0, -radius)
	ring.attB.Position = Vector3.new(0, 0, radius)
	for idx, b in ipairs(ring.beams) do
		local sign = if idx == 1 then -1 else 1
		b.Enabled = enabled and width > 0.01
		b.CurveSize0 = radius * 1.33 * sign
		b.CurveSize1 = -radius * 1.33 * sign
		b.Width0 = width
		b.Width1 = width
	end
end

function HeavensExecution.Stop()
	if activeRun.conn then
		activeRun.conn:Disconnect()
		activeRun.conn = nil
	end
	if activeRun.cc then
		activeRun.cc:Destroy()
		activeRun.cc = nil
	end
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom and activeRun.origBloomInt ~= nil then
		bloom.Intensity = activeRun.origBloomInt
	end
	if activeRun.origExposure ~= nil then
		Lighting.ExposureCompensation = activeRun.origExposure
	end
	if activeRun.root then
		activeRun.root:Destroy()
		activeRun.root = nil
	end
	activeRun.origBloomInt = nil
	activeRun.origExposure = nil
	activeRun.elapsed = 0
	activeRun.phase = "IDLE"
end

function HeavensExecution.GetState(): { active: boolean, elapsed: number, phase: string }
	return {
		active = activeRun.root ~= nil,
		elapsed = math.round(activeRun.elapsed * 100) / 100,
		phase = activeRun.phase,
	}
end

function HeavensExecution.Play(casterCFrame: CFrame, impactPosition: Vector3?): Folder
	if activeRun.root then
		HeavensExecution.Stop()
	end

	local vfxFolder = ReplicatedStorage:WaitForChild("VFX"):WaitForChild("HeavensExecutionVFX")
	local ringTemplate = vfxFolder:WaitForChild("MagicCircles"):WaitForChild("CelestialRingTemplate") :: Part
	local featherTemplate = vfxFolder:WaitForChild("CelestialWings"):WaitForChild("WingFeatherTemplate") :: WedgePart
	local ribbonTemplate = vfxFolder:WaitForChild("CelestialWings"):WaitForChild("WingRibbonTemplate") :: Beam
	local swordTemplate = vfxFolder:WaitForChild("DivineSword"):WaitForChild("CelestialSwordTemplate") :: Model
	local impactTemplate = vfxFolder:WaitForChild("ImpactEffects"):WaitForChild("ExecutionImpact") :: Part

	local vfxWorkspace = getVfxContainer()
	local root = Instance.new("Folder")
	root.Name = "HeavensExecution_Active"
	root.Parent = vfxWorkspace

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	local origBloomInt = if bloom then bloom.Intensity else 1
	local origExposure = Lighting.ExposureCompensation
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "HeavensExecution_CC"
	cc.Brightness = 0
	cc.Contrast = 0
	cc.Saturation = 0
	cc.TintColor = WHITE
	cc.Parent = Lighting

	activeRun.root = root
	activeRun.cc = cc
	activeRun.origBloomInt = origBloomInt
	activeRun.origExposure = origExposure
	activeRun.elapsed = 0
	activeRun.phase = "AWAKENING"

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { vfxWorkspace }

	local casterPos = casterCFrame.Position
	local casterLook = Vector3.new(casterCFrame.LookVector.X, 0, casterCFrame.LookVector.Z)
	if casterLook.Magnitude < 0.01 then casterLook = Vector3.new(0, 0, -1) else casterLook = casterLook.Unit end
	local casterBasis = CFrame.lookAt(casterPos, casterPos + casterLook)

	local casterFloorHit = workspace:Raycast(casterPos + Vector3.new(0, 2, 0), Vector3.new(0, -30, 0), rayParams)
	local casterGroundY = if casterFloorHit then casterFloorHit.Position.Y + 0.15 else casterPos.Y - 3.0

	local rawTarget = impactPosition or (casterPos + casterLook * 28)
	local targetFloorHit = workspace:Raycast(rawTarget + Vector3.new(0, 25, 0), Vector3.new(0, -60, 0), rayParams)
	local impactPos = if targetFloorHit then targetFloorHit.Position + Vector3.new(0, 0.15, 0) else Vector3.new(rawTarget.X, casterGroundY, rawTarget.Z)

	-- ColorSequences
	local goldSeq = ColorSequence.new({ ColorSequenceKeypoint.new(0, PALE_GOLD), ColorSequenceKeypoint.new(0.5, GOLD), ColorSequenceKeypoint.new(1, WHITE) })
	local blueSeq = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.5, ELEC_BLUE), ColorSequenceKeypoint.new(1, ROYAL_BLUE) })
	local violetSeq = ColorSequence.new({ ColorSequenceKeypoint.new(0, GOLD), ColorSequenceKeypoint.new(0.5, ELEC_BLUE), ColorSequenceKeypoint.new(1, VIOLET) })

	-- PHASE 1: Back Halo (3 counter-rotating rings + 8-point star rune) & Ground Seal
	local backRings = {
		{ ring = createRing(ringTemplate, "BackHaloInner", goldSeq, root), radius = 3.2, speed = 1.6, width = 0.24 },
		{ ring = createRing(ringTemplate, "BackHaloMid", blueSeq, root), radius = 5.5, speed = -1.1, width = 0.32 },
		{ ring = createRing(ringTemplate, "BackHaloOuter", goldSeq, root), radius = 7.8, speed = 0.75, width = 0.22 },
	}
	local groundRing = createRing(ringTemplate, "CasterGroundRing", blueSeq, root)

	local starBars: { { part: BasePart, setIdx: number, localCF: CFrame } } = {}
	for setIdx = 1, 2 do
		local half = if setIdx == 1 then 3.5 else 4.2
		local barLen = half * 2
		local barColor = if setIdx == 1 then GOLD else ELEC_BLUE
		local offsets = {
			CFrame.new(0, half, 0),
			CFrame.new(0, -half, 0),
			CFrame.new(half, 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
			CFrame.new(-half, 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
		}
		for bIdx, off in ipairs(offsets) do
			local bar = makeAnchoredPart("Part", "RuneBar_" .. setIdx .. "_" .. bIdx, Vector3.new(barLen, 0.14, 0.14), Enum.Material.Neon, barColor, 1, root)
			table.insert(starBars, { part = bar, setIdx = setIdx, localCF = off })
		end
	end

	local casterAnchor = makeAnchoredPart("Part", "CasterAuraAnchor", Vector3.one, Enum.Material.SmoothPlastic, WHITE, 1, root)
	casterAnchor.CFrame = casterBasis
	local casterLight = Instance.new("PointLight")
	casterLight.Color = GOLD
	casterLight.Brightness = 0
	casterLight.Range = 32
	casterLight.Shadows = false
	casterLight.Parent = casterAnchor

	local goldRise = Instance.new("ParticleEmitter")
	goldRise.Texture = "rbxassetid://9997556038"
	goldRise.Color = goldSeq
	goldRise.LightEmission = 1
	goldRise.LightInfluence = 0
	goldRise.Brightness = 6
	goldRise.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 0.65, 0.25), NumberSequenceKeypoint.new(1, 0) })
	goldRise.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.1), NumberSequenceKeypoint.new(1, 1) })
	goldRise.Lifetime = NumberRange.new(1.2, 2.0)
	goldRise.Rate = 28
	goldRise.Speed = NumberRange.new(3, 8)
	goldRise.Acceleration = Vector3.new(0, 10, 0)
	goldRise.SpreadAngle = Vector2.new(35, 35)
	goldRise.Shape = Enum.ParticleEmitterShape.Cylinder
	goldRise.Enabled = true
	goldRise.Parent = casterAnchor

	local blueSwirl = Instance.new("ParticleEmitter")
	blueSwirl.Texture = "rbxassetid://12390096354"
	blueSwirl.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	blueSwirl.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	blueSwirl.Color = blueSeq
	blueSwirl.LightEmission = 1
	blueSwirl.LightInfluence = 0
	blueSwirl.Brightness = 6
	blueSwirl.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4.5), NumberSequenceKeypoint.new(1, 1.2) })
	blueSwirl.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.2), NumberSequenceKeypoint.new(1, 1) })
	blueSwirl.Lifetime = NumberRange.new(0.45, 0.6)
	blueSwirl.Rate = 10
	blueSwirl.Speed = NumberRange.new(0.01, 0.01)
	blueSwirl.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	blueSwirl.Enabled = true
	blueSwirl.Parent = casterAnchor

	local buildupFlash = Instance.new("ParticleEmitter")
	buildupFlash.Texture = "rbxassetid://14684195806"
	buildupFlash.Color = goldSeq
	buildupFlash.LightEmission = 1
	buildupFlash.LightInfluence = 0
	buildupFlash.Brightness = 8
	buildupFlash.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 14), NumberSequenceKeypoint.new(1, 0) })
	buildupFlash.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	buildupFlash.Lifetime = NumberRange.new(0.25, 0.3)
	buildupFlash.Speed = NumberRange.new(0, 0)
	buildupFlash.ZOffset = 8
	buildupFlash.LockedToPart = true
	buildupFlash.Enabled = false
	buildupFlash.Parent = casterAnchor

	-- PHASE 2: 24-Feather Articulated Wings + 4 Flowing Ribbons + Overhead Celestial Symbol
	type FeatherInfo = { part: WedgePart, side: number, tier: number, idx: number, baseSize: Vector3, stagger: number, baseTransp: number }
	local wingFeathers: { FeatherInfo } = {}
	for side = -1, 1, 2 do
		for tier = 1, 3 do
			local countInTier = 4
			for j = 1, countInTier do
				local f = featherTemplate:Clone()
				f.Name = string.format("Feather_%s_T%d_%d", if side < 0 then "L" else "R", tier, j)
				local len = (2.8 + tier * 1.35) * (0.82 + (j / countInTier) * 0.42)
				local wid = 0.72 + tier * 0.12
				f.Size = Vector3.new(0.14, len, wid)
				if tier == 1 then
					f.Color = WHITE
					f.Material = Enum.Material.Neon
				elseif tier == 2 then
					f.Color = GOLD
					f.Material = Enum.Material.Neon
				else
					f.Color = if j >= 3 then ELEC_BLUE else PALE_GOLD
					f.Material = Enum.Material.ForceField
				end
				f.Transparency = 1
				f.Parent = root
				table.insert(wingFeathers, {
					part = f,
					side = side,
					tier = tier,
					idx = j,
					baseSize = f.Size,
					stagger = (tier - 1) * 0.14 + (j - 1) * 0.05,
					baseTransp = if tier == 3 then 0.2 else 0.08,
				})
			end
		end
	end

	local ribbons: { { beam: Beam, att0: Attachment, att1: Attachment, side: number, idx: number } } = {}
	for side = -1, 1, 2 do
		for idx = 1, 2 do
			local a0 = Instance.new("Attachment")
			a0.Parent = casterAnchor
			local a1 = Instance.new("Attachment")
			a1.Parent = casterAnchor
			local rb = ribbonTemplate:Clone()
			rb.Attachment0 = a0
			rb.Attachment1 = a1
			rb.Enabled = false
			rb.Parent = casterAnchor
			table.insert(ribbons, { beam = rb, att0 = a0, att1 = a1, side = side, idx = idx })
		end
	end

	local skyRings = {
		{ ring = createRing(ringTemplate, "SkySymbolInner", goldSeq, root), radius = 6.5, speed = -1.2 },
		{ ring = createRing(ringTemplate, "SkySymbolOuter", violetSeq, root), radius = 10.5, speed = 0.85 },
	}

	-- PHASE 3: 28-Stud Celestial Greatsword + Hilt Halo + Ground Target Reticle + 8 Orbital Fragments
	local swordClone = swordTemplate:Clone()
	swordClone.Name = "DivineExecutionSword"
	swordClone.Parent = root

	local swordPrimary = swordClone.PrimaryPart :: BasePart
	local bladeBeam = swordPrimary:FindFirstChild("BladeEnergyFlow") :: Beam
	local descentTrail = swordPrimary:FindFirstChild("DescentTrail") :: Trail

	-- V2 Addition: Rotating Celestial Hilt Halo behind sword crossguard
	local swordHiltHalo = createRing(ringTemplate, "SwordHiltHalo", violetSeq, root)
	-- V2 Addition: Ground Execution Target Reticle Seal telegraphing the impact zone
	local targetSealRing = createRing(ringTemplate, "TargetSealRing", goldSeq, root)

	local rng = Random.new()
	type SwordPartState = { part: BasePart, localCF: CFrame, scatterOffset: Vector3, baseTransp: number, stagger: number }
	local swordParts: { SwordPartState } = {}
	for _, desc in ipairs(swordClone:GetDescendants()) do
		if desc:IsA("BasePart") then
			local relCF = swordPrimary.CFrame:ToObjectSpace(desc.CFrame)
			local scatter = Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-8, 12), rng:NextNumber(-12, 12))
			table.insert(swordParts, {
				part = desc,
				localCF = relCF,
				scatterOffset = scatter,
				baseTransp = desc.Transparency,
				stagger = rng:NextNumber(0, 0.38),
			})
			desc.Transparency = 1
		end
	end

	local swordOrbits: { { part: BasePart, angle: number, radius: number, height: number, speed: number } } = {}
	for i = 1, 8 do
		local orb = makeAnchoredPart(
			"CornerWedgePart",
			"SwordFragment_" .. i,
			Vector3.new(0.9, 2.2, 0.9),
			Enum.Material.Neon,
			if i % 2 == 0 then GOLD else ELEC_BLUE,
			1,
			root
		)
		table.insert(swordOrbits, {
			part = orb,
			angle = (i / 8) * math.pi * 2,
			radius = rng:NextNumber(4.5, 7.5),
			height = rng:NextNumber(-7, 10),
			speed = rng:NextNumber(1.1, 2.0) * (if i % 2 == 0 then 1 else -1),
		})
	end

	local swordLight = Instance.new("PointLight")
	swordLight.Color = WHITE
	swordLight.Brightness = 0
	swordLight.Range = 55
	swordLight.Shadows = false
	swordLight.Parent = swordPrimary

	-- V2 Addition: Towering Heavenly Execution Sky Pillar (2 stacked FaceCamera Beams)
	local pillarAnchor = makeAnchoredPart("Part", "ExecutionSkyPillar", Vector3.one, Enum.Material.SmoothPlastic, WHITE, 1, root)
	pillarAnchor.CFrame = CFrame.new(impactPos)
	local pBot = Instance.new("Attachment")
	pBot.Position = Vector3.new(0, 0, 0)
	pBot.Parent = pillarAnchor
	local pTop = Instance.new("Attachment")
	pTop.Position = Vector3.new(0, 82, 0)
	pTop.Parent = pillarAnchor

	local pillarBeams: { { beam: Beam, maxWidth: number } } = {}
	for idx, cfg in ipairs({ { w = 5.5, seq = goldSeq, b = 10 }, { w = 14.0, seq = blueSeq, b = 6 } }) do
		local pb = Instance.new("Beam")
		pb.Name = "SkyPillarBeam_" .. idx
		pb.Texture = "rbxassetid://12781812529"
		pb.TextureMode = Enum.TextureMode.Stretch
		pb.TextureLength = 0.5
		pb.TextureSpeed = -3.5
		pb.Color = cfg.seq
		pb.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.6, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		pb.LightEmission = 1
		pb.LightInfluence = 0
		pb.Brightness = cfg.b
		pb.FaceCamera = true
		pb.Segments = 12
		pb.Width0 = 0
		pb.Width1 = 0
		pb.Attachment0 = pBot
		pb.Attachment1 = pTop
		pb.Enabled = false
		pb.Parent = pillarAnchor
		table.insert(pillarBeams, { beam = pb, maxWidth = cfg.w })
	end

	-- PHASE 4 & 5: Impact Concentric Rings & 14 Aftermath Drifting Feathers
	local impactRings = {
		{ ring = createRing(ringTemplate, "ImpactRingGold", goldSeq, root), maxR = 26, delay = 0.00 },
		{ ring = createRing(ringTemplate, "ImpactRingBlue", blueSeq, root), maxR = 38, delay = 0.06 },
		{ ring = createRing(ringTemplate, "ImpactRingViolet", violetSeq, root), maxR = 48, delay = 0.28 },
	}

	type AfterFeather = { part: WedgePart, startPos: Vector3, swayPhase: number, fallSpeed: number, rotSpeed: number }
	local aftermathFeathers: { AfterFeather } = {}
	for i = 1, 14 do
		local af = featherTemplate:Clone()
		af.Name = "AftermathFeather_" .. i
		af.Size = Vector3.new(0.08, rng:NextNumber(1.2, 1.9), rng:NextNumber(0.45, 0.7))
		af.Color = if i % 4 == 0 then PALE_GOLD else GOLD
		af.Material = Enum.Material.Neon
		af.Transparency = 1
		af.Parent = root
		local ang = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(4, 24)
		table.insert(aftermathFeathers, {
			part = af,
			startPos = impactPos + Vector3.new(math.cos(ang) * dist, rng:NextNumber(10, 22), math.sin(ang) * dist),
			swayPhase = rng:NextNumber(0, math.pi * 2),
			fallSpeed = rng:NextNumber(2.8, 4.8),
			rotSpeed = rng:NextNumber(0.8, 1.8),
		})
	end

	local swordHoverPos = impactPos + Vector3.new(0, 44, 0) - casterLook * 5
	local swordImpactCenter = impactPos + Vector3.new(0, 11.2, 0)
	local swordBaseOrient = CFrame.lookAt(swordHoverPos, swordHoverPos + casterLook) * CFrame.Angles(math.rad(-10), 0, 0)

	local flashTriggers = { [1] = false, [2] = false, [3] = false }
	local impactTriggered = false

	local function triggerImpact()
		local imp = impactTemplate:Clone()
		imp.CFrame = CFrame.new(impactPos)
		imp.Parent = root

		for _, desc in ipairs(imp:GetDescendants()) do
			if desc:IsA("ParticleEmitter") then
				local emitCount = (desc:GetAttribute("EmitCount") :: number?) or 0
				local emitDelay = (desc:GetAttribute("EmitDelay") :: number?) or 0
				local emitDuration = (desc:GetAttribute("EmitDuration") :: number?) or 0
				task.delay(emitDelay, function()
					if activeRun.root ~= root or not desc.Parent then return end
					if emitDuration > 0 then
						desc.Enabled = true
						task.delay(emitDuration, function()
							if desc.Parent then desc.Enabled = false end
						end)
					elseif emitCount > 0 then
						desc:Emit(emitCount)
					end
				end)
			elseif desc:IsA("Sound") then
				desc:Play()
			end
		end

		for i = 1, 8 do
			local runner = makeAnchoredPart("Part", "RadialStreak_" .. i, Vector3.new(0.25, 0.25, 0.25), Enum.Material.SmoothPlastic, WHITE, 1, root)
			runner.CFrame = CFrame.new(impactPos + Vector3.new(0, 1.5, 0))
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, 0.7, 0)
			a0.Parent = runner
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, -0.7, 0)
			a1.Parent = runner
			local tr = Instance.new("Trail")
			tr.Texture = "rbxassetid://9035707329"
			tr.FaceCamera = true
			tr.LightEmission = 1
			tr.LightInfluence = 0
			tr.Brightness = 8
			tr.Lifetime = 0.28
			tr.Color = if i % 2 == 0 then goldSeq else blueSeq
			tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.2, 1), NumberSequenceKeypoint.new(1, 0) })
			tr.Attachment0 = a0
			tr.Attachment1 = a1
			tr.Parent = runner

			local ang = ((i - 1) / 8) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
			local dest = impactPos + Vector3.new(math.cos(ang) * rng:NextNumber(26, 38), rng:NextNumber(5, 16), math.sin(ang) * rng:NextNumber(26, 38))
			TweenService:Create(runner, TweenInfo.new(0.42, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { CFrame = CFrame.new(dest) }):Play()
			task.delay(0.42, function()
				if tr.Parent then tr.Enabled = false end
			end)
			Debris:AddItem(runner, 0.8)
		end
	end

	-- UNIFIED 7.9-SECOND CHOREOGRAPHY LOOP
	activeRun.conn = RunService.RenderStepped:Connect(function(dt: number)
		activeRun.elapsed += dt
		local t = activeRun.elapsed

		if t < 1.50 then
			activeRun.phase = "AWAKENING"
		elseif t < 3.00 then
			activeRun.phase = "ASCENSION"
		elseif t < 4.50 then
			activeRun.phase = "SWORD_SUMMON"
		elseif t < 4.90 then
			activeRun.phase = "SWORD_DESCENT"
		elseif t < 5.40 then
			activeRun.phase = "MAIN_IMPACT"
		elseif t < TOTAL_DURATION then
			activeRun.phase = "AFTERMATH"
		else
			HeavensExecution.Stop()
			return
		end

		for idx, fTime in ipairs({ 0.45, 0.90, 1.35 }) do
			if not flashTriggers[idx] and t >= fTime then
				flashTriggers[idx] = true
				buildupFlash:Emit(1)
			end
		end

		if t >= 5.35 then
			goldRise.Enabled = false
			blueSwirl.Enabled = false
		end

		-- Lighting & Bloom Choreography
		local dissolveAlpha = math.clamp((t - 5.65) / 2.0, 0, 1)
		if t < 4.90 then
			local chargeProgress = math.clamp(t / 4.50, 0, 1)
			if bloom then bloom.Intensity = origBloomInt + chargeProgress * 0.75 end
			Lighting.ExposureCompensation = origExposure - chargeProgress * 0.2
			cc.TintColor = WHITE:Lerp(Color3.fromRGB(235, 242, 255), chargeProgress * 0.45)
			cc.Contrast = chargeProgress * 0.12
			cc.Brightness = 0
		elseif t < 5.25 then
			local flashAlpha = 1 - math.clamp((t - 4.90) / 0.35, 0, 1)
			if bloom then bloom.Intensity = origBloomInt + 0.75 + flashAlpha * 1.4 end
			cc.Brightness = flashAlpha * 0.55
			cc.Contrast = 0.12 + flashAlpha * 0.25
			cc.TintColor = WHITE:Lerp(PALE_GOLD, flashAlpha * 0.3)
		else
			local restore = 1 - dissolveAlpha
			if bloom then bloom.Intensity = origBloomInt + 0.75 * restore end
			Lighting.ExposureCompensation = origExposure - 0.2 * restore
			cc.Brightness = 0
			cc.Contrast = 0.12 * restore
			cc.TintColor = WHITE:Lerp(Color3.fromRGB(235, 242, 255), 0.45 * restore)
		end

		casterLight.Brightness = if t < 4.90 then math.min(6, t * 1.6) else 6 * (1 - dissolveAlpha)

		-- 1. Back Halo Rings + Star Rune + Caster Ground Ring
		local haloIn = easeOutQuint(math.clamp(t / 0.9, 0, 1))
		local haloVis = haloIn * (1 - dissolveAlpha)
		local backCenter = casterBasis * CFrame.new(0, 1.2, 2.6) * CFrame.Angles(math.rad(90), 0, 0)
		for _, br in ipairs(backRings) do
			setRingState(br.ring, backCenter * CFrame.Angles(0, t * br.speed, 0), br.radius * (0.4 + 0.6 * haloIn), br.width * haloVis, haloVis > 0.02)
		end
		setRingState(groundRing, CFrame.new(casterPos.X, casterGroundY, casterPos.Z) * CFrame.Angles(0, -t * 0.9, 0), 2.0 + 5.8 * haloIn, 0.30 * haloVis, haloVis > 0.02)

		local runeBase = casterBasis * CFrame.new(0, 1.2, 2.55)
		for _, sb in ipairs(starBars) do
			local rotAngle = t * (if sb.setIdx == 1 then 0.85 else -0.85) + (if sb.setIdx == 2 then math.rad(45) else 0)
			sb.part.CFrame = runeBase * CFrame.Angles(0, 0, rotAngle) * sb.localCF
			sb.part.Transparency = math.clamp(1 - 0.88 * haloVis, 0, 1)
		end

		-- 2. Articulated 24-Feather Wings + Ribbons + Sky Symbol
		local wingDissolve = math.clamp((t - 5.55) / 1.85, 0, 1)
		for _, wf in ipairs(wingFeathers) do
			local unfurl = easeOutQuint(math.clamp((t - (1.50 + wf.stagger)) / 0.65, 0, 1))
			local vis = unfurl * (1 - wingDissolve)
			if vis <= 0.02 then
				wf.part.Transparency = 1
			else
				local breath = math.sin(t * 2.4 + wf.tier * 0.7 + wf.idx * 0.4) * 0.08
				local spreadX = wf.side * (1.8 + wf.tier * 2.1 + wf.idx * 1.15) * unfurl
				local arcY = 1.4 + (wf.idx * 0.85) + (wf.tier * 0.65) - (wf.tier == 3 and 0.6 or 0) + breath * 2.5
				local sweepZ = 2.0 + wf.tier * 0.55 + wf.idx * 0.25
				local roll = wf.side * math.rad(-25 - wf.idx * 14 - wf.tier * 6 + breath * 35)
				local yaw = wf.side * math.rad(16 + wf.tier * 6)
				wf.part.CFrame = casterBasis * CFrame.new(spreadX, arcY, sweepZ) * CFrame.Angles(math.rad(-12), yaw, roll)
				wf.part.Size = wf.baseSize * (0.35 + 0.65 * unfurl)
				wf.part.Transparency = math.clamp(1 - (1 - wf.baseTransp) * vis, 0, 1)
			end
		end

		local ribIn = easeOutCubic(math.clamp((t - 1.75) / 0.75, 0, 1))
		local ribVis = ribIn * (1 - wingDissolve)
		for _, rb in ipairs(ribbons) do
			if ribVis <= 0.02 then
				rb.beam.Enabled = false
			else
				rb.beam.Enabled = true
				local wave = math.sin(t * 3.5 + rb.idx * 1.6) * 1.4
				rb.att0.Position = Vector3.new(rb.side * 1.8, 1.8 + rb.idx * 0.7, 2.2)
				rb.att1.Position = Vector3.new(rb.side * (8.5 + rb.idx * 2.2) * ribIn, 3.8 + wave, 4.2 + rb.idx * 1.2)
				rb.beam.CurveSize0 = rb.side * 3.5
				rb.beam.CurveSize1 = -rb.side * 2.8
				rb.beam.Width0 = 1.1 * ribVis
				rb.beam.Width1 = 0.15 * ribVis
			end
		end

		local skyIn = easeOutQuint(math.clamp((t - 1.85) / 0.85, 0, 1))
		local skyVis = skyIn * (1 - wingDissolve)
		for _, sr in ipairs(skyRings) do
			setRingState(sr.ring, CFrame.new(casterPos + Vector3.new(0, 15.5, 0)) * CFrame.Angles(0, t * sr.speed, 0), sr.radius * (0.3 + 0.7 * skyIn), 0.34 * skyVis, skyVis > 0.02)
		end

		-- V2: Ground Target Execution Reticle (3.10s -> 4.92s)
		if t >= 3.10 and t < 4.95 then
			local retIn = easeOutQuint(math.clamp((t - 3.10) / 0.6, 0, 1))
			local spinBoost = 1.2 + (t - 3.10) * 1.4
			setRingState(targetSealRing, CFrame.new(impactPos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, t * spinBoost, 0), 11.5 * retIn, 0.45 * retIn, true)
		else
			setRingState(targetSealRing, CFrame.new(impactPos), 1, 0, false)
		end

		-- 3 & 4A. Divine Sword Assembly, Anticipation Lift, Cubic-In Descent, & Aftermath Dissolve
		if t >= 3.00 then
			local swordCF: CFrame
			if t < 4.50 then
				local hoverBob = math.sin((t - 3.00) * 3.2) * 0.65
				local alignT = easeOutCubic(math.clamp((t - 3.60) / 0.85, 0, 1))
				-- V2: Crisp upward anticipation lift (+2.6 studs) right before plunging!
				local lift = easeOutCubic(math.clamp((t - 4.32) / 0.18, 0, 1)) * 2.6
				local vib = if t >= 4.05 then Vector3.new(math.sin(t * 55) * 0.18, 0, math.cos(t * 48) * 0.18) else Vector3.zero
				swordCF = CFrame.new(swordHoverPos + Vector3.new(0, hoverBob + lift, 0) + vib)
					* swordBaseOrient.Rotation
					* CFrame.Angles(math.rad(-14 * alignT), math.rad(25 * (1 - alignT)), 0)
				descentTrail.Enabled = false
			elseif t < 4.90 then
				-- V2: Readable Cubic-In acceleration from lifted apex into crater
				local dAlpha = easeInCubic((t - 4.50) / 0.40)
				local startApex = swordHoverPos + Vector3.new(0, 2.6, 0)
				local pos = startApex:Lerp(swordImpactCenter, dAlpha)
				swordCF = CFrame.new(pos) * swordBaseOrient.Rotation * CFrame.Angles(math.rad(-14), 0, 0)
				descentTrail.Enabled = true
			else
				swordCF = CFrame.new(swordImpactCenter) * swordBaseOrient.Rotation * CFrame.Angles(math.rad(-14), 0, 0)
				descentTrail.Enabled = false
				if not impactTriggered then
					impactTriggered = true
					triggerImpact()
				end
			end

			local swordDissolve = math.clamp((t - 6.35) / 1.35, 0, 1)
			local hiltHaloIn = easeOutQuint(math.clamp((t - 3.35) / 0.65, 0, 1))
			local hiltHaloVis = hiltHaloIn * (1 - swordDissolve)
			setRingState(
				swordHiltHalo,
				swordCF * CFrame.new(0, 9.4, 1.5) * CFrame.Angles(math.rad(90), t * 1.4, 0),
				5.8 * hiltHaloIn,
				0.35 * hiltHaloVis,
				hiltHaloVis > 0.02
			)

			local beamActive = (t >= 3.75 and swordDissolve < 0.7)
			bladeBeam.Enabled = beamActive
			if beamActive then
				bladeBeam.Width0 = 2.6 * (1 - swordDissolve)
				bladeBeam.Width1 = 0.5 * (1 - swordDissolve)
			end

			local overcharge = if (t >= 4.05 and t < 4.95) then 14 else (if t < 4.05 then (t - 3.0) * 7 else 8 * (1 - swordDissolve))
			swordLight.Brightness = math.max(0, overcharge)

			for _, sp in ipairs(swordParts) do
				local asmT = easeOutQuint(math.clamp((t - (3.00 + sp.stagger)) / 0.72, 0, 1))
				local curOffset = sp.scatterOffset * (1 - asmT)
				if swordDissolve > 0 then
					curOffset += Vector3.new(0, swordDissolve * 6.5, 0)
				end
				sp.part.CFrame = swordCF * sp.localCF * CFrame.new(curOffset)
				sp.part.Transparency = math.clamp(1 - (1 - sp.baseTransp) * asmT * (1 - swordDissolve), 0, 1)
			end

			for _, orb in ipairs(swordOrbits) do
				local oIn = easeOutQuint(math.clamp((t - 3.25) / 0.65, 0, 1))
				local oOut = math.clamp((t - 4.88) / 0.65, 0, 1)
				local vis = oIn * (1 - oOut)
				if vis <= 0.02 then
					orb.part.Transparency = 1
				else
					local a = orb.angle + t * orb.speed
					local r = orb.radius * (1.25 - 0.25 * oIn + oOut * 1.5)
					orb.part.CFrame = swordCF * CFrame.new(math.cos(a) * r, orb.height, math.sin(a) * r) * CFrame.Angles(t * 2, a, 0)
					orb.part.Transparency = math.clamp(1 - 0.85 * vis, 0, 1)
				end
			end
		end

		-- 4B. Impact Concentric Rings + Towering Heavenly Sky Pillar (t >= 4.90s)
		if t >= 4.90 then
			local pAlpha = math.clamp((t - 4.90) / 1.15, 0, 1)
			local pVis = if pAlpha < 1 then (1 - easeOutCubic(pAlpha)) else 0
			for _, pb in ipairs(pillarBeams) do
				pb.beam.Enabled = pVis > 0.02
				pb.beam.Width0 = pb.maxWidth * pVis
				pb.beam.Width1 = pb.maxWidth * 1.4 * pVis
			end

			for _, ir in ipairs(impactRings) do
				local rt = (t - (4.90 + ir.delay)) / 0.75
				if rt <= 0 or rt >= 1 then
					setRingState(ir.ring, CFrame.new(impactPos), 1, 0, false)
				else
					local e = easeOutCubic(rt)
					setRingState(ir.ring, CFrame.new(impactPos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, rt * 2.0, 0), 2 + (ir.maxR - 2) * e, 3.4 * (1 - e), true)
				end
			end
		end

		-- 5. 14 Drifting Golden Aftermath Feathers (t >= 5.20s)
		if t >= 5.20 then
			local afT = t - 5.20
			local afFadeIn = math.clamp(afT / 0.45, 0, 1)
			local afFadeOut = math.clamp((t - 6.85) / 0.95, 0, 1)
			local vis = afFadeIn * (1 - afFadeOut)
			for _, af in ipairs(aftermathFeathers) do
				if vis <= 0.02 then
					af.part.Transparency = 1
				else
					local swayX = math.sin(afT * 1.8 + af.swayPhase) * 2.2
					local swayZ = math.cos(afT * 1.4 + af.swayPhase) * 1.8
					local pos = af.startPos + Vector3.new(swayX, -af.fallSpeed * afT, swayZ)
					af.part.CFrame = CFrame.new(pos) * CFrame.Angles(afT * af.rotSpeed, af.swayPhase + afT, math.sin(afT * 2 + af.swayPhase) * 0.6)
					af.part.Transparency = math.clamp(1 - 0.85 * vis, 0, 1)
				end
			end
		end
	end)

	return root
end

return HeavensExecution
