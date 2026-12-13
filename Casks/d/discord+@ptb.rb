cask "discord+@ptb" do
  version "0.0.278"
  sha256 "9eead2fbe0dc279e25e971c64caa76ef969ff1479ef598ef1ccc406dab136036"

  url "https://ptb.dl2.discordapp.net/distro/app/ptb/osx/universal/#{version}/full.distro"
  name "Discord+ PTB"
  desc "Pre-patched voice and text chat software"
  homepage "https://discord.com/"

  livecheck do
    url "https://updates.discord.com/distributions/app/manifests/latest?channel=ptb&platform=osx&arch=x64"
    strategy :json do |json|
      json.dig("full", "host_version")&.join(".")
    end
  end

  conflicts_with cask: "discord@ptb"
  depends_on formula: "equilotl-cli"
  depends_on macos: :ventura
  container type: :naked

  app "files/Discord PTB.app"
  generated_script "patch.sh", content: <<~'SH'
    #!/bin/sh
    set -e
    stage="$1"
    equilotl="$2"
    brew="$3"
    discord="$stage/files/Discord PTB.app"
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
        "~/Library/Application Support/discordptb/settings.json"
      )

      FileUtils.mkdir_p(File.dirname(path))

      settings = File.exist?(path) ? JSON.parse(File.read(path)) : {}
      settings["SKIP_HOST_UPDATE"] = true

      File.write(path, JSON.pretty_generate(settings))
    '

    printf 'Circumventing Quarantine\n'
    /usr/bin/xattr -dr com.apple.quarantine "$discord"
    /usr/bin/open -gj -a "$discord"
    /usr/bin/osascript -e 'quit app "Discord PTB"'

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
            quit:      "com.hnc.DiscordPTB"

  zap trash: [
    "~/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments/com.hnc.discordptb.sfl*",
    "~/Library/Application Support/com.hnc.DiscordPTB.ShipIt",
    "~/Library/Application Support/discordptb",
    "~/Library/Caches/com.hnc.DiscordPTB",
    "~/Library/Preferences/com.hnc.DiscordPTB.plist",
    "~/Library/Saved Application State/com.hnc.DiscordPTB.savedState",
  ]
end
