# Where to go next

## Before you use this on real servers

- [ ] Turn SSH host key checking back on, by removing the two "lab only" settings from `ansible.cfg`.
- [ ] Keep the project in Git, and commit before each run, so that you always know what was applied.
- [ ] Start with something harmless, such as `/etc/motd`, on one server, using `--limit`.
- [ ] Always run with `--check --diff` first.
- [ ] Find out what else manages the server. If something else also controls a file, the two will keep undoing each other's work.
- [ ] Use `serial` for anything that restarts a service people depend on.

## Topics worth learning next

| Topic | When you'll want it |
|---|---|
| [Blocks with `rescue`](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_blocks.html) | You need to undo something if a later step fails |
| [Dynamic inventory](https://docs.ansible.com/projects/ansible/latest/inventory_guide/intro_dynamic_inventory.html) | Your servers come and go, and a cloud provider knows the current list |
| [Molecule](https://docs.ansible.com/projects/molecule/) | You want automatic tests for your roles |
| [Execution environments](https://docs.ansible.com/projects/ansible/latest/getting_started_ee/index.html) | Everyone on a team needs the same version of Ansible and its collections |
| [AWX](https://github.com/ansible/awx) | You want a web interface, schedules and access control |

## If you look after a cluster

Everything here applies to a compute cluster, with a few extra habits:

- Make groups that match the roles nodes play, such as `login`, `compute` and `gpu`.
- Ansible works on five servers at a time by default. For hundreds of nodes, raise it with `--forks 50`.
- Take a node out of the scheduler before a disruptive change, and return it only after a health check. The rolling update in [exercise 3](exercises.md#3-release-without-downtime) has the right shape for that.
- Try every change on one drained node first.

## Reference

- [Ansible documentation](https://docs.ansible.com/)
- [List of built-in modules](https://docs.ansible.com/projects/ansible/latest/collections/ansible/builtin/index.html)
- [Good practices for Ansible content](https://redhat-cop.github.io/automation-good-practices/)

## Next tool

Ansible configures servers that already exist. To *create* them from code too, try the companion [Terraform tutorial](https://geoffreyweal.github.io/terraform-tutorial/).
