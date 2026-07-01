# =============================================================================
# provisioners.tf
# Purpose: Separate file to manage all provisioners for EC2 instances.
# Provisioners cannot be standalone — they live inside null_resource blocks
# which are triggered by the EC2 instance IDs.
# =============================================================================

# ------------------------------------------------------------------------------
# FILE PROVISIONER — Copies a local file to the remote EC2 instance
# ------------------------------------------------------------------------------
resource "null_resource" "file_provisioner" {
  for_each = aws_instance.my-test # Runs once per EC2 instance

  # Re-runs this provisioner if the EC2 instance is replaced
  triggers = {
    instance_id = each.value.id
  }

  provisioner "file" {
    source      = "${path.module}/README.md"      # Local file to copy
    destination = "/tmp/readme.md"                # Remote destination on EC2

    connection {
      type        = "ssh"
      user        = "ec2-user"
      private_key = file("${path.module}/terra-key-ec2")
      host        = each.value.public_ip
    }
  }

  depends_on = [aws_instance.my-test]
}

# ------------------------------------------------------------------------------
# LOCAL-EXEC PROVISIONER — Runs a command on the machine running Terraform
# (i.e., your laptop/CI server — NOT the EC2 instance)
# ------------------------------------------------------------------------------
resource "null_resource" "local_exec_provisioner" {
  for_each = aws_instance.my-test

  triggers = {
    instance_id = each.value.id
  }

  # Dumps all environment variables to a file
  provisioner "local-exec" {
    command     = "env > env.txt"
    interpreter = ["bash", "-c"]
    environment = {
      envName = "envValue"
    }
  }

  # Prints a message when instance is created
  provisioner "local-exec" {
    command     = "echo 'Instance ${each.key} created with ID: ${each.value.id}'"
    interpreter = ["bash", "-c"]
  }

  # Prints a message when instance is destroyed (on_failure = continue means
  # Terraform won't stop if this command fails)
  provisioner "local-exec" {
    on_failure  = continue
    when        = destroy
    command     = "echo 'Instance is being deleted'"
    interpreter = ["bash", "-c"]
  }

  depends_on = [aws_instance.my-test]
}

# ------------------------------------------------------------------------------
# REMOTE-EXEC PROVISIONER (script) — Runs a shell script on the EC2 instance
# ------------------------------------------------------------------------------
resource "null_resource" "remote_exec_script" {
  for_each = aws_instance.my-test

  triggers = {
    instance_id = each.value.id
  }

  provisioner "remote-exec" {
    script = "${path.module}/install_nginx.sh" # Script file uploaded and executed on EC2

    connection {
      type        = "ssh"
      user        = "ec2-user"
      private_key = file("${path.module}/terra-key-ec2")
      host        = each.value.public_ip
    }
  }

  depends_on = [aws_instance.my-test]
}

# ------------------------------------------------------------------------------
# REMOTE-EXEC PROVISIONER (inline) — Runs inline commands on the EC2 instance
# ------------------------------------------------------------------------------
resource "null_resource" "remote_exec_inline" {
  for_each = aws_instance.my-test

  triggers = {
    instance_id = each.value.id
  }

  provisioner "remote-exec" {
    inline = [
      "curl ifconfig.me > /tmp/ifconfig.txt",           # Save public IP to file
      "echo 'hello DevOps engineer' > /tmp/devops.txt"  # Create a greeting file
    ]

    connection {
      type        = "ssh"
      user        = "ec2-user"
      private_key = file("${path.module}/terra-key-ec2")
      host        = each.value.public_ip
    }
  }

  depends_on = [aws_instance.my-test]
}
