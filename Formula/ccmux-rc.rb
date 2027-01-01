class CcmuxRc < Formula
  desc "Monitor AI coding agent sessions running in tmux (release candidate)"
  homepage "https://github.com/epilande/ccmux"
  version "1.5.1"
  license "MIT"

  on_macos do
    # Actionable-notification backend: the signed + notarized ccmux-notifier
    # helper app, staged into libexec below. Gives real ccmux identity,
    # Approve/Deny buttons, inline reply, per-session grouping, and retraction
    # (ccmux falls back to osascript without it).
    resource "notifier" do
      url "https://github.com/epilande/ccmux/releases/download/v1.5.1/ccmux-notifier.zip"
      sha256 "ffaa45367e0f273ed55101e0f2f03887d33896240f20e66fb52463470208ff97"
    end

    if Hardware::CPU.arm?
      url "https://github.com/epilande/ccmux/releases/download/v1.5.1/ccmux-macos-arm64"
      sha256 "7ce31b0d6fba9ee148295240e5c00bd876ef461f68b84446b7a277516372b5ff"
    else
      url "https://github.com/epilande/ccmux/releases/download/v1.5.1/ccmux-macos-x64"
      sha256 "441155e78a6c9f1562245877b8729b4c6db875dd00f35e492df59662590bbd25"
    end
  end

  on_linux do
    url "https://github.com/epilande/ccmux/releases/download/v1.5.1/ccmux-linux-x64"
    sha256 "7b35e0df0e11b1c7930428f5ee4af322447e7d1dabd8b35e1c9e7966dccb4916"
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
