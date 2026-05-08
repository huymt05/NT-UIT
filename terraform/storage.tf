resource "random_id" "bucket_suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "course_storage" {
  bucket = "${var.project_name}-course-storage-${random_id.bucket_suffix.hex}"

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-course-storage"
    Role = "course-storage"
  })
}

resource "aws_s3_bucket_public_access_block" "course_storage_block" {
  bucket = aws_s3_bucket.course_storage.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "course_storage_versioning" {
  bucket = aws_s3_bucket.course_storage.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "course_storage_encryption" {
  bucket = aws_s3_bucket.course_storage.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "course_storage_lifecycle" {
  bucket = aws_s3_bucket.course_storage.id

  rule {
    id     = "course-storage-lifecycle"
    status = "Enabled"

    filter {
      prefix = ""
    }

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 90
      storage_class = "GLACIER_IR"
    }
  }
}