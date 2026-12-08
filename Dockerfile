FROM hashicorp/terraform:1.15.8 AS terraform
FROM python:3.13-slim-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends libvirt0 openssh-client genisoimage && rm -rf /var/lib/apt/lists/*
RUN pip install --no-cache-dir 'ansible-core>=2.20,<2.21'
COPY --from=terraform /bin/terraform /usr/local/bin/terraform
WORKDIR /workspace
