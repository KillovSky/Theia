# frozen_string_literal: true

require 'json'
require 'net/http'

module Theia
  # Avisa quando há outra versão publicada.
  module Update
    REMOTE = URI('https://raw.githubusercontent.com/KillovSky/Theia/main/package.json')
    KEYS = %w[version build_date build_name].freeze

    def self.check(timeout: 10)
      local = JSON.parse(File.read(File.join(ROOT, 'package.json')))
      response = Net::HTTP.start(REMOTE.host, REMOTE.port, use_ssl: true, open_timeout: timeout,
                                                          read_timeout: timeout) { |http| http.get(REMOTE.path) }
      response.value
      remote = JSON.parse(response.body)
      return if local.values_at(*KEYS) == remote.values_at(*KEYS)

      Theia.logger.info("Versão publicada: #{remote['version']} (#{remote['build_name']}) #{remote['homepage']}")
    rescue StandardError => e
      Theia.logger.warn("Não foi possível verificar a versão: #{e.message}")
    end
  end
end
