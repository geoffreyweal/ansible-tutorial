# Cheat sheet

The whole tutorial on one page.

## Everyday commands

| To do this | Run |
|---|---|
| Test the connection to every server | `ansible all -m ansible.builtin.ping` |
| Run one command | `ansible web -a "uptime"` |
| Run one command as root | `ansible web -b -a "whoami"` |
| Show your groups | `ansible-inventory --graph` |
| Show one server's variables | `ansible-inventory --host web2` |
| Preview a playbook | `ansible-playbook site.yml --check --diff` |
| Run a playbook | `ansible-playbook site.yml` |
| Run on some servers only | `ansible-playbook site.yml --limit web1` |
| Run some parts only | `ansible-playbook site.yml --tags web` |
| Override a variable | `ansible-playbook site.yml -e "site_title=Test"` |
| Read a module's documentation | `ansible-doc ansible.builtin.copy` |
| Check for mistakes | `ansible-lint` |

## The safe way to make a change

1. Edit the files and commit them.
2. `ansible-lint`
3. `ansible-playbook site.yml --check --diff`
4. `ansible-playbook site.yml --limit <one server>`
5. `ansible-playbook site.yml`
6. Run it again and expect `changed=0`.

## Shape of a playbook

```yaml
---
- name: What this play is for
  hosts: web
  become: true
  tasks:
    - name: Write the configuration
      ansible.builtin.template:
        src: app.conf.j2
        dest: /etc/app.conf
        mode: "0644"
      notify: Restart app
  handlers:
    - name: Restart app
      ansible.builtin.service:
        name: app
        state: restarted
```

## Modules you'll use most

All of these start with `ansible.builtin.`

| Module | Manages |
|---|---|
| `apt`, `dnf`, `package` | Packages |
| `service` | Services |
| `copy`, `template` | Files, copied as they are or filled in |
| `file` | Folders, links, permissions, deletion |
| `lineinfile`, `blockinfile` | Part of an existing file |
| `user`, `group` | Accounts |
| `command`, `shell` | Anything without a module of its own; `shell` allows pipes |
| `uri` | HTTP requests and health checks |
| `debug`, `assert` | Printing values and checking assumptions |

## Task keywords

| Keyword | Meaning |
|---|---|
| `when: x == 'y'` | Run only if this is true (no `{{ }}` needed) |
| `loop: "{{ things }}"` | Repeat for each `item` |
| `register: result` | Save the outcome |
| `changed_when: false` | This never changes anything |
| `failed_when: "'ERROR' in result.stdout"` | Decide for yourself what counts as failure |
| `notify: Reload nginx` | Run a handler at the end, if this task changed something |
| `no_log: true` | Keep the output out of the logs |

## Variables, weakest to strongest

Role `defaults` → `group_vars/all` → `group_vars/<group>` → `host_vars/<server>` → play `vars` → role `vars` → task `vars` → `-e`

## Vault

| To do this | Run |
|---|---|
| Encrypt a file | `ansible-vault encrypt vault.yml` |
| Edit it | `ansible-vault edit vault.yml` |
| Look at it | `ansible-vault view vault.yml` |
| Run a playbook that needs it | `ansible-playbook site.yml --ask-vault-pass` |

## When something breaks

1. `UNREACHABLE`: try plain `ssh`. The problem isn't in your playbook.
2. `Permission denied` in a task: is `become: true` missing?
3. `is undefined`: look for a typo, or a variables file whose name doesn't match its group.
4. Nothing happened: read the recap. Was it `skipped`, or were no hosts matched?
5. Still stuck: add `-vvv`.
