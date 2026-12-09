-- get list of open apps
tell application "System Events"
	set openApps to displayed name of (every process whose background only is false) as list
end tell

-- leave these apps open 
set exclusions to {"Finder", "Keysmith"}

-- quit each app
repeat with openApp in openApps
	set openApp to openApp as text
	if openApp is not in exclusions then
		tell application openApp to quit
	end if
end repeat
