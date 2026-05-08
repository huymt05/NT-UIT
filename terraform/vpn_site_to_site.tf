resource "aws_vpn_gateway" "vgw" {
  count = var.enable_site_to_site_vpn ? 1 : 0

  vpc_id = aws_vpc.main.id

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-vgw"
  })
}

resource "aws_customer_gateway" "q3_cgw" {
  count = var.enable_site_to_site_vpn ? 1 : 0

  bgp_asn    = 65000
  ip_address = var.q3_public_ip
  type       = "ipsec.1"

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-q3-customer-gateway"
  })
}

resource "aws_vpn_connection" "q3_vpn" {
  count = var.enable_site_to_site_vpn ? 1 : 0

  vpn_gateway_id      = aws_vpn_gateway.vgw[0].id
  customer_gateway_id = aws_customer_gateway.q3_cgw[0].id
  type                = "ipsec.1"
  static_routes_only  = true

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-q3-site-to-site-vpn"
  })
}

resource "aws_vpn_connection_route" "q3_route" {
  count = var.enable_site_to_site_vpn ? 1 : 0

  destination_cidr_block = var.q3_cidr
  vpn_connection_id      = aws_vpn_connection.q3_vpn[0].id
}

resource "aws_route" "private_route_to_q3" {
  count = var.enable_site_to_site_vpn ? 1 : 0

  route_table_id         = aws_route_table.private_rt.id
  destination_cidr_block = var.q3_cidr
  gateway_id             = aws_vpn_gateway.vgw[0].id
}

resource "aws_route" "public_route_to_q3" {
  count = var.enable_site_to_site_vpn ? 1 : 0

  route_table_id         = aws_route_table.public_rt.id
  destination_cidr_block = var.q3_cidr
  gateway_id             = aws_vpn_gateway.vgw[0].id
}