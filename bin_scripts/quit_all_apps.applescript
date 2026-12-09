-- ─────────────────────────────────────────────────────────────────────────────
-- quit_all_apps — quit every app with a window (Finder and Keysmith stay).
--
-- Run as: qaa (alias in .zshrc)
-- ─────────────────────────────────────────────────────────────────────────────

tell application "System Events"
	set openApps to displayed name of (every process whose background only is false) as list
end tell

set exclusions to {"Finder", "Keysmith"}

repeat with openApp in openApps
	set openApp to openApp as text
	if openApp is not in exclusions then
		tell application openApp to quit
	end if
end repeat
