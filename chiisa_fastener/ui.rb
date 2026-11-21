# encoding: UTF-8
# Dialog HTML untuk memilih jenis, ukuran, dan tingkat kehalusan.

require 'json'

module Chiisa
  module Fastener
    module Dialog

      module_function

      def size_table
        Data::SIZES.map do |d|
          {
            'd' => d,
            'coarse' => Data::COARSE_PITCH[d],
            'fine' => (Data::FINE_PITCH[d] || [])
          }
        end
      end

      def html
        data = JSON.generate(size_table)
        segs = [12, 18, 24, 36]
        seg_html = segs.map { |s|
          sel = s == DEFAULT_SEG ? ' selected' : ''
          '<option value="' + s.to_s + '"' + sel + '>' + s.to_s +
            ' segmen/putaran</option>'
        }.join

        <<-HTML
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<style>
  body { font-family: "Segoe UI", Arial, sans-serif; background:#1e1f24;
         color:#e8e8ea; margin:0; padding:14px 16px 18px; font-size:13px; }
  h1 { font-size:15px; margin:0 0 2px; color:#ff8fb1; letter-spacing:.3px; }
  .sub { color:#8b8d96; font-size:11px; margin-bottom:12px; }
  label { display:block; margin:9px 0 3px; color:#b9bbc4; font-size:11px;
          text-transform:uppercase; letter-spacing:.4px; }
  select, input[type=number] {
    width:100%; box-sizing:border-box; background:#2a2c33; color:#e8e8ea;
    border:1px solid #3d404a; border-radius:5px; padding:6px 8px; font-size:13px;
  }
  select:focus, input:focus { outline:none; border-color:#ff8fb1; }
  .row { display:flex; gap:10px; }
  .row > div { flex:1; }
  .chk { display:flex; align-items:center; gap:7px; margin-top:12px; }
  .chk label { margin:0; text-transform:none; letter-spacing:0; font-size:12px;
               color:#c9cbd3; }
  button { width:100%; margin-top:16px; padding:9px; border:none; border-radius:6px;
           background:#ff8fb1; color:#20141a; font-weight:700; font-size:13px;
           cursor:pointer; letter-spacing:.3px; }
  button:hover { background:#ffa6c1; }
  #status { margin-top:9px; font-size:11px; color:#7f828c; min-height:14px; }
  .hint { color:#6f727b; font-size:10px; margin-top:3px; }
</style>
</head>
<body>
  <h1>Chiisa Fastener</h1>
  <div class="sub">ulir helix 3D &middot; metris &middot; tanpa boolean</div>

  <label>Jenis</label>
  <select id="kind">
    <option value="bolt_hex">Baut hex ISO 4017</option>
    <option value="bolt_socket">Baut socket cap ISO 4762</option>
    <option value="nut">Mur hex ISO 4032</option>
    <option value="washer">Washer datar ISO 7089</option>
    <option value="spring">Ring pegas DIN 127</option>
  </select>

  <div class="row">
    <div>
      <label>Ukuran</label>
      <select id="size"></select>
    </div>
    <div>
      <label>Pitch</label>
      <select id="pitch"></select>
    </div>
  </div>

  <div id="lenbox">
    <label>Panjang (mm)</label>
    <input id="length" type="number" value="30" min="4" step="1">
  </div>

  <label>Kehalusan ulir</label>
  <select id="seg">#{seg_html}</select>

  <div class="chk">
    <input id="full" type="checkbox">
    <label for="full">Ulir sampai kepala (full thread)</label>
  </div>

  <label>Putar ulir (derajat)</label>
  <input id="phase" type="number" value="0" step="5">
  <div class="hint">Dipakai untuk memutar fase ulir supaya mur bisa cocok dengan baut.</div>

  <button id="go">Generate</button>
  <div id="status"></div>

<script>
  var SIZES = #{data};

  function $(id) { return document.getElementById(id); }

  function fillSizes() {
    var sel = $('size');
    sel.innerHTML = '';
    for (var i = 0; i < SIZES.length; i++) {
      var o = document.createElement('option');
      o.value = i;
      o.text = 'M' + fmt(SIZES[i].d);
      if (SIZES[i].d === 8) o.selected = true;
      sel.appendChild(o);
    }
  }

  function fmt(v) {
    return (Math.round(v * 100) / 100).toString();
  }

  function fillPitch() {
    var s = SIZES[parseInt($('size').value, 10)];
    var sel = $('pitch');
    sel.innerHTML = '';
    var o = document.createElement('option');
    o.value = s.coarse;
    o.text = fmt(s.coarse) + ' (kasar)';
    sel.appendChild(o);
    for (var i = 0; i < s.fine.length; i++) {
      var f = document.createElement('option');
      f.value = s.fine[i];
      f.text = fmt(s.fine[i]) + ' (halus)';
      sel.appendChild(f);
    }
  }

  function syncKind() {
    var k = $('kind').value;
    var bolt = (k === 'bolt_hex' || k === 'bolt_socket');
    $('lenbox').style.display = bolt ? 'block' : 'none';
    $('full').disabled = !bolt;
  }

  $('size').addEventListener('change', fillPitch);
  $('kind').addEventListener('change', syncKind);

  $('go').addEventListener('click', function () {
    var s = SIZES[parseInt($('size').value, 10)];
    var msg = [
      $('kind').value,
      s.d,
      $('pitch').value,
      $('length').value || 0,
      $('seg').value,
      $('full').checked ? 1 : 0,
      $('phase').value || 0
    ].join('|');
    $('status').textContent = 'membuat...';
    sketchup.generate(msg);
  });

  fillSizes();
  fillPitch();
  syncKind();

  window.onStatus = function (t) { $('status').textContent = t; };
</script>
</body>
</html>
        HTML
      end

      def show
        if @dialog && @dialog.visible?
          @dialog.bring_to_front
          return @dialog
        end

        @dialog = ::UI::HtmlDialog.new(
          :dialog_title => 'Chiisa Fastener',
          :preferences_key => 'chiisa_fastener',
          :scrollable => false,
          :resizable => true,
          :width => 380,
          :height => 520,
          :style => ::UI::HtmlDialog::STYLE_DIALOG
        )
        @dialog.set_html(html)

        @dialog.add_action_callback('generate') do |_ctx, raw|
          begin
            parts = raw.to_s.split('|')
            kind = parts[0].to_s
            d = parts[1].to_f
            p = parts[2].to_f
            length = parts[3].to_f
            seg = parts[4].to_i
            full = parts[5].to_i == 1
            phase = parts[6].to_f

            seg = DEFAULT_SEG if seg < 12
            if p <= 0.0
              p = Data.pitch(d) || 1.0
            end

            Fastener.generate(kind, d, p, length, seg,
                              :full_thread => full, :phase => phase)
            @dialog.execute_script('window.onStatus("selesai - klik di model untuk menaruh")')
          rescue StandardError => e
            @dialog.execute_script(
              'window.onStatus("gagal: ' + e.message.gsub('"', "'") + '")'
            )
          end
        end

        @dialog.show
        @dialog
      end
    end

    module_function

    def show_dialog
      Dialog.show
    end
  end
end
