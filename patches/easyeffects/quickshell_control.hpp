#pragma once

#include "convolver.hpp"
#include "easyeffects_db_convolver.h"
#include "easyeffects_db_rnnoise.h"
#include "easyeffects_db_streaminputs.h"
#include "easyeffects_db_streamoutputs.h"
#include "equalizer.hpp"
#include "midside_equalizer.hpp"
#include "pipeline_type.hpp"
#include "presets_manager.hpp"
#include "pw_manager.hpp"
#include "rnnoise.hpp"
#include "stream_input_effects.hpp"
#include "stream_output_effects.hpp"
#include "tags_plugin_name.hpp"
#include <QChar>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QMetaObject>
#include <QStandardPaths>
#include <QString>
#include <QStringList>
#include <QUrl>
#include <algorithm>
#include <optional>

namespace quickshell_control {

inline auto pipeline(const QString &value) -> std::optional<PipelineType> {
    if (value == QStringLiteral("input")) {
        return PipelineType::input;
    }
    if (value == QStringLiteral("output")) {
        return PipelineType::output;
    }
    return std::nullopt;
}

inline auto plugins(PipelineType value) -> QStringList {
    return value == PipelineType::input ? DbStreamInputs::plugins() : DbStreamOutputs::plugins();
}

inline void set_plugins(PipelineType value, const QStringList &items) {
    if (value == PipelineType::input) {
        DbStreamInputs::setPlugins(items);
    } else {
        DbStreamOutputs::setPlugins(items);
    }
}

inline auto persist_plugins(PipelineType value, const QStringList &before, const QStringList &after) -> bool {
    set_plugins(value, after);
    if (plugins(value) == after) {
        return true;
    }
    set_plugins(value, before);
    return false;
}

inline auto exclusions(PipelineType value) -> QStringList {
    return value == PipelineType::input ? DbStreamInputs::blocklist() : DbStreamOutputs::blocklist();
}

inline void set_exclusions(PipelineType value, const QStringList &items) {
    if (value == PipelineType::input) {
        DbStreamInputs::setBlocklist(items);
    } else {
        DbStreamOutputs::setBlocklist(items);
    }
}

inline auto persist_exclusions(PipelineType value, const QStringList &before, const QStringList &after) -> bool {
    set_exclusions(value, after);
    if (exclusions(value) == after) {
        return true;
    }
    set_exclusions(value, before);
    return false;
}

inline auto valid_exclusion(const QString &value) -> bool {
    if (value.isEmpty() || value.size() > 128 || value.trimmed() != value) {
        return false;
    }
    for (const auto ch : value) {
        if (!ch.isPrint() || ch == QChar::ReplacementCharacter) {
            return false;
        }
    }
    return true;
}

inline auto valid_preset(const QString &name) -> bool {
    if (name.isEmpty() || name.size() > 100 || name.trimmed() != name || name.startsWith(u'.')) {
        return false;
    }
    for (const auto ch : name) {
        if (!ch.isPrint() || ch == QChar::ReplacementCharacter || ch == u'/' || ch == u'\\') {
            return false;
        }
    }
    return true;
}

inline auto autoload_profiles(PipelineType target) -> QJsonArray {
    const auto directory =
        QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) +
        (target == PipelineType::input ? QStringLiteral("/autoload/input") : QStringLiteral("/autoload/output"));
    QJsonArray profiles;
    for (const auto &name : QDir(directory).entryList({QStringLiteral("*.json")}, QDir::Files, QDir::Name)) {
        if (profiles.size() >= 128) {
            break;
        }
        QFile file(directory + u'/' + name);
        if (!file.open(QIODevice::ReadOnly)) {
            continue;
        }
        const auto document = QJsonDocument::fromJson(file.read(16384));
        if (!document.isObject()) {
            continue;
        }
        const auto value = document.object();
        if (!value.value("device").isString() || !value.value("preset-name").isString() ||
            !value.value("device-profile").isString()) {
            continue;
        }
        profiles.append(value);
    }
    return profiles;
}

inline auto encoded_profiles(PipelineType target) -> QString {
    return QStringLiteral("ok:") + QString::fromLatin1(QUrl::toPercentEncoding(QString::fromUtf8(
                                       QJsonDocument(autoload_profiles(target)).toJson(QJsonDocument::Compact))));
}

inline auto plugin(PipelineType target, const QString &name) -> PluginBase * {
    if (!plugins(target).contains(name)) {
        return nullptr;
    }
    auto *owner = target == PipelineType::input ? static_cast<EffectsBase *>(StreamInputEffects::singletonInstance)
                                                : static_cast<EffectsBase *>(StreamOutputEffects::singletonInstance);
    if (owner == nullptr) {
        return nullptr;
    }
    auto &items = owner->get_plugins_map();
    const auto found = items.find(name);
    return found == items.end() ? nullptr : found->second.get();
}

inline auto valid_effect_file(const QString &path, const QString &operation) -> bool {
    if (path.isEmpty() || path.size() > 512 || !QDir::isAbsolutePath(path)) {
        return false;
    }
    for (const auto ch : path) {
        if (!ch.isPrint() || ch == QChar::ReplacementCharacter) {
            return false;
        }
    }
    const QFileInfo file(path);
    if (operation == QStringLiteral("import-impulse")) {
        return (path.endsWith(QStringLiteral(".irs"), Qt::CaseInsensitive) ||
                path.endsWith(QStringLiteral(".wav"), Qt::CaseInsensitive) ||
                path.endsWith(QStringLiteral(".sofa"), Qt::CaseInsensitive)) &&
               file.isFile() && file.isReadable() && file.size() <= 104857600;
    }
    if (operation == QStringLiteral("import-model")) {
        return path.endsWith(QStringLiteral(".rnnn"), Qt::CaseInsensitive) && file.isFile() && file.isReadable() &&
               file.size() <= 33554432;
    }
    if (!path.endsWith(QStringLiteral(".txt"), Qt::CaseInsensitive)) {
        return false;
    }
    return operation == QStringLiteral("export-apo")
               ? QFileInfo(file.absolutePath()).isDir() && QFileInfo(file.absolutePath()).isWritable()
               : file.isFile() && file.isReadable() && file.size() <= 1048576;
}

inline auto response(const QString &command) -> QString {
    const auto parts = command.split(u':');
    const auto action = parts.value(0);
    if (action == QStringLiteral("qs_output_route") && parts.size() == 1) {
        return QStringLiteral("ok:") + (DbStreamOutputs::useDefaultOutputDevice() ? u'1' : u'0') + u':' +
               QString::fromLatin1(QUrl::toPercentEncoding(DbStreamOutputs::outputDevice()));
    }
    if (action == QStringLiteral("qs_output_follow") && parts.size() == 2 && parts.at(1) == QStringLiteral("1")) {
        const auto beforeFollow = DbStreamOutputs::useDefaultOutputDevice();
        const auto beforeDevice = DbStreamOutputs::outputDevice();
        DbStreamOutputs::setUseDefaultOutputDevice(true);
        if (DbStreamOutputs::useDefaultOutputDevice()) {
            return QStringLiteral("ok:1");
        }
        DbStreamOutputs::setOutputDevice(beforeDevice);
        DbStreamOutputs::setUseDefaultOutputDevice(beforeFollow);
        return QStringLiteral("error:write-unconfirmed");
    }
    if (action == QStringLiteral("qs_output_target") && parts.size() == 2) {
        const auto name = QUrl::fromPercentEncoding(parts.at(1).toUtf8());
        if (name.isEmpty() || name.size() > 256 || name.trimmed() != name) {
            return QStringLiteral("error:invalid-device");
        }
        const auto node = pw::Manager::self().model_nodes.get_node_by_name(name);
        if (node.serial == SPA_ID_INVALID || node.media_class != QStringLiteral("Audio/Sink") ||
            node.name == QStringLiteral("easyeffects_sink")) {
            return QStringLiteral("error:device-unavailable");
        }
        const auto beforeFollow = DbStreamOutputs::useDefaultOutputDevice();
        const auto beforeDevice = DbStreamOutputs::outputDevice();
        DbStreamOutputs::setUseDefaultOutputDevice(false);
        DbStreamOutputs::setOutputDevice(name);
        if (!DbStreamOutputs::useDefaultOutputDevice() && DbStreamOutputs::outputDevice() == name) {
            return QStringLiteral("ok:") + parts.at(1);
        }
        DbStreamOutputs::setOutputDevice(beforeDevice);
        DbStreamOutputs::setUseDefaultOutputDevice(beforeFollow);
        return QStringLiteral("error:write-unconfirmed");
    }
    if (action == QStringLiteral("qs_capabilities") && parts.size() == 1) {
        return QStringLiteral("qs-ee-v1:chain,exclusions,effect-actions,effect-files");
    }
    if (action == QStringLiteral("qs_effect_catalog") && parts.size() == 1) {
        return QStringLiteral("ok:") + tags::plugin_name::Model::self().getBaseNames().join(u',');
    }
    if (parts.size() < 2) {
        return QStringLiteral("error:invalid-command");
    }
    const auto target = pipeline(parts.at(1));
    if (!target.has_value()) {
        return QStringLiteral("error:invalid-pipeline");
    }
    if (action == QStringLiteral("qs_effect_action") && parts.size() == 4) {
        const auto name = parts.at(2);
        auto *effect = plugin(*target, name);
        if (effect == nullptr) {
            return QStringLiteral("error:effect-missing");
        }
        const auto operation = parts.at(3);
        if (operation == QStringLiteral("reset")) {
            effect->reset();
        } else if ((operation == QStringLiteral("flat") || operation == QStringLiteral("frequencies") ||
                    operation == QStringLiteral("sort")) &&
                   (dynamic_cast<Equalizer *>(effect) != nullptr ||
                    dynamic_cast<MidSideEqualizer *>(effect) != nullptr)) {
            const auto method = operation == QStringLiteral("flat")          ? "flatResponse"
                                : operation == QStringLiteral("frequencies") ? "calculateFrequencies"
                                                                             : "sortBands";
            if (!QMetaObject::invokeMethod(effect, method, Qt::DirectConnection)) {
                return QStringLiteral("error:action-unavailable");
            }
        } else if (operation == QStringLiteral("reset-history") &&
                   (name.startsWith(QStringLiteral("autogain#")) || name.startsWith(QStringLiteral("level_meter#")) ||
                    name.startsWith(QStringLiteral("pitch#")) || name.startsWith(QStringLiteral("deepfilternet#")))) {
            if (!QMetaObject::invokeMethod(effect, "resetHistory", Qt::DirectConnection)) {
                return QStringLiteral("error:action-unavailable");
            }
        } else {
            return QStringLiteral("error:action-unavailable");
        }
        return QStringLiteral("ok:") + operation;
    }
    if (action == QStringLiteral("qs_effect_file") && parts.size() == 5) {
        const auto name = parts.at(2);
        auto *effect = plugin(*target, name);
        if (effect == nullptr) {
            return QStringLiteral("error:effect-unavailable");
        }
        const auto operation = parts.at(3);
        const auto path = QUrl::fromPercentEncoding(parts.at(4).toUtf8());
        if (operation == QStringLiteral("import-impulse") && dynamic_cast<Convolver *>(effect) != nullptr) {
            if (!valid_effect_file(path, operation)) {
                return QStringLiteral("error:invalid-file");
            }
            const auto directory =
                QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + QStringLiteral("/irs");
            const auto before =
                QDir(directory).entryList({QStringLiteral("*.irs"), QStringLiteral("*.sofa")}, QDir::Files);
            if (presets::Manager::self().importImpulses({QUrl::fromLocalFile(path).toString()}) != 0) {
                return QStringLiteral("error:file-failed");
            }
            const auto after =
                QDir(directory).entryList({QStringLiteral("*.irs"), QStringLiteral("*.sofa")}, QDir::Files);
            QString imported;
            for (const auto &file : after) {
                if (!before.contains(file)) {
                    imported = QFileInfo(file).completeBaseName();
                    break;
                }
            }
            auto *settings = db::Manager::self().get_plugin_db<DbConvolver>(*target, name);
            if (settings == nullptr || imported.isEmpty()) {
                return QStringLiteral("error:readback-failed");
            }
            settings->setKernelName(imported);
            return settings->kernelName() == imported ? QStringLiteral("ok:") + operation
                                                      : QStringLiteral("error:readback-failed");
        }
        if (operation == QStringLiteral("import-model") && dynamic_cast<RNNoise *>(effect) != nullptr) {
            if (!valid_effect_file(path, operation)) {
                return QStringLiteral("error:invalid-file");
            }
            if (presets::Manager::self().importRNNoiseModel({QUrl::fromLocalFile(path).toString()}) != 0) {
                return QStringLiteral("error:file-failed");
            }
            auto *settings = db::Manager::self().get_plugin_db<DbRNNoise>(*target, name);
            const auto imported = QFileInfo(path).completeBaseName();
            if (settings == nullptr || imported.isEmpty()) {
                return QStringLiteral("error:readback-failed");
            }
            settings->setModelName(imported);
            settings->setUseStandardModel(false);
            return settings->modelName() == imported && !settings->useStandardModel()
                       ? QStringLiteral("ok:") + operation
                       : QStringLiteral("error:readback-failed");
        }
        auto *stereo = dynamic_cast<Equalizer *>(effect);
        auto *midside = dynamic_cast<MidSideEqualizer *>(effect);
        if (stereo == nullptr && midside == nullptr) {
            return QStringLiteral("error:effect-unavailable");
        }
        const auto reading = operation == QStringLiteral("import-apo") || operation == QStringLiteral("import-graphic");
        if ((!reading && operation != QStringLiteral("export-apo")) || !valid_effect_file(path, operation)) {
            return QStringLiteral("error:invalid-file");
        }
        const auto url = QUrl::fromLocalFile(path).toString();
        bool accepted = false;
        if (stereo != nullptr) {
            accepted = operation == QStringLiteral("import-apo")       ? stereo->importApoPreset({url})
                       : operation == QStringLiteral("import-graphic") ? stereo->importApoGraphicEqPreset({url})
                                                                       : stereo->exportApoPreset(url);
        } else {
            accepted = operation == QStringLiteral("import-apo")       ? midside->importApoPreset({url})
                       : operation == QStringLiteral("import-graphic") ? midside->importApoGraphicEqPreset({url})
                                                                       : midside->exportApoPreset(url);
        }
        return accepted ? QStringLiteral("ok:") + operation : QStringLiteral("error:file-failed");
    }
    if (action == QStringLiteral("qs_effect_list") && parts.size() == 2) {
        return QStringLiteral("ok:") + plugins(*target).join(u',');
    }
    if (action == QStringLiteral("qs_exclusion_list") && parts.size() == 2) {
        QStringList encoded;
        for (const auto &name : exclusions(*target)) {
            encoded.append(QString::fromLatin1(QUrl::toPercentEncoding(name)));
        }
        return QStringLiteral("ok:") + encoded.join(u',');
    }
    if (action == QStringLiteral("qs_autoload_list") && parts.size() == 2) {
        return encoded_profiles(*target);
    }
    if (action == QStringLiteral("qs_preset_save") && parts.size() == 3) {
        const auto preset = QUrl::fromPercentEncoding(parts.at(2).toUtf8());
        if (!valid_preset(preset)) {
            return QStringLiteral("error:invalid-preset");
        }
        auto &manager = presets::Manager::self();
        for (const auto &path : manager.get_local_presets_paths(*target)) {
            if (QString::fromStdString(path.stem().string()) == preset) {
                return QStringLiteral("error:preset-exists");
            }
        }
        if (!manager.add(*target, preset)) {
            return QStringLiteral("error:write-unconfirmed");
        }
        if (!manager.loadLocalPresetFile(*target, preset)) {
            manager.remove(*target, preset);
            return QStringLiteral("error:load-unconfirmed");
        }
        return QStringLiteral("ok:") + parts.at(2);
    }
    if (action == QStringLiteral("qs_autoload_set") && parts.size() == 4) {
        const auto preset = QUrl::fromPercentEncoding(parts.at(2).toUtf8());
        const auto device = QUrl::fromPercentEncoding(parts.at(3).toUtf8());
        if (!valid_preset(preset) || device.isEmpty() || device.size() > 256 || device.trimmed() != device) {
            return QStringLiteral("error:invalid-autoload");
        }
        const auto node = pw::Manager::self().model_nodes.get_node_by_name(device);
        const auto mediaClass =
            *target == PipelineType::input ? QStringLiteral("Audio/Source") : QStringLiteral("Audio/Sink");
        if (node.serial == SPA_ID_INVALID || node.media_class != mediaClass ||
            node.name.startsWith(QStringLiteral("easyeffects_"))) {
            return QStringLiteral("error:device-unavailable");
        }
        auto &manager = presets::Manager::self();
        bool presetFound = false;
        for (const auto &path : manager.get_local_presets_paths(*target)) {
            if (QString::fromStdString(path.stem().string()) == preset) {
                presetFound = true;
                break;
            }
        }
        if (!presetFound) {
            return QStringLiteral("error:preset-unavailable");
        }
        manager.addAutoload(*target, preset, node.name, node.description, node.device_route_description);
        for (const auto &entry : autoload_profiles(*target)) {
            const auto profile = entry.toObject();
            if (profile.value("device").toString() == node.name &&
                profile.value("device-profile").toString() == node.device_route_description &&
                profile.value("preset-name").toString() == preset) {
                return QStringLiteral("ok:") + parts.at(2);
            }
        }
        return QStringLiteral("error:write-unconfirmed");
    }
    if (action == QStringLiteral("qs_autoload_remove") && parts.size() == 5) {
        const auto preset = QUrl::fromPercentEncoding(parts.at(2).toUtf8());
        const auto device = QUrl::fromPercentEncoding(parts.at(3).toUtf8());
        const auto route = QUrl::fromPercentEncoding(parts.at(4).toUtf8());
        if (!valid_preset(preset) || device.isEmpty() || device.size() > 256 || route.size() > 256) {
            return QStringLiteral("error:invalid-autoload");
        }
        presets::Manager::self().removeAutoload(*target, preset, device, route);
        for (const auto &entry : autoload_profiles(*target)) {
            const auto profile = entry.toObject();
            if (profile.value("device").toString() == device && profile.value("device-profile").toString() == route &&
                profile.value("preset-name").toString() == preset) {
                return QStringLiteral("error:write-unconfirmed");
            }
        }
        return QStringLiteral("ok:") + parts.at(2);
    }
    if (action == QStringLiteral("qs_effect_add") && parts.size() == 3) {
        const auto base = parts.at(2);
        if (!tags::plugin_name::Model::self().getBaseNames().contains(base)) {
            return QStringLiteral("error:unknown-effect");
        }
        auto chain = plugins(*target);
        if (chain.size() >= 64) {
            return QStringLiteral("error:chain-full");
        }
        int highestId = -1;
        const auto prefix = base + u'#';
        for (const auto &instance : chain) {
            if (!instance.startsWith(prefix)) {
                continue;
            }
            bool valid = false;
            const auto id = instance.mid(prefix.size()).toInt(&valid);
            if (valid) {
                highestId = std::max(highestId, id);
            }
        }
        if (highestId >= 999) {
            return QStringLiteral("error:instance-limit");
        }
        const auto instance = base + u'#' + QString::number(highestId + 1);
        const auto before = chain;
        int position = chain.size();
        const auto terminal =
            QStringList{QStringLiteral("limiter"), QStringLiteral("maximizer"), QStringLiteral("level_meter")};
        if (!terminal.contains(base) && !chain.isEmpty()) {
            if (chain.last().startsWith(QStringLiteral("limiter#")) ||
                chain.last().startsWith(QStringLiteral("maximizer#"))) {
                position -= 1;
            } else if (chain.last().startsWith(QStringLiteral("level_meter#"))) {
                position -= 1;
                if (position > 0 && (chain.at(position - 1).startsWith(QStringLiteral("limiter#")) ||
                                     chain.at(position - 1).startsWith(QStringLiteral("maximizer#")))) {
                    position -= 1;
                }
            }
        }
        chain.insert(position, instance);
        return persist_plugins(*target, before, chain) ? QStringLiteral("ok:") + instance
                                                       : QStringLiteral("error:write-unconfirmed");
    }
    if (action == QStringLiteral("qs_effect_remove") && parts.size() == 3) {
        auto chain = plugins(*target);
        const auto before = chain;
        if (!chain.removeOne(parts.at(2))) {
            return QStringLiteral("error:effect-missing");
        }
        return persist_plugins(*target, before, chain) ? QStringLiteral("ok:") + parts.at(2)
                                                       : QStringLiteral("error:write-unconfirmed");
    }
    if (action == QStringLiteral("qs_effect_move") && parts.size() == 4) {
        auto chain = plugins(*target);
        const auto before = chain;
        bool valid = false;
        const auto position = parts.at(3).toInt(&valid);
        if (!valid || position < 0 || position >= chain.size()) {
            return QStringLiteral("error:invalid-position");
        }
        const auto oldPosition = chain.indexOf(parts.at(2));
        if (oldPosition < 0) {
            return QStringLiteral("error:effect-missing");
        }
        chain.move(oldPosition, position);
        return persist_plugins(*target, before, chain) ? QStringLiteral("ok:") + parts.at(2)
                                                       : QStringLiteral("error:write-unconfirmed");
    }
    if ((action == QStringLiteral("qs_exclusion_add") || action == QStringLiteral("qs_exclusion_remove")) &&
        parts.size() == 3) {
        const auto name = QUrl::fromPercentEncoding(parts.at(2).toUtf8());
        if (!valid_exclusion(name)) {
            return QStringLiteral("error:invalid-exclusion");
        }
        auto items = exclusions(*target);
        const auto before = items;
        if (action == QStringLiteral("qs_exclusion_add")) {
            if (items.contains(name)) {
                return QStringLiteral("ok:") + parts.at(2);
            }
            if (items.size() >= 128) {
                return QStringLiteral("error:exclusion-limit");
            }
            items.append(name);
        } else if (!items.removeOne(name)) {
            return QStringLiteral("error:exclusion-missing");
        }
        return persist_exclusions(*target, before, items) ? QStringLiteral("ok:") + parts.at(2)
                                                          : QStringLiteral("error:write-unconfirmed");
    }
    return QStringLiteral("error:invalid-command");
}

} // namespace quickshell_control
