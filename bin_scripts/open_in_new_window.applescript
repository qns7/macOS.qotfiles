-- ─────────────────────────────────────────────────────────────────────────────
-- open_in_new_window — open every folder selected in Finder in its own new
--                      window. Aliases to folders are followed, files and
--                      broken aliases are skipped.
--
-- Bound to: alt + cmd - down in Finder  (skhd/skhdrc)
-- ─────────────────────────────────────────────────────────────────────────────

tell application "Finder"
	set selList to selection

	if selList is {} then
		display dialog "No Folder selected" buttons {"OK"} default button 1
		return
	end if

	repeat with theItem in selList
		try
			if class of theItem is alias file then
				set resolvedItem to original item of theItem
			else
				set resolvedItem to theItem
			end if

			if class of resolvedItem is folder then
				set newWin to make new Finder window
				set target of newWin to (resolvedItem as alias)
			end if
		end try -- broken alias or unexpected item: skip it
	end repeat

	activate
end tell
