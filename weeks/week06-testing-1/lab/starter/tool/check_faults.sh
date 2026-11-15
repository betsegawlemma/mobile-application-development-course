#!/usr/bin/env bash
# Runs your tests against faulty versions of the code they test, and
# reports which faults your tests catch. A fault is "caught" when at least
# one test fails on the faulty version.
#
# Usage, from the project folder (lab/starter or lab/solution):
#   tool/check_faults.sh            Note.preview, tested by
#                                   test/features/notes/note_test.dart
#   tool/check_faults.sh seats      seatsLabel, tested by
#                                   test/exercises/seats_label_test.dart
#   tool/check_faults.sh --show     also print the changed line of each fault
#
# How it works: for each fault the script writes a changed copy of ONE file
# in lib/, runs the tests, and then puts the original file back. The
# original is also put back when you stop the script with Ctrl+C. If the
# computer stops in the middle of a run, the next run puts it back first.
# Works with bash on Linux, macOS and Git Bash on Windows.

set -u
cd "$(dirname "$0")/.." || exit 2

target=preview
show=no
for arg in "$@"; do
  case "$arg" in
    preview | seats) target="$arg" ;;
    --show) show=yes ;;
    *)
      echo "Usage: tool/check_faults.sh [preview|seats] [--show]"
      exit 2
      ;;
  esac
done

# Each fault is one sed command applied to the original file, and one
# sentence that says what is wrong.
names=()
edits=()
add_fault() {
  names+=("$1")
  edits+=("$2")
}

case "$target" in
  preview)
    code=lib/features/notes/domain/note.dart
    tests=test/features/notes/note_test.dart
    add_fault "a line of exactly maxLength characters is cut" \
      's/firstLine\.length <= maxLength/firstLine.length < maxLength/'
    add_fault "a long line is cut one character too early" \
      's/substring(0, maxLength)/substring(0, maxLength - 1)/'
    add_fault "spaces before the ellipsis are not removed" \
      's/\.trimRight()//'
    add_fault "the last line is used instead of the first" \
      's/\.first;/.last;/'
    add_fault "an empty body throws an error" \
      's/\.first;/.firstWhere((line) => line.isNotEmpty);/'
    ;;
  seats)
    code=lib/exercises/seats_label.dart
    tests=test/exercises/seats_label_test.dart
    add_fault "5 seats is not 'Almost full'" \
      's/seatsLeft <= 5/seatsLeft < 5/'
    add_fault "0 seats is not 'Full'" \
      's/seatsLeft <= 0/seatsLeft < 0/'
    add_fault "more than 5 seats says 'seat' instead of 'seats'" \
      "s/ seats';/ seat';/"
    ;;
esac

if [ ! -f "$tests" ]; then
  echo "There is no $tests yet. Write your tests first."
  exit 2
fi

backup_dir=.dart_tool/check_faults
backup="$backup_dir/$target.orig"
mkdir -p "$backup_dir"

# A backup left by an interrupted run is the original: put it back first.
if [ -f "$backup" ]; then
  cp "$backup" "$code"
  echo "Put back $code from an interrupted run."
fi
cp "$code" "$backup"

restore() {
  if [ -f "$backup" ]; then
    cp "$backup" "$code" && rm -f "$backup"
  fi
}
trap restore EXIT
trap 'exit 130' INT TERM

echo "Code:  $code"
echo "Tests: $tests"
echo
echo "Running your tests on the correct code ..."
if ! flutter test "$tests" --reporter failures-only; then
  echo
  echo "Your tests fail on the correct code. Fix the tests first, then run"
  echo "this script again."
  exit 1
fi
echo "Your tests pass on the correct code."
echo


missed=0
for i in "${!names[@]}"; do
  n=$((i + 1))
  sed -e "${edits[$i]}" "$backup" > "$code"
  if cmp -s "$backup" "$code"; then
    echo "Fault $n: could not be made, because $code has changed."
    echo "         Put back the original file (git restore $code)."
    missed=$((missed + 1))
    continue
  fi
  if flutter test "$tests" --reporter silent > /dev/null 2>&1; then
    echo "Fault $n: NOT caught - ${names[$i]}"
    missed=$((missed + 1))
  else
    echo "Fault $n: caught     - ${names[$i]}"
    :
  fi
  if [ "$show" = yes ]; then
    diff "$backup" "$code" | grep '^>' | sed 's/^>/         changed line:/'
  fi
done

restore
echo
if [ "$missed" -eq 0 ]; then
  echo "Every fault was caught."
  exit 0
fi
echo "Some faults were not caught. For each one, write a test that passes"
echo "on the correct code and fails on the faulty version."
exit 1
