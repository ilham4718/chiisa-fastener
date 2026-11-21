# encoding: UTF-8
# Chiisa Fastener - baut, mur, washer metris dengan ulir 3D nyata.
# Loader utama. Semua logika ada di folder chiisa_fastener/.

require 'sketchup.rb'
require 'extensions.rb'

module Chiisa
  module Fastener
    PLUGIN_ROOT = File.dirname(File.expand_path(__FILE__))
    MAIN_FILE   = File.join(PLUGIN_ROOT, 'chiisa_fastener', 'main.rb')

    unless file_loaded?(__FILE__)
      extension = SketchupExtension.new('Chiisa Fastener', MAIN_FILE)
      extension.description = 'Generator baut, mur, dan washer metris dengan ' \
                              'ulir helix 3D (bukan tekstur), tanpa boolean.'
      extension.version     = '0.1.0'
      extension.creator     = 'Chiisa'
      extension.copyright   = '2026'
      Sketchup.register_extension(extension, true)
      file_loaded(__FILE__)
    end
  end
end
