class LlamaCppAT9430 < Formula
  desc "LLM inference in C/C++ (prebuilt Sonoma bottle)"
  homepage "https://github.com/ggml-org/llama.cpp"
  url "https://ghcr.io/v2/homebrew/core/llama.cpp/blobs/sha256:a08abdffa47be99ba9c07cc57661ec1d0deef999aa88835cb4fb9b19be3c8026",
      using:   :curl,
      headers: ["Authorization: #{HOMEBREW_GITHUB_PACKAGES_ANONYMOUS_AUTH}",
                "Accept: application/vnd.oci.image.layer.v1.tar+gzip"]
  version "9430"
  sha256 "a08abdffa47be99ba9c07cc57661ec1d0deef999aa88835cb4fb9b19be3c8026"
  license "MIT"

  keg_only :versioned_formula

  depends_on "cmake" => :test
  depends_on arch: :arm64
  depends_on :macos
  depends_on "ggml"
  depends_on "openssl@3"

  def install
    # Bottle tarball layout: llama.cpp/9430/...
    src = Pathname.glob("*/").map { |p| Pathname(p) }.find { |p| p.directory? && p.basename.to_s != ".brew_home" }
    src ||= Pathname.glob("llama.cpp/*").find(&:directory?)
    odie "unexpected bottle layout: #{Pathname.pwd.children.map(&:to_s)}" unless src
    prefix.install src.children.reject { |p| p.basename.to_s == ".brew" }

    # Core formula was named `llama.cpp`, so pkgshare/test paths in its test
    # expect share/llama.cpp. Keep a versioned-name alias for compatibility.
    if (share/"llama.cpp").exist? && !pkgshare.exist?
      share.install_symlink "llama.cpp" => pkgshare.basename
    end
  end

  def post_install
    keg = Keg.new(prefix)
    keg.replace_placeholders_with_locations(nil)

    # This 9430 Sonoma bottle was built against ggml 0.x (libggml.0.dylib).
    # If opt/ggml points to ggml 1.x, rewrite to the installed 0.x cellar path.
    ggml0 = Formula["ggml"].installed_prefixes.map { |p| p/"lib" }.find { |lib| (lib/"libggml.0.dylib").exist? }
    return unless ggml0

    opt_ggml_lib = HOMEBREW_PREFIX/"opt/ggml/lib"
    return if (opt_ggml_lib/"libggml.0.dylib").exist?

    macho_files = Dir[prefix/"{bin,lib}/**/*"].select do |f|
      next false if File.symlink?(f) || !File.file?(f)
      File.binread(f, 4).match?(/\xCF\xFA\xED\xFE|\xCE\xFA\xED\xFE|\xCA\xFE\xBA\xBE|\xFE\xED\xFA\xCF|\xFE\xED\xFA\xCE/n)
    end
    macho_files.each do |file|
      changed = false
      ["libggml.0.dylib", "libggml-base.0.dylib"].each do |lib|
        old = "#{opt_ggml_lib}/#{lib}"
        new = "#{ggml0}/#{lib}"
        next unless File.exist?(new)

        refs = Utils.safe_popen_read("otool", "-L", file)
        next unless refs.include?(old)

        system "install_name_tool", "-change", old, new, file
        changed = true
      end
      system "codesign", "--force", "--sign", "-", file if changed
    end
  end

  test do
    (testpath/"CMakeLists.txt").write <<~CMAKE
      cmake_minimum_required(VERSION 4.0)
      project(test LANGUAGES CXX)
      set(CMAKE_CXX_STANDARD 17)
      find_package(llama REQUIRED)
      add_executable(test-sampling #{pkgshare}/test-sampling.cpp)
      target_link_libraries(test-sampling PRIVATE llama)
    CMAKE

    system "cmake", "-S", ".", "-B", "build", "-DCMAKE_PREFIX_PATH=#{prefix}", *std_cmake_args
    system "cmake", "--build", "build"
    system "./build/test-sampling"

    assert_match "Available commands", shell_output("#{bin}/llama 2>&1")

    # The test below is flaky on slower hardware.
    return if OS.mac? && Hardware::CPU.intel? && MacOS.version <= :monterey

    system bin/"llama-completion", "--hf-repo", "ggml-org/tiny-llamas",
                                   "-m", "stories260K.gguf",
                                   "-n", "400", "-p", "I", "-ngl", "0"
  end
end
