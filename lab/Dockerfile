# A small Ubuntu "server" for Ansible to manage.
# It has the only two things Ansible needs on a managed node: SSH and Python.
FROM ubuntu:24.04

RUN apt-get update \
 && apt-get install -y --no-install-recommends openssh-server python3 sudo \
 && rm -rf /var/lib/apt/lists/* \
 && mkdir -p /run/sshd

# The user Ansible logs in as. It can use sudo without a password.
RUN useradd --create-home --shell /bin/bash ansible \
 && echo 'ansible ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/ansible \
 && chmod 0440 /etc/sudoers.d/ansible

COPY entrypoint.sh /entrypoint.sh
EXPOSE 22 80
CMD ["/bin/sh", "/entrypoint.sh"]
