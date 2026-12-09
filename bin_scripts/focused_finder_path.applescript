-- ─────────────────────────────────────────────────────────────────────────────
-- focused_finder_path — write the folder of the front Finder window to
--                       /tmp/finder_path ("NO_PATH" if there is none).
--
-- Used to open a terminal in that folder.
-- Bound to: ctrl + alt + cmd - t, ctrl + shift + alt - t  (skhd/ctrl_hotkeys)
-- ─────────────────────────────────────────────────────────────────────────────

try
	tell application "Finder"
		set finderPath to (POSIX path of (target of front window as alias))
	end tell
	do shell script "echo " & quoted form of finderPath & " > /tmp/finder_path"
on error
	do shell script "echo 'NO_PATH' > /tmp/finder_path"
end try
