<?php
// ============================================================
// includes/site_settings.php
// Load barangay settings from DB once per request.
// Include this AFTER db.php on every page that needs settings.
// ============================================================

function getSiteSettings(): array {
    static $cache = null;
    if ($cache !== null) return $cache;

    $rows = dbFetchAll("SELECT setting_key, setting_value FROM barangay_settings");
    $cache = array_column($rows, 'setting_value', 'setting_key');
    return $cache;
}

/**
 * Output an inline <style> block that overrides the CSS variables
 * with whatever the admin saved in the settings panel.
 * Call this inside <head> on every page.
 */
function renderThemeStyle(): void {
    $s        = getSiteSettings();
    $primary  = htmlspecialchars($s['theme_color']       ?? '#0066cc');
    // Derive a lighter tint (just mix 15% opacity over white)
    // We output CSS variables so var(--primary) works everywhere.
    echo "<style>
:root {
  --primary: {$primary};
  --primary-light: color-mix(in srgb, {$primary} 12%, white);
}
/* Fallback for browsers without color-mix */
@supports not (color: color-mix(in srgb, red 10%, white)) {
  :root { --primary-light: #e6f0ff; }
}
</style>\n";
}

/**
 * Return the logo path to use in <img src="...">.
 */
function getSiteLogo(): string {
    $s = getSiteSettings();
    return htmlspecialchars($s['logo_path'] ?? 'assets/images/logo.jpg');
}

/**
 * Return the barangay name.
 */
function getSiteName(): string {
    $s = getSiteSettings();
    return htmlspecialchars($s['barangay_name'] ?? 'Barangay San Isidro');
}
