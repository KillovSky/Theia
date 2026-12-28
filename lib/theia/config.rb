# frozen_string_literal: true

require 'json'

module Theia
  # Conteúdo de settings/config.json, com as variáveis IRIS_* aplicadas.
  class Config
    attr_reader :url, :username, :password, :prefixes, :owners, :update_interval

    def initialize(path = File.join(ROOT, 'settings', 'config.json'))
      data = JSON.parse(File.read(path, encoding: 'bom|utf-8'))
      iris, commands = data.values_at('iris', 'commands')
      @url = setting(iris, 'url').chomp('/')
      @username = setting(iris, 'username')
      @password = setting(iris, 'password')
      @verify_tls = iris.fetch('verifyTls')
      @prefixes = commands.fetch('prefixes').reject(&:empty?)
      @owners = commands.fetch('owners')
      @unknown_reply = commands.fetch('unknownReply')
      @from_me = commands.fetch('fromMe', false)
      @permissions = data.fetch('permissions')
      @update_interval = data.fetch('updates').fetch('intervalSeconds')
    end

    def verify_tls? = @verify_tls

    def unknown_reply? = @unknown_reply

    def from_me? = @from_me == true

    def allows?(permission) = @permissions[permission] == true

    private

    def setting(section, key)
      value = ENV.fetch("IRIS_#{key.upcase}", '')
      value.empty? ? section.fetch(key) : value
    end
  end
end
