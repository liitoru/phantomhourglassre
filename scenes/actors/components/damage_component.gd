class_name DamageComponent
extends Component

signal dealt_damage
signal damaged_link

@export var dmg_value: int = 1
@export var dmg_link_value: int = 1
@export var knockback: float = 3.0
@export var link_knockback: float = 1.0
@export var is_active: bool = true:
		set(value):
			if is_active == value:
				return
			
			is_active = value
			check_for_old_bodies()
@export var is_link_attack: bool = false
@export var is_link_sword: bool = false
@export var is_phantom_sword: bool = false

var damage_bodies: Array[HealthComponent] = []

func _ready() -> void:
	super()
	self.area_entered.connect(on_area_entered)
	self.area_exited.connect(on_area_exited)

func on_area_entered(area: Component) -> void:
	if area is not HealthComponent:
		return
	if area.get_owner() == self.get_owner():
		return
	if area.get_owner() is Link and dmg_link_value == 0:
		return
	
	damage_bodies.append(area)
	if !is_active:
		return
	if area.can_be_damaged:
		deal_damage(area)
	else:
		area.queue_damage(self)

func on_area_exited(area: Component) -> void:
	if area is not HealthComponent:
		return
	if damage_bodies.has(area):
		damage_bodies.erase(area)

func attempt_damage() -> void:
	if (damage_bodies) and is_active:
		deal_damage(damage_bodies[0])

func check_for_old_bodies() -> void:
	if is_active:
		if damage_bodies.size() > 0:
			for body in range(damage_bodies.size()):
				if damage_bodies.size() > 0:
					deal_damage(damage_bodies[body])

func deal_damage(area: HealthComponent) -> void:
	dealt_damage.emit()
	
	if area.get_owner() is Link:
		damaged_link.emit()
	
	var body: Node3D = area.get_owner()
	var direction: Vector3 = (body.global_position - self.global_position).normalized()
	
	var final_dmg: int = dmg_link_value if body is Link else dmg_value
	var final_knockback: float = link_knockback if body is Link else knockback
	
	if is_phantom_sword and area.get_owner() is Link:
		area.phantom_sword_hit()
	
	area.take_damage(final_dmg, false, is_link_attack, self)
	area.take_knockback(body, direction, final_knockback)
