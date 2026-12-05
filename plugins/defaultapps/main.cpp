#include <gio/gio.h>

#include <algorithm>
#include <cctype>
#include <cstdio>
#include <set>
#include <string>
#include <vector>

namespace {
std::string escape(const char *value) {
    const char *text = value ? value : "";
    std::string out = "\"";
    for (const unsigned char *cursor = reinterpret_cast<const unsigned char *>(text); *cursor; ++cursor) {
        if (*cursor == '\"' || *cursor == '\\') {
            out += '\\';
            out += static_cast<char>(*cursor);
        } else if (*cursor == '\n')
            out += "\\n";
        else if (*cursor == '\r')
            out += "\\r";
        else if (*cursor == '\t')
            out += "\\t";
        else if (*cursor >= 0x20)
            out += static_cast<char>(*cursor);
    }
    out += '\"';
    return out;
}

std::vector<GAppInfo *> handlers(const std::string &type) {
    std::vector<GAppInfo *> result;
    GList *all = g_app_info_get_all_for_type(type.c_str());
    for (GList *node = all; node; node = node->next) {
        auto *app = G_APP_INFO(node->data);
        if (g_app_info_get_id(app))
            result.push_back(app);
        else
            g_object_unref(app);
    }
    g_list_free(all);
    return result;
}

std::string displayName(const std::string &type, const char *description) {
    const std::string raw = description ? description : "";
    if (!raw.empty() && raw != type && raw != type + " type")
        return raw;
    const size_t slash = type.find('/');
    std::string name = slash == std::string::npos ? type : type.substr(slash + 1);
    std::replace(name.begin(), name.end(), '-', ' ');
    std::replace(name.begin(), name.end(), '_', ' ');
    if (name.size() <= 4)
        std::transform(name.begin(), name.end(), name.begin(), [](unsigned char value) { return std::toupper(value); });
    else if (!name.empty())
        name[0] = std::toupper(static_cast<unsigned char>(name[0]));
    return name;
}

void release(std::vector<GAppInfo *> &apps) {
    for (auto *app : apps)
        g_object_unref(app);
}

int list() {
    std::set<std::string> types;
    GList *all = g_app_info_get_all();
    for (GList *node = all; node; node = node->next) {
        auto *app = G_APP_INFO(node->data);
        if (const char *const *supported = g_app_info_get_supported_types(app)) {
            for (size_t index = 0; supported[index]; ++index)
                types.insert(supported[index]);
        }
        g_object_unref(app);
    }
    g_list_free(all);

    std::printf("{\"types\":[");
    bool firstType = true;
    for (const auto &type : types) {
        auto apps = handlers(type);
        if (apps.empty())
            continue;
        GAppInfo *current = g_app_info_get_default_for_type(type.c_str(), FALSE);
        const char *defaultId = current ? g_app_info_get_id(current) : nullptr;
        char *description = g_content_type_get_description(type.c_str());
        if (!firstType)
            std::printf(",");
        firstType = false;
        const auto name = displayName(type, description);
        std::printf("{\"id\":%s,\"name\":%s,\"defaultId\":%s,\"apps\":[", escape(type.c_str()).c_str(),
                    escape(name.c_str()).c_str(), escape(defaultId).c_str());
        bool firstApp = true;
        std::set<std::string> seen;
        for (auto *app : apps) {
            const char *id = g_app_info_get_id(app);
            if (!id || !seen.insert(id).second)
                continue;
            if (!firstApp)
                std::printf(",");
            firstApp = false;
            std::printf("{\"id\":%s,\"name\":%s}", escape(id).c_str(),
                        escape(g_app_info_get_display_name(app)).c_str());
        }
        std::printf("]}");
        g_free(description);
        if (current)
            g_object_unref(current);
        release(apps);
    }
    std::printf("]}\n");
    return 0;
}

int set(const std::string &type, const std::string &id) {
    auto apps = handlers(type);
    GAppInfo *selected = nullptr;
    for (auto *app : apps) {
        if (const char *candidate = g_app_info_get_id(app); candidate && id == candidate) {
            selected = app;
            break;
        }
    }
    if (!selected) {
        std::printf("{\"ok\":false,\"error\":\"Application does not handle this type\"}\n");
        release(apps);
        return 1;
    }
    GError *error = nullptr;
    const bool ok = g_app_info_set_as_default_for_type(selected, type.c_str(), &error);
    std::printf("{\"ok\":%s,\"error\":%s}\n", ok ? "true" : "false", escape(error ? error->message : "").c_str());
    g_clear_error(&error);
    release(apps);
    return ok ? 0 : 1;
}
} // namespace

int main(int argc, char **argv) {
    if (argc == 2 && std::string(argv[1]) == "list")
        return list();
    if (argc == 4 && std::string(argv[1]) == "set")
        return set(argv[2], argv[3]);
    std::fprintf(stderr, "Usage: inspire-default-apps list | set TYPE DESKTOP_ID\n");
    return 2;
}
