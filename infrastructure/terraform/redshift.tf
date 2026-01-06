# --- Security Group for Redshift ---
# Production Grade: Created inside our CUSTOM VPC, not the default one.

resource "aws_security_group" "redshift_sg" {
  name        = "${var.project_name}-redshift-sg"
  description = "Allow inbound traffic for Redshift from Admin IP only"
  vpc_id      = aws_vpc.main.id # References the VPC created in network.tf

  ingress {
    from_port   = 5439
    to_port     = 5439
    protocol    = "tcp"
    # SECURITY FIX: Restrict access to your specific IP, not the whole internet
    cidr_blocks = [var.my_ip_address] 
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-redshift-sg"
  }
}

# --- Redshift Subnet Group ---
# Required when launching Redshift in a VPC
resource "aws_redshift_subnet_group" "default" {
  name       = "${var.project_name}-subnet-group"
  subnet_ids = [aws_subnet.public.id]

  tags = {
    Name = "${var.project_name}-subnet-group"
  }
}

# --- IAM Role for Redshift ---
resource "aws_iam_role" "redshift_role" {
  name = "${var.project_name}-redshift-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "redshift.amazonaws.com"
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "redshift_s3_read" {
  role       = aws_iam_role.redshift_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"
}

# --- Redshift Cluster ---
resource "aws_redshift_cluster" "warehouse" {
  cluster_identifier = "${var.project_name}-warehouse"
  database_name      = "securestream_db"
  master_username    = "admin_user"
  master_password    = var.db_password
  
  # PRODUCTION FIX: Use variables for capacity scaling
  node_type          = var.redshift_node_type
  number_of_nodes    = var.redshift_node_count
  
  # Dynamic logic: If nodes > 1, it must be multi-node
  cluster_type       = var.redshift_node_count > 1 ? "multi-node" : "single-node"
  
  cluster_subnet_group_name = aws_redshift_subnet_group.default.name
  vpc_security_group_ids    = [aws_security_group.redshift_sg.id]
  iam_roles                 = [aws_iam_role.redshift_role.arn]
  
  publicly_accessible = true 
  skip_final_snapshot = true 
}