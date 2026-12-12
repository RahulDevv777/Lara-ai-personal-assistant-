# M4.9 Scheduled jobs — plan
Spec: `docs/design/specs/2026-12-03-scheduled-jobs-design.md`. Native execution, tests first. Mic files untouched.

1. `AlmostHumanCore/Jobs/Jobs.swift`: `JobTime.next(...)`; on `MemoryStore`: `addJob`, `jobs()`, `cancelJob`, `takeDue`,
   `keepResult`; tool `schedule` (add, list, cancel, last).
2. `AlmostHumanCore/Jobs/JobRunner.swift`: allow-list (`JobRunner.allowed`), no-asking, no web after private reads, own empty
   history, spoken form without wake words.
3. `AppModel`: one loop for the evening reminder and jobs, one thing said at a time, same stop-before-mic path.
   `Learner` and `KnowHow` learn nothing from `schedule`. Reminders and jobs told apart in both descriptions.
4. Review, install, checks, records.

Review focus: a job doing anything outward; planted job; time computed wrong; web after private; two jobs at once;
a reminder turned into a job.
