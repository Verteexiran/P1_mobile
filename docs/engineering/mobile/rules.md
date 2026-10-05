# Mobile rules (apply to every task)
1. ENGLISH in code, identifiers, comments, docs, commit messages. All UI text is
   FARSI only and lives in the localization file (lib/l10n/app_fa.arb). No
   hard-coded UI strings in widgets.
2. RTL always. Use EdgeInsetsDirectional, AlignmentDirectional, start/end instead
   of left/right. Test every screen in RTL.
3. LAYERS: screen/widget -> controller (Riverpod) -> repository -> data source
   (api or local database). Widgets never call dio or the database directly.
4. BACKEND CONTRACT IS FROZEN. Read docs/api/mobile-contract.md and
   docs/engineering/backend-full-description.txt. Never invent endpoints or
   fields. Ignore unknown JSON keys. Every enum switch has a default arm.
   Never send user_id (identity = bearer token only).
5. ERRORS: parse the backend error envelope {error:{code,message,request_id,details}}
   and map each error.code to a Farsi message. Never show raw backend text.
6. LOCAL-FIRST: the phone owns the full health history; the app must work offline.
7. NO MEDICAL INTERPRETATION. The UI never says a value is good, bad, healthy,
   dangerous, or diagnoses anything. Show data, trends and "insufficient data"
   explicitly. Never invent, estimate or fill in missing data.
8. SECURITY: tokens only in flutter_secure_storage. Never log tokens, health
   values, or AI text. No secrets in source code.
9. DESIGN: follow docs/design/DESIGN.md adapted to a dark theme and a health app
   (see task F01 for the exact mapping). Minimum tap target 56 px, minimum text
   16 px, color is never the only signal (always icon or text too).
10. DEPENDENCIES: add only what the task names. Anything else must be justified
    in the report. No code generation (no build_runner, no freezed).
11. SCOPE: never start the next task, never touch backend/, never edit files
    unrelated to the current task.
12. GATES before saying "done" (show the real output of each):
    dart format --set-exit-if-changed .
    flutter analyze
    flutter test
    flutter build apk --debug
    (run them inside mobile/)
13. REPORT: write docs/engineering/mobile/task-fNN-report.md: files created or
    changed, packages added, commands run, test results, problems, warnings,
    decisions.
14. GIT: commit ONLY at the end of a task, after all gates pass, with the message
    "FNN: <short title>". Never commit secrets or build output.
