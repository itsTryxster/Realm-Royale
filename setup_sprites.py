import os
import shutil

src_dir = r'C:\Users\azuce\Downloads\TP GAME DEV\sprites'
dst_base = r'C:\Users\azuce\Downloads\TP GAME DEV\game\sprites'

# The user explicitly told us:
# idle = 1-13 (13 frames)
# walk_side = 14-22 (9 frames)
# walk_up = 23-31 (9 frames)
# walk-down = 32-40 (9 frames)
# attack = 41-55 (15 frames)
mapping = {
    'idle': range(1, 14),
    'walk_side': range(14, 23),
    'walk_up': range(23, 32),
    'walk_down': range(32, 41),
    'attack': range(41, 56)  # 41 to 55 inclusive (15 frames)
}

# 1. Copy the exact designer frames
for anim, frame_range in mapping.items():
    d = os.path.join(dst_base, anim)
    if os.path.exists(d):
        shutil.rmtree(d)
    os.makedirs(d, exist_ok=True)
    for idx, num in enumerate(frame_range):
        src_file = os.path.join(src_dir, f'MainCharacter_{num:04d}.png')
        dst_file = os.path.join(d, f'{anim}_{idx}.png')
        shutil.copy2(src_file, dst_file)
    print(f'Populated {anim} with {len(frame_range)} frames')

# 2. Build player.tscn
# Animations and speeds:
# Attack has 15 frames. User asked: 'can we increase the fps'
# At 24 FPS, 15 frames = 0.625 seconds (snappy and fluid!)
anims = [
    ('idle', 13, 10.0, True),
    ('walk_side', 9, 16.0, True),
    ('walk_up', 9, 16.0, True),
    ('walk_down', 9, 16.0, True),
    ('attack', 15, 36.0, False)
]

ext_resources = ['[ext_resource type="Script" path="res://player.gd" id="1_script"]']
ext_id = 2

anim_blocks = []
for name, count, speed, loop in anims:
    frame_entries = []
    for i in range(count):
        res_id = f'{ext_id}_tex'
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://sprites/{name}/{name}_{i}.png" id="{res_id}"]')
        frame_entries.append('{\n"duration": 1.0,\n"texture": ExtResource("' + res_id + '")\n}')
        ext_id += 1
    
    joined_frames = ',\n'.join(frame_entries)
    anim_blocks.append(f'''{{
"frames": [
{joined_frames}
],
"loop": {'true' if loop else 'false'},
"name": &"{name}",
"speed": {speed}
}}''')

all_anims = ',\n'.join(anim_blocks)
all_ext = '\n'.join(ext_resources)

# Since each frame is 640x640:
# Character bbox in frame is roughly 350x370.
# At scale = Vector2(0.22, 0.22): character is ~80px tall.
# With Camera2D zoom = Vector2(1.5, 1.5): character appears ~120px tall on 1080p screen.
# Perfectly proportioned, crisp retro pixel art!
tscn_content = f'''[gd_scene load_steps={ext_id + 4} format=3]

{all_ext}

[sub_resource type="SpriteFrames" id="SpriteFrames_player"]
animations = [
{all_anims}
]

[sub_resource type="CapsuleShape2D" id="CapsuleShape2D_body"]
radius = 16.0
height = 36.0

[sub_resource type="RectangleShape2D" id="RectangleShape2D_hitbox"]
size = Vector2(65, 65)

[node name="Player" type="CharacterBody2D"]
motion_mode = 1
script = ExtResource("1_script")

[node name="AnimatedSprite2D" type="AnimatedSprite2D" parent="."]
texture_filter = 1
position = Vector2(0, -35)
scale = Vector2(0.22, 0.22)
sprite_frames = SubResource("SpriteFrames_player")
animation = &"idle"
autoplay = "idle"

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
position = Vector2(0, -14)
rotation = 1.5708
shape = SubResource("CapsuleShape2D_body")

[node name="Hitbox" type="Area2D" parent="."]
position = Vector2(45, -30)

[node name="CollisionShape2D" type="CollisionShape2D" parent="Hitbox"]
shape = SubResource("RectangleShape2D_hitbox")

[node name="Camera2D" type="Camera2D" parent="."]
position = Vector2(0, -30)
zoom = Vector2(1.5, 1.5)
position_smoothing_enabled = true
position_smoothing_speed = 7.0
'''

target_tscn = r'C:\Users\azuce\Downloads\TP GAME DEV\game\player.tscn'
with open(target_tscn, 'w', encoding='utf-8') as f:
    f.write(tscn_content)

print(f'Wrote {target_tscn} with {ext_id - 2} frames total!')
