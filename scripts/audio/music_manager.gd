extends AudioStreamPlayer

const DEATH_MUSIC_FADE_START_DB: float = -35.0
const DEATH_MUSIC_FADE_DURATION: float = 2.0

var level_completed: bool = false
var death_audio_active: bool = false
var music_paused_for_death: bool = false
var normal_music_volume_db: float = -2.0
var music_fade_tween: Tween

@onready var dramatic_player: AudioStreamPlayer = $DramaticPlayer
@onready var female_laugh_player: AudioStreamPlayer = $FemaleLaughPlayer
@onready var disappear_player: AudioStreamPlayer = $DisappearPlayer


func _ready() -> void:
	normal_music_volume_db = volume_db
	var music_track := stream as AudioStreamMP3
	if music_track != null:
		music_track.loop = true

	if not playing:
		play()


func pause_music() -> void:
	if level_completed:
		return
	music_paused_for_death = true
	stream_paused = true
	_cancel_music_fade()
	volume_db = normal_music_volume_db


func resume_music() -> void:
	if level_completed or not music_paused_for_death:
		return
	_cancel_music_fade()
	volume_db = DEATH_MUSIC_FADE_START_DB
	stream_paused = false
	music_paused_for_death = false
	music_fade_tween = create_tween()
	music_fade_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	music_fade_tween.tween_property(
		self,
		"volume_db",
		normal_music_volume_db,
		DEATH_MUSIC_FADE_DURATION
	)


func restart_music() -> void:
	_cancel_music_fade()
	level_completed = false
	music_paused_for_death = false
	stream_paused = false
	volume_db = normal_music_volume_db
	stop()
	play(0.0)


func stop_music() -> void:
	_cancel_music_fade()
	level_completed = true
	music_paused_for_death = false
	stream_paused = false
	volume_db = normal_music_volume_db
	stop()


func play_death_audio() -> void:
	if level_completed or death_audio_active:
		return
	reset_death_audio()
	death_audio_active = true
	dramatic_player.play(0.0)
	female_laugh_player.play(0.0)
	disappear_player.play(0.0)


func stop_death_audio() -> void:
	dramatic_player.stop()
	female_laugh_player.stop()
	disappear_player.stop()
	death_audio_active = false


func reset_death_audio() -> void:
	stop_death_audio()
	dramatic_player.stream_paused = false
	female_laugh_player.stream_paused = false
	disappear_player.stream_paused = false


func _cancel_music_fade() -> void:
	if music_fade_tween != null and music_fade_tween.is_running():
		music_fade_tween.kill()
	music_fade_tween = null
