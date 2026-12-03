shader_type canvas_item;

// Shader rak: menampilkan potongan latar KOSONG di slot barang yang stoknya habis,
// dengan tepi yang memudar halus (bukan potongan tajam).
// TEXTURE  = latar rak kosong (yang warnanya sudah disamakan).
// peta     = assets/latar/peta_rak.png, dibuat oleh alat/buat_peta_rak.gd.

uniform sampler2D peta : filter_nearest;
// Batas isi tiap barang, dalam satuan slot (indeks = nomor barang di peta).
// Slot dengan urutan lebih besar dari angka ini tampil kosong.
uniform float isi[16];
// 0 = rak di belakang penjaga, 1 = barang di depan meja.
uniform float lapisan = 0.0;
// Lebar pergantian penuh -> kosong, dalam satuan slot.
const float LEMBUT = 0.15;

void fragment() {
	vec4 p = texture(peta, UV);
	float kode = floor(p.r * 255.0 + 0.5);
	float di_depan = step(128.0, kode);
	int nomor = int(kode - di_depan * 128.0);
	float urutan = (floor(p.g * 255.0 + 0.5) * 256.0 + floor(p.b * 255.0 + 0.5)) / 65535.0 * 16.0;
	float batas = isi[clamp(nomor, 0, 15)];
	float kosong = smoothstep(batas - LEMBUT, batas + LEMBUT, urutan);
	float cocok_lapisan = 1.0 - abs(di_depan - lapisan);
	float ada_barang = step(0.5, float(nomor));
	COLOR = vec4(texture(TEXTURE, UV).rgb, p.a * kosong * cocok_lapisan * ada_barang);
}
