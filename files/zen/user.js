// Desktop theme integration (managed alongside the plasma-dotfiles repo).
// Colours follow the Konsole "Materia Dark Graphite" palette.

// Allow the userChrome.css below to load.
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);

// Accent and roundness matching the Plasma desktop (3 px corners, teal accent).
user_pref("zen.theme.accent-color", "#0097a7");
user_pref("zen.theme.border-radius", 3);
user_pref("zen.theme.content-element-separation", 6);

// Flat surfaces, like Konsole and btop.
user_pref("zen.theme.acrylic-urlbar", false);
user_pref("zen.theme.acrylic-sidebar", false);

// Use Firefox's downloads button in the sidebar footer instead of Zen's Library.
user_pref("zen.library.enabled", false);
// Keep that button visible even with no downloads, like the Library button was.
user_pref("browser.download.autohideButton", false);
