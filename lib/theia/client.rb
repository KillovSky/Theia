# frozen_string_literal: true

require 'json'
require 'net/http'
require 'openssl'
require 'uri'

module Theia
  # Credenciais recusadas. Repetir a tentativa faz a Iris bloquear o IP.
  class AuthError < StandardError; end

  # Cliente REST autenticado, guiado pelo catálogo settings/endpoints.json.
  class Client
    attr_reader :config, :session

    def initialize(config)
      @config = config
      @actions = JSON.parse(File.read(File.join(ROOT, 'settings', 'endpoints.json')))
      @lock = Mutex.new
      @session = nil
    end

    # Executa uma ação (docs/PARAMETROS.md). Ex.: api('send', chatId: id, text: 'oi')
    def api(action, params = {})
      method, path, body = prepare(action, params)
      session = @session || login
      response = request(method, path, body, session)
      response = request(method, path, body, login(stale: session)) if response.code == '401'
      unless response.is_a?(Net::HTTPSuccess)
        raise "#{action}: HTTP #{response.code} #{response.body.to_s.dup.force_encoding('UTF-8')[0, 300]}"
      end

      action == 'media' ? response.body : JSON.parse(response.body)
    end

    def reply(message, text)
      # Caractere invisível: impede um parceiro de reagir a respostas.
      api('send', chatId: message.chat_id, text: "\u200B#{text}", quotedMsgKey: message.key,
                  quotedBody: message.body, senderParticipant: message.sender_id)
    end

    # Devolve a sessão atual, renovando-a se for igual a `stale`.
    def login(stale: nil)
      @lock.synchronize do
        next @session if @session && @session != stale
        raise AuthError, 'Defina IRIS_PASSWORD ou iris.password.' if config.password.empty?

        credentials = { username: config.username, password: config.password }
        response = request('POST', '/login', JSON.generate(credentials))
        raise AuthError, "Login recusado pela Iris: #{response.body}" if response.code == '401'

        response.value
        @session = JSON.parse(response.body).fetch('sessionId')
      end
    end

    private

    def prepare(action, params)
      spec = @actions.fetch(action) { raise ArgumentError, "Ação desconhecida: #{action}" }
      permission = spec['permission']
      if permission && !config.allows?(permission)
        raise ArgumentError, "'#{action}' exige permissions.#{permission} no config.json"
      end

      params = params.transform_keys(&:to_s).compact
      missing = spec['required'] - params.keys
      raise ArgumentError, "'#{action}' exige: #{missing.join(', ')}" unless missing.empty?

      path = spec['path'].gsub(/\{(\w+)\}/) { URI.encode_www_form_component(params.delete(Regexp.last_match(1)).to_s) }
      return [spec['method'], path, JSON.generate(params)] unless %w[GET DELETE].include?(spec['method'])

      path = "#{path}?#{URI.encode_www_form(params)}" unless params.empty?
      [spec['method'], path, nil]
    end

    def request(method, path, body, session = nil)
      uri = URI(config.url + path)
      headers = { 'Content-Type' => 'application/json' }
      headers['Authorization'] = "Bearer #{session}" if session
      options = { use_ssl: uri.scheme == 'https', open_timeout: 15, read_timeout: 60 }
      options[:verify_mode] = OpenSSL::SSL::VERIFY_NONE unless config.verify_tls?
      Net::HTTP.start(uri.hostname, uri.port, options) { |http| http.send_request(method, uri.request_uri, body, headers) }
    end
  end
end
