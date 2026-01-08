The `@fuchsia_infra_examples` module
=======================================

This is a Bazel module exercising the API surface of `@fuchsia_infra`.

The `@fuchsia_infra_examples//:infra` target is continuously validated by the `infra-bazel-rules`
builder in [CQ][CQ] and [CI][CI].

Keeping this as a separate module (rather than in the same module as `@fuchsia_infra`) helps better
emulate the project structure of customers of `@fuchsia_infra` (especially around workspace setup),
which is [idiomatic for production-grade BCR modules][BCR Test Module]. It also simplifies
dependency management for dependencies that are used exclusively for testing (eg: `@fuchsia_sdk`).

[CQ]: https://ci.chromium.org/ui/p/fuchsia/builders/try/infra-bazel-rules
[CI]: https://ci.chromium.org/ui/p/turquoise/builders/global.dev.ci/infra-bazel-rules
[BCR Test Module]: https://github.com/bazelbuild/bazel-central-registry/blob/main/docs/README.md#test-module
