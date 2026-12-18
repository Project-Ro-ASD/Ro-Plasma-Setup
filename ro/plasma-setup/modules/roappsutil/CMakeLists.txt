# SPDX-FileCopyrightText: Project Ro-ASD
# SPDX-License-Identifier: GPL-2.0-or-later

# Ro: application choices for the Ro "Preferences" page (org.ro.plasmasetup.preferences)
ecm_add_qml_module(plasmasetup_roappsutil
    URI "org.kde.plasmasetup.roappsutil"
    GENERATE_PLUGIN_SOURCE
)

target_sources(plasmasetup_roappsutil PRIVATE
    roappsutil.cpp
    roappsutil.h
)

target_link_libraries(plasmasetup_roappsutil PRIVATE
    Qt::Core
    Qt::Quick
)

ecm_finalize_qml_module(plasmasetup_roappsutil)
