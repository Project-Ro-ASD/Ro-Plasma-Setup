// SPDX-FileCopyrightText: 2025 Carl Schwan <carl@carlschwan.eu>
// SPDX-FileCopyrightText: 2025 Kristen McWilliam <kristen@kde.org>
// SPDX-FileCopyrightText: Project Ro-ASD
//
// SPDX-License-Identifier: LGPL-2.0-or-later

#include <KAboutData>
#include <KLocalizedContext>
#include <KLocalizedQmlContext>
#include <KLocalizedString>
#include <KPackage/PackageLoader>
#include <QApplication>
#include <QCommandLineOption>
#include <QCommandLineParser>
#include <QFile>
#include <QLocale>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QUrl>

#include "../plasma-setup-version.h"
#include "initialstartutil.h"
#include "roaccessibility.h"
#include "roinstallerhint.h"

using namespace Qt::StringLiterals;

int main(int argc, char *argv[])
{
    // Ro: start in the language chosen in the installer, from the first screen on. Before
    // QApplication, so that libc, Qt and gettext all read it as the session's own language.
    if (const QString language = RoInstallerHint::language(); !language.isEmpty()) {
        qputenv("LANG", QByteArray(QLocale(language).name().toUtf8() + ".UTF-8"));
        qputenv("LANGUAGE", language.toUtf8());
    }

    QApplication app(argc, argv);

    KLocalizedString::setApplicationDomain("org.kde.plasmasetup");

    // Ro: use RoSetup style if available, else fall back to org.kde.desktop
    if (qEnvironmentVariableIsEmpty("QT_QUICK_CONTROLS_STYLE")) {
        const QString roSetupQmldir = QStringLiteral("/usr/share/ro-plasma-setup/qml/RoSetup/qmldir");
        if (QFile::exists(roSetupQmldir)) {
            QQuickStyle::setStyle(QStringLiteral("RoSetup"));
        } else {
            QQuickStyle::setStyle(QStringLiteral("org.kde.desktop"));
        }
    }

    KAboutData about(QStringLiteral("plasma-setup"),
                     i18n("Plasma Setup"),
                     QStringLiteral(PLASMASETUP_VERSION_STRING),
                     i18n("Make Plasma yours"),
                     KAboutLicense::GPL_V3,
                     i18n("© 2021-2024 KDE Community"));

    QQmlApplicationEngine engine;

    // Ro: accessibility switches on the landing screen (screen reader via org.a11y.Bus)
    RoAccessibility roAccessibility;
    engine.rootContext()->setContextProperty(QStringLiteral("RoAccessibility"), &roAccessibility);

    // Ro: add import paths for RoSetup style and ro-theme
    engine.addImportPath(QStringLiteral("/usr/share/ro-plasma-setup/qml"));
    engine.addImportPath(QStringLiteral("/usr/share/ro-theme/qml"));

    QCommandLineParser parser;
    parser.addOption(QCommandLineOption(QStringLiteral("remove-autologin"), i18n("Remove the Plasma Setup autologin configuration.")));
    about.setupCommandLine(&parser);
    parser.process(app);
    about.processCommandLine(&parser);

    if (parser.isSet(QStringLiteral("remove-autologin"))) {
        InitialStartUtil util;
        util.disablePlasmaSetupAutologin();
        return 0;
    }

    KLocalization::setupLocalizedContext(&engine);
    engine.loadFromModule("org.kde.plasmasetup"_L1, "Main"_L1);

    if (engine.rootObjects().isEmpty()) {
        return -1;
    }

    return app.exec();
}
