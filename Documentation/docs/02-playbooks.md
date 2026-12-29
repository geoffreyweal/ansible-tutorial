# 2. Your first playbook

A **playbook** is a YAML file describing the state you want your servers to be in. You'll write one that sets up a working web server.

??? note "New to YAML? The four things you need"
    - `key: value` is a pair. The space after the colon is required.
    - Lines starting with `- ` are items in a list.
    - Indentation shows what belongs to what. Use two spaces, never tabs.
    - Quote a value if it starts with `{` or contains `: `, or if it's a number that should be treated as text, such as `"0644"`.

## Write it

First, a page to serve. Create a folder called `files` with this in it:

```html title="files/index.html"
<h1>Hello from Ansible</h1>
```

Then the playbook:

```yaml title="site.yml"
---
- name: Configure the web servers
  hosts: web
  become: true

  tasks:
    - name: Install nginx
      ansible.builtin.apt:
        name: nginx
        state: present
        update_cache: true
        cache_valid_time: 3600

    - name: Copy the home page
      ansible.builtin.copy:
        src: index.html
        dest: /var/www/html/index.html
        owner: root
        group: root
        mode: "0644"

    - name: Make sure nginx is running
      ansible.builtin.service:
        name: nginx
        state: started
        enabled: true
```

## Read it

The file holds one **play**, which connects a group of servers to a list of **tasks**. Each task calls one module.

| Part | Meaning |
|---|---|
| `hosts: web` | Run on the servers in the `web` group |
| `become: true` | Use `sudo`, like `-b` in chapter 1 |
| `name:` | A description, printed as each task runs |
| `ansible.builtin.apt:` | The module, with its options indented below it |
| `state: present` | The result you want, not an action to perform |

Notice that no task says "install" or "start" as a command. They say the package should be *present* and the service should be *started*.

`update_cache` runs `apt update` first, and `cache_valid_time: 3600` skips that if it was done in the last hour.

!!! tip "Look modules up from the terminal"
    `ansible-doc ansible.builtin.copy` shows every option, with examples at the end. Nobody remembers them all.

## Run it

The first run can take a minute or two, because each server has to download its packages. Ansible prints nothing while it waits, so give it time.

```console
$ ansible-playbook site.yml

PLAY [Configure the web servers] ***********************************************

TASK [Gathering Facts] *********************************************************
ok: [web2]
ok: [web1]

TASK [Install nginx] ***********************************************************
changed: [web2]
changed: [web1]

TASK [Copy the home page] ******************************************************
changed: [web1]
changed: [web2]

TASK [Make sure nginx is running] **********************************************
changed: [web1]
changed: [web2]

PLAY RECAP *********************************************************************
web1                       : ok=4    changed=3    unreachable=0    failed=0 ...
web2                       : ok=4    changed=3    unreachable=0    failed=0 ...
```

Open <http://127.0.0.1:8081> and <http://127.0.0.1:8082>. You've configured two web servers.

## Run it again

This is the important part. Run exactly the same command:

```console
PLAY RECAP *********************************************************************
web1                       : ok=4    changed=0    unreachable=0    failed=0 ...
web2                       : ok=4    changed=0    unreachable=0    failed=0 ...
```

`changed=0`: Ansible checked everything and found nothing to do. A playbook that reports `changed=0` on its second run is behaving properly. If a task says `changed` every time, treat it as a bug.

The recap is the first thing to read after any run:

| Count | Meaning |
|---|---|
| `ok` | Tasks that succeeded, including the ones that changed something |
| `changed` | Tasks that had to change something |
| `unreachable` | Ansible couldn't log in |
| `failed` | A task went wrong, and Ansible stopped working on that server |
| `skipped` | A condition said the task wasn't needed |

## Look before you leap

Edit `files/index.html` so that it says something else. Before applying it, ask what *would* happen:

```console
$ ansible-playbook site.yml --check --diff
...
TASK [Copy the home page] ******************************************************
--- before: /var/www/html/index.html
+++ after: .../files/index.html
@@ -1 +1 @@
-<h1>Hello from Ansible</h1>
+<h1>Hello again from Ansible</h1>

changed: [web1]
```

`--check` makes no changes, and `--diff` shows what's different inside files. Make a habit of running both before you touch anything important, then run without `--check` to apply the change.

!!! note "`--check` can't foresee everything"
    It doesn't make changes, so a task that depends on an earlier one may fail in check mode. On a brand-new lab server it stops at the very first task, because `apt` needs a helper package called `python3-apt` that a normal run would have installed.

To try a change on one server first, use `--limit`:

```console
ansible-playbook site.yml --limit web1
```

## Prefer modules to commands

You could write this instead:

```yaml
- name: Install nginx
  ansible.builtin.command: apt-get install -y nginx
```

It works, but it reports `changed` every time, `--check` can't predict it, and it fails differently on each operating system. Look for a module first, and use `command` only when there isn't one.

## Exercise 2

A playbook can contain several plays. Add a second one to `site.yml` that runs on the `db` group, installs the package `redis-server`, and makes sure the service `redis-server` is running and enabled. Redis is a small database.

Then check that it's working: `redis-cli ping` on `db1` should answer `PONG`.

??? success "Solution"
    Add this to the end of `site.yml`. The `- name:` starts in the first column, level with the first play:

    ```yaml title="site.yml (add to the end)"
    - name: Configure the database server
      hosts: db
      become: true

      tasks:
        - name: Install Redis
          ansible.builtin.apt:
            name: redis-server
            state: present
            update_cache: true
            cache_valid_time: 3600

        - name: Make sure Redis is running
          ansible.builtin.service:
            name: redis-server
            state: started
            enabled: true
    ```

    ```console
    $ ansible-playbook site.yml
    $ ansible db -a "redis-cli ping"
    db1 | CHANGED | rc=0 >>
    PONG
    ```

Next: making one playbook suit different servers, with [variables and templates](03-variables-templates.md).
