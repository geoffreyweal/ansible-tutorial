# 5. Roles

A **role** is a folder that holds everything needed for one job: its tasks, templates, handlers and default settings. Roles keep playbooks short, and let you use the same work in more than one project.

## What a role looks like

Ansible finds the parts of a role by their folder names. Every one is optional:

```text
roles/web/
├── defaults/main.yml    # settings people are expected to override
├── tasks/main.yml       # what to do
├── handlers/main.yml    # handlers for these tasks
└── templates/           # templates these tasks use
```

You're going to split `site.yml` into three roles: `common`, `web` and `db`. The servers are already set up, so you have an excellent test: **if you do this correctly, Ansible will have nothing to change.**

## Make the folders

```console
mkdir -p roles/common/tasks roles/common/defaults
mkdir -p roles/web/tasks roles/web/defaults roles/web/handlers
mkdir -p roles/db/tasks
mv templates roles/web/templates
```

## The common role

```yaml title="roles/common/tasks/main.yml"
---
- name: Stop early on an unsupported operating system
  ansible.builtin.assert:
    that: ansible_facts['os_family'] == 'Debian'
    fail_msg: This role only supports Debian and Ubuntu.
    quiet: true

- name: Install the common packages
  ansible.builtin.apt:
    name: "{{ common_packages }}"
    state: present
    update_cache: true
    cache_valid_time: 3600

- name: Create an account for each team member
  ansible.builtin.user:
    name: "{{ item.name }}"
    shell: "{{ item.shell }}"
    state: present
  loop: "{{ common_team }}"
  loop_control:
    label: "{{ item.name }}"
```

```yaml title="roles/common/defaults/main.yml"
---
common_packages:
  - curl
  - tree
common_team: []
```

There's no `hosts:`, `become:` or `tasks:` here. A role's task file is only a list of tasks. The playbook decides where they run.

!!! tip "Start each variable with the role's name"
    Variables are shared by the whole play, so two roles that both use `packages` would clash. That's why `team` has become `common_team`, and `site_title` will become `web_title`.

## The web role

```yaml title="roles/web/tasks/main.yml"
---
- name: Install nginx
  ansible.builtin.apt:
    name: nginx
    state: present

- name: Create the web root
  ansible.builtin.file:
    path: "{{ web_root }}"
    state: directory
    owner: root
    group: root
    mode: "0755"

- name: Write the home page
  ansible.builtin.template:
    src: index.html.j2
    dest: "{{ web_root }}/index.html"
    owner: root
    group: root
    mode: "0644"

- name: Write the nginx site configuration
  ansible.builtin.template:
    src: site.conf.j2
    dest: /etc/nginx/sites-available/default
    owner: root
    group: root
    mode: "0644"
  notify: Reload nginx

- name: Make sure nginx is running
  ansible.builtin.service:
    name: nginx
    state: started
    enabled: true

- name: Check that nginx accepts its configuration
  ansible.builtin.command: nginx -t
  changed_when: false
```

```yaml title="roles/web/handlers/main.yml"
---
- name: Reload nginx
  ansible.builtin.service:
    name: nginx
    state: reloaded
```

```yaml title="roles/web/defaults/main.yml"
---
web_title: My site
web_owner: nobody in particular
web_colour: steelblue
web_root: /var/www/tutorial
```

`src: index.html.j2` needs no path, because Ansible looks in the role's own `templates` folder.

The page template needs the new variable names. Change `site_title` to `web_title`, `site_colour` to `web_colour` and `site_owner` to `web_owner`:

```jinja title="roles/web/templates/index.html.j2"
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>{{ web_title }}</title>
</head>
<body style="font-family: sans-serif; border-top: 1rem solid {{ web_colour }}">
  <h1>{{ web_title }}: {{ inventory_hostname }}</h1>
  <p>Looked after by {{ web_owner }}.</p>
  <p>Running {{ ansible_facts['distribution'] }} {{ ansible_facts['distribution_version'] }}.</p>
  <h2>All web servers</h2>
  <ul>
{% for host in groups['web'] %}
    <li>{{ host }}{% if host == inventory_hostname %} (this one){% endif %}</li>
{% endfor %}
  </ul>
</body>
</html>
```

## The db role

```yaml title="roles/db/tasks/main.yml"
---
- name: Install Redis
  ansible.builtin.apt:
    name: redis-server
    state: present

- name: Make sure Redis is running
  ansible.builtin.service:
    name: redis-server
    state: started
    enabled: true
```

## Update the variables

The roles now have defaults, so your own files only need to say what's different:

```yaml title="group_vars/all.yml"
---
site_owner: Your Name

common_team:
  - name: aroha
    shell: /bin/bash
  - name: sam
    shell: /bin/sh
```

```yaml title="group_vars/web.yml"
---
web_title: Ansible tutorial
web_owner: "{{ site_owner }}"
```

```yaml title="host_vars/web2.yml"
---
web_colour: seagreen
```

`web_owner: "{{ site_owner }}"` connects a setting for your whole site to a setting of the role. The role itself doesn't need to know that `site_owner` exists, so you could use it in another project.

## The playbook

All that's left of `site.yml` is which roles go where:

```yaml title="site.yml"
---
- name: Configure every server
  hosts: all
  become: true
  tags: common
  roles:
    - common

- name: Configure the web servers
  hosts: web
  become: true
  tags: web
  roles:
    - web

- name: Configure the database server
  hosts: db
  become: true
  tags: db
  roles:
    - db
```

## The test

```console
$ ansible-playbook site.yml
...
TASK [web : Install nginx] *****************************************************
ok: [web1]
ok: [web2]
...
PLAY RECAP *********************************************************************
db1                        : ok=7    changed=0    unreachable=0    failed=0 ...
web1                       : ok=11   changed=0    unreachable=0    failed=0 ...
web2                       : ok=11   changed=0    unreachable=0    failed=0 ...
```

Task names now start with the name of their role. If you see `changed=0`, you've reorganised the whole project without affecting a single server.

If something did change, run it with `--diff` to see what. The usual cause is a setting that got lost in the move.

## Using other people's roles

[Ansible Galaxy](https://galaxy.ansible.com/) has thousands of shared roles and **collections**, which are bundles of modules and roles. The modules you've used so far are in the `ansible.builtin` collection, which comes with Ansible.

List what your project needs in a file, with versions, so that everyone gets the same thing:

```yaml title="requirements.yml"
---
collections:
  - name: ansible.posix
    version: ">=2.0.0"
```

```console
ansible-galaxy collection install -r requirements.yml
```

!!! warning "Read a role before you run it"
    It will run as root on your servers. Look at its tasks first, as you would with any script from the internet.

## Exercise 5

Write a role called `motd` that puts a welcome message in `/etc/motd` on every server. The message should include the server's name and its operating system, and there should be a variable called `motd_contact` with a sensible default.

??? success "Solution"
    ```yaml title="roles/motd/defaults/main.yml"
    ---
    motd_contact: the system administrator
    ```

    ```jinja title="roles/motd/templates/motd.j2"
    Welcome to {{ inventory_hostname }} ({{ ansible_facts['distribution'] }} {{ ansible_facts['distribution_version'] }}).
    Problems? Contact {{ motd_contact }}.
    ```

    ```yaml title="roles/motd/tasks/main.yml"
    ---
    - name: Write the welcome message
      ansible.builtin.template:
        src: motd.j2
        dest: /etc/motd
        owner: root
        group: root
        mode: "0644"
    ```

    Then add `- motd` under `- common` in the first play of `site.yml`, and check the result:

    ```console
    ansible-playbook site.yml --tags common
    ansible all -a "cat /etc/motd"
    ```

Next: the database has no password yet. Store one safely with [Vault](06-vault.md).
