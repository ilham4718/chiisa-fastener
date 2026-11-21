# encoding: UTF-8
# Matematika profil ulir metris (ISO 68-1) + envelope (runout).
# File ini TIDAK memakai API SketchUp supaya bisa diuji terpisah.

module Chiisa
  module Fastener
    module ThreadMath
      PI  = Math::PI
      TAU = 2.0 * Math::PI

      # H = (akar 3 / 2) * P
      H_FACTOR = 0.8660254037844386

      # Kedalaman ulir dari diameter mayor ke diameter minor.
      #   1,226869 * P  -> baut (d3, root bulat)
      #   1,082532 * P  -> mur  (D1)
      EXT_DEPTH_FACTOR = 0.6134345
      INT_DEPTH_FACTOR = 0.5412660

      module_function

      def h(p)
        H_FACTOR * p
      end

      def pitch_diameter(d, p)
        d - 0.649519 * p
      end

      def minor_external(d, p)
        d - 1.226869 * p
      end

      def minor_internal(d, p)
        d - 1.082532 * p
      end

      # ------------------------------------------------------------------
      # Profil baut (external). phase dalam [0, p).
      #   0 .. p/16          : crest datar (diameter mayor)
      #   p/16 .. 0.41667p   : flank turun 30 derajat
      #   0.41667p .. 0.58333p : root datar
      #   0.58333p .. 0.9375p  : flank naik
      #   0.9375p .. p       : crest datar lagi (sisi lain)
      # ------------------------------------------------------------------
      def ext_depth(phase, p)
        c  = 0.0625 * p      # setengah lebar crest datar
        f  = 0.3541667 * p   # lebar aksial flank
        dm = EXT_DEPTH_FACTOR * p

        x = phase % p
        if x <= c
          0.0
        elsif x <= c + f
          dm * (x - c) / f
        elsif x <= p - c - f
          dm
        elsif x <= p - c
          dm * (p - c - x) / f
        else
          0.0
        end
      end

      # ------------------------------------------------------------------
      # Profil mur (internal). Kedalaman diukur keluar dari diameter minor
      # (bore D1). 0 .. p/8 crest datar (bore), root datar p/8 di D.
      # ------------------------------------------------------------------
      def int_depth(phase, p)
        c  = 0.125 * p
        f  = 0.3125 * p
        dm = INT_DEPTH_FACTOR * p

        x = phase % p
        if x <= c
          0.0
        elsif x <= c + f
          dm * (x - c) / f
        elsif x <= p - c - f
          dm
        elsif x <= p - c
          dm * (p - c - x) / f
        else
          0.0
        end
      end

      def phase_at(z, angle, p)
        v = z / p - angle / TAU
        v -= v.floor
        v * p
      end

      def radius_external(z, angle, d, p, env)
        (d / 2.0) - ext_depth(phase_at(z, angle, p), p) * env
      end

      # Mur digeser setengah pitch supaya alur mur pas menerima puncak baut,
      # ditambah kelonggaran 0,05 mm (radial) supaya tidak berhimpit persis.
      INT_CLEARANCE = 0.05

      def radius_internal(z, angle, d, p, env)
        (d - 1.082532 * p) / 2.0 + INT_CLEARANCE +
          int_depth(phase_at(z, angle, p) + 0.5 * p, p) * env
      end

      # Envelope 0..1 dengan ramp halus (smoothstep) di kedua ujung.
      def envelope(z, z1, z2, ramp)
        return 0.0 if z <= z1 || z >= z2

        a = ramp > 0.0 ? (z - z1) / ramp : 1.0
        b = ramp > 0.0 ? (z2 - z) / ramp : 1.0
        s = a < b ? a : b
        s = 1.0 if s > 1.0
        s = 0.0 if s < 0.0
        s * s * (3.0 - 2.0 * s)
      end

      # Jumlah ring per putaran ulir. Dipakai untuk resolusi aksial.
      def rows_per_pitch(seg)
        r = seg / 2
        r = 6 if r < 6
        r = 12 if r > 12
        r
      end
    end
  end
end
