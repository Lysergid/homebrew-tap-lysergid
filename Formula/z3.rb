# typed: strict
# frozen_string_literal: true

require "macho"

# Prebuilt Z3 5.3.3 binaries for macOS arm64, with libraries and headers.
class Z3Prebuilt < Formula
  desc "Prebuilt Z3 SMT solver binary (arm64)"
  homepage "https://github.com/Z3Prover/z3"
  url "https://github.com/Z3Prover/z3/releases/download/z3-5.3.3/z3-5.3.3-arm64-osx-13.3.zip"
  version "5.3.3"
  sha256 "6957e6c75266d7ca8fa77030e86e83d78624567dcdf34cc11f4192fdc6f93c6b"
  license "MIT"

  depends_on arch: :arm64

  def install
    bin.install "bin/z3"
    lib.install Dir["lib/*"]
    include.install Dir["include/*"]
    system "codesign", "--force", "--sign", "-", bin/"z3"
    macho = MachO.open(lib/"libz3.dylib")
    macho.dylib_id = "#{opt_prefix}/lib/libz3.dylib"    
    macho.write!
  end

  system "install_name_tool", "-id", "#{opt_lib}/libz3.dylib", lib/"libz3.dylib"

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
