Bella's Chat Settings — 3.4.3
=============================
Live per-tab background opacity and simplified message controls.
Native Combat Log event filters are managed exclusively by WoW.
A lightweight native chat profile addon for World of Warcraft: Forever
and Retail. No automatic chat changes, timers, or background hooks.

INSTALL OR UPGRADE
1. Fully exit WoW.
2. Extract the BellaChatSettings folder into
   World of Warcraft\_forever_\Interface\AddOns
   (Retail: World of Warcraft\_retail_\Interface\AddOns).
3. For existing BellaChatSettings installations, overwrite the addon
   folder's files. Do NOT delete your WTF or SavedVariables folders.
   Fully restarting WoW clears taint from earlier addon versions.
   Disable any older duplicate BellaChatSetup addon after migration.
4. Enable Bella's Chat Settings. If WoW marks it out of date after a patch,
   select "Load Out of Date AddOns".
5. Existing 2.0 profiles are migrated to the equivalent prior layout
   without changing chat automatically. On your configured main,
   click Save Settings to capture its actual current configuration.
   If upgrading directly from BellaChatSetup 1.1, enable the old addon
   for the first login to import its profile, then reload and disable it.

OPTIONS
Open Escape > Options > AddOns > Bella's Chat Settings
or use /bellachatsettings (also /bellachat).

MAIN CHARACTER
- Enter a name and click Create Tab to create a persistent chat tab.
- Select any tab from the tab dropdown.
- Click its background color button to open the native WoW color
  picker (including the client's hex control).
- Use the opacity slider to adjust the selected tab immediately.
  Settings initially selects the currently displayed docked chat tab.
  To see changes directly in your chat window, select the same
  native chat tab in-game. The small preview reflects the exact
  selected color and opacity even if that tab is not visible.
  Blizzard can still temporarily brighten the chat background on
  mouseover. The persistent opacity is saved per tab.
- Open Message Channels to choose ordinary message groups and joined
  channels for that specific tab, including the Combat Log.
  The client supplies the available groups. Raw combat-engine
  events are not editable through this menu.
- Message Colors configures globally shared chat text colors, not
  per-tab colors, as in Blizzard's native UI.
- Note: Combat options in Combat Log must be configured in the
  game's chat settings. The addon does not read, write or activate
  native Combat Log event filters or switch/show hidden combat tabs.
- Click Save Settings to capture the actual persistent chat tabs,
  per-tab colors, opacity, text size, ordinary message groups,
  joined-channel visibility and text/class coloring.
  Existing legacy combat-filter snapshots remain inert in the saved
  Bella profile, never applied. Log out or click Reload UI before
  switching characters.

ALT CHARACTER
- Click Apply Settings to copy the saved profile to the current
  character. This includes all chat tabs, colors, channels and
  backgrounds.
- Existing custom tabs are matched by name; missing tabs are created.
  Unmatched alt tabs and alt-only joined channels are left intact.
  Tabs are never closed or deleted by the addon.
- A capital city is recommended so all native channels are available.
  The addon never joins or leaves channels. Reapply after joining any
  missing channels yourself. Zone-channel names and channel-number
  changes are matched by name rather than copied by slot number.
- Reload UI is available if wanted; applying chat settings does not
  require activating Combat Log filters. Native Combat Log event
  filters stay untouched.
- The addon does not copy chat history, whispers or temporary chat
  windows. It does not move or undock existing chat windows.
  Chat-window count is limited by the game. If no free slots remain,
  remaining missing tabs are skipped and reported.
- Saving again explicitly replaces the saved profile. Applying on an
  alt does not modify the saved main profile.

RETAIL OR ANOTHER INSTALLATION
Different game products and accounts store separate addon settings.
Close both clients first. Copy only BellaChatSettings.lua from the
source installation's WTF\Account\<account>\SavedVariables folder
to the equivalent destination folder (back up the destination first).
Then open the destination client and apply. Unsupported client-specific
message groups are skipped. Native Combat Log event filters are never
transferred.

COMMANDS
/bellachatsettings         open Options
/bellachatsettings save    save main profile
/bellachatsettings apply   apply saved profile
/bellachat                 backwards-compatible alias

TESTING
Verified the chat-window and settings APIs against the Forever and
Retail UI source. Mocked tests exercise the native menu callbacks,
creation, background color, immediate and persisted opacity, ordinary
message groups including on Combat Log, colors, no access to protected
native combat filter state, generic profile application, channel
remapping and safe legacy migration.
No live WoW client is available to test this new version.
