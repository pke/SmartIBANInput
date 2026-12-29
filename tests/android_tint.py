"""Check the foreground demo on a device with adb and Pillow, using sample data only."""
import io
import re
import subprocess
import sys
import xml.etree.ElementTree as ET
from PIL import Image

def adb(*args):
    return subprocess.check_output(['adb', *args])

xml = adb('exec-out', 'uiautomator', 'dump', '/dev/tty')
nodes = list(ET.fromstring(xml[:xml.index(b'</hierarchy>') + len('</hierarchy>')]).iter('node'))
assert any(n.get('package') in ('app.dudesoft.smartiban.demo', 'app.dudesoft.smartiban.compose') for n in nodes)
field = next((n for n in nodes if n.get('class').endswith('EditText')), None)
panel = next(n for n in nodes if 'Ohne Leerzeichen' in n.get('text'))
# A Compose AndroidView may merge the field's accessibility node.
value = (field.get('text') if field is not None else nodes[nodes.index(panel)+1].get('text')).replace(' ', '')
assert value in ('GB82WEST12345698765432', 'GB82WEST12345698765433', 'DE89370400440532013000', '', 'GB82WEST…', 'IBAN', '—')
valid = value in ('GB82WEST12345698765432', 'DE89370400440532013000')
expected = 'green' if valid else 'red' if value == 'GB82WEST12345698765433' else 'neutral'
if len(sys.argv) > 1:
    assert expected == sys.argv[1], (expected, sys.argv[1])
if expected == 'red':
    assert any('Prüfsumme falsch' in n.get('text') for n in nodes)
image = Image.open(io.BytesIO(adb('exec-out', 'screencap', '-p'))).convert('RGB')
if field is not None:
    left, top, right, bottom = map(int, re.findall(r'\d+', field.get('bounds')))
else:
    heading = next(n for n in nodes if n.get('text') == 'IBAN prüfen')
    status = next(n for n in nodes if n.get('text').startswith(('Prüfsumme', 'Unvollständig')))
    left, _, _, top = map(int, re.findall(r'\d+', heading.get('bounds')))
    bottom = int(re.findall(r'\d+', status.get('bounds'))[1])
    right = image.width - left
_, y1, _, y2 = map(int, re.findall(r'\d+', panel.get('bounds')))
# Check a quiet area away from text, strokes and the caret.
x = right - (right-left)//12
for name, y in [('input', (top+bottom)//2), ('output', (y1+y2)//2)]:
    r,g,b = image.getpixel((x, y))
    green = g-r >= 20 and g-b >= 12
    red = r-g >= 20 and r-b >= 12
    actual = 'green' if green else 'red' if red else 'neutral'
    print(name, (r,g,b), actual, 'expected:', expected)
    assert actual == expected, name
