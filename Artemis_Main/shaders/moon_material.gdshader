shader_type spatial;

uniform sampler2D moon_texture : source_color;
uniform sampler2D displacement_map : hint_default_black;
uniform float displacement_strength : hint_range(0.0, 0.5) = 0.05;

// We use vertex displacement for the craters/terrain
void vertex() {
    float height = texture(displacement_map, UV).r;
    VERTEX += NORMAL * height * displacement_strength;
}

void fragment() {
    vec3 color = texture(moon_texture, UV).rgb;
    ALBEDO = color;
    ROUGHNESS = 0.95;
    METALLIC = 0.0;
}