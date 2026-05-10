locals {
  account_id = data.aws_caller_identity.current.account_id
  region = data.aws_region.current.region
  bucket_name = format("sm-container-ws-%s-%s", data.aws_region.current.region,data.aws_caller_identity.current.account_id)
}