class_name VoiceFilterData
extends Resource
## How the voice of who imitates another one changes (GDD, Annex A.7).

## From 0 to 1. With 0 there is no filter.
@export_range(0.0, 1.0) var strength: float = 1.0
## The most that the pitch goes up or down.
@export var max_semitones: float = 9.0
## The most that each part of the voice, low, middle or high, gets louder or quieter.
@export var max_gain_db: float = 9.0
## How much it goes up when nobody has heard the other one yet.
@export var unknown_semitones: float = 4.0
