<?php
declare(strict_types=1);

function expect(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "FAIL $what\n");
        exit(1);
    }
}

$ticket = ticket_open('Printer is down');
expect($ticket instanceof Ticket, 'class');
expect($ticket->title === 'Printer is down' && $ticket->priority === 1, 'values');

$next = $ticket->followUp();
expect($next !== $ticket && $next->priority === 2, 'new object');
expect($next->title === 'Follow-up: Printer is down', 'title');
expect($ticket->priority === 1, 'original untouched');
expect($next->followUp()->followUp()->priority === 3, 'capped');

try {
    ticket_open('  ');
    expect(false, 'empty title accepted');
} catch (Exception $error) {
}

// produced objects are released like any other PHP object
$weak = WeakReference::create(ticket_open('temporary'));
expect($weak->get() === null, 'no leaked reference');

$before = memory_get_usage();
for ($i = 0; $i < 20000; $i++) {
    ticket_open('load')->followUp();
}
expect(memory_get_usage() - $before < 65536, 'stable memory');

echo "PASS support-tickets sample\n";
