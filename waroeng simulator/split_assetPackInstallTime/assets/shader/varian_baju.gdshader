shader_type spatial;
render_mode cull_disabled;
// Varian warna pakaian NPC tanpa tekstur baru (data/varian_npc.json).
// Maksimal 3 bagian pakaian. Tiap bagian dipilih menurut TINGGI di badan (pecahan tinggi model) dan WARNA aslinya
// (rona, kejenuhan, kecerahan), lalu diwarnai ulang:
//   mode 0 = cat: warna baru x (kecerahan asli / kecerahan acuan), lipatan & bayangan tetap
//   mode 1 = ganti rona: rona baru, kejenuhan & kecerahan dikali (motif kotak-kotak atau bunga tetap)
uniform sampler2D tex_albedo : filter_linear_mipmap, repeat_enable;   // dibaca apa adanya (sRGB), dihitung seperti warna di layar
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_orm : hint_default_white, filter_linear_mipmap, repeat_enable;   // glTF: G = kekasaran, B = logam
uniform bool ada_normal = false;
uniform bool ada_orm = false;
uniform float tinggi_model = 1.7;
uniform int jumlah = 0;
uniform vec2 y_1; uniform vec4 pilih_1; uniform vec2 v_1; uniform vec3 warna_1; uniform vec3 atur_1; uniform int mode_1;
uniform vec2 y_2; uniform vec4 pilih_2; uniform vec2 v_2; uniform vec3 warna_2; uniform vec3 atur_2; uniform int mode_2;
uniform vec2 y_3; uniform vec4 pilih_3; uniform vec2 v_3; uniform vec3 warna_3; uniform vec3 atur_3; uniform int mode_3;
uniform vec3 kecuali_min = vec3(9.0);   // kotak yang tidak boleh diwarnai (misalnya wajah): x, y (pecahan tinggi), z
uniform vec3 kecuali_maks = vec3(9.0);
varying float tinggi;
varying vec3 lokal;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1.0e-10)), d / (q.x + 1.0e-10), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

// pilih = (rona tengah, lebar rona [>=0.5 = semua rona], kejenuhan min, kejenuhan maks); v = kecerahan min-maks
float topeng(vec3 hsv, float t, vec2 y, vec4 pilih, vec2 v) {
	float m = smoothstep(y.x - 0.012, y.x + 0.012, t) * (1.0 - smoothstep(y.y - 0.012, y.y + 0.012, t));
	if (pilih.y < 0.5) {
		float dh = abs(hsv.x - pilih.x);
		dh = min(dh, 1.0 - dh);
		m *= 1.0 - smoothstep(pilih.y * 0.8, pilih.y * 1.2, dh);
	}
	// batas bawah 0 / batas atas >= 1 = tanpa batas (kalau tidak, tepi lembutnya ikut memotong kain putih bersih)
	if (pilih.z > 0.001) { m *= smoothstep(pilih.z - 0.04, pilih.z + 0.04, hsv.y); }
	if (pilih.w < 0.999) { m *= 1.0 - smoothstep(pilih.w - 0.04, pilih.w + 0.04, hsv.y); }
	if (v.x > 0.001) { m *= smoothstep(v.x - 0.05, v.x + 0.05, hsv.z); }
	if (v.y < 0.999) { m *= 1.0 - smoothstep(v.y - 0.05, v.y + 0.05, hsv.z); }
	return m;
}

// atur mode 0 = (kecerahan acuan, kontras, -); mode 1 = (-, pengali kejenuhan, pengali kecerahan)
vec3 warnai(vec3 hsv, vec3 warna, vec3 atur, int mode) {
	if (mode == 0) {
		return clamp(warna * pow(hsv.z / max(atur.x, 0.05), 1.15 * atur.y), 0.0, 1.0);   // atur.y = kontras lipatan (kecil = kain lebih rata)
	}
	float h = rgb2hsv(warna).x;
	return hsv2rgb(vec3(h, clamp(hsv.y * atur.y, 0.0, 1.0), clamp(hsv.z * atur.z, 0.0, 1.0)));
}

// CUSTOM0 = letak titik di pose dasar (x, tinggi 0..1, z), diisi VarianBaju._mesh_bertanda. Dipakai
// supaya batas baju tidak bergeser saat tangan berayun atau kaki terangkat. Tanpa data itu (w = 0): letak sekarang.
void vertex() {
	if (CUSTOM0.w > 0.5) {
		tinggi = CUSTOM0.y;
		lokal = CUSTOM0.xyz;
	} else {
		tinggi = VERTEX.y / tinggi_model;
		lokal = vec3(VERTEX.x, tinggi, VERTEX.z);
	}
}

void fragment() {
	vec3 c = texture(tex_albedo, UV).rgb;
	vec3 hsv = rgb2hsv(c);
	vec3 di_dalam = step(kecuali_min, lokal) * step(lokal, kecuali_maks);
	int n = di_dalam.x * di_dalam.y * di_dalam.z > 0.5 ? 0 : jumlah;
	if (n >= 1) { c = mix(c, warnai(hsv, warna_1, atur_1, mode_1), topeng(hsv, tinggi, y_1, pilih_1, v_1)); }
	if (n >= 2) { c = mix(c, warnai(hsv, warna_2, atur_2, mode_2), topeng(hsv, tinggi, y_2, pilih_2, v_2)); }
	if (n >= 3) { c = mix(c, warnai(hsv, warna_3, atur_3, mode_3), topeng(hsv, tinggi, y_3, pilih_3, v_3)); }
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = c;   // renderer HP lemah: warna sudah sRGB, dipangkatkan lagi membuat kulit menghitam
#else
	ALBEDO = pow(c, vec3(2.2));   // sRGB -> linear
#endif
	if (ada_orm) {
		vec3 orm = texture(tex_orm, UV).rgb;
		ROUGHNESS = orm.g;
		METALLIC = orm.b;
	} else {
		ROUGHNESS = 0.85;
	}
	if (ada_normal) {
		NORMAL_MAP = texture(tex_normal, UV).rgb;
	}
}
