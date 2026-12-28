# AGENTS.md — Guide for AI Coding Agents

**FoodMood** is a pure-Swift, zero-dependency, offline-first SwiftUI iOS 17+ app for Nigerian grocery planning, meal discovery, and bill-aware budgeting.

## Rules
1. Never add third-party packages or cloud backends unless explicitly requested.
2. Never hardcode fake Nigerian market prices or guessed YouTube URLs. Unpriced ingredients must remain `nil` until set by the user, and YouTube links default to live search URLs plus user-saved `savedTutorialURL`.
3. Keep `Config/Local.xcconfig` gitignored; never commit personal `DEVELOPMENT_TEAM` IDs.
4. Keep `BudgetEngine`, `MealPlannerEngine`, and `GroceryAggregator` pure and unit-tested.
5. Verify builds via `xcodebuild` before finishing changes.
6. Never commit or push to git without explicit user permission.
