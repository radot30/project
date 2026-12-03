shader_type canvas_item;

// Blur ringan (rata-rata 5x5 titik) untuk sprite yang terletak di latar yang kabur,
// misalnya kendaraan di jalan raya area sawah. jari = jarak antar titik (piksel tekstur).
uniform float jari = 2.5;

varying vec4 warna_node;

void vertex() {
	warna_node = COLOR;   // modulate (termasuk transparansi saat memudar)
}

void fragment() {
	vec4 jumlah = vec4(0.0);
	vec2 langkah = TEXTURE_PIXEL_SIZE * jari;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			jumlah += texture(TEXTURE, UV + vec2(float(x), float(y)) * langkah);
		}
	}
	COLOR = jumlah / 25.0 * warna_node;
}
