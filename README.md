# Ansible tutorial

A hands-on tutorial for learning [Ansible](https://docs.ansible.com/). You practise on four small Linux servers that run as Docker containers on your own computer, so there's no cloud account to set up and nothing to pay for.

**Read it online: <https://geoffreyweal.github.io/ansible-tutorial/>**

## What it covers

| Chapter | Topic |
|---|---|
| 1 | Inventory and ad-hoc commands |
| 2 | Playbooks, idempotence, and previewing changes |
| 3 | Variables, facts and templates |
| 4 | Handlers, loops, conditions and tags |
| 5 | Roles and collections |
| 6 | Keeping secrets with Ansible Vault |
| 7 | Debugging and linting |

There are also three larger exercises with solutions (repairing a playbook, a load balancer, a rolling release) and a one-page cheat sheet.

## Quick start

You need Docker, Git and Ansible. The [setup page](https://geoffreyweal.github.io/ansible-tutorial/setup/) explains each step.

```bash
git clone https://github.com/geoffreyweal/ansible-tutorial.git
cd ansible-tutorial
ssh-keygen -t ed25519 -N '' -C ansible-lab -f lab/keys/lab_key
(cd lab && docker compose up -d --build)
mkdir workspace && cd workspace
```

Then start with [chapter 1](https://geoffreyweal.github.io/ansible-tutorial/01-inventory/).

## Structure

```
├── lab/             # the practice servers
├── checkpoints/     # the finished project for each chapter
├── solutions/       # answers to the larger exercises
└── Documentation/   # the tutorial itself (MkDocs)
```

The checkpoint for chapter 6 has a file encrypted with Ansible Vault. Its password is `practice-only`, and the secret inside is made up.

To use a checkpoint, copy it into `workspace`, because the paths to the SSH key only work from there:

```bash
cp -R ../checkpoints/05-roles/. .
```

## Editing the documentation

```bash
pip install -r Documentation/requirements.txt
cd Documentation
mkdocs serve
```

Then open <http://127.0.0.1:8000>. Pushing to `main` publishes the site through GitHub Actions.

## See also

The companion [Terraform tutorial](https://github.com/geoffreyweal/terraform-tutorial).
