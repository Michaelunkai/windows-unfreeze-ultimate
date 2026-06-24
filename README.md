# windows-unfreeze-ultimate

Single-file Windows recovery launcher for this machine's June 24, 2026 freeze pattern.

## Main launcher

- `windows-unfreeze-ultimate.cmd`

## What it does

- Disables the known re-entry scheduled tasks tied to Hermes and the earlier Codex power-plan hardening.
- Stops Hermes tray and Codex WSL watcher relaunchers.
- Shuts down WSL, WSLg client processes, and asks Docker Desktop to shut down.
- Reapplies conservative graphics timeout settings and disables hardware-accelerated GPU scheduling via `HwSchMode=1`.
- Best-effort disables the known Windows Update Orchestrator tasks involved in the same freeze window.
- Attempts to switch Docker, WSL, and update-related services to manual start and stop them.
- Prints a final verification summary.

## Usage

Normal run:

```cmd
F:\study\Windows\System\Administration\Maintenance\Repair\PowerShell\Automation\windows-unfreeze-ultimate\windows-unfreeze-ultimate.cmd
```

Dry self-check:

```cmd
F:\study\Windows\System\Administration\Maintenance\Repair\PowerShell\Automation\windows-unfreeze-ultimate\windows-unfreeze-ultimate.cmd --selftest
```

## Notes

- The script self-elevates when needed.
- Some system-owned tasks or services can still resist changes depending on current Windows protection state.
- Verification is based on the live machine state after the run, not just file creation.
