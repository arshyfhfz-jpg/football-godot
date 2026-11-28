extends Node3D
const L := 34.0
const WD := 20.0
const GW := 3.6
const GH := 2.4
var P: Array = []
var ball: MeshInstance3D
var ball_shadow: MeshInstance3D
var radar_panel: Panel
var radar_dots: Array = []
var radar_ball_dot: ColorRect
var bv := Vector3.ZERO
var own = null
var ctl = null
var cd := 0.0
var swt := 0.0
var ai_accumulator := 0.0
const AI_UPDATE_INTERVAL := 1.0 / 30.0
var sc := [0, 0]
var tl := 90.0
var kt := 0
var pause := 0.0
var lab: Label
var big: Label
var ui: CanvasLayer
var cam: Camera3D
var joy := Vector2.ZERO
var jid := -1
var jo := Vector2.ZERO
var ui_factor := 1.0
var ui_offset := Vector2.ZERO
var action_touches: Dictionary = {}
var joy_base: Panel
var joy_knob: Panel
var w_shoot := false
var w_pass := false
var w_tkl := false
var lt := 0
var msg_t := 0.0
var stam := 1.0
var sprint := false
var pb: ProgressBar
var card: ColorRect
var card_t := 0.0
var half := 1
var ft := false
var off_list := []
var off_t := 0.0
var off_team := 0
var sel := [0, 1, 0, 1, 0, 0, 0, 0, 1, 0]
var match_seconds := 90
var match_mode := 0
var shoot_button: Button
var pass_button: Button
var tackle_button: Button
var switch_button: Button
var sprint_button: Button
var pause_button: Button
var stadium_name := "الملعب الوطني"
var stadium_trim: Array = []
var field_stripes: Array = []
var form := [0, 0]
var kit := []
var playing := false
var intro := 0.0
var hud: Control
var menu: Control
var vignette: TextureRect
var pause_panel: Control
var manual_paused := false
var mvals := []
var sw := []
var dmul := 1.0
var rec := []
var replaying := false
var rp_f := 0.0
var goal_pend := false
var bars := []
var rp_lab: Label
var lib: AnimationLibrary = null
var lib_tried := false
var mobile_build := false
var quality_level := 1 # 0=Low, 1=Balanced, 2=High
var crowd_visual: MultiMeshInstance3D
var game_environment: Environment
var sun_light: DirectionalLight3D
var quality_button: Button
const SETTINGS_PATH := "user://football3d_settings.cfg"
const MODEL_DIR := "res://models/"
const MODEL_SCALE := 1.0
const MODEL_YAW := 0.0
const CLUBS := [
    {"n": "نسور الرافدين", "a": "c62828", "b": "ffffff", "gk": "ffd600"},
    {"n": "أسود الجنوب", "a": "1565c0", "b": "ffd600", "gk": "ff7043"},
    {"n": "صقور الشمال", "a": "ffffff", "b": "2e7d32", "gk": "7b1fa2"},
    {"n": "فهود الصحراء", "a": "f9a825", "b": "212121", "gk": "00bcd4"},
    {"n": "ذئاب الجبل", "a": "455a64", "b": "ff7043", "gk": "c6ff00"},
    {"n": "نمور الخليج", "a": "00838f", "b": "ffffff", "gk": "e91e63"},
    {"n": "خيول الفرات", "a": "6a1b9a", "b": "fdd835", "gk": "43a047"},
    {"n": "قروش البحر", "a": "0d47a1", "b": "e0e0e0", "gk": "ff5722"}]
const FORMS := [
    {"n": "4-4-2", "x": [-32.5, -20, -20, -20, -20, -9, -9, -9, -9, -2.5, -2.5], "z": [0, -15, -5, 5, 15, -15, -5, 5, 15, -5, 5]},
    {"n": "4-3-3", "x": [-32.5, -20, -20, -20, -20, -10, -10, -10, -3, -3, -3], "z": [0, -15, -5, 5, 15, -9, 0, 9, -12, 0, 12]},
    {"n": "3-5-2", "x": [-32.5, -20, -20, -20, -10, -10, -10, -10, -10, -3, -3], "z": [0, -10, 0, 10, -16, -8, 0, 8, 16, -5, 5]}]

func box(pos: Vector3, size: Vector3, col: Color) -> MeshInstance3D:
    var m := MeshInstance3D.new()
    var b := BoxMesh.new()
    b.size = size
    m.mesh = b
    m.position = pos
    var mt := StandardMaterial3D.new()
    mt.albedo_color = col
    mt.roughness = 0.9
    m.material_override = mt
    add_child(m)
    return m

func _ready():
    var env := Environment.new()
    var sky := Sky.new()
    sky.sky_material = ProceduralSkyMaterial.new()
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    # Android devices (including Realme 7) use the mobile rendering profile.
    mobile_build = OS.get_name() == "Android" or OS.has_feature("mobile")
    # Start Android on the stable low-cost preset; users can raise quality
    # from the menu after checking performance on their device.
    quality_level = 0 if mobile_build else 2
    var saved_settings := ConfigFile.new()
    if saved_settings.load(SETTINGS_PATH) == OK:
        quality_level = clampi(int(saved_settings.get_value("video", "quality", quality_level)), 0, 2)
        for i in range(10):
            sel[i] = int(saved_settings.get_value("match", "option_" + str(i), sel[i]))
    sel[0] = posmod(sel[0], CLUBS.size())
    sel[1] = posmod(sel[1], CLUBS.size())
    sel[2] = posmod(sel[2], FORMS.size())
    for i in range(3, 9):
        sel[i] = posmod(sel[i], 3)
    sel[9] = posmod(sel[9], 2)
    match_seconds = [90, 180, 300][sel[6]]
    match_mode = sel[5]
    game_environment = env
    env.glow_enabled = not mobile_build
    env.adjustment_enabled = true
    env.adjustment_contrast = 1.08
    env.adjustment_saturation = 1.15
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)
    sun_light = DirectionalLight3D.new()
    sun_light.rotation_degrees = Vector3(-55, -30, 0)
    sun_light.shadow_enabled = false if mobile_build else true
    sun_light.directional_shadow_max_distance = 90.0
    add_child(sun_light)
    cam = Camera3D.new()
    cam.fov = 42
    cam.position = Vector3(0, 22, 32)
    add_child(cam)
    for i in 12:
        var stripe := box(Vector3(-L + (i + 0.5) * L / 6.0, -0.05, 0), Vector3(L / 6.0, 0.1, 2 * WD + 4), Color("2e7d32") if i % 2 == 0 else Color("388e3c"))
        field_stripes.append(stripe)
    var W := Color.WHITE
    box(Vector3(0, .02, -WD), Vector3(2 * L, .02, .15), W)
    box(Vector3(0, .02, WD), Vector3(2 * L, .02, .15), W)
    box(Vector3(0, .02, 0), Vector3(.15, .02, 2 * WD), W)
    for s in [-1, 1]:
        box(Vector3(s * L, .02, 0), Vector3(.15, .02, 2 * WD), W)
        box(Vector3(s * (L - 8), .02, 0), Vector3(.15, .02, 20), W)
        box(Vector3(s * (L - 4), .02, -10), Vector3(8, .02, .15), W)
        box(Vector3(s * (L - 4), .02, 10), Vector3(8, .02, .15), W)
        for z in [-GW, GW]:
            box(Vector3(s * L, GH / 2, z), Vector3(.14, GH, .14), W)
        box(Vector3(s * L, GH, 0), Vector3(.14, .14, 2 * GW), W)
        box(Vector3(s * (L + 1.8), GH / 2, 0), Vector3(.05, GH, 2 * GW), Color(.8, .8, .8))
    for i in 28:
        var a := i * TAU / 28.0
        var seg := box(Vector3(cos(a) * 5, .02, sin(a) * 5), Vector3(1.2, .02, .15), W)
        seg.rotation.y = -a - PI / 2
    # Regulation penalty areas and corner flags add useful pitch definition.
    for side in [-1, 1]:
        box(Vector3(side * (L - 16.5), .035, 0), Vector3(.14, .025, 20), W)
        for z in [-10.0, 10.0]:
            box(Vector3(side * (L - 8.25), .035, z), Vector3(16.5, .025, .14), W)
        box(Vector3(side * (L - 5.5), .04, 0), Vector3(.14, .025, 11), W)
        for z in [-5.5, 5.5]:
            box(Vector3(side * (L - 2.75), .04, z), Vector3(5.5, .025, .14), W)
        var spot := MeshInstance3D.new()
        var spot_mesh := CylinderMesh.new()
        spot_mesh.top_radius = .16
        spot_mesh.bottom_radius = .16
        spot_mesh.height = .025
        spot.mesh = spot_mesh
        spot.position = Vector3(side * (L - 11), .045, 0)
        spot.material_override = mat(W, .9)
        add_child(spot)
    for sx in [-1, 1]:
        for sz in [-1, 1]:
            var pole := MeshInstance3D.new()
            var pole_mesh := CylinderMesh.new()
            pole_mesh.top_radius = .035
            pole_mesh.bottom_radius = .035
            pole_mesh.height = 1.1
            pole.mesh = pole_mesh
            pole.position = Vector3(sx * (L - .25), .55, sz * (WD - .25))
            pole.material_override = mat(Color("eeeeee"), .5)
            add_child(pole)
            box(Vector3(sx * (L - .25) + .22, .92, sz * (WD - .25)), Vector3(.42, .24, .035), Color("ffd54f"))
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors = true
    var bm := BoxMesh.new()
    bm.size = Vector3(.5, .8, .4)
    mm.mesh = bm
    # Build matching grandstands on both long sides of the pitch.
    # MultiMesh keeps the expanded crowd inexpensive to render.
    mm.instance_count = 2 * 8 * 80
    var k := 0
    var pal := [Color("c62828"), Color("1565c0"), Color("eeeeee"), Color("f9a825"), Color("2e7d32")]
    for side in [-1, 1]:
        for i in 8:
            var stand_z: float = side * (24 + i * 1.2)
            box(Vector3(0, (1 + i * .9) / 2, stand_z), Vector3(124, 1 + i * .9, 1.2), Color("455a64"))
            for j in 80:
                mm.set_instance_transform(k, Transform3D(Basis(), Vector3(-60 + j * 1.5, 1 + i * .9 + .4, stand_z + side * .1)))
                mm.set_instance_color(k, pal[randi() % pal.size()])
                k += 1
        # Continuous upper fascia gives each stand a finished stadium edge.
        var fascia := box(Vector3(0, 8.2, side * 34.0), Vector3(124, .55, 2.0), Color("263238"))
        stadium_trim.append(fascia)
    # Four simple floodlight masts frame the stadium without expensive real-time lights.
    for sx in [-1, 1]:
        for sz in [-1, 1]:
            var mast := MeshInstance3D.new()
            var mast_mesh := CylinderMesh.new()
            mast_mesh.top_radius = .16
            mast_mesh.bottom_radius = .24
            mast_mesh.height = 13.0
            mast.mesh = mast_mesh
            mast.position = Vector3(sx * 31.0, 6.5, sz * 25.0)
            mast.material_override = mat(Color("607d8b"), .55)
            add_child(mast)
            var head := box(Vector3(sx * 31.0, 13.1, sz * 25.0), Vector3(2.2, .35, 1.0), Color("eceff1"))
            head.material_override = mat(Color("eceff1"), .35)
    var mi := MultiMeshInstance3D.new()
    mi.multimesh = mm
    crowd_visual = mi
    var cm := StandardMaterial3D.new()
    cm.vertex_color_use_as_albedo = true
    mi.material_override = cm
    add_child(mi)
    ball = MeshInstance3D.new()
    var sm := SphereMesh.new()
    sm.radius = .3
    sm.height = .6
    ball.mesh = sm
    add_child(ball)
    ball_shadow = MeshInstance3D.new()
    var shadow_mesh := CylinderMesh.new()
    shadow_mesh.top_radius = .34
    shadow_mesh.bottom_radius = .34
    shadow_mesh.height = .012
    ball_shadow.mesh = shadow_mesh
    ball_shadow.position.y = .012
    var shadow_material := StandardMaterial3D.new()
    shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    shadow_material.albedo_color = Color(0.015, 0.025, 0.018, .24)
    shadow_material.no_depth_test = false
    ball_shadow.material_override = shadow_material
    add_child(ball_shadow)
    build_teams()
    if mobile_build:
        # Disable shadow casting on every 3D instance for a clean, stable
        # mobile frame; the directional light is also shadow-free above.
        for node in find_children("*", "GeometryInstance3D", true, false):
            var geometry := node as GeometryInstance3D
            if geometry != null:
                geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ui = CanvasLayer.new()
    add_child(ui)
    vignette = TextureRect.new()
    var gt := GradientTexture2D.new()
    var gr := Gradient.new()
    gr.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, .6)])
    gr.offsets = PackedFloat32Array([.5, 1.0])
    # The old radial vignette darkened up to 60% of the screen edges
    # and looked like a large unexplained shadow on mobile.
    gr.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0)])
    gt.gradient = gr
    gt.fill = GradientTexture2D.FILL_RADIAL
    gt.fill_from = Vector2(.5, .5)
    gt.fill_to = Vector2(1.0, .5)
    gt.width = 256
    gt.height = 256
    vignette.texture = gt
    vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    vignette.stretch_mode = TextureRect.STRETCH_SCALE
    vignette.size = Vector2(1280, 720)
    vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui.add_child(vignette)
    hud = Control.new()
    hud.size = Vector2(1280, 720)
    hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.visible = false
    ui.add_child(hud)
    build_touch_joystick()
    build_match_radar()
    lab = mk_label(Vector2(0, 8), 40)
    big = mk_label(Vector2(0, 300), 90)
    shoot_button = mk_btn("تسديد", Vector2(1080, 520), 150, func(): w_shoot = true)
    pass_button = mk_btn("تمرير", Vector2(900, 560), 130, func(): w_pass = true)
    tackle_button = mk_btn("ضغط", Vector2(1100, 360), 110, func(): w_tkl = true)
    switch_button = mk_btn("تبديل", Vector2(755, 555), 105, switch_player)
    pause_button = mk_btn("Ⅱ", Vector2(1190, 18), 68, pause_game)
    sprint_button = Button.new()
    sprint_button.text = "ركض"
    sprint_button.position = Vector2(930, 410)
    sprint_button.size = Vector2(110, 110)
    sprint_button.modulate = Color.WHITE
    sprint_button.add_theme_font_size_override("font_size", 26)
    style_button(sprint_button, Color("80cbc4"))
    sprint_button.button_down.connect(func(): sprint = true)
    sprint_button.button_up.connect(func(): sprint = false)
    hud.add_child(sprint_button)
    apply_control_layout()
    card = ColorRect.new()
    card.size = Vector2(36, 52)
    card.position = Vector2(622, 72)
    card.visible = false
    hud.add_child(card)
    for y in [0, 650]:
        var br := ColorRect.new()
        br.color = Color.BLACK
        br.size = Vector2(1280, 70)
        br.position = Vector2(0, y)
        br.visible = false
        hud.add_child(br)
        bars.append(br)
    rp_lab = mk_label(Vector2(0, 85), 48)
    rp_lab.text = "إعادة الهدف"
    rp_lab.visible = false
    pb = ProgressBar.new()
    pb.position = Vector2(40, 24)
    pb.size = Vector2(260, 16)
    pb.max_value = 1.0
    pb.show_percentage = false
    hud.add_child(pb)
    build_menu()
    build_pause_ui()
    apply_quality_profile()
    apply_stadium_profile()
    apply_camera_profile()
    get_viewport().size_changed.connect(apply_ui_layout)
    apply_ui_layout()
    reset()

func build_match_radar():
    radar_panel = Panel.new()
    radar_panel.position = Vector2(18, 68)
    radar_panel.size = Vector2(172, 104)
    radar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(.015, .07, .045, .78)
    panel_style.border_color = Color(.75, .88, .78, .7)
    panel_style.set_border_width_all(1)
    panel_style.set_corner_radius_all(7)
    radar_panel.add_theme_stylebox_override("panel", panel_style)
    hud.add_child(radar_panel)
    var pitch := ColorRect.new()
    pitch.position = Vector2(8, 8)
    pitch.size = Vector2(156, 88)
    pitch.color = Color(.08, .30, .15, .88)
    pitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
    radar_panel.add_child(pitch)
    var halfway := ColorRect.new()
    halfway.position = Vector2(77, 0)
    halfway.size = Vector2(1, 88)
    halfway.color = Color(.78, .9, .8, .65)
    pitch.add_child(halfway)
    var center_ring := Panel.new()
    center_ring.position = Vector2(65, 32)
    center_ring.size = Vector2(26, 26)
    center_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var ring_style := StyleBoxFlat.new()
    ring_style.bg_color = Color(0, 0, 0, 0)
    ring_style.border_color = Color(.78, .9, .8, .65)
    ring_style.set_border_width_all(1)
    ring_style.set_corner_radius_all(20)
    center_ring.add_theme_stylebox_override("panel", ring_style)
    pitch.add_child(center_ring)
    for p in P:
        var dot := ColorRect.new()
        dot.size = Vector2(4, 4)
        dot.color = Color("ffca28") if p.t == 0 else Color("ef5350")
        dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pitch.add_child(dot)
        radar_dots.append(dot)
    radar_ball_dot = ColorRect.new()
    radar_ball_dot.size = Vector2(5, 5)
    radar_ball_dot.color = Color.WHITE
    radar_ball_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pitch.add_child(radar_ball_dot)

func update_match_radar():
    if radar_panel == null:
        return
    var count: int = min(radar_dots.size(), P.size())
    for i in count:
        var p: Dictionary = P[i]
        if not is_instance_valid(p.n):
            radar_dots[i].visible = false
            continue
        var px: float = clamp((p.n.position.x + L) / (2.0 * L), 0.0, 1.0)
        var pz: float = clamp((p.n.position.z + WD) / (2.0 * WD), 0.0, 1.0)
        radar_dots[i].position = Vector2(8.0 + px * 140.0, 8.0 + pz * 72.0)
        radar_dots[i].color = Color("ffca28") if p.t == 0 else Color("ef5350")
        radar_dots[i].visible = true
    for i in range(count, radar_dots.size()):
        radar_dots[i].visible = false
    if radar_ball_dot != null:
        var bx: float = clamp((ball.position.x + L) / (2.0 * L), 0.0, 1.0)
        var bz: float = clamp((ball.position.z + WD) / (2.0 * WD), 0.0, 1.0)
        radar_ball_dot.position = Vector2(8.0 + bx * 140.0, 8.0 + bz * 72.0)

func update_ball_shadow():
    if ball_shadow == null or ball == null:
        return
    var height_ratio: float = clamp(ball.position.y / 8.0, 0.0, 1.0)
    ball_shadow.position = Vector3(ball.position.x, .012, ball.position.z)
    var shadow_scale: float = lerpf(1.0, .48, height_ratio)
    ball_shadow.scale = Vector3(shadow_scale, 1.0, shadow_scale)
    var shadow_material := ball_shadow.material_override as StandardMaterial3D
    if shadow_material != null:
        shadow_material.albedo_color = Color(.015, .025, .018, lerpf(.24, .07, height_ratio))

func apply_ui_layout():
    if hud == null or menu == null or vignette == null:
        return
    var view_size: Vector2 = get_viewport().get_visible_rect().size
    if view_size.x <= 0 or view_size.y <= 0:
        return
    # Keep the authored 16:9 interface proportional and centered on wide or
    # compact displays instead of stretching buttons and text independently.
    var factor: float = min(1.0, min(view_size.x / 1280.0, view_size.y / 720.0))
    var scaled := Vector2(1280, 720) * factor
    var offset := (view_size - scaled) * 0.5
    ui_factor = max(factor, 0.01)
    ui_offset = offset
    for root in [vignette, hud, menu]:
        root.scale = Vector2.ONE * factor
        root.position = offset

func apply_quality_profile():
    # The mobile preset deliberately avoids real-time shadows and glow; the
    # crowd remains a single MultiMesh so visual density costs few draw calls.
    var high := quality_level >= 2
    if game_environment != null:
        game_environment.glow_enabled = high and not mobile_build
    if sun_light != null:
        sun_light.shadow_enabled = high and not mobile_build
    if crowd_visual != null and crowd_visual.multimesh != null:
        crowd_visual.multimesh.visible_instance_count = [320, 640, 1280][quality_level]
    # Conservative mobile caps improve frame pacing and reduce thermal spikes.
    # Use a stable 60 Hz target on 60 Hz Android displays. The quality preset
    # changes scene load (crowd density), not the simulation's frame cadence.
    Engine.max_fps = 60
    if quality_button != null:
        quality_button.text = "الجودة: " + ["منخفضة", "متوازنة", "عالية"][quality_level]

func cycle_quality():
    quality_level = (quality_level + 1) % 3
    save_game_settings()
    apply_quality_profile()

func build_touch_joystick():
    joy_base = Panel.new()
    joy_base.size = Vector2(150, 150)
    joy_base.visible = false
    joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var base_style := StyleBoxFlat.new()
    base_style.bg_color = Color(0.03, 0.08, 0.14, 0.42)
    base_style.border_color = Color(0.75, 0.85, 1.0, 0.65)
    base_style.set_border_width_all(3)
    base_style.set_corner_radius_all(75)
    joy_base.add_theme_stylebox_override("panel", base_style)
    hud.add_child(joy_base)
    joy_knob = Panel.new()
    joy_knob.size = Vector2(64, 64)
    joy_knob.visible = false
    joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var knob_style := StyleBoxFlat.new()
    knob_style.bg_color = Color(0.3, 0.65, 0.95, 0.78)
    knob_style.border_color = Color.WHITE
    knob_style.set_border_width_all(2)
    knob_style.set_corner_radius_all(32)
    joy_knob.add_theme_stylebox_override("panel", knob_style)
    hud.add_child(joy_knob)

func build_pause_ui():
    pause_panel = Control.new()
    pause_panel.size = Vector2(1280, 720)
    pause_panel.visible = false
    hud.add_child(pause_panel)
    var shade := ColorRect.new()
    shade.size = Vector2(1280, 720)
    shade.color = Color(0.015, 0.025, 0.05, 0.88)
    pause_panel.add_child(shade)
    var title := Label.new()
    title.text = "إيقاف مؤقت"
    title.position = Vector2(340, 205)
    title.size = Vector2(600, 90)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 58)
    title.add_theme_color_override("font_color", Color("ffd54f"))
    pause_panel.add_child(title)
    var resume := Button.new()
    resume.text = "متابعة المباراة"
    resume.position = Vector2(440, 330)
    resume.size = Vector2(400, 76)
    resume.add_theme_font_size_override("font_size", 30)
    style_button(resume, Color("66bb6a"))
    resume.pressed.connect(resume_game)
    pause_panel.add_child(resume)
    var leave := Button.new()
    leave.text = "العودة إلى القائمة"
    leave.position = Vector2(440, 430)
    leave.size = Vector2(400, 76)
    leave.add_theme_font_size_override("font_size", 28)
    style_button(leave, Color("ef5350"))
    leave.pressed.connect(return_to_menu)
    pause_panel.add_child(leave)

func refresh_touch_actions():
    # Rebuild held-action states from all active fingers. Releasing one finger
    # must not leave an action stuck, nor cancel another finger holding it.
    var active_actions: Array = action_touches.values()
    w_shoot = active_actions.has("shoot")
    w_pass = active_actions.has("pass")
    w_tkl = active_actions.has("tackle")
    sprint = active_actions.has("sprint")

func pause_game():
    if not playing or replaying or manual_paused:
        return
    manual_paused = true
    action_touches.clear()
    refresh_touch_actions()
    pause_panel.visible = true

func resume_game():
    manual_paused = false
    if pause_panel != null:
        pause_panel.visible = false

func return_to_menu():
    manual_paused = false
    if pause_panel != null:
        pause_panel.visible = false
    playing = false
    replaying = false
    hud.visible = false
    menu.visible = true

func switch_player():
    if not playing or manual_paused or replaying:
        return
    var best = null
    var best_distance := INF
    for p in P:
        if p.t != 0 or p == ctl or p.r == 0 or not is_instance_valid(p.n) or p.n.is_queued_for_deletion():
            continue
        var distance: float = p.n.position.distance_to(ball.position)
        if distance < best_distance:
            best_distance = distance
            best = p
    if best != null:
        ctl = best
        swt = 0.9

func mk_label(pos: Vector2, fs: int) -> Label:
    var l := Label.new()
    l.position = pos
    l.size = Vector2(1280, 100)
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", fs)
    l.add_theme_color_override("font_outline_color", Color.BLACK)
    l.add_theme_constant_override("outline_size", 8)
    hud.add_child(l)
    return l

func style_button(b: Button, accent: Color = Color("42a5f5")):
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.035, 0.075, 0.13, 0.88)
    normal.border_color = accent
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(18)
    normal.shadow_color = Color(0, 0, 0, 0.28)
    normal.shadow_size = 4
    var hover: StyleBoxFlat = normal.duplicate()
    hover.bg_color = Color(0.08, 0.16, 0.25, 0.96)
    var pressed: StyleBoxFlat = normal.duplicate()
    pressed.bg_color = accent.darkened(0.48)
    b.add_theme_stylebox_override("normal", normal)
    b.add_theme_stylebox_override("hover", hover)
    b.add_theme_stylebox_override("pressed", pressed)
    b.add_theme_stylebox_override("focus", normal)
    b.add_theme_color_override("font_color", Color.WHITE)
    b.add_theme_color_override("font_hover_color", Color("fff3c4"))
    b.add_theme_color_override("font_pressed_color", Color.WHITE)

func mk_btn(txt: String, pos: Vector2, s: float, f: Callable) -> Button:
    var b := Button.new()
    b.text = txt
    b.position = pos
    b.size = Vector2(s, s)
    b.modulate = Color.WHITE
    b.add_theme_font_size_override("font_size", 26)
    style_button(b, Color("64b5f6"))
    b.pressed.connect(f)
    hud.add_child(b)
    return b

var mc := {}

func mat(c: Color, r := .7) -> StandardMaterial3D:
    var k := c.to_html() + str(r)
    if not mc.has(k):
        var m := StandardMaterial3D.new()
        m.albedo_color = c
        m.roughness = r
        mc[k] = m
    return mc[k]

func part(par: Node3D, mesh: Mesh, pos: Vector3, m: Material) -> MeshInstance3D:
    var q := MeshInstance3D.new()
    q.mesh = mesh
    q.position = pos
    q.material_override = m
    par.add_child(q)
    return q

func cyl(a: float, b: float, h: float) -> CylinderMesh:
    var c := CylinderMesh.new()
    c.top_radius = a
    c.bottom_radius = b
    c.height = h
    c.radial_segments = 12
    c.rings = 1
    return c

func sph(r: float) -> SphereMesh:
    var s := SphereMesh.new()
    s.radius = r
    s.height = r * 2
    s.radial_segments = 12
    s.rings = 6
    return s

func bx(w: float, h: float, d: float) -> BoxMesh:
    var m := BoxMesh.new()
    m.size = Vector3(w, h, d)
    return m

func pivot(par: Node3D, pos: Vector3) -> Node3D:
    var n := Node3D.new()
    n.position = pos
    par.add_child(n)
    return n

func find_ap(root: Node) -> AnimationPlayer:
    var l := root.find_children("*", "AnimationPlayer", true, false)
    if l.size() > 0:
        return l[0]
    return null

func load_lib():
    if lib_tried:
        return
    lib_tried = true
    if not ResourceLoader.exists(MODEL_DIR + "player.fbx"):
        return
    var nl := AnimationLibrary.new()
    for nm in ["idle", "run", "kick", "pass", "header", "volley", "dribble", "slide", "stumble", "cheer", "dive", "save"]:
        var path: String = MODEL_DIR + nm + ".fbx"
        if not ResourceLoader.exists(path):
            continue
        var packed: PackedScene = load(path) as PackedScene
        if packed == null:
            push_warning("تعذر تحميل ملف الحركة: " + path)
            continue
        var inst: Node = packed.instantiate()
        var ap := find_ap(inst)
        if ap != null:
            for an in ap.get_animation_list():
                if an != "RESET":
                    var a: Animation = ap.get_animation(an).duplicate()
                    if nm == "idle" or nm == "run":
                        a.loop_mode = Animation.LOOP_LINEAR
                    nl.add_animation(nm, a)
                    break
        inst.free()
    # A usable player model must have an idle pose; otherwise use the
    # procedural player so an incomplete FBX set cannot freeze the team.
    if nl.has_animation("idle"):
        lib = nl
    else:
        push_warning("ملف الحركة idle.fbx غير صالح أو لا يحتوي حركة idle؛ سيتم استخدام الشخصيات البديلة")

func entry(n: Node3D, t: int, r: int) -> Dictionary:
    var dr := 1.0 if t == 0 else -1.0
    var X: Array = FORMS[form[t]].x
    var Z: Array = FORMS[form[t]].z
    return {"n": n, "t": t, "r": r, "v": Vector3.ZERO, "st": 0.0, "h": 0.0, "cdn": 0.0, "home": Vector3(dr * X[r], 0, Z[r]),
        "ph": randf() * 6.0, "sa": 0.0, "ky": 0.0, "tk": 0.0, "yc": 0, "cur": "",
        "fall_dir": Vector3.ZERO, "slide_dir": Vector3.ZERO, "hit_cd": 0.0, "sv": 0.0, "sd": Vector3.ZERO,
        "head_t": 0.0, "dribble_t": 0.0, "kick_t": 0.0, "kick_kind": "", "keeper_catch": false}

func mk_model(t: int, r: int) -> bool:
    var packed: PackedScene = load(MODEL_DIR + "player.fbx") as PackedScene
    if packed == null:
        push_warning("تعذر تحميل نموذج اللاعب player.fbx؛ سيتم استخدام النموذج البديل")
        return false
    var n := Node3D.new()
    add_child(n)
    var m: Node3D = packed.instantiate() as Node3D
    if m == null:
        n.queue_free()
        return false
    m.scale = Vector3.ONE * MODEL_SCALE
    m.rotation.y = MODEL_YAW
    n.add_child(m)
    var col: Color = kit[t][2] if r == 0 else kit[t][0]
    var mt := mat(col, .6)
    var jm := mat(Color("222222"), .5)
    for node in m.find_children("*", "MeshInstance3D", true, false):
        var mi := node as MeshInstance3D
        if mi.mesh == null:
            continue
        for i in mi.mesh.get_surface_count():
            var sm := mi.mesh.surface_get_material(i)
            var material_name := String(sm.resource_name).to_lower() if sm != null else ""
            # Preserve the FBX skin, hair, boots and shading materials. Only
            # recolor clearly named uniform surfaces for each team.
            if material_name.contains("joint"):
                mi.set_surface_override_material(i, jm)
            elif material_name.contains("shirt") or material_name.contains("jersey") or material_name.contains("uniform") or material_name.contains("cloth"):
                mi.set_surface_override_material(i, mt)
    var ap := find_ap(m)
    if ap == null:
        ap = AnimationPlayer.new()
        m.add_child(ap)
    for ln in ap.get_animation_library_list():
        ap.remove_animation_library(ln)
    ap.add_animation_library("", lib)
    if ap.has_animation("idle"):
        ap.play("idle")
    var lb := Label3D.new()
    lb.text = str([1, 2, 4, 5, 3, 7, 8, 6, 11, 9, 10][r])
    lb.font_size = 96
    lb.pixel_size = .004
    lb.modulate = Color.BLACK if col.get_luminance() > .6 else Color.WHITE
    lb.position = Vector3(0, 1.35, -.22)
    lb.rotation.y = PI
    n.add_child(lb)
    var d := entry(n, t, r)
    d["ap"] = ap
    P.append(d)
    return true

func ap_has_dive(p) -> bool:
    return p.ap.has_animation("dive")

func ap_has_save(p) -> bool:
    return p.ap.has_animation("save")

func model_anim(p, win: int, s: float):
    var ap: AnimationPlayer = p.ap
    var want := "idle"
    var spd := 1.0
    if p.sv > 0 and p.r == 0:
        want = "dive" if ap_has_dive(p) else ("save" if ap_has_save(p) else "slide")
    elif p.tk > 0:
        want = "slide"
    elif p.st > 0:
        want = "stumble"
    elif p.head_t > 0.0:
        want = "header" if ap.has_animation("header") else "kick"
        spd = 1.7
    elif p.kick_t > 0.0:
        if p.kick_kind == "pass" and ap.has_animation("pass"):
            want = "pass"
        else:
            want = "kick"
        spd = 2.0
    elif p.ky > 0:
        want = "volley" if ap.has_animation("volley") else "kick"
        spd = 2.2
    elif win == p.t:
        want = "cheer"
    elif s > .6:
        want = "run"
        spd = clamp(s / 5.0, .7, 1.5)
    if want == "dive" and not ap.has_animation("dive"):
        want = "slide" if ap.has_animation("slide") else "stumble"
    if want == "save" and not ap.has_animation("save"):
        want = "slide" if ap.has_animation("slide") else "stumble"
    if want == "cheer" and not ap.has_animation("cheer"):
        want = "idle"
    if not ap.has_animation(want):
        if ap.has_animation("idle"):
            want = "idle"
        else:
            return
    if p.cur != want:
        ap.play(want, .15)
        p.cur = want
    ap.speed_scale = spd * (.5 if replaying else 1.0)
    if s < .6 and p.tk <= 0:
        var d: Vector3 = ball.position - p.n.position
        p.n.rotation.y = lerp_angle(p.n.rotation.y, atan2(d.x, d.z), .08)

func add_procedural_face(head_root: Node3D, skin: Material, hair_color: Color):
    # Face points toward local +Z; all details are low-poly primitives.
    var white := mat(Color("fff8e7"), .45)
    var dark := mat(Color("17120f"), .55)
    var hair := mat(hair_color, .9)
    for side in [-1.0, 1.0]:
        part(head_root, sph(.043), Vector3(side * .19, 0.0, .015), skin)
        part(head_root, sph(.028), Vector3(side * .078, .045, .169), white)
        part(head_root, sph(.014), Vector3(side * .078, .045, .194), dark)
        var brow := part(head_root, bx(.075, .018, .018), Vector3(side * .078, .095, .17), hair)
        brow.rotation.z = side * -.12
    part(head_root, sph(.027), Vector3(0, -.015, .205), skin)
    part(head_root, bx(.075, .012, .012), Vector3(0, -.075, .184), dark)
    # A small hairline and side locks make the generated faces less uniform.
    var hair_cap: MeshInstance3D = part(head_root, sph(.145), Vector3(0, .155, -.005), hair)
    hair_cap.scale = Vector3(1.0, .48, .9)
    for side in [-1.0, 1.0]:
        part(head_root, sph(.055), Vector3(side * .16, .075, .035), hair)

func mk_player(t: int, r: int):
    if lib != null and mk_model(t, r):
        return
    var n := Node3D.new()
    var height_factor: float = randf_range(.92, 1.08) if r > 0 else randf_range(.98, 1.04)
    var build_factor: float = randf_range(.92, 1.10)
    n.scale = Vector3(.95 * build_factor, .95 * height_factor, .95 * build_factor)
    add_child(n)
    var shirt: Color = kit[t][0]
    var shorts: Color = kit[t][1]
    if r == 0:
        shirt = kit[t][2]
        shorts = Color("212121")
    var skins := [Color("f1c27d"), Color("e0ac69"), Color("c68642"), Color("8d5524"), Color("ffdbac")]
    var hairs := [Color("111111"), Color("3b2a1a"), Color("6d4c2a"), Color("222222"), Color("8a6d3b")]
    var ms := mat(shirt)
    var mo := mat(shorts)
    var mk := mat(skins[randi() % 5], .6)
    var mb := mat(Color("111111"), .5)
    var b := pivot(n, Vector3(0, .95, 0))
    var legs := []
    var arms := []
    for sg in [1, -1]:
        var h := pivot(b, Vector3(sg * .14, -.03, 0))
        part(h, cyl(.105, .085, .46), Vector3(0, -.22, 0), mo)
        var kn := pivot(h, Vector3(0, -.45, 0))
        part(kn, cyl(.075, .06, .44), Vector3(0, -.22, 0), ms)
        var ankle := pivot(kn, Vector3(0, -.43, .02))
        part(ankle, bx(.115, .085, .29), Vector3(0, 0, .07), mb)
        part(ankle, sph(.055), Vector3(0, .005, .19), mb)
        legs.append([h, kn, ankle])
        var a := pivot(b, Vector3(sg * .32, .64, 0))
        part(a, cyl(.08, .065, .27), Vector3(0, -.13, 0), ms)
        var e := pivot(a, Vector3(0, -.27, 0))
        part(e, cyl(.055, .045, .27), Vector3(0, -.13, 0), mk)
        part(e, sph(.055), Vector3(0, -.29, 0), mk)
        var hand := pivot(e, Vector3(0, -.29, 0))
        part(hand, sph(.065), Vector3(0, -.035, .015), mk)
        for finger in range(4):
            part(hand, cyl(.014, .012, .075), Vector3((finger - 1.5) * .025, -.085, .035), mk)
        arms.append([a, e, hand])
        part(b, sph(.022), Vector3(sg * .07, .95, .185), mb)
    var sh := part(b, cyl(.25, .27, .26), Vector3(0, .08, 0), mo)
    sh.scale.z = .72
    var tor := part(b, cyl(.27, .22, .54), Vector3(0, .46, 0), ms)
    tor.scale.z = .62
    var neck := pivot(b, Vector3(0, .78, 0))
    part(neck, cyl(.06, .07, .1), Vector3(0, .02, 0), mk)
    var head_root := pivot(neck, Vector3(0, .14, 0))
    var hd := part(head_root, sph(.2), Vector3(0, 0, 0), mk)
    hd.scale.y = 1.08
    var hm := SphereMesh.new()
    hm.radius = .205
    hm.height = .205
    hm.is_hemisphere = true
    var hair_color: Color = hairs[randi() % 5]
    part(head_root, hm, Vector3(0, .01, -.015), mat(hair_color, .9))
    add_procedural_face(head_root, mk, hair_color)
    var lb := Label3D.new()
    lb.text = str([1, 2, 4, 5, 3, 7, 8, 6, 11, 9, 10][r])
    lb.font_size = 96
    lb.pixel_size = .004
    lb.modulate = Color.BLACK if shirt.get_luminance() > .6 else Color.WHITE
    lb.position = Vector3(0, .48, -.19)
    lb.rotation.y = PI
    b.add_child(lb)
    var dr := 1.0 if t == 0 else -1.0
    var X: Array = FORMS[form[t]].x
    var Z: Array = FORMS[form[t]].z
    P.append({"n": n, "t": t, "r": r, "v": Vector3.ZERO, "st": 0.0, "h": 0.0, "cdn": 0.0, "home": Vector3(dr * X[r], 0, Z[r]),
        "b": b, "head": head_root, "hl": legs[0][0], "kl": legs[0][1], "fl": legs[0][2], "hr": legs[1][0], "kr": legs[1][1], "fr": legs[1][2],
        "al": arms[0][0], "el": arms[0][1], "wl": arms[0][2], "ar": arms[1][0], "er": arms[1][1], "wr": arms[1][2],
        "ph": randf() * 6.0, "sa": 0.0, "ky": 0.0, "tk": 0.0, "yc": 0,
        "fall_dir": Vector3.ZERO, "slide_dir": Vector3.ZERO, "hit_cd": 0.0, "sv": 0.0, "sd": Vector3.ZERO})

func animate(dt: float):
    var t := Time.get_ticks_msec() * .001
    var win := -1
    if pause > 0 and tl > 0:
        win = 1 - kt
    for p in P:
        var n: Node3D = p.n
        var s: float = p.v.length()
        p.sa += (min(1.0, s / 6.0) - p.sa) * min(1.0, dt * 8)
        p.ph += s * dt * 1.7
        p.ky = max(0.0, p.ky - dt)
        p.sv = maxf(0.0, p.sv - dt)
        p.head_t = maxf(0.0, p.head_t - dt)
        p.kick_t = maxf(0.0, p.kick_t - dt)
        p.dribble_t = lerpf(p.dribble_t, 1.0 if own == p and s > .5 else 0.0, minf(1.0, dt * 7.0))
        if p.has("keeper_catch") and own != p:
            p.keeper_catch = false
        if p.has("ap"):
            model_anim(p, win, s)
            n.position.y = 0
            continue
        var w: float = sin(p.ph) * .9 * p.sa
        var b: Node3D = p.b
        p.fl.rotation.x = 0.0
        p.fr.rotation.x = 0.0
        p.wl.rotation.x = 0.0
        p.wr.rotation.x = 0.0
        p.head.rotation.x = 0.0
        p.head.rotation.z = 0.0
        var y := 0.0
        p.al.rotation.z = 0
        p.ar.rotation.z = 0
        if p.sv > 0 and p.r == 0:
            var save_blend: float = clamp(p.sv / .65, 0.0, 1.0)
            var save_side: float = clamp(p.sd.x, -1.0, 1.0)
            b.rotation.x = -.35 - save_blend * .35
            b.rotation.z = -save_side * .85 * save_blend
            b.position.y = .82 + .16 * save_blend
            p.al.rotation.x = -1.8 * save_blend
            p.ar.rotation.x = -1.8 * save_blend
            p.al.rotation.z = -.85 - save_side * .45
            p.ar.rotation.z = .85 - save_side * .45
            p.el.rotation.x = -.65
            p.er.rotation.x = -.65
            p.wl.rotation.x = -.2
            p.wr.rotation.x = -.2
            p.fl.rotation.x = .25
            p.fr.rotation.x = .25
            p.hl.rotation.x = -.35 * save_blend
            p.hr.rotation.x = -.35 * save_blend
            p.kl.rotation.x = .25 * save_blend
            p.kr.rotation.x = .25 * save_blend
        elif p.tk > 0:
            b.rotation.x = -.65 if p.r == 0 else -1.2
            b.rotation.y = 0.0
            b.rotation.z = clamp((ball.position.x - n.position.x) * .16, -.72, .72) if p.r == 0 else 0.0
            b.position.y = .22 if p.r == 0 else .34
            p.hl.rotation.x = -.15
            p.hr.rotation.x = -.15
            p.kl.rotation.x = 0
            p.kr.rotation.x = 0
            p.al.rotation.x = 1.15 if p.r == 0 else 1.6
            p.ar.rotation.x = 1.15 if p.r == 0 else 1.6
            p.al.rotation.z = -.7 if p.r == 0 else 0.0
            p.ar.rotation.z = .7 if p.r == 0 else 0.0
            p.el.rotation.x = 0
            p.er.rotation.x = 0
            p.wl.rotation.x = -.15
            p.wr.rotation.x = -.15
            p.fl.rotation.x = -.35
            p.fr.rotation.x = -.35
        elif p.kick_t > 0.0:
            var kick_duration: float = .42 if p.kick_kind == "shot" else .34
            var kick_phase: float = 1.0 - p.kick_t / kick_duration
            var swing: float = sin(clamp(kick_phase * PI, 0.0, PI))
            b.rotation.x = -.10 - .12 * swing
            b.rotation.z = -.08 * swing
            b.position.y = .95
            p.hl.rotation.x = -.18 - .12 * swing
            p.hr.rotation.x = .22 + .10 * swing
            p.kl.rotation.x = -.10
            p.kr.rotation.x = -.05 - (1.05 if p.kick_kind == "shot" else .62) * swing
            p.al.rotation.x = -.55 - .35 * swing
            p.ar.rotation.x = .65 + .25 * swing
            p.el.rotation.x = -.35
            p.er.rotation.x = -.35
            p.fl.rotation.x = .25 + .65 * swing
            p.fr.rotation.x = -.12
            p.head.rotation.x = -.08 * swing
        elif p.st > 0:
            var fall_progress: float = clamp((1.05 - p.st) / 1.05, 0.0, 1.0)
            var recover: float = smoothstep(.68, 1.0, fall_progress)
            var down: float = 1.0 - recover
            var fall_side: float = clamp(p.fall_dir.x, -1.0, 1.0)
            b.rotation.x = lerp(.48, 0.0, recover)
            b.rotation.z = fall_side * .95 * down
            b.position.y = lerp(.50, .95, recover)
            p.hl.rotation.x = lerp(.65, 0.0, recover)
            p.hr.rotation.x = lerp(-.55, 0.0, recover)
            p.kl.rotation.x = lerp(.95, 0.0, recover)
            p.kr.rotation.x = lerp(.65, 0.0, recover)
            p.al.rotation.x = lerp(-1.25, -.15, recover)
            p.ar.rotation.x = lerp(-1.25, -.15, recover)
            p.al.rotation.z = lerp(-.95 * fall_side, 0.0, recover)
            p.ar.rotation.z = lerp(.95 * fall_side, 0.0, recover)
            p.el.rotation.x = lerp(-1.1, -.35, recover)
            p.er.rotation.x = lerp(-1.1, -.35, recover)
            p.wl.rotation.x = lerp(-.5, 0.0, recover)
            p.wr.rotation.x = lerp(-.5, 0.0, recover)
            p.fl.rotation.x = lerp(.4, 0.0, recover)
            p.fr.rotation.x = lerp(.4, 0.0, recover)
            p.head.rotation.z = fall_side * .2 * down
        else:
            b.rotation.z = 0.0
            var ky: float = clamp((p.ky - .1) / .25, 0.0, 1.0)
            b.rotation.x = .14 * p.sa
            b.position.y = .95 + abs(cos(p.ph)) * .04 * p.sa
            p.hl.rotation.x = w
            p.kl.rotation.x = max(0.0, w) * 1.3
            p.hr.rotation.x = -w - 1.4 * ky
            p.kr.rotation.x = .3 if ky > 0 else max(0.0, -w) * 1.3
            p.al.rotation.x = -w * .9
            p.ar.rotation.x = w * .9
            p.el.rotation.x = -.45 * (.4 + p.sa)
            p.er.rotation.x = -.45 * (.4 + p.sa)
            p.wl.rotation.x = -.12
            p.wr.rotation.x = -.12
            p.fl.rotation.x = maxf(0.0, w) * .35
            p.fr.rotation.x = maxf(0.0, -w) * .35
            p.head.rotation.x = clamp(-ball.position.y * .035, -.22, .08)
            p.head.rotation.y = clamp((ball.position.x - n.position.x) * .025, -.25, .25)
            if p.head_t > 0.0:
                var header_blend: float = clamp(p.head_t / .4, 0.0, 1.0)
                p.head.rotation.x = -.32 * header_blend
                p.b.rotation.x = -.12 * header_blend
                p.al.rotation.x = -.65 * header_blend
                p.ar.rotation.x = -.65 * header_blend
            if p.dribble_t > .05:
                var dribble_phase: float = sin(p.ph * 2.8)
                p.b.rotation.z += .08 * dribble_phase * p.dribble_t
                p.fl.rotation.x += maxf(0.0, dribble_phase) * .45 * p.dribble_t
                p.fr.rotation.x += maxf(0.0, -dribble_phase) * .45 * p.dribble_t
                p.wl.rotation.z = -.12 * p.dribble_t
                p.wr.rotation.z = .12 * p.dribble_t
            if p.has("keeper_catch") and p.keeper_catch and own == p:
                p.al.rotation.x = -1.2
                p.ar.rotation.x = -1.2
                p.el.rotation.x = -1.0
                p.er.rotation.x = -1.0
                p.wl.rotation.x = -.65
                p.wr.rotation.x = -.65
                p.head.rotation.x = -.12
            if p.r == 0 and own != p and n.position.distance_to(ball.position) < 9:
                var dive_side: float = clamp(ball.position.x - n.position.x, -1.0, 1.0)
                p.al.rotation.z = 1.1 - dive_side * .35
                p.ar.rotation.z = -1.1 - dive_side * .35
                p.al.rotation.x = -1.0
                p.ar.rotation.x = -1.0
                b.rotation.z = -dive_side * .12
            if win == p.t:
                p.al.rotation.x = -3.0
                p.ar.rotation.x = -3.0
                y = abs(sin(t * 10.0 + p.r)) * .35
        n.position.y = y
        if s < .6 and p.tk <= 0:
            var d: Vector3 = ball.position - n.position
            n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), min(1.0, dt * 4))

func reset():
    ai_accumulator = 0.0
    for p in P:
        if not is_instance_valid(p.n):
            continue
        p.n.position = p.home
        p.v = Vector3.ZERO
        p.st = 0.0
        p.h = 0.0
        p.cdn = 0.0
        p.ky = 0.0
        p.kick_t = 0.0
        p.kick_kind = ""
        p.tk = 0.0
        p.sa = 0.0
        p.n.rotation.y = PI / 2 if p.t == 0 else -PI / 2
    var k = null
    # Prefer a forward player for kick-off, then any outfield player, then the keeper.
    for p in P:
        if p.t == kt and p.r >= 9:
            k = p
            break
    if k == null:
        for p in P:
            if p.t == kt and p.r > 0:
                k = p
                break
    if k == null:
        for p in P:
            if p.t == kt:
                k = p
                break
    swt = 0.0
    cd = 0.3
    card.visible = false
    card_t = 0.0
    msg_t = 0.0
    off_list = []
    off_t = 0.0
    off_team = 0
    rec.clear()
    replaying = false
    rp_f = 0.0
    goal_pend = false
    sprint = false
    stam = 1.0
    if pb != null:
        pb.value = stam
    joy = Vector2.ZERO
    jid = -1
    action_touches.clear()
    sprint = false
    w_shoot = false
    w_pass = false
    w_tkl = false
    if k == null:
        own = null
        ctl = null
        bv = Vector3.ZERO
        push_warning("لا يوجد لاعب متاح لتنفيذ بداية اللعب للفريق المحدد")
        return
    k.n.position = Vector3(-(1 if kt == 0 else -1) * .9, 0, 0)
    own = k
    ball.position = k.n.position + Vector3(sin(k.n.rotation.y), 0, cos(k.n.rotation.y)) * .75 + Vector3(0, .2, 0)
    ctl = null
    ensure_controlled_player()
    bv = Vector3.ZERO

func ensure_controlled_player():
    if ctl != null and P.has(ctl) and is_instance_valid(ctl.n) and not ctl.n.is_queued_for_deletion():
        return
    var best = null
    var best_distance := INF
    for p in P:
        if p.t != 0 or not is_instance_valid(p.n) or p.n.is_queued_for_deletion():
            continue
        # Prefer an outfield player; if all have been sent off, allow the keeper.
        if p.r == 0:
            continue
        var distance: float = p.n.position.distance_to(ball.position)
        if distance < best_distance:
            best_distance = distance
            best = p
    if best == null:
        for p in P:
            if p.t == 0 and is_instance_valid(p.n) and not p.n.is_queued_for_deletion():
                best = p
                break
    ctl = best
    swt = 0.4

func _input(e):
    if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE and playing and not replaying:
        if manual_paused:
            resume_game()
        else:
            pause_game()
        return
    if manual_paused:
        return
    if replaying and e is InputEventScreenTouch and e.pressed:
        rp_f = 99999.0
        return
    if not playing:
        return
    if e is InputEventScreenTouch:
        var ui_pos: Vector2 = (e.position - ui_offset) / ui_factor
        if e.pressed:
            # Track each finger independently so sprint + pass/shoot can be
            # pressed together on mobile instead of blocking the second touch.
            var action := ""
            if pause_button != null and Rect2(pause_button.position, pause_button.size).has_point(ui_pos):
                action = "pause"
            elif shoot_button != null and Rect2(shoot_button.position, shoot_button.size).has_point(ui_pos):
                action = "shoot"
            elif pass_button != null and Rect2(pass_button.position, pass_button.size).has_point(ui_pos):
                action = "pass"
            elif tackle_button != null and Rect2(tackle_button.position, tackle_button.size).has_point(ui_pos):
                action = "tackle"
            elif switch_button != null and Rect2(switch_button.position, switch_button.size).has_point(ui_pos):
                action = "switch"
            elif sprint_button != null and Rect2(sprint_button.position, sprint_button.size).has_point(ui_pos):
                action = "sprint"
            if action != "":
                action_touches[e.index] = action
                refresh_touch_actions()
                if action == "pause":
                    pause_game()
                elif action == "shoot":
                    w_shoot = true
                elif action == "pass":
                    w_pass = true
                elif action == "tackle":
                    w_tkl = true
                elif action == "switch":
                    switch_player()
                elif action == "sprint":
                    sprint = true
                get_viewport().set_input_as_handled()
                return
            if ui_pos.x < 640.0 and jid == -1:
                jid = e.index
                jo = ui_pos
                joy = Vector2.ZERO
                joy_base.position = jo - Vector2(75, 75)
                joy_knob.position = jo - Vector2(32, 32)
                joy_base.visible = true
                joy_knob.visible = true
                get_viewport().set_input_as_handled()
                return
        else:
            if action_touches.has(e.index):
                action_touches.erase(e.index)
                refresh_touch_actions()
                get_viewport().set_input_as_handled()
                return
            if e.index == jid:
                jid = -1
                joy = Vector2.ZERO
                joy_base.visible = false
                joy_knob.visible = false
                get_viewport().set_input_as_handled()
                return
    elif e is InputEventScreenDrag and e.index == jid:
        var ui_pos: Vector2 = (e.position - ui_offset) / ui_factor
        joy = ((ui_pos - jo) / 70.0).limit_length(1.0)
        joy_knob.position = jo + joy * 48.0 - Vector2(32, 32)
        get_viewport().set_input_as_handled()

func _process(dt: float):
    # Clamp large frame spikes so one delayed frame cannot teleport players
    # or the ball and destabilize touch-driven gameplay.
    dt = minf(dt, 0.05)
    if not playing:
        var t := Time.get_ticks_msec() * .001
        cam.position = Vector3(sin(t * .2) * 28, 13, 24 + cos(t * .2) * 6)
        cam.look_at(Vector3(0, 1.5, 0))
        animate(dt)
        return
    if manual_paused:
        return
    if replaying:
        do_replay(dt)
        return
    if intro > 0:
        intro -= dt
        var k := smoothstep(0.0, 1.0, 1.0 - intro / 3.0)
        cam.position = Vector3(lerp(-44.0, 0.0, k), lerp(9.0, 22.0, k), lerp(26.0, 32.0, k))
        cam.look_at(Vector3(0, 1.0, 0))
        animate(dt)
        if intro <= 0:
            big.text = ""
        return
    if pause > 0:
        pause -= dt
        if pause <= 0:
            if goal_pend and rec.size() > 30:
                goal_pend = false
                start_replay()
                return
            goal_pend = false
            if ft:
                ft = false
                sc = [0, 0]
                half = 1
                kt = 0
                tl = float(match_seconds)
                big.text = ""
                playing = false
                menu.visible = true
                hud.visible = false
                return
            if tl <= 0 and match_mode != 2:
                tl = float(match_seconds)
            big.text = ""
            reset()
        animate(dt)
        cam_follow(dt)
        return
    if match_mode != 2:
        tl -= dt
        if tl <= 0:
            tl = 0
            if half == 1 and match_mode == 0:
                half = 2
                kt = 1
                big.text = "نهاية الشوط الأول"
                pause = 3.0
            else:
                big.text = "فزت!" if sc[0] > sc[1] else ("خسرت" if sc[0] < sc[1] else "تعادل")
                ft = true
                pause = 4.0
            return
    cd -= dt
    swt -= dt
    off_t -= dt
    card_t -= dt
    if card_t <= 0:
        card.visible = false
    if off_t <= 0:
        off_list = []
    msg_t -= dt
    if msg_t <= 0 and big.text != "" and pause <= 0:
        big.text = ""
    ctl_update(dt)
    # Tactical decisions do not need to be recalculated at render frequency.
    # Run team AI at 30 Hz while player movement and animation continue every frame.
    ai_accumulator += dt
    if ai_accumulator >= AI_UPDATE_INTERVAL:
        var ai_dt: float = minf(ai_accumulator, 0.08)
        ai_accumulator = 0.0
        for p in P:
            if p != ctl:
                ai(p, ai_dt)
    move(dt)
    animate(dt)
    ball_update(dt)
    update_ball_shadow()
    update_match_radar()
    rec_frame()
    cam_follow(dt)
    if match_mode == 2:
        lab.text = "%d - %d    تدريب حر    %s" % [sc[0], sc[1], stadium_name]
    else:
        lab.text = "%d - %d    الشوط %d    %d:%02d" % [sc[0], sc[1], half, int(tl) / 60, int(tl) % 60]

func ctl_update(dt: float):
    ensure_controlled_player()
    if ctl == null:
        var held_without_player: Array = action_touches.values()
        if not held_without_player.has("shoot"):
            w_shoot = false
        if not held_without_player.has("pass"):
            w_pass = false
        if not held_without_player.has("tackle"):
            w_tkl = false
        sprint = false
        return
    # Keep the selected player under direct user control. Automatic switching
    # every 0.4 seconds made the joystick appear to control the wrong player.
    # Player changes now happen only via the switch button or invalid-player recovery.
    var i: Vector2 = (joy + Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")).limit_length(1.0)
    var spd := 7.0
    if sprint and stam > 0 and i.length() > .3:
        spd = 9.2
        stam = max(0.0, stam - .3 * dt)
    else:
        stam = min(1.0, stam + .12 * dt)
    pb.value = stam
    var desired_control_velocity: Vector3 = Vector3(i.x, 0, i.y) * spd
    var control_acceleration: float = 38.0 if i.length() > .08 else 52.0
    ctl.v = ctl.v.move_toward(desired_control_velocity, control_acceleration * dt)
    var can: bool = own == ctl or (own == null and ctl.n.position.distance_to(ball.position) < 1.3 and ball.position.y < 1.0)
    if (w_shoot or Input.is_action_just_pressed("ui_accept")) and can:
        var attack_x := 1.0 if ctl.t == 0 else -1.0
        var dir: Vector3 = Vector3(i.x, 0, i.y) if i.length() > .3 else Vector3(attack_x, 0, -ctl.n.position.z * .05)
        if dir.length_squared() < 0.001:
            dir = Vector3(attack_x, 0, 0)
        kick(dir, 18.0, 4.0)
    if w_pass and can:
        var m = mate(ctl)
        if m != null:
            var dd: float = ctl.n.position.distance_to(m.n.position)
            var pass_lead_time: float = clamp(dd / 15.0, .12, .48)
            var pass_target: Vector3 = m.n.position + m.v * pass_lead_time
            kick(pass_target - ctl.n.position, clamp(dd * 1.3 + 7, 9, 19), 0.0, true)
            ctl = m
            swt = .5
    if w_tkl and own != null and own.t == 1 and ctl.n.position.distance_to(own.n.position) < 2.2:
        tackle(ctl, own)
    # Touch actions stay active for as long as their finger is held.
    # Mouse/UI clicks remain one-shot because they are not in action_touches.
    var held_actions: Array = action_touches.values()
    if not held_actions.has("shoot"):
        w_shoot = false
    if not held_actions.has("pass"):
        w_pass = false
    if not held_actions.has("tackle"):
        w_tkl = false

func kick(dir: Vector3, sp: float, up: float, is_pass := false):
    dir.y = 0
    var kicker = own
    if kicker != null and is_instance_valid(kicker.n):
        kicker.ky = .35
        kicker.kick_t = .42 if not is_pass else .34
        kicker.kick_kind = "pass" if is_pass else "shot"
        var face_dir: Vector3 = dir.normalized()
        if face_dir.length_squared() > .001:
            kicker.n.rotation.y = atan2(face_dir.x, face_dir.z)
        if is_pass:
            mark_off(kicker)
    if dir.length_squared() < 0.001:
        dir = Vector3(1, 0, 0) if lt == 0 else Vector3(-1, 0, 0)
    bv = dir.normalized() * sp + Vector3(0, up, 0)
    own = null
    cd = .35
    ball.position.y = max(ball.position.y, .3)

func mate(p):
    if p == null or not is_instance_valid(p.n):
        return null
    var best = null
    var best_score := -INF
    var dr: float = 1.0 if p.t == 0 else -1.0
    var offside_line: float = max(line_for(p.t), ball.position.x * dr)
    for q in P:
        if q == p or q.t != p.t or q.r <= 0:
            continue
        if not is_instance_valid(q.n) or q.n.is_queued_for_deletion():
            continue
        var delta: Vector3 = q.n.position - p.n.position
        var distance: float = delta.length()
        if distance < 1.0 or distance > 25.0:
            continue
        # Avoid passing to a teammate already beyond the active offside line.
        var progress: float = q.n.position.x * dr
        if progress > offside_line + 0.15:
            continue
        var nearest_defender := 99.0
        for opponent in P:
            if opponent.t == p.t or opponent.r <= 0:
                continue
            if not is_instance_valid(opponent.n) or opponent.n.is_queued_for_deletion():
                continue
            nearest_defender = min(nearest_defender, q.n.position.distance_to(opponent.n.position))
        var forward_gain: float = (q.n.position.x - p.n.position.x) * dr
        var space_bonus: float = min(nearest_defender, 8.0) * 0.55
        var distance_penalty: float = distance * 0.24
        var backward_penalty: float = max(0.0, -forward_gain) * 0.8
        var score: float = forward_gain * 0.9 + space_bonus - distance_penalty - backward_penalty
        if score > best_score:
            best_score = score
            best = q
    return best

func chaser(t: int):
    var best = null
    var bd := 1e9
    for p in P:
        if p.t == t and p.r > 0 and p != ctl:
            var d: float = p.n.position.distance_to(ball.position)
            if d < bd:
                bd = d
                best = p
    return best

func ai(p, dt: float):
    if p == null or not is_instance_valid(p.n) or p.n.is_queued_for_deletion():
        return
    var dr: float = 1.0 if p.t == 0 else -1.0
    var pos: Vector3 = p.n.position
    var tgt: Vector3 = pos
    var sp := 5.0
    if p.r == 0:
        var gx: float = -dr * (L - 1.2)
        tgt = Vector3(gx + dr * clamp((16.0 - abs(ball.position.x - gx)) * .18, 0.0, 2.6), 0, clamp(ball.position.z * .4, -GW, GW))
        sp = 6.5
        if own == p:
            p.h += dt
            tgt = pos
            if p.h > 1.0:
                var keeper_outlet = mate(p)
                if keeper_outlet != null:
                    var outlet_lead: float = clamp(pos.distance_to(keeper_outlet.n.position) / 18.0, .12, .4)
                    kick((keeper_outlet.n.position + keeper_outlet.v * outlet_lead) - pos, 14.0, 2.0, true)
                else:
                    own = null
                    bv = Vector3(dr * 8.0, 2.0, 0)
        else:
            p.h = 0.0
    else:
        var mine: bool = own != null and is_instance_valid(own) and own.t == p.t
        if own == p:
            tgt = Vector3(dr * (L - 2.0), 0, clamp(-pos.z * .18, -4.0, 4.0))
            sp = 5.4
            var goal_distance: float = abs(dr * L - pos.x)
            var pressure := 99.0
            for opponent in P:
                if opponent.t != p.t and opponent.r > 0 and is_instance_valid(opponent.n) and not opponent.n.is_queued_for_deletion():
                    pressure = min(pressure, pos.distance_to(opponent.n.position))
            p.cdn -= dt
            if p.cdn <= 0.0:
                p.cdn = .28 + randf() * .22
                var shot_lane: float = abs(pos.z) + abs(ball.position.z - pos.z) * .25
                var can_shoot: bool = goal_distance < 16.0 and shot_lane < GW + 6.0
                var receiver = mate(p)
                if can_shoot and (goal_distance < 10.0 or pressure > 2.8 or receiver == null):
                    var aim_z: float = clamp(-pos.z * .55 + randf_range(-1.0, 1.0), -GW + .35, GW - .35)
                    kick(Vector3(dr * L - pos.x, 0, aim_z - pos.z), 17.0 if goal_distance < 10.0 else 15.5, randf_range(1.0, 2.6))
                elif receiver != null and (pressure < 3.2 or goal_distance > 13.0):
                    var pass_distance: float = pos.distance_to(receiver.n.position)
                    var lead_time: float = clamp(pass_distance / 17.0, .12, .48)
                    var receiver_target: Vector3 = receiver.n.position + receiver.v * lead_time
                    kick(receiver_target - pos, clamp(pass_distance * 1.15 + 6.0, 10.0, 18.0), 0.0, true)
                else:
                    # Carry into open space rather than firing a low-quality random pass.
                    var lane_z: float = clamp(pos.z * .35 + randf_range(-1.2, 1.2), -WD + 4.0, WD - 4.0)
                    tgt = Vector3(dr * L, 0, lane_z)
        elif p == chaser(p.t) and not mine:
            tgt = ball.position
            sp = 6.0
            if own != null and is_instance_valid(own) and own.t != p.t and pos.distance_to(own.n.position) < 1.7 and randf() < dt * 2.5:
                tackle(p, own)
        else:
            # Support play: spread into lanes and offer a forward passing option.
            var fx: float = p.home.x + ball.position.x * .34 + (dr * 8.0 if mine else -dr * 2.5)
            var fz: float = p.home.z * .72 + ball.position.z * .22
            if mine:
                var attacking_line: float = line_for(p.t)
                fx = dr * min(dr * fx, attacking_line - 1.0)
                if abs(p.home.z) > 8.0:
                    fz += sign(p.home.z) * 1.8
            elif own != null and own.t != p.t:
                # Nearby teammates compact around the ball; distant players retain shape.
                fz = p.home.z * .65 + ball.position.z * .18
            tgt = Vector3(clamp(fx, -L + 4.0, L - 4.0), 0, clamp(fz, -WD + 3.0, WD - 3.0))
    if p.t == 1:
        sp *= dmul
    var d: Vector3 = tgt - pos
    d.y = 0
    var desired := Vector3.ZERO
    if d.length_squared() > 0.01:
        desired = d.normalized() * sp * min(1.0, d.length() / 2.5)
    p.v = p.v.lerp(desired, min(1.0, dt * 8.0))

func move(dt: float):
    for p in P:
        p.hit_cd = maxf(0.0, p.hit_cd - dt)
        if p.tk > 0:
            var slide_factor: float = clamp(p.tk / .55, 0.0, 1.0)
            p.v = p.slide_dir * (6.0 * slide_factor)
            p.tk = maxf(0.0, p.tk - dt)
        elif p.st > 0:
            p.st = maxf(0.0, p.st - dt)
            p.v = Vector3.ZERO
        var n: Node3D = p.n
        # Goalkeeper positioning: anticipate the ball crossing the goal plane,
        # but keep the keeper inside a compact, mobile-friendly goal area.
        if p.r == 0 and own != p and p.st <= 0.0 and p.sv <= 0.0:
            var goal_x: float = -L if p.t == 0 else L
            var toward_goal: bool = (p.t == 0 and bv.x < -0.5) or (p.t == 1 and bv.x > 0.5)
            if toward_goal and absf(ball.position.x - goal_x) < 24.0:
                var time_to_line: float = clamp((goal_x - ball.position.x) / bv.x, 0.0, 1.25)
                var predicted_z: float = clamp(ball.position.z + bv.z * time_to_line, -GW * .82, GW * .82)
                var keeper_home_x: float = goal_x + (1.25 if p.t == 0 else -1.25)
                n.position.x = move_toward(n.position.x, keeper_home_x, dt * 2.8)
                n.position.z = move_toward(n.position.z, predicted_z, dt * 5.0)
        n.position += p.v * dt
        n.position.x = clamp(n.position.x, -L + .5, L - .5)
        n.position.z = clamp(n.position.z, -WD + .5, WD - .5)
        if p.v.length() > .6 and p.st <= 0.0:
            n.rotation.y = lerp_angle(n.rotation.y, atan2(p.v.x, p.v.z), min(1.0, dt * 12))
    # Resolve player-player contact and trigger a short physical reaction only
    # for meaningful relative motion, not for players standing shoulder-to-shoulder.
    for i in P.size():
        for j in range(i + 1, P.size()):
            var pa: Dictionary = P[i]
            var pc: Dictionary = P[j]
            var a: Node3D = pa.n
            var c: Node3D = pc.n
            var dv := Vector3(c.position.x - a.position.x, 0, c.position.z - a.position.z)
            var dl := dv.length()
            if dl < .78 and dl > .001:
                var relative_speed: float = (pa.v - pc.v).length()
                if relative_speed > 4.2 and (pa.hit_cd <= 0.0 or pc.hit_cd <= 0.0):
                    var normal: Vector3 = dv / dl
                    var victim: Dictionary = pa if pa.v.length() < pc.v.length() else pc
                    victim.st = maxf(victim.st, .72)
                    victim.fall_dir = -normal if victim == pa else normal
                    victim.hit_cd = 1.0
                    pa.hit_cd = maxf(pa.hit_cd, .65)
                    pc.hit_cd = maxf(pc.hit_cd, .65)
                    victim.v = Vector3.ZERO
                var o := dv / dl * (.78 - dl) * .5
                a.position -= o
                c.position += o

func line_for(t: int) -> float:
    var dr: float = 1.0 if t == 0 else -1.0
    var xs := []
    for q in P:
        if q.t != t and is_instance_valid(q.n) and not q.n.is_queued_for_deletion():
            xs.append(q.n.position.x * dr)
    if xs.is_empty():
        return 0.0
    xs.sort()
    return xs[max(0, xs.size() - 2)]

func mark_off(k):
    var dr: float = 1.0 if k.t == 0 else -1.0
    var line: float = max(line_for(k.t), ball.position.x * dr)
    off_list = []
    for q in P:
        if q.t == k.t and q != k and q.n.position.x * dr > line and q.n.position.x * dr > 0:
            off_list.append(q)
    off_team = k.t
    off_t = 3.0

func check_off(p):
    if off_t > 0 and p.t == off_team and p in off_list:
        var pos: Vector3 = p.n.position
        pos.y = 0
        off_list = []
        restart(Vector3(clamp(pos.x, -L + 1, L - 1), 0, clamp(pos.z, -WD + 1, WD - 1)), 1 - p.t, "تسلل!")

func tackle(a, v):
    var fa := Vector3(sin(a.n.rotation.y), 0, cos(a.n.rotation.y))
    var fv := Vector3(sin(v.n.rotation.y), 0, cos(v.n.rotation.y))
    var closing_speed: float = maxf(0.0, (a.v - v.v).length())
    var behind: bool = fa.dot(fv) > .4
    var foul_chance: float = (.48 if behind else .10) + clamp((closing_speed - 5.0) * .025, 0.0, .22)
    if randf() < foul_chance:
        foul(a, v)
    else:
        v.st = 1.05
        v.fall_dir = (v.n.position - a.n.position).normalized()
        v.hit_cd = 1.1
        a.tk = .55
        a.slide_dir = fa
        a.hit_cd = .9
        own = a
        cd = .3

func foul(a, v):
    var behind: bool = Vector3(sin(a.n.rotation.y), 0, cos(a.n.rotation.y)).dot(Vector3(sin(v.n.rotation.y), 0, cos(v.n.rotation.y))) > .4
    var r := randf()
    var red: bool = a.r != 0 and r < (.1 if behind else .02)
    var yel: bool = not red and r < (.5 if behind else .2)
    var txt := "خطأ"
    if yel:
        a.yc += 1
        txt = "خطأ - بطاقة صفراء"
        if a.yc >= 2 and a.r != 0:
            red = true
    if red:
        txt = "بطاقة حمراء!"
    card.color = Color.RED if red else Color.YELLOW
    card.visible = yel or red
    card_t = 2.2
    v.st = 1.25
    v.fall_dir = (v.n.position - a.n.position).normalized()
    v.hit_cd = 1.2
    a.tk = .28
    a.slide_dir = Vector3(sin(a.n.rotation.y), 0, cos(a.n.rotation.y))
    var pos: Vector3 = v.n.position
    pos = Vector3(clamp(pos.x, -L + 1, L - 1), 0, clamp(pos.z, -WD + 1, WD - 1))
    own = null
    if red:
        if ctl == a:
            ctl = null
            swt = 0.0
        P.erase(a)
        # Replay frames before/after a dismissal have different roster layouts.
        # Drop the old recording so players are never mapped to the wrong frame.
        rec.clear()
        if is_instance_valid(a.n):
            a.n.queue_free()
        ensure_controlled_player()
    var sx := 1.0 if v.t == 0 else -1.0
    if pos.x * sx > L - 8 and abs(pos.z) < 10:
        penalty(sx, v.t)
    else:
        restart(pos, v.t, txt)

func penalty(sx: float, team: int):
    restart(Vector3(sx * (L - 7.0), 0, 0), team, "ضربة جزاء!")
    if own == null or not is_instance_valid(own.n):
        return
    own.n.rotation.y = atan2(sx, 0.0)
    for q in P:
        if q != own and q.r != 0 and q.n.position.x * sx > L - 12:
            q.n.position.x = sx * (L - 13.0)
        if q.t != team and q.r == 0:
            q.n.position = Vector3(sx * (L - 1.2), 0, 0)

func restart(pos: Vector3, team: int, txt: String, gk := false):
    var best = null
    var bd := 1e9
    for p in P:
        if p.t == team and is_instance_valid(p.n) and not p.n.is_queued_for_deletion() and ((gk and p.r == 0) or (not gk and p.r > 0)):
            var d: float = p.n.position.distance_to(pos)
            if d < bd:
                bd = d
                best = p
    if best == null:
        for p in P:
            if p.t == team and is_instance_valid(p.n) and not p.n.is_queued_for_deletion():
                best = p
                break
    if best == null:
        own = null
        bv = Vector3.ZERO
        push_warning("تعذر تنفيذ استئناف اللعب: لا يوجد لاعب متاح للفريق")
        return
    best.n.position = pos
    best.n.rotation.y = atan2(-pos.x, -pos.z)
    best.v = Vector3.ZERO
    best.st = 0.0
    own = best
    bv = Vector3.ZERO
    cd = .3
    lt = team
    big.text = txt
    msg_t = 1.2

func collide_goal_frame():
    # Resolve contact with both posts and the crossbar before goal-line tests.
    # This prevents the ball passing through the visible goal frame.
    for side in [-1, 1]:
        for z in [-GW, GW]:
            var post_center := Vector3(side * L, GH * .5, z)
            var post_delta: Vector3 = ball.position - post_center
            var post_min := .37
            if post_delta.length_squared() < post_min * post_min:
                var normal := post_delta.normalized() if post_delta.length_squared() > .0001 else Vector3(-side, 0, 0)
                ball.position = post_center + normal * post_min
                var impact: float = bv.dot(normal)
                if impact < 0.0:
                    bv -= normal * (1.55 * impact)
        var bar_center := Vector3(side * L, GH, 0)
        var bar_delta: Vector3 = ball.position - bar_center
        var bar_min := .38
        if bar_delta.length_squared() < bar_min * bar_min:
            var bar_normal := bar_delta.normalized() if bar_delta.length_squared() > .0001 else Vector3(-side, 0, 0)
            ball.position = bar_center + bar_normal * bar_min
            var bar_impact: float = bv.dot(bar_normal)
            if bar_impact < 0.0:
                bv -= bar_normal * (1.5 * bar_impact)

func ball_update(dt: float):
    if own != null:
        if not is_instance_valid(own) or not is_instance_valid(own.n) or own.n.is_queued_for_deletion():
            own = null
        else:
            var n: Node3D = own.n
            lt = own.t
            if own.t != off_team:
                off_list = []
            var ph: float = own.ph
            var sa: float = own.sa
            var carry_height: float = 1.0 if own.r == 0 and own.has("keeper_catch") and own.keeper_catch else .2 + abs(sin(ph)) * .08 * sa
            var carry_distance: float = .48 if own.r == 0 and own.has("keeper_catch") and own.keeper_catch else (.75 + sin(ph * 2.0) * .12 * sa)
            ball.position = n.position + Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)) * carry_distance + Vector3(0, carry_height, 0)
            bv = Vector3.ZERO
            return

    # Frame-rate independent ball motion: gravity, air resistance and rolling drag.
    bv.y -= 22.0 * dt
    ball.position += bv * dt
    if ball.position.y <= .2:
        ball.position.y = .2
        if bv.y < -1.2:
            bv.y = -bv.y * .48
        else:
            bv.y = 0.0
        var rolling_drag: float = exp(-2.1 * dt)
        bv.x *= rolling_drag
        bv.z *= rolling_drag
    else:
        var air_drag: float = exp(-.12 * dt)
        bv.x *= air_drag
        bv.z *= air_drag
        bv.y *= exp(-.025 * dt)

    # Prevent unstable velocities after frame spikes or unusually strong kicks.
    var horizontal_speed := Vector2(bv.x, bv.z).length()
    if horizontal_speed > 28.0:
        var horizontal := Vector2(bv.x, bv.z).normalized() * 28.0
        bv.x = horizontal.x
        bv.z = horizontal.y
    bv.y = clamp(bv.y, -24.0, 18.0)
    collide_goal_frame()

    if abs(ball.position.z) > WD + .3:
        restart(Vector3(clamp(ball.position.x, -L + 1, L - 1), 0, sign(ball.position.z) * WD), 1 - lt, "رمية تماس")
        return
    if abs(ball.position.x) > L:
        if abs(ball.position.z) < GW and ball.position.y < GH:
            if abs(ball.position.x) > L + .4:
                goal(0 if ball.position.x > 0 else 1)
                return
        else:
            var sx: float = sign(ball.position.x)
            var dfn := 1 if sx > 0 else 0
            if lt == dfn:
                restart(Vector3(sx * (L - .5), 0, sign(ball.position.z) * (WD - .5)), 1 - dfn, "ركنية")
            else:
                restart(Vector3(sx * (L - 5.5), 0, 0), dfn, "ضربة مرمى", true)
            return

    ball.rotation.x += bv.z * dt * 3.0
    ball.rotation.z -= bv.x * dt * 3.0

    if cd <= 0.0:
        var sp := Vector2(bv.x, bv.z).length()
        for p in P:
            if p == null or p.r < 0 or not is_instance_valid(p.n) or p.n.is_queued_for_deletion():
                continue
            var gk: bool = p.r == 0
            var pp: Vector3 = p.n.position
            var reach: float = 1.35 if gk else 1.0
            var max_height: float = 2.35 if gk else 1.05
            var control_speed: float = 18.0 if gk else 15.5
            var distance: float = Vector2(pp.x - ball.position.x, pp.z - ball.position.z).length()
            var keeper_goal_x: float = -L if p.t == 0 else L
            # Aerial contact uses the head joint and redirects the ball forward.
            if not gk and distance < 1.05 and ball.position.y >= 1.25 and ball.position.y <= 2.35 and sp > 2.0 and p.st <= 0.0:
                p.head_t = .4
                var attack_dir: float = 1.0 if p.t == 0 else -1.0
                var header_dir := Vector3(attack_dir, .12, clamp(-ball.position.z * .035, -.35, .35)).normalized()
                bv = header_dir * clamp(sp * .82, 4.0, 11.0) + Vector3(0, 1.0, 0)
                own = null
                cd = .28
                break
            if not gk and distance < .9 and ball.position.y >= .48 and ball.position.y < 1.25 and sp > 3.5 and p.st <= 0.0:
                p.ky = .34
                var attack_dir: float = 1.0 if p.t == 0 else -1.0
                var volley_dir := Vector3(attack_dir, .28, clamp(-ball.position.z * .025, -.3, .3)).normalized()
                bv = volley_dir * clamp(sp * .75, 5.0, 10.5) + Vector3(0, 1.2, 0)
                own = null
                cd = .32
                break
            var in_keeper_area: bool = absf(ball.position.x - keeper_goal_x) < 18.0 and abs(ball.position.z) < 13.0
            if gk and in_keeper_area and distance < 1.85 and ball.position.y < 2.8 and sp >= 8.0 and p.sv <= 0.0 and p.st <= 0.0:
                var save_side: Vector3 = Vector3(ball.position.x - pp.x, 0, ball.position.z - pp.z).normalized()
                p.sv = .65
                p.sd = save_side
                p.hit_cd = .7
                var push_dir: Vector3 = Vector3(save_side.x, .28, save_side.z).normalized()
                bv = push_dir * clamp(sp * .62, 5.5, 13.0)
                ball.position += push_dir * .35
                own = null
                cd = .42
                break
            if distance < reach and ball.position.y < max_height and sp < control_speed and p.st <= 0.0:
                own = p
                if gk and in_keeper_area and ball.position.y < 2.1:
                    p.keeper_catch = true
                    p.sv = .35
                check_off(p)
                break
func goal(t: int):
    sc[t] += 1
    big.text = "هدف!" if t == 0 else "هدف للخصم"
    pause = 2.5
    goal_pend = true
    confetti(Vector3(sign(ball.position.x) * L, 2, 0), kit[t][0])
    kt = 1 - t
    own = null
    bv = Vector3.ZERO

func cam_follow(dt: float):
    var cel: bool = pause > 0 and not ft
    var lead_time: float = .28 if not cel else .08
    var predicted_ball: Vector3 = ball.position + bv * lead_time
    var cx: float = clamp(lerp(ball.position.x, predicted_ball.x, .35) * .8, -22.0, 22.0)
    var heights := [22.0, 16.0, 27.0]
    var distances := [32.0, 25.0, 39.0]
    var fovs := [42.0, 38.0, 48.0]
    var zoom: float = [1.12, 1.0, 0.88][sel[8]]
    var target_fov: float = fovs[sel[7]]
    cam.fov = lerp(cam.fov, target_fov - (5.0 if cel else 0.0), min(1.0, dt * 3))
    var tp := Vector3(cx, heights[sel[7]] * zoom, distances[sel[7]] * zoom)
    if cel:
        tp = Vector3(ball.position.x * .6, 9.0 * zoom, 26.0 * zoom)
    var camera_smooth: float = 1.0 - exp(-dt * 3.2)
    cam.position = cam.position.lerp(tp, camera_smooth)
    if cel and pause > 1.6:
        cam.position += Vector3(randf() - .5, randf() - .5, 0) * .25
    if cel:
        cam.look_at(Vector3(ball.position.x * .6, 1.5, 0))
    else:
        var look_target := Vector3(lerp(cam.position.x, predicted_ball.x, .22), clamp(predicted_ball.y * .18, .0, 1.2), lerp(2.0, predicted_ball.z, .18))
        cam.look_at(look_target)

func build_teams():
    for p in P:
        p.n.queue_free()
    P.clear()
    var A: Dictionary = CLUBS[sel[0]]
    var B: Dictionary = CLUBS[sel[1]]
    var ca := Color(A.a)
    var cb := Color(B.a)
    var cs := Color(B.b)
    if Vector3(ca.r, ca.g, ca.b).distance_to(Vector3(cb.r, cb.g, cb.b)) < 0.6:
        cb = Color(B.b)
        cs = Color(B.a)
    kit = [[ca, Color(A.b), Color(A.gk)], [cb, cs, Color(B.gk)]]
    form = [sel[2], randi() % 3]
    load_lib()
    for t in 2:
        for r in 11:
            mk_player(t, r)
    ctl = null
    own = null

func menu_lbl(txt: String, pos: Vector2, size: Vector2, fs: int, col: Color) -> Label:
    var l := Label.new()
    l.text = txt
    l.position = pos
    l.size = size
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", fs)
    l.add_theme_color_override("font_color", col)
    menu.add_child(l)
    return l

func menu_btn(txt: String, pos: Vector2, size: Vector2, f: Callable):
    var b := Button.new()
    b.text = txt
    b.position = pos
    b.size = size
    b.add_theme_font_size_override("font_size", 30)
    style_button(b, Color("ffd54f"))
    b.pressed.connect(f)
    menu.add_child(b)

func build_menu():
    menu = Control.new()
    menu.size = Vector2(1280, 720)
    ui.add_child(menu)
    var bg := ColorRect.new()
    bg.size = Vector2(1280, 720)
    bg.color = Color(0.015, 0.035, 0.075, 0.94)
    menu.add_child(bg)
    menu_lbl("FOOTBALL 3D", Vector2(0, 18), Vector2(1280, 66), 46, Color("ffd54f"))
    menu_lbl("مركز المباراة  •  اختر إعداداتك", Vector2(0, 78), Vector2(1280, 42), 24, Color("b0bec5"))
    var titles := ["فريقك", "الخصم", "التشكيلة", "الصعوبة", "الملعب", "طريقة اللعب", "مدة الشوط", "الكاميرا", "تقريب الكاميرا", "نمط التحكم"]
    for i in 10:
        var col := i / 5
        var row := i % 5
        var x := 42.0 + col * 620.0
        var y := 150.0 + row * 78.0
        menu_lbl(titles[i], Vector2(x, y), Vector2(150, 56), 24, Color("90caf9"))
        menu_btn("‹", Vector2(x + 154, y + 3), Vector2(48, 50), func(): chg(i, -1))
        mvals.append(menu_lbl("", Vector2(x + 205, y + 3), Vector2(210, 50), 23, Color.WHITE))
        menu_btn("›", Vector2(x + 418, y + 3), Vector2(48, 50), func(): chg(i, 1))
        if i < 2:
            var swatch := ColorRect.new()
            swatch.size = Vector2(22, 22)
            swatch.position = Vector2(x + 470, y + 17)
            menu.add_child(swatch)
            sw.append(swatch)
    menu_btn("ابدأ المباراة", Vector2(380, 570), Vector2(270, 76), start_game)
    menu_btn("الإعدادات", Vector2(670, 570), Vector2(220, 76), open_settings)
    quality_button = Button.new()
    quality_button.position = Vector2(900, 578)
    quality_button.size = Vector2(260, 62)
    quality_button.add_theme_font_size_override("font_size", 24)
    style_button(quality_button, Color("80cbc4"))
    quality_button.pressed.connect(cycle_quality)
    menu.add_child(quality_button)
    refresh_menu()
    apply_quality_profile()

func opt_text(i: int) -> String:
    match i:
        0, 1:
            return CLUBS[sel[i]].n
        2:
            return FORMS[sel[2]].n
        3:
            return ["سهل", "متوسط", "صعب"][sel[3]]
        4:
            return ["الملعب الوطني", "ملعب المدينة", "الملعب الساحلي"][sel[4]]
        5:
            return ["مباراة كاملة", "شوط واحد", "تدريب حر"][sel[5]]
        6:
            return ["قصير 90 ثانية", "متوسط 3 دقائق", "طويل 5 دقائق"][sel[6]]
        7:
            return ["بث تلفزيوني", "كاميرا قريبة", "كاميرا واسعة"][sel[7]]
        8:
            return ["تقريب بعيد", "تقريب قياسي", "تقريب قريب"][sel[8]]
        9:
            return ["كلاسيكي", "DLS حديث"][sel[9]]
    return ""

func refresh_menu():
    for i in 10:
        mvals[i].text = opt_text(i)
    sw[0].color = Color(CLUBS[sel[0]].a)
    sw[1].color = Color(CLUBS[sel[1]].a)

func save_game_settings():
    var cfg := ConfigFile.new()
    cfg.set_value("video", "quality", quality_level)
    for i in 10:
        cfg.set_value("match", "option_" + str(i), sel[i])
    var err := cfg.save(SETTINGS_PATH)
    if err != OK:
        push_warning("تعذر حفظ الإعدادات: " + str(err))

func chg(i: int, d: int):
    var counts := [8, 8, 3, 3, 3, 3, 3, 3, 3, 2]
    sel[i] = posmod(sel[i] + d, counts[i])
    match i:
        0, 1, 2:
            build_teams()
            reset()
        4:
            apply_stadium_profile()
        7, 8:
            apply_camera_profile()
        9:
            apply_control_layout()
    match_seconds = [90, 180, 300][sel[6]]
    match_mode = sel[5]
    refresh_menu()
    save_game_settings()

func open_settings():
    var dialog := AcceptDialog.new()
    dialog.title = "ملخص إعدادات المباراة"
    dialog.dialog_text = "الملعب: %s\nطريقة اللعب: %s\nمدة الشوط: %s\nالكاميرا: %s\nالتقريب: %s\nالتحكم: %s\nالجودة: %s\n\nيمكن تعديل كل خيار من الأسهم في مركز المباراة، وتُحفظ الاختيارات تلقائياً." % [
        opt_text(4), opt_text(5), opt_text(6), opt_text(7), opt_text(8), opt_text(9),
        ["منخفضة", "متوازنة", "عالية"][quality_level]]
    menu.add_child(dialog)
    dialog.popup_centered()

func apply_stadium_profile():
    if game_environment == null or sun_light == null:
        return
    var skies := [Color("8bb8dc"), Color("17263f"), Color("e6a36c")]
    var ambient := [Color("b7c8d8"), Color("59677f"), Color("e3a27a")]
    var energies := [1.0, 0.48, 0.82]
    var grass_a := [Color("2e7d32"), Color("164b35"), Color("397b43")]
    var grass_b := [Color("388e3c"), Color("1d5b40"), Color("4b8c50")]
    var trim_colors := [Color("263238"), Color("101c2c"), Color("5d4037")]
    game_environment.background_mode = Environment.BG_COLOR
    game_environment.background_color = skies[sel[4]]
    game_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    game_environment.ambient_light_color = ambient[sel[4]]
    sun_light.light_energy = energies[sel[4]]
    sun_light.rotation_degrees = [Vector3(-55, -30, 0), Vector3(-35, -10, 0), Vector3(-12, 35, 0)][sel[4]]
    stadium_name = ["الملعب الوطني", "ملعب المدينة", "الملعب الساحلي"][sel[4]]
    for i in field_stripes.size():
        field_stripes[i].material_override = mat(grass_a[sel[4]] if i % 2 == 0 else grass_b[sel[4]], .95)
    for fascia in stadium_trim:
        fascia.material_override = mat(trim_colors[sel[4]], .72)

func apply_camera_profile():
    if cam == null:
        return
    var heights := [22.0, 16.0, 27.0]
    var distances := [32.0, 25.0, 39.0]
    var fovs := [42.0, 38.0, 48.0]
    var zoom: float = [1.12, 1.0, 0.88][sel[8]]
    cam.fov = fovs[sel[7]]
    cam.position = Vector3(0, heights[sel[7]] * zoom, distances[sel[7]] * zoom)

func apply_control_layout():
    if shoot_button == null or not is_instance_valid(shoot_button):
        return
    if sel[9] == 0:
        shoot_button.position = Vector2(1080, 520)
        shoot_button.size = Vector2(150, 150)
        pass_button.position = Vector2(900, 560)
        pass_button.size = Vector2(130, 130)
        tackle_button.position = Vector2(1100, 360)
        tackle_button.size = Vector2(110, 110)
        switch_button.position = Vector2(755, 555)
        switch_button.size = Vector2(105, 105)
        sprint_button.position = Vector2(930, 410)
        sprint_button.size = Vector2(110, 110)
    else:
        shoot_button.position = Vector2(1090, 510)
        shoot_button.size = Vector2(135, 135)
        pass_button.position = Vector2(930, 555)
        pass_button.size = Vector2(115, 115)
        tackle_button.position = Vector2(1095, 365)
        tackle_button.size = Vector2(105, 105)
        switch_button.position = Vector2(790, 570)
        switch_button.size = Vector2(95, 95)
        sprint_button.position = Vector2(945, 415)
        sprint_button.size = Vector2(100, 100)

func start_game():
    build_teams()
    dmul = [.9, 1.0, 1.12][sel[3]]
    match_seconds = [90, 180, 300][sel[6]]
    match_mode = sel[5]
    sc = [0, 0]
    half = 1
    tl = -1.0 if match_mode == 2 else float(match_seconds)
    kt = 0
    ft = false
    pause = 0.0
    goal_pend = false
    apply_stadium_profile()
    apply_camera_profile()
    apply_control_layout()
    reset()
    manual_paused = false
    pause_panel.visible = false
    menu.visible = false
    hud.visible = true
    playing = true
    intro = 3.0
    big.text = CLUBS[sel[0]].n + "  ×  " + CLUBS[sel[1]].n

func rec_frame():
    var f := PackedVector3Array()
    f.append(ball.position)
    for p in P:
        f.append(Vector3(p.n.position.x, p.n.position.z, p.n.rotation.y))
        f.append(Vector3(p.v.x, p.v.z, p.n.position.y))
    rec.append(f)
    if rec.size() > 240:
        rec.pop_front()

func start_replay():
    if rec.size() < 2:
        replaying = false
        reset()
        return
    replaying = true
    rp_f = 0.0
    big.text = ""
    rp_lab.visible = true
    for b in bars:
        b.visible = true
    for c in hud.get_children():
        if c is Button:
            c.visible = false

func do_replay(dt: float):
    if rec.is_empty():
        replaying = false
        rp_lab.visible = false
        for b in bars:
            b.visible = false
        reset()
        return
    rp_f += dt * 30.0
    var idx := int(rp_f)
    if idx >= rec.size():
        replaying = false
        rp_lab.visible = false
        for b in bars:
            b.visible = false
        for c in hud.get_children():
            if c is Button:
                c.visible = true
        reset()
        return
    var f: PackedVector3Array = rec[idx]
    ball.position = f[0]
    var k := 1
    for p in P:
        if k + 1 < f.size():
            var b: Vector3 = f[k + 1]
            p.v = Vector3(b.x, 0, b.y)
        k += 2
    animate(dt * .5)
    k = 1
    for p in P:
        if k + 1 < f.size():
            var a: Vector3 = f[k]
            p.n.position = Vector3(a.x, p.n.position.y, a.y)
            p.n.rotation.y = a.z
        k += 2
    rp_lab.modulate.a = .6 + .4 * sin(Time.get_ticks_msec() * .008)
    var sx: float = sign(rec.back()[0].x)
    cam.fov = 48
    cam.position = cam.position.lerp(Vector3(sx * (L - 14), 5, 24), min(1.0, dt * 2))
    cam.look_at(ball.position + Vector3(0, 1, 0))

func confetti(pos: Vector3, col: Color):
    for c in [col, Color.WHITE, Color("ffd54f")]:
        var ps := CPUParticles3D.new()
        ps.position = pos
        ps.one_shot = true
        ps.amount = 28
        ps.lifetime = 1.8
        ps.explosiveness = .95
        ps.direction = Vector3(0, 1, 0)
        ps.spread = 55.0
        ps.initial_velocity_min = 6.0
        ps.initial_velocity_max = 13.0
        ps.gravity = Vector3(0, -9, 0)
        var q := QuadMesh.new()
        q.size = Vector2(.18, .18)
        var m := StandardMaterial3D.new()
        m.albedo_color = c
        m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
        q.material = m
        ps.mesh = q
        add_child(ps)
        ps.emitting = true
        get_tree().create_timer(4.0).timeout.connect(ps.queue_free)
