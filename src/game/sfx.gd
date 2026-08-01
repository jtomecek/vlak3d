class_name Sfx
extends Node

## PC-speaker sound effects reproduced from the 1993 DOS original (VLAK.ASM).
##
## The original drove the PC speaker via PIT channel 2: it wrote a 16-bit
## "divisor" to port 42h, producing a square wave at
## `frequency = 1193182 / divisor`. Each sound is simply a sequence of
## divisors, held one per DOS timer tick (18.2065 Hz => 54.925 ms/tick),
## except the level-complete warble, which switches every 2 ms (see Start7).
##
## This class pre-renders each sound to a 16-bit mono square-wave
## AudioStreamWAV at startup and plays it back through a dedicated
## AudioStreamPlayer per sound, so one sound never cuts another off.

const PIT_CLOCK_HZ := 1193182.0
const DOS_TICK_SECONDS := 0.054925  # 1 / 18.2065 Hz, the original's timer tick

# TabSLok dw 166,254,365 - "zvuk lokomotivy" (locomotive sound). Three
# divisors, one per DOS tick, played on every tick the train moves.
const STEP_DIVISORS: Array[int] = [166, 254, 365]

# TabSVec dw 400,600,800,1000,1200,1400,1600,1800,2000,1800,1600,1400,1200,
# 1000,800,600,400,200 - "zvuk veci" (item sound). 18 divisors, one per tick.
const PICKUP_DIVISORS: Array[int] = [
	400, 600, 800, 1000, 1200, 1400, 1600, 1800, 2000, 1800,
	1600, 1400, 1200, 1000, 800, 600, 400, 200,
]

# Start7 level-complete warble: ax starts at 800 (fixed tone), bx starts at
# 2200 and drops by 8 every iteration. Each iteration plays ax, swaps ax/bx,
# waits 2ms, plays ax (now the other register), swaps back, waits 2ms, then
# bx -= 8. 250 iterations total, so the "800" tone alternates with a tone
# descending from divisor 2200 (542 Hz) toward divisor ~208 (5735 Hz).
const COMPLETE_TONE_A_DIVISOR := 800
const COMPLETE_TONE_B_START_DIVISOR := 2200
const COMPLETE_ITERATIONS := 250
const COMPLETE_TONE_SECONDS := 0.002  # each of the two tones per iteration

# CitVyb explosion loop: 120 steps, one per DOS tick. At step i counting
# 120 down to 1, divisor = (420 - i) * 16 + a pseudo-random value the
# original pulled from its own code bytes, masked to 0x0FFF (0..4095).
# The original ran 120 steps (~6.6 s), which drags in a game you restart often.
# We play 36 steps (~2.0 s) but sample i across the original's full 120..1
# range, so the pitch still completes its whole descent - just faster. Cutting
# the sequence short instead would stop partway down and lose the falling
# character that makes it read as a crash.
const CRASH_STEPS := 36
const CRASH_ORIGINAL_STEPS := 120
const CRASH_RANDOM_MASK := 0x0FFF

const SAMPLE_RATE := 22050
const AMPLITUDE := 0.25  # fraction of int16 full scale - square waves are harsh

var _step_player: AudioStreamPlayer
var _pickup_player: AudioStreamPlayer
var _complete_player: AudioStreamPlayer
var _crash_player: AudioStreamPlayer


func _ready() -> void:
	_step_player = _make_player(build_step_stream())
	_pickup_player = _make_player(build_pickup_stream())
	_complete_player = _make_player(build_complete_stream())
	_crash_player = _make_player(build_crash_stream())


func _make_player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	return p


func play_step() -> void:
	# The chuff (~0.1648s) is slightly shorter than one train tick (0.165s),
	# so retriggering play() every tick lands just after the previous chuff
	# finished on its own - no cut-off, no overlap, no audible stutter.
	if _step_player:
		_step_player.play()


func play_pickup() -> void:
	if _pickup_player:
		_pickup_player.play()


func play_complete() -> void:
	if _complete_player:
		_complete_player.play()


func play_crash() -> void:
	if _crash_player:
		_crash_player.play()


func stop_all() -> void:
	for p in [_step_player, _pickup_player, _complete_player, _crash_player]:
		if p:
			p.stop()


static func divisor_to_freq(divisor: int) -> float:
	return PIT_CLOCK_HZ / float(divisor)


static func build_step_stream() -> AudioStreamWAV:
	return _build_stream(STEP_DIVISORS, DOS_TICK_SECONDS)


static func build_pickup_stream() -> AudioStreamWAV:
	return _build_stream(PICKUP_DIVISORS, DOS_TICK_SECONDS)


static func build_complete_stream() -> AudioStreamWAV:
	return _build_stream(complete_divisors(), COMPLETE_TONE_SECONDS)


## Replays the Start7 register dance to produce the exact divisor sequence.
static func complete_divisors() -> Array[int]:
	var out: Array[int] = []
	var ax := COMPLETE_TONE_A_DIVISOR
	var bx := COMPLETE_TONE_B_START_DIVISOR
	for _i in COMPLETE_ITERATIONS:
		out.append(ax)
		var tmp := ax
		ax = bx
		bx = tmp
		out.append(ax)
		tmp = ax
		ax = bx
		bx = tmp
		bx -= 8
	return out


## rng is injectable so tests can pin the "random" jitter reproducibly; real
## playback lets it default to a freshly-seeded generator.
static func build_crash_stream(rng: RandomNumberGenerator = null) -> AudioStreamWAV:
	return _build_stream(crash_divisors(rng), DOS_TICK_SECONDS)


static func crash_divisors(rng: RandomNumberGenerator = null) -> Array[int]:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var out: Array[int] = []
	for k in CRASH_STEPS:
		# Walk i across the original's full 120..1 sweep in CRASH_STEPS strides
		# rather than truncating it, so the whole pitch descent still happens.
		var i := int(round(lerpf(float(CRASH_ORIGINAL_STEPS), 1.0,
				float(k) / float(CRASH_STEPS - 1))))
		var base := (420 - i) * 16
		var jitter := rng.randi() & CRASH_RANDOM_MASK
		out.append(base + jitter)
	return out


static func _build_stream(divisors: Array[int], segment_seconds: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	for divisor in divisors:
		data.append_array(_square_wave_segment(divisor, segment_seconds))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


static func _square_wave_segment(divisor: int, seconds: float) -> PackedByteArray:
	var freq := divisor_to_freq(divisor)
	var n := int(round(seconds * float(SAMPLE_RATE)))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var half_period_samples := (float(SAMPLE_RATE) / freq) / 2.0
	var amp := int(AMPLITUDE * 32767.0)
	for i in n:
		var in_high := int(float(i) / half_period_samples) % 2 == 0
		bytes.encode_s16(i * 2, amp if in_high else -amp)
	return bytes
