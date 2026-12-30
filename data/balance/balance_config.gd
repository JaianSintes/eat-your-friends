class_name BalanceConfig
extends Resource
## Numbers of the game rules (GDD, Annex A.1). The values live only in balance_config.tres.

const HUNGER_PHASES: int = 3
## Fields where zero is a valid value: no wall reach, and the first phase starts at once.
const CAN_BE_ZERO: Array[StringName] = [&"hunger_phase_start", &"smell_wall_radius_by_phase"]
## Pairs that only make sense in this order: the first one is the smaller.
const ASCENDING: Array[Array] = [
	[&"max_standing_height", &"grab_max_height"],
	[&"throw_max_distance", &"throw_max_distance_band"],
	[&"fire_smoke_start", &"fire_alarm_start"],
	[&"fire_alarm_start", &"fire_exit_unlock"],
	[&"smoke_view_distance", &"smoke_view_distance_ingredients"],
	[&"voice_clear_radius", &"voice_max_radius"],
	[&"voice_wall_clear_radius", &"voice_wall_max_radius"],
	[&"footstep_radius_crouch", &"footstep_radius_walk"],
	[&"footstep_radius_walk", &"footstep_radius_sprint"],
	[&"item_noise_radius_small", &"item_noise_radius_loud"],
	[&"chef_footstep_radius_crouch", &"chef_footstep_radius_stand"],
	[&"music_tension_full", &"music_tension_start"],
	[&"music_tension_full_chef_crouched", &"music_tension_start_chef_crouched"],
]

@export_group("Match")
@export var chef_spawn_min_path_distance: float
@export var load_timeout: float
@export var disconnect_timeout: float
@export var results_duration: float
@export var speed_tolerance: float
@export var interact_ray_length: float
@export var ingredient_size: int
@export var max_standing_height: float

@export_group("Exit and last survivor")
@export var exit_open_duration: float
@export var exit_closed_reveal_interval: float
@export var last_survivor_duration: float
@export var last_survivor_reveal_interval: float
@export var reveal_silhouette_duration: float

@export_group("Capture and grab")
@export var dressing_condiment_count: int
@export var marinate_duration: float
@export var eat_duration: float
@export var rescue_hold_time: float
@export var grab_range: float
@export var grab_half_angle: float
@export var grab_max_height: float
@export var grab_latency_margin: float
@export var chef_stun_duration: float
@export var knife_range: float

@export_group("Smell and hunger")
@export var smell_channel_time: float
@export var smell_reveal_duration: float
@export var smell_trail_duration: float
@export var smell_trail_blur: float
@export var hunger_phase_start: PackedFloat64Array
@export var smell_radius_by_phase: PackedFloat64Array
@export var smell_sound_radius_by_phase: PackedFloat64Array
@export var smell_cooldown_by_phase: PackedFloat64Array
@export var smell_wall_radius_by_phase: PackedFloat64Array
@export var chef_speed_by_phase: PackedFloat64Array

@export_group("Tasks")
@export var tasks_required: int
@export var fuse_install_hold: float
@export var grate_total_time: float
@export var grate_noise_radius: float
@export var freight_lift_inner_hold: float
@export var twin_switch_window: float
@export var twin_switch_min_path_distance: float
@export var item_respawn_delay: float

@export_group("Objects")
@export var ingredient_item_slots: int
@export var chef_item_slots: int
@export var throw_charge_time: float
@export var throw_max_distance: float
@export var throw_max_distance_band: float
@export var throw_lift: float
@export var throw_latency_margin: float
@export var item_drop_distance: float
@export var item_loss_distance: float
@export var item_gravity: float
@export var item_respawn_consumed_delay: float
@export var item_noise_radius_small: float
@export var item_noise_radius_loud: float
@export var screen_stain_duration: float

@export_group("Traps")
@export var trap_min_distance: float
@export var trap_place_distance: float
@export var trap_radius: float
@export var trap_visibility: float
@export var trap_escape_sequences: int
@export var trap_rescue_hold: float

@export_group("Fire")
@export var fire_smoke_start: float
@export var fire_alarm_start: float
@export var fire_exit_unlock: float
@export var fire_exit_relock_delay: float
@export var fire_cooldown: float
@export var smoke_view_distance: float
@export var extinguisher_range: float
@export var extinguisher_fire_range: float
@export var extinguisher_hold: float
@export var extinguisher_recharge_hold: float
@export var power_cut_hold: float
@export var power_restore_hold: float
@export var missions_per_ingredient: int
@export var missions_for_map: int
@export var veteran_hide_distance: float
@export var veteran_view_angle: float
@export var cling_film_duration: float
@export var butter_grace_time: float
@export var ham_knife_stun: float
@export var ham_knife_cooldown: float
@export var hatch_open_duration: float
@export var cook_duration: float
@export var dish_trash_hold: float
@export var rush_chili_speed_factor: float
@export var quick_marinade_duration: float
@export var keen_nose_range: float
@export var keen_nose_duration: float
@export var long_spaghetti_grab_range: float
@export var fireproof_put_out_hold: float
@export var express_cook_duration: float
@export var lock_tart_duration: float
@export var sous_croissant_item_slots: int
@export var chef_disguise_duration: float
@export var smoke_view_distance_ingredients: float

@export_group("Voice, noise and music")
@export var voice_clear_radius: float
@export var voice_max_radius: float
@export var voice_wall_clear_radius: float
@export var voice_wall_max_radius: float
@export var footstep_radius_crouch: float
@export var footstep_radius_walk: float
@export var footstep_radius_sprint: float
@export var chef_footstep_radius_stand: float
@export var chef_footstep_radius_crouch: float
@export var sfx_wall_radius_factor: float
@export var music_tension_start: float
@export var music_tension_full: float
@export var music_tension_start_chef_crouched: float
@export var music_tension_full_chef_crouched: float


## Fields without a valid value. Empty when everything is right.
func find_problems() -> PackedStringArray:
	var problems: PackedStringArray = []
	for property: Dictionary in get_property_list():
		var usage: int = property["usage"]
		if not usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var field: StringName = property["name"]
		if property["type"] == TYPE_PACKED_FLOAT64_ARRAY:
			problems.append_array(_problems_by_phase(field))
		else:
			var value: float = get(field)
			if value <= 0.0:
				problems.append("%s must be greater than 0" % field)
	for index: int in range(1, hunger_phase_start.size()):
		if hunger_phase_start[index] <= hunger_phase_start[index - 1]:
			problems.append("hunger_phase_start must grow from one phase to the next")
			break
	for pair: Array in ASCENDING:
		var smaller: StringName = pair[0]
		var greater: StringName = pair[1]
		var low: float = get(smaller)
		var high: float = get(greater)
		if low >= high:
			problems.append("%s must be less than %s" % [smaller, greater])
	return problems


func _problems_by_phase(field: StringName) -> PackedStringArray:
	var values: PackedFloat64Array = get(field)
	if values.size() != HUNGER_PHASES:
		return ["%s needs one value for each of the %d phases" % [field, HUNGER_PHASES]]
	for value: float in values:
		if value < 0.0 or (value == 0.0 and field not in CAN_BE_ZERO):
			return ["%s has a value that is not valid: %s" % [field, value]]
	return []
