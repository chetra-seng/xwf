# Changelog

## [0.8.0](https://github.com/chetra-seng/xwf/compare/v0.7.0...v0.8.0) (2026-12-10)


### Features

* per-tier effort and CHORE level ([cb3f765](https://github.com/chetra-seng/xwf/commit/cb3f765641140f76f106bbd46ef002728521064f))

## [0.7.0](https://github.com/chetra-seng/xwf/compare/v0.6.0...v0.7.0) (2026-12-10)


### ⚠ BREAKING CHANGES

* xwf feature no longer creates the branch and worktree; they appear on the feature's first xwf run.
* existing xwf/<base>/<slug> and xwf/<slug> branches have no base record; xwf stops once and offers to record each base with git config. Branch names stay the same.

### Features

* configurable feature branch prefix ([430ed74](https://github.com/chetra-seng/xwf/commit/430ed74185a09e2692a3e839380d2c4e333f8670))
* create feature branch and worktree on first xwf run ([39b1196](https://github.com/chetra-seng/xwf/commit/39b11962cb1975b10c5ca647142bdc5bd4cf5938))
* support native Codex subagents ([b9a37ee](https://github.com/chetra-seng/xwf/commit/b9a37ee0415488ad1b9ff3595a9716e3c4b3a51e))

## [0.6.0](https://github.com/chetra-seng/xwf/compare/v0.5.1...v0.6.0) (2026-12-01)


### Features

* accept a mode value in xwf init ([5edab95](https://github.com/chetra-seng/xwf/commit/5edab95890e3d5939fa5f64d1b9cd6bbd3b8c82b))

## [0.5.1](https://github.com/chetra-seng/xwf/compare/v0.5.0...v0.5.1) (2026-12-01)


### Bug Fixes

* give omp plugin installs xwf-prefixed skills and a versioned catalog ([6df595e](https://github.com/chetra-seng/xwf/commit/6df595e2cc4e8a8a5fc471ed7ce0a7bfd73153fe))

## [0.5.0](https://github.com/chetra-seng/xwf/compare/v0.4.0...v0.5.0) (2026-12-01)


### Features

* accept several requests in xwf feature and xwf auto ([1666291](https://github.com/chetra-seng/xwf/commit/1666291c2f1409da989b34259a4ca98625bdc689))


### Bug Fixes

* mark non-Claude harnesses experimental; map full model ids for Claude Code subagents ([08d58d6](https://github.com/chetra-seng/xwf/commit/08d58d601bb319f4321a20d4c7f258952a6d903e))

## [0.4.0](https://github.com/chetra-seng/xwf/compare/v0.3.0...v0.4.0) (2026-11-30)


### ⚠ BREAKING CHANGES

* xwf.* git config keys are no longer read. Install jq and run /xwf-setup again.
* feature branches are now xwf/<base>/<slug>. Rename old branches with git branch -m xwf/<slug> xwf/main/<slug>.

### Features

* merge features back into the branch they started from ([bb6267f](https://github.com/chetra-seng/xwf/commit/bb6267f123e662a2a78332548d91c61bf79131e1))
* store settings in user, project and local files ([e583614](https://github.com/chetra-seng/xwf/commit/e58361440aa41b4c8b5b5249500f71d4ed105b60))

## [0.3.0](https://github.com/chetra-seng/xwf/compare/v0.2.0...v0.3.0) (2026-11-30)


### Features

* add launcher and model settings with an xwf config command ([67754f7](https://github.com/chetra-seng/xwf/commit/67754f7731782b65ae9dccfa9a80a9f2a031c6f0))
* add xwf setup and require it before other commands ([1b8720d](https://github.com/chetra-seng/xwf/commit/1b8720d9fa5bc1b9229a10a5c797d8eb44700d04))
* run omp subagents through generated project agents ([c08ec67](https://github.com/chetra-seng/xwf/commit/c08ec677286db063407aa6dc890f3eadfd19c14a))


### Bug Fixes

* ship templates in standalone skills ([e3ba249](https://github.com/chetra-seng/xwf/commit/e3ba2495a561381c7e4844999174f880be9365fd))
