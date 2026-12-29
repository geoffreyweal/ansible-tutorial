# 4. Handlers, loops and conditions

At the end of the last chapter you had to reload nginx by hand. In this chapter the playbook takes care of that, and learns to repeat tasks and skip them.

## Handlers: do it only if something changed

You could add a task that reloads nginx on every run, but then you'd be reloading it for no reason most of the time. A **handler** is a task that runs only when another task *notifies* it.

Two additions to the web play are enough. The configuration task gets a `notify`:

```yaml title="site.yml (part of the web play)"
    - name: Write the nginx site configuration
      ansible.builtin.template:
        src: site.conf.j2
        dest: /etc/nginx/sites-available/default
        owner: root
        group: root
        mode: "0644"
      notify: Reload nginx
```

And the play gets a `handlers` section, level with `tasks`:

```yaml title="site.yml (end of the web play)"
  handlers:
    - name: Reload nginx
      ansible.builtin.service:
        name: nginx
        state: reloaded
```

The text after `notify` has to match the handler's name exactly.

Three rules explain nearly everything handlers do:

1. A handler runs only if a task that notifies it reports `changed`.
2. It runs **at the end of the play**, not straight away.
3. It runs **once**, however many tasks notified it.

!!! warning "A failure can swallow a handler"
    If a later task fails, the play stops on that server before the handler runs. On the next run the configuration is already in place, so nothing reports `changed` and the handler isn't notified. If you've just recovered from a failed run, add `--force-handlers` or reload the service yourself.

## Loops: do it for several things

Add these lists to `group_vars/all.yml`:

```yaml title="group_vars/all.yml"
---
site_owner: Your Name

common_packages:
  - curl
  - tree

team:
  - name: aroha
    shell: /bin/bash
  - name: sam
    shell: /bin/sh
```

Then add a new play at the **top** of `site.yml`, just under the `---`. It applies to every server:

```yaml title="site.yml (first play)"
- name: Configure every server
  hosts: all
  become: true
  tags: common

  tasks:
    - name: Stop early on an unsupported operating system
      ansible.builtin.assert:
        that: ansible_facts['os_family'] == 'Debian'
        fail_msg: This playbook only supports Debian and Ubuntu.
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
      loop: "{{ team }}"
      loop_control:
        label: "{{ item.name }}"
```

The last task runs once for each entry in `team`. Each time round, `item` is the current entry. `loop_control` keeps the output short by printing only the name:

```console
TASK [Create an account for each team member] **********************************
changed: [web1] => (item=aroha)
changed: [web1] => (item=sam)
...
```

The packages task doesn't need a loop, because `apt` accepts a whole list. That's faster too: one `apt` transaction instead of several.

Now that this play refreshes the package cache for every server, you can remove `update_cache` and `cache_valid_time` from the other two plays.

## Conditions: do it only when it applies

`when` skips a task unless something is true:

```yaml
- name: Install the common packages on Red Hat systems
  ansible.builtin.dnf:
    name: "{{ common_packages }}"
    state: present
  when: ansible_facts['os_family'] == 'RedHat'
```

Don't put `{{ }}` around a `when` expression. It's already treated as one.

The first play above uses a stricter relative of `when`. `assert` stops with a clear message if something isn't as expected, which is better than failing halfway through in a confusing way.

## Register: use the result of a task

`register` saves what a task returned, so that later tasks can use it. Add these two tasks to the end of the web play's `tasks`, before `handlers`:

```yaml title="site.yml (end of the web play's tasks)"
    - name: Check that nginx accepts its configuration
      ansible.builtin.command: nginx -t
      register: nginx_test
      changed_when: false

    - name: Show what nginx said
      ansible.builtin.debug:
        var: nginx_test.stderr_lines
      when: show_nginx_test | default(false) | bool
```

`nginx -t` tests a configuration without applying it. Two details matter here:

- **`changed_when: false`** tells Ansible that this command never changes anything. Without it, `command` always reports `changed`.
- **The position.** Handlers run at the end of the play, so this check happens *before* the reload. If the new configuration is broken, the play stops here and nginx keeps running with the old one.

The `debug` task is skipped unless you ask for it:

```console
$ ansible-playbook site.yml -e show_nginx_test=true
...
TASK [Show what nginx said] ****************************************************
ok: [web1] => {
    "nginx_test.stderr_lines": [
        "nginx: the configuration file /etc/nginx/nginx.conf syntax is ok",
        "nginx: configuration file /etc/nginx/nginx.conf test is successful"
    ]
}
```

## Tags: run only part of a playbook

The new play has `tags: common`. Give the other two plays `tags: web` and `tags: db`, on the line below `become: true`. Then you can run one part at a time:

```console
ansible-playbook site.yml --tags web
ansible-playbook site.yml --skip-tags db
```

## Put it together

Your `site.yml` now has three plays. Compare it with the [finished version](https://github.com/geoffreyweal/ansible-tutorial/blob/main/checkpoints/04-handlers-loops-conditions/site.yml), then run it twice:

```console
ansible-playbook site.yml
ansible-playbook site.yml
```

The second run should report `changed=0` for every server.

## Exercise 4

1. Add a comment to `templates/site.conf.j2` and run the playbook. Find the handler in the output. Run it again: is the handler still there?
2. Delete the semicolon after `index index.html` in the template and run the playbook. What happens? Are the web pages still up?
3. Put the semicolon back and run it once more.

??? success "Solution"
    1. The first run shows `RUNNING HANDLER [Reload nginx]` just before the recap. In the second, the template is unchanged, so the handler isn't notified and doesn't appear.
    2. "Check that nginx accepts its configuration" fails. The play stops before the handler, so nginx was never told to load the broken file, and the pages still work. Without that check, the first sign of trouble might have been a failed reload, or a server that didn't come back after its next restart.
    3. The template changes back, the check passes, and the handler reloads nginx.

Next: `site.yml` is getting long. Time to split it into [roles](05-roles.md).
