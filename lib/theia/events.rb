# frozen_string_literal: true

require_relative 'websocket'

module Theia
  # Eventos da Iris via Socket.IO (Engine.IO v4 sobre WebSocket).
  class Events
    def initialize(client)
      @client = client
    end

    # Entrega cada mensagem recebida, reconectando com espera exponencial.
    def listen
      delay = 1
      loop do
        stream do |payload|
          delay = 1
          yield payload
        end
      rescue AuthError
        raise
      rescue StandardError => e
        Theia.logger.warn("Sem conexão (#{e.message}). Nova tentativa em #{delay}s.")
        sleep delay
        delay = [delay * 2, 60].min
      end
    end

    private

    def stream
      socket = connect
      loop do
        case (frame = socket.receive)
        when /\A0/ then socket.send_text('40')
        when '2' then socket.send_text('3')
        when /\A40/ then Theia.logger.info('Conectado à Iris.')
        when /\A4[14]/ then raise IOError, 'conexão encerrada pela Iris'
        when /\A42/
          event, payload = JSON.parse(frame[2..])
          raise IOError, 'sessão recusada' if event == 'error'

          yield payload if event == 'whatsapp:message'
        end
      end
    ensure
      socket&.close
    end

    # A Iris pode ter reiniciado desde a última conexão, então a sessão é renovada.
    def connect
      session = @client.login(stale: @client.session)
      uri = URI("#{@client.config.url.sub('http', 'ws')}/socket.io/?EIO=4&transport=websocket")
      WebSocket.new(uri, { 'Cookie' => "terminal_sid=#{session}" }, verify_tls: @client.config.verify_tls?)
    end
  end
end
