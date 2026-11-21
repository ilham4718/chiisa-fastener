# encoding: UTF-8
# Chiisa Fastener - generator baut, mur, dan washer metris dengan ulir 3D nyata.
# Entry point: menu Extensions > Chiisa Fastener.

require 'sketchup.rb'

require File.join(__dir__, 'data.rb')
require File.join(__dir__, 'thread_geom.rb')
require File.join(__dir__, 'builder.rb')
require File.join(__dir__, 'ui.rb')

module Chiisa
  module Fastener
    PLUGIN_NAME = 'Chiisa Fastener'
    VERSION     = '0.1.0'
    DEFAULT_SEG = 18

    KINDS = {
      'bolt_hex'    => 'Baut hex ISO 4017',
      'bolt_socket' => 'Baut socket cap ISO 4762',
      'nut'         => 'Mur hex ISO 4032',
      'washer'      => 'Washer datar ISO 7089',
      'spring'      => 'Ring pegas DIN 127'
    }

    # Simpan pengaturan terakhir per model.
    def self.store_settings(hash)
      model = Sketchup.active_model
      return if model.nil?
      begin
        model.set_attribute('chiisa_fastener', 'last', hash)
      rescue StandardError
        nil
      end
    end

    def self.last_settings
      model = Sketchup.active_model
      return {} if model.nil?
      begin
        model.get_attribute('chiisa_fastener', 'last', {})
      rescue StandardError
        {}
      end
    end

    def self.fmt_mm(v)
      s = format('%.2f', v)
      s = s.sub(/0+$/, '').sub(/\.$/, '')
      s
    end

    def self.dim_string(v)
      fmt_mm(v * 25.4) + ' mm'
    end

    # ------------------------------------------------------------------
    # Nama komponen: dipakai ulang supaya model tidak membengkak.
    # ------------------------------------------------------------------
    def self.definition_name(kind, d, p, length, seg, phase)
      case kind
      when 'bolt_hex'
        base = Data.label(d) + 'x' + fmt_mm(length) + ' ISO4017'
      when 'bolt_socket'
        base = Data.label(d) + 'x' + fmt_mm(length) + ' ISO4762'
      when 'nut'
        base = Data.label(d) + ' ISO4032'
      when 'washer'
        base = 'W' + Data.label(d) + ' ISO7089'
      else
        base = 'SW' + Data.label(d) + ' DIN127'
      end

      if p && (Data.pitch(d).nil? || (p - Data.pitch(d)).abs > 1e-6)
        base += ' P' + fmt_mm(p)
      end
      base += ' s' + seg.to_s if seg != DEFAULT_SEG
      base += ' a' + fmt_mm(phase) if phase && phase.abs > 1e-6
      base
    end

    # ------------------------------------------------------------------
    # Bangun definisi komponen (di-cache per nama).
    # ------------------------------------------------------------------
    def self.build_definition(model, kind, d, p, length, seg, opts)
      phase = (opts[:phase] || 0.0).to_f
      name = definition_name(kind, d, p, length, seg, phase)
      name += opts[:name_suffix].to_s if opts[:name_suffix]

      existing = model.definitions[name]
      return existing if existing

      defn = model.definitions.add(name)
      entities = defn.entities

      b = Build::MeshBuilder.new
      spec = {
        :d => d,
        :p => p,
        :length => length,
        :seg => seg,
        :head => kind == 'bolt_socket' ? :socket : :hex,
        :full_thread => opts[:full_thread] ? true : false,
        :phase => phase * Math::PI / 180.0
      }

      case kind
      when 'bolt_hex', 'bolt_socket'
        Build.bolt(b, spec)
      when 'nut'
        Build.nut(b, spec)
      when 'washer'
        Build.washer(b, spec)
      when 'spring'
        Build.spring_washer(b, spec)
      else
        raise ArgumentError, 'jenis tidak dikenal: ' + kind.to_s
      end

      mesh = b.to_polygon_mesh(Data::MM_TO_INCH)
      flags = 0
      if defined?(Geom::PolygonMesh::AUTO_SOFTEN)
        flags |= Geom::PolygonMesh::AUTO_SOFTEN
        flags |= Geom::PolygonMesh::SMOOTH_SOFT_EDGES
      end
      entities.add_faces_from_mesh(mesh, flags)

      defn
    end

    # ------------------------------------------------------------------
    # Generate definisi lalu aktifkan tool penempatan.
    # ------------------------------------------------------------------
    def self.generate(kind, d, p, length, seg, opts, place = true)
      model = Sketchup.active_model
      return nil if model.nil?

      defn = nil
      model.start_operation('Chiisa: buat ' + KINDS[kind].to_s, true)
      begin
        defn = build_definition(model, kind, d, p, length, seg, opts)
        model.commit_operation
      rescue StandardError => e
        model.abort_operation rescue nil
        UI.messagebox('Gagal membuat komponen: ' + e.message)
        return nil
      end

      store_settings(
        'kind' => kind, 'd' => d, 'p' => p, 'length' => length,
        'seg' => seg, 'full' => opts[:full_thread] ? 1 : 0,
        'phase' => opts[:phase] || 0
      )

      if place
        Sketchup.active_model.select_tool(PlaceTool.new(defn, 1))
      end
      defn
    end

    # Tool penempatan sederhana: klik untuk menaruh, Esc untuk batal.
    class PlaceTool
      def initialize(defn, count)
        @defn = defn
        @count = count
        @ip = Sketchup::InputPoint.new
      end

      def activate
        Sketchup.status_text = 'Chiisa Fastener: klik di model untuk menaruh komponen (Esc = batal).'
      end

      def deactivate(view)
        view.invalidate
      end

      def onMouseMove(_flags, x, y, view)
        @ip.pick(view, x, y)
        view.invalidate
      end

      def onLButtonUp(_flags, x, y, view)
        @ip.pick(view, x, y)
        model = view.model
        model.start_operation('Chiisa: tempatkan komponen', true)
        tr = Geom::Transformation.new(@ip.position)
        model.active_entities.add_instance(@defn, tr)
        model.commit_operation
        @count -= 1
        if @count <= 0
          view.model.select_tool(nil)
        end
      end

      def onCancel(_reason, view)
        view.model.select_tool(nil)
      end

      def draw(view)
        @ip.draw(view) if @ip.valid?
      end
    end

    # ------------------------------------------------------------------
    # Uji mandiri: bangun, periksa, lalu hapus.
    # ------------------------------------------------------------------
    def self.self_test
      model = Sketchup.active_model
      return if model.nil?

      lines = []
      ok_all = true

      checks = [
        ['bolt_hex', 8.0, 1.25, 30.0, 18, { :name_suffix => '#self-test' }],
        ['bolt_socket', 10.0, 1.5, 40.0, 18, { :name_suffix => '#self-test' }],
        ['nut', 8.0, 1.25, 0.0, 18, { :name_suffix => '#self-test' }],
        ['washer', 8.0, 1.25, 0.0, 18, { :name_suffix => '#self-test' }],
        ['spring', 8.0, 1.25, 0.0, 18, { :name_suffix => '#self-test' }]
      ]

      model.start_operation('Chiisa Fastener self-test', true)
      checks.each do |kind, d, p, len, seg, opts|
        begin
          defn = build_definition(model, kind, d, p, len, seg, opts)
          ents = defn.entities
          faces = ents.grep(Sketchup::Face)
          bb = defn.bounds
          h_mm = bb.height * 25.4
          ok = true
          note = []

          if faces.empty?
            ok = false
            note << 'tanpa face'
          end

          if kind == 'bolt_hex'
            s, k = Data.head_hex(d)
            expect = len + k
            if (h_mm - expect).abs > 0.05 * expect
              ok = false
              note << format('tinggi %.2f mm, harusnya %.2f', h_mm, expect)
            end
          end

          lines << format('%-12s %-22s face=%-5d tinggi=%.2f mm %s',
                          kind, defn.name, faces.length, h_mm,
                          ok ? 'OK' : 'GAGAL')
          lines.concat(note.map { |n| '   -> ' + n })
          ok_all = false unless ok

          defn.entities.clear
          model.definitions.remove(defn)
        rescue StandardError => e
          ok_all = false
          lines << kind + ': ERROR ' + e.message
        end
      end
      model.abort_operation

      lines << ''
      lines << (ok_all ? 'SEMUA OK' : 'ADA YANG GAGAL')
      lines << 'versi ' + VERSION
      UI.messagebox(lines.join("\n"))
    end

    # ------------------------------------------------------------------
    # Menu + toolbar.
    # ------------------------------------------------------------------
    unless file_loaded?(__FILE__)
      cmd = UI::Command.new('Baut / Mur / Washer') { Fastener.show_dialog }
      cmd.tooltip = 'Chiisa Fastener: buat baut, mur, atau washer dengan ulir 3D'
      cmd.status_bar_text = 'Generator baut, mur, dan washer metris dengan ulir nyata.'
      cmd.menu_text = 'Buat Baut / Mur / Washer'

      quick = UI::Command.new('Cepat: M8x30 ISO 4017') do
        Fastener.generate('bolt_hex', 8.0, 1.25, 30.0, DEFAULT_SEG, {})
      end
      quick.status_bar_text = 'Langsung buat baut M8x30 dengan ulir penuh.'

      test = UI::Command.new('Self Test') { Fastener.self_test }
      test.status_bar_text = 'Uji generator tanpa menyisakan geometri di model.'

      help = UI::Command.new('Bantuan') { Fastener.show_help }
      help.status_bar_text = 'Cara pakai Chiisa Fastener.'

      icons = File.join(PLUGIN_ROOT, 'chiisa_fastener', 'icons')
      small = File.join(icons, 'bolt_small.png')
      large = File.join(icons, 'bolt_large.png')
      if File.exist?(small) && File.exist?(large)
        cmd.small_icon = small
        cmd.large_icon = large
      end

      menu = UI.menu('Extensions')
      sub = menu.add_submenu(PLUGIN_NAME)
      sub.add_item(cmd)
      sub.add_item(quick)
      sub.add_separator
      sub.add_item(test)
      sub.add_item(help)

      tb = UI::Toolbar.new(PLUGIN_NAME)
      tb.add_item(cmd)
      tb.add_item(quick)
      tb.restore

      file_loaded(__FILE__)
    end

    def self.show_help
      UI.messagebox(
        "Chiisa Fastener v" + VERSION + "\n\n" \
        "1. Extensions > Chiisa Fastener > Buat Baut / Mur / Washer.\n" \
        "2. Pilih jenis, ukuran, panjang, dan tingkat kehalusan.\n" \
        "3. Klik Generate, lalu klik di model untuk menaruh.\n\n" \
        "Ulir dibuat sebagai geometri helix nyata (bukan tekstur),\n" \
        "tanpa operasi boolean sehingga tidak butuh SketchUp Pro.\n\n" \
        "Satuan: mm. Sumbu baut = +Z, titik asal di ujung baut."
      )
    end
  end
end
