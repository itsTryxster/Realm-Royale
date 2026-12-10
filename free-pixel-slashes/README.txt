FREE PIXEL SLASHES
3 melee effects at 32, 48 and 64 px: a sword swing, a cleave and a claw

What's in here
  swing/      a forehand swing: from above and behind, through the front,
              down (steel)
  cleave/     a tall overhead chop that slams into the ground: dust,
              cracks, grit (fire)
  claw/       three claw rakes, one after another (arcane)
  rpg-maker/  the same 9, ready for RPG Maker MV and MZ
  demo/       a Godot 4 scene: all 9 playing, and fighters facing both
              ways (open demo.tscn, press F6)

Each one comes at 32, 48 and 64 px. That's 9 sheets.

They all play once: the stroke, then it thins and breaks up. Don't loop
them.
  32 px: 8 frames   48 px: 10 frames   64 px: 12 frames, all at 20 fps
They face right; mirror them for left (in Godot, scale.x = -1, not flip_h;
see below). Each size is drawn at that size, not scaled up or down.

Every effect is a PNG sheet (one row, transparent background) with a JSON
file and a Godot SpriteFrames file (.tres) of the same name next to it,
and a frames/ folder with each frame as its own PNG. The JSON has the frame
size, frame count, fps, columns and rows, each frame's x/y, the colors, and
an origin: the pixel to put on your character's hand for the swing and
the cleave, or on the point of impact for the claw. File names say the
kind, color and size: cleave-fire-48.png is 48 x 48 per frame.

Godot 4
  AnimatedSprite2D: drag the .tres onto Sprite Frames. It already has the
  frames and the fps, with loop off. Keep the .tres next to its PNG.
  Or Sprite2D: Texture = the PNG, Animation > Hframes = the "columns" value
  in the JSON, Vframes = 1, and animate the frame property.
  Set Texture Filter to Nearest or they'll look blurry.
  To line up the origin, set the sprite's Offset to
  (frame_width / 2 - origin.x, frame_height / 2 - origin.y).
  The Offsets, already worked out from the JSON with that formula, so
  the origin pixel sits on the sprite's position (put the position on the
  hand for a swing or cleave):
                 32 px     48 px     64 px
    swing        (5, 0)    (7, 0)    (9, -1)    on the hand
    cleave       (2, 0)    (3, 0)    (4, 0)     on the hand
    claw         (2, 0)    (2, 0)    (3, 0)     on the middle of the strike
  Facing left: set scale.x = -1 on the effect, not flip_h. Scale mirrors
  the art and the Offset together, so the arc stays on the hand; flip_h
  mirrors only the art, and a 48 px swing lands 14 px off the hand.
  To see them moving, put the free-pixel-slashes folder anywhere inside
  a Godot 4 project, open demo/demo.tscn and press F6 (Run Current
  Scene). The left side shows all 9 with their file names; Space or a
  click shows the next one. On the right two fighters, one facing each
  way, take turns with a swing, a cleave and a claw at 48 px. Its
  slash() function is the whole recipe: the Offset from the table, a
  mirror (scale.x = -1) when facing left, and freed when it ends. Tested
  in Godot 4.6. Delete demo/ if you don't want it.
  From code, the same recipe:
    func slash(file: String, hand: Vector2, offset: Vector2, facing_left: bool) -> void:
        var fx := AnimatedSprite2D.new()
        fx.sprite_frames = load("res://free-pixel-slashes/" + file)
        fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        fx.offset = offset              # from the table above
        fx.position = hand              # the hand, or the impact point for the claw
        if facing_left:
            fx.scale.x = -1
        fx.animation_finished.connect(fx.queue_free)
        add_child(fx)
        fx.play()
    # hand: the attacker's hand position, in the same node's coordinates
    slash("swing/swing-steel-32.tres", hand, Vector2(5, 0), facing_left)
  Which size: about twice your character's height. The demo's 24 px tall
  fighters use the 48 px set; a 16 px tall character suits 32 px, and a
  32 px tall one 64 px. For the claw, go by the target's height.
  The hand on a centered Sprite2D is its front edge, a little above the
  middle:
    var r := sprite.get_rect()
    var hand := sprite.position + Vector2(r.size.x / 2 * (-1 if facing_left else 1), -r.size.y / 12)
  The claw goes on the middle of the target and faces whichever way the
  attacker faces.

Unity
  Import the PNG, Texture Type: Sprite, Sprite Mode: Multiple, Filter Mode:
  Point, Compression: None. Sprite Editor > Slice > Grid By Cell Size, using
  frame_width and frame_height from the JSON, with a custom pivot at the
  origin if you want one.

GameMaker
  Create Sprite > Import Strip Image, number of frames = frame_count, and
  set the sprite's origin to the JSON's origin. Or import the frames/ folder.
  Untick Interpolate colours between pixels in Game Options > Graphics
  or they'll look blurry.

Defold
  Make a Tile Source from the PNG with Tile Width and Tile Height set to the
  frame size, add an animation with Start Tile 1, End Tile = frame_count,
  Playback: Once Forward, and the fps from the JSON.

RPG Maker MV and MZ
  The rpg-maker folder has all 9 as ready animations: a sheet for
  img/animations (192 px cells, scaled up 3 times with hard pixels)
  and a database entry for each. Save and close your project, open
  rpg-maker/add-to-project.html in Chrome or Edge, and choose your
  project folder. It backs up your Animations.json, adds them after
  your last animation and lists their numbers. Then, in the Database,
  set a skill's Animation to one of them (Attack is skill 1). In
  Firefox or Safari the same page walks you through copying the
  sheets and swapping in a new Animations.json. MZ needs version
  1.4.0 or later; MV works as is.
  They play silent. Pixel Slashes & Impacts adds 14 sounds timed to
  each effect, five more effects and six colors of each.

License
  Use them in any game or project, commercial included, and edit them as you
  like. Don't sell or share the files themselves as assets. Credit is
  welcome, not required. See LICENSE.txt.

The full pack
  Pixel Slashes & Impacts: eight melee effects (these three plus a spin, a
  thrust, two crossed blades, a hit and a critical hit), six colors each,
  and grayscale copies for palette swaps.
  https://cs5475.itch.io/pixel-slashes-and-impacts

How they were made
  Drawn by code: Puff's engine (my pixel effect tool). Shapes and paths
  placed by math and seeded random numbers, then snapped to the palette.
  No generative AI made the pictures.
