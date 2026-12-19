class_name WeaponData
extends Resource
## A melee combo described as data. A different file means a different weapon,
## with no code changes: daggers, fists, greatswords and spears are all WeaponData.

@export var display_name: String = "Weapon"
@export_multiline var description: String = ""
## The hits in order. Pressing attack again during a hit chains the next one.
@export var combo: Array[AttackStep] = []
## Pause longer than this between hits and the combo starts over.
@export var combo_reset_time: float = 0.4
## Visual only: length of the placeholder blade.
@export var blade_length: float = 1.3
