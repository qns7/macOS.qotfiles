-- ─────────────────────────────────────────────────────────────────────────────
-- paste_shortened_url — replace a URL on the clipboard with a tinyurl link.
--
-- Does nothing unless the clipboard starts with http:// or https://. The URL
-- is passed to curl quoted and URL-encoded, so a crafted link can't run shell
-- commands, and links containing "&" arrive complete.
--
-- Bound to: ctrl + shift - v  (skhd/ctrl_hotkeys pastes right after)
-- ─────────────────────────────────────────────────────────────────────────────

-- The clipboard only changes when TinyURL really returned a link (not an
-- error text); no text on the clipboard (an image, a file) → nothing happens.
try
	set longURL to (the clipboard as text)
	if longURL starts with "http://" or longURL starts with "https://" then
		set shortURL to (do shell script "curl -sf --max-time 5 --get --data-urlencode " & quoted form of ("url=" & longURL) & " https://tinyurl.com/api-create.php")
		if shortURL starts with "http://" or shortURL starts with "https://" then set the clipboard to shortURL
	end if
end try
