environment    = "prod"
aws_profile    = "jsclibar-labs"
aws_account_id = "637423180547"

vpc_cidr = "10.0.0.0/24"

public_subnets = {
  a = {
    cidr_block        = "10.0.0.0/26"
    availability_zone = "us-east-1a"
  }

  b = {
    cidr_block        = "10.0.0.64/26"
    availability_zone = "us-east-1b"
  }
}

private_subnets = {
  a = {
    cidr_block        = "10.0.0.128/26"
    availability_zone = "us-east-1a"
  }

  b = {
    cidr_block        = "10.0.0.192/26"
    availability_zone = "us-east-1b"
  }
}

nat_gateway_az = "a"