// SPDX-FileCopyrightText: Project Ro-ASD
//
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <QObject>

/*!
 * Small wrapper around the at-spi session bus service used by the landing
 * screen's accessibility menu. KDE's accessibility KCM writes the same
 * org.a11y.Status.ScreenReaderEnabled property and starts/stops Orca.
 */
class RoAccessibility : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool screenReaderEnabled READ screenReaderEnabled WRITE setScreenReaderEnabled NOTIFY screenReaderEnabledChanged)

public:
    explicit RoAccessibility(QObject *parent = nullptr);

    bool screenReaderEnabled() const;
    void setScreenReaderEnabled(bool enabled);

Q_SIGNALS:
    void screenReaderEnabledChanged();

private:
    bool m_screenReaderEnabled = false;
};
