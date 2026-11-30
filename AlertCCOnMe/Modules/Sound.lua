local _, ns = ...

local Sound = {}
ns.Sound = Sound

local lastPreCastAt

-- An unknown name (e.g. a sound saved by an older version) plays the default.
function Sound.Find(name)
	local fallback
	for _, option in ipairs(ns.AlertSounds) do
		if option.Value == name then
			return option
		end
		if option.Value == ns.Defaults.Sound.Alert then
			fallback = option
		end
	end
	return fallback
end

function Sound.Play(name, channel)
	local option = Sound.Find(name)
	if option.File then
		PlaySoundFile(option.File, channel or "Master")
	else
		PlaySound(option.Kit, channel or "Master")
	end
end

-- Experiment (/accm speaktest): the game's text-to-speech accepts secret text, so a
-- secret yes/no turned into a volume tag can be heard without the addon reading it.
-- No math on secrets and an inner volume tag overrides an outer one, so both answers
-- are folded into one number: isCC's 1/0 is passed as onMe's "if true" value.
-- Color values are 0..1, so the tag is built as "1" .. "00" or "0" .. "00".
function Sound.SpeakGated(cast, eval)
	local SafeCall = ns.Util.SafeCall
	local pick = C_CurveUtil.EvaluateColorValueFromBoolean
	local steps = {}
	local ok, ifOnMe = true, 1
	if ns.db.RequireCC then
		ok, ifOnMe = SafeCall(pick, eval.isCC, 1, 0)
		steps[#steps + 1] = "isCC->number " .. tostring(ok)
	end
	local volume
	if ok then
		ok, volume = SafeCall(pick, eval.onMe, ifOnMe, 0)
		steps[#steps + 1] = "AND " .. tostring(ok)
	end
	if not ok then
		ns.Util.Print("speaktest: " .. table.concat(steps, ", "))
		return
	end
	-- The spell name is secret in arena too; fall back to a fixed phrase if it can't join.
	local named, text = SafeCall(function()
		return '<volume level="' .. volume .. '00">' .. cast.name .. ' on you</volume>'
	end)
	steps[#steps + 1] = "name " .. tostring(named)
	if not named then
		text = '<volume level="' .. volume .. '00">Crowd control on you</volume>'
	end
	local voice = C_VoiceChat.GetTtsVoices()[1].voiceID
	steps[#steps + 1] = "speak " .. tostring((SafeCall(C_VoiceChat.SpeakText, voice, text, 0, 100, true)))
	ns.Util.Print("speaktest: " .. table.concat(steps, ", "))
end

-- Global, not per caster: one enemy is often visible through several tokens at once
-- (arena1 + its nameplate + target), and their GUIDs are secret in arena.
function Sound.PlayPreCast()
	local db = ns.db.Sound
	local now = GetTime()
	if lastPreCastAt and now - lastPreCastAt < (db.Throttle or 0) then
		return false
	end
	lastPreCastAt = now
	Sound.Play(db.Alert, db.Channel)
	return true
end
