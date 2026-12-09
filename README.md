# FischMod  
Just a macro/qol ahk script for Fisch on Roblox  

DISCORD INTEGRATION TUTORIAL  
In Discord, press + to create your own private server.  
Open the settings (cog) for a channel, then go to Integrations → Webhooks → New Webhook.  
Press Copy Webhook URL.  
Find the box in the macros discord tab, paste it there  
Set that channel's notifications to All Messages.  
  

What it does  
The macro fishes in Roblox Fisch for you by reading your screen, so Roblox must be open, in front, and 1920x1080 full screen. Each cycle is: cast, wait for SHAKE, shake, reel, recast. Between catches it also checks your rod, bait, weather and the game window.  
A few terms come up throughout:  
• Rod profile. Settings marked * belong to the profile chosen at the top of the settings window, so each rod keeps its own reeling and casting numbers. Everything else is shared by all profiles.  
• UI navigation. A Roblox feature (the \ key, or # on a UK keyboard) that lets the macro press Enter to shake instead of clicking. Turn it on in Roblox before you start.  
• Perfect catch. A fish caught after the bar got onto it, without the bar ever slipping off, and without the reel being paused or interrupted. The macro counts these separately from plain catches, and can tell you why a perfect was lost.  
• Self-test. A live window that outlines what the macro sees on screen: red for the fish line, green for the bar, blue for progress. It never clicks or types.  
• Checklist. A short check that Roblox is open, the game window is 1920x1080 and a hotbar slot is selected.  
Default keys: F6 starts or ends a session, H pauses, F7 opens settings, F1 help, F8 closes the macro and F9 switches mini mode. All can be changed on the Keys page.  
Reeling and learning  
The macro holds and releases the mouse to keep the reel bar on the fish, and it can tune its own numbers for each rod as you fish. What it learns is kept per rod profile in fisch_learning.ini.  
Reeling page (per rod)  
• Reel lead. How early the bar starts braking. If the bar overshoots the fish, raise it. If it lags behind, lower it.  
• Fish prediction. How far ahead it guesses where the fish is going. Lower it for fish that change direction a lot.  
• Hover zone. How close to the fish, in pixels, counts as on target. Inside it the macro taps to hold the bar still.  
• End-of-track pinning. When the fish is near either end, the bar is pushed fully into that end. A higher number starts sooner.  
• This rod has slash. Tick it if the rod, or an enchant on it, slashes the progress bar for an instant boost. The macro then shortens its end-of-reel wait more carefully, because the slash briefly hides the bar.  
Learning page  
• Smart reeling. Learns how your bar responds and steers using that, instead of the fixed numbers above. It is only used once it does better than the fixed numbers on your own reels.  
• Learn how the fish moves. Lets smart reeling adjust its aim to each fish's liveliness.  
• Fine-tune. Four separate ticks (reel lead, fish prediction, hover zone, end-of-track pinning). Tuning tries a change on every other reel and keeps it only if the results are better.  
• Longest test (reels each way). How many reels a tuning test may take. More gives a fairer test but learns more slowly.  
• Estimate the time to catch. Predicts how long the current reel will take from the progress bar and its Progress Speed line. It shows on the status panel.  
• Undo last change and Forget this rod's learning. Step back one tuning change, or wipe everything learned for the current profile.  
• Keep recent reel recordings and Pack a report to send. Recordings of recent reels are saved so a report can be made for fault finding. The report leaves out the settings file, so your Discord link can't end up in it.  
• Shorten waits automatically. Trims three fixed waits (the pause before recasting, giving up on a cast with no bite, and deciding a reel has finished) to what your rod actually needs. It backs off if casts start getting missed. Expect only a small gain, about 1 to 3 percent more fish, because most of each catch is the game's own time. See the cycle times shows where the seconds go, and Start the waits over resets what it learned.  
Casting, shaking and stops  
The defaults suit most setups, so the Casting and Advanced pages mostly matter when casts get missed or a rod behaves differently.  
Casting page  
• Cast style (per rod). Quick holds the mouse for a short moment, Long holds it longer for spots that require you to cast further. The hold times are set just below.  
• Pause before recast. How long to wait after a reel ends before casting again. Raise it if casts get missed.  
• Wait for first SHAKE (per rod). If no SHAKE button appears in this time, the line is cast again.  
• Shake method. Either press Enter, with a click as a backup, or click only. Enter needs UI navigation on.  
• Keep UI navigation on. Before each shake the macro checks Roblox's navigation box in the bottom right and presses the \ key (# on UK) if it is off.  
• Camera zoom steps and Redo camera setup. After going into first person, the macro taps O this many times to zoom out. The setup happens again the next time you start or resume.  
Advanced page. These are timing details, such as the gap between shakes, how long a SHAKE button may survive Enter before it is clicked, and how long the reel must be gone before it counts as finished. Colour tolerance is how close colours must be for the macro to see the reel. Change it only if the self-test misses the bar.  
Stops page. A session can end on any of these:  
• Safety stop. After a set number of casts in a row that never reached a reel. 0 turns it off.  
• Stop after minutes and Stop after catches. End the session after that much fishing time or that many fish. 0 turns each off.  
• Stop when bait gets low. Ends the session when this many bait or fewer are left. 0 means fish until it runs out.  
• Keep fishing. Untick it to stop after a single cast, which is handy for testing.  
• Check the rod is still equipped. Looks for the white outline on your hotbar and warns, then stops, if it disappears. The equip key (per rod) is pressed to put the rod back first. Leave it empty to not re-equip.  
• Stop on a disconnect. Stops on the Disconnected pop-up, the loading screen or the press-any-key screen.  
Pausing and auto-pause  
The macro uses your real mouse, so it pauses when you need it and can carry on by itself once you stop. Roblox ignores clicks sent to a window in the background, which is why the mouse has to be free for fishing.  
Pauses you control  
• Pause key (H). Pauses and resumes, keeping your counts and clock.  
• Clicking away from Roblox pauses. Click back in and press the pause key.  
• Pressing / to chat pauses too. Send your message, then press the pause key.  
Auto-pause page. These pauses end by themselves:  
• Pause when I use my mouse. Stands back while you use the mouse, then carries on once you have been still for a while.  
• Also pause when I press a key. Typing counts. The macro's own keys never do.  
• Treat clicking away from Roblox the same way. After you click away, it carries on by itself. When off, clicking away is an ordinary pause.  
• Carry on by itself. When off, an automatic pause behaves like an ordinary one and you press the pause key.  
• Carry on after (seconds). How long you must be still first. Raise it if it jumps back in while you are still reading.  
• Ignore small moves (pixels). A nudge smaller than this doesn't count. 0 means any movement counts. Clicks and the wheel always count.  
• Bring Roblox to the front when carrying on. When off, it waits until you go back to Roblox yourself.  
• Beep when pausing and carrying on. Uses the warning and start sounds.  
• Give up after (minutes). Ends the session if it has been paused like this for this long. 0 means never.  
• Try it for 10 seconds. A check that auto-pause works on your PC. Let go of the mouse and keyboard while it listens, then move the mouse, click and press a key when told. It reports any false alarms while you were still, and whether your mouse and keys were noticed.  
Pauses you make yourself (pause key, chat, settings) are never carried on by auto-pause.  
On-screen boxes  
The macro draws several small boxes over Roblox, and each can be switched on and off, dragged and recoloured. The boxes are hidden from screen capture, so they never confuse the macro's own reading. Drag any of them while the macro is stopped or paused.  
• Status panel. Shows the state (casting, shaking, reeling, paused) and the stats you choose under What the panel shows, separately for the full panel and the compact one-line version. Options: caught, perfect catches, perfect with this rod, why a perfect was lost, lost, catch rate, last 20 rate (the rate over only your latest 20 fish), recasts, streak, catches per hour, time, average reel time, average bite wait, rod, cast and lead (which profile and settings are in use), and the key list. Solidness and text size are sliders. Hide the panel when Roblox isn't in front only hides it. Clicking away still pauses.  
• Live view. A window showing what the macro sees while it fishes, with a moving track for the bar, the fish and its trail. The bar shows green when the fish is inside it and yellow when it is outside. Moving reel track turns the track on and off. If your perfects drop with the live view open, turn the track off.  
• Live progress graph. A small graph beside the reel bar showing how the catch is progressing.  
• Earnings box. C$ you have, C$ gained, level, levels per hour, time to next level, XP gained and XP per hour. C$ and level are read about once a minute and XP after each catch. Per-hour figures need a few minutes of data, and C$ only goes up when you sell fish. Goals show here as progress bars.  
• Perfect streak counter. Perfect catches in a row, with your best and a bar towards the next colour. The number is light grey up to 149, normal from 150, green from 300, yellow from 750, pink from 1500 and red from 5000. Next shows where the next colour begins. Size is adjustable, and Put the counter back returns it to its default spot.  
• Rod counter. Perfect catches with the rod profile you are using, either the all-time total (with its perfect rate) or, with Show its streak, not the total, that rod's own streak and best. It counts from version 4.11 onward.  
• Mini mode (F9). Swaps all the boxes for one small pill showing the state, catches and streak. Press F9 again to bring the boxes back.  
Appearance, sounds and voice  
Every window can have its own colour theme, and the macro can tell you what is happening with sounds and a spoken voice instead of you watching the screen.  
Appearance page  
• Colour themes. Separate pickers for the settings menu, status panel and mini pill, live view, earnings box, streak counter, rod counter, and pop-ups and the reel graph. Each changes as soon as you pick it, and a window that is switched off appears while you try it. Save keeps them, Cancel puts the old ones back. Match them all to the menu sets every window to the menu's theme.  
• Rounded corners and gentle fade-ins for the boxes and pop-ups.  
• Animations, each with its own tick:  
    ◦ Gliding highlight in side lists and Bars grow on the stats pages animate the menus and charts.  
    ◦ Light sweep on top edges, Breathing background, Pulse for catches and warnings and Bubbles behind the reel track animate the on-screen boxes.  
    ◦ The box animations stop while a reel is running and resume afterwards. The macro does one thing at a time, so time spent drawing is time it isn't watching the fish. This keeps them from costing you perfects.  
Sounds page  
• Play sounds and Volume. The volume only affects the macro's sounds, not Roblox or Windows.  
• Four events each with a Test button: session starts, session ends (including a time or catch limit), warning (rod, window size or Enter not working) and problem stop (disconnect, rod not equipped or safety stop). Pick a Windows sound, beeps, silence, or your own .wav or .mp3. A file plays once all the way through, so short clips work best.  
Voice page  
• Spoken alerts. Uses the Windows voice to say when a quest or target fish is caught, bait is low, or fishing stops with a problem. It uses the Sounds volume, so Play sounds must be ticked.  
• Count out every (fish). For example, 100 says "100 fish caught", then "200 fish caught". 0 turns it off.  
• Announce fish over (kg). Reads the catch message and calls out heavy fish by name. 0 turns it off.  
• Strong fish after (seconds). Says "strong fish on the line" when a reel lasts this long. 0 turns it off.  
Catches, alerts, Discord and stats  
The macro reads the catch messages and top-of-screen figures with the text reader built into Windows, on your PC only, and uses them for alerts, records and progress.  
Reading the game (Extras page)  
• Track level and C$ and Track XP gained. Read the level, C$ and the +xp figure with its bar after each catch. Save and test screen reading checks it works.  
• Warn when bait is low. Checks the Current Bait count on every cast and warns once when it falls to your Low bait means number.  
• Confetti for a new record streak. A short burst when your perfect streak goes one past your best. Try the confetti previews it.  
Catches page  
• Keep a top 15 of my heaviest catches. Shown on the Top 15 page of the stats window.  
• Bestiary: New Highest Weight. A warning, a sound and the voice when the game shows that message, with an optional screenshot saved to fisch_catches (newest 50).  
• Angler Quest fish. Reads the quest in the top left and tells you when you catch that fish.  
• Stop when I catch one of these fish. Comma-separated names. Part of a name works, so "shark" matches any shark.  
• Track rare catches. Rare means 1 in a number you choose, or rarer, read from the catch message. It warns you, can send Discord, optionally takes a screenshot, and lists them when the session ends. The list is not saved to a file.  
Discord page  
• Webhook link. Create it in Discord: channel settings, Integrations, Webhooks, New Webhook, Copy Webhook URL. Keep it private, as anyone with it can post in your channel.  
• Alert types. Problems (disconnect, safety stop, rod not equipped, Roblox closed), special catches, and low bait, each with its own tick.  
• Progress update (minutes). Sends your catches, bait and C$ this often while fishing. 0 turns it off.  
• Weather alerts. Choose which weathers send a message. When the macro sees a weather icon it doesn't know, it saves a picture for you to name.  
• Attach a screenshot. Only the Roblox window is captured, but it can show your username and chat.  
• Send test message checks the link.  
Progress page and stats window  
• Goals. Set a target level, C$ amount (type 500k or 1.5m) or number of fish. Progress bars show in the earnings box and the stats window.  
• Stats window pages. Summary and records; Top 15; Exp efficiency, which ranks your rods by XP per hour (it needs about 10 minutes and 5 readings per rod); Perfect catches, with the trend and the reasons perfects were lost; Over time, with charts across all sessions; Rods and days, which compares your rods and best days; Cycle times, showing where the seconds go in a catch; and Rare catches.  
• Totals and history. All-time totals are kept in fisch_totals.ini and one line per session in fisch_history.csv, which opens in Excel.  
Rod profiles, data and backups  
Each rod can have its own profile, and everything the macro saves sits in files next to the script, so you can back it up, move it or inspect it.  
Profiles and settings  
• Rod profile bar. At the top of the settings window: pick a profile, make a New one, Rename or Delete it. Renaming keeps that rod's perfect counts and streak.  
• Rods page. Switch profile to match the rod I'm holding reads your rod's name when you start or resume and picks the matching profile. A profile named after a rod matches it without being listed. Other names go in the Rods that use this profile box, and Read my rod now shows what the macro sees.  
• Settings search. The box at the top finds any setting or button by its wording or related words.  
• Save and self-test saves and opens the self-test. Reset to defaults restores the settings and this profile's learning but keeps your totals, other profiles and Discord link.  
• Keys page. Rebind start, pause, settings, help, close and mini mode. Enter, I, O and \ can't be used. These keys are paused while settings are open.  
Data page  
• Reset all-time totals, Open history file and Start new history file. The old history is kept, renamed with the date.  
• Folder buttons open the screenshot, settings and catch screenshot folders. Save failure screenshots keeps the newest 20 in fisch_failures for fault finding.  
• Backups. The first start of a new version copies your settings, totals, learning and history into fisch_backups. Back up now makes one on demand. Only the newest 5 of each kind are kept (the automatic ones and your own are counted separately), and Backups to keep changes the number.  
• Export settings. Saves your settings and every rod profile to a file you choose, without your Discord link or learned reeling.  
• Import settings. Replaces your settings from a file, backs up the current ones first, then restarts the macro. Your Discord link is kept. To go back to a backup, import fisch_v2_settings.ini from its folder.  
• Activity log. The last 100 catches and lost fish, and the last 100 warnings, pauses, casts with no bite, learning changes and backups, in a window. It lives in memory, starts empty when the macro starts, and has Copy, Save to file and Clear.  
• What's new. A popup after each update with the changes since your last version, also on the tray menu.  
Files kept next to the script  
File or folder  
What it holds  
fisch_v2_settings.ini  
Settings and rod profiles, including your Discord link  
fisch_totals.ini  
All-time totals, including each rod's perfect counts and streaks  
fisch_history.csv  
One line per session  
fisch_learning.ini  
What the macro learned about reeling for each rod  
fisch_backups  
Backups before each new version and ones you make  
fisch_catches, fisch_failures, fisch_weather  
Screenshots of highest weights and rare catches, failures, and unnamed weather icons  
fisch_reel_data  
Recordings of recent reels, for reports  
fisch_reel_log.txt, fisch_read_log.txt, fisch_activity_log.txt  
Notes on doubtful reels, unreadable catch messages, and the saved activity log  
  
  
Any bugs report to goat051589 on discord I will get back to you, have a nice day.  
