import QtQuick
import Quickshell
import Quickshell.Io
import qs.services.analytics
import qs.services.audio
import qs.services.bluetooth
import qs.services.cache
import qs.services.config
import qs.services.controlcenter
import qs.services.capture
import qs.services.network
import qs.services.display
import qs.services.filechooser
import qs.services.screenpicker
import qs.services.hardware
import qs.services.island
import qs.services.launcher
import qs.services.lifecycle
import qs.services.media
import qs.services.music
import qs.services.notifications
import qs.services.osd
import qs.services.jobs
import qs.services.power
import qs.services.portal
import qs.services.privacy
import qs.services.session
import qs.services.settings
import qs.services.time
import qs.services.tray
import qs.services.wallpaper
import qs.services.wallpaper.projects
import qs.services.windows
import "../contexts"
import "../shortcuts"
import "JsonFormat.js" as JsonFormat

IpcHandler {
    target: "new-shell"

    function fileChooserPreview(mode: string, screenName: string): bool {
        return FileChooserService.preview(mode, screenName);
    }
    function fileChooserClose(): void {
        FileChooserService.cancel();
    }
    function fileChooserStatus(): string {
        return JsonFormat.stringify(FileChooserService.snapshot());
    }
    function screenPickerPreview(screenName: string): bool {
        return ScreenPickerService.preview(screenName);
    }
    function screenPickerClose(): void {
        ScreenPickerService.cancel();
    }
    function screenPickerStatus(): string {
        return JsonFormat.stringify({
            active: ScreenPickerService.active,
            targetScreenName: ScreenPickerService.targetScreenName,
            regionMode: ScreenPickerService.regionMode,
            candidate: ScreenPickerService.candidate,
            suppressPopupsChoice: ScreenPickerService.suppressPopupsChoice,
            sharePopupsSuppressed: NotificationService.sharePopupsSuppressed
        });
    }
    function screenPickerPrepare(type: string, id: string): bool {
        return ScreenPickerService.prepare(type, id);
    }
    function screenPickerPrepareRegion(screenName: string, x: int, y: int, width: int, height: int): bool {
        return ScreenPickerService.prepare("region", screenName, {
            x: x,
            y: y,
            width: width,
            height: height
        });
    }
    function screenPickerBack(): void {
        ScreenPickerService.back();
    }
    function screenPickerSetSuppressPopups(value: bool): bool {
        if (!ScreenPickerService.active || !ScreenPickerService.candidate)
            return false;
        ScreenPickerService.suppressPopupsChoice = value;
        return true;
    }
    function screenPickerConfirm(): bool {
        return ScreenPickerService.confirm();
    }
    function deviceHandoffStatus(): string {
        return JsonFormat.stringify(DeviceHandoffService.snapshot());
    }
    function deviceHandoffDismiss(): void {
        DeviceHandoffService.dismiss();
    }
    function deviceHandoffPreviewScene(sceneId: string, screenName: string): bool {
        return DeviceHandoffService.previewScene(sceneId, screenName);
    }
    function portalPreview(kind: string, screenName: string): bool {
        return PortalDialogService.preview(kind, screenName);
    }
    function portalPreviewClose(): void {
        if (PortalDialogService.active && PortalDialogService.requestSocket === null)
            PortalDialogService.cancel();
    }

    function launcher(): void {
        LauncherService.toggle();
    }
    function launcherOpen(query: string): void {
        LauncherService.open(query);
    }
    function launcherOpenOnScreen(query: string, screenName: string): void {
        LauncherService.open(query, screenName);
    }
    function launcherSetQuery(query: string): void {
        if (LauncherService.opened)
            LauncherService.query = query;
    }
    function launcherClose(): void {
        LauncherService.close();
    }
    function launcherStatus(): string {
        return JsonFormat.stringify(LauncherService.snapshot());
    }
    function launcherExecuteResult(id: string): bool {
        return LauncherService.executeResult(id);
    }
    function launcherExecuteAction(id: string, actionId: string): bool {
        return LauncherService.executeAction(id, actionId);
    }
    function windowsStatus(): string {
        return JsonFormat.stringify(WindowService.windows.map(window => ({
                    id: window.id,
                    title: window.title,
                    appId: window.appId,
                    screenName: window.screenName,
                    workspaceName: window.workspaceName
                })));
    }
    function windowState(): string {
        return JsonFormat.stringify(WindowService.snapshot());
    }
    function windowFocus(address: string): bool {
        return WindowService.focus(address);
    }
    function windowFocusCueSelect(id: string): bool {
        return ConfigService.setWindowFocusCuePreset(id);
    }
    function windowFocusCueColor(value: string): bool {
        return ConfigService.setWindowFocusCueColor(value);
    }
    function windowFocusCueScope(value: string): bool {
        return ConfigService.setWindowFocusCueScope(value);
    }
    function workspaceContextsStatus(): string {
        return JsonFormat.stringify(WorkspaceContextService.snapshot());
    }
    function workspaceContextCapture(name: string): string {
        return WorkspaceContextService.capture(name)?.id || "";
    }
    function workspaceContextPlan(id: string): string {
        return JsonFormat.stringify(WorkspaceContextService.plan(id));
    }
    function workspaceContextApply(id: string): bool {
        return WorkspaceContextService.activate(id);
    }
    function shortcutsStatus(): string {
        return JsonFormat.stringify(ShortcutExplorerService.snapshot());
    }
    function shortcutsRefresh(): bool {
        return ShortcutExplorerService.refresh();
    }
    function displayStatus(): string {
        return JsonFormat.stringify(DisplaySettingsService.snapshot());
    }
    function displaySelect(name: string): bool {
        return DisplaySettingsService.select(name);
    }
    function displayApply(): bool {
        return DisplaySettingsService.apply();
    }
    function displayKeep(): bool {
        return DisplaySettingsService.confirm();
    }
    function displayRevert(): bool {
        return DisplaySettingsService.revert();
    }
    function privacyStatus(): string {
        return JsonFormat.stringify({
            active: PrivacyActivityService.active,
            microphone: PrivacyActivityService.microphoneActive,
            camera: PrivacyActivityService.cameraActive,
            screenShare: PrivacyActivityService.screenShareActive,
            recording: PrivacyActivityService.recordingActive,
            sources: PrivacyActivityService.sourceDetails,
            windowMarkers: PrivacyActivityService.windowMarkers.map(marker => ({
                        address: marker.address,
                        kind: marker.kind,
                        screenName: marker.screenName,
                        workspaceId: marker.workspaceId
                    })),
            targetScreenName: PrivacyActivityService.targetScreenName,
            dismissed: PrivacyActivityService.dismissed
        });
    }
    function privacyMoveToScreen(screenName: string): bool {
        return PrivacyActivityService.moveToScreen(screenName);
    }
    function sessionLockStatus(): string {
        return JsonFormat.stringify(SessionLockService.snapshot());
    }
    function lockStatus(): string {
        return JsonFormat.stringify(LockController.snapshot());
    }
    function lockPreview(screenName: string): bool {
        return LockController.preview(screenName);
    }
    function lockPreviewClose(): void {
        LockController.closePreview();
    }
    function lockPreviewPassword(show: bool): bool {
        return LockController.showPreviewPassword(show);
    }
    function lockPreviewNotifications(show: bool): bool {
        return LockController.showPreviewNotifications(show);
    }
    function lockPreviewNotificationIndex(index: int): bool {
        return LockController.showPreviewNotificationIndex(index);
    }
    function lockPreviewFailure(show: bool): bool {
        return LockController.showPreviewFailure(show);
    }
    function lockPreviewChecking(show: bool): bool {
        return LockController.showPreviewChecking(show);
    }
    function lockPreviewRecoveryConfirm(show: bool): bool {
        return LockController.showPreviewRecoveryConfirm(show);
    }
    function lockNow(): bool {
        return LockController.lock();
    }
    function sessionSetTestState(locked: bool, preparingForSleep: bool): bool {
        return SessionLockService.setTestState(locked, preparingForSleep);
    }
    function sessionClearTestState(): bool {
        return SessionLockService.clearTestState();
    }
    function powerStatus(): string {
        return JsonFormat.stringify(PowerStateService.snapshot());
    }
    function processAnalyticsStatus(): string {
        return JsonFormat.stringify(ProcessAnalyticsService.snapshot());
    }
    function processAnalyticsSelect(pid: int): bool {
        return ProcessAnalyticsService.selectProcess(pid);
    }
    function processAnalyticsSort(mode: string): bool {
        return ProcessAnalyticsService.setSortMode(mode);
    }
    function processAnalyticsSearch(query: string): string {
        ProcessAnalyticsService.query = query;
        return JsonFormat.stringify(ProcessAnalyticsService.visibleRows);
    }
    function powerTestSet(available: bool, onBattery: bool, percentage: real): bool {
        return PowerStateService.setSyntheticState(available, onBattery, percentage);
    }
    function powerTestClear(): bool {
        return PowerStateService.clearSyntheticState();
    }
    function settings(): void {
        SettingsService.toggle();
    }
    function settingsOpen(): void {
        SettingsService.open();
    }
    function settingsOpenOnScreen(screenName: string): void {
        SettingsService.open(screenName);
    }
    function settingsOpenCategory(category: string): bool {
        return SettingsService.openCategory(category);
    }
    function settingsOpenCategoryOnScreen(category: string, screenName: string): bool {
        return SettingsService.openCategory(category, screenName);
    }
    function windowRulesStatus(): string {
        return JsonFormat.stringify(WindowRulesService.snapshot());
    }
    function windowRulesEdit(appId: string): bool {
        return WindowRulesService.edit(appId);
    }
    function windowRulesApply(): bool {
        return WindowRulesService.applyDraft();
    }
    function windowRulesRemove(appId: string): bool {
        return WindowRulesService.remove(appId);
    }
    function settingsOpenPage(page: string): bool {
        return SettingsService.openPage(page);
    }
    function settingsBack(): bool {
        return SettingsService.back();
    }
    function settingsSet(key: string, value: string): bool {
        return ConfigService.setSetting(key, value);
    }
    function settingsStatus(): string {
        return JsonFormat.stringify(SettingsService.snapshot());
    }
    function settingsSearch(query: string): string {
        SettingsService.searchQuery = query;
        return JsonFormat.stringify(SettingsService.searchResults);
    }
    function settingsOpenSearchResult(pageId: string): bool {
        return SettingsService.openSearchResult(pageId);
    }
    function configStatus(): string {
        return JsonFormat.stringify(ConfigService.snapshot());
    }
    function clockStatus(): string {
        return JsonFormat.stringify(ClockService.snapshot());
    }
    function displayActivityStatus(): string {
        return JsonFormat.stringify(DisplayActivityService.snapshot());
    }
    function displayPowerControlStatus(): string {
        return JsonFormat.stringify(DisplayPowerControlService.snapshot());
    }
    function displayActivityTestSetIdle(idle: bool): bool {
        return DisplayActivityService.setSyntheticIdle(idle);
    }
    function displayActivityTestClear(): bool {
        return DisplayActivityService.clearSyntheticIdle();
    }
    function lifecycleStatus(): string {
        return JsonFormat.stringify(LifecycleService.snapshot());
    }
    function islandZenStatus(): string {
        return JsonFormat.stringify(IslandPresentationService.snapshot());
    }
    function islandRouteStatus(): string {
        return JsonFormat.stringify(TopIslandCommandService.snapshot());
    }
    function islandOpenMedia(screenName: string, expanded: bool): bool {
        return TopIslandCommandService.openMedia(screenName, expanded);
    }
    function islandOpenRoute(screenName: string, route: string, expanded: bool): bool {
        return TopIslandCommandService.openRoute(screenName, route, expanded);
    }
    function islandHide(screenName: string): bool {
        return TopIslandCommandService.hide(screenName);
    }
    function islandZenSet(screenName: string, enabled: bool): bool {
        return IslandPresentationService.setZenEnabled(screenName, enabled);
    }
    function islandZenToggle(screenName: string): bool {
        return IslandPresentationService.toggleZen(screenName);
    }
    function islandZenToggleFocused(): bool {
        return IslandPresentationService.toggleZen("");
    }
    function notificationStatus(): string {
        return JsonFormat.stringify(NotificationService.snapshot());
    }
    function notificationHistoryStatus(lockSafe: bool): string {
        return JsonFormat.stringify(NotificationService.historySnapshot(lockSafe));
    }
    function notificationDndSet(enabled: bool): bool {
        return NotificationService.setDoNotDisturb(enabled);
    }
    function notificationHistoryClear(): void {
        NotificationService.clearHistory();
    }
    function notificationHistoryRemove(id: string): bool {
        return NotificationService.removeHistory(id);
    }
    function notificationHistoryRemoveGroup(key: string): bool {
        return NotificationService.clearHistoryGroup(key);
    }
    function notificationGroupToggle(screenName: string, key: string): bool {
        return TopIslandCommandService.toggleNotificationGroup(screenName, key);
    }
    function notificationNoticeToggle(screenName: string, id: string): bool {
        return TopIslandCommandService.toggleNotificationNotice(screenName, id);
    }
    function notificationTestPush(severity: string, title: string, message: string, screen: string): bool {
        if (Quickshell.env("QS_TEST_MODE") !== "1")
            return false;
        return NotificationService.notify({
            severity: severity,
            title: title,
            message: message,
            screenName: screen,
            source: "test"
        });
    }
    function notificationDismiss(): void {
        NotificationService.dismiss();
    }
    function performanceStatus(): string {
        return JsonFormat.stringify(PerformanceAnalyticsService.snapshot());
    }
    function performanceOverlayStatus(): string {
        return JsonFormat.stringify(PerformanceOverlayService.snapshot());
    }
    function performanceOverlayShow(screenName: string): bool {
        return PerformanceOverlayService.setScreen(screenName) && PerformanceOverlayService.setEnabled(true);
    }
    function performanceOverlayHide(): bool {
        return PerformanceOverlayService.setEnabled(false);
    }
    function performanceOverlayMode(mode: string): bool {
        return PerformanceOverlayService.setMode(mode);
    }
    function performanceOverlayTarget(appId: string): bool {
        return PerformanceOverlayService.setTargetApp(appId);
    }
    function performanceOverlayLaunchTarget(): string {
        const id = PerformanceOverlayService.targetAppId;
        if (!id || id.startsWith("pid:"))
            return "Select an application target first";
        const entry = DesktopEntries.byId(id) || DesktopEntries.heuristicLookup(id);
        if (PerformanceOverlayService.targetWindow)
            return "Close the app before monitored launch";
        return PerformanceOverlayService.startMonitoredApplication(entry);
    }
    function performanceOverlayMove(screenName: string, x: real, y: real): bool {
        return PerformanceOverlayService.setScreen(screenName) && PerformanceOverlayService.setPosition(x, y);
    }
    function performanceOverlaySize(width: int, graphHeight: int): bool {
        return PerformanceOverlayService.setWidth(width) && PerformanceOverlayService.setGraphHeight(graphHeight);
    }
    function performanceOverlayInterval(milliseconds: int): bool {
        return PerformanceOverlayService.setSampleInterval(milliseconds);
    }
    function performanceOverlayMetric(metricId: string, visible: bool): bool {
        return PerformanceOverlayService.setMetricVisible(metricId, visible);
    }
    function performanceOverlayLockPosition(locked: bool): bool {
        return PerformanceOverlayService.setPositionLocked(locked);
    }
    function backgroundJobStatus(): string {
        return JsonFormat.stringify(BackgroundJobTools.snapshot());
    }
    function audioStatus(): string {
        return JsonFormat.stringify(AudioService.snapshot());
    }
    function mediaStatus(): string {
        return JsonFormat.stringify(PlayerService.snapshot());
    }
    function musicLibraryStatus(): string {
        return JsonFormat.stringify(MusicLibraryService.snapshot());
    }
    function mediaSelectPlayer(id: string): bool {
        return PlayerService.selectPlayer(id);
    }
    function mediaToggle(): bool {
        return PlayerService.togglePlaying();
    }
    function mediaPrevious(): bool {
        return PlayerService.previous();
    }
    function mediaNext(): bool {
        return PlayerService.next();
    }
    function mediaSeekTo(seconds: real): bool {
        return PlayerService.seekTo(seconds);
    }
    function mediaSeekBy(seconds: real): bool {
        return PlayerService.seekBy(seconds);
    }
    function mediaShuffleToggle(): bool {
        return PlayerService.toggleShuffle();
    }
    function mediaRepeatCycle(): bool {
        return PlayerService.cycleRepeat();
    }
    function audioPresentationStatus(): string {
        return JsonFormat.stringify(OsdService.snapshot());
    }
    function audioPanelStatus(): string {
        return JsonFormat.stringify(AudioPanelService.snapshot());
    }
    function audioRouteStatus(): string {
        return JsonFormat.stringify(AudioService.applicationRouteStatus());
    }
    function audioPrivacyStatus(): string {
        return JsonFormat.stringify(AudioService.privacyStatus());
    }
    function audioPrivacySetMuted(muted: bool): string {
        return JsonFormat.stringify(AudioService.setPrivacyMuted(muted));
    }
    function audioPrivacyPresentationStatus(): string {
        return JsonFormat.stringify(AudioPrivacyPresentationService.snapshot());
    }
    function audioEffectsStatus(): string {
        return JsonFormat.stringify(AudioService.effectsStatus());
    }
    function audioEffectsSetConsumer(resourceId: string, enabled: bool): bool {
        return AudioService.setEffectsConsumer(resourceId, enabled);
    }
    function audioEffectsRefresh(): bool {
        return AudioService.refreshEffects();
    }
    function audioEffectsQueryPlugin(pluginId: string): string {
        return JsonFormat.stringify(AudioService.queryEffectsPlugin(pluginId));
    }
    function audioEffectsSetPluginProperty(pluginId: string, propertyName: string, value: string): string {
        return JsonFormat.stringify(AudioService.setEffectsPluginProperty(pluginId, propertyName, value));
    }
    function audioEffectsSetSwitch(name: string, enabled: bool): string {
        return JsonFormat.stringify(AudioService.setEffectsSwitch(name, enabled));
    }
    function audioEffectsAddPlugin(pipeline: string, effect: string): string {
        return JsonFormat.stringify(AudioService.addEffectsPlugin(pipeline, effect));
    }
    function audioEffectsRemovePlugin(pipeline: string, instance: string): string {
        return JsonFormat.stringify(AudioService.removeEffectsPlugin(pipeline, instance));
    }
    function audioEffectsMovePlugin(pipeline: string, instance: string, position: int): string {
        return JsonFormat.stringify(AudioService.moveEffectsPlugin(pipeline, instance, position));
    }
    function audioEffectsAddExclusion(pipeline: string, name: string): string {
        return JsonFormat.stringify(AudioService.addEffectsExclusion(pipeline, name));
    }
    function audioEffectsRemoveExclusion(pipeline: string, name: string): string {
        return JsonFormat.stringify(AudioService.removeEffectsExclusion(pipeline, name));
    }
    function audioEffectsSetOutputRoute(value: string): string {
        return JsonFormat.stringify(AudioService.setEffectsOutputRoute(value));
    }
    function audioEffectsSavePreset(pipeline: string, preset: string): string {
        return JsonFormat.stringify(AudioService.saveEffectsPreset(pipeline, preset));
    }
    function audioEffectsAction(pipeline: string, instance: string, action: string): string {
        return JsonFormat.stringify(AudioService.runEffectsAction(pipeline, instance, action));
    }
    function audioEffectsFile(pipeline: string, instance: string, action: string, path: string): string {
        return JsonFormat.stringify(AudioService.runEffectsFile(pipeline, instance, action, path));
    }
    function audioEffectsAssignPreset(pipeline: string, preset: string, device: string): string {
        return JsonFormat.stringify(AudioService.setEffectsAutoload(pipeline, preset, device));
    }
    function audioEffectsRemovePresetAssignment(pipeline: string, preset: string, device: string, route: string): string {
        return JsonFormat.stringify(AudioService.removeEffectsAutoload(pipeline, preset, device, route));
    }
    function audioEffectsSelectSection(section: string): bool {
        return AudioPanelService.selectEffectsSection(section);
    }
    function audioEffectsSelectPipeline(pipeline: string): bool {
        return AudioPanelService.selectEffectsPipeline(pipeline);
    }
    function audioEffectsCatalogOpen(open: bool): bool {
        return AudioPanelService.showEffectsCatalog(open);
    }
    function audioEffectsActionsOpen(): bool {
        return AudioPanelService.showEffectsActions();
    }
    function audioEffectsSelectPlugin(id: string): bool {
        return AudioPanelService.selectEffectsPlugin(id);
    }
    function audioEffectsFileOpen(action: string): bool {
        return AudioPanelService.showEffectsFile(action);
    }
    function audioScenesStatus(): string {
        return JsonFormat.stringify(AudioService.audioScenesStatus());
    }
    function audioAutomationsStatus(): string {
        return JsonFormat.stringify(AudioAutomationService.snapshot());
    }
    function audioSceneCapture(name: string): string {
        return JsonFormat.stringify(AudioService.captureAudioScene(name));
    }
    function audioSceneCaptureDetailed(name: string): string {
        return JsonFormat.stringify(AudioService.captureDetailedAudioScene(name));
    }
    function audioSceneRemove(sceneId: string): string {
        return JsonFormat.stringify(AudioService.removeAudioScene(sceneId));
    }
    function audioScenePlan(sceneId: string): string {
        return JsonFormat.stringify(AudioService.audioScenePlan(sceneId));
    }
    function audioSceneActivate(sceneId: string): string {
        return JsonFormat.stringify(AudioService.activateAudioScene(sceneId));
    }
    function audioSceneActivationStatus(): string {
        return JsonFormat.stringify(AudioService.audioSceneActivationStatus());
    }
    function audioOpen(screenName: string): bool {
        return AudioPanelService.open(screenName);
    }
    function audioClose(): bool {
        return AudioPanelService.close();
    }
    function controlCenterStatus(): string {
        return JsonFormat.stringify(ControlCenterService.snapshot());
    }
    function powerMenuStatus(): string {
        return JsonFormat.stringify({
            pendingActionId: PowerService.pendingActionId,
            confirmationText: PowerService.confirmationText
        });
    }
    function powerSelect(actionId: string): bool {
        return ControlCenterService.currentItem === "power" && ControlCenterService.opened && PowerService.select(actionId);
    }
    function powerCancel(): void {
        PowerService.cancel();
    }
    function trayStatus(): string {
        return JsonFormat.stringify(TrayService.snapshot());
    }
    function trayMenuOpen(itemId: string): bool {
        return ControlCenterService.openTrayMenu(itemId);
    }
    function controlCenterOpen(itemId: string, screenName: string): bool {
        return ControlCenterService.openItem(itemId, screenName);
    }
    function controlCenterOpenPinned(itemId: string, screenName: string): bool {
        return ControlCenterService.openPinnedItem(itemId, screenName);
    }
    function controlCenterClose(): bool {
        return ControlCenterService.close();
    }
    function captureStatus(): string {
        return JsonFormat.stringify(CaptureService.snapshot());
    }
    function captureOpen(screenName: string): bool {
        return ControlCenterService.openItem("capture", screenName);
    }
    function captureSetRegion(x: int, y: int, width: int, height: int): bool {
        return CaptureService.setRegion(x, y, width, height);
    }
    function captureSetMode(mode: string): bool {
        if (CaptureService.busy || mode !== "screenshot" && mode !== "record")
            return false;
        CaptureService.mode = mode;
        return true;
    }
    function captureUseFullDisplay(): bool {
        if (CaptureService.busy)
            return false;
        CaptureService.regionEnabled = false;
        return true;
    }
    function captureStart(): bool {
        return CaptureService.capture();
    }
    function capturePickRegion(): bool {
        return CaptureService.beginPick();
    }
    function captureCancelPick(): bool {
        return CaptureService.cancelPick();
    }
    function capturePickFinish(x: int, y: int, width: int, height: int): bool {
        return CaptureService.finishPick(x, y, width, height);
    }
    function capturePickAction(action: string): bool {
        if (action === "adjust")
            return CaptureService.adjustPick();
        return CaptureService.commitPick(action);
    }
    function capturePickSaveTo(directory: string): bool {
        return CaptureService.commitPickTo(directory);
    }
    function captureStop(): bool {
        return CaptureService.stop();
    }
    function captureCancel(): bool {
        return CaptureService.cancel();
    }
    function networkStatus(): string {
        return JsonFormat.stringify(NetworkService.snapshot());
    }
    function networkRefresh(): bool {
        NetworkService.refresh();
        return true;
    }
    function bluetoothStatus(): string {
        return JsonFormat.stringify(BluetoothService.snapshot());
    }
    function osdStatus(): string {
        return JsonFormat.stringify(OsdService.snapshot());
    }
    function osdPreview(kind: string, value: real, muted: bool, screenName: string): bool {
        return OsdService.preview(kind, value, muted, screenName);
    }
    function audioPanelSelectPage(pageId: string): bool {
        return AudioPanelService.selectPage(pageId);
    }
    function audioInventorySetConsumer(resourceId: string, enabled: bool): bool {
        return AudioService.setInventoryConsumer(resourceId, enabled);
    }
    function audioSetPreferredDevice(role: string, stableKey: string): string {
        return JsonFormat.stringify(AudioService.setPreferredDevice(role, stableKey));
    }
    function audioSetDeviceAlias(stableKey: string, alias: string): string {
        return JsonFormat.stringify(AudioService.setDeviceAlias(stableKey, alias));
    }
    function audioSetApplicationRoute(groupKey: string, targetStableKey: string): string {
        return JsonFormat.stringify(AudioService.setApplicationRoute(groupKey, targetStableKey));
    }
    function audioCycleOutput(direction: int): string {
        return JsonFormat.stringify(AudioService.cycleOutput(direction));
    }
    function audioTestDeviceTransition(role: string, kind: string): bool {
        return AudioService.testDeviceTransition(role, kind);
    }
    function audioSetOutputVolume(volume: real): string {
        return JsonFormat.stringify(AudioService.setMasterVolume("output", volume));
    }
    function audioSetOutputMuted(muted: bool): string {
        return JsonFormat.stringify(AudioService.setMasterMuted("output", muted));
    }
    function audioAdjustOutputVolume(steps: int): string {
        return JsonFormat.stringify(AudioService.adjustMasterVolume("output", steps));
    }
    function audioSetInputGain(gain: real): string {
        return JsonFormat.stringify(AudioService.setMasterVolume("input", gain));
    }
    function audioSetInputMuted(muted: bool): string {
        return JsonFormat.stringify(AudioService.setMasterMuted("input", muted));
    }
    function audioAdjustInputGain(steps: int): string {
        return JsonFormat.stringify(AudioService.adjustMasterVolume("input", steps));
    }
    function audioTestAdjustmentBurst(role: string, count: int, steps: int): string {
        return JsonFormat.stringify(AudioService.testAdjustmentBurst(role, count, steps));
    }
    function videoCapabilitiesRefresh(): bool {
        return VideoCapabilityService.refresh();
    }
    function videoCapabilitiesStatus(): string {
        return JsonFormat.stringify(VideoCapabilityService.snapshot());
    }
    function videoCodecBenchmarkStart(path: string): bool {
        return VideoCodecBenchmarkService.request(path);
    }
    function videoCodecBenchmarkStatus(): string {
        return JsonFormat.stringify(VideoCodecBenchmarkService.snapshot());
    }
    function videoCodecBenchmarkPlaybackStart(): bool {
        return VideoCodecBenchmarkService.startPlayback();
    }
    function videoCodecBenchmarkHardwareStart(): bool {
        return VideoCodecBenchmarkService.startHardwareProbe();
    }
    function videoCodecBenchmarkCancel(): bool {
        return VideoCodecBenchmarkService.cancel();
    }
    function videoCodecBenchmarkClear(): bool {
        return VideoCodecBenchmarkService.clear();
    }
    function lifecycleAdaptiveSet(enabled: bool): bool {
        return ConfigService.setSetting("adaptiveLifecycleEnabled", enabled);
    }
    function lifecycleReset(): void {
        SettingsService.resetLifecycleSettings();
    }
    function settingsClose(): void {
        SettingsService.close();
    }

    function wallpapersRescan(): void {
        WallpaperCatalogService.rescan();
    }
    function wallpapersScan(paths: string): void {
        WallpaperCatalogService.rescan(paths.length > 0 ? paths.split("|") : []);
    }
    function wallpapersStatus(): string {
        return JsonFormat.stringify({
            scanning: WallpaperCatalogService.scanning,
            count: WallpaperCatalogService.wallpapers.length,
            wallpapers: WallpaperCatalogService.wallpapers,
            warnings: WallpaperCatalogService.warnings,
            error: WallpaperCatalogService.error
        });
    }
    function wallpaperProbe(path: string): bool {
        return WallpaperProbeService.enqueue(path);
    }
    function wallpaperProbeStatus(path: string): string {
        return JsonFormat.stringify(WallpaperProbeService.recordFor(path));
    }
    function wallpaperProbeCancel(): void {
        WallpaperProbeService.cancelAll();
    }
    function wallpaperProbeCacheStatus(): string {
        return JsonFormat.stringify({
            loaded: WallpaperProbeService.cacheLoaded,
            entries: Object.keys(WallpaperProbeService.cacheEntries).length,
            maximumEntries: WallpaperProbeService.maximumCacheEntries
        });
    }
    function wallpaperPoster(path: string): bool {
        return WallpaperPosterService.request(WallpaperProbeService.recordFor(path));
    }
    function wallpaperPosterStatus(path: string): string {
        return JsonFormat.stringify(WallpaperPosterService.recordFor(path));
    }
    function wallpaperPosterCancel(): void {
        WallpaperPosterService.cancelAll();
    }
    function wallpaperProjects(): string {
        return JsonFormat.stringify(WallpaperProjectService.snapshot());
    }
    function wallpaperProject(projectId: string): string {
        return JsonFormat.stringify(WallpaperProjectService.projectSnapshot(projectId));
    }
    function wallpaperProjectCreate(name: string): string {
        return WallpaperProjectService.createProject(name);
    }
    function wallpaperProjectUpsert(document: string): bool {
        return WallpaperProjectService.upsertJson(document);
    }
    function wallpaperProjectRemove(projectId: string): bool {
        return WallpaperProjectService.removeProject(projectId);
    }
    function wallpaperProjectSelect(projectId: string): bool {
        return WallpaperProjectService.selectProject(projectId);
    }
    function wallpaperProjectRelink(projectId: string, assetId: string, sourcePath: string, portablePath: string): bool {
        return WallpaperProjectService.relinkAsset(projectId, assetId, sourcePath, portablePath);
    }
    function wallpaperProjectImportAssets(projectId: string, candidates: string): string {
        return JsonFormat.stringify(WallpaperProjectService.importAssetsJson(projectId, candidates));
    }
    function wallpaperDraftCreate(projectId: string): string {
        return WallpaperDraftWorkspaceService.createDraft(projectId);
    }
    function wallpaperDraftDiscard(workspaceId: string, confirmation: string): bool {
        return WallpaperDraftWorkspaceService.discardDraft(workspaceId, confirmation);
    }
    function wallpaperDraftStatus(): string {
        return JsonFormat.stringify(WallpaperDraftWorkspaceService.snapshot());
    }
    function wallpaperDraftCopy(workspaceId: string, sourcePath: string, role: string, assetId: string): string {
        return WallpaperDraftCopyService.enqueue(workspaceId, sourcePath, role, assetId);
    }
    function wallpaperDraftCopyCancel(jobId: string): bool {
        return WallpaperDraftCopyService.cancel(jobId);
    }
    function wallpaperDraftCopyStatus(): string {
        return JsonFormat.stringify(WallpaperDraftCopyService.snapshot());
    }
    function wallpaperDraftDerivativeRequest(workspaceId: string, assetId: string, role: string): bool {
        if (Quickshell.env("QS_TEST_MODE") !== "1")
            return false;
        return WallpaperDraftDerivativeService.request(workspaceId, assetId, role);
    }
    function wallpaperDraftDerivativeCancel(workspaceId: string, assetId: string, role: string): bool {
        if (Quickshell.env("QS_TEST_MODE") !== "1")
            return false;
        return WallpaperDraftDerivativeService.cancel(workspaceId, assetId, role);
    }
    function wallpaperDraftDerivativeStatus(): string {
        return JsonFormat.stringify(WallpaperDraftDerivativeService.snapshot());
    }
    function wallpaperProjectsReplace(document: string): bool {
        return WallpaperProjectService.replaceJson(document);
    }
    function wallpaperProjectInspect(projectId: string): bool {
        return WallpaperProjectAvailabilityService.inspect(projectId);
    }
    function wallpaperProjectAvailability(): string {
        return JsonFormat.stringify(WallpaperProjectAvailabilityService.snapshot());
    }
    function wallpaperProjectRuntimePlan(): string {
        return JsonFormat.stringify(WallpaperProjectAvailabilityService.runtimePlan());
    }
    function wallpaperProjectApplySuggestedRelink(assetId: string): bool {
        return WallpaperProjectAvailabilityService.applySuggestedRelink(assetId);
    }
    function wallpaperEditorOpen(screen: string): void {
        WallpaperEditorService.open(screen);
    }
    function wallpaperEditorClose(): void {
        WallpaperEditorService.close();
    }
    function wallpaperEditorToggle(screen: string): void {
        WallpaperEditorService.toggle(screen);
    }
    function wallpaperEditorStatus(): string {
        return JsonFormat.stringify(WallpaperEditorService.snapshot());
    }
    function wallpaperEditorSelectAsset(assetId: string): bool {
        return WallpaperEditorService.selectAsset(assetId);
    }
    function wallpaperEditorPickerOpen(): bool {
        return WallpaperEditorService.openPicker();
    }
    function wallpaperEditorPickerCancel(): void {
        WallpaperEditorService.cancelPicker();
    }
    function wallpaperEditorSaveAsOpen(): bool {
        return WallpaperEditorService.openSaveAs();
    }
    function wallpaperEditorSaveAsClose(): void {
        WallpaperEditorService.closeSaveAs();
    }
    function wallpaperEditorSaveAsParent(path: string): void {
        WallpaperEditorService.chooseSaveParent(path);
    }
    function wallpaperEditorSaveAsName(name: string): void {
        WallpaperEditorService.setSaveFolderName(name);
    }
    function wallpaperEditorSaveAsCheck(): bool {
        return WallpaperEditorService.finishSaveAsReview();
    }
    function wallpaperEditorOpenProjectPicker(): bool {
        return WallpaperEditorService.openProjectPicker();
    }
    function wallpaperEditorOpenProjectCancel(): bool {
        return WallpaperEditorOpenService.cancelPicker();
    }
    function wallpaperEditorOpenProjectPath(path: string): bool {
        return WallpaperEditorOpenService.choose(path);
    }
    function wallpaperEditorOpenProjectStatus(): string {
        return JsonFormat.stringify(WallpaperEditorOpenService.snapshot());
    }
    function wallpaperEditorImportPath(path: string): bool {
        return WallpaperEditorService.requestImport([path]);
    }
    function wallpaperChooseDirectory(): void {
        SettingsService.openWallpaperDirectoryPicker();
    }
    function wallpaperOpenOptions(): void {
        SettingsService.openWallpaperOptions();
    }

    function wallpaperSetGlobal(path: string): bool {
        return WallpaperAssignmentService.setGlobal(path);
    }
    function wallpaperClearGlobal(): void {
        WallpaperAssignmentService.clearGlobal();
    }
    function wallpaperSetScreen(screen: string, path: string): bool {
        return WallpaperAssignmentService.setForScreen(screen, path);
    }
    function wallpaperClearScreen(screen: string): void {
        WallpaperAssignmentService.clearScreen(screen);
    }
    function wallpaperForScreen(screen: string): string {
        return WallpaperAssignmentService.wallpaperForScreen(screen);
    }
    function wallpaperForLockScreen(screen: string): string {
        return WallpaperAssignmentService.wallpaperForLockScreen(screen);
    }
    function wallpaperSetLock(path: string): bool {
        return WallpaperAssignmentService.setLock(path);
    }
    function wallpaperUseDesktopForLock(): void {
        WallpaperAssignmentService.useDesktopForLock();
    }
    function wallpaperPlacement(target: string, screen: string, path: string): string {
        return JsonFormat.stringify(WallpaperAssignmentService.placementFor(target, screen, path));
    }
    function wallpaperSetPlacement(target: string, screen: string, path: string, zoom: real, panX: real, panY: real, rotation: int): bool {
        return WallpaperAssignmentService.setPlacement(target, screen, path, zoom, panX, panY, rotation);
    }
    function wallpaperClearPlacement(target: string, screen: string, path: string): void {
        WallpaperAssignmentService.clearPlacement(target, screen, path);
    }
    function wallpaperAssignments(): string {
        return JsonFormat.stringify(WallpaperAssignmentService.snapshot());
    }
    function wallpaperAutomationOverrides(): string {
        return JsonFormat.stringify(WallpaperAutomationOverrideService.snapshot());
    }
    function wallpaperAutomationResumeAll(): bool {
        return WallpaperAutomationOverrideService.resumeAll();
    }
    function wallpaperAutomationResumeScreen(screen: string): bool {
        return WallpaperAutomationOverrideService.resumeScreen(screen);
    }
    function wallpaperPlaylists(): string {
        return JsonFormat.stringify(WallpaperPlaylistService.snapshot());
    }
    function wallpaperPlaylistsReplace(document: string): bool {
        return WallpaperPlaylistService.replaceJson(document);
    }
    function wallpaperPlaylistCreate(name: string, mode: string): string {
        return WallpaperPlaylistService.createPlaylist(name, mode);
    }
    function wallpaperPlaylistRemove(id: string): bool {
        return WallpaperPlaylistService.removePlaylist(id);
    }
    function wallpaperPlaylistRename(id: string, name: string): bool {
        return WallpaperPlaylistService.renamePlaylist(id, name);
    }
    function wallpaperPlaylistConfigure(id: string, mode: string, seed: int): bool {
        return WallpaperPlaylistService.configurePlaylist(id, mode, seed);
    }
    function wallpaperPlaylistEntryAdd(id: string, path: string, durationMs: int): string {
        return WallpaperPlaylistService.addEntry(id, path, durationMs);
    }
    function wallpaperPlaylistEntryRemove(id: string, entryId: string): bool {
        return WallpaperPlaylistService.removeEntry(id, entryId);
    }
    function wallpaperPlaylistEntryUpdate(id: string, entryId: string, path: string, durationMs: int): bool {
        return WallpaperPlaylistService.updateEntry(id, entryId, path, durationMs);
    }
    function wallpaperPlaylistEntryMove(id: string, entryId: string, position: int): bool {
        return WallpaperPlaylistService.moveEntry(id, entryId, position);
    }
    function wallpaperPlaylistOrder(id: string): string {
        return JsonFormat.stringify(WallpaperPlaylistService.resolvedEntries(id));
    }
    function wallpaperPlaylistSchedulerStatus(): string {
        return JsonFormat.stringify(WallpaperPlaylistSchedulerService.snapshot());
    }
    function wallpaperPlaylistApplicationStatus(): string {
        return JsonFormat.stringify(WallpaperPlaylistApplicationService.snapshot());
    }
    function wallpaperPlaylistSchedulerRefresh(nowMs: real): bool {
        if (Quickshell.env("QS_TEST_MODE") !== "1")
            return false;
        return WallpaperPlaylistSchedulerService.reconcile(nowMs, "ipc-test");
    }
    function wallpaperPlaylistPlan(screen: string, nowMs: real, entryId: string, startedAtMs: real): string {
        return JsonFormat.stringify(WallpaperPlaylistSchedulerService.preview(screen, nowMs, entryId, startedAtMs));
    }
    function wallpaperPlaylistsClear(): bool {
        return WallpaperPlaylistService.clear();
    }
    function wallpaperPlaylistsValidate(): bool {
        return WallpaperPlaylistService.validate();
    }
    function wallpaperPlaylistTargets(): string {
        return JsonFormat.stringify(WallpaperPlaylistTargetService.snapshot());
    }
    function wallpaperPlaylistForScreen(screen: string): string {
        return WallpaperPlaylistTargetService.playlistForScreen(screen);
    }
    function wallpaperPlaylistSetGlobal(id: string): bool {
        return WallpaperPlaylistTargetService.setGlobal(id);
    }
    function wallpaperPlaylistClearGlobal(): bool {
        return WallpaperPlaylistTargetService.clearGlobal();
    }
    function wallpaperPlaylistSetScreen(screen: string, id: string): bool {
        return WallpaperPlaylistTargetService.setForScreen(screen, id);
    }
    function wallpaperPlaylistClearScreen(screen: string): bool {
        return WallpaperPlaylistTargetService.clearScreen(screen);
    }
    function wallpaperTimeRules(): string {
        return JsonFormat.stringify(WallpaperTimeRuleService.snapshot());
    }
    function wallpaperTimeRulesReplace(document: string): bool {
        return WallpaperTimeRuleService.replaceJson(document);
    }
    function wallpaperTimeRuleCreate(name: string, playlistId: string, screen: string, days: string, startMinute: int, endMinute: int, priority: int): string {
        return WallpaperTimeRuleService.createRule(name, playlistId, screen, days, startMinute, endMinute, priority);
    }
    function wallpaperTimeRuleUpdate(id: string, name: string, playlistId: string, screen: string, days: string, startMinute: int, endMinute: int, priority: int, enabled: bool): bool {
        return WallpaperTimeRuleService.updateRule(id, name, playlistId, screen, days, startMinute, endMinute, priority, enabled);
    }
    function wallpaperTimeRuleSetEnabled(id: string, enabled: bool): bool {
        return WallpaperTimeRuleService.setEnabled(id, enabled);
    }
    function wallpaperTimeRuleRemove(id: string): bool {
        return WallpaperTimeRuleService.removeRule(id);
    }
    function wallpaperTimeRulesClear(): bool {
        return WallpaperTimeRuleService.clear();
    }
    function wallpaperHooks(): string {
        return JsonFormat.stringify(WallpaperHookService.snapshot());
    }
    function wallpaperHooksReplace(document: string): bool {
        return WallpaperHookService.replaceJson(document);
    }
    function wallpaperHookCreate(name: string, phase: string, executable: string, argumentsJson: string, screen: string, timeoutMs: int, priority: int): string {
        return WallpaperHookService.createHook(name, phase, executable, argumentsJson, screen, timeoutMs, priority);
    }
    function wallpaperHookUpdate(id: string, name: string, phase: string, executable: string, argumentsJson: string, screen: string, timeoutMs: int, priority: int, enabled: bool): bool {
        return WallpaperHookService.updateHook(id, name, phase, executable, argumentsJson, screen, timeoutMs, priority, enabled);
    }
    function wallpaperHookSetEnabled(id: string, enabled: bool): bool {
        return WallpaperHookService.setEnabled(id, enabled);
    }
    function wallpaperHookRemove(id: string): bool {
        return WallpaperHookService.removeHook(id);
    }
    function wallpaperHooksClear(): bool {
        return WallpaperHookService.clear();
    }
    function wallpaperHookExecutorStatus(): string {
        return JsonFormat.stringify(WallpaperHookExecutorService.snapshot());
    }
    function wallpaperHookStatus(): string {
        return JsonFormat.stringify(WallpaperHookDiagnosticsService.snapshot());
    }
    function wallpaperHookRunTest(phase: string, contextJson: string): string {
        if (Quickshell.env("QS_TEST_MODE") !== "1")
            return "";
        try {
            return WallpaperHookExecutorService.runPhase(phase, JSON.parse(contextJson));
        } catch (exception) {
            return "";
        }
    }
    function wallpaperHookCancelTest(runId: string): bool {
        if (Quickshell.env("QS_TEST_MODE") !== "1")
            return false;
        return WallpaperHookExecutorService.cancelRun(runId, "ipc-test-cancel");
    }
    function wallpaperRenderStatus(): string {
        return JsonFormat.stringify(WallpaperRenderService.snapshot());
    }
    function wallpaperTriggerTrace(nowMs: int, lastFiredJson: string): string {
        let lastFired = ({});
        try {
            const parsed = JSON.parse(lastFiredJson || "{}");
            if (parsed && typeof parsed === "object")
                lastFired = parsed;
        } catch (exception) {
            lastFired = ({});
        }
        return JsonFormat.stringify(WallpaperTimelineService.triggerDecisionTrace(nowMs, lastFired));
    }
    function wallpaperNextTrigger(playheadMs: int, durationMs: int, loop: bool): string {
        return JsonFormat.stringify(WallpaperTimelineService.nextTrigger(playheadMs, durationMs, loop));
    }
    function wallpaperTriggerActions(markerId: string): string {
        const project = WallpaperProjectService.projectSnapshot(WallpaperProjectService.activeProjectId);
        const marker = (project?.project?.markers || []).find(entry => entry.id === String(markerId || ""));
        return JsonFormat.stringify(marker?.actions || []);
    }
    function wallpaperMarkerActionAdd(markerId: string, actionJson: string): bool {
        try {
            return WallpaperTimelineService.markerActionEdit(markerId, "", "add", JSON.parse(actionJson || "{}"));
        } catch (exception) {
            return false;
        }
    }
    function wallpaperMarkerActionUpdate(markerId: string, actionId: string, changesJson: string): bool {
        try {
            return WallpaperTimelineService.markerActionEdit(markerId, actionId, "update", JSON.parse(changesJson || "{}"));
        } catch (exception) {
            return false;
        }
    }
    function wallpaperMarkerActionRemove(markerId: string, actionId: string): bool {
        return WallpaperTimelineService.markerActionEdit(markerId, actionId, "remove", null);
    }
    function wallpaperDiagnostics(): string {
        return JsonFormat.stringify(WallpaperDiagnosticsService.snapshot());
    }
    function wallpaperOcclusionStatus(): string {
        return JsonFormat.stringify(WallpaperOcclusionService.snapshot());
    }
    function wallpaperMonitorPowerStatus(): string {
        return JsonFormat.stringify(WallpaperMonitorPowerService.snapshot());
    }
    function wallpaperGuardrails(): string {
        return JsonFormat.stringify(WallpaperGuardrailService.snapshot());
    }
    function wallpaperGuardrailFor(path: string): string {
        return JsonFormat.stringify(WallpaperGuardrailService.assessment("Inspection", path));
    }
    function wallpaperOptimize(target: string, path: string): bool {
        return WallpaperOptimizationService.request(target, path);
    }
    function wallpaperOptimizationSetScale(target: string, path: string, multiplier: real): bool {
        return WallpaperOptimizationPolicyService.setResolutionScale(target, path, multiplier);
    }
    function wallpaperOptimizationScales(target: string, path: string): string {
        return JsonFormat.stringify({
            mode: WallpaperOptimizationPolicyService.resolutionMode(),
            selected: WallpaperOptimizationPolicyService.selectedResolutionScale(target, path),
            maximumCustom: WallpaperOptimizationPolicyService.maximumResolutionScale(target, path),
            frameRate: {
                mode: WallpaperOptimizationPolicyService.frameRateMode(),
                selected: WallpaperOptimizationPolicyService.selectedFrameRate(path),
                maximumCustom: WallpaperOptimizationPolicyService.sourceFrameRate(path),
                enabled: WallpaperOptimizationPolicyService.settingsFrameRateModes()
            },
            bitRateMbps: {
                mode: WallpaperOptimizationPolicyService.bitRateMode(),
                selected: WallpaperOptimizationPolicyService.selectedBitRate(path),
                maximumCustom: WallpaperOptimizationPolicyService.sourceBitRateMbps(path),
                enabled: WallpaperOptimizationPolicyService.settingsBitRateModes()
            },
            available: WallpaperOptimizationPolicyService.availableResolutionScales(target, path),
            candidates: WallpaperOptimizationPolicyService.resolutionScales.map(multiplier => ({
                        multiplier: multiplier,
                        dimensions: WallpaperOptimizationPolicyService.candidateDimensions(target, path, multiplier),
                        available: WallpaperOptimizationPolicyService.scaleAvailable(target, path, multiplier)
                    }))
        });
    }
    function wallpaperOptimizationStatus(path: string): string {
        return JsonFormat.stringify(WallpaperOptimizationService.recordFor(path));
    }
    function wallpaperOptimizationRecipe(target: string, path: string): string {
        return JsonFormat.stringify(WallpaperOptimizationPolicyService.recipeSnapshot(target, path));
    }
    function wallpaperOptimizationCancel(): void {
        WallpaperOptimizationService.cancel();
    }
    function wallpaperOptimizationClearCache(): bool {
        return WallpaperOptimizationService.clearCache();
    }
    function wallpaperOptimizationCacheStatus(): string {
        return JsonFormat.stringify(WallpaperOptimizationService.cacheSnapshot());
    }
    function wallpaperCacheScan(): bool {
        return WallpaperCacheService.scan();
    }
    function wallpaperCacheStatus(): string {
        return JsonFormat.stringify(WallpaperCacheService.snapshot());
    }
    function wallpaperCacheCleanupPlan(): string {
        return JsonFormat.stringify(WallpaperCacheService.buildPlan());
    }
    function wallpaperCacheCleanupExecute(): bool {
        return WallpaperCacheService.executeCleanup();
    }
    function cacheStatus(): string {
        return JsonFormat.stringify(CacheService.snapshot());
    }
    function cacheLruCandidates(maximum: int): string {
        return JsonFormat.stringify(CacheService.lruCandidates(maximum));
    }
    function monitors(): string {
        const renderers = WallpaperRenderService.snapshot();
        const overrides = WallpaperAssignmentService.screenWallpapers;
        return JsonFormat.stringify(Quickshell.screens.map(screen => {
            const name = String(screen.name || "");
            return {
                name: name,
                width: screen.width,
                height: screen.height,
                scale: screen.devicePixelRatio,
                wallpaper: WallpaperAssignmentService.wallpaperForScreen(name),
                wallpaperOverride: Boolean(overrides[name]),
                renderer: renderers[name] || {
                    path: "",
                    state: "unavailable",
                    error: "Renderer is not available"
                }
            };
        }));
    }
}
