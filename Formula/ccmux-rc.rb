class CcmuxRc < Formula
  desc "Monitor AI coding agent sessions running in tmux (release candidate)"
  homepage "https://github.com/epilande/ccmux"
  version "1.5.0"
  license "MIT"

  on_macos do
    # Actionable-notification backend: the signed + notarized ccmux-notifier
    # helper app, staged into libexec below. Gives real ccmux identity,
    # Approve/Deny buttons, inline reply, per-session grouping, and retraction
    # (ccmux falls back to osascript without it).
    resource "notifier" do
      url "https://github.com/epilande/ccmux/releases/download/v1.5.0/ccmux-notifier.zip"
      sha256 "7310d1aa993bf785724654e858662034927110dab0db798ae5bc882c21498cc3"
    end

    if Hardware::CPU.arm?
      url "https://github.com/epilande/ccmux/releases/download/v1.5.0/ccmux-macos-arm64"
      sha256 "a33227cbf4b6766499af888692107933b0bd29d2d3c76bb7c61edac149af9b74"
    else
      url "https://github.com/epilande/ccmux/releases/download/v1.5.0/ccmux-macos-x64"
      sha256 "ccb2bfd9fd39261bd479501e74b808cfcf9eb93d0a1975221ec719c5742a0c9c"
    end
  end

  on_linux do
    url "https://github.com/epilande/ccmux/releases/download/v1.5.0/ccmux-linux-x64"
    sha256 "966fb525e808b972beffd33df296491158bdb2ecd5df64b6514af02c2932045a"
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
