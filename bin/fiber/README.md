# Install the fiber command

These scripts install the compiled `fiber` command line from the GitHub Releases of this repository, the ones tagged `fiber-v<version>`. Each release holds one archive per machine, `manifest.json` and `SHA256SUMS`. The scripts find the newest release through the public GitHub API, download the archive of your machine, check its SHA-256 against `SHA256SUMS`, and put `fiber` in `~/.fiber/bin` (`%LOCALAPPDATA%\fiber\bin` on Windows). No account or token is needed.

macOS and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/d-fiber/fiber/main/bin/fiber/install.sh | sh
```

Windows, in PowerShell:

```powershell
irm https://raw.githubusercontent.com/d-fiber/fiber/main/bin/fiber/install.ps1 | iex
```

Builds exist for macOS (Apple silicon and Intel), Linux (x64 and arm64) and Windows (x64). An archive holds `bin/fiber` and `lib/`, the native library it loads: keep the two folders side by side.

## Options

Set these variables before the script runs, such as `curl -fsSL .../install.sh | FIBER_VERSION=12.0.0 sh`:

| Variable | Default | What it does |
| --- | --- | --- |
| `FIBER_VERSION` | the newest release | Installs this version, such as `12.0.0` or `fiber-v12.0.0`, without asking the GitHub API. |
| `FIBER_HOME` | `~/.fiber`, `%LOCALAPPDATA%\fiber` | The folder that receives `bin/` and `lib/`. |
| `FIBER_REPOSITORY` | `d-fiber/fiber` | The repository whose releases are read, as `<owner>/<name>`. |
| `FIBER_DOWNLOAD_BASE` | `https://github.com/<repository>/releases/download` | Where the files of a release are downloaded from, as `<base>/fiber-v<version>/<file>`. A mirror, or a local folder as `file:///path`, works too. |
| `FIBER_API_BASE` | `https://api.github.com` | The GitHub API that lists the `fiber-v*` tags when `FIBER_VERSION` is not set. |

Without a token, GitHub answers 60 requests an hour per network. When the limit is reached, the script says when it resets; set `FIBER_VERSION` to install without asking the API.

## Install by hand

Download `fiber-<os>-<arch>.tar.gz` (`fiber-windows-x64.zip` on Windows) and `SHA256SUMS` from a release, check the archive with `sha256sum --check --ignore-missing SHA256SUMS` (or `shasum -a 256`), and unpack it into `~/.fiber`. Then add `~/.fiber/bin` to your `PATH`.

Once installed, `fiber upgrade` replaces it with the newest release the same way.
