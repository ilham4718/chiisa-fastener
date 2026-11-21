# encoding: UTF-8
# Pembentuk mesh baut / mur / washer.
#
# Semua permukaan dibangun sebagai pita (band) antara dua ring, dengan
# konvensi winding yang sama:
#   - ring selalu berurutan sudut naik (CCW dilihat dari +Z)
#   - band_out : permukaan menghadap KELUAR (menjauhi sumbu Z)
#   - band_in  : permukaan menghadap KE DALAM (menuju sumbu Z)
#   - disc_up  : annulus menghadap +Z
#   - disc_down: annulus menghadap -Z
#   - cap_up / cap_down : tutup penuh (n-gon)
# Tidak ada operasi boolean, jadi tidak butuh SketchUp Pro.

module Chiisa
  module Fastener
    module Build
      PI  = Math::PI
      TAU = 2.0 * Math::PI

      class MeshBuilder
        attr_reader :verts, :polys

        def initialize
          @verts = []
          @polys = []
        end

        def add(x, y, z)
          @verts << [x, y, z]
          @verts.length - 1
        end

        # Ring datar pada ketinggian z. radii = array radius per titik.
        def ring(z, radii)
          n = radii.length
          idx = []
          i = 0
          while i < n
            a = TAU * i / n
            r = radii[i]
            idx << add(r * Math.cos(a), r * Math.sin(a), z)
            i += 1
          end
          idx
        end

        # Ring dari daftar [radius, z, sudut] supaya z bisa bervariasi.
        def ring3(list)
          list.map { |r, z, a| add(r * Math.cos(a), r * Math.sin(a), z) }
        end

        def band_out(a, b, closed = true)
          n = a.length
          m = closed ? n : n - 1
          k = 0
          while k < m
            k2 = (k + 1) % n
            @polys << [a[k], a[k2], b[k2], b[k]]
            k += 1
          end
        end

        def band_in(a, b, closed = true)
          n = a.length
          m = closed ? n : n - 1
          k = 0
          while k < m
            k2 = (k + 1) % n
            @polys << [a[k], b[k], b[k2], a[k2]]
            k += 1
          end
        end

        def disc_up(inner, outer, closed = true)
          n = inner.length
          m = closed ? n : n - 1
          k = 0
          while k < m
            k2 = (k + 1) % n
            @polys << [inner[k], outer[k], outer[k2], inner[k2]]
            k += 1
          end
        end

        def disc_down(inner, outer, closed = true)
          n = inner.length
          m = closed ? n : n - 1
          k = 0
          while k < m
            k2 = (k + 1) % n
            @polys << [inner[k], inner[k2], outer[k2], outer[k]]
            k += 1
          end
        end

        def cap_up(r)
          @polys << r.dup
        end

        def cap_down(r)
          @polys << r.reverse
        end

        def face_count
          @polys.length
        end

        def to_polygon_mesh(scale)
          pm = Geom::PolygonMesh.new(@verts.length, @polys.length)
          map = []
          @verts.each do |v|
            map << pm.add_point(Geom::Point3d.new(v[0] * scale, v[1] * scale, v[2] * scale))
          end
          @polys.each do |p|
            pm.add_polygon(*p.map { |i| map[i] })
          end
          pm
        end
      end

      module_function

      # Radius dinding segi enam pada sudut tertentu (apothem = s / 2).
      def hex_radius(angle, s)
        a = angle % (PI / 3.0)
        (s / 2.0) / Math.cos(a - PI / 6.0)
      end

      def hex_radii(n, s)
        Array.new(n) do |i|
          hex_radius(TAU * i / n, s)
        end
      end

      def circle_radii(n, r)
        Array.new(n, r)
      end

      def clamp(v, lo, hi)
        return lo if v < lo
        return hi if v > hi
        v
      end

      # ------------------------------------------------------------------
      # BAUT
      # ------------------------------------------------------------------
      def bolt(b, spec)
        d        = spec[:d]
        p        = spec[:p]
        length   = spec[:length]
        head     = spec[:head]
        seg      = spec[:seg]
        full     = spec[:full_thread]
        shift    = spec[:phase] || 0.0

        major = d / 2.0
        chamf = clamp(0.6 * p, 0.2, 0.15 * d)
        r_tip = major - chamf

        z_start = chamf + 0.5 * p
        z_end   = full ? length : Data.thread_length(d, length)
        z_end   = length - 0.8 * p if z_end > length - 0.8 * p
        z_end   = z_start + p if z_end < z_start + p
        z_end   = length if z_end > length

        ramp = 0.8 * p

        # ---- batang + ulir ------------------------------------------------
        ring_tip = b.ring(0.0, circle_radii(seg, r_tip))
        ring_ch  = b.ring(chamf, circle_radii(seg, major))
        b.band_out(ring_tip, ring_ch)
        b.cap_down(ring_tip)

        prev = ring_ch

        if z_start > chamf + 1e-6
          r = b.ring(z_start, circle_radii(seg, major))
          b.band_out(prev, r)
          prev = r
        end

        dz = p / ThreadMath.rows_per_pitch(seg)
        steps = ((z_end - z_start) / dz).round
        steps = 3 if steps < 3
        steps = 1400 if steps > 1400

        i = 1
        while i <= steps
          z = z_start + (z_end - z_start) * i / steps
          env = ThreadMath.envelope(z, z_start, z_end, ramp)
          radii = Array.new(seg) do |k|
            ang = TAU * k / seg
            ThreadMath.radius_external(z, ang + shift, d, p, env)
          end
          cur = b.ring(z, radii)
          b.band_out(prev, cur)
          prev = cur
          i += 1
        end

        if length > z_end + 1e-6
          r = b.ring(length, circle_radii(seg, major))
          b.band_out(prev, r)
          prev = r
        end
        shank_top = prev

        # ---- kepala -------------------------------------------------------
        if head == :socket
          socket_head(b, spec, shank_top, major, length, seg)
        else
          hex_head(b, spec, shank_top, major, length, seg)
        end
      end

      def hex_head(b, spec, shank_top, _major, length, seg)
        s, k = Data.head_hex(spec[:d])
        p = spec[:p]

        hex_lo = b.ring(length, hex_radii(seg, s))
        b.disc_down(shank_top, hex_lo)

        hc = clamp(0.06 * s, 0.2, 1.2 * p)
        hex_side = b.ring(length + k - hc, hex_radii(seg, s))
        b.band_out(hex_lo, hex_side)

        s2 = s - 2.0 * hc
        hex_top = b.ring(length + k, hex_radii(seg, s2))
        b.band_out(hex_side, hex_top)
        b.cap_up(hex_top)
      end

      def socket_head(b, spec, shank_top, major, length, seg)
        d = spec[:d]
        p = spec[:p]
        dk, k, ss, t = Data.socket_cap(d)

        ring_lo = b.ring(length, circle_radii(seg, dk / 2.0))
        b.disc_down(shank_top, ring_lo)

        cc = clamp(0.08 * dk, 0.2, 1.0 * p)
        ring_side = b.ring(length + k - cc, circle_radii(seg, dk / 2.0))
        b.band_out(ring_lo, ring_side)

        ring_top = b.ring(length + k, circle_radii(seg, dk / 2.0 - cc))
        b.band_out(ring_side, ring_top)

        # lubang hex (socket) tanpa boolean
        sock_top = b.ring(length + k, hex_radii(seg, ss))
        b.disc_up(sock_top, ring_top)

        sock_bot = b.ring(length + k - t, hex_radii(seg, ss))
        b.band_in(sock_bot, sock_top)
        b.cap_up(sock_bot)
      end

      # ------------------------------------------------------------------
      # MUR
      # ------------------------------------------------------------------
      def nut(b, spec)
        d    = spec[:d]
        p    = spec[:p]
        seg  = spec[:seg]
        shift = spec[:phase] || 0.0

        s, m = Data.nut_hex(d)
        zbore = (d - 1.082532 * p) / 2.0
        zc = clamp(0.30 * p, 0.2, 0.6 * m)
        r_ch = zbore + 0.55 * p

        hex_lo = b.ring(0.0, hex_radii(seg, s))
        hex_hi = b.ring(m, hex_radii(seg, s))
        b.band_out(hex_lo, hex_hi)

        cham_lo = b.ring(0.0, circle_radii(seg, r_ch))
        cham_hi = b.ring(m, circle_radii(seg, r_ch))
        b.disc_down(cham_lo, hex_lo)
        b.disc_up(cham_hi, hex_hi)

        # dinding ulir dalam
        dz = p / ThreadMath.rows_per_pitch(seg)
        steps = ((m - 2.0 * zc) / dz).round
        steps = 3 if steps < 3

        prev = cham_lo
        i = 0
        while i <= steps
          z = zc + (m - 2.0 * zc) * i / steps
          radii = Array.new(seg) do |k|
            ang = TAU * k / seg + shift
            ThreadMath.radius_internal(z, ang, d, p, 1.0)
          end
          cur = b.ring(z, radii)
          b.band_in(prev, cur)
          prev = cur
          i += 1
        end
        b.band_in(prev, cham_hi)
      end

      # ------------------------------------------------------------------
      # WASHER
      # ------------------------------------------------------------------
      def washer(b, spec)
        d1, d2, h = Data.washer(spec[:d])
        seg = spec[:seg]

        ri = d1 / 2.0
        ro = d2 / 2.0

        in_lo  = b.ring(0.0, circle_radii(seg, ri))
        in_hi  = b.ring(h, circle_radii(seg, ri))
        out_hi = b.ring(h, circle_radii(seg, ro))
        out_lo = b.ring(0.0, circle_radii(seg, ro))

        b.band_in(in_lo, in_hi)
        b.disc_up(in_hi, out_hi)
        b.band_out(out_lo, out_hi)
        b.disc_down(in_lo, out_lo)
      end

      def spring_washer(b, spec)
        d = spec[:d]
        b_dia, s, h = Data.spring(d)
        seg = spec[:seg]

        ri = b_dia / 2.0
        ro = ri + 1.72 * s
        gap = 12.0 * PI / 180.0
        total = TAU - gap
        rise = h - s
        rise = 0.1 * s if rise < 0.1 * s

        n = seg + 1
        list_in_lo = []
        list_in_hi = []
        list_out_hi = []
        list_out_lo = []

        i = 0
        while i < n
          a = total * i / (n - 1)
          z = rise * i / (n - 1)
          list_in_lo  << [ri, z, a]
          list_in_hi  << [ri, z + s, a]
          list_out_hi << [ro, z + s, a]
          list_out_lo << [ro, z, a]
          i += 1
        end

        in_lo  = b.ring3(list_in_lo)
        in_hi  = b.ring3(list_in_hi)
        out_hi = b.ring3(list_out_hi)
        out_lo = b.ring3(list_out_lo)

        b.band_in(in_lo, in_hi, false)
        b.disc_up(in_hi, out_hi, false)
        b.band_out(out_lo, out_hi, false)
        b.disc_down(in_lo, out_lo, false)

        # tutup kedua ujung potongan. Normal tutup awal = -arah putar,
        # tutup akhir = +arah putar, jadi urutannya dibalik.
        b.polys << [in_lo[0], out_lo[0], out_hi[0], in_hi[0]]
        b.polys << [in_lo[n - 1], out_lo[n - 1], out_hi[n - 1], in_hi[n - 1]].reverse
      end
    end
  end
end
