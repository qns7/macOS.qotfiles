try
	tell application "Finder"
		set finderPath to (POSIX path of (target of front window as alias))
	end tell
	do shell script "echo " & quoted form of finderPath & " > /tmp/finder_path"
on error
	do shell script "echo 'NO_PATH' > /tmp/finder_path"
end try

