# Terraform and Ansible homework

Ahmed Elloumi's coursework provisions an Ubuntu guest on an assigned libvirt/KVM host and deploys a static website with Ansible and Nginx. The Terraform configuration follows the remote libvirt workflow in [iac-demo at 2a902d9](https://github.com/yulyaaamih/iac-demo/tree/2a902d9) and keeps provider version 0.8.3.

## Local checks

From this directory, run Terraform locally with the backend disabled for validation.

```powershell
terraform -chdir=terraform fmt -check
terraform -chdir=terraform init -backend=false -input=false
terraform -chdir=terraform validate
```

The Dockerfile provides a Linux control environment using the existing Docker Desktop installation. Run these checks from this directory. The inventory example is intentionally empty.

```powershell
docker build -t iac-homework:local .
docker run --rm --network none --mount "type=bind,source=$($PWD.Path),target=/workspace,readonly" iac-homework:local ansible-playbook -i ansible/inventory.ini.example ansible/nginx.yaml --syntax-check
```

On Linux with Ansible Core installed, the same offline syntax check is
`ansible-playbook -i ansible/inventory.ini.example ansible/nginx.yaml --syntax-check`.

## After the teacher authorizes access

Confirm the server SSH hostname, port, username, host key fingerprint, and any jump host. Confirm whether the assignment calls for creating a libvirt guest or using an existing one. For a new guest, also confirm the libvirt connection or tunnel, the assigned guest name, the base image, and whether the reference's `default` storage pool and network apply. Set those approved values in a local `terraform/terraform.tfvars` file.

Set `public_key_path` to the absolute path of the dedicated `.pub` file when using native Terraform. The Linux container default expects that public file at `/run/homework/id_ed25519.pub` via a read-only mount. If Terraform runs in the container and the approved SSH tunnel runs on Windows, the provider endpoint must be reachable from the container. Container loopback reaches only the container itself.

Once the guest address and permitted login are known, copy `ansible/inventory.ini.example` to `ansible/inventory.ini` and add the guest to `webservers` with its approved SSH settings. Keep host key checking enabled. Keep the Windows private key outside this project. Configure SSH identity access for the chosen Ansible control environment once the approved connection topology is known.

## Architecture and deployment commands

```text
Windows laptop -> approved SSH jump -> assigned libvirt host -> Linux guest
Terraform -> libvirt endpoint -> virtual disk, cloud-init volume and guest
Ansible -> verified guest SSH -> Nginx -> HTTP port 8080
```

Use a project-specific SSH configuration and known-hosts file. Verify the jump and assigned host keys through a trusted channel when fingerprints are available. When the instructor authorizes first-use enrollment, scope it to the homework hosts, then use strict checking for subsequent sessions. Keep private key material on the laptop. For a direct route around a VPN that stalls SSH, bind the jump alias to the laptop's Wi-Fi IPv4 address with `BindAddress`, and update the address if DHCP changes it.

Save a local SSH configuration outside the repository. Replace the example hostnames, usernames and paths with the approved connection details, then pin the appropriate public host keys.

```sshconfig
Host lab-jump
    HostName jump.example.invalid
    User example-jump-user

Host lab-hypervisor
    HostName hypervisor.example.invalid
    User example-hypervisor-user
    ProxyJump lab-jump

Host lab-guest
    HostName guest.example.invalid
    User ubuntu
    ProxyJump lab-hypervisor
    HostKeyAlias lab-guest

Host lab-jump lab-hypervisor lab-guest
    IdentityFile "/path/to/homework-identity"
    UserKnownHostsFile "/path/to/homework-known-hosts"
    IdentitiesOnly yes
    StrictHostKeyChecking yes
```

On the assigned host, confirm access to KVM, the approved libvirt URI, storage pool, base image and guest network. The tested deployment ran Terraform on that host with `qemu:///system` in a user-owned project directory. Transfer the Terraform source and the laptop's public key only. If the assignment instead uses a libvirt tunnel, forward an available loopback port to the approved libvirt socket and use that endpoint in Terraform.

Example `terraform/terraform.tfvars` on the Terraform control node. Replace the guest name, base image and public key path with your assigned values.

```hcl
libvirt_uri      = "qemu:///system"
vm_name          = "example-coursework-guest"
base_volume_name = "example-ubuntu-image.qcow2"
public_key_path  = "/path/to/homework-identity.pub"
start_guest      = false
```

Run the following on the approved Terraform control node. Review the saved plan before applying and confirm it creates only this assignment's guest, disk and cloud-init volume.

```sh
terraform -chdir=terraform init
terraform -chdir=terraform validate
terraform -chdir=terraform plan -out=homework.tfplan
terraform -chdir=terraform show homework.tfplan
terraform -chdir=terraform apply homework.tfplan
```

For console-verified first boot, set `start_guest = false` in the local variables before the initial plan. After apply, connect a terminal and start the assigned domain with its console attached. Record the public key on the `HOMEWORK_GUEST_HOST_KEY` line and detach with Ctrl+].

```sh
VM_NAME=example-coursework-guest   # Match vm_name in terraform.tfvars.
virsh -c qemu:///system start "$VM_NAME" --console
virsh -c qemu:///system domstate "$VM_NAME"
virsh -c qemu:///system domifaddr --source lease "$VM_NAME"
```

Set `start_guest = true` in the local variables to match the running guest. Review and apply a refresh-only plan to record the DHCP address without changing resources.

```sh
terraform -chdir=terraform plan -refresh-only -out=guest-address.tfplan
terraform -chdir=terraform show guest-address.tfplan
terraform -chdir=terraform apply guest-address.tfplan
terraform -chdir=terraform output -json ip
```

Pin the guest public key from the libvirt console in a dedicated known-hosts file. Set the guest's address and login in the local inventory and require that file in its SSH options. The tested Ansible controller was a user-scoped Python environment on the assigned host with Ansible Core 2.20.12. To authenticate from that host, use a short-lived Windows OpenSSH agent with destination constraints covering the approved host and its guest, forwarded only to the assigned host. Terminate the agent when the runs finish. The playbook checks HTTP 200 and verifies the student's name. The second recap should show `changed=0` and `failed=0`.

Example `ansible/inventory.ini` for Ansible running on the hypervisor. Replace `guest.example.invalid` with the guest's address and the known-hosts path with the file containing the pinned guest key under `lab-guest`.

```ini
[webservers]
lab-guest ansible_host=guest.example.invalid ansible_user=ubuntu ansible_ssh_common_args='-o HostKeyAlias=lab-guest -o StrictHostKeyChecking=yes -o UserKnownHostsFile=/path/to/guest-known-hosts'
```

```sh
ansible-playbook -i ansible/inventory.ini ansible/nginx.yaml
ansible -i ansible/inventory.ini webservers -m command -a 'systemctl is-active nginx'
ansible-playbook -i ansible/inventory.ini ansible/nginx.yaml
```

From Windows, start the loopback forward in one terminal and check the URL in another terminal. Use the verified guest alias in the dedicated SSH configuration.

```powershell
ssh -F $config -o ExitOnForwardFailure=yes -N -L 127.0.0.1:38881:127.0.0.1:8080 $guestAlias
curl.exe -fsS -o NUL -w "%{http_code}" http://127.0.0.1:38881/
Start-Process http://127.0.0.1:38881/
```

Keep Terraform state, plan files, real inventory, SSH settings, keys and deployment evidence outside the public repository.
