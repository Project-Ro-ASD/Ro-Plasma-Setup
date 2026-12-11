# Ro-Plasma-Setup

Ro-ASD-specific first-boot presentation and extensions for KDE Plasma Setup.
Upstream owns account creation, authentication, session handling and completion.

PR-01 defines the architecture. PR-02 adds an isolated development test harness;
there are no production Ro pages or replacement wizard. PR-03 moves from add-on
pages to a patched rebuild of Fedora's plasma-setup 6.8.4.

- [Architecture decision and implementation gates](docs/ARCHITECTURE-PR-01.md)
- [PR-03 architecture: Ro rebuild of plasma-setup 6.8.4](docs/ARCHITECTURE-PR-03.md)
- [Source findings and reproduction](docs/RESEARCH-PR-01.md)
- [Pinned research baseline (6.8.4)](docs/research/baseline-2026-12-08.json)
- [Historical 6.8.2 baseline](docs/research/baseline-2026-11-03.json)
- [Historical PR-01 baseline (6.7.5)](docs/research/baseline-2026-10-09.json)
- [Development harness, environment and test commands](docs/DEVELOPMENT-HARNESS.md)
- [PR-02 validation report](docs/validation/PR-02.md)
- [PR-03 validation report](docs/validation/PR-03.md)
- [6.8.4 repin validation report](docs/validation/REPIN-6.8.4.md)
- [6.8.2 repin validation report](docs/validation/REPIN-6.8.2.md)

The proposal was written against `plasma-setup-6.7.5-1.fc44`; the research and
test baseline is now pinned to Fedora 44's `plasma-setup-6.8.4-1.fc44` (see the
repin report). It recommends a
separate customization package using documented KPackage pages first. Further
branding requires small upstream presentation hooks. The installer seed remains
`/var/lib/ro-asd/firstboot/installer-seed-v1.json`.

## Release

Tags use `v<Version>-<Release>` without `%{?dist}`, matching the spec, for
example `v6.8.4-1.ro3`. Pushing such a tag builds the Fedora 44 x86_64 RPMs
(plasma-setup, ro-plasma-setup-pages) plus the SRPM and publishes the release that the
Ro-Infrastructure pipeline (packages.ro-asd.org) takes.
The repository must have immutable releases enabled.
