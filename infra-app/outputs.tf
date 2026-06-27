# Outputs the public IPs of all EC2 instances created in this module
output "instance_public_ips" {
  value = aws_instance.my-test[*].public_ip
}
