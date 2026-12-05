#!/usr/bin/env python3
"""Copy pinned skill directories beside security-team without overwriting existing entries."""
import argparse
import pathlib
import re
import shutil
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
# Canonical skill locations at explicitly recorded revisions, excluding test fixtures
# and duplicate host-specific variants. A root entry installs the repository as a skill.
SOURCES = [
 ('kenryu42/cc-safety-net','267e8d083eccd0512da3652c6b632bb20b33d2fd',['skills/*/SKILL.md']),
 ('agamm/claude-code-owasp','1ae29cb22518560e3625d77f2ae64f61647d9201',['.claude/skills/*/SKILL.md']),
 ('tanviet12/vbsec','5fed550c3f1e292fd823c03288eb121792e0a7fc',['skills/codex/*/SKILL.md']),
 ('ghostsecurity/skills','25fdf068760723b85b40e0224a3b8533e4aab31f',['plugins/*/skills/*/SKILL.md']),
 ('cloudflare/security-audit-skill','c1c8a8c1471069fb0e188eeaff69b8e8db6564a8',['skills/*/SKILL.md']),
 ('trailofbits/skills','149d7b21f4067765b82e67029730b42d228ef4b4',['plugins/*/skills/*/SKILL.md']),
 ('AgriciDaniel/pya','416c17fa09a234a1a34709d31b335d30196b9899',['skills/*/SKILL.md']),
 ('codexstar69/bug-hunter','b412f9885e3ec074625a88c862c3f5b6724ec3b4',['SKILL.md','skills/*/SKILL.md']),
 ('anthropics/defending-code-reference-harness','d3bea6b5793b5f3d59a75ebe69a58efa88383145',['.claude/skills/*/SKILL.md']),
 ('ptn1411/skill','8655811c4cbd87b928ef713b8936c18910719607',['*/SKILL.md']),
 ('yeswehack/claude-kit','3928c3475bae5211835d05190d17fa1c445dd6f7',['skills/*/SKILL.md']),
]


def check_catalog():
    catalog = (ROOT / 'skills/security-team/references/catalog.md').read_text(encoding='utf-8')
    repos = re.findall(r'^\|\s*\[[^]]+\]\(https://github\.com/([\w.-]+/[\w.-]+)\)', catalog, re.M)
    if len(repos) != len(SOURCES) or set(repos) != {s[0] for s in SOURCES}:
        raise ValueError('Installer sources do not match the catalog')


def run(*args):
    subprocess.run(args, check=True, stdout=subprocess.DEVNULL)


def install(destination, preview=False):
    check_catalog()
    if preview:
        print(f'Would install Security Team and available skills beside {destination}')
        for repo, sha, patterns in SOURCES:
            print(f'  {repo} at {sha}: {", ".join(patterns)}')
        print('Existing directories and duplicate skill names will be skipped; exact names require download.')
        return
    parent = destination.parent
    with tempfile.TemporaryDirectory(prefix='security-team-skills-') as temp:
        plan, seen = [], {destination.name.casefold(): 'Security Team'}
        for i, (repo, sha, patterns) in enumerate(SOURCES):
            checkout = pathlib.Path(temp) / str(i)
            run('git', 'init', '-q', str(checkout))
            run('git', '-C', str(checkout), 'remote', 'add', 'origin', f'https://github.com/{repo}.git')
            run('git', '-C', str(checkout), 'fetch', '-q', '--depth=1', 'origin', sha)
            run('git', '-C', str(checkout), 'checkout', '-q', '--detach', 'FETCH_HEAD')
            actual = subprocess.check_output(['git', '-C', str(checkout), 'rev-parse', 'HEAD'], text=True).strip()
            if actual != sha:
                raise RuntimeError(f'Unexpected revision for {repo}')
            matches = sorted({p for pattern in patterns for p in checkout.glob(pattern) if p.is_file()})
            if not matches:
                raise RuntimeError(f'No matching skills in {repo}')
            for skill in matches:
                name = repo.split('/')[1] if skill.parent == checkout else skill.parent.name
                if name.casefold() in seen:
                    print(f'Skipped {repo}/{skill.relative_to(checkout)}: name {name} also used by {seen[name.casefold()]}')
                    continue
                seen[name.casefold()] = repo
                plan.append((repo, sha, name, skill.parent))
        parent.mkdir(parents=True, exist_ok=True)
        for repo, sha, name, source in plan:
            target = parent / name
            if target.exists() or target.is_symlink():
                print(f'Skipped {target}: already exists (version not checked)')
                continue
            shutil.copytree(source, target, ignore=shutil.ignore_patterns('.git'))
            print(f'Installed {name} from {repo} at {sha}')
    print('No dependencies, hooks, integrations or services were installed or activated.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('destination', type=pathlib.Path)
    parser.add_argument('--preview', action='store_true')
    args = parser.parse_args()
    install(args.destination.absolute(), args.preview)
