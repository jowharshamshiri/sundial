# sundial

Time zones for Rattle programs: what clocks show at a moment, and the moments at which they show a time. It reads the compiled files of IANA's Time Zone
Database (TZif, RFC 9636), those of `/usr/share/zoneinfo` among them.

```rattle
use sundial::{Moments, Zone};

/// The moment at which clocks show a time. A time that is left out is taken as far after the change as it says, and of two
/// moments it is the first, as calendars do.
fn moment_of(zone: &Zone, shown: i64) -> i64 {
    match zone.moments_of(shown) {
        Moments::One(moment) | Moments::Two(moment, _) | Moments::None { before: moment, .. } => moment,
    }
}
```

## Interface

```rattle
impl Zone {
    pub fn read(file: &[u8]) -> Result<Zone, ZoneError>;
    pub fn at(&self, moment: i64) -> Local<'_>;
    pub fn moments_of(&self, shown: i64) -> Moments;
    pub fn next_change(&self, moment: i64) -> Option<i64>;
}

// Local, Moments and ZoneError: Clone, Copy, Debug, PartialEq, Eq. The error also Display and Error.
pub struct Local<'a> { pub offset: i32, pub is_summer: bool, pub name: &'a str }
pub enum Moments { One(i64), Two(i64, i64), None { before: i64, after: i64 } }
pub enum ZoneError { NotAZone, TooOld, Damaged, LeapSeconds, InvalidRule }
```

## What each does

**A moment** is a number of seconds since 1 January 1970, 00:00 UTC, without leap seconds, as Unix has it. **What a clock shows** is the same kind of number for the clock's own date
and time, as if it stood at UTC: in Berlin in winter, the moment 0 is shown as 3600, which is 01:00. To make dates of such numbers, take a calendar, such as the can `almanac`.

- **`Zone::read`** takes the bytes of a file. The can reads no file itself.
- **`at`** gives how many seconds clocks are ahead of UTC at a moment, whether that is summer time, and the database's short name for it, as `CEST` or `+0330`.
- **`moments_of`** is the way back. Most times come once. When clocks are put back an hour comes twice, and when they are put forward an hour is left out: then you
  get what the moment would be with the offset before the change, and with that after it.
- **`next_change`** gives the next moment from which `at` gives something else, or `None` if there is none, as where summer time lasts all year.

After the last change that a file lists, its rule for the years to come holds, and before the first the first clock does.

| Error | When |
|---|---|
| `NotAZone` | The bytes do not begin as a compiled time zone |
| `TooOld` | The file is of version 1, which has no times after 2037. `zic` has written newer ones since 2008 |
| `Damaged` | It breaks off, or its numbers contradict each other |
| `LeapSeconds` | It counts leap seconds, as those of `/usr/share/zoneinfo/right` do |
| `InvalidRule` | Its last line is no rule |

## Limits

Any moment that an `i64` holds has an answer, by the Gregorian calendar. Near both ends the numbers stop at the largest or smallest one. A zone takes 16 bytes for each change that its file lists, and the largest have
about 300. `at` halves the list until it finds the change, and `next_change` goes along it.

## What is proved

`rack build` checks these claims, with Rattle toolchain 0.33.440.

- **Total:** every function ends and does not panic, for every file and every number. That does not cover running out of memory.
- **In bounds:** every index, slice and sum.
- **Nothing beside their results:** the functions allocate, and read and write no file, clock or device (`specs/Allows.antt`).

**Only tested:** that the answers are right. `conformance/run.sh` compares sundial with ICU, as Node.js has it, on all 597 names of release 2026c, at 998 moments each from 1900 to 2100: no offset
differs. It also goes there and back at each of the 64,725 changes until 2100. ICU has no names as the database does, and no summer time that it tells, so these two are tested on a few made files only.

Rattle is experimental research software: a proof is checked by that toolchain, under the assumptions that the toolchain's proof report
states. A program built with proofs off has only the tests.

## Standard

[RFC 9636](https://www.rfc-editor.org/rfc/rfc9636), versions 2 to 4, without leap seconds. An offset may be at most 26 hours.

## What it does not do

- Find the zone that a computer is set to, or the file of a name.
- Names for people, as `Central European Summer Time`.
- Dates: it counts seconds.

Governments change their clocks at short notice, and the database has several releases a year. Ship new files with your program, or read those of the system.

## Licence

Apache-2.0. The can holds nothing of the database, which is in the public domain.
