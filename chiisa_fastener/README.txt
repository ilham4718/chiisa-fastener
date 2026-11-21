Chiisa Fastener v0.1.0
======================
Generator baut, mur, dan washer metris dengan ULIR 3D NYATA (bukan tekstur,
bukan garis kosmetik).

Dibuat mengikuti gaya Chiisa Concentric: satu folder sumber, satu ekstensi,
menu di Extensions, dan self-test bawaan.


CARA PAKAI
----------
1. SketchUp > Extensions > Chiisa Fastener > Buat Baut / Mur / Washer.
2. Pilih jenis (baut hex, socket cap, mur, washer, ring pegas).
3. Pilih ukuran M3..M24 dan pitch (kasar / halus).
4. Isi panjang (mm) untuk baut, pilih tingkat kehalusan ulir.
5. Klik Generate, lalu klik sekali di model untuk menaruh komponen.

Perintah cepat: Extensions > Chiisa Fastener > Cepat: M8x30 ISO 4017.


SUMBU DAN SATUAN
----------------
- Satuan dialog: mm (dikonversi ke inci internal SketchUp).
- Sumbu baut = +Z. Titik asal komponen ada di UJUNG baut.
- Kepala baut ada di sisi +Z sejauh panjang batang.
- Komponen dinamai menurut standar, contoh "M8x30 ISO4017". Baut dengan
  nama sama otomatis memakai satu definisi, jadi file tidak membengkak.


JENIS YANG DIDUKUNG
-------------------
  bolt_hex     Baut kepala segi enam    ISO 4017
  bolt_socket  Baut kepala silinder     ISO 4762 (lubang hex tanpa boolean)
  nut          Mur segi enam            ISO 4032
  washer       Washer datar             ISO 7089
  spring       Ring pegas (belah)       DIN 127


CARA GEOMETRI DIBENTUK (ringkas)
--------------------------------
Ulir dibentuk dari permukaan helix:

    phase = (z / P) - (sudut / 2*pi)
    r     = d/2 - kedalaman_profil(phase)

Profilnya profil dasar ISO 68-1: sudut 60 derajat, H = 0,866025 * P,
crest datar H/8, root datar H/4. Semua permukaan dibangun sebagai pita
(band) antar ring, jadi hasilnya satu mesh watertight TANPA operasi boolean.
Artinya plugin ini jalan di SketchUp Make/Shop juga, tidak butuh Pro.

Mur memakai profil internal (D1) yang digeser setengah pitch supaya alurnya
pas menerima puncak baut, ditambah kelonggaran 0,05 mm radial.


STATUS DATA (penting)
---------------------
TERVERIFIKASI
  - Rumus profil ulir (H, d2, d3, D1) - dihitung ulang, cocok dengan nilai
    katalog (M10: d3 = 8,160 mm).
  - Topologi mesh: setiap sisi dipakai tepat 2 kali, orientasi konsisten,
    volume positif. Diuji untuk semua ukuran M3..M24.
  - Baut M8 tidak menembus mur M8 (kelonggaran minimum 0,0500 mm).

PERLU VERIFIKASI
  - Tabel ukuran kepala, mur, washer, ring pegas (ISO 4017 / 4032 / 4762 /
    7089 / DIN 127). Nilai ditulis dari standar umum. Kalau ada yang meleset,
    perbaiki di chiisa_fastener/data.rb saja.
  - Panjang ulir default memakai pendekatan praktis b = 2d + 6 (L <= 125),
    bukan tabel ISO 4017.


BATAS
-----
- Ulir adalah aproksimasi visual dengan segmen terbatas (12/18/24/36 per
  putaran). Bukan model manufaktur; jangan dipakai untuk inspeksi ulir.
- Belum ada toleransi kelas 6g/6H, hanya kelonggaran tetap 0,05 mm.
- Belum ada mur/ring pegas dengan kelas presisi, belum ada baut L, stud, dsb.
- Beban geometri: M8x30 sekitar 2.800 face. Baut panjang (M24x200) bisa
  > 20.000 face; pakai LOD 12 kalau terasa berat.


SELF TEST
---------
Extensions > Chiisa Fastener > Self Test
Membangun 5 komponen contoh, memeriksa jumlah face, tinggi, dan volume,
lalu membatalkan operasi sehingga model tetap bersih.


FILE
----
chiisa_fastener.rb            loader + registrasi ekstensi
chiisa_fastener/main.rb       menu, command, generate, self test
chiisa_fastener/data.rb       tabel ukuran + pitch
chiisa_fastener/thread_geom.rb matematika profil ulir (tanpa API SketchUp)
chiisa_fastener/builder.rb    pembentuk mesh baut/mur/washer
chiisa_fastener/ui.rb         dialog HTML
chiisa_fastener/icons/        ikon toolbar


RIWAYAT
-------
0.1.0  2026-11-20  versi pertama: baut hex, socket cap, mur, washer,
                   ring pegas; ulir helix 3D; tanpa boolean.
