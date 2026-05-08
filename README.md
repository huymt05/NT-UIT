# NT-UIT Network System on AWS - Terraform

## 1. Giới thiệu

Đây là project triển khai hệ thống mạng cho Trường Đại học NT-UIT trên AWS bằng Terraform.  
Mục tiêu của project là chuyển mô hình mạng truyền thống sang mô hình hybrid cloud, trong đó các dịch vụ quan trọng được đặt trong AWS VPC và chỉ truy cập thông qua Bastion Host hoặc VPN.

Project hiện tại triển khai các thành phần chính:

- AWS VPC `10.30.0.0/16`
- Public Subnet
- Private App Subnet
- Private DB Subnet
- Private Research Subnet
- Private Management Subnet
- Internet Gateway
- NAT Gateway
- Bastion Host
- WireGuard VPN Server
- App Server nội bộ
- RADIUS Server
- Amazon S3 Course Storage / Backup
- Research VM
- EBS volume riêng cho Research VM
- S3 Gateway VPC Endpoint

> Lưu ý: Phiên bản hiện tại chưa triển khai AWS RDS. RDS sẽ được thêm ở giai đoạn nâng cấp sau.

---

## 2. Mô hình hoạt động

### 2.1. Mô hình tổng quát

```text
Internet
   |
Internet Gateway
   |
AWS VPC 10.30.0.0/16
   |
   +-- Public Subnet 10.30.1.0/24
   |      +-- Bastion Host
   |      +-- WireGuard VPN Server
   |      +-- NAT Gateway
   |
   +-- Private App Subnet 10.30.11.0/24
   |      +-- School Management App Server
   |
   +-- Private DB Subnet 10.30.21.0/24, 10.30.22.0/24
   |      +-- Reserved for AWS RDS in future phase
   |
   +-- Private Research Subnet 10.30.31.0/24
   |      +-- Research VM
   |      +-- EBS Data Volume
   |
   +-- Private Management Subnet 10.30.41.0/24
   |      +-- RADIUS Server
   |
   +-- S3 Gateway VPC Endpoint
   |
   +-- Amazon S3 Course Storage / Backup


2.2. Luồng truy cập quản trị

Quản trị viên không SSH trực tiếp vào các máy private.
Thay vào đó, quản trị viên truy cập thông qua Bastion Host.

Admin Laptop
   |
SSH
   |
Bastion Host - Public Subnet
   |
SSH / Private IP
   |
Private EC2 Instances
2.3. Luồng truy cập qua VPN

Cán bộ/giảng viên làm việc tại nhà có thể kết nối WireGuard VPN để truy cập hệ thống nội bộ trong AWS.

Windows Client
   |
WireGuard VPN
   |
WireGuard EC2 - Public Subnet
   |
Private App Server

Sau khi kết nối VPN, client có thể truy cập App Server bằng private IP.

curl http://10.30.11.x
2.4. Luồng truy cập S3 từ private subnet

Các tài nguyên trong private subnet có thể truy cập Amazon S3 thông qua S3 Gateway VPC Endpoint thay vì đi qua Internet public path.

Private Subnet
   |
Private Route Table
   |
S3 Gateway VPC Endpoint
   |
Amazon S3
3. Dải địa chỉ IP
3.1. AWS VPC
Thành phần	CIDR
VPC	10.30.0.0/16
Public Subnet A	10.30.1.0/24
Public Subnet B	10.30.2.0/24
Private App Subnet A	10.30.11.0/24
Private App Subnet B	10.30.12.0/24
Private DB Subnet A	10.30.21.0/24
Private DB Subnet B	10.30.22.0/24
Private Research Subnet	10.30.31.0/24
Private Management Subnet	10.30.41.0/24
WireGuard VPN Pool	10.99.0.0/24
3.2. Campus và chi nhánh đề xuất
Khu vực	CIDR
Trụ sở chính	10.40.0.0/16
Chi nhánh Quận 3	10.50.0.0/16
Wi-Fi public trụ sở	192.168.10.0/24
Wi-Fi public chi nhánh	192.168.20.0/24
4. Cấu trúc project
terraform/
│
├── provider.tf              # Khai báo provider AWS và random
├── variables.tf             # Khai báo biến Terraform
├── terraform.tfvars         # Giá trị biến thực tế
├── main.tf                  # VPC, subnet, route table, IGW, NAT
├── security_groups.tf       # Security Group cho Bastion, VPN, App, RADIUS, Research
├── compute.tf               # EC2 Bastion, WireGuard, App Server, RADIUS, Research VM, EBS
├── storage.tf               # S3 bucket course storage / backup
├── vpc_endpoint.tf          # S3 Gateway VPC Endpoint
├── vpn_site_to_site.tf      # Site-to-Site VPN optional
├── output.tf                # Output sau khi apply
└── README.md
5. Yêu cầu trước khi chạy

Cần cài đặt:

Terraform
AWS CLI
OpenSSH Client
WireGuard Client trên Windows
Tài khoản AWS đã cấu hình billing

Kiểm tra:

terraform --version
aws --version
ssh -V

Cấu hình AWS CLI:

aws configure

Thông tin region sử dụng:

ap-southeast-1
6. Tạo SSH key

Tạo SSH key để Terraform import vào AWS EC2 Key Pair:

ssh-keygen -t rsa -b 4096 -f .\nt-uit-nhom12

Sau khi tạo, cần có 2 file:

nt-uit-nhom12
nt-uit-nhom12.pub

File private key dùng để SSH:

ssh -i .\nt-uit-nhom12 ubuntu@<BASTION_PUBLIC_IP>

File public key được Terraform dùng:

ssh_public_key_path = "./nt-uit-nhom12.pub"
7. Cấu hình biến Terraform

File terraform.tfvars mẫu:

aws_region          = "ap-southeast-1"
project_name        = "nt-uit-nhom12"
admin_public_ip     = "YOUR_PUBLIC_IP/32"
ssh_public_key_path = "./nt-uit-nhom12.pub"

vpc_cidr         = "10.30.0.0/16"
main_campus_cidr = "10.40.0.0/16"
q3_cidr          = "10.50.0.0/16"

enable_site_to_site_vpn = false
q3_public_ip            = ""

Cập nhật admin_public_ip bằng IP public hiện tại của máy quản trị.

Có thể kiểm tra IP public bằng:

curl ifconfig.me
8. Cách triển khai

Chạy trong thư mục chứa file Terraform:

cd \\\terraform

Khởi tạo Terraform:

terraform init

Format code:

terraform fmt

Kiểm tra cấu hình:

terraform validate

Xem kế hoạch triển khai:

terraform plan

Triển khai lên AWS:

terraform apply

Khi Terraform hỏi xác nhận, nhập:

yes
9. Output sau khi triển khai

Sau khi apply thành công, chạy:

terraform output

Các output quan trọng:

app_server_private_ip
bastion_public_ip
wireguard_public_ip
radius_server_private_ip
research_vm_private_ip
research_ebs_volume_id
s3_course_storage_bucket
s3_gateway_endpoint_id
vpc_id

Ví dụ:

app_server_private_ip     = "10.30.11.234"
bastion_public_ip         = "54.254.30.83"
wireguard_public_ip       = "54.254.210.178"
radius_server_private_ip  = "10.30.41.157"
research_vm_private_ip    = "10.30.31.232"
s3_course_storage_bucket  = "nt-uit-nhom12-course-storage-5ae1627f"
s3_gateway_endpoint_id    = "vpce-xxxxxxxx"
10. Kiểm thử Bastion truy cập App Server

SSH vào Bastion:

ssh -i .\nt-uit-nhom12 ubuntu@<BASTION_PUBLIC_IP>

Từ Bastion, kiểm tra App Server:

curl http://<APP_SERVER_PRIVATE_IP>

Kết quả mong đợi:

<h1>NT-UIT Management System on AWS</h1>
<p>Private App Server - 10.30.11.0/24</p>

Ý nghĩa:

Bastion Host hoạt động.
App Server nằm trong private subnet.
Security Group cho phép Bastion truy cập App Server.
Route nội bộ trong VPC hoạt động.
11. Cấu hình WireGuard VPN

Terraform chỉ tạo EC2 WireGuard và cài gói cơ bản.
Sau khi apply lại hạ tầng, cần cấu hình WireGuard thủ công trên EC2 mới.

SSH vào WireGuard EC2:

ssh -i .\nt-uit-nhom12 ubuntu@<WIREGUARD_PUBLIC_IP>

Chuyển sang root:

sudo su

Tạo key:

wg genkey | tee /etc/wireguard/server_private.key | wg pubkey > /etc/wireguard/server_public.key
wg genkey | tee /etc/wireguard/client_private.key | wg pubkey > /etc/wireguard/client_public.key

Xem key:

cat /etc/wireguard/server_private.key
cat /etc/wireguard/server_public.key
cat /etc/wireguard/client_private.key
cat /etc/wireguard/client_public.key

Tạo file server config:

nano /etc/wireguard/wg0.conf

Nội dung:

[Interface]
Address = 10.99.0.1/24
ListenPort = 51820
PrivateKey = <SERVER_PRIVATE_KEY>

PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -A FORWARD -o wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -s 10.99.0.0/24 -o ens5 -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -D FORWARD -o wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -s 10.99.0.0/24 -o ens5 -j MASQUERADE

[Peer]
PublicKey = <CLIENT_PUBLIC_KEY>
AllowedIPs = 10.99.0.10/32

Bật IP forwarding:

sed -i '/net.ipv4.ip_forward/d' /etc/sysctl.conf
echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
sysctl -p

Start WireGuard:

systemctl enable wg-quick@wg0
systemctl restart wg-quick@wg0
systemctl status wg-quick@wg0

Kiểm tra:

wg
12. File WireGuard client trên Windows

Tạo file nt-uit-client.conf:

[Interface]
Address = 10.99.0.10/32
PrivateKey = <CLIENT_PRIVATE_KEY>
DNS = 8.8.8.8

[Peer]
PublicKey = <SERVER_PUBLIC_KEY>
Endpoint = <WIREGUARD_PUBLIC_IP>:51820
AllowedIPs = 10.30.0.0/16
PersistentKeepalive = 25

Import file này vào WireGuard Windows:

WireGuard → Add Tunnel → Import tunnel(s) from file

Sau khi bật tunnel, kiểm tra từ Windows:

ping <APP_SERVER_PRIVATE_IP>
curl http://<APP_SERVER_PRIVATE_IP>

Kết quả mong đợi:

<h1>NT-UIT Management System on AWS</h1>
<p>Private App Server - 10.30.11.0/24</p>
13. Kiểm thử Research VM

Research VM nằm trong Private Research Subnet và không có public IP.

SSH vào Research VM qua Bastion:

ssh -i .\nt-uit-nhom12 -o "ProxyCommand=ssh -i .\nt-uit-nhom12 -W %h:%p ubuntu@<BASTION_PUBLIC_IP>" ubuntu@<RESEARCH_VM_PRIVATE_IP>

Kiểm tra file khởi tạo:

cat /opt/research/readme.txt

Kết quả mong đợi:

NT-UIT Research VM on AWS Private Research Subnet
14. Kiểm thử EBS volume trên Research VM

Kiểm tra block device:

lsblk

EBS volume 10GB thường hiển thị là:

nvme1n1      10G

Format EBS:

sudo mkfs -t ext4 /dev/nvme1n1

Tạo thư mục mount:

sudo mkdir -p /data/research

Mount EBS:

sudo mount /dev/nvme1n1 /data/research

Kiểm tra:

df -h

Tạo file test:

echo "Research data volume test - NT-UIT" | sudo tee /data/research/test.txt
cat /data/research/test.txt

Kết quả mong đợi:

Research data volume test - NT-UIT
15. Kiểm thử S3 Gateway VPC Endpoint

Vào AWS Console:

VPC → Endpoints

Tìm endpoint:

<project_name>-s3-gateway-endpoint

Sau đó vào:

VPC → Route Tables → private route table → Routes

Kiểm tra route đến S3 prefix list:

Destination: com.amazonaws.ap-southeast-1.s3 / pl-xxxx
Target: vpce-xxxx

Ý nghĩa:

Private route table có route đến S3 Gateway Endpoint.
Private subnet có thể truy cập Amazon S3 qua AWS private network path.
Không cần đi qua Internet Gateway public path.
16. Security Group
Bastion Security Group
Cho phép SSH từ IP quản trị.
Cho phép outbound all.
WireGuard Security Group
Cho phép UDP 51820 từ Internet.
Cho phép SSH từ IP quản trị.
Cho phép outbound all.
App Security Group
Cho phép HTTP từ WireGuard VPN clients.
Cho phép SSH từ WireGuard VPN clients.
Cho phép SSH/HTTP/ICMP từ Bastion.
Cho phép HTTP từ main campus và chi nhánh Q3 theo thiết kế.
Management Security Group
Cho phép RADIUS UDP 1812/1813 từ campus và Q3.
Cho phép truy cập nội bộ trong VPC.
Cho phép truy cập từ WireGuard VPN clients.
Research Security Group
Cho phép SSH/ICMP từ Bastion.
Cho phép SSH/ICMP từ WireGuard VPN clients.
Database Security Group
Đã chuẩn bị rule MySQL/PostgreSQL từ App Server.
Hiện tại chưa triển khai RDS.