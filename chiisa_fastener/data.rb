# encoding: UTF-8
# Tabel ukuran baut/mur/washer metris + rumus profil ulir ISO 68-1.
#
# STATUS DATA
#   - Rumus profil ulir (H, d2, d3, D1) : terverifikasi (ISO 68-1, dihitung
#     ulang dan dicek silang dengan nilai katalog M10: d3 = 8.160 mm).
#   - Tabel ukuran kepala/mur/washer    : perlu verifikasi sekali terhadap
#     ISO 4017 / ISO 4032 / ISO 4762 / ISO 7089 / DIN 127 cetak.
#     Nilai ditulis dari standar umum; kalau ada yang meleset, perbaiki di
#     tabel bawah ini saja, tidak menyentuh kode generator.

module Chiisa
  module Fastener
    module Data
      MM_TO_INCH = 1.0 / 25.4
      INCH_TO_MM = 25.4

      # Diameter nominal yang didukung (mm).
      SIZES = [3.0, 4.0, 5.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0, 20.0, 24.0]

      # Pitch kasar ISO 261: d => P (mm)
      COARSE_PITCH = {
        3.0  => 0.5,
        4.0  => 0.7,
        5.0  => 0.8,
        6.0  => 1.0,
        8.0  => 1.25,
        10.0 => 1.5,
        12.0 => 1.75,
        14.0 => 2.0,
        16.0 => 2.0,
        20.0 => 2.5,
        24.0 => 3.0
      }

      # Pitch halus yang umum: d => [P, ...]
      FINE_PITCH = {
        8.0  => [1.0, 0.75],
        10.0 => [1.25, 1.0, 0.75],
        12.0 => [1.5, 1.25, 1.0],
        14.0 => [1.5],
        16.0 => [1.5],
        20.0 => [2.0, 1.5],
        24.0 => [2.0, 1.5]
      }

      # Baut kepala segi enam ISO 4017: s (lebar antar bidang), k (tinggi kepala)
      HEX_BOLT = {
        3.0  => [5.5, 2.0],
        4.0  => [7.0, 2.8],
        5.0  => [8.0, 3.5],
        6.0  => [10.0, 4.0],
        8.0  => [13.0, 5.3],
        10.0 => [16.0, 6.4],
        12.0 => [18.0, 7.5],
        14.0 => [21.0, 8.8],
        16.0 => [24.0, 10.0],
        20.0 => [30.0, 12.5],
        24.0 => [36.0, 15.0]
      }

      # Mur segi enam ISO 4032: s (lebar antar bidang), m (tinggi mur)
      HEX_NUT = {
        3.0  => [5.5, 2.4],
        4.0  => [7.0, 3.2],
        5.0  => [8.0, 4.0],
        6.0  => [10.0, 5.0],
        8.0  => [13.0, 6.5],
        10.0 => [16.0, 8.0],
        12.0 => [18.0, 10.0],
        14.0 => [21.0, 11.0],
        16.0 => [24.0, 13.0],
        20.0 => [30.0, 16.0],
        24.0 => [36.0, 19.0]
      }

      # Baut kepala silinder ISO 4762: dk, k, s (hex socket), t (dalam socket)
      SOCKET_CAP = {
        3.0  => [5.5, 3.0, 2.5, 1.3],
        4.0  => [7.0, 4.0, 3.0, 2.0],
        5.0  => [8.5, 5.0, 4.0, 2.5],
        6.0  => [10.0, 6.0, 5.0, 3.0],
        8.0  => [13.0, 8.0, 6.0, 4.0],
        10.0 => [16.0, 10.0, 8.0, 5.0],
        12.0 => [18.0, 12.0, 10.0, 6.0],
        14.0 => [21.0, 14.0, 12.0, 7.0],
        16.0 => [24.0, 16.0, 14.0, 8.0],
        20.0 => [30.0, 20.0, 17.0, 10.0],
        24.0 => [36.0, 24.0, 19.0, 12.0]
      }

      # Washer datar ISO 7089: d1 (dalam), d2 (luar), h (tebal)
      WASHER = {
        3.0  => [3.2, 7.0, 0.5],
        4.0  => [4.3, 9.0, 0.8],
        5.0  => [5.3, 10.0, 1.0],
        6.0  => [6.4, 12.0, 1.6],
        8.0  => [8.4, 16.0, 1.6],
        10.0 => [10.5, 20.0, 2.0],
        12.0 => [13.0, 24.0, 2.5],
        14.0 => [15.0, 28.0, 2.5],
        16.0 => [17.0, 30.0, 3.0],
        20.0 => [21.0, 37.0, 3.0],
        24.0 => [25.0, 44.0, 4.0]
      }

      # Ring pegas DIN 127: b (diameter dalam), s (tebal), h (tinggi bebas)
      SPRING = {
        3.0  => [3.1, 0.8, 1.6],
        4.0  => [4.1, 1.0, 2.1],
        5.0  => [5.1, 1.3, 2.75],
        6.0  => [6.1, 1.6, 3.2],
        8.0  => [8.1, 2.0, 4.0],
        10.0 => [10.2, 2.2, 4.5],
        12.0 => [12.2, 2.5, 5.0],
        14.0 => [14.2, 3.0, 5.5],
        16.0 => [16.2, 3.5, 6.5],
        20.0 => [20.2, 4.0, 7.5],
        24.0 => [24.5, 5.0, 9.0]
      }

      module_function

      def label(d)
        'M' + format_size(d)
      end

      def format_size(d)
        if (d - d.round).abs < 0.001
          d.round.to_s
        else
          s = format('%.1f', d)
          s.sub(/0$/, '')
        end
      end

      def pitch(d, fine = nil)
        if fine.nil?
          COARSE_PITCH[d]
        else
          fine
        end
      end

      def supported?(d)
        COARSE_PITCH.key?(d)
      end

      # Panjang ulir standar (pendekatan praktis b = 2d + 6 untuk L <= 125,
      # b = 2d + 12 untuk L yang lebih panjang). BUKAN tabel ISO 4017.
      def thread_length(d, length)
        base = length <= 125.0 ? 2.0 * d + 6.0 : 2.0 * d + 12.0
        base > length ? length : base
      end

      def head_hex(d)
        HEX_BOLT[d]
      end

      def nut_hex(d)
        HEX_NUT[d]
      end

      def socket_cap(d)
        SOCKET_CAP[d]
      end

      def washer(d)
        WASHER[d]
      end

      def spring(d)
        SPRING[d]
      end
    end
  end
end
