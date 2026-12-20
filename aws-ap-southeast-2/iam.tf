# ---------------------------------------------------------------------------
# IAM: instance role attached to the control-plane node (console-created,
# read-only EC2 describe access — handy for future node auto-discovery /
# tagging scripts run from inside the cluster).
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ec2_describe" {
  name               = "ec2-desribe-role"
  description        = "Allows EC2 instances to call AWS services on your behalf."
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

resource "aws_iam_role_policy_attachment" "ec2_describe_readonly" {
  role       = aws_iam_role.ec2_describe.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ReadOnlyAccess"
}

resource "aws_iam_instance_profile" "ec2_describe" {
  name = "ec2-desribe-role"
  role = aws_iam_role.ec2_describe.name
}

