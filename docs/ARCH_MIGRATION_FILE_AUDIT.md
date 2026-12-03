# Arch migration file audit and follow-up

The original engineering audit is **`~/code/reports/arch-workstation-audit-2026-12-03.md`**, outside Git. It describes the machine and checkout at the time of inspection. This page records what changed afterward; it does not replace the original evidence or certify a rebuild.

For current instructions use the [Arch rebuild guide](ARCH_REBUILD_GUIDE.md), [verification checklist](ARCH_REBUILD_VERIFICATION.md), or [Fedora fallback notes](Software_Inventory_Fedora_Arch.md#fedora-fallback).

## Findings reconciled with the 2026-12-03 working tree

| Original finding | Current implementation or evidence | Remaining limit |
|---|---|---|
| C1 — incomplete clone | [Deployment manifest](../install.sh) checks required files, supports a dry run, and stages replacements. | The new manifest and many inputs are still working-tree changes; `5487ef4` cannot reproduce them. No clean-clone acceptance test. |
| C2 — missing locker config | The [Hyprlock theme](../.config/hypr/hyprlock.conf) is present. The user verified password unlock, 10-minute lock, 15-minute display shutdown and 30-minute suspend/resume on December 3. | Repeat the power tests on each rebuild. |
| C3 — disk roles | The guide identifies the Arch, Fedora and backup drives by role and hardware. The Seagate holds backups. | Re-identify by UUID/PARTUUID and mounts before each rebuild. |
| H1 — chooser deployment | The [wrapper](../.config/xdg-desktop-portal-termfilechooser/filechooser-wrapper.sh) and [settings](../.config/xdg-desktop-portal-termfilechooser/config) match the live copies; Arch deploys them individually. Its [package profile](../bin/install-packages-arch.sh) includes Zenity and the AUR backend. The user verified browser uploads, graphical Save As and a ZIP download. | Test remaining chooser cases, including cancellation and overwrite. |
| H2 — backup coverage | [Arch Restic](../bin/backup-arch-restic.sh), [KeePassXC copies](../bin/backup-keepassxc.sh), and [user units](../systemd/user/) are now in the working tree. The Arch script selects the portal and Fcitx5 directories when present. | Enrollment, mount identity and enabling timers are manual; the scheduled Arch job has no SQL dump, broad project backup, prune or failure alert. An isolated restore is still owed. |
| H3 — missing sequence | The guide connects package profiles, [pinned shell dependencies](../bin/install-shell-dependencies.sh), deployment, host login, account enrollment and restore. OpenCode comes from `extra`; F19 now has [its helper](../bin/screenshot) and ksnip. | OS/EFI/storage, secrets, development data and hardware tests remain separate. |
| H4 — Fedora conflicts | Fedora now selects [legacy idle](../.config/hypr/hypridle-fedora.conf), [GTK FileChooser](../.config/xdg-desktop-portal/hyprland-portals-fedora.conf), native Brave commands and [revised RPM names](../bin/install-packages-fedora.sh). | Verify the target Fedora release, package sources, Flatpak installation scope and duplicate Super+E/Super+V/mouse binds on Fedora. |

Other audit items: the Arch DPMS/scratch shortcuts now use Lua dispatchers; the text/image clipboard watchers are configured for a shared 500-item history. The checkout has a `.gitignore` for many backup/private artifacts. Neither change verifies real clipboard behavior or makes untracked data safe to share. In particular, `bin/get_opencode_report` still defaults to the older `/tmp/opencode-reports` layout and can copy tracked **and untracked** diffs to the clipboard. Do not treat it as an automatic export of a private audit.

Host-specific wallpaper/connector paths, workspace fallback to `$HOME` when project directories are missing, PHP/MySQL runtime choice, font fallbacks, Fedora third-party repo reruns and the side effects of the offline inventory helper remain relevant. A marker in Lua or a successful package transaction is not an end-to-end test.

## Earlier file scan

The preliminary filename/keyword scan covered four Markdown files and five scripts. Its leads included `.config/hypr/startup.sh` (legacy, not the Arch startup path) and `bin/inventory-fedora-from-arch.sh` (an offline inventory tool, not a rebuild step). The [dated handoff](ARCH_MIGRATION_HANDOFF_2026-12-03.md) and [original reconciliation brief](ARCH_REBUILD_AGENT_TASK.md) preserve that context.
