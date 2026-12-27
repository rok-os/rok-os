# Security policy

Please report vulnerabilities privately: use GitHub's "Report a vulnerability" (Security tab) on this repository. Do not open a public issue.

We answer within 7 days. Fixes ship as a new signed image; users get them with the next update and can roll back if anything breaks.

Scope: everything this repository adds to the image (build scripts, `system_files/`, `rok/` tools, CI). Issues in Bazzite, Fedora or upstream packages are forwarded to those projects.

Images are signed with cosign; the public key is `cosign.pub` in this repository. The private key exists only in GitHub Actions secrets.
