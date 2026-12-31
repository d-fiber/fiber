#!/usr/bin/env bash
set -euo pipefail

output="$1"
folder="$(cd "$2" && pwd)/lib/"
shift 2

awk -v folder="$folder" '
  /^SF:/ { file = substr($0, 4); keep = index(file, folder) == 1 && file !~ /\/gen\// && file !~ /\.g\.dart$/; next }
  keep && /^DA:/ {
    split(substr($0, 4), fields, ",")
    key = file SUBSEP fields[1]
    if (!(key in hits)) { lines[file] = lines[file] " " fields[1]; hits[key] = 0 }
    hits[key] += fields[2]
  }
  END {
    for (file in lines) {
      print "SF:" file
      count = split(substr(lines[file], 2), numbers, " ")
      found = 0; hit = 0
      for (i = 1; i <= count; i++) {
        key = file SUBSEP numbers[i]
        print "DA:" numbers[i] "," hits[key]
        found++
        if (hits[key] > 0) hit++
      }
      print "LF:" found
      print "LH:" hit
      print "end_of_record"
    }
  }
' "$@" > "$output"
