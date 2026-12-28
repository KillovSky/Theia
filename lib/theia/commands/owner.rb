# frozen_string_literal: true

require 'open3'
require 'rbconfig'
require 'timeout'

module Theia
  module Commands
    # Executa o código em outro processo Ruby, com tempo limite.
    def self.evaluate(code, limit: 30)
      Open3.popen2e(RbConfig.ruby) do |input, output, process|
        input.write(code)
        input.close
        Timeout.timeout(limit) { output.read }
      rescue Timeout::Error
        Process.kill('KILL', process.pid)
        'Tempo esgotado.'
      end
    end

    # !rbapi <ação> {json}
    register('rbapi', owner_only: true) do |client, message|
      action, params = message.arg.split(' ', 2)
      result = client.api(action.to_s, JSON.parse(params || '{}'))
      text = result.is_a?(String) ? "#{result.bytesize} bytes" : JSON.generate(result)
      client.reply(message, text[0, 3500])
    end

    register('evalruby', owner_only: true) do |client, message|
      next client.reply(message, 'Eval desativado (permissions.eval).') unless client.config.allows?('eval')

      output = evaluate(message.arg)
      client.reply(message, output.empty? ? '(sem saída)' : output[0, 3500])
    end
  end
end
