resource "aws_s3_bucket" "sagemaker_bucket" {
  bucket = local.bucket_name
}

resource "aws_iam_role" "sagemaker_role" {
  name = "sagemaker-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"

      Principal = {
        Service = "sagemaker.amazonaws.com"
      }
    }]
  })
}

#attach permission

resource "aws_iam_role_policy_attachment" "sagemaker_policy" {
  role = aws_iam_role.sagemaker_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSageMakerFullAccess"
}


#upload scrip to s3 before start notebook instance

resource "aws_s3_object" "object_s3" {
  bucket = aws_s3_bucket.sagemaker_bucket.id

  for_each = fileset(
    "${path.module}/resources",
    "**"
  )

  key = each.value

  source = "${path.module}/resources/${each.value}"

  etag = filemd5(
    "${path.module}/resources/${each.value}"
  )
}


resource "aws_sagemaker_notebook_instance" "create_container" {
  name          = "terraform-notebook"
  role_arn      = aws_iam_role.sagemaker_role.arn
  instance_type = "ml.t3.medium"

  lifecycle_config_name = aws_sagemaker_notebook_instance_lifecycle_configuration.docker_setup.name

  tags = {
    Environment = "dev"
  }
}


resource "aws_sagemaker_notebook_instance_lifecycle_configuration" "docker_setup" {
  name = "run-docker-on-start"

  on_start = base64encode(<<EOF
#!/bin/bash
set -e

echo "Starting Docker setup..."

# Start Docker daemon (SageMaker notebook supports it)
sudo service docker start

# Verify Docker
docker --version

# Copy Dockerfile from S3
aws s3 cp s3://${aws_s3_bucket.sagemaker_bucket.bucket}/scripts/container_basic/Dockerfile /home/ec2-user/SageMaker/

cd /home/ec2-user/SageMaker

# Build image
docker build -t simple_server .

echo "Docker build complete"
EOF
  )
}