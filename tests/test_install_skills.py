import importlib.util
import pathlib
import tempfile
import unittest

SCRIPT = pathlib.Path(__file__).resolve().parents[1] / 'scripts/install-skills.py'
spec = importlib.util.spec_from_file_location('installer', SCRIPT)
installer = importlib.util.module_from_spec(spec)
spec.loader.exec_module(installer)


class TriageInstallationTest(unittest.TestCase):
    def test_distinct_names_and_bundled_files(self):
        with tempfile.TemporaryDirectory() as temp:
            root = pathlib.Path(temp)
            for repo, rel, name in [
                ('anthropics/defending-code-reference-harness', '.claude/skills/triage', 'finding-triage'),
                ('yeswehack/claude-kit', 'skills/triage', 'report-triage'),
            ]:
                checkout = root / repo.split('/')[0]
                source = checkout / rel
                source.mkdir(parents=True)
                (checkout / 'LICENSE').write_text('upstream license')
                (source / 'SKILL.md').write_text('---\nname: triage\ndescription: Test\n---\n# triage\n/triage <args>\npython3 .claude/skills/_lib/checkpoint.py\n.claude/skills/triage/fixtures/example.json\n')
                (source / 'references').mkdir()
                (source / 'references/test.md').write_text('reference')
                if name == 'finding-triage':
                    helper = checkout / '.claude/skills/_lib/checkpoint.py'
                    helper.parent.mkdir(parents=True)
                    helper.write_text('print("checkpoint")')
                dest = root / name
                installer.install_skill(source, dest, repo, checkout, name)
                result = (dest / 'SKILL.md').read_text()
                self.assertIn(f'name: {name}\ndescription: Test', result)
                self.assertTrue((dest / 'UPSTREAM-LICENSE').is_file())
                self.assertTrue((dest / 'references/test.md').is_file())
                if name == 'finding-triage':
                    self.assertIn('<finding-triage-dir>/scripts/checkpoint.py', result)
                    self.assertIn('/finding-triage <args>', result)
                    self.assertNotIn('.claude/skills/_lib/checkpoint.py', result)
                    self.assertTrue((dest / 'scripts/checkpoint.py').is_file())
            self.assertEqual(installer.RENAMES[('yeswehack/claude-kit', 'skills/triage/SKILL.md')], 'report-triage')
            self.assertEqual(installer.RENAMES[('anthropics/defending-code-reference-harness', '.claude/skills/triage/SKILL.md')], 'finding-triage')


if __name__ == '__main__':
    unittest.main()
