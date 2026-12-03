extends Node

const SAMPLE_RATE := 22050.0
var _player: AudioStreamPlayer
var _enabled: bool = true

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = -8.0
	add_child(_player)

func set_enabled(value: bool) -> void:
	_enabled = value

func play_click() -> void:
	_play_tones([[660.0, 0.045]])

func play_cash() -> void:
	_play_tones([[880.0, 0.06], [1318.5, 0.11]])

func play_customer() -> void:
	_play_tones([[523.25, 0.05], [659.25, 0.07]])

func play_restock() -> void:
	_play_tones([[440.0, 0.05], [554.37, 0.05], [659.25, 0.08]])

func play_error() -> void:
	_play_tones([[240.0, 0.09], [190.0, 0.11]])

func play_day_end() -> void:
	_play_tones([[523.25, 0.08], [659.25, 0.08], [783.99, 0.08], [1046.5, 0.16]])

func _play_tones(tones: Array) -> void:
	if not _enabled or _player == null:
		return
	var total_samples := 0
	for t in tones:
		total_samples += int(float(t[1]) * SAMPLE_RATE)
	if total_samples <= 0:
		return

	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var offset := 0
	for t in tones:
		var freq: float = float(t[0])
		var dur: float = float(t[1])
		var count: int = int(dur * SAMPLE_RATE)
		for i in range(count):
			var progress := float(i) / maxf(1.0, float(count))
			var env := 1.0 - progress
			if i < 60:
				env *= float(i) / 60.0
			var sample := sin(TAU * freq * (float(i) / SAMPLE_RATE)) * env * 0.45
			var s16 := int(clampf(sample, -1.0, 1.0) * 32767.0)
			data.encode_s16(offset, s16)
			offset += 2

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(SAMPLE_RATE)
	wav.stereo = false
	wav.data = data
	_player.stream = wav
	_player.play()
