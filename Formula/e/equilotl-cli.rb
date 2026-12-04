class EquilotlCli < Formula
  desc "Cross platform CLI app for installing Equicord"
  homepage "https://github.com/Equicord/Equilotl"

  url "https://github.com/Equicord/Equilotl/releases/download/v2.4.3/EquilotlCli-universal"
  sha256 "f254c3cf1bc1995db76d2305e0fb9c42dea4cb6f5d572371bf2c79bb824091b1"

  livecheck do
    url :stable
    strategy :github_latest
  end

  def install
    bin.install Dir["*"].first => "equilotl"
  end

  test do
    assert_predicate bin/"equilotl", :executable?
  end
end
