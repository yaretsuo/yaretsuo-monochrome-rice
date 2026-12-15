// Privacy and security
user_pref("browser.contentblocking.category", "standard");
user_pref("privacy.globalprivacycontrol.enabled", true);
user_pref("permissions.default.desktop-notification", 2);
user_pref("permissions.default.xr", 2);
user_pref("dom.security.https_only_mode", true);

// Telemetry and experiments
user_pref("datareporting.healthreport.uploadEnabled", false);
user_pref("datareporting.usage.uploadEnabled", false);
user_pref("datareporting.policy.dataSubmissionEnabled", false);
user_pref("app.shield.optoutstudies.enabled", false);
user_pref("toolkit.telemetry.enabled", false);
user_pref("browser.newtabpage.activity-stream.feeds.telemetry", false);
user_pref("browser.newtabpage.activity-stream.telemetry", false);
user_pref("nimbus.rollouts.enabled", false);

// New tab
user_pref("browser.newtabpage.activity-stream.feeds.topsites", false);
user_pref("browser.newtabpage.activity-stream.hideLogo", true);
user_pref("browser.newtabpage.activity-stream.showSearch", false);
user_pref("browser.newtabpage.activity-stream.showSponsored", false);
user_pref("browser.newtabpage.activity-stream.showSponsoredCheckboxes", false);
user_pref("browser.newtabpage.activity-stream.showSponsoredTopSites", false);
user_pref("browser.newtabpage.activity-stream.widgets.enabled", false);
user_pref("browser.newtabpage.activity-stream.widgets.weather.enabled", false);
user_pref("browser.newtabpage.activity-stream.newtabWallpapers.user.enabled", true);
user_pref("browser.newtabpage.activity-stream.newtabWallpapers.wallpaper", "solid-color-picker-#000000");
user_pref("browser.newtabpage.activity-stream.feeds.section.topstories", false);
user_pref("browser.newtabpage.activity-stream.feeds.section.highlights", false);

// Recommendations and search suggestions
user_pref("browser.discovery.enabled", false);
user_pref("browser.newtabpage.activity-stream.asrouter.userprefs.cfr.addons", false);
user_pref("browser.newtabpage.activity-stream.asrouter.userprefs.cfr.features", false);
user_pref("browser.urlbar.suggest.searches", false);
user_pref("browser.urlbar.quicksuggest.enabled", false);
user_pref("browser.urlbar.suggest.quicksuggest.sponsored", false);
user_pref("browser.urlbar.suggest.quicksuggest.nonsponsored", false);

// Browser interface and AI
user_pref("browser.ipProtection.enabled", false);
user_pref("browser.toolbars.bookmarks.visibility", "never");
user_pref("browser.translations.automaticallyPopup", false);
user_pref("sidebar.main.tools", "opentabs,bookmarks,history,syncedtabs,passwords");
user_pref("sidebar.visibility", "hide-sidebar");

// Blocks AI enhancements, potentially including translations.
user_pref("browser.ai.control.default", "blocked");
user_pref("browser.ml.chat.enabled", false);

// Passwords and form autofill
user_pref("signon.rememberSignons", false);
user_pref("extensions.formautofill.addresses.enabled", false);
user_pref("extensions.formautofill.creditCards.enabled", false);
user_pref("dom.forms.autocomplete.formautofill", false);

// Media and fullscreen
user_pref("media.videocontrols.picture-in-picture.video-toggle.enabled", false);
user_pref("full-screen-api.warning.timeout", 0);
user_pref("media.autoplay.default", 0);

// Firefox account and sync
user_pref("identity.fxaccounts.toolbar.enabled", false);
user_pref("identity.fxaccounts.enabled", false);
user_pref("services.sync.engine.bookmarks", false);
user_pref("services.sync.engine.history", false);
user_pref("services.sync.engine.passwords", false);
user_pref("services.sync.engine.tabs", false);
user_pref("services.sync.engine.prefs", false);
user_pref("services.sync.engine.addons", false);
