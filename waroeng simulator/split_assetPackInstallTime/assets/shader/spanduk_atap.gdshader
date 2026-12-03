shader_type canvas_item;

// Spanduk pendukung yang rebah di genteng (5 Nov 2026). Lekuk dan bayangan genteng di gambar latar ikut "tercetak"
// di kain: kecerahan kain dikalikan perbandingan terang latar di titik itu dengan rata-rata sekitarnya, jadi
// cekungan genteng tampak lebih gelap dan punggung genteng lebih terang, seolah kain benar-benar menempel.
// Simpul digambar dalam koordinat dunia (= piksel gambar latar), jadi posisi latar = VERTEX / ukuran_latar.

uniform sampler2D latar : filter_linear;
uniform vec2 ukuran_latar = vec2(1536.0, 1024.0);
uniform float kekuatan = 0.4;      // 0 = kain rata, 1 = lekuk genteng penuh
uniform float jari_rata = 14.0;    // jari-jari (piksel latar) untuk rata-rata terang sekitar

varying vec2 pos_latar;

void vertex() {
	pos_latar = VERTEX;
}

float terang(vec2 p) {
	return dot(texture(latar, p / ukuran_latar).rgb, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec4 kain = texture(TEXTURE, UV) * COLOR;
	float sini = terang(pos_latar);
	float rata = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		rata += terang(pos_latar + vec2(cos(a), sin(a)) * jari_rata);
	}
	rata = rata / 8.0;
	float relatif = clamp(sini / max(rata, 0.02), 0.8, 1.12);
	COLOR = vec4(kain.rgb * mix(1.0, relatif, kekuatan), kain.a);
}
