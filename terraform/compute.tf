data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical official Ubuntu owner ID

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_key_pair" "main_key" {
  key_name   = "${var.project_name}-key"
  public_key = file(var.ssh_public_key_path)

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-key"
  })
}

resource "aws_instance" "bastion" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.public_a.id
  vpc_security_group_ids      = [aws_security_group.bastion_sg.id]
  key_name                    = aws_key_pair.main_key.key_name
  associate_public_ip_address = true

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-bastion"
    Role = "bastion"
  })
}

resource "aws_instance" "wireguard" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.public_a.id
  vpc_security_group_ids      = [aws_security_group.wireguard_sg.id]
  key_name                    = aws_key_pair.main_key.key_name
  associate_public_ip_address = true
  source_dest_check           = false

  user_data = <<-EOF
              #!/bin/bash
              apt update -y
              apt install -y wireguard iptables-persistent
              sysctl -w net.ipv4.ip_forward=1
              echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
              EOF

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-wireguard"
    Role = "vpn"
  })
}

resource "aws_instance" "app_server" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.private_app_a.id
  vpc_security_group_ids      = [aws_security_group.app_sg.id]
  key_name                    = aws_key_pair.main_key.key_name
  associate_public_ip_address = false

  user_data = <<-EOF
              #!/bin/bash
              apt update -y
              apt install -y nginx
              echo "<h1>NT-UIT Management System on AWS</h1>" > /var/www/html/index.html
              echo "<p>Private App Server - 10.30.11.0/24</p>" >> /var/www/html/index.html
              systemctl enable nginx
              systemctl restart nginx
              EOF

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-management-app"
    Role = "app"
  })
}

resource "aws_instance" "radius_server" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.management_a.id
  vpc_security_group_ids      = [aws_security_group.management_sg.id]
  key_name                    = aws_key_pair.main_key.key_name
  associate_public_ip_address = false

  user_data = <<-EOF
              #!/bin/bash
              apt update -y
              apt install -y freeradius
              systemctl enable freeradius
              systemctl restart freeradius
              EOF

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-radius-server"
    Role = "radius"
  })
}

resource "aws_instance" "research_vm" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.research_a.id
  vpc_security_group_ids      = [aws_security_group.research_sg.id]
  key_name                    = aws_key_pair.main_key.key_name
  associate_public_ip_address = false

  user_data = <<-EOF
              #!/bin/bash
              apt update -y
              apt install -y htop unzip
              mkdir -p /opt/research
              echo "NT-UIT Research VM on AWS Private Research Subnet" > /opt/research/readme.txt
              EOF

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-research-vm"
    Role = "research"
  })
}

resource "aws_ebs_volume" "research_data" {
  availability_zone = aws_subnet.research_a.availability_zone
  size              = 10
  type              = "gp3"

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-research-ebs-data"
    Role = "research-data"
  })
}

resource "aws_volume_attachment" "research_data_attach" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.research_data.id
  instance_id = aws_instance.research_vm.id
}