extends Node2D
class_name StageAtmosphere

const WIND_SHADER: Shader = preload("res://assets/shaders/wind_sway.gdshader")
const GOD_RAY_SHADER: Shader = preload("res://assets/shaders/god_ray.gdshader")

var _stage_key: String = ""
var _time: float = 0.0
var _cctv_beams: Array[Dictionary] = []
var _cctv_leds: Array[ColorRect] = []
var _lamp_cones: Array[Node2D] = []
var _sun_halo: Node2D = null
var _home_ray_mat: ShaderMaterial = null
var _lightning_rect: ColorRect = null
var _lightning_timer: float = 6.5
var _birds: Array[Dictionary] = []


static func get_grade_preset(stage_key: String, lethality: int = 0) -> Dictionary:
	var kill_boost := clampf(float(lethality) * 0.04, 0.0, 0.16)
	match stage_key:
		"classroom":
			return {
				"vignette_color": Color(0.08, 0.06, 0.09, 1.0),
				"vignette_strength": 0.22,
				"tint_color": Color(1.0, 0.97, 0.92, 1.0),
				"tint_strength": 0.05,
			}
		"prologue_lava":
			return {
				"vignette_color": Color(0.12, 0.04, 0.08, 1.0),
				"vignette_strength": 0.34,
				"tint_color": Color(1.0, 0.88, 0.78, 1.0),
				"tint_strength": 0.08,
			}
		"prologue_home":
			return {
				"vignette_color": Color(0.08, 0.03, 0.03, 1.0),
				"vignette_strength": 0.42,
				"tint_color": Color(1.0, 0.86, 0.74, 1.0),
				"tint_strength": 0.11,
			}
		"prologue_dream":
			return {
				"vignette_color": Color(0.18, 0.08, 0.06, 1.0),
				"vignette_strength": 0.36,
				"tint_color": Color(1.0, 0.92, 0.76, 1.0),
				"tint_strength": 0.14,
			}
		"tier2_courtyard":
			return {
				"vignette_color": Color(0.14 + kill_boost * 0.5, 0.01, 0.03, 1.0),
				"vignette_strength": 0.48 + kill_boost,
				"tint_color": Color(1.0, 0.82 - kill_boost * 0.4, 0.82 - kill_boost * 0.4, 1.0),
				"tint_strength": 0.14 + kill_boost * 0.4,
			}
		"tier4_monitor_hall":
			return {
				"vignette_color": Color(0.03 + kill_boost * 0.4, 0.03, 0.11 - kill_boost * 0.2, 1.0),
				"vignette_strength": 0.46 + kill_boost * 0.6,
				"tint_color": Color(0.84, 0.88, 1.0, 1.0),
				"tint_strength": 0.12,
			}
		"tier5_tuitions":
			return {
				"vignette_color": Color(0.08, 0.05, 0.03, 1.0),
				"vignette_strength": 0.38 + kill_boost * 0.5,
				"tint_color": Color(1.0, 0.92, 0.8, 1.0),
				"tint_strength": 0.08,
			}
		_:
			return {
				"vignette_color": Color(0.04, 0.03, 0.06, 1.0),
				"vignette_strength": 0.28,
				"tint_color": Color(1.0, 1.0, 1.0, 1.0),
				"tint_strength": 0.0,
			}


static func setup(level: Node2D, stage_key: String, lethality: int = 0) -> StageAtmosphere:
	if level == null:
		return null
	var atmo := StageAtmosphere.new()
	atmo.name = "StageAtmosphere"
	atmo._stage_key = stage_key
	level.add_child(atmo)
	atmo._attach_contact_shadows(level)
	match stage_key:
		"classroom":
			atmo._build_classroom(level)
		"prologue_lava":
			atmo._build_prologue_lava(level)
		"prologue_home":
			atmo._build_prologue_home(level)
		"prologue_dream":
			atmo._build_prologue_dream(level)
		"tier2_courtyard":
			atmo._build_tier2_courtyard(level, lethality)
		"tier4_monitor_hall":
			atmo._build_tier4_monitor_hall(level, lethality)
		"tier5_tuitions":
			atmo._build_tier5_tuitions(level)
	return atmo


func shift_home_mood_to_evening() -> void:
	if _home_ray_mat == null:
		return
	var tw := create_tween()
	tw.tween_method(
		func(col: Color) -> void:
			_home_ray_mat.set_shader_parameter("ray_color", col),
		Color(1.0, 0.72, 0.42, 0.3),
		Color(0.56, 0.66, 0.96, 0.2),
		1.4
	)


func _process(delta: float) -> void:
	_time += delta

	# Sweep CCTV spotlight beams & blink recording LEDs
	for entry in _cctv_beams:
		var pivot: Node2D = entry["pivot"]
		var phase: float = entry["phase"]
		var speed: float = entry["speed"]
		if is_instance_valid(pivot):
			pivot.rotation = deg_to_rad(sin(_time * speed + phase) * 34.0 + 4.0)
	for i in range(_cctv_leds.size()):
		var led := _cctv_leds[i]
		if is_instance_valid(led):
			var blink := sin(_time * 4.5 + float(i) * 1.7)
			led.color.a = 0.95 if blink > 0.0 else 0.18

	# Gentle street-lamp flicker
	for i in range(_lamp_cones.size()):
		var cone := _lamp_cones[i]
		if is_instance_valid(cone):
			cone.modulate.a = 0.92 + sin(_time * 7.5 + float(i) * 2.1) * 0.06 + sin(_time * 19.0) * 0.02

	# Dream sun halo breathe
	if is_instance_valid(_sun_halo):
		var s := 1.0 + sin(_time * 1.4) * 0.07
		_sun_halo.scale = Vector2(s, s)

	# Distant birds gliding across twilight sky
	for bird in _birds:
		var node: Node2D = bird["node"]
		if not is_instance_valid(node):
			continue
		node.position.x += float(bird["speed"]) * delta
		node.position.y = float(bird["base_y"]) + sin(_time * 3.8 + float(bird["phase"])) * 3.5
		if node.position.x > 960.0:
			node.position.x = -32.0
		node.queue_redraw()

	# Tier 2 distant storm lightning flash
	if is_instance_valid(_lightning_rect):
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(6.5, 12.5)
			_trigger_lightning_flash()


func _attach_contact_shadows(level: Node2D) -> void:
	for child in level.get_children():
		if child is Player or child is OpponentBase:
			ContactShadow.attach(self, child as Node2D, 238.0, 13.0)
		elif child is Sprite2D and child.name.ends_with("Sprite"):
			ContactShadow.attach(self, child as Node2D, 238.0, 11.0)


func _make_god_ray(rect_pos: Vector2, rect_size: Vector2, ray_color: Color, slant: float = 0.34, density: float = 4.2, z: int = 5) -> ColorRect:
	var ray := ColorRect.new()
	ray.position = rect_pos
	ray.size = rect_size
	ray.z_index = z
	ray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = GOD_RAY_SHADER
	mat.set_shader_parameter("ray_color", ray_color)
	mat.set_shader_parameter("ray_density", density)
	mat.set_shader_parameter("slant", slant)
	mat.set_shader_parameter("shimmer_speed", 0.55)
	mat.set_shader_parameter("edge_softness", 0.3)
	mat.set_shader_parameter("vertical_fade", 1.15)
	ray.material = mat
	return ray


func _make_wind_material(anchor_top: bool, amplitude: float, speed: float, phase: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WIND_SHADER
	mat.set_shader_parameter("anchor_top", anchor_top)
	mat.set_shader_parameter("amplitude", amplitude)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("phase_offset", phase)
	return mat


func _spawn_ambient_particles(parent: Node, area_center: Vector2, box_extents: Vector2, count: int, col: Color, dir: Vector2, speed_min: float, speed_max: float, lifetime: float, size_min: float, size_max: float, z: int = 8, additive: bool = false) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = area_center
	p.z_index = z
	p.amount = count
	p.lifetime = lifetime
	p.preprocess = lifetime * 0.8
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = box_extents
	p.direction = dir
	p.spread = 28.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = speed_min
	p.initial_velocity_max = speed_max
	p.scale_amount_min = size_min
	p.scale_amount_max = size_max
	p.color = col
	var grad := Gradient.new()
	grad.add_point(0.0, Color(1, 1, 1, 0.0))
	grad.add_point(0.25, Color(1, 1, 1, 1.0))
	grad.add_point(0.75, Color(1, 1, 1, 0.9))
	grad.add_point(1.0, Color(1, 1, 1, 0.0))
	p.color_ramp = grad
	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = mat
	parent.add_child(p)
	p.emitting = true
	return p


func _add_foreground_pillars(level: Node2D, repeat_w: float, pillar_w: float, pillar_h: float, top_y: float, col: Color, scroll_x: float = 1.24) -> void:
	var fg := Parallax2D.new()
	fg.name = "ForegroundParallax"
	fg.z_index = 18
	fg.scroll_scale = Vector2(scroll_x, 1.0)
	fg.repeat_size = Vector2(repeat_w, 0.0)
	fg.repeat_times = 4
	var rect := ColorRect.new()
	rect.position = Vector2(40.0, top_y)
	rect.size = Vector2(pillar_w, pillar_h)
	rect.color = col
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fg.add_child(rect)
	level.add_child(fg)


func _build_classroom(level: Node2D) -> void:
	var room_w := 560.0
	var rw := level.get_node_or_null("RightWall") as Node2D
	if rw:
		room_w = rw.position.x
	for win_name in ["Window1", "Window2"]:
		var win := level.get_node_or_null(win_name) as Node2D
		if win:
			var ray := _make_god_ray(
				Vector2(win.position.x - 42.0, win.position.y - 24.0),
				Vector2(120.0, 126.0),
				Color(1.0, 0.95, 0.82, 0.2),
				0.35,
				3.8,
				4
			)
			add_child(ray)
	_spawn_ambient_particles(
		self,
		Vector2(room_w * 0.5, 160.0),
		Vector2(room_w * 0.48, 70.0),
		22,
		Color(1.0, 0.97, 0.88, 0.45),
		Vector2(0.4, 0.25),
		4.0,
		11.0,
		5.0,
		1.0,
		2.0,
		7,
		true
	)


func _build_prologue_lava(level: Node2D) -> void:
	# Glowing flickering radial bulb + cone mounted on the repeating street lamps parallax
	var lamps := level.get_node_or_null("LampsParallax")
	if lamps:
		var lamp_light := _LightCone.new()
		lamp_light.position = Vector2(38.0, 174.0)
		lamp_light.z_index = 6
		lamp_light.top_width = 7.0
		lamp_light.bottom_width = 76.0
		lamp_light.length = 68.0
		lamp_light.beam_color = Color(1.0, 0.78, 0.38, 0.32)
		lamp_light.bulb_radius = 16.0
		lamps.add_child(lamp_light)
		_lamp_cones.append(lamp_light)

	# Rising glowing heat sparks above every red lava carpet
	for child in level.get_children():
		if child.is_in_group("lava_hazard") and child is Node2D:
			var lava_pos := (child as Node2D).position
			_spawn_ambient_particles(
				self,
				lava_pos + Vector2(0.0, -2.0),
				Vector2(19.0, 2.0),
				10,
				Color(1.0, 0.46, 0.18, 0.85),
				Vector2(0.0, -1.0),
				12.0,
				28.0,
				0.95,
				1.0,
				2.2,
				8,
				true
			)

	# Twilight dusk dust
	_spawn_ambient_particles(
		self,
		Vector2(460.0, 145.0),
		Vector2(450.0, 85.0),
		28,
		Color(1.0, 0.76, 0.52, 0.46),
		Vector2(-0.8, -0.15),
		7.0,
		16.0,
		4.8,
		1.0,
		2.0,
		7,
		true
	)

	# Distant evening birds across sky
	for i in range(4):
		var b := _BirdSilhouette.new()
		b.position = Vector2(float(i) * 210.0 + 40.0, 44.0 + float(i % 3) * 18.0)
		b.z_index = -24
		b.phase = float(i) * 1.4
		add_child(b)
		_birds.append({"node": b, "speed": randf_range(14.0, 22.0), "base_y": b.position.y, "phase": b.phase})

	# Subtle low foreground silhouette curb markers
	_add_foreground_pillars(level, 260.0, 6.0, 18.0, 254.0, Color(0.06, 0.04, 0.08, 0.65), 1.2)


func _build_prologue_home(level: Node2D) -> void:
	var wall_parallax := level.get_node_or_null("WallParallax")
	var ray_parent: Node = wall_parallax if wall_parallax else self
	var ray := _make_god_ray(
		Vector2(128.0, 88.0),
		Vector2(138.0, 154.0),
		Color(1.0, 0.72, 0.42, 0.3),
		0.36,
		3.6,
		6
	)
	_home_ray_mat = ray.material as ShaderMaterial
	ray_parent.add_child(ray)

	# Floating golden dust sparkling inside the window sunbeam
	_spawn_ambient_particles(
		self,
		Vector2(195.0, 168.0),
		Vector2(82.0, 62.0),
		24,
		Color(1.0, 0.88, 0.62, 0.58),
		Vector2(0.35, 0.3),
		3.0,
		9.0,
		5.4,
		1.0,
		2.0,
		8,
		true
	)


func _build_prologue_dream(level: Node2D) -> void:
	# Drift clouds slowly across sunset sky
	var clouds := level.get_node_or_null("CloudsParallax") as Parallax2D
	if clouds:
		clouds.autoscroll = Vector2(9.0, 0.0)

	# Wind sway shader on bushes
	var props := level.get_node_or_null("StageProps")
	if props:
		for bush_name in ["BushA", "BushB"]:
			var bush := props.get_node_or_null(bush_name) as Sprite2D
			if bush:
				bush.material = _make_wind_material(false, 2.2, 1.8, bush.position.x * 0.03)

	# Pulsing golden sun bloom in sky parallax
	var sky := level.get_node_or_null("SkyParallax")
	var halo_parent: Node = sky if sky else self
	var halo := _SunHalo.new()
	halo.position = Vector2(162.0, 128.0)
	halo.z_index = -35
	halo_parent.add_child(halo)
	_sun_halo = halo

	# Warm nostalgic sunbeam slanting over the school bus
	var sun_ray := _make_god_ray(
		Vector2(84.0, 56.0),
		Vector2(240.0, 184.0),
		Color(1.0, 0.84, 0.52, 0.2),
		0.42,
		3.2,
		5
	)
	add_child(sun_ray)

	# Golden fireflies / dandelion petals drifting dreamily
	_spawn_ambient_particles(
		self,
		Vector2(240.0, 162.0),
		Vector2(230.0, 74.0),
		34,
		Color(1.0, 0.92, 0.62, 0.72),
		Vector2(0.45, -0.35),
		6.0,
		15.0,
		5.2,
		1.2,
		2.6,
		10,
		true
	)


func _build_tier2_courtyard(level: Node2D, lethality: int) -> void:
	# Distant storm lightning backdrop behind AcademyParallax
	_lightning_rect = ColorRect.new()
	_lightning_rect.position = Vector2(-60.0, -40.0)
	_lightning_rect.size = Vector2(1080.0, 270.0)
	_lightning_rect.z_index = -25
	_lightning_rect.color = Color(0.95, 0.86, 0.88, 0.0)
	_lightning_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lightning_rect)

	# Sweeping conical crimson CCTV searchlights mounted to CctvSpotlight1 & CctvSpotlight2
	var props := level.get_node_or_null("StageProps")
	var beam_idx := 0
	if props:
		for cctv_name in ["CctvSpotlight1", "CctvSpotlight2"]:
			var cctv := props.get_node_or_null(cctv_name) as Node2D
			if cctv == null:
				continue
			var origin := cctv.position + Vector2(6.0, 9.0)
			var pivot := Node2D.new()
			pivot.position = origin
			pivot.z_index = 6
			var cone := _LightCone.new()
			cone.top_width = 5.0
			cone.bottom_width = 92.0
			cone.length = 136.0
			cone.beam_color = Color(1.0, 0.14, 0.18, 0.36)
			cone.bulb_radius = 10.0
			pivot.add_child(cone)
			add_child(pivot)
			_cctv_beams.append({"pivot": pivot, "phase": float(beam_idx) * 2.4, "speed": 0.95})

			var led := ColorRect.new()
			led.position = cctv.position + Vector2(5.0, 7.0)
			led.size = Vector2(3.0, 3.0)
			led.z_index = 9
			led.color = Color(1.0, 0.2, 0.22, 0.95)
			var lmat := CanvasItemMaterial.new()
			lmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			led.material = lmat
			add_child(led)
			_cctv_leds.append(led)
			beam_idx += 1

	# Glowing crimson embers + dark ash drifting across the execution courtyard
	var ember_count := 36 + mini(24, lethality * 8)
	_spawn_ambient_particles(
		self,
		Vector2(480.0, 165.0),
		Vector2(470.0, 82.0),
		ember_count,
		Color(1.0, 0.32, 0.2, 0.82),
		Vector2(-0.85, -0.3),
		16.0,
		36.0,
		3.4,
		1.2,
		2.4,
		9,
		true
	)
	# Subtle slanted rain / wind streaks
	_spawn_ambient_particles(
		self,
		Vector2(480.0, 40.0),
		Vector2(500.0, 20.0),
		40,
		Color(0.84, 0.72, 0.78, 0.32),
		Vector2(-0.35, 1.0).normalized(),
		135.0,
		185.0,
		1.5,
		1.0,
		1.6,
		11,
		false
	)
	# Low foreground silhouette fence markers at bottom edge
	_add_foreground_pillars(level, 280.0, 8.0, 20.0, 252.0, Color(0.04, 0.01, 0.03, 0.75), 1.24)


func _build_tier4_monitor_hall(level: Node2D, lethality: int) -> void:
	# Wind-ripple silk shader on ALL 16 Division Banners!
	var props := level.get_node_or_null("StageProps")
	if props:
		for child in props.get_children():
			if child is Sprite2D and child.name.begins_with("Banner"):
				var sp := child as Sprite2D
				sp.material = _make_wind_material(true, 2.8, 2.2, sp.position.x * 0.045)

	# Rich moonlit gothic window god-rays attached inside HallWallParallax (syncs with repeat_size=516!)
	var hall_wall := level.get_node_or_null("HallWallParallax")
	if hall_wall:
		for wx in [26.0, 128.0, 232.0, 334.0, 436.0]:
			var ray := _make_god_ray(
				Vector2(wx, 88.0),
				Vector2(86.0, 160.0),
				Color(0.62, 0.82, 1.0, 0.38),
				0.32,
				3.8,
				5
			)
			hall_wall.add_child(ray)

	# Floating silver moonlight dust motes
	_spawn_ambient_particles(
		self,
		Vector2(480.0, 148.0),
		Vector2(470.0, 82.0),
		38,
		Color(0.78, 0.88, 1.0, 0.58),
		Vector2(0.2, 0.35),
		5.0,
		13.0,
		5.0,
		1.0,
		2.2,
		8,
		true
	)
	# Pale low floor mist wisps gliding across the marble
	var mist_color := Color(0.72, 0.55, 0.65, 0.25) if lethality >= 2 else Color(0.62, 0.76, 0.96, 0.24)
	_spawn_ambient_particles(
		self,
		Vector2(480.0, 234.0),
		Vector2(470.0, 6.0),
		28,
		mist_color,
		Vector2(-1.0, -0.04),
		12.0,
		24.0,
		4.2,
		4.0,
		8.0,
		6,
		true
	)
	# Subtle low marble balustrade foreground parallax (never blocks fighters!)
	_add_foreground_pillars(level, 360.0, 14.0, 18.0, 254.0, Color(0.03, 0.02, 0.07, 0.62), 1.24)


func _build_tier5_tuitions(level: Node2D) -> void:
	var peace := level.get_node_or_null("DojoBannerPeace") as ColorRect
	if peace:
		peace.material = _make_wind_material(true, 2.0, 1.8, 0.4)
		add_child(_make_god_ray(Vector2(204.0, 24.0), Vector2(78.0, 214.0), Color(0.45, 0.82, 1.0, 0.2), 0.12, 3.0, 5))
	var poison := level.get_node_or_null("DojoBannerPoison") as ColorRect
	if poison:
		poison.material = _make_wind_material(true, 2.0, 2.1, 2.2)
		add_child(_make_god_ray(Vector2(384.0, 24.0), Vector2(78.0, 214.0), Color(1.0, 0.36, 0.42, 0.2), -0.12, 3.0, 5))
	_spawn_ambient_particles(
		self,
		Vector2(480.0, 180.0),
		Vector2(460.0, 60.0),
		28,
		Color(1.0, 0.84, 0.48, 0.62),
		Vector2(0.0, -1.0),
		8.0,
		20.0,
		4.2,
		1.0,
		2.2,
		8,
		true
	)


func _trigger_lightning_flash() -> void:
	if not is_instance_valid(_lightning_rect):
		return
	var tw := create_tween()
	tw.tween_property(_lightning_rect, "color:a", 0.52, 0.04)
	tw.tween_property(_lightning_rect, "color:a", 0.08, 0.07)
	tw.tween_property(_lightning_rect, "color:a", 0.38, 0.04)
	tw.tween_property(_lightning_rect, "color:a", 0.0, 0.32)


class _SunHalo extends Node2D:
	func _ready() -> void:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 68.0, Color(1.0, 0.72, 0.32, 0.08))
		draw_circle(Vector2.ZERO, 44.0, Color(1.0, 0.84, 0.48, 0.14))
		draw_circle(Vector2.ZERO, 24.0, Color(1.0, 0.94, 0.74, 0.2))


class _LightCone extends Node2D:
	var top_width: float = 6.0
	var bottom_width: float = 80.0
	var length: float = 110.0
	var beam_color: Color = Color(1.0, 0.8, 0.4, 0.3)
	var bulb_radius: float = 12.0

	func _ready() -> void:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
		queue_redraw()

	func _draw() -> void:
		# Soft radial bulb glow at origin
		if bulb_radius > 0.0:
			draw_circle(Vector2.ZERO, bulb_radius, Color(beam_color.r, beam_color.g, beam_color.b, beam_color.a * 0.45))
			draw_circle(Vector2.ZERO, bulb_radius * 0.5, Color(1.0, 0.95, 0.82, beam_color.a * 0.85))
		# Layered volumetric trapezoid cone with smooth vertical & lateral falloff
		var slices := 12
		for i in range(slices):
			var t0 := float(i) / float(slices)
			var t1 := float(i + 1) / float(slices)
			var y0 := t0 * length
			var y1 := t1 * length
			var w0 := lerpf(top_width, bottom_width, t0) * 0.5
			var w1 := lerpf(top_width, bottom_width, t1) * 0.5
			var fade := pow(1.0 - t0, 1.35)
			var outer_col := Color(beam_color.r, beam_color.g, beam_color.b, beam_color.a * fade * 0.42)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-w0, y0), Vector2(w0, y0), Vector2(w1, y1), Vector2(-w1, y1)
			]), outer_col)
			var inner_col := Color(beam_color.r, beam_color.g, beam_color.b, beam_color.a * fade * 0.58)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-w0 * 0.52, y0), Vector2(w0 * 0.52, y0), Vector2(w1 * 0.52, y1), Vector2(-w1 * 0.52, y1)
			]), inner_col)


class _BirdSilhouette extends Node2D:
	var phase: float = 0.0

	func _draw() -> void:
		var flap := sin(Time.get_ticks_msec() * 0.008 + phase) * 2.5
		var col := Color(0.16, 0.09, 0.14, 0.78)
		draw_line(Vector2(-4.0, -flap), Vector2(0.0, 0.0), col, 1.0)
		draw_line(Vector2(0.0, 0.0), Vector2(4.0, -flap), col, 1.0)
