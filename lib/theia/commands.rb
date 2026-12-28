# frozen_string_literal: true

module Theia
  # Registro e despacho de comandos.
  module Commands
    Command = Struct.new(:handler, :owner_only)
    TRIGGERS = ['ruby test 123 +@', 'rubytest123+@'].freeze

    @registry = {}

    class << self
      attr_reader :registry

      def register(name, owner_only: false, &handler)
        registry[name] = Command.new(handler, owner_only)
      end

      def dispatch(client, message)
        body = message.body.downcase
        return client.reply(message, '✔️ OK!') if TRIGGERS.any? { |trigger| body.include?(trigger) }
        return unless message.command?

        command = registry[message.command]
        return unknown(client, message) unless command
        return if command.owner_only && !message.owner?

        run(command, client, message)
      end

      private

      def run(command, client, message)
        command.handler.call(client, message)
      rescue StandardError => e
        client.reply(message, "❌ #{e.message}"[0, 500])
      end

      def unknown(client, message)
        client.reply(message, 'Esse comando não existe ainda!') if client.config.unknown_reply?
      end
    end
  end
end

require_relative 'commands/general'
require_relative 'commands/owner'
