# Meetings QA

Run the `Whale Dev` scheme. Meetings live in `~/Library/Application Support/Whale/Meetings/<id>/`
(`meeting.json`, `transcript.json`, `summary.json`, `speakers.json`, `chat.json`, `microphone.caf`,
`system.caf`). Open the window from the menu bar (Meetings, ⇧⌘M) or by clicking the Dock icon.

## Calendar and Coming up
1. Settings > Meetings > Calendar > Connect. Allow calendar access.
2. Home shows today's and tomorrow's meetings that have other people or a Meet/Zoom/Teams link.
   Declined and all-day events don't show.
3. A meeting under way, or starting within 10 minutes, shows "Now · 17:00 – 18:00" in green and Start now.
4. Add or move an event in Calendar; Home updates within a few seconds.

## Reminders and call detection
1. Allow notifications when asked. With a meeting a few minutes out, set Settings > Meetings > Remind me
   to the matching lead time; the reminder appears with Start recording.
2. Click Start recording on the notification: recording starts, named after the event, with its attendees.
3. Join a call in any app without recording: after about 5 s, "<App> is using your microphone" appears.
   During a calendar meeting it says the meeting started instead.
4. Turn off Notice when a call starts; no prompt appears for the next call.

## Recording and live transcript
1. Start now (or Record now in the toolbar, or the menu bar). Allow microphone and System Audio Recording.
2. Your words appear under Me, the call under Them (or speaker names, see Meet), a few seconds after
   each sentence. Grey italic text is a guess that firms up at the pause.
3. On laptop speakers (no headphones), the other side must not show up twice as Me.
4. Switch output to headphones mid-call; system audio keeps recording.
5. Stop. The meeting turns ready; the summary starts by itself (Settings > Summaries & chat).
6. Quit Whale mid-recording and reopen: the meeting is there, marked finished, with what was transcribed.

## Language
1. Settings > Meetings > Transcription > Hinglish model > Download (about 820 MB).
2. Set Language to Hinglish, record a Hindi/English conversation: text comes out in English letters,
   never Devanagari.
3. On a finished meeting, the language chip > the other language > Transcribe again: the transcript is
   replaced from the saved audio.

## Google Meet speaker names
1. Settings > Meetings > Extension folder > Show in Finder. In Chrome: chrome://extensions, Developer mode,
   Load unpacked, pick that folder.
2. Join a Meet call. Settings shows Meet extension: Connected.
3. Whale prompts to record when you join (once per call).
4. Recording: lines from the call are named after whoever was speaking in Meet instead of Them.
   With captions on (CC), names come from captions.

## Summaries
1. Summary tab > pick a template > Summarise. Text streams in, then is saved with provider and time.
2. Each provider: Claude (via claude-cliproxy when installed), Codex (signed in with ChatGPT), OpenRouter
   (key from AI Actions). Settings > Summaries & chat shows each one's status.
3. Edit a template's instructions; Summarise again follows them.
4. A failing provider shows its own error message under the toolbar, not a generic one.

## Chat
1. On a meeting: Ask about this meeting > "What did we decide?" The reply notes "Read a transcript" and
   answers from this meeting.
2. On Home: "What did Jay commit to this week?" It searches across meetings.
3. Follow-up questions continue the conversation; New chat starts over. Per-meeting chats are saved.
4. Switch provider from the chat header; the next question goes to it.

## Automated checks
- `xcodebuild test -scheme "Whale Dev" -only-testing:WhaleTests/<Suite>` for the meeting suites in
  `WhaleTests/Meetings`. `BarkLiveTranscriptionTests` needs Bark downloaded.
- Real providers (spends tokens):
  `TEST_RUNNER_WHALE_AGENT_TESTS=1 xcodebuild test -scheme "Whale Dev" -only-testing:WhaleTests/AgentIntegrationTests`
