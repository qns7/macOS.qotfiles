(*
-- Open only selected folders in new Finder windows, ignore files
tell application "Finder"
	set selList to selection
	if selList is not {} then
		repeat with theItem in selList
			-- check if the item is a folder
			if class of theItem is folder then
				-- create a new Finder window targeting this folder
				set newWin to make new Finder window
				set target of newWin to (theItem as alias)
			end if
		end repeat
		activate
	else
		display dialog "No Folder selected" buttons {"OK"} default button 1
	end if
end tell
*)

-- Improved version: supports folder aliases, skips broken ones, ignores files
tell application "Finder"
	set selList to selection
	
	if selList is {} then
		display dialog "No Folder selected" buttons {"OK"} default button 1
		return
	end if
	
	repeat with theItem in selList
		try
			-- Resolve alias if needed
			if class of theItem is alias file then
				set resolvedItem to original item of theItem
			else
				set resolvedItem to theItem
			end if
			
			-- Only proceed if it's a folder
			if class of resolvedItem is folder then
				set newWin to make new Finder window
				set target of newWin to (resolvedItem as alias)
			end if
			
		end try -- silently skip broken aliases or unexpected items
	end repeat
	
	activate
end tell
