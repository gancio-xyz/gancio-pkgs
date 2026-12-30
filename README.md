# gancio-pkgs

Packages for **gancio**, our own Linux for the Lenovo TB-X306X tablet (aarch64).

Every package is built from the official sources (sha256 checked), statically
linked (musl), for `aarch64`. On the tablet: `pkg install NAME` (`man pkg`).

| Package | Version | What |
|---|---|---|
| htop | 3.3.0 | interactive process viewer |
| jq | 1.7.1 | command-line JSON processor |
| rsync | 3.3.0 | fast file copying, local and over ssh |
| ripgrep | 14.1.1 | `rg`: very fast recursive search |
| git | 2.47.1 | version control (https and ssh) |
| mosh | 1.4.0 | `mosh-client`: ssh that survives sleep and network changes |
| curl | 8.11.1 | transfer data from URLs (https, certificate checks) |
| neovim | 0.10.3 | `nvim`: modern vim editor |
| bash | 5.2.37 | GNU bash shell |
| tailscale | 1.106.6 | reach your own computers from anywhere (small build: no DNS, ssh server, file sharing, logs) |
| claude-code | installer | downloads the official Claude Code build from Anthropic and checks its sha256 |

## How it works
- `pkgs/NAME/recipe`: version, source URL + sha256, build steps (`build.sh NAME`, Alpine aarch64 container)
- `publish.sh`: writes `index.txt` (name, version, file, sha256, size, description),
  signs it with ed25519 (`index.txt.sig`) and uploads everything to the
  [`packages` release](https://github.com/gancio-xyz/gancio-pkgs/releases/tag/packages),
  together with the original source archives.
- The tablet checks the index signature with the public key built into the gancio
  image, then the sha256 of every download.

Licenses: those of the original projects (`share/licenses/NAME` inside each package).
Claude Code is not open source: this repository only contains its installer script.
