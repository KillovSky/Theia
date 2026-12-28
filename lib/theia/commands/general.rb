# frozen_string_literal: true

module Theia
  module Commands
    register('rbmenu') do |client, message|
      names = registry.keys.map { |name| message.prefix + name }
      client.reply(message, "Comandos Theia:\n#{names.join("\n")}")
    end

    register('rbping') do |client, message|
      client.api('react', chatId: message.chat_id, msgId: message.id, emoji: '🏓',
                          remoteJid: message.key['remoteJid'], senderId: message.sender_id)
      client.reply(message, 'Pong! (Ruby)')
    end

    register('rubyinfo') do |client, message|
      client.reply(message, "💎 Ruby #{RUBY_VERSION} (#{RUBY_PLATFORM}), #{Gem::Specification.count} gems")
    end

    register('rbenv') do |client, message|
      client.reply(message, JSON.pretty_generate(message.to_h)[0, 3500])
    end

    register('rbgrupo') do |client, message|
      next client.reply(message, 'Use em um grupo.') unless message.group?

      group = client.api('group', chatId: message.chat_id)['group']
      client.reply(message, "#{group['name']}: #{group['memberCount']} membros, prefixo #{group['prefix']}")
    end
  end
end
