class_name HealthComponent
extends Component

signal cur_health_was_set
signal took_damage(amount: int, is_link_attack: bool, position: Vector3)
signal can_be_damaged_changed(value: bool)
signal healed_damage(amount: int)
signal is_low_health
signal died
signal phantom_sword_damage

@export var can_be_damaged: bool = true
@export var can_be_knockbacked: bool = true
@export var use_invulnerable_timer: bool = false
@export var invulnerable_length: float = 1
@export var cur_health: int = 12
@export var max_health: int = 12
@export var low_health: int = 6
@export var can_die: bool = true

@onready var invulnerable_timer: Timer = $InvulnerableTimer
@onready var knockback_timer: Timer = $KnockbackTimer

var collision: CollisionShape3D

var tween_knock: Tween

var queued_damage_dealers: Array[DamageComponent] = []

var body_velocity: Vector3

var deal_knockback: bool = false

func _ready() -> void:
	super()
	collision = get_child(2)

func _physics_process(_delta: float) -> void:
	if deal_knockback:
		get_owner().velocity = body_velocity

func set_cur_health(amount) -> void:
	cur_health = clampi(amount, 0, max_health)
	cur_health_was_set.emit()

func take_damage(amount: int = 1, true_damage: bool = false, is_link_attack: bool = false, hit: DamageComponent = null) -> void:
	if !can_be_damaged && !true_damage or get_tree().paused:
		return
	
	cur_health = clampi(cur_health - amount, 0, max_health)
	
	took_damage.emit(cur_health, is_link_attack, hit)
	
	is_low_health.emit(cur_health <= low_health)
	
	if cur_health == 0 and can_die:
		died.emit()
		can_be_damaged = false
		
		if my_actor.get_component("DamageComponent"):
			my_actor.get_component("DamageComponent").is_active = false
		return
	
	if use_invulnerable_timer:
		can_be_damaged = false
		invulnerable_timer.start(invulnerable_length)
		reset_hitbox()
		
		await invulnerable_timer.timeout
		
		can_be_damaged = true
		respond_to_damage_dealers()

func take_knockback(body: Node3D, direction: Vector3, amount: float) -> void:
	var damage_multiplier: float = 7.0
	var time: float = 0.3
	
	knockback_timer.stop()
	
	if !can_be_knockbacked:
		return
	
	if body is Link:
		body.velocity = direction * amount * damage_multiplier
		return
	
	if tween_knock:
		tween_knock.kill()
	
	deal_knockback = true
	body_velocity = direction * amount * damage_multiplier
	tween_knock = create_tween()
	tween_knock.tween_property(self, "body_velocity", Vector3.ZERO, time).set_ease(Tween.EASE_OUT)

	knockback_timer.start(time)
	
	await knockback_timer.timeout
	
	deal_knockback = false

func phantom_sword_hit() -> void:
	phantom_sword_damage.emit()

func heal_damage(amount: int = 1) -> void:
	if cur_health == 0:
		return
	
	var starting_health: int = cur_health
	cur_health = clampi(cur_health + amount, 0, max_health)
	
	is_low_health.emit(cur_health <= low_health)
	grow_health(amount, starting_health)

func grow_health(amount: int = 1, starting_health: int = 1) -> void:
	for heart in range(amount):
		healed_damage.emit(starting_health + heart + 1)
		await get_tree().create_timer(0.08).timeout

func set_invulnerability(value: bool):
	can_be_damaged = value
	can_be_damaged_changed.emit(value)

func queue_damage(damage_dealer: DamageComponent) -> void:
	queued_damage_dealers.append(damage_dealer)

func respond_to_damage_dealers() -> void:
	for damage_dealer in queued_damage_dealers:
		damage_dealer.attempt_damage()
	queued_damage_dealers.clear()

func reset_hitbox() -> void:
	collision.disabled = true
	await (Engine.get_main_loop() as SceneTree).physics_frame
	await (Engine.get_main_loop() as SceneTree).physics_frame
	collision.disabled = false
