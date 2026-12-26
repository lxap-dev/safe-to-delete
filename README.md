# safe-to-delete

[![preopen: see what this repo runs](https://lxap-dev.github.io/preopen/site/badge.svg)](https://lxap-dev.github.io/preopen/#lxap-dev/safe-to-delete)

**Is it safe to delete `C:\Windows\Installer`? What about `WinSxS`?** This script measures the big mystery folders on your PC and tells you which ones you may delete, why, and how to do it properly.

![safe-to-delete listing large folders with a verdict](docs/demo.svg)

Disk tools show you *what* is big. Cleaners delete it for you. `safe-to-delete` **explains** it, so you can decide. It never deletes anything itself.

## Use it

Needs Windows 10 or 11. Paste this into PowerShell:

```powershell
irm https://raw.githubusercontent.com/lxap-dev/safe-to-delete/main/safe-to-delete.ps1 -OutFile "$env:TEMP\safe-to-delete.ps1"
powershell -ExecutionPolicy Bypass -File "$env:TEMP\safe-to-delete.ps1"
```

Ask about one path:

```powershell
powershell -ExecutionPolicy Bypass -File "$env:TEMP\safe-to-delete.ps1" C:\Windows\Installer
```

| Option | What it does |
| :-- | :-- |
| `-MinMB 0` | shows small folders too (default: 100 MB and up) |
| `-Json` | machine-readable output |

Run it as administrator to measure protected folders completely.

## The verdicts

| Verdict | Meaning |
| :-- | :-- |
| **YES** | You may delete the contents by hand. |
| **USE TOOL** | Can be removed, but there is a proper way, and it is shown. |
| **NO** | Deleting it breaks something. You get a safer way to free space, if there is one. |
| **UNKNOWN** | Not in the catalog. The script does not guess. |

The catalog covers Windows folders (`WinSxS`, `Installer`, `SoftwareDistribution`, `hiberfil.sys`, `Windows.old`), app data (browsers, shader caches, crash dumps) and developer caches (npm, pip, pnpm, NuGet, Gradle, Cargo, Go, Docker, WSL, Hugging Face, Ollama).

## Good to know

- Only default locations are checked. Moved caches are not found.
- `WinSxS` looks larger than it is, because Windows counts some files twice.
- Always keep a backup of files you cannot replace.

## Sources

The entries where a mistake would hurt most follow the vendor documentation:
[WinSxS](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/clean-up-the-winsxs-folder) ·
[Windows Installer cache](https://learn.microsoft.com/en-us/troubleshoot/windows-client/application-management/missing-windows-installer-cache) ·
[Windows Update files](https://learn.microsoft.com/en-us/troubleshoot/windows-client/installing-updates-features-roles/additional-resources-for-windows-update) ·
[Windows.old](https://support.microsoft.com/en-us/windows/free-up-drive-space-in-windows-85529ccb-c365-490d-b548-831022bc9b32) ·
[CBS logs](https://www.dell.com/support/kbdoc/en-ca/000201058/windows-cbs-logs-taking-up-too-much-disk-space-due-to-compression-failures) ·
[NuGet](https://learn.microsoft.com/en-us/nuget/consume-packages/managing-the-global-packages-and-cache-folders) ·
[Hugging Face](https://huggingface.co/docs/huggingface_hub/main/package_reference/cli)

The other entries are based on general knowledge of these tools. If one is wrong, please open an issue.

## Contributing

Is a folder missing? Add one line to `Get-Catalog` with a verdict, a reason and the proper way to clean it, plus a source in your pull request. Run the tests with `.\tests\run.ps1`.

[MIT](LICENSE) · made by [Lxap](https://github.com/lxap-dev)
