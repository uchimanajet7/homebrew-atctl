class Atctl < Formula
  desc "CLI/TUI AT command controller for USB cellular modems"
  homepage "https://github.com/uchimanajet7/atctl"
  url "https://github.com/uchimanajet7/atctl/archive/refs/tags/v0.4.0.tar.gz"
  sha256 "cc0a6c5494c61d3c582e32786274302b6ae86c00e9fb959424cf384dc3a28d2f"
  license "MIT"

  bottle do
    root_url "https://github.com/uchimanajet7/homebrew-atctl/releases/download/atctl-0.4.0"
    sha256 cellar: :any, arm64_tahoe: "568261940f86c0ee6aebba94b960aadab64dded046b99eccea74635ad7d648a2"
  end

  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on arch: :arm64
  depends_on "libusb"
  depends_on :macos

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    system "#{bin}/atctl", "--version"
  end
end
