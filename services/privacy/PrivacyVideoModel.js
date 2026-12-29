.pragma library

function text(value) {
    return String(value ?? "").trim();
}

function classify(source) {
    const properties = source?.properties || ({});
    const details = [source?.name, source?.description, properties["node.name"], properties["media.name"], properties["application.name"], properties["factory.name"]].map(text).join(" ").toLowerCase();
    if (/(xdg-desktop-portal|xdpw|screencast|screen-cast|screen capture|screen share|hyprland-share-picker)/.test(details) || properties["media.role"] === "Screen")
        return "screen";
    if (properties["device.api"] === "v4l2" || properties["api.v4l2.path"] || /(camera|webcam|v4l2|libcamera)/.test(details))
        return "camera";
    return "video";
}

function snapshot(groups) {
    const paths = [];
    const seen = new Set();
    for (const group of Array.isArray(groups) ? groups : []) {
        const source = group?.source;
        const target = group?.target;
        const sourceProperties = source?.properties || ({});
        const targetProperties = target?.properties || ({});
        const sourceClass = text(sourceProperties["media.class"]);
        const targetClass = text(targetProperties["media.class"]);
        if (sourceClass !== "Video/Source" || !targetClass.includes("Video"))
            continue;
        const sourceId = Number(source?.id) || 0;
        const targetId = Number(target?.id) || 0;
        if (sourceId <= 0 || targetId <= 0 || seen.has(sourceId + ":" + targetId))
            continue;
        seen.add(sourceId + ":" + targetId);
        paths.push({
            key: sourceId + ":" + targetId,
            kind: classify(source),
            application: text(targetProperties["application.name"] || target?.name).slice(0, 100)
        });
    }
    paths.sort((a, b) => a.key.localeCompare(b.key));
    return {
        cameraActive: paths.some(path => path.kind === "camera"),
        screenShareActive: paths.some(path => path.kind === "screen"),
        videoActive: paths.some(path => path.kind === "video"),
        paths: paths
    };
}
