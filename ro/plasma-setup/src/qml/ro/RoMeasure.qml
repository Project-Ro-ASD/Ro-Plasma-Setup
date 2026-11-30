// SPDX-FileCopyrightText: Project Ro-ASD
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls

/*!
 * Measures where each wizard page's visible content ends, so the dawn scene can keep
 * its hills below the text (Ro-Theme-Docs 26, PSU-07). No visuals.
 *
 * A page is measured when it becomes the current, visible step. The hills only ever
 * go down: dropFor(i) is the largest drop any page up to i needed, plus a small step.
 */
Item {
    id: measure

    property Item repeater
    property Item reference
    property real viewHeight: reference ? reference.height : 0

    // bottoms[i]: bottom edge of page i's content in reference coordinates, -1 = not measured yet
    property var bottoms: []

    // The scene's back hill crest sits at ~58.2 % of the height; keep 4 % of air under the text.
    readonly property real crest: 0.582
    readonly property real air: 0.04
    // Each step lowers the hills a little more, even when the text is short.
    readonly property real stepDrop: 0.025

    visible: false

    function contentBottom(index: int): real {
        return index >= 0 && index < bottoms.length && bottoms[index] !== undefined ? bottoms[index] : -1;
    }

    function dropFor(index: int): real {
        if (viewHeight <= 0 || index < 0) {
            return 0;
        }
        let need = 0;
        for (let j = 0; j <= index && j < bottoms.length; j++) {
            const b = bottoms[j];
            if (b !== undefined && b >= 0) {
                need = Math.max(need, (b + viewHeight * air) / viewHeight - crest);
            }
        }
        return Math.max(0, need) + stepDrop * index;
    }

    function measure(index: int): void {
        if (!repeater || !reference || index < 0 || index >= repeater.count) {
            return;
        }
        const page = repeater.itemAt(index);
        if (!page || !page.visible || !page.contentItem) {
            return; // not on screen yet; measured when it becomes current
        }
        const b = bottomOf(page.contentItem);
        if (b <= 0) {
            return;
        }
        const next = bottoms.slice();
        while (next.length <= index) {
            next.push(-1);
        }
        next[index] = b;
        bottoms = next; // reassign so bindings to bottoms/dropFor update
    }

    // Lowest bottom edge of the page's real content. Containers are walked into; spacers,
    // hidden or transparent items and input helpers are not content.
    function bottomOf(root: Item): real {
        let bottom = 0;
        const pageHeight = root.height;
        const walk = (item, depth) => {
            for (const child of item.children) {
                if (!child.visible || child.opacity < 0.05 || child.width <= 0 || child.height <= 0) {
                    continue;
                }
                const kind = String(child);
                // Bare items stretched by Layout.fillHeight are spacers
                if (child.children.length === 0 && kind.startsWith("QQuickItem")) {
                    continue;
                }
                // Invisible helpers: Kirigami wheel filter, mouse areas, scroll bars
                if (/^(WheelFilterItem|QQuickMouseArea|ScrollBar|QQuickScrollBar)/.test(kind)) {
                    continue;
                }
                // Page-filling containers (layouts, scroll views, forms) are not content: look inside
                const container = child.height > pageHeight * 0.5 || (!(child instanceof Control) && !(child instanceof Text));
                if (depth < 8 && child.children.length > 0 && container) {
                    walk(child, depth + 1);
                } else {
                    bottom = Math.max(bottom, child.mapToItem(reference, 0, child.height).y);
                }
            }
        };
        walk(root, 0);
        return bottom;
    }
}
