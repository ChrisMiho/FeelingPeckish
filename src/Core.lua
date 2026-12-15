local _, ns = ...

-- Pure decisions: settings rules, when to announce a falloff, when to arm or
-- cancel the reminder series, and how to read /peckish arguments. No WoW API,
-- so everything here is unit tested. See PRD.md section 3.

local Core = {}
ns.Core = Core

-- Callers must not mutate this table.
Core.DEFAULTS = {
	enabled = true,
	quietWhenDead = true,
	quietWhenResting = true,
	remindersOn = true,
	reminderInterval = 60, -- seconds between reminders
	reminderCount = 1,
	remindUntilFed = false,
	quietOnTaxi = true, -- hold messages while on a flight path
	quietInBattleground = true, -- no messages in a battleground
	minimapButton = true, -- show the button on the minimap
	minimapAngle = 215, -- where it sits: degrees, 0 = east, counter-clockwise
}

-- Range and step for each numeric setting. The settings window builds its
-- sliders from these (minimapAngle has no slider: it is set by dragging the
-- button). Callers must not mutate this table.
Core.NUMBER_SPECS = {
	reminderInterval = { min = 30, max = 600, step = 30 },
	reminderCount = { min = 1, max = 10, step = 1 },
	minimapAngle = { min = 0, max = 359, step = 1 },
}

-- Clamp value into spec's range and round it to the nearest step counted
-- from spec.min, never above spec.max.
function Core.snap(spec, value)
	value = math.max(spec.min, math.min(spec.max, value))
	local steps = math.floor((value - spec.min) / spec.step + 0.5)
	steps = math.min(steps, math.floor((spec.max - spec.min) / spec.step))
	return spec.min + steps * spec.step
end

-- Fix every key of DEFAULTS in place (db may be nil or junk) and return the
-- table. Unknown keys are left alone.
function Core.normalizeSettings(db)
	if type(db) ~= "table" then
		db = {}
	end
	for key, default in pairs(Core.DEFAULTS) do
		local spec = Core.NUMBER_SPECS[key]
		local value = db[key]
		if spec then
			if type(value) ~= "number" or value ~= value then
				value = default
			else
				value = Core.snap(spec, value)
			end
		elseif type(value) ~= "boolean" then
			value = default
		end
		db[key] = value
	end
	return db
end

-- A tracker remembers what the last readable check saw:
--   hadBuff: had Well Fed; nil until the first observation (baseline only)
--   expires: when that Well Fed runs out (GetTime() clock), nil if unknown
--   overdue: Well Fed ran out while buffs were hidden (combat). Nothing was
--            said then; the one message and the reminder series are owed at
--            the next readable check
function Core.newTracker()
	return { hadBuff = nil, expires = nil, overdue = false }
end

-- Record the current state without deciding anything (login, /reload,
-- zoning), so those never count as a falloff. hasBuff nil (unreadable) stays
-- unknown, so the next readable observation sets the baseline.
function Core.baseline(tracker, hasBuff, expires)
	if hasBuff == nil then
		tracker.hadBuff = nil
	else
		tracker.hadBuff = hasBuff and true or false
	end
	tracker.expires = tracker.hadBuff and expires or nil
	tracker.overdue = false
end

-- Forget the last state (leaving the world for a loading screen). The next
-- observation only sets a new baseline, so a loading screen that briefly
-- reports no auras can never count as a falloff.
function Core.reset(tracker)
	tracker.hadBuff = nil
	tracker.expires = nil
	tracker.overdue = false
end

-- Seconds past the end time before the expiry check runs, so it never runs
-- a moment too early.
Core.EXPIRY_MARGIN = 0.5

-- How long until the addon should check again because Well Fed is due to
-- run out (so it notices even while buffs are hidden), or nil for no check.
function Core.expiryCheckDelay(tracker, now)
	if tracker.hadBuff and tracker.expires then
		return math.max(0, tracker.expires - now) + Core.EXPIRY_MARGIN
	end
	return nil
end

-- True when a message may be printed right now.
-- state: { dead, resting, onTaxi, inBattleground, inRaid } (missing = false).
-- onTaxi and inRaid do not matter here; only the other three can silence.
function Core.canSpeak(state, settings)
	return settings.enabled
		and not (state.dead and settings.quietWhenDead)
		and not (state.resting and settings.quietWhenResting)
		and not (state.inBattleground and settings.quietInBattleground)
end

-- True when a reminder series should stay alive.
function Core.keepsSeries(settings)
	return settings.enabled and settings.remindersOn
end

-- Most auras findBuff reads before giving up (a unit has far fewer), so an
-- aura API that never reports the end cannot loop forever.
Core.MAX_AURAS = 255

-- Look for the aura named wanted. readAura(i) returns the i-th aura's name
-- (nil past the last aura) and, optionally, its end time. Returns found, then
-- the end time when found and known (0 = never ends, or secret, gives nil).
-- found is true, false, or nil when the client will
-- not tell us: readName raised the "secret" error (newer clients refuse aura
-- reads from addon code while auras are secret, e.g. in combat), a name is
-- secret, or MAX_AURAS reads found no end. Any other error is raised again,
-- so a real bug is not silently swallowed. isSecret (optional) is checked
-- before comparing, since secrets can't be compared.
function Core.findBuff(readAura, wanted, isSecret)
	for i = 1, Core.MAX_AURAS do
		local ok, name, expires = pcall(readAura, i)
		if not ok then
			if type(name) == "string" and name:find("secret", 1, true) then
				return nil
			end
			error(name, 0)
		end
		if name == nil then
			return false
		end
		if isSecret and isSecret(name) then
			return nil
		end
		if name == wanted then
			if type(expires) ~= "number" or (isSecret and isSecret(expires)) or expires <= 0 then
				expires = nil
			end
			return true, expires
		end
	end
	return nil
end

-- Called whenever the player's auras change, when Well Fed is due to run
-- out, and when combat ends.
-- state: { hasBuff, expires, now, dead, resting, onTaxi, inBattleground,
--          inRaid } (the last three missing = false)
-- Returns { announce = bool, arm = bool, cancel = bool, afterCombat = bool }:
--   announce:    print a falloff phrase now
--   arm:         (re)start the reminder series, replacing any pending one
--   cancel:      stop any pending reminder
--   afterCombat: print the late falloff message now: Well Fed ran out while
--                buffs were hidden and this is the first readable check
-- A falloff gives exactly one of announce and afterCombat, never both.
function Core.onAuraChange(tracker, state, settings)
	local result = { announce = false, arm = false, cancel = false, afterCombat = false }
	if state.hasBuff == nil then
		-- Buffs could not be read (e.g. hidden in combat). Once the known end
		-- time has passed, Well Fed is probably gone. Say nothing yet: the
		-- player can't eat in combat, and the next readable check confirms it.
		if tracker.hadBuff and tracker.expires and state.now and state.now >= tracker.expires then
			tracker.hadBuff = false
			tracker.expires = nil
			tracker.overdue = true
		end
		return result
	end
	local hasBuff = state.hasBuff and true or false
	local hadBuff, overdue = tracker.hadBuff, tracker.overdue
	tracker.hadBuff = hasBuff
	tracker.expires = hasBuff and state.expires or nil
	tracker.overdue = false

	if overdue then
		-- First readable check after Well Fed ran out in combat.
		if not hasBuff and settings.enabled then
			result.arm = settings.remindersOn and true or false
			result.afterCombat = Core.canSpeak(state, settings) and true or false
		end
		return result
	end

	if hadBuff == nil then
		return result
	end

	if hadBuff and not hasBuff then
		-- Falloff. The reminder is armed even when the message itself is
		-- suppressed; it re-checks the conditions when it fires.
		if settings.enabled then
			result.arm = settings.remindersOn and true or false
			result.announce = Core.canSpeak(state, settings) and true or false
		end
	elseif hasBuff and not hadBuff then
		result.cancel = true
	end
	return result
end

-- A reminder series counts how many reminders have come due. heldFor is the
-- latest reason it is being held (see reminderDue), or nil. waitThroughRest
-- is true once it has been held for a flight or battleground (and stays true
-- through later holds), so a city or inn does not release it; combat alone
-- never sets it.
function Core.newSeries()
	return { due = 0, heldFor = nil, waitThroughRest = false }
end

-- Which phrase list a message uses. moment is "falloff", "afterCombat" or
-- "reminder"; heldFor is the series' hold reason (reminders only).
-- A late falloff ("afterCombat") uses the combat list only once the fight is
-- over; while state.inCombat it uses the falloff rule instead, as the combat
-- lines say the fight is done.
-- Returns "general", "combat", "flight" or "raid".
function Core.listFor(moment, state, heldFor)
	if moment == "afterCombat" and not state.inCombat then
		return "combat"
	end
	if moment == "reminder" and heldFor == "taxi" then
		return "flight"
	end
	return state.inRaid and "raid" or "general"
end

-- Called when a reminder timer fires.
-- Returns one of:
--   { print = false, again = false }: the series is over (fed again, or the
--     addon or reminders are off); series.heldFor is cleared.
--   { print = false, again = false, hold = true }: held, not counted: call it
--     again later. The reasons, first match wins for this call: "combat"
--     (buffs cannot be read), "taxi" and "battleground" (when quiet there),
--     "resting" (only if series.waitThroughRest, and quiet while resting).
--     series.heldFor keeps the latest reason; series.waitThroughRest is set
--     by a taxi or battleground hold. Resting alone never holds, and a
--     combat-only hold does not wait through a city.
--   { print = bool, again = bool, list = key }: counted; list (which phrase
--     list to use) is set when print is true; series.heldFor is cleared.
function Core.reminderDue(series, state, settings)
	if state.hasBuff == true or not Core.keepsSeries(settings) then
		series.heldFor = nil
		series.waitThroughRest = false
		return { print = false, again = false }
	end
	local reason
	if state.hasBuff == nil then
		reason = "combat"
	elseif state.onTaxi and settings.quietOnTaxi then
		reason = "taxi"
	elseif state.inBattleground and settings.quietInBattleground then
		reason = "battleground"
	elseif series.waitThroughRest and state.resting and settings.quietWhenResting then
		reason = "resting"
	end
	if reason then
		series.heldFor = reason
		if reason == "taxi" or reason == "battleground" then
			series.waitThroughRest = true
		end
		return { print = false, again = false, hold = true }
	end
	local heldFor = series.heldFor
	series.heldFor = nil
	series.waitThroughRest = false
	series.due = series.due + 1
	local result = {
		print = Core.canSpeak(state, settings) and true or false,
		again = settings.remindUntilFed or series.due < settings.reminderCount,
	}
	if result.print then
		result.list = Core.listFor("reminder", state, heldFor)
	end
	return result
end

-- Where the minimap button's centre goes, as x, y from the minimap's centre:
-- on a circle of the given radius, angle degrees counter-clockwise from east.
function Core.minimapOffset(angle, radius)
	local a = math.rad(angle)
	return math.cos(a) * radius, math.sin(a) * radius
end

-- The angle (0 up to 360, same convention) of a point dx, dy away from the
-- minimap's centre: where the button goes when dragged to that point.
function Core.minimapAngle(dx, dy)
	return math.deg(math.atan2(dy, dx)) % 360
end

-- "30 s", "1 min", "2 min 30 s".
function Core.formatInterval(seconds)
	local minutes = math.floor(seconds / 60)
	local rest = seconds % 60
	if minutes == 0 then
		return rest .. " s"
	elseif rest == 0 then
		return minutes .. " min"
	end
	return minutes .. " min " .. rest .. " s"
end

-- Which reminder controls are enabled for a draft of the settings.
function Core.controlStates(draft)
	return {
		interval = draft.remindersOn,
		count = draft.remindersOn and not draft.remindUntilFed,
		untilFed = draft.remindersOn,
	}
end

-- The line printed once at login. version is "" or " <version>".
function Core.loadedMessage(version, enabled)
	if enabled then
		return "loaded" .. version .. ". Snack alerts are on. /peckish off to mute."
	end
	return "loaded" .. version .. ". Snack alerts are off. /peckish on to arm them."
end

-- Reads a /peckish argument: returns "open", "on", "off", "test" or "status".
function Core.parseCommand(msg)
	local arg = (msg or ""):match("^%s*(.-)%s*$"):lower()
	if arg == "" then
		return "open"
	elseif arg == "on" or arg == "off" or arg == "test" then
		return arg
	end
	return "status"
end
