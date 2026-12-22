"""Slow network inside one PC: a UDP relay that delays every packet between two ports."""

from __future__ import annotations

import heapq
import itertools
import random
import selectors
import socket
import threading
import time

HOST = "127.0.0.1"
MAX_PACKET = 65535
# Shorter than the pace of the game (33 ms), so that it hardly adds a delay of its own.
PACE = 0.001


class LatencyRelay(threading.Thread):
    """Clients connect to `port`; everything reaches the game host `delay` seconds later."""

    def __init__(self, target: int, round_trip: float, jitter: float = 0.0, seed: int = 1) -> None:
        super().__init__(daemon=True)
        self.target = (HOST, target)
        self.delay = round_trip / 2.0
        self.jitter = jitter
        self.random = random.Random(seed)
        self.front = self._socket()
        self.port = int(self.front.getsockname()[1])
        self.selector = selectors.DefaultSelector()
        self.selector.register(self.front, selectors.EVENT_READ, None)
        # One socket for each client: the host tells them apart by their port.
        self.backs: dict[tuple[str, int], socket.socket] = {}
        self.waiting: list[tuple[float, int, socket.socket, bytes, tuple[str, int]]] = []
        self.order = itertools.count()
        self.finished = threading.Event()

    @staticmethod
    def _socket() -> socket.socket:
        new = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        new.bind((HOST, 0))
        new.setblocking(False)
        return new

    def _back(self, client: tuple[str, int]) -> socket.socket:
        if client not in self.backs:
            self.backs[client] = self._socket()
            self.selector.register(self.backs[client], selectors.EVENT_READ, client)
        return self.backs[client]

    def _receive(self, source: socket.socket, client: tuple[str, int] | None) -> None:
        while True:
            try:
                data, sender = source.recvfrom(MAX_PACKET)
            except BlockingIOError:
                return
            except ConnectionResetError:
                continue  # Windows: the other side has closed its port.
            due = time.perf_counter() + self.delay + self.random.uniform(0.0, self.jitter)
            route = (self._back(sender), self.target) if client is None else (self.front, client)
            heapq.heappush(self.waiting, (due, next(self.order), route[0], data, route[1]))

    def run(self) -> None:
        while not self.finished.is_set():
            for key, _ in self.selector.select(0):
                self._receive(key.fileobj, key.data)
            now = time.perf_counter()
            while self.waiting and self.waiting[0][0] <= now:
                _, _, sender, data, target = heapq.heappop(self.waiting)
                sender.sendto(data, target)
            time.sleep(PACE)
        for item in (self.front, *self.backs.values()):
            item.close()

    def stop(self) -> None:
        self.finished.set()
        self.join()
