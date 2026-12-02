import QtQuick
import Quickshell
import Quickshell.Services.Greetd
import qs.services.session

ShellRoot {
    id: root

    property int phase: 0

    function fail(reason) {
        console.error("GREETER_AUTH_FLOW_FAILED:" + reason);
        Qt.exit(1);
    }

    QtObject {
        id: fakeBackend

        property bool available: true
        property int state: GreetdState.Inactive
        property int responseCount: 0
        property var launchedCommand: []

        signal authMessage(string prompt, bool error, bool responseRequired, bool echoResponse)
        signal authFailure(string reason)
        signal readyToLaunch
        signal launched
        signal error(string reason)

        function createSession(user) {
            state = GreetdState.Authenticating;
            Qt.callLater(() => authMessage("Password", false, true, false));
        }

        function respond(response) {
            responseCount += 1;
            if (responseCount === 1) {
                Qt.callLater(() => {
                    authFailure("Wrong password");
                    state = GreetdState.Inactive;
                });
            } else {
                Qt.callLater(() => {
                    state = GreetdState.ReadyToLaunch;
                    readyToLaunch();
                });
            }
        }

        function cancelSession() {
            state = GreetdState.Inactive;
        }

        function launch(command) {
            launchedCommand = command;
            state = GreetdState.Launching;
            Qt.callLater(() => {
                state = GreetdState.Launched;
                launched();
            });
        }
    }

    Timer {
        interval: 20
        repeat: true
        running: true
        onTriggered: {
            if (root.phase === 0) {
                GreeterService.authBackend = fakeBackend;
                GreeterService.sessions = [
                    {
                        id: "test-session",
                        name: "Test session",
                        command: ["test-session"]
                    }
                ];
                GreeterService.chooseSession("test-session");
                if (!GreeterService.submit("tester", "wrong")) {
                    root.fail("first-submit");
                    return;
                }
                root.phase = 1;
            } else if (root.phase === 1) {
                if (fakeBackend.responseCount < 1 || GreeterService.checking)
                    return;
                if (!GreeterService.failed || fakeBackend.state !== GreetdState.Inactive || !GreeterService.submit("tester", "correct")) {
                    root.fail("retry-unavailable");
                    return;
                }
                root.phase = 2;
            } else if (root.phase === 2) {
                if (fakeBackend.launchedCommand.length === 0 || GreeterService.checking)
                    return;
                if (fakeBackend.responseCount !== 2 || fakeBackend.launchedCommand[0] !== "test-session" || !GreeterService.authEvents.some(event => event.stage === "launched")) {
                    root.fail("second-submit");
                    return;
                }
                GreeterService.cancel();
                GreeterService.sessions = [];
                GreeterService.chooseSession("custom");
                GreeterService.customCommandText = 'dbus-run-session "/bin/echo hello"';
                if (!GreeterService.submit("tester", "correct")) {
                    root.fail("custom-submit");
                    return;
                }
                root.phase = 3;
            } else if (root.phase === 3) {
                if (GreeterService.checking)
                    return;
                if (fakeBackend.responseCount !== 3 || fakeBackend.launchedCommand.length !== 2 || fakeBackend.launchedCommand[1] !== "/bin/echo hello") {
                    root.fail("custom-launch");
                    return;
                }
                GreeterService.cancel();
                GreeterService.requiresResponse = true;
                if (GreeterService.submit("tester", "stale") || GreeterService.checking || GreeterService.requiresResponse) {
                    root.fail("stale-prompt");
                    return;
                }
                fakeBackend.state = GreetdState.Authenticating;
                GreeterService.checking = true;
                fakeBackend.state = GreetdState.Inactive;
                if (GreeterService.checking || !GreeterService.failed) {
                    root.fail("inactive-backend");
                    return;
                }
                console.log("GREETER_AUTH_FLOW_PASS:failed-retry-launch-custom-stale-prompt-inactive");
                GreeterService.cancel();
                GreeterService.authBackend = Greetd;
                Qt.quit();
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        onTriggered: root.fail("timeout")
    }
}
