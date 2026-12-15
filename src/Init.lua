local addonName, ns = ...

-- WoW glue: events, the reminder timer, /peckish and FeelingPeckishDB.
-- Decisions live in Core.lua and phrases in Phrases.lua; this file only
-- reads game state, calls them and prints. See PRD.md section 3.

local Core = ns.Core
local Phrases = ns.Phrases

-- One picker per phrase list, so each list avoids its own last phrase.
local pickers = {}
for key, list in pairs(Phrases.lists) do
	pickers[key] = Phrases.newPicker(nil, list)
end

-- A random phrase from the list key names ("general", "combat", ...).
local function pick(key)
	return pickers[key]()
end

local BUFF_NAME = "Well Fed" -- English clients only (PRD section 3.1)
local PREFIX = "|cffffa500FeelingPeckish:|r "
local REMINDER_PREFIX = "Still peckish: "
-- Starts the one message for a Well Fed that ran out during a fight.
local AFTER_COMBAT_PREFIX = "Fight's over, no more Well Fed: "
local USAGE = "/peckish (or /peck) opens settings. Also: /peckish on, /peckish off, /peckish test"
-- After combat ends, how many times (one second apart) to retry while buffs
-- are still hidden, before waiting for the next aura change instead.
local COMBAT_END_RETRIES = 5
-- After landing, how many times (one second apart) to retry while
-- UnitOnTaxi still says we are flying and the reminder is held for it.
local LANDING_RETRIES = 5

local tracker = Core.newTracker()
local reminder -- pending C_Timer handle, or nil
local series -- the running reminder series (Core.newSeries), or nil
local reminderHeld = false -- a reminder came due while it had to be held
local expiryTimer -- C_Timer handle for the check when Well Fed runs out
local combatEndRetries = 0
local landingRetries = 0
local landingCheckQueued = false -- a retryLanding call is scheduled

local function say(text)
	DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. text)
end

-- The normalised FeelingPeckishDB; a fresh defaults table before ADDON_LOADED.
function ns.getSettings()
	if type(FeelingPeckishDB) == "table" then
		return FeelingPeckishDB
	end
	return Core.normalizeSettings({})
end

local function isEnabled()
	return ns.getSettings().enabled
end

local function addonVersion()
	local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	local version = getMetadata and getMetadata(addonName, "Version")
	if version and version ~= "" then
		return " " .. version
	end
	return ""
end

local function loadedMessage()
	return Core.loadedMessage(addonVersion(), isEnabled())
end

-- Name and end time of the i-th buff. The name is nil only past the last
-- aura: a nameless aura reads as "" so the scan carries on instead of
-- stopping early and missing Well Fed.
local function readAura(i)
	local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
	if aura then
		return aura.name or "", aura.expirationTime
	end
end

local function readUnitBuff(i)
	local name, _, _, _, _, expires = UnitBuff("player", i)
	return name, expires
end

-- True or false, or nil when the client will not tell us (auras are secret
-- right now, or no aura API at all). Core.findBuff catches the "secret" error
-- that GetAuraDataByIndex raises for addon code; other errors still surface.
local function hasWellFed()
	local read
	if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
		read = readAura
	elseif UnitBuff then
		read = readUnitBuff
	else
		return nil
	end
	return Core.findBuff(read, BUFF_NAME, issecretvalue)
end

-- Then, when it has Well Fed, its end time (GetTime() clock) if known.
local function context()
	local hasBuff, expires = hasWellFed()
	local _, instanceType = IsInInstance()
	return {
		hasBuff = hasBuff,
		expires = expires,
		now = GetTime(),
		dead = UnitIsDeadOrGhost("player") and true or false,
		resting = IsResting() and true or false,
		onTaxi = UnitOnTaxi("player") and true or false,
		inBattleground = instanceType == "pvp",
		inRaid = instanceType == "raid",
	}
end

local function cancelSeries()
	if reminder then
		reminder:Cancel()
		reminder = nil
	end
	series = nil
	reminderHeld = false
end

local scheduleReminder
local retryLanding

-- Check a reminder held for a flight again in a second, while the landing
-- retries last. Never more than one pending; each one uses up a retry.
local function queueLandingRetry()
	if landingRetries > 0 and not landingCheckQueued then
		landingRetries = landingRetries - 1
		landingCheckQueued = true
		C_Timer.After(1, retryLanding)
	end
end

local function onReminderDue()
	reminder = nil
	if not series then
		return
	end
	local result = Core.reminderDue(series, context(), ns.getSettings())
	if result.hold then
		-- Held for combat (buffs hidden), a flight path, a battleground, or a
		-- resting area after one of those: releaseHeld runs it again later.
		reminderHeld = true
		if series.heldFor == "taxi" then
			-- Came due just after landing while UnitOnTaxi still lags: keep
			-- the landing retries going so it is not stuck until the next event.
			queueLandingRetry()
		end
		return
	end
	if result.print then
		say(REMINDER_PREFIX .. pick(result.list))
	end
	if result.again then
		scheduleReminder()
	else
		series = nil
	end
end

function scheduleReminder()
	reminder = C_Timer.NewTimer(ns.getSettings().reminderInterval, onReminderDue)
end

-- Try a held reminder again (combat over, landed, zoned, left a city).
-- Does nothing without a running series: nothing starts without a falloff.
local function releaseHeld()
	if reminderHeld and series then
		reminderHeld = false
		onReminderDue()
	end
end

local function armSeries()
	cancelSeries()
	series = Core.newSeries()
	scheduleReminder()
end

-- Copy every setting the draft holds into FeelingPeckishDB (the window's
-- draft leaves out what it does not edit, such as the minimap button's
-- place). A pending reminder keeps its timer; later reminders read the new
-- settings.
function ns.applySettings(draft)
	local db = ns.getSettings()
	for key in pairs(Core.DEFAULTS) do
		if draft[key] ~= nil then
			db[key] = draft[key]
		end
	end
	Core.normalizeSettings(db)
	if not Core.keepsSeries(db) then
		cancelSeries()
	end
	-- A quiet place just unticked: a reminder held for it prints now.
	releaseHeld()
	ns.MinimapButton.Refresh()
end

-- Release a reminder held for a flight; while it is still held for the
-- flight (UnitOnTaxi lags behind the landing), try again a second later, a
-- few times. Stops as soon as it is released or held for anything else.
function retryLanding()
	landingCheckQueued = false
	releaseHeld()
	if reminderHeld and series and series.heldFor == "taxi" then
		queueLandingRetry()
	end
end

local auraCheckQueued = false
local onAuraChange

-- Check again just after Well Fed is due to run out, so it is noticed even
-- when buffs are hidden then and no readable UNIT_AURA arrives.
local function refreshExpiryCheck(now)
	if expiryTimer then
		expiryTimer:Cancel()
		expiryTimer = nil
	end
	local delay = Core.expiryCheckDelay(tracker, now)
	if delay then
		expiryTimer = C_Timer.NewTimer(delay, function()
			expiryTimer = nil
			onAuraChange()
		end)
	end
end

local function checkAuras()
	auraCheckQueued = false
	local state = context()
	local result = Core.onAuraChange(tracker, state, ns.getSettings())
	if result.cancel then
		cancelSeries()
	end
	if result.announce then
		say(pick(Core.listFor("falloff", state)))
	end
	if result.afterCombat then
		-- Buffs can become readable while the fight is still going: then no
		-- prefix, and not the combat list (its lines say the fight is over).
		state.inCombat = InCombatLockdown() and true or false
		say((state.inCombat and "" or AFTER_COMBAT_PREFIX) .. pick(Core.listFor("afterCombat", state)))
	end
	if result.arm then
		armSeries()
	end

	if state.hasBuff == nil then
		if combatEndRetries > 0 then
			combatEndRetries = combatEndRetries - 1
			C_Timer.After(1, onAuraChange)
		end
		return
	end
	combatEndRetries = 0
	refreshExpiryCheck(state.now)
	releaseHeld()
end

-- Decide one frame after the aura change, so that on death the dead state
-- has settled before we check it, and a burst of UNIT_AURA events is
-- handled once.
function onAuraChange()
	if not auraCheckQueued then
		auraCheckQueued = true
		C_Timer.After(0, checkAuras)
	end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("PLAYER_LEAVING_WORLD")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterEvent("PLAYER_CONTROL_GAINED")
frame:RegisterEvent("PLAYER_UPDATE_RESTING")
frame:RegisterUnitEvent("UNIT_AURA", "player")
frame:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 == addonName then
			FeelingPeckishDB = Core.normalizeSettings(FeelingPeckishDB)
			self:UnregisterEvent("ADDON_LOADED")
		end
	elseif event == "PLAYER_LOGIN" then
		-- Once per login or /reload, not on every loading screen.
		ns.MinimapButton.Refresh()
		say(loadedMessage())
	elseif event == "PLAYER_LEAVING_WORLD" then
		-- Loading screen: forget the state so it can't look like a falloff.
		Core.reset(tracker)
	elseif event == "PLAYER_ENTERING_WORLD" then
		-- Login, /reload and zoning only set the baseline; never a falloff.
		local hasBuff, expires = hasWellFed()
		Core.baseline(tracker, hasBuff, expires)
		refreshExpiryCheck(GetTime())
		releaseHeld()
	elseif event == "PLAYER_REGEN_ENABLED" then
		-- Combat over: buffs can be read again, so settle anything that
		-- happened while they were hidden.
		combatEndRetries = COMBAT_END_RETRIES
		onAuraChange()
	elseif event == "PLAYER_CONTROL_GAINED" then
		-- Landed, or regained control (after a stun or fear too). Wait a frame
		-- so UnitOnTaxi has settled; retryLanding retries if it has not.
		landingRetries = LANDING_RETRIES
		if not landingCheckQueued then
			landingCheckQueued = true
			C_Timer.After(0, retryLanding)
		end
	elseif event == "PLAYER_UPDATE_RESTING" then
		-- Left (or entered) a city or inn.
		releaseHeld()
	elseif event == "UNIT_AURA" then
		onAuraChange()
	end
end)

SLASH_FEELINGPECKISH1 = "/peckish"
SLASH_FEELINGPECKISH2 = "/peck" -- short form, same command
SlashCmdList.FEELINGPECKISH = function(msg)
	local command = Core.parseCommand(msg)
	if command == "open" then
		if ns.Options then
			ns.Options.Toggle()
		end
	elseif command == "on" or command == "off" then
		local enabled = command == "on"
		ns.getSettings().enabled = enabled
		if enabled then
			say("on. Snack alerts armed.")
		else
			cancelSeries()
			say("off. Starve in peace.")
		end
		if ns.Options then
			ns.Options.SyncEnabled(enabled)
		end
	elseif command == "test" then
		-- A sample message, whatever the settings say. Changes nothing.
		say(pick("general"))
	else
		say((isEnabled() and "on" or "off") .. ". " .. USAGE)
	end
end
