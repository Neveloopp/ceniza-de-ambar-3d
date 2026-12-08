extends Node
## Señales compartidas entre la interfaz, el mundo y los actores.
## No contiene lógica de juego.

signal stats_changed
signal notification(text: String)
signal objective_changed(text: String)
signal boss_health_changed(boss_name: String, hp: int, max_hp: int, phase: int, visible: bool)
signal settings_changed
signal touch_controls_changed(enabled: bool)
signal player_died
signal player_respawned
signal victory_reached
signal return_to_title_requested
