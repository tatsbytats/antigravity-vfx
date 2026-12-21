--!strict
-- ReplicatedStorage/VFX/ArcaneBuffScanVFX/BuffController
-- Head-to-Toe Full-Body Arcane Buff Magic Circle VFX (SKILL.md Sections 11 & 12):
--   0.00 - 0.35s : Crown Formation above head (HRP.Y + 3.6) — Hexagram + twin Beam rings + 6 rune nodes
--   0.35 - 1.95s : Smooth Head-to-Toe Vertical Descent (+3.6 -> -3.1) through head, torso, arms, legs
--                  emitting radiant particles, sparkling runes, energy waves, 4 spiral trails, & body Highlight
--   1.95 - 2.65s : Feet Arrival & Completion — Ground shockwave burst, radiant full-body glow, clean dissolve
--   2.65 - 4.40s : Elegant lingering buff shimmer on limbs (ZOffset = -1..-2) before full cleanup

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArcaneBuff = {}

local WHITE = Color3.fromRGB(255, 255, 255)
local CYAN = Color3.fromRGB(56, 235, 255)
local AQUA_MINT = Color3.fromRGB(72, 245, 195)
local GOLD = Color3.fromRGB(255, 215, 75)

local TRAIL_TEX = "rbxassetid://9035707329"

local function easeOutQuint(t: number): number
	return 1 - math.pow(1 - math.clamp(t, 0, 1), 5)
end

local function easeInOutSine(t: number): number
	t = math.clamp(t, 0, 1)
	return -(math.cos(math.pi * t) - 1) / 2
end

local function easeOutCubic(t: number): number
	return 1 - math.pow(1 - math.clamp(t, 0, 1), 3)
end

local function getVfxFolder(): Folder
	local f = workspace:FindFirstChild("VFX")
	if f and f:IsA("Folder") then return f end
	local created = Instance.new("Folder")
	created.Name = "VFX"
	created.Parent = workspace
	return created
end

-- Procedural N-sided Neon polygon builder from SKILL.md Section 11.5
local function createPolygonBars(parent: Instance, sides: number, color: Color3, thickness: number): { BasePart }
	local bars: { BasePart } = {}
	for i = 1, sides do
		local bar = Instance.new("Part")
		bar.Name = "HexEdge_" .. i
		bar.Size = Vector3.new(thickness, thickness, 1)
		bar.Material = Enum.Material.Neon
		bar.Color = color
		bar.Transparency = 1
		bar.Anchored = true
		bar.CanCollide = false
		bar.CanQuery = false
		bar.CanTouch = false
		bar.CastShadow = false
		bar.Parent = parent
		table.insert(bars, bar)
	end
	return bars
end

local function updatePolygonBars(bars: { BasePart }, originCF: CFrame, radius: number, thickness: number, transp: number)
	local sides = #bars
	for i = 1, sides do
		local a0 = ((i - 1) / sides) * math.pi * 2
		local a1 = (i / sides) * math.pi * 2
		local p0 = Vector3.new(math.cos(a0) * radius, 0, math.sin(a0) * radius)
		local p1 = Vector3.new(math.cos(a1) * radius, 0, math.sin(a1) * radius)
		local mid = (p0 + p1) * 0.5
		local len = (p1 - p0).Magnitude
		local bar = bars[i]
		bar.Size = Vector3.new(thickness, thickness, math.max(0.05, len))
		bar.CFrame = originCF * CFrame.lookAt(mid, p1)
		bar.Transparency = transp
	end
end

local function makeRing(template: Part, name: string, colorSeq: ColorSequence, parent: Instance)
	local r = template:Clone()
	r.Name = name
	local a = r:FindFirstChild("RingA") :: Attachment
	local b = r:FindFirstChild("RingB") :: Attachment
	local beams: { Beam } = {}
	for _, c in ipairs(r:GetChildren()) do
		if c:IsA("Beam") then
			c.Color = colorSeq
			c.Enabled = false
			table.insert(beams, c)
		end
	end
	r.Parent = parent
	return { anchor = r, attA = a, attB = b, beams = beams }
end

local function setRing(ring: any, cf: CFrame, radius: number, width: number, enabled: boolean)
	ring.anchor.CFrame = cf
	ring.attA.Position = Vector3.new(0, 0, -radius)
	ring.attB.Position = Vector3.new(0, 0, radius)
	for idx, bm in ipairs(ring.beams) do
		local s = if idx == 1 then -1 else 1
		bm.Enabled = enabled and width > 0.01
		bm.CurveSize0 = radius * 1.33 * s
		bm.CurveSize1 = -radius * 1.33 * s
		bm.Width0 = width
		bm.Width1 = width
	end
end

function ArcaneBuff.Play(character: Model): { stop: () -> (), getState: () -> { active: boolean, elapsed: number, scanY: number, stage: string } }
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not (hrp and hrp:IsA("BasePart")) then
		warn("[ArcaneBuff] Character missing HumanoidRootPart.")
		return {
			stop = function() end,
			getState = function() return { active = false, elapsed = 0, scanY = 0, stage = "IDLE" } end,
		}
	end

	local assets = ReplicatedStorage:WaitForChild("VFX"):WaitForChild("ArcaneBuffScanVFX")
	local ringTemplate = assets:WaitForChild("ArcaneRingTemplate") :: Part
	local emitterTemplate = assets:WaitForChild("ScanEmittersTemplate") :: Part

	local container = Instance.new("Folder")
	container.Name = "ArcaneBuffScan_" .. character.Name
	container.Parent = getVfxFolder()

	local cyanGoldSeq = ColorSequence.new({
		ColorSequenceKeypoint.new(0, CYAN),
		ColorSequenceKeypoint.new(0.5, WHITE),
		ColorSequenceKeypoint.new(1, GOLD),
	})
	local mintCyanSeq = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WHITE),
		ColorSequenceKeypoint.new(0.5, AQUA_MINT),
		ColorSequenceKeypoint.new(1, CYAN),
	})

	-- Counter-rotating descending magic circle rings + ground completion shockwave ring
	local outerScanRing = makeRing(ringTemplate, "OuterScanRing", cyanGoldSeq, container)
	local innerScanRing = makeRing(ringTemplate, "InnerScanRing", mintCyanSeq, container)
	local footShockRing = makeRing(ringTemplate, "FootCompletionRing", cyanGoldSeq, container)

	-- Sacred Hexagram (2 inverted Neon equilateral triangles) + 6 Luminous Vertex Rune Nodes
	local triA = createPolygonBars(container, 3, GOLD, 0.08)
	local triB = createPolygonBars(container, 3, CYAN, 0.08)
	local runeNodes: { BasePart } = {}
	for i = 1, 6 do
		local node = Instance.new("Part")
		node.Name = "RuneNode_" .. i
		node.Size = Vector3.new(0.32, 0.32, 0.32)
		node.Material = Enum.Material.Neon
		node.Color = if i % 2 == 0 then GOLD else CYAN
		node.Transparency = 1
		node.Anchored = true
		node.CanCollide = false
		node.CanQuery = false
		node.CanTouch = false
		node.CastShadow = false
		node.Parent = container
		table.insert(runeNodes, node)
	end

	-- Translucent Holographic Scan Plane (subtle ForceField disc slicing smoothly through character)
	local scanDisc = Instance.new("Part")
	scanDisc.Name = "HolographicScanDisc"
	scanDisc.Shape = Enum.PartType.Cylinder
	scanDisc.Size = Vector3.new(0.06, 6.2, 6.2)
	scanDisc.Material = Enum.Material.ForceField
	scanDisc.Color = CYAN
	scanDisc.Transparency = 1
	scanDisc.Anchored = true
	scanDisc.CanCollide = false
	scanDisc.CanQuery = false
	scanDisc.CanTouch = false
	scanDisc.CastShadow = false
	scanDisc.Parent = container

	-- Descending Emitter Anchor & Soft Light
	local scanEmitters = emitterTemplate:Clone()
	scanEmitters.Parent = container
	local sparksPE = scanEmitters:FindFirstChild("RadiantSparks") :: ParticleEmitter
	local runesPE = scanEmitters:FindFirstChild("SparklingRunes") :: ParticleEmitter
	local wavesPE = scanEmitters:FindFirstChild("EnergyWaves") :: ParticleEmitter

	local scanLight = Instance.new("PointLight")
	scanLight.Color = CYAN
	scanLight.Brightness = 0
	scanLight.Range = 20
	scanLight.Shadows = false
	scanLight.Parent = scanEmitters

	-- 4 Mystical Spiral Energy Trails weaving down the character's silhouette
	local trailRunners: { { part: Part, trail: Trail, baseAngle: number } } = {}
	for i = 1, 4 do
		local p = Instance.new("Part")
		p.Name = "MysticTrail_" .. i
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.CFrame = CFrame.new(hrp.Position + Vector3.new(0, 3.6, 0))
		p.Parent = container

		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.22, 0)
		a0.Parent = p
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.22, 0)
		a1.Parent = p

		local tr = Instance.new("Trail")
		tr.Texture = TRAIL_TEX
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.Brightness = 6
		tr.Lifetime = 0.42
		tr.MinLength = 0.08
		tr.Color = if i % 2 == 0 then cyanGoldSeq else mintCyanSeq
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.25, 1), NumberSequenceKeypoint.new(1, 0) })
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.35), NumberSequenceKeypoint.new(1, 1) })
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.Enabled = false
		tr.Parent = p
		table.insert(trailRunners, { part = p, trail = tr, baseAngle = (i / 4) * math.pi * 2 })
	end

	-- Synchronized Full-Body Scan & Completion Radiant Highlight
	local hl = Instance.new("Highlight")
	hl.Name = "ArcaneBuffHighlight"
	hl.FillColor = AQUA_MINT
	hl.OutlineColor = GOLD
	hl.FillTransparency = 1
	hl.OutlineTransparency = 1
	hl.Parent = character

	-- Brief Post-Scan Radiant Aura attached to character torso (ZOffset = -2 per SKILL.md)
	local buffAuraPE = Instance.new("ParticleEmitter")
	buffAuraPE.Name = "ArcaneBuffLingeringAura"
	buffAuraPE.Texture = "rbxassetid://9997556038"
	buffAuraPE.Color = cyanGoldSeq
	buffAuraPE.LightEmission = 1
	buffAuraPE.LightInfluence = 0
	buffAuraPE.Brightness = 4.5
	buffAuraPE.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.35, 0.55, 0.2), NumberSequenceKeypoint.new(1, 0) })
	buffAuraPE.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.25), NumberSequenceKeypoint.new(1, 1) })
	buffAuraPE.Lifetime = NumberRange.new(0.9, 1.4)
	buffAuraPE.Rate = 18
	buffAuraPE.Speed = NumberRange.new(0.8, 2.2)
	buffAuraPE.Acceleration = Vector3.new(0, 3.0, 0)
	buffAuraPE.SpreadAngle = Vector2.new(45, 45)
	buffAuraPE.ZOffset = -2
	buffAuraPE.LockedToPart = true
	buffAuraPE.Enabled = false
	buffAuraPE.Parent = hrp

	local elapsed = 0
	local currentScanY = 3.6
	local stage = "FORMATION"
	local wavePulses = { [1] = false, [2] = false, [3] = false }
	local completionTriggered = false
	local TOTAL_DURATION = 4.25
	local active = true

	local conn: RBXScriptConnection? = nil
	local function stop()
		if not active then return end
		active = false
		stage = "IDLE"
		if conn then conn:Disconnect(); conn = nil end
		if hl.Parent then hl:Destroy() end
		if buffAuraPE.Parent then
			buffAuraPE.Enabled = false
			Debris:AddItem(buffAuraPE, 1.5)
		end
		if container.Parent then container:Destroy() end
	end

	conn = RunService.RenderStepped:Connect(function(dt: number)
		elapsed += dt
		if not hrp.Parent or elapsed >= TOTAL_DURATION then
			stop()
			return
		end

		local pos = hrp.Position
		-- Stage tracking
		if elapsed < 0.35 then
			stage = "CROWN_FORMATION"
		elseif elapsed < 1.95 then
			stage = "HEAD_TO_TOE_DESCENT"
		elseif elapsed < 2.65 then
			stage = "COMPLETION_GLOW"
		else
			stage = "BUFF_AURA_DISSOLVE"
		end

		-- Vertical head-to-toe traversal: +3.6 (above head) -> -3.1 (beneath feet) over 0.35s..1.95s
		local formIn = easeOutQuint(math.clamp(elapsed / 0.35, 0, 1))
		local descendT = math.clamp((elapsed - 0.35) / 1.60, 0, 1)
		local descendEase = easeInOutSine(descendT)
		currentScanY = 3.6 - 6.7 * descendEase

		-- Smooth fade-out right as the circle disappears beneath the feet (1.85s..2.25s)
		local circleOut = easeOutCubic(math.clamp((elapsed - 1.85) / 0.40, 0, 1))
		local circleVis = formIn * (1 - circleOut)

		-- Level-horizon character-relative origin (stays horizontal even while running/jumping!)
		local circleCenter = CFrame.new(pos.X, pos.Y + currentScanY, pos.Z)

		-- 1. Counter-rotating Outer & Inner Beam Rings
		local outerR = (3.7 + 0.18 * math.sin(elapsed * 4.5)) * (0.45 + 0.55 * formIn) * (1 - circleOut * 0.35)
		local innerR = 2.65 * (0.45 + 0.55 * formIn) * (1 - circleOut * 0.35)
		setRing(outerScanRing, circleCenter * CFrame.Angles(0, elapsed * 1.45, 0), outerR, 0.30 * circleVis, circleVis > 0.02)
		setRing(innerScanRing, circleCenter * CFrame.Angles(0, -elapsed * 2.1, 0), innerR, 0.22 * circleVis, circleVis > 0.02)

		-- 2. Sacred Hexagram (2 inverted triangles) + 6 Orbital Rune Nodes
		local polyTransp = math.clamp(1 - 0.85 * circleVis, 0, 1)
		local polyR = 3.15 * (0.45 + 0.55 * formIn) * (1 - circleOut * 0.35)
		updatePolygonBars(triA, circleCenter * CFrame.Angles(0, elapsed * 1.1, 0), polyR, 0.07, polyTransp)
		updatePolygonBars(triB, circleCenter * CFrame.Angles(0, elapsed * 1.1 + math.rad(60), 0), polyR, 0.07, polyTransp)

		for idx, node in ipairs(runeNodes) do
			local ang = elapsed * 1.1 + ((idx - 1) / 6) * math.pi * 2
			local bob = math.sin(elapsed * 5 + idx) * 0.14
			node.CFrame = circleCenter * CFrame.new(math.cos(ang) * polyR, bob, math.sin(ang) * polyR) * CFrame.Angles(elapsed * 2.5, ang, math.rad(45))
			node.Transparency = math.clamp(1 - 0.9 * circleVis, 0, 1)
		end

		-- 3. Subtle Holographic Scan Disc slicing through character
		scanDisc.CFrame = circleCenter * CFrame.Angles(0, 0, math.rad(90))
		scanDisc.Size = Vector3.new(0.05, outerR * 1.9, outerR * 1.9)
		scanDisc.Transparency = math.clamp(1 - 0.18 * circleVis, 0, 1)

		-- 4. Descending Particle Emitters + 3 Subtle Horizontal Energy Wave Pulses (head/torso/legs)
		scanEmitters.CFrame = circleCenter
		local emitting = (elapsed >= 0.25 and elapsed < 1.95)
		sparksPE.Enabled = emitting
		runesPE.Enabled = emitting
		for idx, pulseT in ipairs({ 0.72, 1.15, 1.58 }) do
			if not wavePulses[idx] and elapsed >= pulseT then
				wavePulses[idx] = true
				wavesPE:Emit(1)
			end
		end

		-- 5. 4 Spiral Energy Trails weaving along the character's silhouette
		for _, tr in ipairs(trailRunners) do
			local ang = tr.baseAngle + elapsed * 3.8
			local r = 2.15 + 0.35 * math.sin(elapsed * 3.0 + tr.baseAngle)
			tr.part.CFrame = circleCenter * CFrame.new(math.cos(ang) * r, 0.25, math.sin(ang) * r)
			tr.trail.Enabled = (elapsed >= 0.32 and elapsed < 1.95)
		end

		-- 6. Completion Shockwave Beneath Feet & Brief Radiant Glow (1.95s..2.65s)
		if elapsed >= 1.95 then
			if not completionTriggered then
				completionTriggered = true
				wavesPE:Emit(2)
				buffAuraPE.Enabled = true
			end
			local compT = math.clamp((elapsed - 1.95) / 0.65, 0, 1)
			local compE = easeOutCubic(compT)
			setRing(
				footShockRing,
				CFrame.new(pos.X, pos.Y - 3.0, pos.Z) * CFrame.Angles(0, compT * 1.8, 0),
				2.8 + 6.8 * compE,
				0.55 * (1 - compE),
				compT < 1
			)
		end

		-- Disable lingering aura gracefully before final cleanup
		if elapsed >= 3.15 then
			buffAuraPE.Enabled = false
		end

		-- 7. Synchronized Body-Scan Highlight & Soft Radiant Light
		local scanBell = math.sin(descendT * math.pi)
		local compFlash = if elapsed >= 1.95 then math.max(0, 1 - (elapsed - 1.95) / 0.70) else 0
		local glowStrength = math.max(scanBell * 0.75, compFlash)
		hl.FillTransparency = math.clamp(1 - 0.26 * glowStrength, 0, 1)
		hl.OutlineTransparency = math.clamp(1 - 0.90 * glowStrength, 0, 1)
		hl.OutlineColor = if compFlash > 0.3 then WHITE:Lerp(GOLD, 0.5) else CYAN:Lerp(GOLD, descendT)
		scanLight.Brightness = 3.2 * glowStrength
		scanLight.Color = CYAN:Lerp(GOLD, compFlash)
	end)

	return {
		stop = stop,
		getState = function()
			return {
				active = active,
				elapsed = math.round(elapsed * 100) / 100,
				scanY = math.round(currentScanY * 100) / 100,
				stage = stage,
			}
		end,
	}
end

return ArcaneBuff
