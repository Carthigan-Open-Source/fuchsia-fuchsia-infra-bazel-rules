# Copyright 2023 The Fuchsia Authors. All rights reserved.
# Use of this source code is governed by a BSD-style license that can be
# found in the LICENSE file.

load("@bazel_tools//tools/build_defs/cc:action_names.bzl", "ACTION_NAMES")

_FUCHSIA_CLANG_SYMLINK_NAME = "fuchsia-clang"

def configure_fuchsia_clang_host_toolchain(name):
    """Configures a host toolchain based on a fuchsia_clang installation.

    This macro will create a host toolchain based off of a `fuchsia_clang`
    repository. The `fuchsia_clang` repository must be instantiated in your
    WORKSPACE for this to work correctly.

    Note: This only works for linux machines. For mac machines we will fall
    back to the local c++ toolchain.
    ```
    load("@rules_fuchsia//fuchsia:clang.bzl", "fuchsia_clang_repository")
    fuchsia_clang_repository(
        name = "fuchsia_clang",
        ...
    )

    configure_fuchsia_clang_host_toolchain(name="host_toolchain")
    ```

    Args:
        name: The name of the repository
    """

    # Create toolchain definitions repository.
    # This creates an empty repository for non-linux hosts, which is noop.
    _generate_fuchsia_clang_host_toolchain(name = name)

    # TODO: Should we automatically register the toolchain?
    native.register_toolchains("@{}//:all".format(name))

def _generate_fuchsia_clang_host_toolchain_impl(ctx):
    tools_to_resolve = [
        "@fuchsia_clang//:bin/clang",
        "@fuchsia_clang//:bin/llvm-ar",
        "@fuchsia_clang//:bin/clang++",
        "@fuchsia_clang//:bin/lld",
        "@fuchsia_clang//:bin/llvm-objdump",
        "@fuchsia_clang//:bin/ld.lld",
        "@fuchsia_clang//:bin/llvm-strip",
        "@fuchsia_clang//:bin/llvm-nm",
        "@fuchsia_clang//:bin/llvm-objcopy",
    ]

    paths = _resolve_labels(ctx, tools_to_resolve)

    # We need to create a symlink to fuchsia_clang instead of resolving the paths
    # directly from the repository. Doing this is important for the performance
    # of this rule. For every reference to a path in the fuchsia_clang repository,
    # this rule will be run. So if we need to reference 10 tools then this function
    # will be called 10 times. We use BUILD.bazel as a marker, since we know it won't
    # go away, to set up the symlink so we don't have to resolve external paths
    # and we get to limit the amount of times that this function restarts.
    fuchsia_clang_path = ctx.path(Label("@fuchsia_clang//:BUILD.bazel")).dirname
    ctx.symlink(fuchsia_clang_path, _FUCHSIA_CLANG_SYMLINK_NAME)

    # Create a wrapper script around clang. The reason for this wrapper is because
    # the unix_cc_configure call will `readlink -f` on whatever we pass in as
    # the "gcc" tool. The clang tool in fuchsia_clang is just a symlink to llvm
    # so resolving the link will change the name. This is a problem because llvm
    # will look at the name of the symlink to figure out what subtool to execute.
    # When we change the name from clang -> llvm we will fail to launch the
    # correct subtool. We wrap the call to clang here so that we avoid this problem.
    ctx.template(
        "wrap_clang.sh",
        ctx.path(Label("@fuchsia_infra//infra/private/templates:wrap_clang.sh.template")),
        {
            "{cc}": paths["@fuchsia_clang//:bin/clang"],
        },
    )

    overridden_tools = {
        "ar": paths["@fuchsia_clang//:bin/llvm-ar"],
        "cpp": paths["@fuchsia_clang//:bin/clang++"],
        "gcc": "wrap_clang.sh",
        "lld": paths["@fuchsia_clang//:bin/lld"],
        "objdump": paths["@fuchsia_clang//:bin/llvm-objdump"],
        "ld": paths["@fuchsia_clang//:bin/ld.lld"],
        ACTION_NAMES.strip: paths["@fuchsia_clang//:bin/llvm-strip"],
        "nm": paths["@fuchsia_clang//:bin/llvm-nm"],
        "objcopy": paths["@fuchsia_clang//:bin/llvm-objcopy"],
        "dwp": _not_available(),
        "compat-ld": _not_available(),
        "gcov": _not_available(),
        "gcov-tool": _not_available(),
    }

    ctx.file("WORKSPACE.bazel", content = "")

    # Generate the BUILD file that uses our custom toolchain config.
    if ctx.os.name == "linux":
        cpu = _get_cpu_value(ctx)
        target_triple = "x86_64-unknown-linux-gnu"
        if cpu == "aarch64":
            target_triple = "aarch64-unknown-linux-gnu"

        toolchain_template = ctx.path(
            Label("@fuchsia_infra//infra/private/templates:clang_host_toolchain.BUILD.bazel"),
        )
        ctx.template(
            "BUILD.bazel",
            toolchain_template,
            {
                "{name}": ctx.name,
                "{cpu}": cpu,
                "{target_triple}": target_triple,
                "{tool_paths}": str(overridden_tools),
                "{fuchsia_clang_path}": str(fuchsia_clang_path),
            },
        )
    else:
        # We only support toolchains on linux. For any other OS we leave the build file empty so no
        # toolchains are registered, which will cause c/c++ to compile with the with default
        # non-hermetic host system's c++ toolchain.
        ctx.file("BUILD.bazel", content = "")

_generate_fuchsia_clang_host_toolchain = repository_rule(
    implementation = _generate_fuchsia_clang_host_toolchain_impl,
)

def _not_available():
    """A placeholder path which clearly shows that a tool is not available"""
    return "/usr/bin/false"

def _resolve_labels(ctx, labels):
    """Resolves a list of labels to paths."""
    return {
        label: str(ctx.path(Label(label)))
        for label in labels
    }

def _get_cpu_value(ctx):
    """Compute the cpu_value based on the OS name."""
    os_name = ctx.os.name.lower()
    if os_name.startswith("mac os"):
        return "darwin"
    if os_name.find("windows") != -1:
        return "x64_windows"

    arch = ctx.os.arch
    if arch == "aarch64":
        return "aarch64"

    return "k8"
