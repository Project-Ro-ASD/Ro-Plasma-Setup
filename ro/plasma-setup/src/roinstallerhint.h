// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <QByteArray>
#include <QHash>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QString>

#include <cerrno>
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>

/*
 * Ro: the language chosen in ro-Installer.
 *
 * The installer leaves it in a small root-owned file and does not set the system locale; the
 * wizard starts in that language and suggests the matching keyboard. It is only a hint: a
 * missing, damaged or unexpected file, or a language without translations here, gives an empty
 * answer and the wizard behaves as without it.
 */
namespace RoInstallerHint
{
inline constexpr char seedPath[] = "/var/lib/ro-asd/firstboot/installer-seed-v1.json";

// The language code in a seed file ("tr", "pt_BR"; English is "en_US"), empty when unusable
inline QString parse(const QByteArray &json)
{
    // The installer's codes -> the codes of the language page
    static const QHash<QString, QString> languages = {
        {QStringLiteral("ar"), QStringLiteral("ar")},       {QStringLiteral("de"), QStringLiteral("de")},
        {QStringLiteral("en"), QStringLiteral("en_US")},    {QStringLiteral("es"), QStringLiteral("es")},
        {QStringLiteral("fa"), QStringLiteral("fa")},       {QStringLiteral("fr"), QStringLiteral("fr")},
        {QStringLiteral("it"), QStringLiteral("it")},       {QStringLiteral("ja"), QStringLiteral("ja")},
        {QStringLiteral("pt_BR"), QStringLiteral("pt_BR")}, {QStringLiteral("ru"), QStringLiteral("ru")},
        {QStringLiteral("tr"), QStringLiteral("tr")},       {QStringLiteral("zh_CN"), QStringLiteral("zh_CN")},
    };
    const QJsonObject seed = QJsonDocument::fromJson(json).object();
    if (seed.value(QStringLiteral("schema_version")).toInt() != 1) {
        return {};
    }
    return languages.value(seed.value(QStringLiteral("installer_ui_language_hint")).toString());
}

// Reads a small regular file owned by root; never follows a link and never blocks on a pipe
inline QByteArray read(const char *path)
{
    constexpr qsizetype maxSize = 4096;
    const int fd = ::open(path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0) {
        return {};
    }
    QByteArray data;
    struct stat info;
    if (::fstat(fd, &info) == 0 && S_ISREG(info.st_mode) && info.st_uid == 0 && info.st_size > 0 && info.st_size <= maxSize) {
        data.resize(maxSize + 1);
        qsizetype used = 0;
        while (used < data.size()) {
            const ssize_t count = ::read(fd, data.data() + used, size_t(data.size() - used));
            if (count < 0 && errno == EINTR) {
                continue;
            }
            if (count <= 0) {
                break;
            }
            used += count;
        }
        data.resize(used > maxSize ? 0 : used);
    }
    ::close(fd);
    return data;
}

// The installer's language when the desktop is translated into it, else empty
inline QString language()
{
    const QString code = parse(read(seedPath));
    if (code.isEmpty() || code == QLatin1String("en_US")) {
        return code;
    }
    // The same test as the language page's list
    const QString catalog = QStringLiteral("locale/") + code + QStringLiteral("/LC_MESSAGES/plasmashell.mo");
    return QStandardPaths::locate(QStandardPaths::GenericDataLocation, catalog).isEmpty() ? QString() : code;
}

// XKB layout to suggest for a language. Languages written in another script have none: a
// layout without Latin letters would make the user name and password impossible to type.
inline QString keyboardLayout(const QString &language)
{
    static const QHash<QString, QString> layouts = {
        {QStringLiteral("de"), QStringLiteral("de")}, {QStringLiteral("es"), QStringLiteral("es")},
        {QStringLiteral("fr"), QStringLiteral("fr")}, {QStringLiteral("it"), QStringLiteral("it")},
        {QStringLiteral("ja"), QStringLiteral("jp")}, {QStringLiteral("pt_BR"), QStringLiteral("br")},
        {QStringLiteral("tr"), QStringLiteral("tr")},
    };
    return layouts.value(language);
}
}
