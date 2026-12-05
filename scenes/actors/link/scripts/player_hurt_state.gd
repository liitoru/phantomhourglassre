class_name PlayerHurtState
extends ActorState

@onready var recover_timer: Timer = $RecoverTimer

var animation_tree_manager: AnimationTreeManager
var health_component: HealthComponent

var attack_origin: Vector3

var turn_weight_keep: float

func _ready() -> void:
	super()
	animation_tree_manager = my_actor.get_component("AnimationTreeManager")
	await get_tree().create_timer(0.1).timeout
	health_component = my_actor.get_component("HealthComponent")
	health_component.took_damage.connect(got_hit)

func enter_state():
	super()
	my_actor.get_component("ModelRotationComponent").input_turn(false)
	turn_weight_keep = my_actor.get_component("ModelRotationComponent").turn_weight
	my_actor.get_component("ModelRotationComponent").turn_weight = 40.0
	recover_timer.stop()
	recover_timer.start()
	$Label3D.show()

func exit_state():
	super()
	my_actor.get_component("ModelRotationComponent").set_turning(true)
	my_actor.get_component("ModelRotationComponent").input_turn(true)
	my_actor.get_component("ModelRotationComponent").turn_weight = turn_weight_keep
	recover_timer.stop()
	$Label3D.hide()

func state_physics_process(_delta: float) -> void:
	my_actor.get_component("ModelRotationComponent").face_towards_point(
	my_actor.global_position + (my_actor.global_position - attack_origin)
)

func got_hit(_value: int, _is_link_attack: bool, damage: DamageComponent) -> void:
	if damage != null:
		attack_origin = damage.global_position
	else:
		attack_origin = my_actor.global_position
	
	my_state_machine.change_state("PlayerHurtState")

func back_to_grounded() -> void:
	if my_actor.is_on_floor():
		animation_tree_manager.set_animation(["grounded", "idle"])
		my_state_machine.change_state("PlayerGroundedState")
	else:
		animation_tree_manager.force_travel_animation(["grounded", "falling"])
		my_state_machine.change_state("PlayerFallingState")

func _on_recover_timer_timeout() -> void:
	back_to_grounded()
