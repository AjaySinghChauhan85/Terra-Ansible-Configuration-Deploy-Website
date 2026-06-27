module "dev-infra" {
  source                   = "./infra-app"
  env                      = "dev"
  instance_count           = 1
  ec2_ami_id               = "ami-0a5c3558529277641"
  instance_type            = "t2.micro"
  bucket_name              = "ajy-infra-app"
  ec2_default_root_storage = 10
  hash_key                 = "Student_ID"
  terra_dynamodb_table     = "terra-dynamodb-table"

}
module "prod-infra" {
  source                   = "./infra-app"
  env                      = "prod"
  instance_count           = 2
  ec2_ami_id               = "ami-0a5c3558529277641"
  instance_type            = "t2.medium"
  bucket_name              = "ajy-infra-app"
  ec2_default_root_storage = 10
  hash_key                 = "Student_ID"
  terra_dynamodb_table     = "terra-dynamodb-table"

}
module "stg-infra" {
  source                   = "./infra-app"
  env                      = "stg"
  instance_count           = 1
  ec2_ami_id               = "ami-0a5c3558529277641"
  instance_type            = "t2.small"
  bucket_name              = "ajy-infra-app"
  ec2_default_root_storage = 10
  hash_key                 = "Student_ID"
  terra_dynamodb_table     = "terra-dynamodb-table"

}
