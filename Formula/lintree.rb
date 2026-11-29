class Lintree < Formula
  desc "Terminal disk usage visualizer"
  homepage "https://github.com/PatchMon/lintree"
  url "https://github.com/PatchMon/lintree/archive/refs/tags/v0.2.1.tar.gz"
  sha256 "685196492070e5735d1e1c5bb2744bdbdc81395546305a81a65d935ef8579c38"
  license "MIT"
  head "https://github.com/PatchMon/lintree.git", branch: "main"

  depends_on "go" => :build

  def install
    # LDFLAGS used to strip debug info and inject versioning
    # Note: We use -s -w for smaller binaries.
    commit = build.head? ? Utils.git_short_head : "unknown"

    ldflags = %W[
      -s -w
      -X main.version=#{version}
      -X main.commit=#{commit}
      -X main.date=#{time.iso8601}
    ]

    system "go", "build", *std_go_args(ldflags: ldflags), "."
  end

  test do
    # Basic smoke test to ensure the binary runs and reports the version
    assert_match version.to_s, shell_output("#{bin}/lintree -v")
  end
end
