-- ─────────────────────────────────────────────────────────────────────────────
-- paste_shortened_url — replace a URL on the clipboard with a tinyurl link.
--
-- Does nothing unless the clipboard starts with http:// or https://. The URL
-- is passed to curl quoted and URL-encoded, so a crafted link can't run shell
-- commands, and links containing "&" arrive complete.
--
-- Bound to: ctrl + shift - v  (skhd/ctrl_hotkeys pastes right after)
-- ─────────────────────────────────────────────────────────────────────────────

set longURL to (get the clipboard)

if longURL starts with "http://" or longURL starts with "https://" then
	try
		set shortURL to (do shell script "curl -s --get --data-urlencode " & quoted form of ("url=" & longURL) & " https://tinyurl.com/api-create.php")
		set the clipboard to shortURL
	end try
end if
