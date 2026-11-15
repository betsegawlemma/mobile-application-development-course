// Week 6 lab, Task 3 — the function that the saved assistant answer in
// lab/ai_answers/seats_label_tests.md writes tests for. Do not change
// this file: tool/check_faults.sh seats makes faulty copies of it.
//
// The rule:
//   0 seats or fewer -> 'Full'
//   1 to 5 seats     -> 'Almost full (N left)'
//   more than 5      -> 'N seats'

String seatsLabel(int seatsLeft) {
  if (seatsLeft <= 0) return 'Full';
  if (seatsLeft <= 5) return 'Almost full ($seatsLeft left)';
  return '$seatsLeft seats';
}
