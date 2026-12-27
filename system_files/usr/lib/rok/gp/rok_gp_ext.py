# ROK OS Group Policy client-side extension for samba-gpupdate.
#
# Reads the "ROK OS" administrative template settings (usr/share/rok/admx/rok-os.admx) from each
# GPO's MACHINE/Registry.pol, key Software\Policies\ROK OS, and keeps one JSON file per GPO in
# /var/lib/rok/gpo/policies/<GPO GUID>.json. /usr/libexec/rok/rok-policy-apply merges them and
# makes the PC match (programs, SSH, virus protection, USB storage). Deleted or unlinked GPOs
# lose their file, so their settings are undone at the next refresh, as on Windows.
# Registered by /usr/libexec/rok/rok-gpupdate (samba.gp.gpclass.register_gp_extension).
import json
import os

from samba.gp.gpclass import gp_pol_ext
from samba.gp.util.logging import log

ROK_KEY = 'Software\\Policies\\ROK OS'
STORE = '/var/lib/rok/gpo/policies'


def _data(e):
    d = e.data
    if isinstance(d, bytes):
        d = d.decode('utf-16-le', errors='ignore')
    if isinstance(d, str):
        d = d.rstrip('\x00')
    return d


def rok_settings(entries):
    """Registry.pol entries under Software\\ROK OS -> {"Sub\\Key": {value name: data}}."""
    out = {}
    for e in entries:
        key = e.keyname
        if not (key == ROK_KEY or key.startswith(ROK_KEY + '\\')):
            continue
        name = e.valuename or ''
        if name.startswith('**'):  # **del. / **delvals. markers: the key is rewritten whole
            continue
        sub = key[len(ROK_KEY):].lstrip('\\') or '.'
        out.setdefault(sub, {})[name] = _data(e)
    return out


class rok_gp_ext(gp_pol_ext):
    def __str__(self):
        return 'ROK OS'

    def _path(self, guid):
        return os.path.join(STORE, guid.strip('{}').upper() + '.json')

    def process_group_policy(self, deleted_gpo_list, changed_gpo_list):
        os.makedirs(STORE, mode=0o755, exist_ok=True)
        # A GPO that no longer applies (deleted, unlinked, filtered out): forget its ROK OS settings,
        # whatever Samba's log recorded for it.
        for guid, _settings in deleted_gpo_list:
            try:
                os.unlink(self._path(guid))
                log.info('ROK OS: removed settings of deleted GPO', guid)
            except FileNotFoundError:
                pass
            self.cache_remove_attribute(guid, 'settings')
        for gpo in changed_gpo_list:
            if not gpo.file_sys_path:
                continue
            pol = self.parse(os.path.join(gpo.file_sys_path, 'MACHINE/Registry.pol'))
            settings = rok_settings(pol.entries) if pol else {}
            path = self._path(gpo.name)
            if not settings:
                if os.path.exists(path):
                    os.unlink(path)
                    self.cache_remove_attribute(gpo.name, 'settings')
                continue
            tmp = path + '.tmp'
            with open(tmp, 'w') as f:
                json.dump({'gpo': gpo.name, 'name': getattr(gpo, 'display_name', ''), 'settings': settings},
                          f, indent=1, sort_keys=True)
            os.replace(tmp, path)
            # Recorded in Samba's GPO log, so the GPO shows up in deleted_gpo_list when it goes away.
            self.cache_add_attribute(gpo.name, 'settings', 'stored')
            log.info('ROK OS: stored settings of GPO', gpo.name)

    def rsop(self, gpo):
        output = {}
        if gpo.file_sys_path:
            pol = self.parse(os.path.join(gpo.file_sys_path, 'MACHINE/Registry.pol'))
            if pol:
                for sub, values in rok_settings(pol.entries).items():
                    for k, v in values.items():
                        output['%s\\%s' % (sub, k)] = v
        return output
