class CcmuxRc < Formula
  desc "Monitor AI coding agent sessions running in tmux (release candidate)"
  homepage "https://github.com/epilande/ccmux"
  version "1.5.0-rc.1"
  license "MIT"

  on_macos do
    # Actionable-notification backend: the signed + notarized ccmux-notifier
    # helper app, staged into libexec below. Gives real ccmux identity,
    # Approve/Deny buttons, inline reply, per-session grouping, and retraction
    # (ccmux falls back to osascript without it).
    resource "notifier" do
      url "https://github.com/epilande/ccmux/releases/download/v1.5.0-rc.1/ccmux-notifier.zip"
      sha256 "4d941b6c15f84257f3997b9851dbae519148aa4e3f504f4479c9305b6d1a1e1b"
    end

    if Hardware::CPU.arm?
      url "https://github.com/epilande/ccmux/releases/download/v1.5.0-rc.1/ccmux-macos-arm64"
      sha256 "3fd5a747246a8054c5bcce5f94a495855e0061ffdcecd824cbeb4d923d2fce4c"
    else
      url "https://github.com/epilande/ccmux/releases/download/v1.5.0-rc.1/ccmux-macos-x64"
      sha256 "0d058fa72a0b950b0a61a150a4f52747927e779c882f7c11050550816e9717d3"
    end
  end

  on_linux do
    url "https://github.com/epilande/ccmux/releases/download/v1.5.0-rc.1/ccmux-linux-x64"
    sha256 "127c8af7e2bd10d85f9629a7b36ba42b8f83d9f30f9eb014289cf9494128d908"
  end

  conflicts_with "ccmux", because: "both install a ccmux binary"

  def install
    binary_name = stable.url.split("/").last
    bin.install binary_name => "ccmux"
    # The release asset is a bare binary, downloaded as 0644. Homebrew only
    # fixes bin/ permissions after  returns, so make it executable
    # here or the completion step below fails with EACCES.
    chmod 0755, bin/"ccmux"

    # `ccmux completion <shell>` only prints a static script: no daemon,
    # tmux, or HOME involved, so it is safe to run in the build sandbox.
    generate_completions_from_executable(bin/"ccmux", "completion")

    # Stage the notarized helper app alongside the binary. The ccmux daemon
    # resolves it at ../libexec/ccmux-notifier.app relative to bin/ccmux.
    # Homebrew strips a sole top-level directory when unpacking, so the
    # staged tree is usually the bundle's *contents* (Contents/...) and the
    # bundle must be reconstructed around them; the branch also handles an
    # unstripped archive in case that behavior ever changes.
    if OS.mac?
      resource("notifier").stage do
        if File.directory?("ccmux-notifier.app")
          libexec.install "ccmux-notifier.app"
        else
          (libexec/"ccmux-notifier.app").install Dir["*"]
        end
      end
    end
  end

  def caveats
    <<~EOS
      To switch back to the ccmux formula:
        brew uninstall ccmux-rc
        brew install epilande/tap/ccmux

      If ccmux is already installed but unlinked, use
      "brew link ccmux" in place of the install step.

      On Linux without lsof, run "ccmux daemon stop" before switching back.
    EOS
  end

  test do
    system "#{bin}/ccmux", "--version"
  end
end
