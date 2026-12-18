cask "discord+" do
  version "0.0.428"
  sha256 "8d4d3091ba8e493935415f7bc43eebfaf5bab9315afd2416064c6323abbc13f0"

  url "https://stable.dl2.discordapp.net/distro/app/stable/osx/universal/#{version}/full.distro"
  name "Discord+"
  desc "Pre-patched voice and text chat software"
  homepage "https://discord.com/"

  livecheck do
    url "https://updates.discord.com/distributions/app/manifests/latest?channel=stable&platform=osx&arch=x64"
    strategy :json do |json|
      json.dig("full", "host_version")&.join(".")
    end
  end

  conflicts_with cask: "discord"
  depends_on formula: "equilotl-cli"
  depends_on macos: :ventura
  container type: :naked

  app "files/Discord.app"
  generated_script "patch.sh", content: <<~'SH'
    #!/bin/sh
    set -e
    stage="$1"
    equilotl="$2"
    brew="$3"
    discord="$stage/files/Discord.app"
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

    # Launch the untouched app once before modifying app.asar.
    printf 'Circumventing Quarantine\n'
    /usr/bin/xattr -dr com.apple.quarantine "$discord"
    /usr/bin/open -gj -a "$discord"
    /usr/bin/osascript -e 'quit app "Discord"'

    resources="$discord/Contents/Resources"
    "$brew" ruby - "$resources" <<'RUBY'
      require "json"
      require "digest"
      require "tmpdir"
      require "fiddle/import"
      module Compression
        extend Fiddle::Importer
        dlload "/usr/lib/libcompression.dylib"
        extern "size_t compression_decode_buffer(void*, size_t, void*, size_t, void*, int)"
      end

      root = ARGV.fetch(0)
      path = File.join(root, "build_info.json")
      info = JSON.parse(File.read(path))
      version = info.fetch("version")
      arch = RUBY_PLATFORM.start_with?("arm64") ? "arm64" : "x64"
      def fetch(url, dest)
        system("/usr/bin/curl", "-fsSL", "--proto", "=https", "--retry", "3",
               "--max-time", "180", "-o", dest, url, exception: true)
      end

      Dir.mktmpdir("discord-modules") do |tmp|
        file = File.join(tmp, "manifest.json")
        fetch("https://updates.discord.com/distributions/app/manifests/latest?channel=stable&platform=osx&arch=#{arch}", file)
        manifest = JSON.parse(File.read(file))
        check = lambda do |pkg|
          abort "Discord manifest version mismatch. Update the cask." unless pkg.fetch("host_version").join(".") == version
        end
        check.call(manifest.fetch("full"))
        modules = manifest.fetch("modules")
        %w[discord_desktop_core discord_utils discord_voice].each { |name| modules.fetch(name) }
        base = File.join(root, "standalone_modules")
        Dir.mkdir(base)
        capacity = 512 * 1024 * 1024
        buffer = Fiddle::Pointer.malloc(capacity, Fiddle::RUBY_FREE)
        modules.each do |name, entry|
          pkg = entry.fetch("full")
          check.call(pkg)
          url = pkg.fetch("url")
          abort "Invalid module" unless name.match?(/\Adiscord_[a-z0-9_]+\z/) &&
            url == "https://stable.dl2.discordapp.net/distro/app/stable/osx/universal/#{version}/#{name}/#{Integer(pkg.fetch("module_version"))}/full.distro"
          puts "Installing #{name}"
          fetch(url, file)
          abort "Checksum mismatch for #{name}" unless Digest::SHA256.file(file).hexdigest == pkg.fetch("package_sha256")
          src = File.binread(file)
          size = Compression.compression_decode_buffer(buffer, capacity, src, src.bytesize, nil, 0xB02)
          abort "Invalid or oversized #{name}" unless size.between?(1, capacity - 1)
          dest = File.join(base, name)
          Dir.mkdir(dest)
          File.binwrite(file, buffer[0, size])
          system("/usr/bin/tar", "--options", "read_concatenated_archives", "-xf", file,
                 "-C", dest, "--strip-components", "1", "files", exception: true)
          abort "Missing entry point for #{name}" unless File.file?(File.join(dest, "index.js"))
        end
      end
      info.merge!("disableUpdater" => true, "standaloneModules" => true)
      File.write(path, JSON.pretty_generate(info))
    RUBY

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
            quit:      [
              "com.hnc.Discord",
              "com.hnc.Discord.helper.Plugin",
              "com.hnc.Discord.helper.Renderer",
            ]

  zap trash: [
    "~/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments/com.hnc.discord.sfl*",
    "~/Library/Application Support/discord",
    "~/Library/Application%20Support/discord",
    "~/Library/Caches/com.hnc.Discord",
    "~/Library/Caches/com.hnc.Discord.ShipIt",
    "~/Library/Cookies/com.hnc.Discord.binarycookies",
    "~/Library/HTTPStorages/com.hnc.Discord",
    "~/Library/HTTPStorages/com.hnc.Discord.binarycookies",
    "~/Library/Preferences/ByHost/com.discord.discord.ShipIt.*.plist",
    "~/Library/Preferences/com.hnc.Discord.helper.plist",
    "~/Library/Preferences/com.hnc.Discord.plist",
    "~/Library/Saved Application State/com.hnc.Discord.savedState",
  ]
end
