shader_type canvas_item;

// Tiles a texture across a sprite quad in WORLD-ALIGNED phase.
//
// Why not Sprite2D region + texture_repeat: repeating through a region blends
// at every region boundary, which shows up as a faint grid line across a large
// floor. Tiling in UV space here wraps cleanly instead.
//
// The phase is explicit, which is what makes the path crossing seamless: the
// vertical path band and the horizontal path band are separate sprites that
// overlap where they cross. Because both compute their sample position from the
// same world origin (see uv_offset), they sample identical texels in the overlap
// and the crossing shows no seam at all.
//
// tile_count = quad size / texture size, so one texture tile covers the same
// number of world pixels on every sprite. uv_offset = -quad_origin / texture
// size, which anchors the pattern to the scene rather than to each sprite.

uniform vec2 tile_count = vec2(1.0, 1.0);
uniform vec2 uv_offset = vec2(0.0, 0.0);

void fragment() {
	COLOR = texture(TEXTURE, UV * tile_count + uv_offset) * COLOR;
}
