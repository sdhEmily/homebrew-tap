cask "azahar" do
  arch arm: "arm64", intel: "x86_64"

  version "2127.1.1"
  sha256 arm:   "d5f8642611be4c6cdff71b77f865ed2bbfca0fff4334df710db90e613edeb67c",
         intel: "046ebb3c601f41c480b054c3810768e515f11c6dd3af9d2d968fc3a18a289017"

  url "https://github.com/azahar-emu/azahar/releases/download/#{version}/azahar-macos-#{arch}-#{version}.zip"
  name "Azahar"
  desc "Open source Nintendo 3DS emulator"
  homepage "https://github.com/azahar-emu/azahar"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates true
  depends_on macos: :ventura

  app "azahar-macos-#{arch}-#{version}/Azahar.app"

  zap trash: "~/Library/Application Support/Azahar"
end
