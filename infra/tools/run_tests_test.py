#!/usr/bin/env python3
# Copyright 2026 The Fuchsia Authors. All rights reserved.
# Use of this source code is governed by a BSD-style license that can be
# found in the LICENSE file.

import os
from pathlib import Path
import shutil
import tempfile
import unittest

from infra.tools import run_tests


class RunTestsSymlinkTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.base = self.root / "base"
        self.base.mkdir()

    def _make_sandbox(self, paths, base_dir=None, strategy="copy"):
        sandbox = run_tests.make_sandbox(base_dir or self.base, paths, strategy)
        self.addCleanup(shutil.rmtree, sandbox)
        return sandbox

    def test_expand_paths_relative_symlink(self):
        (self.base / "dir").mkdir()
        (self.base / "dir" / "target.txt").write_text("hello")
        (self.base / "sub").mkdir()
        (self.base / "sub" / "link.txt").symlink_to("../dir/target.txt")

        self.assertEqual(
            run_tests.expand_paths(self.base, ["sub/link.txt"]),
            {Path("sub/link.txt"), Path("dir/target.txt")},
        )

    def test_expand_paths_normalizes_absolute_symlink_and_base(self):
        (self.base / "dir").mkdir()
        (self.base / "dir" / "target.txt").write_text("hello")
        (self.base / "sub").mkdir()
        (self.base / "sub" / "link.txt").symlink_to(
            self.base / "sub" / ".." / "dir" / "target.txt"
        )

        unnormalized_base = self.root / "other" / ".." / "base"
        (self.root / "other").mkdir()
        self.assertEqual(
            run_tests.expand_paths(unnormalized_base, ["sub/link.txt"]),
            {Path("sub/link.txt"), Path("dir/target.txt")},
        )

    def test_make_sandbox_copy_preserves_chained_relative_symlinks(self):
        for name in ("a", "b", "c"):
            (self.base / name).mkdir()
        (self.base / "c" / "file.txt").write_text("chained")
        (self.base / "b" / "link2.txt").symlink_to("../c/file.txt")
        (self.base / "a" / "link1.txt").symlink_to("../b/link2.txt")

        sandbox = self._make_sandbox(["a/link1.txt"])

        self.assertTrue((sandbox / "c" / "file.txt").exists())
        self.assertTrue((sandbox / "b" / "link2.txt").is_symlink())
        self.assertTrue((sandbox / "a" / "link1.txt").is_symlink())
        self.assertEqual((sandbox / "a" / "link1.txt").read_text(), "chained")
        self.assertEqual(
            (sandbox / "a" / "link1.txt").resolve(),
            (sandbox / "c" / "file.txt").resolve(),
        )

    def test_make_sandbox_copy_relative_symlink_outside_base(self):
        outside = self.root / "outside"
        outside.mkdir()
        (outside / "ext.txt").write_text("external")
        (self.base / "sub").mkdir()
        rel_outside = os.path.relpath(outside / "ext.txt", self.base / "sub")
        (self.base / "sub" / "ext_link.txt").symlink_to(rel_outside)

        sandbox = self._make_sandbox(["sub/ext_link.txt"])

        dest = sandbox / "sub" / "ext_link.txt"
        self.assertFalse(dest.is_symlink())
        self.assertEqual(dest.read_text(), "external")

    def test_make_sandbox_copy_ignores_dangling_symlink(self):
        (self.base / "sub").mkdir()
        (self.base / "sub" / "dangling").symlink_to("../does_not_exist")

        sandbox = self._make_sandbox(["sub/dangling"])

        self.assertFalse((sandbox / "sub" / "dangling").exists())
        self.assertFalse((sandbox / "sub" / "dangling").is_symlink())


if __name__ == "__main__":
    unittest.main()
