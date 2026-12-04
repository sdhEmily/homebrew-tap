cask "equilotl" do
  arch arm: "arm64", intel: "x64"

  version "2.4.2"
  sha256 arm:   "e666bb30fe72ee2d65c48a6793d279f18b3bbf38bfcfb0c1a3f50bc5931cb18e",
         intel: "8a89ed41ca981fe7a10155f9c2dccb2cf0a3243959a4eb78d55a5e1699b7453a"

  url "https://github.com/Equicord/Equilotl/releases/download/v#{version}/Equilotl-#{arch}.dmg"
  name "Equilotl"
  desc "Cross platform GUI app for installing Equicord"
  homepage "https://github.com/Equicord/Equilotl"

  livecheck do
    url :homepage
    strategy :github_latest
  end

  depends_on :macos

  app "Equilotl.app"

  zap trash: "~/Library/Application Support/Equicord"
end
