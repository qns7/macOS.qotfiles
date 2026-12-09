-- ─────────────────────────────────────────────────────────────────────────────
-- paste_time_n_date — put the current time and date on the clipboard as
--                     "HH:MM, DD.MM.YY, DAY" (e.g. "09:25, 08.05.25, THU").
--
-- Not bound any more: ctrl + shift - t in skhd/ctrl_hotkeys builds the same
-- text with `date` directly.
-- ─────────────────────────────────────────────────────────────────────────────

set currentDate to current date

-- Time (24-hour format)
set hourNum to hours of currentDate
if hourNum < 10 then
	set hours24 to "0" & hourNum
else
	set hours24 to hourNum as string
end if

set minuteNum to minutes of currentDate
if minuteNum < 10 then
	set minutes to "0" & minuteNum
else
	set minutes to minuteNum as string
end if

set timeFormatted to hours24 & ":" & minutes

-- Day
set dayNum to day of currentDate
if dayNum < 10 then
	set dayStr to "0" & dayNum
else
	set dayStr to dayNum as string
end if

-- Month
set monthNum to month of currentDate as integer
if monthNum < 10 then
	set monthStr to "0" & monthNum
else
	set monthStr to monthNum as string
end if

-- Year (last two digits)
set yearNum to year of currentDate as string
set yearShort to text ((length of yearNum) - 1) thru -1 of yearNum

-- Weekday (3-letter uppercase)
set weekdayFull to weekday of currentDate as string
set weekdayAbbrev to (characters 1 thru 3 of weekdayFull) as string
set weekdayAbbrev to do shell script "echo " & quoted form of weekdayAbbrev & " | tr '[:lower:]' '[:upper:]'"

-- Final format
set finalString to timeFormatted & ", " & dayStr & "." & monthStr & "." & yearShort & ", " & weekdayAbbrev

-- Copy to clipboard
set the clipboard to finalString
