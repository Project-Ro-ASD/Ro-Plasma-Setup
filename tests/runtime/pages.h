// SPDX-License-Identifier: MIT
#pragma once

class QGuiApplication;

// `ro-plasma-probe --page NAME --weight N --card-widths A,B`: load and measure one Ro page.
int runPageProbe(QGuiApplication &app);
