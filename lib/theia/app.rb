# frozen_string_literal: true

module Theia
  # Liga a Iris aos comandos, processando até quatro mensagens ao mesmo tempo.
  class App
    WORKERS = 4

    def initialize
      @config = Config.new
      @client = Client.new(@config)
      @queue = SizedQueue.new(256)
    end

    def run
      watch_updates
      workers = Array.new(WORKERS) { Thread.new { work } }
      Events.new(@client).listen { |payload| enqueue(payload) }
    rescue AuthError => e
      Theia.logger.error(e.message)
      exit 1
    rescue Interrupt
      Theia.logger.info('Encerrando.')
    ensure
      workers&.each(&:kill)
    end

    private

    def enqueue(payload)
      message = Message.new(payload, @config)
      return if message.from_me? && (!@config.from_me? || message.body.start_with?("\u200B"))

      @queue.push(message, true)
    rescue ThreadError
      Theia.logger.warn('Fila cheia: mensagem descartada.')
    end

    def work
      while (message = @queue.pop)
        begin
          Commands.dispatch(@client, message)
        rescue StandardError => e
          Theia.logger.error("Erro ao processar a mensagem: #{e.message}")
        end
      end
    end

    def watch_updates
      return unless @config.update_interval.positive?

      Thread.new do
        loop do
          Update.check
          sleep @config.update_interval
        end
      end
    end
  end
end
