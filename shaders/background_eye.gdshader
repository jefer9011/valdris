shader_type canvas_item;

uniform vec2  eye_center     = vec2(0.5, 0.5);
uniform float eye_radius     = 0.30;
uniform vec2  pupil_offset   = vec2(0.0, 0.0);
uniform float pupil_dilation = 0.30;
uniform float eye_alpha      = 0.80;

uniform vec4 sclera_color = vec4(0.91, 0.87, 0.75, 1.0);
uniform vec4 iris_color   = vec4(0.60, 0.38, 0.04, 1.0);
uniform vec4 vein_color   = vec4(0.62, 0.08, 0.06, 1.0);
uniform vec4 pupil_color  = vec4(0.02, 0.01, 0.01, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5);
}

// Venas procedurales: 8 líneas radiales que parten del borde del iris
float vein_noise(vec2 uv, float t) {
	float angle = atan(uv.y, uv.x);
	float r = length(uv);
	float v = 0.0;
	for (int i = 0; i < 8; i++) {
		float phase = float(i) * 0.785398 + t * 0.25;
		float w = 0.04 + hash(vec2(float(i), 0.5)) * 0.06;
		v += smoothstep(w, 0.0, abs(sin(angle * float(i + 1) - phase))) * (1.0 - r * 2.5);
	}
	return clamp(v, 0.0, 1.0);
}

void fragment() {
	// Corregir aspecto: el ojo debe ser circular, no elíptico
	vec2 uv = UV - eye_center;
	uv.x *= (1920.0 / 1080.0);

	float dist = length(uv);

	// Penumbra exterior (halo oscuro que sangra hacia el exterior)
	float halo = smoothstep(eye_radius * 1.6, eye_radius * 0.95, dist) * 0.38;

	// Esclera (globo ocular)
	float sclera = smoothstep(eye_radius, eye_radius * 0.975, dist);

	// Iris (anillo interior coloreado)
	float iris_r = eye_radius * 0.58;
	float iris   = sclera * (1.0 - smoothstep(iris_r * 0.95, iris_r, dist));

	// Venas: solo en la esclera, fuera del iris
	float vein_mask = sclera * (1.0 - iris) * smoothstep(iris_r, eye_radius * 0.85, dist);
	float veins     = vein_noise(uv, TIME) * vein_mask;

	// Pupila: offset controlado desde GDScript
	vec2  p_uv    = uv - pupil_offset;
	float pupil_r = iris_r * pupil_dilation;
	float pupil   = 1.0 - smoothstep(pupil_r * 0.88, pupil_r, length(p_uv));

	// Reflejo especular: punto brillante en la esquina superior del iris
	vec2  spec_uv  = uv - vec2(-iris_r * 0.30, -iris_r * 0.35);
	float specular = (1.0 - smoothstep(0.012, 0.022, length(spec_uv))) * iris;

	// Composición de capas (de atrás hacia adelante)
	vec4 color = vec4(0.0);
	color = mix(color, vec4(0.0, 0.0, 0.0, halo), halo);
	color = mix(color, sclera_color, sclera);
	color = mix(color, vein_color, veins * 0.55);
	color = mix(color, iris_color, iris);
	color = mix(color, pupil_color, pupil);
	color = mix(color, vec4(1.0), specular * 0.7);

	COLOR = vec4(color.rgb, color.a * eye_alpha);
}
