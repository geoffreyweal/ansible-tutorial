# 7. Debugging playbooks

Ansible's error messages are better than they look. This chapter shows the ones you'll meet most often, and what to do when there's no error at all.

## How to read an error

Here's a typical one:

```console
TASK [Write the status page] ***************************************************
[ERROR]: Task failed: Finalization of task args for 'ansible.builtin.copy' failed.
...
Error while resolving value for 'content': 'os_name' is undefined
Origin: /home/you/ansible-tutorial/workspace/broken.yml:15:18

13     - name: Write the status page
14       ansible.builtin.copy:
15         content: "{{ inventory_hostname }} is up, running {{ os_name }}\n"
                    ^ column 18
```

Read it in this order:

1. **The task name** tells you how far it got.
2. **The last "caused by" message** is the most specific: `'os_name' is undefined`.
3. **`Origin`** gives the file, line and column.

## Errors you'll meet

### Ansible can't log in

```console
web1 | UNREACHABLE! => {
    "msg": "Task failed: Failed to connect to the host via ssh: ssh: connect to host 127.0.0.1 port 2299: Connection refused",
    "unreachable": true
}
```

`UNREACHABLE` always means a connection problem, never a problem with your tasks. The text after `ssh:` says which kind:

| Message | Check |
|---|---|
| `Connection refused` | Is the server running? Is `ansible_port` right? |
| `Permission denied (publickey)` | Is `ansible_user` right? Is it the right key? |
| `Could not resolve hostname` | Is `ansible_host` missing or misspelt? |
| `UNPROTECTED PRIVATE KEY FILE` | Run `chmod 600` on the key |

### You forgot to become root

```console
"msg": "... E: Could not open lock file /var/lib/dpkg/lock-frontend - open (13: Permission denied)\nE: Unable to acquire the dpkg frontend lock (/var/lib/dpkg/lock-frontend), are you root?"
```

`Permission denied` inside a *task* usually means that `become: true` is missing.

### The YAML is wrong

```console
[ERROR]: YAML parsing failed: While parsing a block collection did not find expected '-' indicator.
Origin: /home/you/ansible-tutorial/workspace/site.yml:6:6

4     - name: One
5       ansible.builtin.ping:
6      - name: Two
       ^ column 6
```

Line 6 is indented one space too far. The mistake is on the line shown, or just above it.

### Missing quotes

```console
[ERROR]: YAML parsing failed: This may be an issue with missing quotes around a template block.
...
8         msg: {{ greeting }}
               ^ column 14
```

Write `"{{ greeting }}"`.

### A module name is misspelt

```console
[ERROR]: couldn't resolve module/action 'ansible.builtin.coppy'. This often indicates a misspelling, missing collection, or incorrect module path.
```

If the spelling is right, you probably need to install the collection it comes from.

## When there's no error, but it's still wrong

### Nothing happened

```console
[WARNING]: Could not match supplied host pattern, ignoring: webservers

PLAY [Put a status page on the web servers] ************************************
skipping: no hosts matched
```

This is only a *warning*, and Ansible still counts the run as a success. The group in `hosts:` doesn't exist in your inventory. Compare it with `ansible-inventory --graph`.

### A variable has the wrong value

Print it from inside the playbook, just before it's used:

```yaml
- name: What is web_root here?
  ansible.builtin.debug:
    var: web_root
```

Or ask from the command line:

```console
ansible web2 -m ansible.builtin.debug -a "var=web_colour"
```

### My `ansible.cfg` is being ignored

`ansible --version` shows which `config file` is in use. If it says `None`, either you're in the wrong folder or the folder is **world-writable** (`chmod 777`). Ansible refuses to read settings from a folder that anybody could change. Fix it with `chmod 755 .`.

## Find problems before you run

Each of these catches things the one before it doesn't:

| Command | What it catches |
|---|---|
| `ansible-playbook site.yml --syntax-check` | YAML mistakes, misspelt modules |
| `ansible-lint` | Risky or outdated habits, bad module options |
| `ansible-playbook site.yml --check --diff` | What would change on the real servers |

`ansible-lint` is especially good at mistakes that don't cause an error:

```console
$ ansible-lint broken.yml
risky-octal: `mode: 755` should have a string value with leading zero `mode: "01363"` or use symbolic mode.
broken.yml:6 Task/Handler: Create the status folder
```

Without quotes, `755` is an ordinary number, and as a file mode it means `1363`. Ansible would have applied those permissions without complaint. The mode you wanted is `"0755"`.

## Zoom in on one task

| Option | What it does |
|---|---|
| `-v`, `-vv`, `-vvv` | Shows more detail. `-v` shows each result, and `-vvv` includes the SSH commands |
| `--limit web1` | Works on one server, which makes the output easier to read |
| `--list-tasks` | Lists the tasks without running them |
| `--start-at-task "web : Install nginx"` | Skips everything before this task |
| `--step` | Asks before each task |

!!! tip "The same golden rule as any debugging"
    Don't guess: observe. Log in to the server and look at the file, the service or the log. `docker compose exec web1 bash` in the `lab` folder gives you a root shell, even when SSH is broken.

## Exercise 7

Make each of these happen on purpose, and read the message carefully. Undo each one before you try the next.

1. Change the port of `web1` in the inventory to `2299`, and run the playbook. What happens to `web2`?
2. Remove `become: true` from the web play.
3. Rename `group_vars/web.yml` to `group_vars/webs.yml`. Is there an error?

??? success "Solution"
    1. `web1` is `UNREACHABLE`, but Ansible carries on with `web2` and `db1`. One broken server doesn't stop the others.
    2. The first task that has to change something, or read something private, fails with a permissions error. If everything is already in place, several tasks may still pass, because checking doesn't always need root.
    3. There's **no error**. The file no longer matches a group, so Ansible never loads it, and the role's defaults are used instead. The page title becomes "My site". Defaults are useful, but they can hide a mistake like this, which is a good reason to run with `--check --diff` first.

You've finished the main tutorial. Test yourself with the [exercises](exercises.md).
