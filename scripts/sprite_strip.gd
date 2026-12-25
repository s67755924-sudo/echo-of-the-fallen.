extends RefCounted
## Builds animations from horizontal sprite strips (all frames the same width).

static func add(frames: SpriteFrames, anim: StringName, texture: Texture2D, count: int, fps: float, loop := true) -> void:
	if not frames.has_animation(anim):
		frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, loop)
	var width: float = float(texture.get_width()) / float(count)
	for i in range(count):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(i * width, 0.0, width, texture.get_height())
		frames.add_frame(anim, atlas)

static func sprite(texture: Texture2D, count: int, fps: float) -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	add(frames, &"default", texture, count, fps)
	var node := AnimatedSprite2D.new()
	node.sprite_frames = frames
	node.play(&"default")
	return node
