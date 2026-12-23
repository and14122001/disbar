cask "disbar" do
  version "1.7.0"
  sha256 "60f4371fe2717c90e30e38bf9406d3fbe6309c2ae0ebb8c7b2d2fa5b78700998"

  url "https://github.com/stuible/disbar/releases/download/v#{version}/Disbar-#{version}.zip"
  name "Disbar"
  desc "Hides the macOS Protection Override Live Activity and menu bar icon"
  homepage "https://github.com/stuible/disbar"

  depends_on macos: :golden_gate
  depends_on arch: :arm64

  auto_updates true

  app "Disbar.app"

  # Older binaries would launch the GUI and wait forever on --restore.
  if version.to_s == "1.3.3"
    uninstall quit: "com.stuible.Disbar"
  else
    uninstall quit:   "com.stuible.Disbar",
              script: {
                # Launch through LaunchServices so macOS checks Disbar's own file access, not
                # the terminal's. If the restore still fails, uninstall anyway; the saved originals
                # are kept for a reinstall's in-app Uninstall.
                executable:   "/usr/bin/open",
                args:         ["-W", "-n", "-a", "#{appdir}/Disbar.app", "--args", "--restore"],
                sudo:         false,
                must_succeed: false,
              }
  end

  zap trash: [
    "~/Library/Preferences/com.stuible.Disbar.plist",
    "~/Library/Caches/com.stuible.Disbar",
    "~/Library/HTTPStorages/com.stuible.Disbar",
  ]
end
