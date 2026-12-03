shader_type canvas_item;

// Isi rak warung mengikuti stok. TEXTURE = assets/latar/rak_isi.png (barang dari latar versi penuh).
// urutan = assets/latar/rak_urutan.png: kapan tiap bagian barang muncul (0 = paling dulu, papan bawah).
// isi = 0..1, bagian rak yang terisi (diatur dari warung.gd sesuai jumlah stok).
uniform sampler2D urutan : filter_nearest;
uniform float isi = 1.0;

void fragment() {
	vec4 warna = texture(TEXTURE, UV);
	float u = texture(urutan, UV).r;
	if (warna.a < 0.5 || u > isi) {
		discard;
	}
	COLOR = vec4(warna.rgb, 1.0);
}
