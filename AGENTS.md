# Repository Guidelines

## Project Structure & Module Organization

This repository is newly initialized and does not yet contain application code, tests, or assets. As the project grows, keep implementation under a clearly named source directory (for example, `src/`), tests in `tests/` or alongside the code they cover, and static assets in `assets/`. Add or update this guide when the chosen framework establishes a different layout.

## Build, Test, and Development Commands

No build system or development commands are configured yet. When adding one, document the exact setup and commands here (such as dependency installation, local development, production build, and test execution). Prefer commands that work from the repository root and do not require undocumented local state.

## Coding Style & Naming Conventions

No language or formatter has been selected. Follow the conventions of the framework and language introduced by the first implementation. Keep names descriptive and consistent: use the ecosystem's standard casing for modules, functions, types, and files. Add formatter and linter configuration with the initial code and run them before submitting changes.

## Testing Guidelines

There is no test framework or coverage requirement yet. Add tests with the first functional code, choose a framework suited to the project stack, and record the command to run the full suite. Name tests after the behavior or module they cover (for example, `feature-name.test.*`). Include regression tests for bug fixes.

## Commit & Pull Request Guidelines

There is no commit history yet, so repository-specific message conventions are not established. Use concise, imperative commit subjects that describe one change (for example, `Add expense entry model`). Pull requests should explain the change and its motivation, list relevant test or build results, link related issues when available, and include screenshots for user interface changes.

## Security & Configuration

Keep credentials and private data out of the repository. Provide safe example configuration in a documented sample file, and explain required environment variables without including real secret values.
