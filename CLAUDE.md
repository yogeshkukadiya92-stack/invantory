## Testing

- Run unit and integration tests with `npm test`.
- Run browser tests with `npm run test:e2e`.
- Unit tests live beside source files; browser tests live in `e2e/`.
- See `TESTING.md` for conventions and test-layer guidance.
- Aim for 100% coverage so changes remain safe.
- Add a corresponding test for every new function.
- Add a regression test for every bug fix.
- Test error handling by triggering the error.
- Test both paths of every new conditional.
- Never commit code that breaks existing tests.
