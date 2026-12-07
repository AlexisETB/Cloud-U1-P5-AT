#Configuracion del proveedor de AWS
provider "aws" {
  region = "us-east-1" //region donde se desplegarán los recursos
}



#security group ec2
resource "aws_security_group" "mi-sg-ec2" {
  name        = "mi-grupo-seguridad-elb-instancias-terraform"
  description = "Grupo de seguridad para la instancia"
  vpc_id      = "vpc-0b3d9f1ade08f39b4" //ID de la VPC donde se creará el grupo de seguridad

}

#security group elb
resource "aws_security_group" "mi-sg-elb" {
  name        = "mi-grupo-seguridad-elb-terraform"
  description = "Grupo de seguridad para la instancia"
  vpc_id      = "vpc-0b3d9f1ade08f39b4" //ID de la VPC donde se creará el grupo de seguridad

}

#Reglas SG-instancias
#Entrada
#Entrada ssh
resource "aws_vpc_security_group_ingress_rule" "ingress_to_ssh_instancias" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "ELB" {
  security_group_id            = aws_security_group.mi-sg-ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.mi-sg-elb.id
}


#salida all traffic internet
resource "aws_vpc_security_group_egress_rule" "egress_all_traffic" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "-1"
  #Destino
  cidr_ipv4 = "0.0.0.0/0"
}

#Reglas SG-elb
#Entrada
#entrada elb
resource "aws_vpc_security_group_ingress_rule" "ingress_to_elb" {
  security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}


#declaracion de los recursos de AWS

resource "aws_instance" "mi_instancia_elb_deber" {
  ami           = var.ami_id         //AMI de Amazon Linux 2
  instance_type = var.Tipo_instancia //tipo de instancia

  security_groups = [aws_security_group.mi-sg-ec2.name] //grupos de seguridad para la instancia

  key_name = var.nombre_llave //nombre del par de claves para acceder a la instancia

  user_data = <<-USER_DATA
    #!/bin/bash
    sudo dnf update -y
    sudo dnf install -y httpd
    sudo systemctl enable --now httpd
    IP=$(hostname -I | awk '{print $1}')
    USUARIO=$(whoami)
    HOSTNAME=$(hostname)
    FECHA=$(date)
    sudo tee /var/www/html/index.html > /dev/null << EOF
    <!DOCTYPE html>
    <html lang="es">
    <head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Mi primer servidor en AWS</title>
    <style>
        body {
          font-family: Arial, sans-serif;
          background: #0f172a;
          color: #e2e8f0;
          display: flex;
          flex-direction: column;
          align-items: center;
          justify-content: center;
          height: 100vh;
          margin: 0;
        }
        h1 { color: #38bdf8; }
        p { color: #94a3b8; }
    </style>
    </head>
    <body>
    <h1>¡Hola AT desde EC2!</h1>
    <h1>IP: $IP</h1>
    <h1>Usuario: $USUARIO</h1>
    <h1>Hostname: $HOSTNAME</h1>
    <h1>Fecha: $FECHA</h1>
    <p>Apache está funcionando en mi instancia de AWS.</p>
    </body>
    </html>
    EOF
  USER_DATA

  tags = {
    Name = "MiInstanciaELB_Terraform - ${count.index + 1}"
  }

  vpc_security_group_ids = [aws_security_group.mi-sg-ec2.id] //ID del grupo de seguridad para la instancia

  count = var.cantidad_instancias //cantidad de instancias a crear  
}
