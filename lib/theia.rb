# frozen_string_literal: true

require 'logger'

# Plugin Ruby para a Iris.
module Theia
  ROOT = File.expand_path('..', __dir__)

  def self.logger
    @logger ||= Logger.new($stdout, progname: 'theia').tap { |log| $stdout.sync = true }
  end
end

require_relative 'theia/config'
require_relative 'theia/message'
require_relative 'theia/client'
require_relative 'theia/events'
require_relative 'theia/commands'
require_relative 'theia/update'
require_relative 'theia/app'
