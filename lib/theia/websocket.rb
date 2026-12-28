# frozen_string_literal: true

require 'socket'
require 'openssl'
require 'securerandom'
require 'timeout'

module Theia
  # Cliente WebSocket mínimo (RFC 6455), só com a biblioteca padrão.
  class WebSocket
    def initialize(uri, headers, verify_tls: true)
      @io = TCPSocket.new(uri.hostname, uri.port, connect_timeout: 15)
      start_tls(uri.hostname, verify_tls) if uri.scheme == 'wss'
      handshake(uri, headers)
    end

    def send_text(text) = write_frame(0x1, text)

    # Próxima mensagem de texto; levanta IOError quando a conexão cai ou silencia.
    def receive(timeout: 90)
      Timeout.timeout(timeout) do
        message = +''.b
        loop do
          first, second = read(2).bytes
          payload = read(payload_length(second & 0x7F))
          case first & 0x0F
          when 0x8 then raise IOError, 'conexão encerrada pelo servidor'
          when 0x9 then write_frame(0xA, payload)
          when 0x0, 0x1
            message << payload
            return message.force_encoding('UTF-8') if first.anybits?(0x80)
          end
        end
      end
    end

    def close = @io.close

    private

    def start_tls(host, verify)
      context = OpenSSL::SSL::SSLContext.new
      context.set_params(verify_mode: verify ? OpenSSL::SSL::VERIFY_PEER : OpenSSL::SSL::VERIFY_NONE)
      context.verify_hostname = verify
      @io = OpenSSL::SSL::SSLSocket.new(@io, context)
      @io.hostname = host
      @io.sync_close = true
      @io.connect
    end

    def handshake(uri, headers)
      lines = ["GET #{uri.request_uri} HTTP/1.1", "Host: #{uri.host}:#{uri.port}", 'Upgrade: websocket',
               'Connection: Upgrade', "Sec-WebSocket-Key: #{SecureRandom.base64(16)}",
               'Sec-WebSocket-Version: 13', *headers.map { |name, value| "#{name}: #{value}" }]
      @io.write("#{lines.join("\r\n")}\r\n\r\n")
      status = @io.gets.to_s
      raise IOError, "handshake recusado: #{status.strip}" unless status.include?(' 101 ')

      nil until ["\r\n", nil].include?(@io.gets)
    end

    def read(size)
      return ''.b if size.zero?

      data = @io.read(size)
      raise IOError, 'conexão interrompida' if data.nil? || data.bytesize < size

      data
    end

    def payload_length(short)
      case short
      when 126 then read(2).unpack1('n')
      when 127 then read(8).unpack1('Q>')
      else short
      end
    end

    def write_frame(opcode, data)
      data = data.b
      size = data.bytesize
      header = [0x80 | opcode].pack('C')
      header << if size < 126 then [0x80 | size].pack('C')
                elsif size < 65_536 then [0xFE, size].pack('Cn')
                else [0xFF, size].pack('CQ>')
                end
      mask = SecureRandom.random_bytes(4).bytes
      masked = data.bytes.each_with_index.map { |byte, i| byte ^ mask[i % 4] }
      @io.write(header + mask.pack('C*') + masked.pack('C*'))
    end
  end
end
