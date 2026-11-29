# typed: strict
# frozen_string_literal: true

require "macho"

# Prebuilt Z3 5.4.1 binaries for macOS arm64, with libraries and headers.
class Z3 < Formula
  desc "Prebuilt Z3 SMT solver binary (arm64)"
  homepage "https://github.com/Z3Prover/z3"
  url "https://github.com/Z3Prover/z3/releases/download/z3-5.4.1/z3-5.4.1-arm64-osx-13.3.zip"
  version "5.4.1"
  sha256 "a4a878121e81dfc297d027dd0b51dc4f08feb4296d6ecace42bfbc87a29d6d58"
  license "MIT"

  depends_on arch: :arm64

  def install
    bin.install "bin/z3"
    # lib.install Dir["lib/*"]
    lib.install "bin/libz3.a", "bin/libz3java.dylib"
    # LLVM's bottle links against the versioned dylib name.
    lib.install "bin/libz3.dylib" => "libz3.5.4.dylib"
    lib.install_symlink "libz3.5.4.dylib" => "libz3.dylib"
    include.install Dir["include/*"]
    macho = MachO.open(lib/"libz3.5.4.dylib")
    macho.dylib_id = "#{opt_prefix}/lib/libz3.5.4.dylib"
    macho.write!
    system "codesign", "--force", "--sign", "-", lib/"libz3.5.4.dylib"
    system "codesign", "--force", "--sign", "-", bin/"z3"
  end

  def caveats
    <<~EOS
      Add this to your shell profile (~/.zshrc) so gems can find Z3:
        export Z3_DIR="#{opt_prefix}"
    EOS
  end

  test do
    assert_match "5.4.1", shell_output("#{bin}/z3 --version")
  end
end
