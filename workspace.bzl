# Copyright 2023 The Fuchsia Authors. All rights reserved.
# Use of this source code is governed by a BSD-style license that can be
# found in the LICENSE file.

load(
    "//infra/workspace:fuchsia_clang_ext.bzl",
    _fuchsia_clang_ext = "fuchsia_clang_ext",
)
load(
    "//infra/workspace:fuchsia_infra_workspace.bzl",
    _fuchsia_infra_workspace = "fuchsia_infra_workspace",
)

fuchsia_clang_ext = _fuchsia_clang_ext
fuchsia_infra_workspace = _fuchsia_infra_workspace
