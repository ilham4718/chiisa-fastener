# Chiisa Fastener

Generator **baut, mur, dan washer metris** untuk SketchUp, dengan **ulir helix
3D nyata** - bukan tekstur, bukan peta normal.

| Komponen | Standar |
| --- | --- |
| Baut kepala hex | ISO 4017 |
| Socket cap screw | ISO 4762 |
| Mur hex | ISO 4032 |
| Washer | ISO 7089 |
| Ring pegas | DIN 127 |

Ukuran **M3 - M24**. LOD ulir 12 / 18 / 24 / 36 segmen (default 18, harus
kelipatan 6).

## Pendekatan geometri

- Ulir dibangun dari **pita ring 3D** lalu dijahit dengan
  `Geom::PolygonMesh#add_faces_from_mesh`.
- **Tanpa boolean** - jadi tetap jalan di SketchUp versi non-Pro (Solid Tools
  tidak dibutuhkan).
- Profil ulir mengikuti rumus **ISO 68-1** (sudut 60 derajat, H = 0.866 * pitch,
  tinggi ulir 5/8 H).

## Status verifikasi

- Rumus profil ulir ISO 68-1: **terverifikasi**.
- Tabel dimensi kepala / mur / washer: **perlu verifikasi** terhadap tabel
  standar resmi sebelum dipakai untuk gambar kerja.

## Instalasi

1. Tutup SketchUp.
2. **Extension Manager > Install Extension** -> `dist/chiisa_fastener_v0.1.0.rbz`, atau
3. Salin `chiisa_fastener.rb` + folder `chiisa_fastener/` ke folder Plugins.

## Struktur

```
chiisa_fastener.rb         # loader extension
chiisa_fastener/
  main.rb                  # command + menu
  ui.rb                    # dialog pilihan jenis/ukuran/LOD
  data.rb                  # tabel ukuran standar
  builder.rb               # pembentuk badan, kepala, mur, washer
  thread_geom.rb           # helix ulir (PolygonMesh, tanpa boolean)
  icons/
dist/chiisa_fastener_v0.1.0.rbz
```

## Lisensi

MIT, lihat [LICENSE](LICENSE). Bebas dipakai, diubah, dan dibagikan asal atribusi dipertahankan.

Plugin ini tidak resmi dan tidak berafiliasi dengan Trimble Inc. atau SketchUp. Merek dan data katalog yang disebut adalah milik pemiliknya masing-masing.
