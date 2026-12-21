class Atctl < Formula
  desc "CLI/TUI AT command controller for USB cellular modems"
  homepage "https://github.com/uchimanajet7/atctl"
  url "https://github.com/uchimanajet7/atctl/archive/refs/tags/v0.5.0.tar.gz"
  sha256 "d551fc1b99918c306b85e6a4292cd6cf1c641c5ac0285b8151dcf7d6a33c2065"
  license "MIT"

  bottle do
    root_url "https://github.com/uchimanajet7/homebrew-atctl/releases/download/atctl-0.5.0"
    sha256 cellar: :any, arm64_tahoe: "4770e45c61f628bfab5f0fc963f8fcce70c23370d4baae1db58d94861ce2964b"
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
