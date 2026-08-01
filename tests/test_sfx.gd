extends TestCase

const EPS_HZ := 0.01
const EPS_SEC := 0.01
const INT16_MAX := 32767


func test_divisor_to_freq_matches_pit_formula() -> void:
	# frequency = 1193182 / divisor, per PIT channel 2 as programmed via port 42h.
	for divisor in [166, 254, 365, 400, 2000, 800, 2200]:
		var want := 1193182.0 / float(divisor)
		assert_true(absf(Sfx.divisor_to_freq(divisor) - want) < EPS_HZ,
				"divisor %d: got %f, want %f" % [divisor, Sfx.divisor_to_freq(divisor), want])


func test_step_divisors_match_original_tabslok() -> void:
	# TabSLok dw 166,254,365 - "zvuk lokomotivy"
	assert_eq(Sfx.STEP_DIVISORS, [166, 254, 365] as Array[int])


func test_pickup_divisors_match_original_tabsvec() -> void:
	# TabSVec dw 400,600,800,1000,1200,1400,1600,1800,2000,1800,1600,1400,
	# 1200,1000,800,600,400,200 - "zvuk veci"
	assert_eq(Sfx.PICKUP_DIVISORS, [
		400, 600, 800, 1000, 1200, 1400, 1600, 1800, 2000, 1800,
		1600, 1400, 1200, 1000, 800, 600, 400, 200,
	] as Array[int])


func test_step_stream_duration_is_three_dos_ticks() -> void:
	# 166,254,365 = one divisor per DOS tick (54.925ms) = ~164.8ms, matching
	# TrainSim.TICK_SECONDS (0.165s): one chuff per train step.
	var wav := Sfx.build_step_stream()
	var duration := _duration_seconds(wav)
	var want := 3.0 * Sfx.DOS_TICK_SECONDS
	assert_true(absf(duration - want) < EPS_SEC,
			"step duration %f, want ~%f (~0.165s)" % [duration, want])


func test_pickup_stream_duration_is_eighteen_dos_ticks() -> void:
	var wav := Sfx.build_pickup_stream()
	var duration := _duration_seconds(wav)
	var want := 18.0 * Sfx.DOS_TICK_SECONDS
	assert_true(absf(duration - want) < EPS_SEC,
			"pickup duration %f, want ~%f (~0.989s)" % [duration, want])


func test_complete_stream_duration_is_about_one_second() -> void:
	# Start7: 250 iterations * 2 tones * 2ms per tone = 1.0s.
	var divisors := Sfx.complete_divisors()
	assert_eq(divisors.size(), Sfx.COMPLETE_ITERATIONS * 2, "500 tone segments")
	var wav := Sfx.build_complete_stream()
	var duration := _duration_seconds(wav)
	assert_true(absf(duration - 1.0) < EPS_SEC,
			"complete duration %f, want ~1.0s" % duration)


func test_crash_stream_is_about_two_seconds() -> void:
	# The original ran 120 DOS ticks (~6.6s); shortened to ~2s because the
	# player restarts often. Pinned against the constant, not a literal, so
	# retuning CRASH_STEPS cannot silently drift from this expectation.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var divisors := Sfx.crash_divisors(rng)
	assert_eq(divisors.size(), Sfx.CRASH_STEPS, "one divisor per step")
	var wav := Sfx.build_crash_stream(RandomNumberGenerator.new())
	var duration := _duration_seconds(wav)
	var want := float(Sfx.CRASH_STEPS) * Sfx.DOS_TICK_SECONDS
	assert_true(absf(duration - want) < EPS_SEC,
			"crash duration %f, want ~%f" % [duration, want])
	assert_true(absf(duration - 2.0) < 0.15,
			"crash should land near 2s, got %f" % duration)


func test_crash_still_sweeps_the_originals_full_pitch_range() -> void:
	# Shortening must compress the sweep, not truncate it: the first and last
	# steps must still sit at the original's endpoints (i=120 and i=1), or the
	# sound stops partway down and loses its falling character.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var divisors := Sfx.crash_divisors(rng)
	var first_base := divisors[0] - (divisors[0] & Sfx.CRASH_RANDOM_MASK)
	assert_true(divisors[0] >= (420 - Sfx.CRASH_ORIGINAL_STEPS) * 16,
			"first step starts at the original's high-pitch end")
	assert_true(divisors[0] < (420 - Sfx.CRASH_ORIGINAL_STEPS) * 16 + 4096,
			"first step within one jitter window of i=120")
	assert_true(divisors[divisors.size() - 1] >= (420 - 1) * 16,
			"last step reaches the original's low-pitch end (i=1)")


func test_complete_divisors_alternate_fixed_tone_with_descending_tone() -> void:
	# Iteration i plays ax (always 800, since it is swapped back each round)
	# then bx-before-decrement (2200, 2192, 2184, ... down by 8 each round).
	var divisors := Sfx.complete_divisors()
	for i in 5:
		assert_eq(divisors[i * 2], 800, "even slots are always the fixed 800 tone")
	assert_eq(divisors[1], 2200, "first descending tone")
	assert_eq(divisors[3], 2192, "second descending tone, down 8")
	assert_eq(divisors[5], 2184, "third descending tone, down 8")
	var last_pair_index := (Sfx.COMPLETE_ITERATIONS - 1) * 2
	assert_eq(divisors[last_pair_index], 800)
	assert_eq(divisors[last_pair_index + 1], 2200 - 8 * (Sfx.COMPLETE_ITERATIONS - 1))


func test_crash_divisors_follow_original_formula() -> void:
	# divisor = (420 - i) * 16 + (rand & 0x0FFF), for i counting 120 down to 1.
	# Two RandomNumberGenerators seeded identically must draw the same
	# sequence, so the formula can be checked against an independent replay.
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 1234
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 1234
	var divisors := Sfx.crash_divisors(rng_a)
	for k in Sfx.CRASH_STEPS:
		var i := int(round(lerpf(float(Sfx.CRASH_ORIGINAL_STEPS), 1.0,
				float(k) / float(Sfx.CRASH_STEPS - 1))))
		var want := (420 - i) * 16 + (rng_b.randi() & Sfx.CRASH_RANDOM_MASK)
		assert_eq(divisors[k], want, "crash divisor at step k=%d (i=%d)" % [k, i])


func test_streams_are_non_empty() -> void:
	assert_true(Sfx.build_step_stream().data.size() > 0)
	assert_true(Sfx.build_pickup_stream().data.size() > 0)
	assert_true(Sfx.build_complete_stream().data.size() > 0)
	assert_true(Sfx.build_crash_stream(RandomNumberGenerator.new()).data.size() > 0)


func test_streams_are_square_waves_not_smooth_ramps() -> void:
	# A square wave takes exactly two extreme values, never anything between -
	# that is the defining, audible character of a PC speaker tone. A smooth
	# (e.g. sine) waveform would produce many distinct sample values instead.
	for wav: AudioStreamWAV in _all_streams():
		var distinct := {}
		var n: int = wav.data.size() / 2
		for i in n:
			distinct[wav.data.decode_s16(i * 2)] = true
		assert_eq(distinct.size(), 2, "square wave must take exactly two sample values")


func test_streams_do_not_clip() -> void:
	for wav: AudioStreamWAV in _all_streams():
		var n: int = wav.data.size() / 2
		var peak := 0
		for i in n:
			peak = maxi(peak, absi(wav.data.decode_s16(i * 2)))
		assert_true(peak < INT16_MAX, "peak sample %d must not clip full scale" % peak)


func test_streams_are_quiet_enough_to_not_be_harsh_at_full_scale() -> void:
	# The task calls for amplitude well below full scale (~0.25). Pin that the
	# extreme sample value is meaningfully quieter than int16 full scale.
	var wav := Sfx.build_step_stream()
	var v := absi(wav.data.decode_s16(0))
	assert_true(v < INT16_MAX / 2, "amplitude should be well below full scale, got %d" % v)
	assert_true(v > 0, "amplitude should not be silent")


func test_streams_are_mono_16_bit() -> void:
	for wav: AudioStreamWAV in _all_streams():
		assert_eq(wav.stereo, false)
		assert_eq(wav.format, AudioStreamWAV.FORMAT_16_BITS)
		assert_eq(wav.mix_rate, Sfx.SAMPLE_RATE)


func _all_streams() -> Array[AudioStreamWAV]:
	return [
		Sfx.build_step_stream(),
		Sfx.build_pickup_stream(),
		Sfx.build_complete_stream(),
		Sfx.build_crash_stream(RandomNumberGenerator.new()),
	]


func _duration_seconds(wav: AudioStreamWAV) -> float:
	var bytes_per_sample := 2  # 16-bit mono
	var n_samples := wav.data.size() / bytes_per_sample
	return float(n_samples) / float(wav.mix_rate)
