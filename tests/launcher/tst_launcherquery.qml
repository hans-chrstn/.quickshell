import QtQuick
import QtTest
import "../../services/launcher/LauncherQuery.js" as LauncherQuery

TestCase {
    name: "LauncherQuery"

    function test_commandAndWebRoutes() {
        compare(LauncherQuery.route("> echo hello", ">", "?b").kind, "command");
        compare(LauncherQuery.route("> echo hello", ">", "?b").value, "echo hello");
        compare(LauncherQuery.route("?b blue sky", ">", "?b").kind, "web");
        compare(LauncherQuery.route("?b blue sky", ">", "?b").value, "blue sky");
        compare(LauncherQuery.route("browser", ">", "?b").kind, "search");
    }

    function test_configuredPrefixesPreferLongestMatch() {
        compare(LauncherQuery.route("!! status", "!", "!!").kind, "web");
        compare(LauncherQuery.route(":: date", "::", "?b").kind, "command");
    }

    function test_webQueryIsEncodedAndTemplateRequiresHttps() {
        compare(LauncherQuery.searchUrl("https://example.org/?q={query}", "a & b"), "https://example.org/?q=a%20%26%20b");
        compare(LauncherQuery.searchUrl("http://example.org/?q={query}", "test"), "");
        compare(LauncherQuery.searchUrl("https://example.org/", "test"), "");
    }
}
