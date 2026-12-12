class Atctl < Formula
  desc "CLI/TUI AT command controller for USB cellular modems"
  homepage "https://github.com/uchimanajet7/atctl"
  url "https://github.com/uchimanajet7/atctl/archive/refs/tags/v0.3.0.tar.gz"
  sha256 "bae3aefedc7bee0b223d60296c0ec743d16fcb6bb1d962629ebba3a76cb7cf0c"
  license "MIT"

  bottle do
    root_url "https://github.com/uchimanajet7/homebrew-atctl/releases/download/atctl-0.3.0"
    sha256 cellar: :any, arm64_tahoe: "31966d471439c2bd678aadba102ccfd89c522f8e3f4285473f582dc4ed169fd0"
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
