class_name ProceduralAudio
extends RefCounted

## Pure-GDScript PCM AudioStreamWAV synthesizer for Neon Nexus.
## Produces seamless looping chill synthwave music, warm city/traffic ambience,
## and distinct musical interaction SFX with zero external dependencies.

const SAMPLE_RATE: int = 22050


static func _make_wav(pcm_bytes: PackedByteArray, loop: bool = false, sample_rate: int = SAMPLE_RATE) -> AudioStreamWAV:
	# Pad 16 trailing silent 16-bit samples (32 bytes) so native Android AudioTrack resamplers
	# (e.g. 22050 Hz -> 48000 Hz cubic interpolation) never read past page boundaries.
	var valid_samples: int = int(pcm_bytes.size() / 2)
	var padded := PackedByteArray(pcm_bytes)
	padded.resize((valid_samples + 16) * 2)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = padded
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = maxi(1, valid_samples - 8)
	return wav


static func _write_i16(buf: PackedByteArray, sample_idx: int, sample_f: float) -> void:
	var s: int = clampi(int(round(sample_f * 32767.0)), -32767, 32767)
	var byte_idx: int = sample_idx * 2
	buf[byte_idx] = s & 0xFF
	buf[byte_idx + 1] = (s >> 8) & 0xFF


static func build_synthwave_music_loop(mobile_lightweight: bool = false) -> AudioStreamWAV:
	# Chill futuristic synthwave chord pad + subtle bass + soft arpeggio
	# Progression: Cmaj9 -> Am9 -> Fmaj7 -> G6 (seamless loop)
	var rate: int = 16000 if mobile_lightweight else SAMPLE_RATE
	var duration: float = 8.0 if mobile_lightweight else 16.0
	var bar_len: float = duration / 4.0
	var total_samples: int = int(duration * float(rate))
	var buf := PackedByteArray()
	buf.resize(total_samples * 2)

	var chords: Array[Array] = [
		[130.81, 196.00, 246.94, 293.66], # Cmaj9
		[110.00, 164.81, 196.00, 246.94], # Am9
		[87.31,  174.61, 220.00, 261.63], # Fmaj7
		[98.00,  196.00, 246.94, 329.63], # G6
	]
	var arp_notes: Array[Array] = [
		[523.25, 659.25, 783.99, 987.77],
		[440.00, 523.25, 659.25, 783.99],
		[349.23, 440.00, 523.25, 659.25],
		[392.00, 493.88, 587.33, 659.25],
	]

	var arp_step: float = 0.5
	var lp_state: float = 0.0

	for i in range(total_samples):
		var t: float = float(i) / float(rate)
		var bar_idx: int = int(floor(t / bar_len)) % 4
		var bar_t: float = fmod(t, bar_len)

		# Smooth crossfade envelope at bar edges to eliminate clicks
		var bar_env: float = clampf(bar_t / 0.25, 0.0, 1.0) * clampf((bar_len - bar_t) / 0.25, 0.0, 1.0)
		var chord: Array = chords[bar_idx]
		var pad: float = 0.0
		for n_idx in range(chord.size()):
			var freq: float = float(chord[n_idx])
			var ph: float = t * freq * TAU
			# Soft warm detuned sine + gentle 2nd harmonic
			var voice: float = sin(ph) * 0.75 + sin(ph * 2.0 + 0.3) * 0.15
			pad += voice
		pad = (pad / float(chord.size())) * 0.24 * (0.45 + 0.55 * bar_env)

		# Gentle bass pulse
		var bass_freq: float = float(chord[0]) * 0.5
		var pulse_env: float = exp(-fmod(t, 1.0) * 3.2)
		var bass: float = sin(t * bass_freq * TAU) * 0.16 * (0.5 + 0.5 * pulse_env)

		# Soft crystalline neon arpeggio
		var step_idx: int = int(floor(bar_t / arp_step)) % 4
		var step_t: float = fmod(bar_t, arp_step)
		var arp_freq: float = float(arp_notes[bar_idx][step_idx])
		var arp_env: float = clampf(step_t / 0.015, 0.0, 1.0) * exp(-step_t * 6.5)
		var arp: float = sin(t * arp_freq * TAU) * 0.09 * arp_env

		var mix: float = pad + bass + arp
		# Subtle one-pole warm low-pass polish
		lp_state = lp_state + 0.32 * (mix - lp_state)
		# Loop seam soft fade (first/last 60ms)
		var seam: float = clampf(t / 0.06, 0.0, 1.0) * clampf((duration - t) / 0.06, 0.0, 1.0)
		_write_i16(buf, i, lp_state * seam)

	return _make_wav(buf, true, rate)


static func build_city_ambient_loop(mobile_lightweight: bool = false) -> AudioStreamWAV:
	# Soothing futuristic city breeze & distant soft traffic murmur
	var rate: int = 16000 if mobile_lightweight else SAMPLE_RATE
	var duration: float = 4.0 if mobile_lightweight else 8.0
	var total_samples: int = int(duration * float(rate))
	var buf := PackedByteArray()
	buf.resize(total_samples * 2)

	var rng := RandomNumberGenerator.new()
	rng.seed = 918273
	var lp1: float = 0.0
	var lp2: float = 0.0

	for i in range(total_samples):
		var t: float = float(i) / float(rate)
		var white: float = rng.randf_range(-1.0, 1.0)
		# Two-pole smooth low-pass filter for warm distant urban airflow
		lp1 = lp1 + 0.045 * (white - lp1)
		lp2 = lp2 + 0.035 * (lp1 - lp2)
		# Subtle slow traffic tide modulation
		var tide: float = 0.72 + 0.28 * sin((t / duration) * TAU)
		# Soft electric skyline low hum
		var hum: float = (sin(t * 65.4 * TAU) * 0.04 + sin(t * 98.0 * TAU) * 0.025) * tide
		var sample: float = (lp2 * 1.65 * tide + hum) * 0.42
		var seam: float = clampf(t / 0.12, 0.0, 1.0) * clampf((duration - t) / 0.12, 0.0, 1.0)
		_write_i16(buf, i, sample * seam)

	return _make_wav(buf, true, rate)


static func build_chord_sfx(freqs: Array[float], duration: float = 0.45, volume: float = 0.5, stagger: float = 0.055) -> AudioStreamWAV:
	var total_samples: int = int(duration * float(SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(total_samples * 2)

	for i in range(total_samples):
		var t: float = float(i) / float(SAMPLE_RATE)
		var acc: float = 0.0
		for n in range(freqs.size()):
			var local_t: float = t - float(n) * stagger
			if local_t < 0.0:
				continue
			var env: float = clampf(local_t / 0.01, 0.0, 1.0) * exp(-local_t * 7.5)
			var f: float = freqs[n]
			acc += (sin(local_t * f * TAU) * 0.8 + sin(local_t * f * 2.0 * TAU) * 0.2) * env
		var tail: float = clampf((duration - t) / 0.025, 0.0, 1.0)
		_write_i16(buf, i, (acc / maxf(1.0, float(freqs.size()))) * volume * tail)

	return _make_wav(buf, false)
