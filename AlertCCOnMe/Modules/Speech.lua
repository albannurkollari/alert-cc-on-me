local _, ns = ...

local Util = ns.Util
local SafeCall = Util.SafeCall
local L = ns.L

local Speech = {}
ns.Speech = Speech

-- The game's text-to-speech accepts secret text from addon code; PlaySound doesn't. So
-- in arena, where the spell and its target are secret, the callout carries a volume tag
-- built from those secrets: the game reads "100" or "000", the addon never learns which.
-- Verified in game (12.1.5): math on secrets is refused and an inner volume tag
-- overrides an outer one, so both answers fold into one 1/0 by passing the CC answer as
-- the aimed-at-me answer's "if true" value. Color values are 0..1, hence digit .. "00".

-- Installed voices as dropdown entries, read when the dropdown opens.
function Speech.VoiceOptions()
	local entries = { { Value = "", Text = L.SpeechVoiceDefault } }
	local ok, voices = SafeCall(C_VoiceChat and C_VoiceChat.GetTtsVoices)
	if ok and type(voices) == "table" then
		for _, voice in ipairs(voices) do
			entries[#entries + 1] = { Value = voice.name, Text = voice.name }
		end
	end
	return entries
end

-- The saved name, else the voice picked in the game's own text-to-speech options.
local function VoiceID()
	local ok, voices = SafeCall(C_VoiceChat and C_VoiceChat.GetTtsVoices)
	if not ok or type(voices) ~= "table" or #voices == 0 then
		return nil
	end
	local wanted = ns.db.Speech.Voice
	for _, voice in ipairs(voices) do
		if voice.name == wanted then
			return voice.voiceID
		end
	end
	local okGame, gameVoice = SafeCall(C_TTSSettings and C_TTSSettings.GetVoiceOptionID, 0)
	if okGame and type(gameVoice) == "number" then
		return gameVoice
	end
	return voices[1].voiceID
end

local function Say(text)
	local voice = VoiceID()
	if voice == nil then
		return false
	end
	local db = ns.db.Speech
	-- Overlapping: a silent callout for a cast at someone else must not delay a real one.
	return (SafeCall(C_VoiceChat.SpeakText, voice, text, db.Rate, db.Volume, true))
end

-- 1 when the alert applies, else 0; secret whenever an answer is. nil if unusable.
local function Gate(eval)
	local pick = C_CurveUtil and C_CurveUtil.EvaluateColorValueFromBoolean
	local ifOnMe = 1
	if ns.db.RequireCC then
		-- No CC answer (refused since 12.1.7 for hidden spells): stay silent.
		if eval.isCC == nil then
			return nil
		end
		local ok, value = SafeCall(pick, eval.isCC, 1, 0)
		if not ok then
			return nil
		end
		ifOnMe = value
	end
	local ok, value = SafeCall(pick, eval.onMe, ifOnMe, 0)
	if ok then
		return value
	end
end

local function Escape(text)
	return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

function Speech.Announce(cast, eval)
	local gate = Gate(eval)
	if gate == nil then
		return false
	end
	local open = '<volume level="' .. gate .. '00">'
	-- A secret name can't be escaped, but concatenation keeps it secret and speakable.
	local name = cast.name
	if not Util.IsSecret(name) then
		name = type(name) == "string" and Escape(name) or nil
	end
	local ok, text = SafeCall(function()
		return open .. name .. L.SpeechOnYou .. "</volume>"
	end)
	if not ok then
		text = open .. L.SpeechFallback .. "</volume>"
	end
	return Say(text)
end

function Speech.Preview()
	return Say(L.TestText .. L.SpeechOnYou)
end
