// Copyright 2026 The sundial contributors
// SPDX-License-Identifier: Apache-2.0

// Writes what Node.js says of time zones: for each zone a line with its name and its offsets from UTC, in seconds, at the
// moments that the first line gives:
//
//     node conformance/record/record.js ZONES > FILE
//
// ZONES is a file with a name to a line. Names that this Node.js does not know are left out, and told.

"use strict";
if (process.versions.tz !== "2026c") {
  console.error(`error: this Node.js has release ${process.versions.tz} of the time zones, and not 2026c`);
  process.exit(1);
}
const names = require("fs").readFileSync(process.argv[2], "utf8").trim().split("\n");
// Every 73 days and some hours from 1900 to 2100, so that each time of the year and of the day comes up.
const moments = [];
for (let moment = -2208988800; moment < 4102444800; moment += 73 * 86400 + 5 * 3600 + 7 * 60 + 11) moments.push(moment);
const out = ["moments\t" + moments.join(" ")];
for (const name of names) {
  let format;
  try {
    format = new Intl.DateTimeFormat("en-US", { timeZone: name, timeZoneName: "longOffset", year: "numeric" });
  } catch {
    console.error(`note: this Node.js has no ${name}`);
    continue;
  }
  const offsets = moments.map(moment => {
    const text = format.format(moment * 1000).match(/GMT(?:([+-])(\d\d):(\d\d)(?::(\d\d))?)?/);
    return text[1] ? (text[1] === "-" ? -1 : 1) * (text[2] * 3600 + text[3] * 60 + (text[4] || 0) * 1) : 0;
  });
  out.push(`${name}\t${offsets.join(" ")}`);
}
process.stdout.write(out.join("\n") + "\n");
