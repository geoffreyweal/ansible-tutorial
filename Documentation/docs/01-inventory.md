# 1. Inventory and ad-hoc commands

Before Ansible can do anything, it needs to know which servers exist. That list is the **inventory**.

## Configure Ansible

Ansible looks for a file called `ansible.cfg` in the folder you run it from. Create one in your `workspace` folder:

```ini title="ansible.cfg"
[defaults]
inventory = inventory.yml
interpreter_python = auto_silent
# Lab only: the containers get new host keys whenever they are rebuilt.
host_key_checking = False

[ssh_connection]
# Lab only: don't record the containers' host keys in ~/.ssh/known_hosts.
ssh_args = -o ControlMaster=auto -o ControlPersist=60s -o UserKnownHostsFile=/dev/null
```

The first setting means you won't have to type `-i inventory.yml` every time. The second hides a warning about which Python each server uses.

!!! warning "Don't copy the last two settings to real servers"
    SSH normally remembers each server's host key and warns you if it changes, because that can mean somebody is impersonating the server. These containers get new keys whenever they're rebuilt, so the check would only get in the way here. On real servers, leave it on.

## Write the inventory

```yaml title="inventory.yml"
---
all:
  vars:
    ansible_host: 127.0.0.1
    ansible_user: ansible
    ansible_ssh_private_key_file: ../lab/keys/lab_key
  children:
    web:
      hosts:
        web1:
          ansible_port: 2221
        web2:
          ansible_port: 2222
    db:
      hosts:
        db1:
          ansible_port: 2223
```

There are two **groups**, `web` and `db`, with servers inside them. Every server also belongs to the built-in group `all`.

The names `web1`, `web2` and `db1` are labels you choose. The `ansible_*` variables say how to reach each one. In this lab every server is on `127.0.0.1` with a different port. With real servers, each would have its own `ansible_host`, and usually no `ansible_port`.

Check that Ansible reads it the way you meant:

```console
$ ansible-inventory --graph
@all:
  |--@ungrouped:
  |--@web:
  |  |--web1
  |  |--web2
  |--@db:
  |  |--db1
```

## Say hello

```console
$ ansible all -m ansible.builtin.ping
web1 | SUCCESS => {
    "ansible_facts": {
        "discovered_interpreter_python": "/usr/bin/python3.12"
    },
    "changed": false,
    "ping": "pong"
}
...
```

This isn't a network ping. It logs in over SSH, runs a small Python program and reports back, so `pong` tells you that SSH, your key and Python all work.

## Ad-hoc commands

What you just ran is an **ad-hoc command**: one module, run once, without a playbook.

```text
ansible  all  -m ansible.builtin.ping
         │     └─ which module to run
         └─ which servers to run it on
```

If you leave out `-m`, you get the `command` module, which runs a program:

```console
$ ansible all -a "uptime"
db1 | CHANGED | rc=0 >>
 23:20:04 up 6 min,  0 user,  load average: 0.04, 0.05, 0.00
web1 | CHANGED | rc=0 >>
 23:20:04 up 6 min,  0 user,  load average: 0.04, 0.05, 0.00
...
```

The servers may answer in any order, because Ansible works on several at once.

You can choose servers in different ways:

| Pattern | Matches |
|---|---|
| `all` | Every server |
| `web` | Everything in the `web` group |
| `web1` | One server |
| `web:db` | Servers in either group |
| `'all:!db'` | Everything except the `db` group (the quotes stop your shell from interpreting `!`) |

## Becoming root

Ansible logs in as the ordinary user `ansible`. To do something that needs root, add `-b` (short for `--become`), which uses `sudo`:

```console
$ ansible web1 -a "whoami"
web1 | CHANGED | rc=0 >>
ansible

$ ansible web1 -b -a "whoami"
web1 | CHANGED | rc=0 >>
root
```

## Facts

Ansible can collect details about a server, called **facts**:

```console
ansible web1 -m ansible.builtin.setup
```

That prints a lot. Filter it to what you need:

```console
ansible all -m ansible.builtin.setup -a "filter=ansible_distribution*"
```

You'll use facts in [chapter 3](03-variables-templates.md).

!!! note "When to use ad-hoc commands"
    They're good for questions ("which servers have less than 1 GB free?") and one-off jobs. If you'd want to do something again, or to know later that you did it, put it in a playbook.

## Exercise 1

1. Show the free disk space (`df -h /`) on the web servers only.
2. Use the `ansible.builtin.file` module to create the folder `/opt/tutorial` on `db1`. It needs `path=/opt/tutorial state=directory`, and it needs root.
3. Run the same command again. What changed in the output, and why?

??? success "Solution"
    ```console
    ansible web -a "df -h /"
    ansible db1 -b -m ansible.builtin.file -a "path=/opt/tutorial state=directory"
    ```

    The first time, `db1` reports `CHANGED`. The second time it reports `SUCCESS` with `"changed": false`, because the folder already exists and there's nothing to do. That's idempotence.

    Compare that with `ansible db1 -b -a "mkdir /opt/tutorial"`, which fails the second time. The `command` module can't tell what your command does, so it can't tell whether it still needs doing.

Next: writing this down so that you can run it again, in [your first playbook](02-playbooks.md).
