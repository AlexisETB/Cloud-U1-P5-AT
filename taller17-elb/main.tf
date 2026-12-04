#Configuracion del proveedor de AWS
provider "aws" {
  region = "us-east-1"//region donde se desplegarán los recursos
}



#security group ec2
resource "aws_security_group" "mi-sg-ec2" {
  name        = "mi-grupo-seguridad-efs-instancias-terraform"
  description = "Grupo de seguridad para la instancia"
  vpc_id      = "vpc-0b3d9f1ade08f39b4" //ID de la VPC donde se creará el grupo de seguridad

}

#security group elb
resource "aws_security_group" "mi-sg-elb" {
  name        = "mi-grupo-seguridad-efs-terraform"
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
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "http"
  from_port         = 80
  to_port           = 80
  referenced_security_group_id = aws_security_group.mi-sg-elb.id
}


#salida all traffic internet
resource "aws_vpc_security_group_egress_rule" "egress_all_traffic" {
  security_group_id = aws_security_group.aws_my_security_group_efs_instancias_14.id
  ip_protocol       = "-1"
  #Destino
  cidr_ipv4 = "0.0.0.0/0"
}

#Reglas SG-EFS
#Entrada
#entrada efs
resource "aws_vpc_security_group_ingress_rule" "ingress_to_efs" {
  security_group_id = aws_security_group.aws_my_security_group_efs_14.id
  ip_protocol       = "tcp"
  from_port         = 2049
  to_port           = 2049
  #Origen
  referenced_security_group_id = aws_security_group.aws_my_security_group_efs_instancias_14.id
}


#declaracion de los recursos de AWS

//resource "aws_instance" "mi_instancia_efs_taller" {
  //  ami           = var.ami_id         //AMI de Amazon Linux 2
  instance_type = var.Tipo_instancia //tipo de instancia

  security_groups = [aws_security_group.aws_my_security_group_efs_instancias_14.name] //grupos de seguridad para la instancia

  key_name = var.nombre_llave //nombre del par de claves para acceder a la instancia

  tags = {
    Name = "MiInstanciaEFS_Terraform - ${count.index + 1}"
  }

  vpc_security_group_ids = [aws_security_group.aws_my_security_group_efs_instancias_14.id] //ID del grupo de seguridad para la instancia

  count = var.cantidad_instancias //cantidad de instancias a crear  
}
*/