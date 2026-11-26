Vagrant.configure("2") do |config|
  config.vm.box = "ubuntu/jammy64"
  config.vm.box_version = "20241002.0.0"
  config.vm.hostname = "devops-cicd"
  config.vm.boot_timeout = 900   # 15 minutes : le premier démarrage peut être lent

  # Toutes les interfaces web sont accessibles depuis Windows sur cette IP
  config.vm.network "private_network", ip: "192.168.56.20"

  config.vm.provider "virtualbox" do |vb|
    vb.name = "devops-cicd"
    vb.memory = 8192
    vb.cpus = 4
  end

  config.vm.provision "shell", path: "scripts/provision.sh"
end
