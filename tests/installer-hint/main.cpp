// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later
// Driver for tests/test_installer_hint.py: "parse" reads JSON from stdin, "read" a file,
// "layout" maps a language, "language" is the full answer for the real path.

#include "roinstallerhint.h"

#include <QFile>
#include <cstdio>

int main(int argc, char *argv[])
{
    const QByteArray mode = argc > 1 ? argv[1] : "";
    QByteArray out;
    if (mode == "parse") {
        QFile in;
        if (!in.open(stdin, QIODevice::ReadOnly)) {
            return 2;
        }
        out = RoInstallerHint::parse(in.readAll()).toUtf8();
    } else if (mode == "read" && argc > 2) {
        out = RoInstallerHint::read(argv[2]);
    } else if (mode == "layout" && argc > 2) {
        out = RoInstallerHint::keyboardLayout(QString::fromUtf8(argv[2])).toUtf8();
    } else if (mode == "language") {
        out = RoInstallerHint::language().toUtf8();
    } else {
        return 2;
    }
    std::fwrite(out.constData(), 1, size_t(out.size()), stdout);
    return 0;
}
