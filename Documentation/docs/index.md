# Learning Ansible

This is a hands-on tutorial for learning **Ansible**: a tool that sets up and maintains servers for you, from a description you keep in Git.

You will practise on four small Linux "servers" that run as containers on your own computer. There is no cloud account to create and nothing to pay for, and if you break a server you can throw it away and have a new one in seconds.

## What Ansible does

Suppose you look after twenty servers and need a package installed, a configuration file changed and a service restarted on all of them. You could log in to each one, or write a shell script that loops over them. Both work until something is half-finished, or a server already had the change, or somebody asks you what the current setup *is*.

With Ansible you write down the state you want:

```yaml
- name: Install nginx
  ansible.builtin.apt:
    name: nginx
    state: present
```

Ansible logs in to every server over SSH, checks whether that is already true, and changes only what isn't.

## Four words to know first

| Word | Meaning |
|---|---|
| **Control node** | The computer you run Ansible on. Here, that's your laptop. |
| **Managed node** | A server Ansible looks after. It needs SSH and Python, but **not** Ansible. |
| **Module** | A small program that manages one kind of thing: a package, a file, a user, a service. |
| **Playbook** | A YAML file that lists which modules to run on which servers. |

!!! tip "The idea that matters most: idempotence"
    An operation is **idempotent** if doing it twice has the same result as doing it once. "Append this line to the file" is not idempotent. "Make sure this line is in the file" is. Nearly everything in Ansible is written the second way, so it's always safe to run a playbook again.

## What you will learn

1. Describe your servers in an **inventory** and run one-off commands on them.
2. Write a **playbook**, preview it, and run it safely more than once.
3. Use **variables and templates**, so one playbook suits many servers.
4. Use **handlers, loops and conditions** to do work only when it's needed.
5. Organise your work into **roles** you can reuse.
6. Keep passwords safe with **Ansible Vault**.
7. **Debug** a playbook that isn't doing what you expected.

## How this tutorial works

Do the chapters in order, because each one builds on the project from the one before. Type the examples yourself, run them, and try the exercise at the end of each chapter before you open the solution.

If you get stuck or want to skip ahead, the [`checkpoints/`](https://github.com/geoffreyweal/ansible-tutorial/tree/main/checkpoints) folder has the finished project for every chapter.

## Where Terraform fits in

Ansible and Terraform are often used together, and they overlap a little.

| | Terraform | Ansible |
|---|---|---|
| Best at | **Creating** infrastructure: servers, networks, disks, DNS | **Configuring** what's inside a server: packages, files, users, services |
| How it decides what to do | Compares your files with its saved *state* | Looks at each server every time it runs |
| Order of work | Works it out from the dependencies | Top to bottom, as written |

A common pattern is for Terraform to create the servers and Ansible to configure them. You can learn them in either order. The companion [Terraform tutorial](https://geoffreyweal.github.io/terraform-tutorial/) has a chapter that uses both.

Ready? Head to [Setup](setup.md).
