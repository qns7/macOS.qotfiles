-- set unshortenedURL to (get the clipboard)
-- set shortenedURL to (do shell script "curl --url \"https://tinyurl.com/api-create.php?url=" & unshortenedURL & "\"")
-- set the clipboard to shortenedURL

set unshortenedURL to (get the clipboard)

-- Regex-like URL check using offset (primitive but works for common URLs)
if unshortenedURL starts with "http://" or unshortenedURL starts with "https://" then
	try
		set shortenedURL to (do shell script "curl --url \"https://tinyurl.com/api-create.php?url=" & unshortenedURL & "\"")
		set the clipboard to shortenedURL
	end try
end if
-- If clipboard doesn't start with http(s), do nothing and exit silently


