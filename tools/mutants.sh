#!/bin/bash
# Copyright 2026 The sundial contributors
# SPDX-License-Identifier: Apache-2.0

# Shows that sundial's tests find defects: breaks one thing in each of many copies of the can, and checks that the test named for it
# fails. The copies are packages of one build, which runs JOBS actions at a time (default 4).
#
#   tools/mutants.sh WORK [NAME...]
#
# WORK, which must not exist, gets the copies and the logs. NAMEs run only those mutants. The tests run with proofs off, since the
# contracts say nothing of results and the proofs would accept these defects.

set -euo pipefail
# Bytes and not characters: bash finds text in a large file many times faster so.
export LC_ALL=C
root=$(dirname "$(dirname "$(realpath "$0")")")
[ $# -ge 1 ] || { echo "usage: $0 WORK [NAME...]" >&2; exit 2; }
[ ! -e "$1" ] || { echo "error: $1 exists" >&2; exit 1; }
mkdir -p "$1"
work=$(realpath "$1")
shift
only=" $* "
names=()
tests=()

# copy NAME: a package with the can's code, whose proofs are off.
copy() {
  mkdir "$work/$1"
  cp -r "$root/src" "$root/specs" "$root/proofs" "$work/$1/"
  sed -E 's/^(rattle_library|rattle_test)\($/&\n    proved = False,/' "$root/BUILD.bazel" > "$work/$1/BUILD.bazel"
}

# mutant NAME TEST FILE OLD NEW: OLD must be in FILE exactly once.
mutant() {
  local name=$1 test=$2 file=$3 old=$4 new=$5 source none
  source=$(cat "$root/src/$file"; echo .)
  source=${source%.}
  none=${source//"$old"/}
  [ "$none" != "$source" ] || { echo "error: $name: $file has no such text" >&2; exit 1; }
  [ ${#none} = $((${#source} - ${#old})) ] || { echo "error: $name: $file has that text more than once" >&2; exit 1; }
  grep -F "fn $test()" "$root/src/tests.rt" > /dev/null || { echo "error: $name: there is no test $test" >&2; exit 1; }
  [ "$only" = "  " ] || [[ $only == *" $name "* ]] || return 0
  names+=("$name")
  tests+=("$test")
  copy "$name"
  printf '%s' "${source/"$old"/"$new"}" > "$work/$name/src/$file"
}

sed -E '/^local_path_override\($/,/^\)$/d' "$root/MODULE.bazel" > "$work/MODULE.bazel"
copy unbroken

# The file.
mutant version what_is_no_zone_is_refused zone.rt 'if version < b'\''2'\'' {' 'if false {'
mutant leaps what_is_no_zone_is_refused zone.rt 'if counts.leaps > 0 {' 'if false {'
mutant order what_is_no_zone_is_refused zone.rt 'Some(last) => last.0 < time,' 'Some(last) => last.0 <= time,'
mutant clock-number what_is_no_zone_is_refused zone.rt 'if !is_late || number as usize >= clocks.len() {' 'if !is_late {'
mutant no-clock what_is_no_zone_is_refused zone.rt 'if clocks.is_empty() {' 'if false {'
mutant offset-east what_is_no_zone_is_refused zone.rt 'if offset > MAX_OFFSET ||' 'if'
mutant offset-west what_is_no_zone_is_refused zone.rt ' || offset < 0i64.wrapping_sub(MAX_OFFSET) {' ' {'
mutant name-control what_is_no_zone_is_refused zone.rt 'if !byte.is_ascii_graphic() {' 'if false {'
mutant last-line what_is_no_zone_is_refused zone.rt '.strip_suffix(b"\n").ok_or(ZoneError::Damaged)?' '.strip_suffix(b"\n").unwrap_or(&[])'
mutant sign-first a_day_can_be_left_out file.rt 'if is_first && byte >= 128 {' 'if false {'
mutant summer a_clock_holds_from_its_change_to_the_next zone.rt 'is_summer: *is_summer != 0,' 'is_summer: false,'

# The zone.
mutant at-change a_clock_holds_from_its_change_to_the_next zone.rt 'Some(change) if change.0 <= moment =>' 'Some(change) if change.0 < moment =>'
mutant rule-early a_clock_holds_from_its_change_to_the_next zone.rt '(low == self.changes.len(), &self.rule)' '(low > 0, &self.rule)'
mutant rule-never a_clock_holds_from_its_change_to_the_next zone.rt '(low == self.changes.len(), &self.rule)' '(false, &self.rule)'
mutant same-clock a_change_is_what_changes_something zone.rt 'if time > moment && !self.is_same(before, number) {' 'if time > moment {'
mutant next-now a_change_is_what_changes_something zone.rt 'if time > moment &&' 'if time >= moment &&'
mutant next-listed a_change_is_what_changes_something zone.rt 'Some(last) => last.0.max(moment),' 'Some(last) => last.0,'
mutant one-early a_time_is_shown_once_twice_or_never zone.rt 'if first == second || (is_early && !is_late) {' 'if first == second {'
mutant one-late a_time_is_shown_once_twice_or_never zone.rt 'if is_late && !is_early {' 'if false {'
mutant two-order a_time_is_shown_once_twice_or_never zone.rt 'Moments::Two(early.min(late), early.max(late))' 'Moments::Two(late, early)'
mutant none-order a_time_is_shown_once_twice_or_never zone.rt 'Moments::None { before: early, after: late }' 'Moments::None { before: late, after: early }'

# The rule.
mutant default-time rules_name_days_in_three_ways rule.rt 'return Some(Change { day, time: 7200 });' 'return Some(Change { day, time: 0 });'
mutant leap-skipped rules_name_days_in_three_ways rule.rt 'is_leap(year) && day >= 60' 'day >= 60'
mutant leap-early rules_name_days_in_three_ways rule.rt 'is_leap(year) && day >= 60' 'is_leap(year) && day >= 59'
mutant last-week rules_name_days_in_three_ways rule.rt 'if day >= end { day.wrapping_sub(7) } else { day }' 'day'
mutant first-week rules_name_days_in_three_ways rule.rt '(week as i64).wrapping_sub(1)' '(week as i64)'
mutant summer-hour rules_name_days_in_three_ways rule.rt 'offset.wrapping_sub(3600), rest)' 'offset, rest)'
mutant end-offset a_time_is_shown_once_twice_or_never rule.rt '            let end = summer.end.in_year(year, summer.clock.offset);
            if end <= moment' '            let end = summer.end.in_year(year, self.standard.offset);
            if end <= moment'
mutant next-end-offset rules_name_days_in_three_ways rule.rt '[summer.end.in_year(year, summer.clock.offset), summer' '[summer.end.in_year(year, self.standard.offset), summer'
mutant own-summer a_rule_has_offsets_of_its_own rule.rt 'let clock = Clock { offset: east(offset)?, name: summer };' 'let clock = Clock { offset: standard.offset.saturating_add(3600), name: summer };'
mutant minutes a_rule_has_offsets_of_its_own rule.rt 'for unit in [60i64, 1] {' 'for unit in [1i64, 60] {'
mutant negative a_rule_has_offsets_of_its_own rule.rt 'Some((if is_negative { 0i64.wrapping_sub(seconds) } else { seconds }, rest))' 'Some((seconds, rest))'
mutant never-ends a_rule_has_offsets_of_its_own rule.rt 'start >= last {' 'start > last {'
mutant year-before a_rule_has_offsets_of_its_own rule.rt '        let mut is_summer = false;
        for near in [-1i64, 0, 1] {' '        let mut is_summer = false;
        for near in [0i64, 1] {'
mutant hours-most what_is_no_rule_is_refused rule.rt 'time(rest.strip_prefix('\''/'\'')?, 167)?' 'time(rest.strip_prefix('\''/'\'')?, 999)?'
mutant offset-most what_is_no_rule_is_refused rule.rt 'let (offset, rest) = time(rest, 24)?;' 'let (offset, rest) = time(rest, 99)?;'
mutant month-zero what_is_no_rule_is_refused rule.rt 'if month == 0 || week == 0 {' 'if week == 0 {'
mutant week-zero what_is_no_rule_is_refused rule.rt 'if month == 0 || week == 0 {' 'if month == 0 {'
mutant day-zero what_is_no_rule_is_refused rule.rt '        if day == 0 {' '        if false {'
mutant short-name what_is_no_rule_is_refused rule.rt 'if name.len() < 3 {' 'if name.len() < 1 {'
mutant rest what_is_no_rule_is_refused rule.rt 'if rest.is_empty() { Some(Change { day, time }) } else { None }' 'Some(Change { day, time })'

mutant all-year a_rule_has_offsets_of_its_own rule.rt 'if self.never_ends(summer, year) {' 'if false {'
mutant far-offset a_day_can_be_left_out zone.rt 'self.at(shown.saturating_sub(MAX_OFFSET))' 'self.at(shown.saturating_sub(86_400))'

# The calendar.
mutant hundred years_far_away_have_rules_too calendar.rt '(year.rem_euclid(100) != 0 || year.rem_euclid(400) == 0)' 'true'
mutant four-hundred years_far_away_have_rules_too calendar.rt ' || year.rem_euclid(400) == 0)' ')'
mutant era years_far_away_have_rules_too calendar.rt '.wrapping_add(before.div_euclid(400)).wrapping_sub(477)' '.wrapping_sub(473)'
mutant weekday a_time_is_shown_once_twice_or_never calendar.rt 'day.wrapping_add(4)' 'day.wrapping_add(5)'
status=0
(cd "$work" && "$root/tools/bazel.sh" test --keep_going --jobs="${JOBS:-4}" --test_output=errors //...) > "$work/build.log" 2>&1 || status=$?
(cd "$work" && "$root/tools/bazel.sh" shutdown)

# fails NAME TEST: whether the test failed on that copy.
fails() {
  grep -E "^FAILED +sundial::tests::$2(:|$)" "$work/bazel-testlogs/$1/sundial_test/test.log" > /dev/null
}

# Without a defect every test has to pass, or a failure would say nothing. Bazel's status is 3 when only tests fail.
[ "$status" = 0 ] || [ "$status" = 3 ] || { echo "error: the build ended with $status and not with failed tests: see $work/build.log" >&2; exit 1; }
grep -E '^//unbroken:sundial_test .*PASSED' "$work/build.log" > /dev/null ||
  { echo "error: the tests do not pass on the code as it is: see $work/build.log" >&2; exit 1; }

missed=0
for i in "${!names[@]}"; do
  if fails "${names[i]}" "${tests[i]}"; then
    echo "found   ${names[i]}: ${tests[i]} fails"
  else
    echo "MISSED  ${names[i]}: ${tests[i]} does not fail"
    missed=1
  fi
done
[ $missed = 0 ] || exit 1
echo "every defect was found: ${#names[@]}"
