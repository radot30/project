shader_type canvas_item;
// 15 Nov 2026 (permintaan user): nama warung "Warga Peduli" (dukungan Rp100 rb) di papan peringkat berwarna PLATINUM
// bergradasi terang dengan kilau yang lewat pelan. Hanya badan huruf (warna terang) yang diwarnai; garis tepi gelap tetap.
uniform vec4 perak : source_color = vec4(0.68, 0.84, 1.0, 1.0);
uniform vec4 lembayung : source_color = vec4(1.0, 0.86, 1.0, 1.0);
uniform float lebar = 260.0;
varying vec2 pos;

void vertex() {
	pos = VERTEX;
}

void fragment() {
	vec4 c = COLOR;
	if ((c.r + c.g + c.b) / 3.0 > 0.6) {
		float t = clamp(pos.x / lebar, 0.0, 1.0);
		vec3 g = mix(perak.rgb, lembayung.rgb, t);
		g = mix(g, vec3(1.0), 0.12 + 0.12 * sin(pos.x * 0.09));   // pantulan logam bergelombang
		float kilau = smoothstep(0.82, 1.0, sin(pos.x * 0.035 - TIME * 2.0));
		g = mix(g, vec3(1.0), kilau * 0.85);
		c.rgb = g;
	}
	COLOR = c;
}
