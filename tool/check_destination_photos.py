import concurrent.futures
import json
import urllib.request
from pathlib import Path

catalog = json.loads(Path('backend/destination-photos.json').read_text(encoding='utf-8'))

def check(item):
    name, photo = item
    request = urllib.request.Request(photo['url'], method='HEAD', headers={'User-Agent': 'TravelMatePhotoValidation/1.0'})
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            return {'destination': name, 'source': photo['source'], 'url': photo['url'], 'resolvedUrl': response.url,
                    'status': response.status, 'contentType': response.headers.get('Content-Type', '')}
    except Exception as error:
        return {'destination': name, 'url': photo['url'], 'error': str(error)}

with concurrent.futures.ThreadPoolExecutor(max_workers=6) as executor:
    results = list(executor.map(check, [(name, photo) for name, photos in catalog.items() for photo in photos]))
Path('tool/destination_photo_validation.json').write_text(json.dumps(results, indent=2), encoding='utf-8')
failures = [r for r in results if r.get('status') != 200 or not r.get('contentType', '').startswith('image/')]
print(f'{len(results) - len(failures)}/{len(results)} photo endpoints returned an image.')
for failure in failures:
    print(json.dumps(failure))
