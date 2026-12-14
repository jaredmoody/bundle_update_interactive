# frozen_string_literal: true

require "bundler"
require "shellwords"

module BundleUpdateInteractive
  module BundlerCommands
    class << self
      def update_gems_conservatively(*gems, cooldown: nil)
        command = ["#{bundle_bin.shellescape} update --conservative"]
        command << "--cooldown=#{cooldown.to_i}" if cooldown
        command.push(*gems.flatten.map(&:shellescape))

        system command.join(" ")
      end

      def lock
        success = system "#{bundle_bin.shellescape} lock"
        raise "bundle lock command failed" unless success

        true
      end

      def read_updated_lockfile(*gems, cooldown: nil)
        command = ["#{bundle_bin.shellescape} lock --print"]
        command << "--conservative" if gems.any?
        command << "--update"
        command << "--cooldown=#{cooldown.to_i}" if cooldown
        command.push(*gems.flatten.map(&:shellescape))

        `#{command.join(" ")}`.tap { raise "bundle lock command failed" unless Process.last_status.success? }
      end

      def parse_outdated(*gems)
        run_outdated(*gems).scan(/^(\S+) \(newest (\S+),/).to_h
      end

      def list_gems_in_cooldown(*gems, cooldown:)
        run_outdated(*gems, cooldown: cooldown).scan(/^(\S+) \(newest .*, in cooldown for /).flatten
      end

      private

      def run_outdated(*gems, cooldown: nil)
        command = ["#{bundle_bin.shellescape} outdated --parseable"]
        command << "--cooldown=#{cooldown.to_i}" if cooldown
        command.push(*gems.flatten.map(&:shellescape))
        output = `#{command.join(" ")}`
        raise "bundle outdated command failed" if output.empty? && !Process.last_status.success?

        output
      end

      def bundle_bin
        Gem.bin_path("bundler", "bundle", Bundler::VERSION)
      rescue Gem::GemNotFoundException
        "bundle"
      end
    end
  end
end
