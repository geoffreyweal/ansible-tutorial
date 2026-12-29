# 6. Keeping secrets with Vault

Your Redis database accepts anyone who can connect to it. It needs a password, but you can't put a password in a file that's going to GitHub.

**Ansible Vault** encrypts files so that they're safe to commit. Ansible decrypts them in memory when it needs them.

!!! danger "Deleting a secret from Git doesn't remove it"
    If you commit a password in plain text, it stays in the history even after you delete it. Treat it as leaked and change it.

## Encrypt a file

The `db` group is about to need two variable files, so give it a folder instead of a single file. Ansible loads everything inside:

```console
mkdir -p group_vars/db
ansible-vault create group_vars/db/vault.yml
```

You'll be asked to choose a vault password. Use `practice-only` if you'd like your files to match the checkpoint. Your editor then opens, and you can type:

```yaml
---
vault_db_password: kereru-perches-quietly
```

!!! tip "If it opens in an editor you don't know"
    Vault uses `$EDITOR`, or `vi` if that isn't set. To use nano, run `export EDITOR=nano` first. To get out of `vi` without saving, press ++esc++, type `:q!` and press ++enter++.

Save, close, and look at what's on disk:

```console
$ head -3 group_vars/db/vault.yml
$ANSIBLE_VAULT;1.1;AES256
34646238323636343065643535336233636534646566636562623863613365626536346631393331
...
```

That's safe to commit. Use `ansible-vault view` to read it and `ansible-vault edit` to change it.

## Point to the secret by name

Now an ordinary, unencrypted file beside it:

```yaml title="group_vars/db/vars.yml"
---
db_password: "{{ vault_db_password }}"
```

This extra step looks unnecessary, but it's a widely used convention. If you search the project for `db_password`, you'll find where it's defined and that its value is in the vault. If it were only in the encrypted file, a search would find nothing.

## Use it in the role

Redis needs a settings file, and a restart when that changes:

```console
mkdir -p roles/db/templates roles/db/handlers roles/db/defaults
```

```yaml title="roles/db/defaults/main.yml"
---
db_port: 6379
```

```jinja title="roles/db/templates/tutorial.conf.j2"
# {{ ansible_managed }}
port {{ db_port }}
requirepass {{ db_password }}
```

```yaml title="roles/db/handlers/main.yml"
---
- name: Restart Redis
  ansible.builtin.service:
    name: redis-server
    state: restarted
```

```yaml title="roles/db/tasks/main.yml"
---
- name: Install Redis
  ansible.builtin.apt:
    name: redis-server
    state: present

- name: Write the Redis settings
  ansible.builtin.template:
    src: tutorial.conf.j2
    dest: /etc/redis/tutorial.conf
    owner: redis
    group: redis
    mode: "0640"
  no_log: true
  notify: Restart Redis

- name: Load the settings from the main Redis configuration
  ansible.builtin.lineinfile:
    path: /etc/redis/redis.conf
    line: include /etc/redis/tutorial.conf
  notify: Restart Redis

- name: Make sure Redis is running
  ansible.builtin.service:
    name: redis-server
    state: started
    enabled: true
```

There are three new things here:

- **`mode: "0640"`** and `owner: redis` stop other users on the server from reading the password. Vault protects your *repository*. On the server, the file is in plain text.
- **`no_log: true`** keeps the task's details out of the output, so that `--diff` can't print the password.
- **`lineinfile`** makes sure one line is in a file and leaves the rest alone. Redis's own configuration is long, so it's simpler to add one `include` line than to manage the whole file.

## Run it

```console
$ ansible-playbook site.yml
...
[ERROR]: Attempting to decrypt but no vault secrets found.
```

Ansible needs the vault password. Ask it to prompt you:

```console
ansible-playbook site.yml --ask-vault-pass
```

## Check that it really worked

A successful run means that every task finished. It doesn't prove that the database is protected, so test it. First without the password:

```console
$ ansible db -b -a "redis-cli ping" --ask-vault-pass
db1 | CHANGED | rc=0 >>
NOAUTH Authentication required.
```

Redis now refuses. Then with it:

```console
$ ansible db -b -a "redis-cli --no-auth-warning -a {{ db_password }} ping" --ask-vault-pass
db1 | CHANGED | rc=0 >>
PONG
```

You need the vault password even for the first command, because Ansible loads all of the `db` group's variables, including the encrypted ones.

!!! note "If you see `$REDACTED$` in the output"
    Recent versions of Ansible hide vault secrets when they turn up in output. It also means that a very short or common password can blank out unrelated text, which is one more reason to choose a good one.

## Stop typing the password

You can keep the vault password in a file **outside** the repository:

```console
echo 'practice-only' > ~/.ansible-tutorial-vault
chmod 600 ~/.ansible-tutorial-vault
```

Then add this line to the `[defaults]` section of `ansible.cfg`:

```ini
vault_password_file = ~/.ansible-tutorial-vault
```

!!! warning "This file is the key to everything"
    Never commit it. For real work, a password manager is better: `vault_password_file` can also be a script that fetches the password from one and prints it.

## Exercise 6

Change the database password to something else and apply it. Then prove that the old one no longer works.

??? success "Solution"
    ```console
    ansible-vault edit group_vars/db/vault.yml
    ansible-playbook site.yml --tags db
    ansible db -b -a "redis-cli --no-auth-warning -a kereru-perches-quietly ping"
    ```

    Add `--ask-vault-pass` to the last two if you haven't set up a password file. The final command should report `WRONGPASS` or `NOAUTH`.

    The settings file changed, so it notified the `Restart Redis` handler, and Redis picked up the new password.

Next: what to do when things go wrong, in [debugging](07-debugging.md).
