import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.config

ShellRoot {
    IpcHandler {
        target: "scene-persistence-review"

        function status(): string {
            return JSON.stringify({
                loaded: ConfigService.loaded,
                error: ConfigService.error,
                array: Array.isArray(ConfigService.audioScenes),
                length: ConfigService.audioScenes.length,
                names: ConfigService.audioScenes.map(scene => scene.name)
            });
        }

        function save(name: string): bool {
            return ConfigService.setAudioScenes(ConfigService.audioScenes.concat([
                {
                    id: name,
                    name: name
                }
            ]));
        }
    }
}
