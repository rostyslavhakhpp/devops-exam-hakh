#!/bin/bash
echo "=== ПОЧАТОК CI/CD КОНВЕЄРА ==="

DOCKER_USER="gashikros"

echo "1. Створення Docker-образів (Завдання 3)..."
rm -rf devops-exam-pt2
git clone https://github.com/YulianSalo/devops-exam-pt2.git
cd devops-exam-pt2

git checkout develop
sudo docker build -t $DOCKER_USER/devops-exam:develop .
sudo docker push $DOCKER_USER/devops-exam:develop

git checkout tags/1.0.0
sudo docker build -t $DOCKER_USER/devops-exam:1.0.0 .
sudo docker push $DOCKER_USER/devops-exam:1.0.0
cd ..

echo "2. Запуск Terraform (Завдання 1)..."
cd terraform
terraform init
terraform apply -auto-approve

echo "3. Очікування готовності сервера..."
sleep 30

echo "4. Запуск Ansible (Завдання 2 та 3)..."
cd ../ansible
ansible-playbook playbook.yml

echo "=== ЕКЗАМЕН УСПІШНО СКЛАДЕНО! ==="
