# Conformance

`run.sh` compares sundial with ICU, as Node.js has it, on every zone of IANA's Time Zone Database, release 2026c. It needs an installed Rattle toolchain 0.33.440, `curl`, `zic`,
and a Node.js whose time zones are of that release, which `record/record.js` checks.

For each of 597 names, `record/record.js` writes the offsets that ICU gives at 998 moments from 1900 to 2100. `src/main.rt` compares them, and checks at each of these moments, and around each
change, that the time which clocks show has the moment among its own.

Nothing differs. None of this folder is part of the can.
