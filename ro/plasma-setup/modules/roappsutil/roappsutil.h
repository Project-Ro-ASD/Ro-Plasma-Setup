// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#include <QHash>
#include <QList>
#include <QObject>
#include <QSet>
#include <QString>
#include <QVariantList>
#include <qqmlintegration.h>

/*
 * Ro: application choices for the "Preferences" page.
 *
 * Reads the first-boot catalog that Ro-Store ships (which applications are offered in which
 * category, their names, icons and packages) and keeps the user's choices. Every change is
 * written at once to the selection file; the first-boot service reads it after Finish and does
 * the installing, the removing and the default applications. This class never installs,
 * removes or changes anything else.
 *
 * Paths can be overridden for development and tests:
 *   RO_FIRSTBOOT_CATALOG    default /usr/share/ro-store/firstboot/catalog-v1.json
 *   RO_FIRSTBOOT_SELECTION  default /var/lib/ro-asd/firstboot/apps/selection-v1.json
 */
class RoAppsUtil : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    // The catalog was read and offers at least one application; the page hides itself otherwise
    Q_PROPERTY(bool available READ available CONSTANT)
    // Increases with every change of the choices; bindings that call the invokables depend on it
    Q_PROPERTY(int revision READ revision NOTIFY revisionChanged)
    Q_PROPERTY(QString catalogPath READ catalogPath CONSTANT)
    Q_PROPERTY(QString selectionPath READ selectionPath CONSTANT)

public:
    explicit RoAppsUtil(QObject *parent = nullptr);

    bool available() const;
    int revision() const;
    QString catalogPath() const;
    QString selectionPath() const;

    // The applications of one category, in catalog order: id, name, icon (theme name or file URL),
    // source ("installed", "rpm", "flatpak" or "soon") and selectable
    Q_INVOKABLE QVariantList apps(const QString &category) const;
    Q_INVOKABLE bool isSelected(const QString &appId) const;
    Q_INVOKABLE void setSelected(const QString &appId, bool selected);
    Q_INVOKABLE int selectedCount(const QString &category) const;

    // Categories whose choice becomes the default application (browser, office)
    Q_INVOKABLE bool hasDefault(const QString &category) const;
    Q_INVOKABLE QString defaultApp(const QString &category) const;
    Q_INVOKABLE void cycleDefault(const QString &category);

    // A preinstalled application of the category that will be removed after the chosen one is
    // installed (it is unticked and something else is ticked); empty otherwise
    Q_INVOKABLE QString replacedApp(const QString &category) const;
    // The preinstalled application of the category, empty when it has none
    Q_INVOKABLE QString preinstalledApp(const QString &category) const;
    Q_INVOKABLE QString name(const QString &appId) const;
    // Everything that will be installed (name, icon) and the names of what will be removed
    Q_INVOKABLE QVariantList toInstall() const;
    Q_INVOKABLE QStringList toRemove() const;

Q_SIGNALS:
    void revisionChanged();

private:
    struct App {
        QString id;
        QString category;
        QString name;
        QString icon;
        QString rpm;
        QString flatpak;
        bool preinstalled = false;
        bool selectable = true;
    };
    struct Category {
        QString id;
        bool defaultHandler = false;
        QStringList apps;
    };

    void load();
    void changed();
    bool save() const;
    QStringList selectedIn(const QString &category) const;

    QString m_catalogPath;
    QString m_selectionPath;
    QList<Category> m_categories;
    QHash<QString, App> m_apps;
    QSet<QString> m_selected;
    QHash<QString, QString> m_defaults;
    int m_revision = 0;
};
