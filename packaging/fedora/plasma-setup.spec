# SPDX-FileCopyrightText: Project Ro-ASD
# SPDX-License-Identifier: GPL-2.0-or-later
# Ro rebuild of Fedora's plasma-setup 6.8.2
# This spec installs the RoSetup Qt Quick Controls style to
# %{_datadir}/ro-plasma-setup/qml/RoSetup

%global ro_release 1.ro1

Name:           plasma-setup
Version:        6.8.2
Release:        %{ro_release}%{?dist}
Summary:        Initial setup wizard for KDE Plasma

License:        GPL-2.0-or-later AND LGPL-2.1-or-later
URL:            https://invent.kde.org/plasma/plasma-setup
Source0:        https://download.kde.org/stable/plasma/6.8.2/plasma-setup-6.8.2.tar.xz
# Patch0001: Ro wizard shell (src/CMakeLists.txt, src/qml/Wizard.qml, src/qml/ro/*.qml)
Patch0001:      0001-ro-wizard-shell.patch
# Patch0002: Ro landing backdrop (src/qml/LandingComponent.qml) - may not exist yet
Patch0002:      0002-ro-landing-backdrop.patch
# Patch0003: Ro controls style hook (src/main.cpp)
Patch0003:      0003-ro-controls-style.patch
# Patch0004: Ro account/hostname layout (modules/account/contents/ui/main.qml, modules/hostname/contents/ui/main.qml)
Patch0004:      0004-ro-account-hostname-layout.patch
# Source1: RoSetup style module (qmldir, TextField.qml, Switch.qml)
# Packaged as a tarball to keep the spec clean; generated from style/RoSetup/
Source1:        ro-setup-style-%{version}.tar.xz

BuildRequires:  cmake
BuildRequires:  extra-cmake-modules
BuildRequires:  gcc-c++
BuildRequires:  gettext
BuildRequires:  ninja-build
BuildRequires:  qt6-qtbase-devel
BuildRequires:  qt6-qtdeclarative-devel
BuildRequires:  qt6-qtquickcontrols2-devel
BuildRequires:  kf6-kconfig-devel
BuildRequires:  kf6-kcoreaddons-devel
BuildRequires:  kf6-ki18n-devel
BuildRequires:  kf6-kpackage-devel
BuildRequires:  kf6-kirigami2-devel
BuildRequires:  kf6-kcmutils-devel
BuildRequires:  libxcrypt-devel
BuildRequires:  shadow-utils-devel
BuildRequires:  systemd-devel
BuildRequires:  polkit-devel

Requires:       ro-theme >= 2.0.4

%description
Plasma Setup is the first-run wizard for KDE Plasma. This is the Ro rebuild
which includes the RoSetup Qt Quick Controls style and Ro-themed wizard pages.

%prep
%autosetup -p1

# Prepare RoSetup style source (extracted from Source1 tarball)
%setup -T -D -c -a 1 -n %{name}-%{version}

%build
%cmake \
    -DCMAKE_BUILD_TYPE=Release \
    -DKDE_INSTALL_LIBDIR=%{_lib} \
    -DKDE_INSTALL_QMLDIR=%{_qt6_qmldir} \
    -B build
%cmake_build

%install
%cmake_install

# Install RoSetup style module
mkdir -p %{buildroot}%{_datadir}/ro-plasma-setup/qml/RoSetup
cp -a %{_builddir}/%{name}-%{version}/style/RoSetup/* \
    %{buildroot}%{_datadir}/ro-plasma-setup/qml/RoSetup/

%files
%license LICENSES/*
%doc README.md
%{_bindir}/plasma-setup
%{_datadir}/applications/org.kde.plasmasetup.desktop
%{_datadir}/metainfo/org.kde.plasmasetup.metainfo.xml
%{_datadir}/plasma-setup/
%{_datadir}/ro-plasma-setup/qml/RoSetup/
%{_libdir}/libexec/plasma-setup-*
%{_qt6_qmldir}/org/kde/plasmasetup/

%changelog
* Mon Nov 23 2026 Project Ro-ASD <ro-asd@project-ro.org> - 6.8.2-1.ro1
- Ro rebuild of plasma-setup 6.8.2
- Add RoSetup Qt Quick Controls style (patch 0003)
- Add Ro wizard shell and themed pages (patches 0001, 0004)
- Require ro-theme >= 2.0.4