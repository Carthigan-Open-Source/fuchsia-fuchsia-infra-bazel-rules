# Copyright 2026 The Fuchsia Authors. All rights reserved.
# Use of this source code is governed by a BSD-style license that can be
# found in the LICENSE file.

"""Module extension wrapper for `fuchsia_clang_repository`.

Allows `@fuchsia_clang` instances to be shared between `@fuchsia_infra` and parent modules, which
are necessarily unopinionated about the `@fuchsia_clang` version that it uses.

This requirement is the reason we do not use the existing `fuchsia_clang_ext` module extension in
`@rules_fuchsia`, which does not meet this requirement.
"""

load("@rules_fuchsia//fuchsia:clang.bzl", "fuchsia_clang_repository")

def _fuchsia_clang_ext_impl(_module_ctx):
    fuchsia_clang_repository(
        name = "fuchsia_clang",
        cipd_bin = "@cipd_tool//:cipd",
        cipd_ensure_file = "//manifests:clang.ensure",
    )

fuchsia_clang_ext = module_extension(
    implementation = _fuchsia_clang_ext_impl,
)
