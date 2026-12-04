class EquilotlCli < Formula
  desc "Cross platform CLI app for installing Equicord"
  homepage "https://github.com/Equicord/Equilotl"

  url "https://github.com/Equicord/Equilotl/releases/download/v2.4.2/EquilotlCli-universal"
  sha256 "3c369370fce5d19bb63bffb304589b22839bfd9a135cdf27928b594ef2c42db9"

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
