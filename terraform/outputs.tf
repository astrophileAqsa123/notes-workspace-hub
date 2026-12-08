output "public_ip" {
  value = aws_instance.notes.public_ip
}
output "ansible_inventory_line" {
  value = "${aws_instance.notes.public_ip} ansible_user=ubuntu"
}
