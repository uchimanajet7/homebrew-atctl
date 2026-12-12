#!/usr/bin/env ruby
# typed: strict
# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "net/http"
require "optparse"
require "timeout"
require "uri"

# Generates an atctl Homebrew formula from release metadata.
class FormulaUpdater
  # Raised when release metadata or generated formula input is invalid.
  class Error < StandardError; end

  TAG_PATTERN = /\Av?\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?\z/
  SHA256_PATTERN = /\A[0-9a-f]{64}\z/
  MAX_REDIRECTS = 5
  OS_REQUIREMENTS = {
    "macos" => "depends_on :macos",
  }.freeze
  ARCH_REQUIREMENTS = {
    "arm64" => "depends_on arch: :arm64",
  }.freeze

  def initialize(options)
    @config_path = options.fetch(:config_path)
    @formula_path_override = options[:formula_path]
    @tag = options.fetch(:tag)
    @sha256 = options[:sha256]
  end

  def run
    validate_tag!
    validate_sha256! if @sha256
    config = begin
      JSON.parse(File.read(@config_path))
    rescue JSON::ParserError => e
      raise Error, "invalid JSON in #{@config_path}: #{e.message}"
    end
    validate_config!(config)

    url = format(config.fetch("source_url_template"), tag: @tag)
    sha256 = @sha256 || Digest::SHA256.hexdigest(fetch(url))
    formula_path = @formula_path_override || config.fetch("formula_path")
    requirements = config.fetch("requirements")

    dependencies = config.fetch("build_dependencies").map do |dependency|
      "  depends_on #{ruby_string(dependency)} => :build"
    end
    dependencies << "  #{ARCH_REQUIREMENTS.fetch(requirements.fetch("arch"))}"
    config.fetch("dependencies").each do |dependency|
      dependencies << "  depends_on #{ruby_string(dependency)}"
    end
    dependencies << "  #{OS_REQUIREMENTS.fetch(requirements.fetch("os"))}"

    test_args = [%Q("\#{bin}/#{config.fetch("binary_name")}")]
    config.fetch("test_args").each { |arg| test_args << ruby_string(arg) }
    formula = <<~RUBY
      class #{config.fetch("class_name")} < Formula
        desc #{ruby_string(config.fetch("desc"))}
        homepage #{ruby_string(config.fetch("homepage"))}
        url #{ruby_string(url)}
        sha256 #{ruby_string(sha256)}
        license #{ruby_string(config.fetch("license"))}

      #{dependencies.join("\n")}

        def install
          system "cargo", "install", *std_cargo_args
        end

        test do
          system #{test_args.join(", ")}
        end
      end
    RUBY

    FileUtils.mkdir_p(File.dirname(formula_path))
    File.write(formula_path, formula)
    puts "Updated #{formula_path} for #{@tag}"
    puts "Source URL: #{url}"
    puts "SHA-256: #{sha256}"
  end

  private

  def validate_tag!
    return if @tag.match?(TAG_PATTERN)

    raise Error,
          "release tag must look like a semver tag, for example v0.1.0: #{@tag.inspect}"
  end

  def validate_sha256!
    return if @sha256.match?(SHA256_PATTERN)

    raise Error, "sha256 must be 64 lowercase hexadecimal characters: #{@sha256.inspect}"
  end

  def validate_config!(config)
    required_keys = %w[
      formula_path
      class_name
      binary_name
      desc
      homepage
      source_url_template
      license
      requirements
      build_dependencies
      dependencies
      test_args
    ]
    missing = required_keys.reject { |key| config.key?(key) }
    raise Error, "missing config keys: #{missing.join(", ")}" unless missing.empty?

    unless config.fetch("source_url_template").include?("%<tag>s")
      raise Error, "source_url_template must include %<tag>s"
    end

    requirements = config.fetch("requirements")
    raise Error, "requirements must be an object with os and arch keys" unless requirements.is_a?(Hash)

    requirement_keys = %w[os arch]
    missing = requirement_keys.reject { |key| requirements.key?(key) }
    raise Error, "missing requirement keys: #{missing.join(", ")}" unless missing.empty?

    unknown = requirements.keys - requirement_keys
    raise Error, "unknown requirement keys: #{unknown.join(", ")}" unless unknown.empty?

    os = requirements.fetch("os")
    arch = requirements.fetch("arch")
    raise Error, "unsupported Formula operating system requirement: #{os.inspect}" unless OS_REQUIREMENTS.key?(os)
    return if ARCH_REQUIREMENTS.key?(arch)

    raise Error, "unsupported Formula architecture requirement: #{arch.inspect}"
  end

  def fetch(url, redirects = 0)
    raise Error, "too many redirects while fetching #{url}" if redirects > MAX_REDIRECTS

    uri = URI(url)
    raise Error, "source archive URL must use https: #{url}" unless uri.is_a?(URI::HTTPS)

    Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 15, read_timeout: 120) do |http|
      request = Net::HTTP::Get.new(uri)
      request["User-Agent"] = "homebrew-atctl-formula-updater"
      response = http.request(request)

      case response
      when Net::HTTPSuccess
        response.body
      when Net::HTTPRedirection
        location = response["location"]
        raise Error, "redirect without location while fetching #{url}" if location.nil?

        fetch(URI.join(uri, location).to_s, redirects + 1)
      else
        raise Error, "failed to fetch #{url}: HTTP #{response.code} #{response.message}"
      end
    end
  rescue SocketError, SystemCallError, Timeout::Error => e
    raise Error, "failed to fetch #{url}: #{e.class}: #{e.message}"
  end

  def ruby_string(value)
    value.to_s.dump
  end
end

options = {
  config_path: "config/atctl-formula.json",
  tag:         ENV.fetch("ATCTL_RELEASE_TAG", nil),
  sha256:      ENV.fetch("ATCTL_SOURCE_SHA256", nil),
}

OptionParser.new do |parser|
  parser.banner = "Usage: ruby scripts/update-formula.rb --tag v0.1.0 [options]"

  parser.on("--tag TAG", "Release tag from uchimanajet7/atctl, for example v0.1.0") do |tag|
    options[:tag] = tag
  end

  parser.on("--config PATH", "Formula configuration JSON path") do |path|
    options[:config_path] = path
  end

  parser.on("--formula PATH", "Formula output path") do |path|
    options[:formula_path] = path
  end

  parser.on("--sha256 SHA256", "Use a precomputed source archive SHA-256 instead of fetching") do |sha256|
    options[:sha256] = sha256
  end
end.parse!

unless options[:tag]
  warn "missing required --tag TAG"
  exit 64
end

begin
  FormulaUpdater.new(options).run
rescue FormulaUpdater::Error => e
  warn e.message
  exit 1
end
