import QtQuick 2.15
import QtTest 1.0
import LunaNext.Common 0.1
import WebOSCoreCompositor 1.0

import "../qml"
import "../qml/AppTweaks"
import "../qml/WindowStateStub.js" as WindowState

/*
 * Circle Search from a hardware key, "shell.circlesearch" (CardsArea.
 * toggleCircleSearch()), in the whole shell: CardShell is loaded as
 * mainDesktop.qml loads it, against luneos-components' mocks. It opens over
 * what is on the screen and closes with the next press - only while it is
 * turned on, and only where the shell's own gestures work.
 */
Item {
    id: root
    width: 480
    height: 800

    Compositor {
        id: compositor
        property QtObject globalCompositor: compositor
    }

    OrientationHelper {
        id: orientationHelper
        automaticOrientation: false
        transitionEnabled: false

        Loader {
            id: shellLoader
            property QtObject compositor: compositor
            property string cardShellState: "normal"
            anchors.fill: parent
            focus: true
            source: "../qml/CardShell.qml"
        }
    }

    TestCase {
        id: testCase
        name: "CircleSearchKey"
        when: windowShown

        property Item cardsArea: null
        property Item cardView: null
        property Item launcher: null
        property Item statusBar: null
        property Item lockScreen: null
        property Item dockMode: null
        property Item gestureArea: null

        // The first item under item that has all of these properties.
        function having(item, names, depth) {
            if (!item || depth > 40)
                return null;
            var all = true;
            for (var n = 0; n < names.length && all; n++)
                all = item[names[n]] !== undefined;
            if (all)
                return item;
            var children = item.children || [];
            for (var i = 0; i < children.length; i++) {
                var found = having(children[i], names, depth + 1);
                if (found)
                    return found;
            }
            return null;
        }

        function initTestCase() {
            compare(shellLoader.status, Loader.Ready);
            cardsArea = having(shellLoader.item, ["goHome", "gesturesEnabled"], 0);
            verify(cardsArea, "no CardsArea");
            cardView = having(cardsArea, ["behindLauncher", "leaveApplication"], 0);
            launcher = having(cardsArea, ["lastHardwareKeyToggleAt", "launcherActive"], 0);
            statusBar = having(cardsArea, ["hideSystemMenu", "dockModeAppMenuTitle", "blackMode"], 0);
            lockScreen = having(cardsArea, ["padUnlock", "locked", "isFirstUse"], 0);
            dockMode = having(cardsArea, ["dockModeActive"], 0);
            gestureArea = cardsArea.gestureAreaInstance;
            overlay = having(cardsArea, ["recognisedText", "framePath", "phase"], 0);
            verify(overlay, "no Circle Search");
            verify(cardView && launcher && statusBar && lockScreen && dockMode && gestureArea);
        }

        // What LockScreen's handleLockStatus does for "locked" and "unlocked"
        function setLock(status) {
            lockScreen.state = (status === "lock") ? "pad" : "none";
        }

        function init() {
            shellLoader.cardShellState = "normal";
            dockMode.dockModeActive = false;
            // as DockMode's handleLockStatus does on leaving: its tap action
            // would take the next tap on the gesture area
            cardsArea.removeTapAction("deactivateDockMode");
            if (lockScreen.locked)
                setLock("unlock");
            tryCompare(lockScreen, "locked", false);
            cardsArea.switchToCardView();
            tryCompare(cardsArea, "gesturesEnabled", true);
            cardView.leftApplicationAt = 0;
            launcher.lastHardwareKeyToggleAt = 0;
            lockScreen.displayLit = true;
            AppTweaks.circleSearchTweakValue = true;
            compare(overlay.phase, "idle");
        }

        function cleanup() {
            overlay.close();
            while (compositor.surfaceModel.count > 0)
                compositor.closeWindow(compositor.surfaceModel.get(0).obj);
            wait(50);
        }

        function openCard(appId) {
            compositor.createFakeWindow("DummyWindow", { id: appId });
            var window = compositor.surfaceModel.get(compositor.surfaceModel.count - 1).obj;
            tryVerify(function() { return cardView.currentActiveWindow() === window; }, 2000, appId + " did not come forward");
            tryCompare(cardView, "state", "maximizedCard");
            tryCompare(window.userData, "windowState", WindowState.Maximized);
            tryCompare(launcher, "state", "hidden");
            return window;
        }

        property Item overlay: null

        function test_opens_over_an_application_and_closes() {
            var window = openCard("org.test.a");
            cardsArea.toggleCircleSearch();
            verify(overlay.phase !== "idle", "it did not open");
            cardsArea.toggleCircleSearch();
            compare(overlay.phase, "idle");
            compare(cardView.state, "maximizedCard");
            compare(window.userData.windowState, WindowState.Maximized);
        }

        function test_opens_over_the_card_view() {
            cardsArea.toggleCircleSearch();
            verify(overlay.phase !== "idle", "it did not open");
        }

        function test_back_closes_it() {
            cardsArea.toggleCircleSearch();
            verify(overlay.phase !== "idle", "it did not open");
            cardsArea.backHandler(0);
            compare(overlay.phase, "idle");
        }

        function test_does_nothing_while_turned_off() {
            AppTweaks.circleSearchTweakValue = false;
            cardsArea.toggleCircleSearch();
            compare(overlay.phase, "idle");
        }

        function test_does_nothing_with_the_screen_off() {
            lockScreen.displayLit = false;
            cardsArea.toggleCircleSearch();
            compare(overlay.phase, "idle");
        }

        function test_does_nothing_where_gestures_do_not_work_data() {
            return [ { tag: "lock screen" }, { tag: "dock mode" }, { tag: "first use" } ];
        }
        function test_does_nothing_where_gestures_do_not_work(data) {
            if (data.tag === "lock screen") setLock("lock");
            else if (data.tag === "dock mode") dockMode.dockModeActive = true;
            else shellLoader.cardShellState = "firstuse";
            tryCompare(cardsArea, "gesturesEnabled", false);
            cardsArea.toggleCircleSearch();
            compare(overlay.phase, "idle");
        }
    }
}
