"""The explicit time-page domain must resolve every label in Turkish."""
import gettext
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class TimeTranslationTests(unittest.TestCase):
    @unittest.skipUnless(shutil.which('msgfmt'), 'msgfmt is required')
    def test_time_labels_resolve_from_the_installed_domain(self):
        qml=(ROOT/'ro/plasma-setup/modules/time/contents/ui/main.qml').read_text()
        labels=set(re.findall(r'i18nd\("plasma-setup-time", "([^"]+)"\)', qml))
        self.assertTrue(labels)
        self.assertNotRegex(qml, r'\bi18n\(')
        with tempfile.TemporaryDirectory() as tmp:
            catalog=Path(tmp)/'tr/LC_MESSAGES/plasma-setup-time.mo'
            catalog.parent.mkdir(parents=True)
            subprocess.run(['msgfmt','--check','-o',str(catalog),
                            str(ROOT/'ro/plasma-setup/po/tr/plasma-setup-time.po')],check=True)
            translated=gettext.translation('plasma-setup-time',tmp,languages=['tr'])
            for text in labels:
                self.assertNotEqual(translated.gettext(text), text, text)
            self.assertEqual(translated.gettext('Back'), 'Geri')


if __name__ == '__main__':
    unittest.main()
