cask "k3n0s" do
  version "0.0.1"
  sha256 "02daf2e224ed0fcbaa237363b2c9378cdd39acba958f1d82457f7fba2e17d2a1"

  url "https://github.com/Max-D-Hollow/K3n0sOS/releases/download/v#{version}/K3n0sOS-#{version}-arm64.dmg",
      verified: "github.com/Max-D-Hollow/K3n0sOS/"
  name "K3n0sOS"
  desc "Arch Linux con Hyprland en una máquina virtual lista para usar"
  homepage "https://github.com/Max-D-Hollow/K3n0sOS"

  depends_on arch: :arm64
  depends_on macos: ">= :ventura"

  app "K3n0sOS.app"
end
