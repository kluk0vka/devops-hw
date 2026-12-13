terraform {
  required_version = ">= 1.4"
}

locals {
  vm = {
    name   = "devops-web"
    image  = "24.04"
    memory = "1G"
    disk   = "5G"
    key    = trimspace(file(pathexpand("~/.ssh/devops_hw5.pub")))
  }

}

resource "terraform_data" "web" {
  input            = local.vm
  triggers_replace = local.vm

  provisioner "local-exec" {
    environment = {
      VM     = self.input.name
      IMAGE  = self.input.image
      MEMORY = self.input.memory
      DISK   = self.input.disk
      KEY    = self.input.key
      OWNER  = self.id
    }
    command = <<-EOT
      set -eu
      multipass launch "$IMAGE" --name "$VM" --cpus 1 --memory "$MEMORY" --disk "$DISK"
      multipass exec "$VM" -- sh -c 'echo "$1" > .terraform-owner' sh "$OWNER"
      printf '%s\n' "$KEY" | multipass exec "$VM" -- sh -c 'cat >> .ssh/authorized_keys'
    EOT
  }

  provisioner "local-exec" {
    when = destroy
    environment = {
      VM    = self.input.name
      OWNER = self.id
    }
    command = <<-EOT
      set -eu
      test "$(multipass exec "$VM" -- cat .terraform-owner)" = "$OWNER"
      multipass delete --purge "$VM"
    EOT
  }
}
