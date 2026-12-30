"""Host-side tests with mocked package commands and PRoot (no installation done)."""
import os, pathlib, subprocess, tempfile, unittest
SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "app/src/main/assets/aircrack-start.sh"
MOCK = r'''#!/bin/bash
set -eu
printf '%s\n' "$*" >> "$TEST_STATE/calls"
case "$1" in
    install)
        if [[ "${2:-}" == --help ]]; then echo --name; exit 0; fi
        touch "$TEST_STATE/container"; exit 0;;
    login)
        [[ -f "$TEST_STATE/container" ]] || exit 1
        if [[ "$#" == 2 ]]; then touch "$TEST_STATE/entered"; exit 0; fi
        case "${4:-}" in
            /bin/true) exit 0;;
            /bin/sh)
                cmd="${6:-}"
                /bin/sh -n -c "$cmd"
                if [[ "$cmd" == *'dpkg-query -s aircrack-ng'* ]]; then
                    [[ -f "$TEST_STATE/installed" ]]; exit $?
                elif [[ "$cmd" == *'apt-get install -y aircrack-ng'* ]]; then
                    touch "$TEST_STATE/installed"
                elif [[ "$cmd" == *'air-status'* ]]; then
                    printf '%s' "$cmd" > "$TEST_STATE/guest-init"
                fi
                ;;
        esac;;
esac
'''
class InstallerTest(unittest.TestCase):
    def run_case(self, ready, response):
        with tempfile.TemporaryDirectory() as td:
            root = pathlib.Path(td)
            (root/"bin").mkdir()
            (root/"home").mkdir()
            mock = root/"bin/proot-distro"
            mock.write_text(MOCK)
            mock.chmod(0o755)
            if ready:
                (root/"container").touch()
                (root/"installed").touch()
            env = dict(os.environ, PREFIX=td, HOME=str(root/"home"), TEST_STATE=td)
            p = subprocess.run(["bash", str(SCRIPT)], input=response, text=True, capture_output=True, env=env, timeout=15)
            return p, {f.name: f.read_text() for f in root.iterdir() if f.is_file()}
    def test_decline(self):
        p, files = self.run_case(False, "n\n")
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertNotIn("container", files)
        self.assertNotIn("entered", files)
    def test_install(self):
        p, files = self.run_case(False, "s\n")
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertIn("installed", files)
        self.assertIn("entered", files)
        self.assertIn("air-status", files["guest-init"])
        self.assertIn("apt-get install -y aircrack-ng", files["calls"])
        self.assertIn("install debian:12-slim --name aircrack-lab", files["calls"])
    def test_already_installed(self):
        p, files = self.run_case(True, "")
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertIn("entered", files)
        self.assertNotIn("install debian", files["calls"])
        self.assertNotIn("apt-get install -y aircrack-ng", files["calls"])
if __name__ == "__main__":
    unittest.main(verbosity=2)
