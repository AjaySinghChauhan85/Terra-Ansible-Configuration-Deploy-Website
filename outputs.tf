# Outputs the public IP(s) of EC2 instances in the dev environment
output "dev_ip" {
  value = module.dev-infra.instance_public_ips
}

# Outputs the public IP(s) of EC2 instances in the prod environment
output "prod_ip" {
  value = module.prod-infra.instance_public_ips
}

# Outputs the public IP(s) of EC2 instances in the stg environment
output "stg_ip" {
  value = module.stg-infra.instance_public_ips
}
