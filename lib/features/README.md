# features

One folder per feature (ADR-001):

```
features/<feature>/
  data/                 repositories, data sources, database tables
  domain/               models and pure logic
  presentation/
    shared/             widgets used by both modes
    simple/             Simple mode layouts
    studio/             Studio mode layouts
```

Rules:
- Logic, models and repositories exist once; only layouts differ by mode.
- A screen in both modes has one route and one controller and picks its
  layout from the current mode.
- Features never import each other's `data/` directly; they go through
  providers.

No features yet; the first arrive with WI-020 and WI-021.
