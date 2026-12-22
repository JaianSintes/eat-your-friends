import socket
import time
import unittest

from lib.latency import HOST, LatencyRelay


class Latency(unittest.TestCase):
    def test_the_answer_takes_the_round_trip(self) -> None:
        with (
            socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as game,
            socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as client,
        ):
            game.bind((HOST, 0))
            for item in (game, client):
                item.settimeout(2.0)
            relay = LatencyRelay(game.getsockname()[1], round_trip=0.1)
            relay.start()
            start = time.perf_counter()
            client.sendto(b"hello", (HOST, relay.port))
            data, sender = game.recvfrom(100)
            game.sendto(data + b"!", sender)
            answer = client.recv(100)
            elapsed = time.perf_counter() - start
            relay.stop()
        self.assertEqual(answer, b"hello!")
        self.assertGreaterEqual(elapsed, 0.1)
        self.assertLess(elapsed, 0.3)
