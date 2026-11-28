# typed: strict
# frozen_string_literal: true

require "macho"

# Prebuilt Z3 5.3.3 binaries for macOS arm64, with libraries and headers.
class Z3 < Formula
  desc "Prebuilt Z3 SMT solver binary (arm64)"
  homepage "https://github.com/Z3Prover/z3"
  url "https://github.com/Z3Prover/z3/releases/download/z3-5.3.3/z3-5.3.3-arm64-osx-13.3.zip"
  version "5.3.3"
  sha256 "6957e6c75266d7ca8fa77030e86e83d78624567dcdf34cc11f4192fdc6f93c6b"
  license "MIT"

  depends_on arch: :arm64

  def install
    bin.install "bin/z3"
    # lib.install Dir["lib/*"]
    lib.install "bin/libz3.a", "bin/libz3.dylib", "bin/libz3java.dylib"
    include.install Dir["include/*"]
    macho = MachO.open(lib/"libz3.dylib")
    macho.dylib_id = "#{opt_prefix}/lib/libz3.dylib"
    macho.write!
    system "codesign", "--force", "--sign", "-", lib/"libz3.dylib"
    system "codesign", "--force", "--sign", "-", bin/"z3"
  end

  def caveats
    <<~EOS
      Add this to your shell profile (~/.zshrc) so gems can find Z3:
        export Z3_DIR="#{opt_prefix}"
    EOS
  end

  test do
    assert_match "5.3.3", shell_output("#{bin}/z3 --version")
  end
end
