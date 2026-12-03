shader_type spatial;

// Satu model payung (payung_merah.glb) diwarnai ulang: bagian kain merah di tekstur diganti warna lain,
// bayangan & lipatan kain tetap dari tekstur aslinya. Tangkai & gagang (hitam) tidak berubah.
// 21 Nov 2026: mode "pelangi" (tidak dipakai sejak 28 Okt) DIBUANG: memakai array konstanta dengan indeks dinamis, pola
// yang dikenal membuat penyusun shader driver PowerVR (MediaTek mt6855) crash. Kode shader dibuat sesederhana mungkin.

uniform sampler2D tekstur : source_color, filter_linear_mipmap;
uniform vec3 warna : source_color = vec3(0.85, 0.08, 0.06);

void fragment() {
	vec4 c = texture(tekstur, UV);
	// Seberapa "kain merah" piksel ini (tangkai hitam / logam abu-abu = 0).
	float kain = smoothstep(0.08, 0.25, c.r - max(c.g, c.b));
	// Terang-gelap kain dari kanal merah tekstur asli (merah kain rata-rata ~0,8).
	float terang = clamp(c.r / 0.8, 0.0, 1.3);
	ALBEDO = mix(c.rgb, warna * terang, kain);
	ROUGHNESS = 0.65;
	SPECULAR = 0.3;
}
