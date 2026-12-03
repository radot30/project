shader_type canvas_item;
// 8 Nov 2026 (gaya "C"): warna warga sedikit kurang mencolok & kontras lebih rendah supaya menyatu dengan latar.
// Pengganti Environment adjustment di viewport 3D tiap karakter, yang membocorkan memori di driver GPU Mali
// (HP POCO crash kehabisan memori dalam ~1 menit). Rumus sama dengan penyesuaian bawaan Godot.
// Hanya mengubah COLOR yang sudah jadi (tidak mengambil tekstur lagi), supaya kecerahan tidak berubah.
uniform float saturasi = 0.82;
uniform float kontras = 0.9;
uniform float kecerahan = 1.03;

void fragment() {
	vec3 c = COLOR.rgb * kecerahan;
	c = mix(vec3(0.5), c, kontras);
	c = mix(vec3(dot(c, vec3(0.33333))), c, saturasi);
	COLOR.rgb = clamp(c, 0.0, 1.0);
}
