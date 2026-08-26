# Testing

## Philosophy

100% test coverage is the key to great vibe coding. Tests let you move fast,
trust your instincts, and ship with confidence. Without them, vibe coding is
just yolo coding. With tests, it is a superpower.

## Frameworks

- Vitest with Testing Library for unit, integration, and React component tests.
- Playwright for browser smoke tests and end-to-end workflows.

## Commands

```bash
npm test
npm run test:watch
npm run test:e2e
```

## Test layers

- Unit tests live next to the source as `*.test.ts` or `*.test.tsx`.
- Integration tests exercise modules and API boundaries with external services mocked.
- Smoke and end-to-end tests live in `e2e/` and run against the local Next.js app.
- Regression tests reproduce the exact state and behavior of a QA issue.

Use `describe` and `it` blocks, make assertions about observable behavior, and
restore timers and mocks during teardown when a test changes global state.
