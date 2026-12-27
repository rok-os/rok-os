# TEST ISO ONLY (rok-os-TEST.iso, Hyper-V test VM): erases the first disk and installs ROK OS
# without clicks, then adds the test access of tools/vmtest (tester user, ssh for the build key,
# updates from the local registry through `ssh -R 5000:localhost:5000`). Never on a release ISO.
%include /usr/share/anaconda/interactive-defaults.ks
lang en_US.UTF-8
keyboard us
timezone Europe/Bucharest --utc
zerombr
clearpart --all --initlabel --disklabel=gpt
autopart --type=btrfs
rootpw --lock
user --name=tester --password=tester --plaintext --groups=wheel
reboot

%post --log=/root/rok-test-access.log
mkdir -p -m 700 /root/.ssh
echo 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDB4Hb2Y8ZEK1/w7UHBiTYKYmJQKW7+vV+X5Dh1Wnfp1 rok-os-build' >/root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys
firewall-offline-cmd --zone=rok --add-service=ssh || true
systemctl enable sshd.service
mkdir -p /etc/containers/registries.conf.d
printf '[[registry]]\nlocation = "localhost:5000"\ninsecure = true\n' >/etc/containers/registries.conf.d/50-rok-test.conf
bootc switch --mutate-in-place --transport registry localhost:5000/rok-os:testing
%end
