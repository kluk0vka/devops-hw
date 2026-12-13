import random
import time
from urllib.error import HTTPError
from urllib.request import urlopen

for _ in range(120):
    path = random.choice(["", "", "cats/1", "cats/2", "cats/3", "cats/99"])
    try:
        with urlopen("http://localhost:8000/" + path, timeout=3) as response:
            response.read()
    except HTTPError as error:
        if error.code != 404:
            raise
    time.sleep(random.uniform(.2, 1))
