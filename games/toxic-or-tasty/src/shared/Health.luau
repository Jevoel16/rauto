export type Health = { status: "healthy" } | { status: "poisoned", strength: number, secondsLeft: number }

local Health = {}

Health.POISON_SECONDS = 600

function Health.healthy(): Health
	return { status = "healthy" }
end

function Health.poison(health: Health, strength: number): Health
	local worst = if health.status == "poisoned" then math.max(health.strength, strength) else strength
	return { status = "poisoned", strength = worst, secondsLeft = Health.POISON_SECONDS }
end

function Health.cure(health: Health, amount: number): Health
	if health.status == "healthy" or health.strength <= amount then
		return Health.healthy()
	end
	return { status = "poisoned", strength = health.strength - amount, secondsLeft = health.secondsLeft }
end

function Health.tick(health: Health, seconds: number): Health
	if health.status == "healthy" or health.secondsLeft <= seconds then
		return Health.healthy()
	end
	return { status = "poisoned", strength = health.strength, secondsLeft = health.secondsLeft - seconds }
end

return Health
