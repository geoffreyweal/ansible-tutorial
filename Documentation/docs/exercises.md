# Exercises

Three larger problems that use everything you've learned. Start from your finished chapter 6 project. If you don't have one, copy the checkpoint into an empty `workspace` folder:

```console
cp -R ../checkpoints/06-vault/. .
ansible-playbook site.yml --ask-vault-pass
```

The checkpoint's vault password is `practice-only`.

## 1. Repair a broken playbook

This playbook has **five** mistakes. Save it in your workspace and fix them one at a time, running it after each fix. Four of them announce themselves. The last one doesn't.

```yaml title="broken.yml"
---
- name: Put a status page on the web servers
  hosts: webservers

  tasks:
    - name: Create the status folder
      ansible.builtin.file:
        path: /var/www/tutorial/status
        state: present
        mode: 755

    - name: Write the status page
      ansible.builtin.copy:
        content: "{{ inventory_hostname }} is up, running {{ os_name }}\n"
        dest: /var/www/tutorial/status/index.html
        mode: "0644"
```

??? tip "Hint for the last one"
    Run `ansible-lint broken.yml`, or look at the folder's permissions on the server with `ansible web1 -b -a "stat -c %a /var/www/tutorial/status"`.

??? success "Solution"
    In the order you'll find them:

    1. **`hosts: webservers`**: there's no such group, so nothing runs. It should be `web`.
    2. **`state: present`**: the `file` module doesn't have that state. For a folder, it's `directory`.
    3. **No `become: true`**: the `ansible` user can't write to `/var/www`.
    4. **`os_name` is undefined**: use `ansible_facts['distribution']`.
    5. **`mode: 755`**: without quotes this sets the mode to `1363`. Use `"0755"`.

    ```yaml title="fixed.yml"
    ---
    - name: Put a status page on the web servers
      hosts: web
      become: true

      tasks:
        - name: Create the status folder
          ansible.builtin.file:
            path: /var/www/tutorial/status
            state: directory
            mode: "0755"

        - name: Write the status page
          ansible.builtin.copy:
            content: "{{ inventory_hostname }} is up, running {{ ansible_facts['distribution'] }}\n"
            dest: /var/www/tutorial/status/index.html
            mode: "0644"
    ```

## 2. Add a load balancer

A fourth server, `lb1`, has been running all this time. Turn it into a load balancer that shares requests between `web1` and `web2`.

- Its SSH port is `2224`, and its web page is <http://127.0.0.1:8080>.
- Add it to the inventory in a new group called `lb`, and write a role called `loadbalancer`.
- The lab servers can reach each other by name, so nginx can use `http://web1:80`.
- **Don't type the names of the web servers in your template.** If somebody adds `web3` to the inventory, the load balancer should pick it up by itself.

You'll know it works when you refresh the page and it alternates between the two servers.

??? tip "Hint: the nginx part"
    With the server names written out, the configuration would look like this:

    ```nginx
    upstream web_servers {
        zone web_servers 64k;
        server web1:80;
        server web2:80;
    }

    server {
        listen 80 default_server;

        location / {
            proxy_pass http://web_servers;
        }
    }
    ```

    nginx runs several worker processes. The `zone` line makes them share one list of whose turn it is. Without it each worker keeps its own, and you may get `web1` every time.

??? success "Solution"
    Add the group to `inventory.yml`, level with `web` and `db`:

    ```yaml title="inventory.yml (add to children)"
        lb:
          hosts:
            lb1:
              ansible_port: 2224
    ```

    The template loops over the `web` group:

    ```jinja title="roles/loadbalancer/templates/loadbalancer.conf.j2"
    # {{ ansible_managed }}
    upstream web_servers {
        zone web_servers 64k;
    {% for host in groups['web'] %}
        server {{ host }}:80;
    {% endfor %}
    }

    server {
        listen 80 default_server;

        location / {
            proxy_pass http://web_servers;
        }
    }
    ```

    ```yaml title="roles/loadbalancer/tasks/main.yml"
    ---
    - name: Install nginx
      ansible.builtin.apt:
        name: nginx
        state: present

    - name: Write the load balancer configuration
      ansible.builtin.template:
        src: loadbalancer.conf.j2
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
    ```

    ```yaml title="roles/loadbalancer/handlers/main.yml"
    ---
    - name: Reload nginx
      ansible.builtin.service:
        name: nginx
        state: reloaded
    ```

    And a new play goes at the end of `site.yml`:

    ```yaml title="site.yml (add to the end)"
    - name: Configure the load balancer
      hosts: lb
      become: true
      tags: lb
      roles:
        - loadbalancer
    ```

    Run the playbook, then:

    ```console
    $ for i in 1 2 3 4; do curl -s http://127.0.0.1:8080 | grep h1; done
      <h1>Ansible tutorial: web1</h1>
      <h1>Ansible tutorial: web2</h1>
      <h1>Ansible tutorial: web1</h1>
      <h1>Ansible tutorial: web2</h1>
    ```

    The load balancer comes last because nginx won't start if it can't look up the names of its web servers.

## 3. Release without downtime

By default, Ansible runs each task on every server at once. If a release is broken, it breaks everywhere at the same moment.

Write a separate playbook, `rolling-update.yml`, that:

- updates the web servers **one at a time** (look up `serial`)
- writes the value of a variable called `release` to `version.txt` in the web root
- waits until that server is really serving the new version before moving on (look up the `uri` module, and `until`, `retries` and `delay`)
- stops if a server doesn't pass, leaving the others alone

Then prove the last point: make the check fail, and see which servers were changed.

??? success "Solution"
    ```yaml title="rolling-update.yml"
    ---
    - name: Release a new version, one web server at a time
      hosts: web
      become: true
      serial: 1
      max_fail_percentage: 0

      vars:
        release: "1.0"
        health_url: http://localhost/version.txt

      tasks:
        - name: Install the new version
          ansible.builtin.copy:
            content: "{{ release }}\n"
            dest: "{{ web_root | default('/var/www/tutorial') }}/version.txt"
            owner: root
            group: root
            mode: "0644"

        - name: Wait until this server is serving the new version
          ansible.builtin.uri:
            url: "{{ health_url }}"
            return_content: true
          register: health
          until: health.status == 200 and release in health.content
          retries: 3
          delay: 2
    ```

    A good release:

    ```console
    $ ansible-playbook rolling-update.yml -e release=1.1
    $ curl http://127.0.0.1:8081/version.txt http://127.0.0.1:8082/version.txt
    1.1
    1.1
    ```

    Now simulate a bad one, by checking a page that doesn't exist:

    ```console
    $ ansible-playbook rolling-update.yml -e release=1.2 -e health_url=http://localhost/missing.txt
    ...
    fatal: [web1]: FAILED! => {"attempts": 3, ... "msg": "Status code was 404 and not [200]: HTTP Error 404: Not Found" ...}

    NO MORE HOSTS LEFT *************************************************************

    $ curl http://127.0.0.1:8081/version.txt http://127.0.0.1:8082/version.txt
    1.2
    1.1
    ```

    `web1` has the bad release and `web2` was never touched, so you still have a working server.

## Clean up

When you've finished with the lab, run this in the `lab` folder:

```console
docker compose down --rmi local
```

That removes the servers and the image they were built from. Your files aren't affected.

Then see [where to go next](next-steps.md).
