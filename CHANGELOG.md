# Changelog

All notable changes to this project are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project follows [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-11-27

### Added

- `vaultstick setup` — create a LUKS2-encrypted ext4 vault on a USB partition,
  with a safety check for USB/removable devices, an optional zero-overwrite of
  the old data, and automatic installation of the in-vault locker.
- `vaultstick unlock` / `vaultstick lock` — unlock and mount, or unmount and
  lock the vault using udisks2.
- Cached gvfs passphrase removal on lock, so the desktop asks for the password
  again on the next plug-in.
- Clickable **Lock vault** desktop launcher and a README placed inside the
  vault; uses the LUKS UUID so it survives device-name changes.
- `vaultstick status` and `vaultstick launcher` commands.
- Installer, README and MIT license.
