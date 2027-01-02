/*
 * Copyright (C) 2026 Herman van Hazendonk <github.com@herrie.org>
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>
 */

import QtQuick 2.0

/*!
 * Invokes Circle Search from a long press on the gesture area, the way a
 * long press on the navigation handle invokes Circle to Search on Android, or
 * from a hardware key (invoke()), for devices whose gesture area is not shown.
 *
 * Kept as a connector (like ScreenshotChord) so the invocation sits in one
 * place.
 */
Item {
    id: circleSearchConnector

    //! LunaGestureArea. Its pressAndHoldGesture is the trigger.
    property var gestureArea: null

    //! Only invoke while the display is on, as ScreenshotChord does: a long
    //! press is a deliberate act, never something to act on with the screen off.
    property bool displayOn: true

    //! The feature is opt-in: CardsArea binds the Item's built-in `enabled` to
    //! the "enableCircleSearch" Tweak, which is off by default, so the long
    //! press stays a no-op until the user turns Circle Search on.

    signal triggered()

    //! Invoke it, if it is turned on.
    function invoke() {
        if (circleSearchConnector.enabled && circleSearchConnector.displayOn)
            circleSearchConnector.triggered();
    }

    Connections {
        target: circleSearchConnector.gestureArea
        ignoreUnknownSignals: true
        function onPressAndHoldGesture(x, y) {
            circleSearchConnector.invoke();
        }
    }
}
