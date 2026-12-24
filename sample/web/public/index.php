<?php
session_start();

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $_SESSION['name'] = (string)($_POST['name'] ?? '');
    setcookie('last_visit', date('c'), ['httponly' => true, 'samesite' => 'Lax']);
    header('Location: /?saved=1', true, 303);
    exit;
}

$escape = fn (string $text): string => htmlspecialchars($text, ENT_QUOTES, 'UTF-8');
?>
<!doctype html>
<meta charset="utf-8">
<title>Embedded PHP</title>
<p>Hello, <?= $escape($_SESSION['name'] ?? 'stranger') ?>.</p>
<p>Saved: <?= isset($_GET['saved']) ? 'yes' : 'no' ?>.
   Last visit cookie: <?= $escape((string)($_COOKIE['last_visit'] ?? 'none')) ?></p>
<form method="post">
  <input name="name" placeholder="Your name">
  <button>Save</button>
</form>
