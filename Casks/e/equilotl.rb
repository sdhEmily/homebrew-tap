cask "equilotl" do
  arch arm: "arm64", intel: "x64"

  version "2.4.3"
  sha256 arm:   "0718ef3a6d739d66bf2246cd409da52e50a275411eb175415344d9440e413b8e",
         intel: "b91e2c4bfae0e863c58b4614beab4a6b73efbe7af7441cac29b67babd9318788"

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
