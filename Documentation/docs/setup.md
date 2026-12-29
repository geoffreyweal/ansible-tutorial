# Setup

You will install Ansible, then start four practice servers.

## Requirements

- **macOS or Linux**. On Windows, use [WSL](https://learn.microsoft.com/windows/wsl/install) and follow the Linux instructions inside it, because Ansible can't run directly on Windows.
- **[Docker Desktop](https://www.docker.com/products/docker-desktop/)**, or Docker Engine with the Compose plugin on Linux.
- **Git** and a text editor.
- Some familiarity with the command line and SSH.

## Install Ansible

=== "macOS"

    ```console
    brew install ansible ansible-lint
    ```

=== "Linux or WSL"

    ```console
    sudo apt install pipx
    pipx ensurepath
    pipx install --include-deps ansible
    pipx install ansible-lint
    ```

    Open a new terminal afterwards so that your `PATH` is updated.

Check that it works:

```console
$ ansible --version
ansible [core 2.22.1]
...
```

This tutorial was tested with ansible-core 2.22. The code should work on other recent versions, although the wording of messages may differ.

## Get the tutorial files

```console
git clone https://github.com/geoffreyweal/ansible-tutorial.git
cd ansible-tutorial
```

| Folder | What's in it |
|---|---|
| `lab/` | The practice servers |
| `checkpoints/` | The finished project for each chapter |
| `solutions/` | Answers to the larger exercises |
| `Documentation/` | The pages you're reading |

## Make an SSH key for the lab

Ansible logs in with an SSH key. Make one just for this lab, so that your real keys aren't involved:

```console
ssh-keygen -t ed25519 -N '' -C ansible-lab -f lab/keys/lab_key
```

Git ignores this key, so you can't commit it by accident.

!!! warning "Make the key before you start the lab"
    If you start the lab first, Docker creates a *folder* called `lab_key.pub` where the key should be, and the servers stop straight away. To fix it, run `docker compose down` in `lab/`, delete that folder with `rmdir lab_key.pub` in `lab/keys/`, make the key, and start again.

## Start the practice servers

Make sure Docker is running, then:

```console
cd lab
docker compose up -d --build
cd ..
```

The first time takes a minute or two while the image is built. Then check that all four are up:

```console
$ docker compose -f lab/compose.yaml ps --format 'table {{.Service}}\t{{.Status}}'
SERVICE   STATUS
db1       Up 12 seconds
lb1       Up 12 seconds
web1      Up 12 seconds
web2      Up 12 seconds
```

| Server | SSH port | Web page | Used for |
|---|---|---|---|
| `web1` | 2221 | <http://127.0.0.1:8081> | Web server |
| `web2` | 2222 | <http://127.0.0.1:8082> | Web server |
| `db1` | 2223 | | Database |
| `lb1` | 2224 | <http://127.0.0.1:8080> | Load balancer, in the exercises |

The web pages won't load yet. Setting them up is your job.

## Log in by hand, once

Ansible does nothing magical: it logs in over SSH, just as you would. Prove that works before adding Ansible:

```console
$ ssh -i lab/keys/lab_key -p 2221 -o UserKnownHostsFile=/dev/null ansible@127.0.0.1 hostname
web1
```

Answer `yes` if SSH asks whether to continue connecting.

!!! tip "Remember this command"
    When Ansible says a server is `UNREACHABLE`, try logging in with plain `ssh` first. If that fails too, the problem is with SSH and not with your playbook.

## Make a workspace

Do all your work in a folder called `workspace`, next to `lab`:

```console
mkdir workspace
cd workspace
```

**Run every command in the rest of this tutorial from inside `workspace`.** Git ignores this folder, so you can experiment freely. If you'd like to keep your work, run `git init` in it and make it a repository of its own.

## Stopping and starting again

Run these from the `lab` folder:

| To do this | Run |
|---|---|
| Stop for the day and keep your changes | `docker compose stop` |
| Carry on | `docker compose start` |
| Wipe the servers and start fresh | `docker compose down`, then `docker compose up -d` |

Wiping the servers is a good test of your playbook. If it's complete, one run brings everything back.

Next: [telling Ansible about your servers](01-inventory.md).
