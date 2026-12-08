# Repin validation: plasma-setup 6.8.2 to 6.8.4 (2026-12-08)

Target: Fedora 44 x86_64, `plasma-setup-6.8.4-1.fc44` (replaces
`plasma-setup-6.8.2-1.fc44`). Upstream tag `v6.8.4`, commit
`b021fac5b1a67a2f44698d6e14e2cbf6aa33f8d5`.

The executable baseline is [`tests/baseline.json`](../../tests/baseline.json),
backed by the new [research baseline](../research/baseline-2026-12-08.json). The
[6.8.2 baseline](../research/baseline-2026-11-03.json) and its
[validation report](REPIN-6.8.2.md) are unchanged and kept as the historical
record; the test suite checks their digests. Source positions below are for the
6.8.4 archive.

## How the pins were produced

- Binary and source RPMs were downloaded from Koji (same URL layout as the
  previous repins) and hashed. The SRPM payload was extracted; the archive was
  unpacked; both Fedora patches were applied to an analysis copy in spec order.
- The critical source files and all eight installed page `main.qml` files were
  hashed from the patched tree and the binary RPM payload respectively, using
  the same method as `REPIN-6.8.2.md`.
- Hashes pin bytes; they do not assert RPM or GPG signature trust, and the
  detached archive signature is still not verified.

| Artifact | SHA-256 |
| --- | --- |
| Source RPM (Koji) | `ee8773d725060a33cfe0c5ea830d7940ca6da9b818246a7c7506da225a4b872b` |
| x86_64 RPM (Koji) | `5612d1f1cd36714d269ced2786a9e65c28c9c1cdf2643bfc6f57efc91bd13e75` |
| Upstream archive from SRPM | `5184f6f0e7f813832b317801847eff98b7ea1cdcd70654263bd0869a331fda96` |
| Archive detached signature from SRPM | `b38115cd214b53b11355f1dbff075b3c1674e03038f8c241badbf6bbdea337b5` |
| Fedora wallpaper patch | `d8062c5f94a140c51fc381e7cf8a955ab5c9203d688de9c96e2d7dfbf20d83ad` |
| Fedora look-and-feel patch | `62a13a7b44f695b62e8334a67eb7aaf160b57d042c40a75730286aee67c74ab0` |
| Fedora spec | `53291ff5a807a1223efe785b245e9ac138f3f5d578e0a7be6afbcbe8e4e984aa` |

## What changed between 6.8.2 and 6.8.4

Among the files Ro patches, only one line differs. In `src/qml/Wizard.qml:229`
the step card radius changed from `Kirigami.Units.cornerRadius + 8` to
`Kirigami.Units.cornerRadius`. The Ro shell replaces that card container
anyway, so the change does not affect the Ro presentation. The regenerated Ro
patch for the shell carries the new upstream context.

Fedora's two patches (`plasma-setup-load-default-wallpaper.patch` and
`plasma-setup-select-fedora-lookandfeel.patch`) are byte-identical to 6.8.2;
their digests in the table above are unchanged. The Fedora spec differs only in
`Version:` and the changelog (upstream's 6.8.3 and 6.8.4 entries plus the Ro
`6.8.4-1.ro1` entry). All nine Ro patches apply to the 6.8.4 tarball at fuzz 0,
as checked by `tests/check-patches.sh`.

## What this validation does not claim

This repin was done at a smaller scale than the 6.8.2 repin. Only the pins,
artifact hashes, patch application and the single upstream change above were
re-checked. A full re-verification of every finding in `REPIN-6.8.2.md`
(behavior, page weights, loader, theme detection, container load) was **not**
repeated. The historical 6.8.2 report remains the reference for those findings.

## Commands

`python3 -m unittest discover -s tests` and
`PLASMA_SETUP_SOURCE=<extracted 6.8.4 tree> bash tests/check-patches.sh` pass. `python3 tools/harness.py prepare --cache <dir>` downloads and verifies
the Koji artifacts, SRPM payload and critical sources. No container build was
run for this repin.
