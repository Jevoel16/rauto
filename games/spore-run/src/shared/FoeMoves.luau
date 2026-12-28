-- How a mushroom fights. Only numbers: FoeRig bends the model to match.
export type Attack = "stomp" | "headbutt" | "spin"
export type Ending = "beaten" | "proud"
export type Input = {
	time: number,
	-- Seconds until it hits. Below 0 it already did.
	wait: number,
	windUp: number,
	attack: Attack,
	sinceHurt: number,
	-- 0 when it stands, 1 when it walks.
	walking: number,
	ending: Ending?,
	sinceEnd: number,
}
export type Motion = {
	-- Studs above the ground, for a mushroom of scale 1.
	up: number,
	-- In radians. Backward and to the side.
	lean: number,
	roll: number,
	spin: number,
	-- 1 is its normal height. A flat one gets wider.
	tall: number,
	-- Each fist and foot from its middle: right first, then left.
	fists: { vector },
	steps: { number },
}

local FoeMoves = {}

FoeMoves.ATTACKS = { "stomp", "headbutt", "spin" } :: { Attack }
FoeMoves.RECOVER = 0.5

local function ease(share: number): number
	local x = math.clamp(share, 0, 1)
	return x * x * (3 - 2 * x)
end

local function mix(a: number, b: number, share: number): number
	return a + (b - a) * share
end

local function pair(x: number, y: number, z: number): { vector }
	return { vector.create(x, y, z), vector.create(-x, y, z) }
end

-- Every screen picks the same one, because the moment of the hit is the same everywhere.
function FoeMoves.attackOf(hitsAt: number): Attack
	return FoeMoves.ATTACKS[math.floor(hitsAt * 7) % #FoeMoves.ATTACKS + 1]
end

-- On its toes, with its fists up. Now and then it throws a short punch at the air.
local function box(input: Input): Motion
	local time = input.time
	local beat = math.abs(math.sin(time * 5.5))
	local fists = pair(0.85, 1.25 + math.sin(time * 11) * 0.06, -0.85)
	local jab = (time * 1.3) % 2
	if jab % 1 < 0.22 then
		local index = if jab < 1 then 1 else 2
		fists[index] += vector.create(if index == 1 then -0.4 else 0.4, 0.1, -math.sin(jab % 1 / 0.22 * math.pi) * 0.9)
	end
	local stride = math.sin(time * 11) * (0.12 + input.walking * 0.3)
	return {
		up = beat * 0.22,
		lean = -0.08 - input.walking * 0.12,
		roll = math.sin(time * 5.5) * 0.12,
		spin = math.sin(time * 2.1) * 0.15,
		tall = 0.94 + beat * 0.12,
		fists = fists,
		steps = { math.max(0, stride), math.max(0, -stride) },
	}
end

local windUps: { [Attack]: (share: number, time: number) -> Motion } = {}

-- Ducks, jumps high and comes down flat.
function windUps.stomp(share, _)
	local air = math.clamp((share - 0.35) / 0.65, 0, 1)
	local duck = if air > 0 then 0 else ease(share / 0.35)
	return {
		up = 4 * air * (1 - air) * 4.2,
		lean = air * (1 - air) * 0.6,
		roll = 0,
		spin = 0,
		tall = if air > 0 then 1 + math.sin(air * math.pi) * 0.3 else 1 - duck * 0.38,
		fists = if air > 0 then pair(1, 2.4 + (1 - air) * 0.8, -0.2) else pair(1.1, 0.6, -0.3),
		steps = { 0, 0 },
	}
end

-- Leans far back and shakes, then slams its cap down in front.
function windUps.headbutt(share, time)
	local back, down = ease(share / 0.7), ease((share - 0.8) / 0.2)
	return {
		up = 0,
		lean = mix(back * 0.8 + math.sin(time * 60) * 0.03 * back, -1.25, down),
		roll = 0,
		spin = 0,
		tall = 1 + back * 0.16 * (1 - down) + down * 0.1,
		fists = pair(1.05, mix(1.2, 0.9, back), mix(0.7 * back, 0.8, down)),
		steps = { 0, 0 },
	}
end

-- Turns like a top, faster and faster.
function windUps.spin(share, _)
	return {
		up = math.sin(share * math.pi) * 0.9,
		lean = 0,
		roll = math.sin(share * math.pi) * 0.22,
		spin = share * share * math.pi * 8,
		tall = 1 + math.sin(share * math.pi) * 0.1,
		fists = pair(1 + ease(share * 2) * 0.8, 1.2, 0),
		steps = { 0, 0 },
	}
end

-- What the hit leaves behind: it bounces back into shape.
local function recover(motion: Motion, attack: Attack, since: number)
	local left = 1 - since / FoeMoves.RECOVER
	motion.tall -= math.cos(since / FoeMoves.RECOVER * math.pi * 2.5) * 0.36 * left
	if attack == "headbutt" then
		motion.lean = mix(motion.lean, -1.25, ease(left))
	elseif attack == "spin" then
		-- Dizzy.
		motion.roll += math.sin(since * 22) * 0.3 * left
	end
end

local function endsBeaten(since: number): Motion
	local fall = math.clamp(since / 0.55, 0, 1)
	return {
		up = math.sin(fall * math.pi) * 2.2 + fall * 0.9,
		lean = fall * math.pi / 2,
		roll = 0,
		spin = fall * math.pi * 2,
		tall = 1,
		fists = pair(1.3, 1.6 + fall * 0.5, 0.2),
		steps = { 0, 0 },
	}
end

local function endsProud(since: number): Motion
	local jump = math.abs(math.sin(since * 9))
	return {
		up = jump * 1.4,
		lean = 0,
		roll = math.sin(since * 9) * 0.15,
		spin = 0,
		tall = 0.9 + jump * 0.2,
		fists = pair(0.9, 2.7 + jump * 0.3, -0.2),
		steps = { 0, 0 },
	}
end

function FoeMoves.at(input: Input): Motion
	if input.ending then
		return if input.ending == "beaten" then endsBeaten(input.sinceEnd) else endsProud(input.sinceEnd)
	end
	local motion: Motion
	if input.wait > 0 then
		motion = windUps[input.attack](1 - math.clamp(input.wait / input.windUp, 0, 1), input.time)
	else
		motion = box(input)
		if -input.wait < FoeMoves.RECOVER then
			recover(motion, input.attack, -input.wait)
		end
	end
	local pain = 1 - input.sinceHurt / 0.32
	if pain > 0 then
		motion.lean += math.sin(pain * math.pi) * 0.55
		motion.roll += math.sin(input.time * 50) * 0.12 * pain
		motion.tall -= math.sin(pain * math.pi) * 0.18
	end
	return motion
end

return FoeMoves
