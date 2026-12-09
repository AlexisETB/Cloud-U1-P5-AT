#Configuracion del proveedor de AWS
provider "aws" {
  region = "us-east-1" //region donde se desplegarán los recursos
}



#security group ec2
resource "aws_security_group" "mi-sg-ec2" {
  name        = "mi-sg-elb-instancias-terraform"
  description = "Grupo de seguridad para la instancia"
  vpc_id      = "vpc-0b3d9f1ade08f39b4" //ID de la VPC donde se creará el grupo de seguridad

}

#security group elb
resource "aws_security_group" "mi-sg-elb" {
  name        = "mi-sg-elb-terraform"
  description = "Grupo de seguridad para la instancia"
  vpc_id      = "vpc-0b3d9f1ade08f39b4" //ID de la VPC donde se creará el grupo de seguridad

}

#Reglas SG-instancias
#Entrada
#Entrada ssh (opcional)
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


#salida elb
resource "aws_vpc_security_group_egress_rule" "salida_to_elb" {
  security_group_id = aws_security_group.mi-sg-elb.id
  referenced_security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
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
    Name = "InstanciaELB-EC2 - ${count.index + 1}"
  }

  vpc_security_group_ids = [aws_security_group.mi-sg-ec2.id] //ID del grupo de seguridad para la instancia

  count = var.cantidad_instancias //cantidad de instancias a crear  
}


#ALB
resource "aws_lb" "mi-alb" {
  name               = "mi-alb-terraform"
  // flase: balanceador publico; true: balanceador privado
  internal           = false
  load_balancer_type = "application"
  ip_address_type   = "ipv4"
  security_groups    = [aws_security_group.mi-sg-elb.id]
  subnets            = ["subnet-0dea39b67a2784986", "subnet-010f7190437900f92", "subnet-0c81991f7549f0d75", "subnet-0ca42bbe1c44d2dc7", "subnet-0be6cb76cbefa2b14", "subnet-06fc620a400040724"] //subnets donde se desplegará el ALB
}
  //crear el target group
  //el group target es un grupo de instancias EC2 que recibirán el tráfico del ALB, sin ello
  // el ALB no puede dirigir el tráfico a las instancias EC2, por lo que es necesario crear un target group y asociar las instancias EC2 a él
  resource "aws_lb_target_group" "mi-target-group" {
    name     = "mi-target-group-terraform"
    port     = 80
    protocol = "HTTP"
    protocol_version = "HTTP1"
    target_type = "instance"
    vpc_id   = "vpc-0b3d9f1ade08f39b4" //ID de la VPC donde se creará el target group
    load_balancing_algorithm_type = "round_robin"

    //health check
    health_check {
      //habilitar health check
      enabled             = true
      //protocolo health check
      protocol            = "HTTP"
      port               = 80
      healthy_threshold   = 3//numero de intentos exitosos antes de marcar la instancia como saludable
      unhealthy_threshold = 3//numero de intentos fallidos antes de marcar la instancia como no saludable
      timeout             = 5 //tiempo de espera para la respuesta del health check
      interval            = 30
      path                = "/"
      matcher            = "200" //código de respuesta esperado para considerar la instancia saludable
      }
      tags = {
        Name = "mi-target-group-terraform"
      }
}

#Asociar instancias EC2 a target group
resource "aws_lb_target_group_attachment" "mi-target-group-attachment" {
  target_group_arn = aws_lb_target_group.mi-target-group.arn //arn = nombre unico del recurso, parecido al ID
  target_id        = aws_instance.mi_instancia_elb_deber.*.id[count.index]
  port             = 80
  count            = var.cantidad_instancias //cantidad de instancias a asociar al target group
}

#Crear listener para el ALB
//Listener es el componente que escucha las solicitudes entrantes y las dirige al target group correspondiente
//sin el listener, el ALB no puede recibir solicitudes y dirigirlas a las instancias EC2
resource "aws_lb_listener" "mi-listener" {
  load_balancer_arn = aws_lb.mi-alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.mi-target-group.arn
  } 
}