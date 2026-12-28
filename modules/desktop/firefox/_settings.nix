{
  "browser.startup.homepage" = "about:blank";

  # Disable irritating first-run stuff
  "browser.disableResetPrompt" = true;
  "browser.download.panel.shown" = true;
  "browser.feeds.showFirstRunUI" = false;
  "browser.messaging-system.whatsNewPanel.enabled" = false;
  "browser.rights.3.shown" = true;
  "browser.shell.defaultBrowserCheckCount" = 1;
  "browser.startup.homepage_override.mstone" = "ignore";
  "browser.uitour.enabled" = false;
  "startup.homepage_override_url" = "";
  "trailhead.firstrun.didSeeAboutWelcome" = true;
  "browser.bookmarks.restore_default_bookmarks" = false;
  "browser.bookmarks.addedImportButton" = true;

  # Don't ask for download dir
  "browser.download.useDownloadDir" = false;

  # Disable crappy home activity stream page
  "browser.newtabpage.activity-stream.feeds.topsites" = false;
  "browser.newtabpage.activity-stream.improvesearch.topSiteSearchShortcuts" = false;

  # Disable fx accounts
  "identity.fxaccounts.enabled" = false;
  # Disable "save password" prompt
  "signon.rememberSignons" = false;
  # Harden
  "privacy.trackingprotection.enabled" = true;
  "privacy.donottrackheader.enabled" = true;
  "privacy.globalprivacycontrol.enabled" = true;
  "privacy.globalprivacycontrol.was_ever_enabled" = true;
  "dom.security.https_only_mode" = true;
  "browser.tabs.loadInBackground" = true;
  "media.eme.enabled" = true;

  "nglayout.initialpaint.delay" = 0;
  "nglayout.initialpaint.delay_in_oopif" = 0;

  # Disable AI
  "browser.ml.enable" = false;

  # Graphics. WebRender, accelerated canvas, RDD ffmpeg decoding and VA-API are
  # already on by default; these force the paths the blocklist may skip.
  "gfx.webrender.all" = true;
  "gfx.webrender.precache-shaders" = true;
  # Not a Linux default: the first thing to revert if rendering glitches appear.
  "layers.gpu-process.enabled" = true;
  "widget.dmabuf.force-enabled" = true;
  "media.hardware-video-decoding.force-enabled" = true;
  # Don't force the experimental Wayland compositor: it may tint Meet's
  # camera preview. Explicitly clear the previous override in existing profiles.
  "gfx.webrender.compositor.force-enabled" = false;

  # Fixed 1 GiB disk cache instead of the smart-sized default.
  "browser.cache.disk.smart_size.enabled" = false;
  "browser.cache.disk.capacity" = 1048576;

  # Write session state every 30 s instead of 15 s.
  "browser.sessionstore.interval" = 30000;

  # AT-SPI is running for the desktop; Firefox's accessibility tree is costly.
  "accessibility.force_disabled" = 1;
  "reader.parse-on-load.enabled" = false;
  "extensions.htmlaboutaddons.recommendations.enabled" = false;
  "browser.newtabpage.activity-stream.feeds.section.highlights" = false;
}
