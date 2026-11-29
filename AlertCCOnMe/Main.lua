local addonName, ns = ...

local Util = ns.Util
local L = ns.L

local function NormalizeDb(db)
	local modeValid = false
	for _, mode in pairs(ns.SoundModes) do
		if db.Sound.Mode == mode then
			modeValid = true
		end
	end
	if not modeValid then
		db.Sound.Mode = ns.Defaults.Sound.Mode
	end
	if not Util.IsSafeFormat(db.Visual.TextFormat) then
		db.Visual.TextFormat = ns.Defaults.Visual.TextFormat
	end
	-- 1.0.0 had voice callouts and shipped its own sound files.
	db.Sound.Voice, db.Sound.VoicePack, db.Sound.File = nil, nil, nil
end

-- Called after any option change.
function ns.ApplySettings()
	ns.Display.ApplySettings()
	ns.CastWatcher.RescanAll()
end

function ns.RunTest()
	ns.Display.ShowTest(3)
	ns.Sound.Play(ns.db.Sound.Alert, ns.db.Sound.Channel)
end

local function SetLocked(locked)
	ns.db.Locked = locked
	ns.ApplySettings()
	Util.Print(locked and L.LockedMsg or L.Unlocked)
end
ns.SetLocked = SetLocked

local function HandleSlash(message)
	local command, rest = (message or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
	if command == "" or command == "options" or command == "config" then
		ns.SettingsUI.Open()
	elseif command == "test" then
		ns.RunTest()
	elseif command == "unlock" or command == "move" then
		SetLocked(false)
	elseif command == "lock" then
		SetLocked(true)
	elseif command == "reset" then
		ns.Display.ResetPosition()
		Util.Print(L.ResetMsg)
	elseif command == "list" then
		ns.Probe.List()
	elseif command == "perf" then
		ns.Probe.Perf()
	elseif command == "spells" then
		ns.SettingsUI.OpenSpellList()
	elseif command == "add" then
		local _, result = ns.SpellList.Add(rest)
		Util.Print(result)
	elseif command == "remove" then
		local spellID = tonumber(rest)
		if spellID and ns.SpellList.IsListed(spellID) then
			ns.SpellList.Remove(spellID)
			Util.Print(L.RemovedMsg:format(spellID))
		else
			Util.Print(L.NotListedMsg:format(rest))
		end
	elseif command == "probe" then
		ns.Probe.Run(rest)
	elseif command == "debug" then
		ns.CastWatcher.SetDebug(not ns.CastWatcher.IsDebug())
		Util.Print("debug " .. (ns.CastWatcher.IsDebug() and "on" or "off"))
	elseif command == "speaktest" and rest == "check" then
		-- Queued: expect "one", "two", silence, "four" if volume tags work.
		local pick = C_CurveUtil.EvaluateColorValueFromBoolean
		Util.Print(('speaktest check: true->%s false->%s tag=%s'):format(
			tostring(pick(true, 1, 0)), tostring(pick(false, 1, 0)), '<volume level="' .. pick(true, 1, 0) .. '00">'))
		-- PlayerIsSpellTarget is always secret, so any target gives a secret to test math on.
		local okMath = pcall(function()
			return pick(PlayerIsSpellTarget("target"), 1, 0) * pick(PlayerIsSpellTarget("target"), 1, 0) * 100
		end)
		-- PlaySound is documented untainted-only for secrets; this confirms it in game.
		local okSound = pcall(PlaySound, 8959, "Master", false, false, nil, pick(PlayerIsSpellTarget("target"), 1, 0))
		Util.Print(("speaktest check: secret math %s, secret PlaySound volume %s"):format(
			tostring(okMath), tostring(okSound)))
		local voice = C_VoiceChat.GetTtsVoices()[1].voiceID
		-- "five": an inner volume tag overrides the outer one, so nesting can't combine two answers.
		for _, text in ipairs({ "one", '<volume level="100">two</volume>', '<volume level="0">three</volume>', "four",
			'<volume level="0"><volume level="100">five</volume></volume>', "six" }) do
			C_VoiceChat.SpeakText(voice, text, 0, 100, false)
		end
	elseif command == "speaktest" then
		ns.CastWatcher.speakTest = not ns.CastWatcher.speakTest
		Util.Print("speaktest " .. (ns.CastWatcher.speakTest and "on" or "off"))
	elseif command == "sound" then
		ns.db.Sound.PreCast = not ns.db.Sound.PreCast
		Util.Print(ns.db.Sound.PreCast and L.SoundOn or L.SoundOff)
	elseif command == "on" or command == "off" then
		ns.db.Enabled = command == "on"
		ns.ApplySettings()
		Util.Print(ns.db.Enabled and L.Enabled or L.Disabled)
	elseif command == "status" then
		local zone, active = ns.CastWatcher.ZoneState()
		Util.Print(("enabled=%s zone=%s (%s) mode=%s preCast=%s sound=%s requireCC=%s"):format(
			tostring(ns.db.Enabled), zone or "other", active and "on" or "off", ns.db.Sound.Mode,
			tostring(ns.db.Sound.PreCast), ns.db.Sound.Alert, tostring(ns.db.RequireCC)))
	else
		Util.Print(L.Help)
	end
end

function AlertCCOnMe_OnCompartmentClick()
	ns.SettingsUI.Open()
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 ~= addonName then
			return
		end
		AlertCCOnMeDB = AlertCCOnMeDB or {}
		Util.CopyDefaults(ns.Defaults, AlertCCOnMeDB)
		ns.db = AlertCCOnMeDB
		NormalizeDb(ns.db)
		ns.SpellList.Rebuild()

		ns.Display.Initialize()
		ns.CastWatcher.Initialize()
		ns.SettingsUI.Register()

		SLASH_ALERTCCONME1 = "/accm"
		SLASH_ALERTCCONME2 = "/alertcc"
		SlashCmdList.ALERTCCONME = HandleSlash

		self:UnregisterEvent("ADDON_LOADED")
		self:RegisterEvent("PLAYER_LOGIN")
	elseif event == "PLAYER_LOGIN" then
		local version = C_AddOns.GetAddOnMetadata(addonName, "Version") or "?"
		-- The packager writes the tag here; a git checkout still has the placeholder.
		if version:find("^@") then
			version = "dev"
		end
		Util.Print(L.Loaded:format(version))
	end
end)
