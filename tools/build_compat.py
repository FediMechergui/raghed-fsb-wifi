"""Prepare a separate Godot 4.8 Compatibility project from Raghed v1.1.0.

python build_compat.py path/to/FSB_Godot path/to/new_project
Then import the new project and export its Windows Desktop preset.
"""
import argparse
from pathlib import Path
import shutil

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("source", type=Path)
parser.add_argument("destination", type=Path)
args = parser.parse_args()
source, dest = args.source.resolve(), args.destination.resolve()
if not (source/'project.godot').is_file() or dest.exists() or source in dest.parents:
    parser.error("Supply an FSB_Godot source folder and a new, separate destination.")
shutil.copytree(source, dest, ignore=shutil.ignore_patterns(".godot", ".git", "__pycache__"))

def write(name, data):
    (dest / name).write_text(data, encoding="utf-8", newline="\n")

def edit(name, *pairs):
    data = (dest / name).read_text(encoding="utf-8")
    for old, new in pairs:
        if data.count(old) != 1:
            raise ValueError(f"Expected one occurrence of {old!r} in {name}")
        data = data.replace(old, new)
    write(name, data)

edit("export_presets.cfg", ('export_path="../Raghed.exe"', 'export_path="../Raghed_Compat.exe"'))
edit("project.godot",
    ('"Forward Plus"', '"GL Compatibility"'),
    ('"forward_plus"', '"gl_compatibility"'),
    ('run/main_scene="res://main.tscn"', 'run/main_scene="res://startup.tscn"\nrun/flush_stdout_on_print=true'),
    ('[display]', '[debug]\n\nfile_logging/enable_file_logging=true\nfile_logging/log_path="user://logs/compatibility.log"\n\n[display]'),
    ('window_width_override=1280', 'window_width_override=960'),
    ('window_height_override=800', 'window_height_override=600'),
    ('allow_hidpi=true', 'allow_hidpi=false'),
    ('msaa_3d=2', 'msaa_3d=0'),
    ('shadow/size=8192','shadow/size=2048'),
    ('anisotropic_filtering_level=3','anisotropic_filtering_level=1'))
write("startup.tscn", '''[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://src/startup.gd" id="1"]

[node name="Startup" type="ColorRect"]
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0.035, 0.098, 0.145, 1)
script = ExtResource("1")

[node name="Title" type="Label" parent="."]
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -500.0
offset_top = -94.0
offset_right = 500.0
offset_bottom = -4.0
theme_override_colors/font_color = Color(1, 0.83, 0.53, 1)
theme_override_font_sizes/font_size = 52
text = "Raghed  /  Après les cours"
horizontal_alignment = 1
vertical_alignment = 1

[node name="Status" type="Label" parent="."]
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -510.0
offset_top = 11.0
offset_right = 510.0
offset_bottom = 78.0
theme_override_colors/font_color = Color(0.76, 0.9, 0.9, 1)
theme_override_font_sizes/font_size = 25
text = "Chargement du campus de Bizerte…"
horizontal_alignment = 1
vertical_alignment = 1
''')
write("src/startup.gd", '''extends ColorRect

func _ready() -> void:
	print("BOOT renderer=", RenderingServer.get_current_rendering_method(), " audio=", AudioServer.get_driver_name())
	# Give the window a real frame before the world is constructed.
	await get_tree().process_frame
	await get_tree().process_frame
	print("BOOT loading campus")
	var status := get_tree().change_scene_to_file("res://main.tscn")
	if status != OK:
		$Status.text = "Erreur de chargement (%s). Consultez le journal." % status
		push_error("Campus scene unavailable: %s" % status)
''')
edit("src/main.gd",
    ('Engine.max_fps=60','Engine.max_fps=30\n\tprint("BOOT scene loaded")'),
    ('\t\tvar part = load(', '\t\tprint("BOOT ", dataset)\n\t\tvar part = load('),
    ('\tradio.build()', '\tprint("BOOT radio")\n\tradio.build()'),
    ('\tfield.build(self)', '\tprint("BOOT players and instruments")\n\tfield.build(self)'),
    ('\tready_for_input = true', '\tready_for_input = true\n\tRenderingServer.frame_post_draw.connect(func(): print("BOOT first campus frame"), CONNECT_ONE_SHOT)'),
    ('Sky.RADIANCE_SIZE_256','Sky.RADIANCE_SIZE_64'),
    ('env.ssao_enabled=true','env.ssao_enabled=false'),
    ('env.ssil_enabled=true','env.ssil_enabled=false'),
    ('env.glow_enabled=true','env.glow_enabled=false'),
    ('sun.shadow_enabled=true','sun.shadow_enabled=false'),
    ('sun.directional_shadow_max_distance=870','sun.directional_shadow_max_distance=95'))
edit("src/cinema.gd",
    ('var quality:=true','var quality:=false'),
    ('''	host.skyenv.ssil_enabled=quality
	host.skyenv.ssao_enabled=quality
	get_viewport().msaa_3d=Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale=1. if quality else .76''',
     '''	host.sun.shadow_enabled=quality
	fx.visible=on and quality'''),
    ('fx.show()', 'fx.visible=quality'),
    ('lens.dof_blur_far_enabled=quality','lens.dof_blur_far_enabled=false'),
    ('lens.dof_blur_near_enabled=quality and detail', 'lens.dof_blur_near_enabled=false'))
edit("src/meter.gd",
    ('Viewport.MSAA_4X','Viewport.MSAA_DISABLED'),
    ('env.ssao_enabled=true','env.ssao_enabled=false'),
    ('Vector2i(730,846)','Vector2i(365,423)'))
edit("src/indoor_walk.gd", ('_light.shadow_enabled=true', '_light.shadow_enabled=false'))
name = "src/terrain.gd"
s = (dest / name).read_text(encoding="utf-8")
edit(name, ('const PIXELS := 4096','const PIXELS := 2048'),
    (s[s.index('uniform sampler2D soil_n'):s.index('varying vec2 ground;')],''),
    (s[s.index('\tvec3 n = w.r'):s.index('\tSPECULAR=mix')], '\tROUGHNESS=.89;\n'),
    (s[s.index('\t\tmat.set_shader_parameter(name_key+"_n"'):s.index('\tvar plane := PlaneMesh.new()',s.index('func build(data: Dictionary)'))], ''))
for folder in ("materials", "enhanced", "architecture"):
    for meta in (dest / "assets" / folder).rglob("*.jpg.import"):
        s = meta.read_text(encoding="utf-8")
        if 'process/size_limit=0' in s:
            write(meta, s.replace("process/size_limit=0", "process/size_limit=1024"))
print(dest)
