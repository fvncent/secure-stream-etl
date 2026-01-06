variable "aws_region" {
  description = "AWS region to deploy resources"
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Project name for tagging and naming resources"
  default     = "secure-stream"
}

variable "environment" {
  description = "Environment (dev, staging, prod)"
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  default     = "10.0.0.0/16"
}

# --- Security & Production Variables ---

variable "db_password" {
  description = "Master password for Redshift (Input at runtime or via TF_VAR_db_password)"
  type        = string
  sensitive   = true 
  # NO DEFAULT VALUE - Forces you to provide it securely
}

variable "my_ip_address" {
  description = "Your public IP address in CIDR format (e.g., '1.2.3.4/32'). REQUIRED: You must append /32 for a single IP."
  type        = string

  # Production Best Practice: Validate input format before execution
  validation {
    condition     = can(cidrhost(var.my_ip_address, 0))
    error_message = "The my_ip_address value must be a valid CIDR block (e.g., '192.168.1.1/32'). Check that you included the subnet mask."
  }
}

variable "redshift_node_type" {
  description = "Redshift Node Type (e.g., dc2.large or ra3.xlplus)"
  default     = "dc2.large"
}

variable "redshift_node_count" {
  description = "Number of nodes in the cluster (1 for single-node, 2+ for multi-node)"
  default     = 1
}