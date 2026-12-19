FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

ARG DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential \
      ca-certificates \
      curl \
      git \
      jq \
      make \
      unzip \
      wget \
      xz-utils \
      openjdk-21-jre-headless \
 && rm -rf /var/lib/apt/lists/*

# mise manages Node, Quint (npm backend), Claude Code (aqua backend) —
# versions pinned in ./mise.toml.
RUN curl -fsSL https://mise.run | sh -s -- -y \
 && mv /root/.local/bin/mise /usr/local/bin/mise \
 && mise --version

# Put mise's per-user shim dir on PATH globally so non-interactive shells
# (scripts, CI, Claude Code's bash tool) resolve node/quint/claude without
# needing to source profile scripts.
ENV PATH="/home/vscode/.local/share/mise/shims:${PATH}"

RUN printf '\neval "$(mise activate bash)"\n' >> /etc/bash.bashrc \
 && printf '\n# mise shims for non-interactive bash\nexport PATH="/home/vscode/.local/share/mise/shims:$PATH"\n' >> /home/vscode/.bashrc \
 && chown vscode:vscode /home/vscode/.bashrc

RUN git config --system --add safe.directory '*'

RUN install -d -o vscode -g vscode \
      /home/vscode/.cache \
      /home/vscode/.cache/mise \
      /home/vscode/.cache/mise/lockfiles
