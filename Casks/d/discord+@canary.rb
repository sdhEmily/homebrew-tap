cask "discord+@canary" do
  version "0.0.1675"
  sha256 "1b2f8e924e5159aede136f2c95c260f6d3d7c1891fdd1d5d2a17fa7d9b1214a1"

  url "https://canary.dl2.discordapp.net/distro/app/canary/osx/universal/#{version}/full.distro"
  name "Discord+ Canary"
  desc "Pre-patched voice and text chat software"
  homepage "https://canary.discord.com/"

  livecheck do
    url "https://updates.discord.com/distributions/app/manifests/latest?channel=canary&platform=osx&arch=x64"
    strategy :json do |json|
      json.dig("full", "host_version")&.join(".")
    end
  end

  conflicts_with cask: "discord@canary"
  depends_on formula: "equilotl-cli"
  depends_on macos: :ventura
  container type: :naked

  app "files/Discord Canary.app"
  generated_script "patch.sh", content: <<~'SH'
    #!/bin/sh
    set -e
    stage="$1"
    equilotl="$2"
    brew="$3"
    discord="$stage/files/Discord Canary.app"
    printf 'Decompressing Discord\n'

    "$brew" ruby -e '
      require "fiddle/import"

      module Compression
        extend Fiddle::Importer
        dlload "/usr/lib/libcompression.dylib"
        extern "size_t compression_decode_buffer(void*, size_t, void*, size_t, void*, int)"
      end

      src = File.binread(ARGV[0])
      capacity = 1024 * 1024 * 1024
      dst = Fiddle::Pointer.malloc(capacity, Fiddle::RUBY_FREE)

      size = Compression.compression_decode_buffer(
        dst, capacity, src, src.bytesize, nil, 0xB02
      )

      abort "Brotli decompression failed" if size == 0
      abort "Output buffer too small" if size == capacity

      File.open(ARGV[1], "wb") do |file|
        offset = 0
        while offset < size
          length = [8 * 1024 * 1024, size - offset].min
          file.write(dst[offset, length])
          offset += length
        end
      end

      puts "Decompressed #{src.bytesize} to #{size} bytes"
    ' "$stage/full.distro" "$stage/full.tar"

    printf 'Extracting Discord\n'

    /usr/bin/tar --options read_concatenated_archives \
      -xf "$stage/full.tar" -C "$stage"

    /bin/rm -f "$stage/full.tar" "$stage/full.distro"

    if [ ! -f "$discord/Contents/Resources/app.asar" ]; then
      printf 'ERROR: Full Discord application not found\n' >&2
      exit 1
    fi

    printf 'Disabling Host Updates\n'

    "$brew" ruby -e '
      require "json"
      require "fileutils"

      path = File.expand_path(
        "~/Library/Application Support/discordcanary/settings.json"
      )

      FileUtils.mkdir_p(File.dirname(path))

      settings = File.exist?(path) ? JSON.parse(File.read(path)) : {}
      settings["SKIP_HOST_UPDATE"] = true

      File.write(path, JSON.pretty_generate(settings))
    '

    printf 'Circumventing Quarantine\n'
    /usr/bin/xattr -dr com.apple.quarantine "$discord"
    /usr/bin/open -gj -a "$discord"
    /usr/bin/osascript -e 'quit app "Discord Canary"'

    # OpenAsar is broken
    #printf 'Installing OpenAsar\n'
    #"$equilotl" -install-openasar -location "$discord"

    printf 'Installing Equicord\n'
    "$equilotl" -install -location "$discord"
  SH
  installer script: {
    executable: "patch.sh",
    args:       [
      staged_path.to_s,
      (formula_opt_bin("equilotl-cli")/"equilotl").to_s,
      "#{HOMEBREW_PREFIX}/bin/brew",
    ],
  }

  uninstall launchctl: "com.discord.discord.ShipIt",
            quit:      "com.hnc.DiscordCanary"

  zap trash: [
    "~/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments/com.hnc.discordcanary.sfl*",
    "~/Library/Application Support/discordcanary",
    "~/Library/Caches/com.hnc.DiscordCanary",
    "~/Library/Caches/com.hnc.DiscordCanary.ShipIt",
    "~/Library/Cookies/com.hnc.DiscordCanary.binarycookies",
    "~/Library/Preferences/com.hnc.DiscordCanary.helper.plist",
    "~/Library/Preferences/com.hnc.DiscordCanary.plist",
    "~/Library/Saved Application State/com.hnc.DiscordCanary.savedState",
  ]
end
