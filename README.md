# Clinic Diary

An appointment and patient app for a two-psychiatrist practice in a small town in India, built for the doctors' phones, in English and Marathi.

**[Try the demo →](https://anwaypatil.github.io/clinic-diary/)** (made-up patients, nothing real)

## Why I built it

My parents are psychiatrists in Maharashtra. Most clinic software is built for hospitals: complicated, English-only and generic. Psychiatry has its own needs. Most visits are medication reviews, families are closely involved in care, patients who drop out of treatment need a phone call, and privacy matters even more because of stigma in a small town.

## What it does

- **Today's queue** for both doctors (or one at a time): Booked → Arrived → With doctor → Done, or Missed. Visit type is shown at a glance: new consultation, follow-up or therapy session.
- **Needs a call:** patients who missed a visit or are overdue for follow-up with nothing booked, high-risk patients first.
- **Medicines carried forward:** each visit note starts with the current prescription, so the doctor only edits what changed. The history shows what was started, stopped or changed at every visit.
- **Scores over time:** PHQ-9 and GAD-7 with severity bands.
- **Risk flag** (watch / high risk) with a note, visible wherever the patient appears.
- **Family contact:** relation and phone, with the option to send reminders to the family instead of the patient.
- **Private by default:** WhatsApp reminders never mention psychiatry or the reason for the visit, and a "hide names" switch shows only initials when the phone is on the desk.
- **English and मराठी**, switchable at any time.
- **Patient booking page** ([book.html](https://anwaypatil.github.io/clinic-diary/book.html)): patients or family members request a visit with a short form that opens WhatsApp with the request written out. It asks for no symptoms, works for booking on someone else's behalf, and points anyone in crisis to 112 and the Tele MANAS helpline (14416).

## Real use

The demo runs on made-up patients in the browser. For the clinic itself, records live in a private Supabase database (Mumbai region):

- Doctors sign in with a 6-digit code sent to their email. Only emails on the clinic's staff list get in.
- Both doctors' phones stay in sync, live.
- The public booking page can **add** a request but can't read anything. Requests show up in the doctors' **Requests** tab, where one tap confirms them and opens a WhatsApp confirmation.

The database setup is in [`supabase/schema.sql`](supabase/schema.sql). Open the demo any time with `?demo` at the end of the address.

## Privacy

This repository contains only the app's code. No patient data is ever stored here.
The demo saves made-up data in the browser. The real version used by the clinic will keep records in a private database with sign-in, hosted in India.

## Built with

Plain HTML, CSS and JavaScript in one file, hosted on GitHub Pages. Built with Claude.

## Next

- Shared, synced database with sign-in (Supabase, Mumbai region) so both doctors see the same queue
- Works offline and syncs when the connection returns
- Daily summary: patients seen, follow-ups due this week
