class Atctl < Formula
  desc "CLI/TUI AT command controller for USB cellular modems"
  homepage "https://github.com/uchimanajet7/atctl"
  url "https://github.com/uchimanajet7/atctl/archive/refs/tags/v0.3.1.tar.gz"
  sha256 "49e7d7f9caf836244aa0138cd8a4c2297e457e2b0d68343969b247b56023bd93"
  license "MIT"

  bottle do
    root_url "https://github.com/uchimanajet7/homebrew-atctl/releases/download/atctl-0.3.1"
    sha256 cellar: :any, arm64_tahoe: "d961b88e6cbfb7632d5c9e84d8b4fcfe8369da588f3ad84376521edd591703d3"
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
