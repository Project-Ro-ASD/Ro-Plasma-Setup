// SPDX-FileCopyrightText: 2023 by Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <QDBusServiceWatcher>
#include <QObject>
#include <qqmlintegration.h>

#include <kscreen/config.h>

#include "colorssettings.h"

class PrepareUtil : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(int scaling READ scaling WRITE setScaling NOTIFY scalingChanged)
    Q_PROPERTY(QStringList scalingOptions READ scalingOptions CONSTANT)
    Q_PROPERTY(bool usingDarkTheme READ usingDarkTheme WRITE setUsingDarkTheme NOTIFY usingDarkThemeChanged)
    // Ro: accent colour as "#rrggbb", empty when the colour scheme's own accent is used
    Q_PROPERTY(QString accentColor READ accentColor NOTIFY accentColorChanged)
    // Ro: second colour, kdeglobals [Ro] SecondaryColor: "accent" (default), "off" or "r,g,b"
    Q_PROPERTY(QString secondaryColor READ secondaryColor NOTIFY secondaryColorChanged)

public:
    explicit PrepareUtil(QObject *parent = nullptr);

    int scaling() const;
    void setScaling(int scaling);

    QStringList scalingOptions();

    bool usingDarkTheme() const;
    void setUsingDarkTheme(bool usingDarkTheme);

    QString accentColor() const;
    Q_INVOKABLE void setAccentColor(const QString &color);

    QString secondaryColor() const;
    Q_INVOKABLE void setSecondaryColor(const QString &value);

Q_SIGNALS:
    void scalingChanged();
    void usingDarkThemeChanged();
    void accentColorChanged();
    void secondaryColorChanged();

private:
    int m_scaling;
    bool m_usingDarkTheme;

    QString m_accentColor; // Ro
    QString m_secondaryColor; // Ro

    ColorsSettings *m_colorsSettings;
    KScreen::ConfigPtr m_config;
};
