# 3. Variables and templates

Both web servers currently serve an identical page. In this chapter each one gets its own page and its own nginx configuration, from a single playbook.

## Put variables next to the inventory

Ansible automatically loads variables from two folders beside your inventory:

```text
workspace/
├── group_vars/
│   ├── all.yml      # applies to every server
│   └── web.yml      # applies to the web group
└── host_vars/
    └── web2.yml     # applies to web2 only
```

The file names have to match your group and server names. Create all three:

```yaml title="group_vars/all.yml"
---
site_owner: Your Name
```

```yaml title="group_vars/web.yml"
---
site_title: Ansible tutorial
site_colour: steelblue
web_root: /var/www/tutorial
```

```yaml title="host_vars/web2.yml"
---
site_colour: seagreen
```

`site_colour` is set twice. For `web2`, the more specific value wins, so it's `seagreen`. You can check without running a playbook:

```console
$ ansible web -m ansible.builtin.debug -a "var=site_colour"
web1 | SUCCESS => {
    "site_colour": "steelblue"
}
web2 | SUCCESS => {
    "site_colour": "seagreen"
}
```

### Which value wins?

The full list of rules is long, but this covers most of what you'll meet. Lower rows beat higher ones:

| Where it's set | Typical use |
|---|---|
| Role defaults ([chapter 5](05-roles.md)) | Sensible fallbacks |
| `group_vars/all.yml` | Site-wide settings |
| `group_vars/<group>.yml` | Settings for one kind of server |
| `host_vars/<server>.yml` | Exceptions for one server |
| `vars:` in a play | Settings for this play only |
| `-e name=value` on the command line | One-off overrides; always wins |

!!! tip "Set each variable in as few places as you can"
    When you're wondering where a value came from, `ansible-inventory --host web2` prints the inventory variables a server ends up with.

## Write a template

A **template** is a file with gaps for Ansible to fill in. It uses a language called Jinja, which has two main pieces:

- `{{ something }}` inserts a value.
- `{% something %}` is logic, such as a loop or a condition.

Create a `templates` folder with two files. The first is the web page:

```jinja title="templates/index.html.j2"
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>{{ site_title }}</title>
</head>
<body style="font-family: sans-serif; border-top: 1rem solid {{ site_colour }}">
  <h1>{{ site_title }}: {{ inventory_hostname }}</h1>
  <p>Looked after by {{ site_owner }}.</p>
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

It uses three kinds of variable:

- **yours**, such as `site_title`
- **facts** about the server, such as `ansible_facts['distribution']`, which the "Gathering Facts" step collects
- **built-in variables**, such as `inventory_hostname` (this server's name) and `groups` (every group and its servers)

The second is the nginx configuration:

```jinja title="templates/site.conf.j2"
# {{ ansible_managed }}
server {
    listen 80 default_server;
    server_name {{ inventory_hostname }};
    root {{ web_root }};
    index index.html;
}
```

`{{ ansible_managed }}` becomes the text "Ansible managed", which warns people not to edit the file on the server by hand.

## Use the templates

Change the first play in `site.yml` to this, and leave your database play as it is:

```yaml title="site.yml (first play)"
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

    - name: Make sure nginx is running
      ansible.builtin.service:
        name: nginx
        state: started
        enabled: true
```

The `template` module works like `copy`, but fills in the gaps on the way. You can delete the old `files` folder.

!!! warning "Quote values that start with `{{`"
    `path: {{ web_root }}` is an error, because YAML thinks `{` starts a dictionary. Write `path: "{{ web_root }}"`.

Preview it, then run it:

```console
ansible-playbook site.yml --check --diff
ansible-playbook site.yml
```

## Something isn't right

The run succeeds. Now look at <http://127.0.0.1:8081>. You still see the old page!

Check the server and you'll find the new files are there:

```console
ansible web1 -a "cat /etc/nginx/sites-available/default"
```

The configuration changed, but nginx only reads it when it starts or is told to reload. Ansible did exactly what you asked, and you never asked for a reload. Do it by hand for now:

```console
ansible web -b -m ansible.builtin.service -a "name=nginx state=reloaded"
```

Refresh the pages. Each has its own name and colour. The [next chapter](04-handlers-loops-conditions.md) makes the playbook do this for you.

## Filters

A **filter** changes a value on its way into a template. You write it after a `|`:

| Example | Result |
|---|---|
| `{{ site_title | upper }}` | `ANSIBLE TUTORIAL` |
| `{{ groups['web'] | length }}` | `2` |
| `{{ groups['web'] | join(', ') }}` | `web1, web2` |
| `{{ nickname | default('none') }}` | `none`, if `nickname` isn't set |

Try them quickly with an ad-hoc command:

```console
ansible web1 -m ansible.builtin.debug -a "msg={{ site_title | upper }}"
```

## Exercise 3

1. Set `site_owner` to your own name.
2. Show the server's memory on the page, using `ansible_facts['memtotal_mb']`.
3. Use `-e` to publish the page with a different title, without editing any files. Then run the playbook normally. What happens to the title?

??? success "Solution"
    1. Change `site_owner` in `group_vars/all.yml`.
    2. Add this to `templates/index.html.j2`:

        ```html
        <p>This server has {{ ansible_facts['memtotal_mb'] }} MB of memory.</p>
        ```

    3. Run:

        ```console
        ansible-playbook site.yml -e "site_title='Under construction'"
        ansible-playbook site.yml
        ```

        The second run changes the title back, because the files say it should be "Ansible tutorial". That's worth remembering: anything you change outside the files gets undone the next time somebody runs the playbook.

    You don't need to reload nginx for these. It reads page content from disk each time, and only its *configuration* needs a reload.

Next: [handlers, loops and conditions](04-handlers-loops-conditions.md).
