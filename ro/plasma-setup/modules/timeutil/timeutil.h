// SPDX-FileCopyrightText: 2023 by Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: 2025 Kristen McWilliam <kristen@kde.org>
//
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>

#include <qqmlregistration.h>

class OrgFreedesktopTimedate1Interface;

/**
 * Utility class for managing system timezone settings.
 *
 * TimeUtil provides a QML-accessible interface for reading and modifying
 * the system timezone using the freedesktop.org timedate1 D-Bus interface.
 */
class TimeUtil : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    /**
     * @property currentTimeZone
     *
     * The current system timezone identifier.
     *
     * This property holds the IANA timezone identifier (e.g., "America/New_York")
     * for the system's current timezone.
     */
    Q_PROPERTY(QString currentTimeZone READ currentTimeZone WRITE setCurrentTimeZone NOTIFY currentTimeZoneChanged)

    /**
     * @property canNtp
     *
     * Whether the system supports automatic time synchronization via NTP.
     */
    // Ro: expose whether NTP is available.
    Q_PROPERTY(bool canNtp READ canNtp CONSTANT)

    /**
     * @property ntp
     *
     * Whether automatic time synchronization via NTP is currently enabled.
     */
    // Ro: expose and control the NTP setting.
    Q_PROPERTY(bool ntp READ ntp WRITE setNtp NOTIFY ntpChanged)

public:
    explicit TimeUtil(QObject *parent = nullptr);

    /**
     * Gets the current system timezone.
     *
     * @return The IANA timezone identifier as a QString.
     */
    QString currentTimeZone() const;

    /**
     * Sets the system timezone.
     *
     * @param timeZone The IANA timezone identifier to set (e.g., "Europe/London").
     */
    void setCurrentTimeZone(const QString &timeZone);

    // Ro: list of all selectable timezones with display information, built once.
    Q_INVOKABLE QVariantList zones() const;

    // Ro: display information for a single timezone id.
    Q_INVOKABLE QVariantMap zoneInfo(const QString &id) const;

    // Ro: best-effort timezone guess based on the current zone and locale.
    Q_INVOKABLE QString guessTimeZone(const QString &locale) const;

    // Ro: current local time in the given zone, formatted as "HH:mm".
    Q_INVOKABLE QString localTime(const QString &id) const;

    // Ro: current local date in the given zone, formatted as "dddd, d MMMM".
    Q_INVOKABLE QString localDate(const QString &id) const;

    // Ro: whether NTP is supported on this system.
    bool canNtp() const;

    // Ro: whether NTP is currently enabled.
    bool ntp() const;

    // Ro: enable or disable NTP.
    void setNtp(bool enabled);

Q_SIGNALS:
    /**
     * Emitted when the system timezone has been successfully changed.
     */
    void currentTimeZoneChanged();

    // Ro: emitted when the NTP setting changes.
    void ntpChanged();

private:
    /**
     * D-Bus interface for communicating with the freedesktop.org timedate1 service.
     *
     * This interface is used to query and modify system timezone settings
     * through the org.freedesktop.timedate1 D-Bus service.
     */
    OrgFreedesktopTimedate1Interface *const m_dbusInterface;

    // Ro: cache of the zone maps returned by zones().
    mutable QVariantList m_zones;
};
