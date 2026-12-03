shader_type canvas_item;
// 8 Nov 2026 (gaya "C" pilihan user): garis tepi cokelat tipis di sekeliling NPC 3D, seperti ilustrasi.
// Dipakai sprite TERPISAH di belakang gambar karakter (pelanggan.gd, _garis_tepi), BUKAN di gambar karakternya:
// shader buatan sendiri pada gambar viewport 3D melewati konversi warna bawaan Godot sehingga karakter jadi gelap.
// Di sini hanya piksel kosong yang dekat tubuh yang diwarnai; selebihnya transparan.
uniform float garis = 3.0;   // tebal garis dalam piksel tekstur (dikali skala viewport 3D di pelanggan.gd)
uniform vec4 warna_garis : source_color = vec4(0.3, 0.19, 0.12, 0.55);

// COLOR di fragment() sudah dikali warna tekstur (alfa 0 di piksel kosong), jadi transparansi sprite (memudar)
// diambil dari vertex() lewat varying.
varying float alfa_sprite;

void vertex() {
	alfa_sprite = COLOR.a;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * garis;
	float m = texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
	m = max(m, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
	m = max(m, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
	m = max(m, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
	m = max(m, texture(TEXTURE, UV + px * 0.7).a);
	m = max(m, texture(TEXTURE, UV - px * 0.7).a);
	m = max(m, texture(TEXTURE, UV + vec2(px.x, -px.y) * 0.7).a);
	m = max(m, texture(TEXTURE, UV + vec2(-px.x, px.y) * 0.7).a);
	COLOR = vec4(warna_garis.rgb, warna_garis.a * step(0.5, m) * alfa_sprite);
}
