<?php
// PasSocket talks to a TCP server
declare(strict_types=1);
require __DIR__ . '/assert.php';

$server = stream_socket_server("tcp://127.0.0.1:0");
$port = (int) substr(strrchr(stream_socket_get_name($server, false), ":"), 1);
$client = new PasSocket("127.0.0.1", $port);
$peer = stream_socket_accept($server, 5);
same(4, $client->write("ping"));
same("ping", fread($peer, 4));
fwrite($peer, "pong");
same("pong", $client->read(4));
$client->close();
same("", fread($peer, 1));
same(true, feof($peer));
throwsMessage("out of range", fn() => new PasSocket("127.0.0.1", 0));
