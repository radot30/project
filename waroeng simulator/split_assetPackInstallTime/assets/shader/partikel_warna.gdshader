shader_type canvas_item;
// 21 Nov 2026: warna partikel (hujan, percikan, asap knalpot) dari uniform, BUKAN dari data warna per butir partikel.
// Di Google Play Games PC data warna per butir CPUParticles2D terbaca acak (hujan & asap jadi hijau/kuning/biru neon,
// laporan form Bantuan baris 319). Hanya dipasang di Google Play Games PC (GameState.google_play_pc).
uniform vec4 warna : source_color = vec4(1.0);

void fragment() {
	COLOR = texture(TEXTURE, UV) * warna;
}
