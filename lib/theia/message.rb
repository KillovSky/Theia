# frozen_string_literal: true

module Theia
  # Mensagem recebida da Iris acrescida dos campos de comando.
  class Message
    attr_reader :data, :prefix, :command, :arg

    def initialize(data, config)
      @data = data
      @prefix = config.prefixes.find { |candidate| body.start_with?(candidate) }.to_s
      name, arg = @prefix.empty? ? [] : body.delete_prefix(@prefix).split(' ', 2)
      @command = name.to_s.downcase
      @arg = arg.to_s
      @owner = config.owners.any? { |owner| number(owner) == number(sender_id) }
    end

    def id = data['id']
    def chat_id = data['chatId']
    def sender_id = data['senderId']
    def body = data['body'].to_s
    def key = data['key']
    def group? = data['isGroup'] == true
    def from_me? = data['fromMe'] == true
    def command? = !command.empty?
    def owner? = @owner

    def to_h
      data.merge('isCmd' => command?, 'prefix' => prefix, 'command' => command,
                 'arg' => arg, 'args' => arg.split, 'isOwner' => owner?)
    end

    private

    def number(jid) = jid.to_s[/\A[^@:]*/]
  end
end
