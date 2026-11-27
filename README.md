# Vaultstick

**A password-protected USB vault for Linux.**

Vaultstick turns a USB partition into a LUKS2-encrypted ext4 vault. While the
stick is locked, its contents are unreadable without the passphrase. Plug it
in and your desktop asks for the password; a clickable **Lock vault** launcher
inside the vault unmounts and locks it before you unplug.

No cloud. No account. Just your USB stick, one passphrase, and standard Linux
encryption.

---

## Features

- **Whole-partition encryption** with LUKS2 (AES-XTS, argon2id by default).
- **Filesystem inside the encryption** (ext4), so file names and contents are
  hidden together.
- **Old data overwritten first** — the setup wipes the partition with zeros
  before creating the vault, so previously deleted files don't remain readable
  in plaintext outside the encrypted area.
- **Password prompt on plug-in** on desktops with udisks2 integration
  (GNOME Files, XFCE/Thunar, and similar).
- **Clickable "Lock vault" launcher** placed inside the vault: it unmounts,
  locks the encryption, and clears the passphrase cached by the desktop
  keyring, so the next plug-in asks for the password again.
- **Works even if the device name changes**: the launcher targets the vault by
  its LUKS UUID, and the CLI can find it by label.
- **Safe defaults**: refuses to run setup on non-USB or non-removable disks,
  and requires you to type `ERASE`.

## How it works

```
USB partition /dev/sdX1
└── LUKS2 container (password → encryption key)
    └── ext4 filesystem (label: vault)
        └── your files + "Lock vault" + README
```

When locked, the partition shows up as `crypto_LUKS` and contains no readable
files. Unlocking goes through `udisks2`, which is what asks your desktop for
the passphrase and mounts the filesystem under `/run/media/<user>/vault`.

## Requirements

- Linux (tested on Kali Linux XFCE with Thunar 4.20).
- `cryptsetup`, `e2fsprogs` (`mkfs.ext4`), `util-linux` (`lsblk`, `mount`),
  `udisks2`.
- A desktop with udisks2 integration for the automatic password prompt.
  Without one, `vaultstick unlock` still works from a terminal.
- Optional: `python3-gi` + `libsecret` to clear the cached passphrase from the
  desktop keyring, and `notify-send` for notifications.

**Not supported:** Windows and macOS (they cannot read LUKS without extra
software). For cross-platform encrypted sticks, consider VeraCrypt instead.

## Installation

```bash
git clone https://github.com/pr0xy-8L4d3/vaultstick.git
cd vaultstick
./install.sh
```

This installs `vaultstick` to `~/.local/bin`. Make sure that directory is in
your `PATH`.

For a system-wide install:

```bash
sudo ./install.sh --prefix /usr/local
```

## Creating a vault

> **Warning:** setup permanently erases the target partition.
> Double-check the device name first.

1. Plug the USB stick in and identify its partition:

   ```bash
   lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS,MODEL
   ```

   You want a partition such as `/dev/sdb1` (not the whole disk `/dev/sdb`).
   If the stick has no partition yet, create one first, e.g. with
   `sudo fdisk /dev/sdb`.

2. Create the vault (the CLI path is expanded before `sudo`, so `sudo` finds
   it even when `~/.local/bin` is not in root's `PATH`):

   ```bash
   sudo "$(command -v vaultstick)" setup /dev/sdb1
   ```

3. Read the warning, type `ERASE`, then choose a strong passphrase when asked.
   You will enter it twice for the container and once more to create the
   filesystem.

4. The script creates the LUKS2 container, formats ext4 inside it, makes the
   filesystem root writable by your user, and installs the **Lock vault**
   launcher and a short README into the vault.

What happens during setup:

| Step | Action |
|------|--------|
| 1 | Overwrites the whole partition with zeros (10–60 minutes) |
| 2 | Creates the LUKS2 container with your passphrase |
| 3 | Creates the ext4 filesystem inside it and installs the locker + README |
| 4 | Verifies the header and prints a summary |

### Setup options

| Option | Meaning |
|--------|---------|
| `--label NAME` | LUKS and filesystem label (default `vault`, max 16 chars) |
| `--owner USER` | Owner of the vault's files (default: the user who ran `sudo`) |
| `--skip-wipe` | Skip the zero-overwrite step — only if it already completed |
| `--no-launcher` | Do not install the in-vault locker/README |

## Everyday use

1. **Plug in** the stick. Your desktop should ask for the passphrase
   ("Encryption passphrase for …"). Enter it; the vault opens at
   `/run/media/<user>/vault`.
2. **Use it** like a normal folder.
3. **Before unplugging**, double-click **Lock vault** inside the vault.
   If your file manager warns that the launcher is untrusted, choose
   **Launch Anyway**. Wait for the *"Vault locked"* notification.
4. Unplug the stick.

If the automatic password dialog doesn't appear, unlock from a terminal:

```bash
vaultstick unlock
```

and lock from a terminal:

```bash
vaultstick lock
```

> **Never unplug the stick while the vault is unlocked or files are open.**
> If you only unmount it without locking, the encryption stays open, and the
> desktop may reuse the cached passphrase on the next plug-in instead of
> asking again. `vaultstick lock` clears that cache.

## Commands

| Command | What it does | Privileges |
|---------|--------------|------------|
| `vaultstick setup <device>` | Create a new vault (erases the partition) | `sudo` |
| `vaultstick unlock [device]` | Unlock and mount the vault | your user |
| `vaultstick lock [device]` | Unmount, lock, clear cached passphrase | your user |
| `vaultstick status [device]` | Show locked/unlocked/mounted state | your user |
| `vaultstick launcher [device]` | (Re)install the "Lock vault" launcher inside the unlocked vault | your user (or `sudo` once if not writable) |
| `vaultstick help` | Show help | — |
| `vaultstick version` | Show version | — |

Without a device argument, Vaultstick looks for a LUKS volume labeled `vault`
(or the value of `VAULTSTICK_LABEL`). With several matches, it asks you to pass
the device explicitly.

## Multiple vaults and custom labels

Create a second vault with its own label:

```bash
sudo "$(command -v vaultstick)" setup /dev/sdc1 --label work
```

Then address it by label or device:

```bash
VAULTSTICK_LABEL=work vaultstick status
vaultstick unlock /dev/sdc1
```

The in-vault launcher embeds the LUKS UUID, so it always targets the right
vault regardless of labels or `/dev/sdX` renumbering.

## Security notes

**What it protects:** data at rest. If the stick is lost or stolen while
locked, the contents are not readable without the passphrase.

**What it does not protect against:**

- Malware, a keylogger, or someone using your account while the vault is
  unlocked and mounted.
- Someone who knows or guesses your passphrase.
- Weak passphrases. Use several random words or a long random string.
- Forensic recovery of old data on flash media. Overwriting the partition
  removes the normal copies of old files, but flash controllers use wear
  leveling and may keep data in spare cells. For high-assurance disposal,
  use a new stick or your drive's secure-erase feature.
- Hardware attacks on the USB controller or your PC.

**There is no recovery.** If you forget the passphrase, the data is
permanently unreadable. Store the passphrase in a password manager.

**Back up the LUKS header** so a corrupted header does not destroy the vault:

```bash
sudo cryptsetup luksHeaderBackup /dev/sdX1 --header-backup-file vaultstick-header.img
```

Keep that file somewhere safe (it does not contain your files, but it contains
the encrypted key material and KDF salts). Restore it only if necessary:

```bash
sudo cryptsetup luksHeaderRestore /dev/sdX1 --header-backup-file vaultstick-header.img
```

**Change the passphrase** at any time:

```bash
sudo cryptsetup luksChangeKey /dev/sdX1
```

You will be asked for the current passphrase, then the new one.

## FAQ

**The vault folder looks empty / my new file doesn't appear.**
Refresh the file manager (`F5`) or open a fresh window. After a lock/unlock
cycle, an old window can show a stale listing even though the files are there.

**"Lock vault" says the vault is in use / cannot unmount.**
Close the file manager window showing the vault and any editor with vault
files open. The launcher retries for 30 seconds; then run `vaultstick lock`
from a terminal. Lock attempts are logged to
`~/.local/state/vaultstick/lock.log`.

**The password is not asked on the next plug-in.**
The vault was probably still unlocked, or the desktop kept the passphrase in
the keyring. Always use **Lock vault** / `vaultstick lock` before unplugging.
Vaultstick deletes the cached keyring entry when it locks.

**I see a `lost+found` directory.**
That is normal for an ext4 filesystem. Leave it alone.

**Can I use the stick on another Linux computer?**
Yes. The desktop should offer to unlock it, or use your file manager's unlock
dialog (e.g. GNOME Disks) or `udisksctl unlock -b /dev/sdX1`. The launcher and
README inside the vault reference this computer's `vaultstick` path; run
`vaultstick launcher` after unlocking on the other machine to refresh them.
Files are owned by the UID that was used at setup; if the other machine uses a
different UID, change ownership after unlocking (`sudo chown -R you: /run/media/you/vault`).

**Can I resize or add partitions later?**
Not while it is a LUKS container — the whole partition is the container.
Copy the data out, recreate, and copy it back.

**Does it work on Windows or macOS?**
No. LUKS is a Linux format. Use VeraCrypt if you need those systems.

## Uninstall

```bash
rm ~/.local/bin/vaultstick
```

Existing vaults keep working; you can still unlock them with your desktop's
LUKS dialog, GNOME Disks, or `cryptsetup`/`udisksctl`. The in-vault launcher
will no longer find the CLI; remove it and the vaultstick README from the
unlocked vault if you like.

## License

MIT — see [LICENSE](LICENSE).

## Disclaimer

This software performs destructive disk operations. It is provided as-is,
without warranty of any kind. You are responsible for choosing the correct
device and for keeping your passphrase and backups safe. Read the script
before running it, especially if your data matters.
