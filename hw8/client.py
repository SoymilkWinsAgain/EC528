import argparse
import random
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from http.client import HTTPConnection, HTTPException


def send_request(number, args):
    path = f"/pages/{random.randint(0, args.index)}.html"
    start = datetime.now(timezone.utc)
    headers = {
        "X-country": args.country or random.choice(["Canada", "Japan", "Iran"]),
        "X-client-IP": f"192.0.2.{random.randint(1, 254)}",
        "X-gender": random.choice(["Female", "Male"]),
        "X-age": random.choice(["17-25", "26-35", "36-45"]),
        "X-income": random.choice(["20k-40k", "40k-60k", "60k-100k"]),
        "X-time": start.strftime("%Y-%m-%d %H:%M:%S"),
    }

    conn = HTTPConnection(args.host, args.port, timeout=3)
    try:
        conn.request("GET", path, headers=headers)
        response = conn.getresponse()
        zone = response.getheader("X-Zone", "-")
        response.read()
        result = f"status={response.status} zone={zone}"
    except (OSError, HTTPException) as error:
        result = f"ERROR {type(error).__name__}: {error}"
    finally:
        conn.close()

    end = datetime.now(timezone.utc)
    print(
        f"#{number} {path} start={start.isoformat(timespec='milliseconds')} "
        f"end={end.isoformat(timespec='milliseconds')} {result}",
        flush=True,
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("host", help="Server IP or hostname")
    parser.add_argument("-p", "--port", type=int, default=8080)
    parser.add_argument("-n", "--count", type=int, default=10)
    parser.add_argument("-i", "--index", type=int, default=9)
    parser.add_argument("--country")
    args = parser.parse_args()

    with ThreadPoolExecutor(max_workers=4) as pool:
        for number in range(1, args.count + 1):
            pool.submit(send_request, number, args)
            if number < args.count:
                time.sleep(1)