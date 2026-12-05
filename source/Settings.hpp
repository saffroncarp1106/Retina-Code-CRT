#pragma once

// The user's settings, for both frontends. They live in one small text file in the program's data folder, a line for
// each setting: "name = value". Reading keeps the defaults for settings the file doesn't have and skips lines it
// doesn't know; writing writes every setting.

#include "Files.hpp"

#include <string>

// How the editor's text is drawn, in percent. 100 changes nothing; stroke adds weight from 0.
struct TextAppearance {
    int stroke = 0;
    int saturation = 100;
    int brightness = 100;
    int contrast = 100;
};

// Optional CRT screen filter applied to the editor viewport.
// mode: 0 = Theme default (enabled for CRT themes like Windows 98 Dark), 1 = Always on, 2 = Off.
struct CrtSettings {
    int mode = 0;
    int scanline_strength = 40;           // 0..100 percent
    int scanline_spacing = 3;             // 2..6 device pixels
    int rgb_brightness = 7;               // 0..30 percent
    int bloom = 10;                       // 0..50 percent
    int halo = 32;                        // 0..60 percent
    int rgb_separation = 2;               // 0..4 device pixels
    int curvature = 85;                   // 0..100 percent
};

// Vim mode's settings. control_keys are the Control keys Vim takes, as capital letters and '['; the others do what they
// do without Vim. On macOS the window's shortcuts use Command, so Vim takes every Control key it has.
struct VimSettings {
#ifdef __APPLE__
    std::string control_keys = "ABDEFGIORUVWXY[";
#else
    std::string control_keys = "BDEGIU[";
#endif
    bool ignore_case = false;
    bool smart_case = false;
    bool highlight_search = true;
    bool incremental_search = true;
    bool system_clipboard = false;        // yanks and puts without a register name use the system clipboard
    bool flash_yank = true;
    bool relative_line_numbers = false;
};

struct EditorSettings {
    std::string theme_name;               // empty for the frontend's default theme
    std::string font_name;                // the editor font's family, or empty for the frontend's default
    int font_size = 12;                   // in logical pixels, which are points on macOS
    int line_height = 100;                // a line's height, in percent of the font's own line spacing
    bool show_line_numbers = true;
    bool show_explorer = true;
    std::string workspace_folder;         // folder shown in the Explorer sidebar, or empty
    bool vim_mode = false;
    VimSettings vim;
    TextAppearance text_appearance;
    CrtSettings crt;
};

// Fills settings from the file, leaving what it doesn't find as it was. A missing file leaves them all.
void read_settings(const fs::path &path, EditorSettings &settings);

// Writes the whole file, making its folder if needed. The file is replaced in one step, so a crash leaves the old one.
bool write_settings(const fs::path &path, const EditorSettings &settings);
