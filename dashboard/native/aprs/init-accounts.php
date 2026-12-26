<?php
declare(strict_types=1);

$en = getenv('XLX_UI_LANG') === 'en';
$say = static fn(string $pt, string $english): string => $en ? $english : $pt;

if (PHP_SAPI !== 'cli') {
    fwrite(STDERR, $say("[ERRO] Somente CLI.\n", "[ERROR] CLI only.\n"));
    exit(2);
}

$dbPath = $argv[1] ?? '';
$adminCall = strtoupper(trim($argv[2] ?? ''));
$credentialPath = $argv[3] ?? '';

if ($dbPath === '') {
    fwrite(STDERR, $say("[ERRO] Caminho do banco ausente.\n", "[ERROR] Database path missing.\n"));
    exit(2);
}

if ($adminCall !== '' && !preg_match('/^(?=[A-Z0-9]*[0-9])[A-Z0-9]{3,8}$/D', $adminCall)) {
    fwrite(STDERR, $say("[ERRO] Indicativo administrativo inválido.\n", "[ERROR] Invalid admin callsign.\n"));
    exit(2);
}

$dir = dirname($dbPath);
if (!is_dir($dir) && !mkdir($dir, 0750, true) && !is_dir($dir)) {
    fwrite(STDERR, $say("[ERRO] Não foi possível criar $dir.\n", "[ERROR] Could not create $dir.\n"));
    exit(2);
}

$pdo = new PDO(
    'sqlite:' . $dbPath,
    null,
    null,
    [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    ]
);

$pdo->exec('PRAGMA foreign_keys=ON');
$pdo->exec('PRAGMA journal_mode=WAL');
$pdo->exec('PRAGMA synchronous=NORMAL');

$pdo->exec(<<<'SQL'
CREATE TABLE IF NOT EXISTS accounts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    callsign TEXT NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('ADMIN','COLLABORATOR','USER')),
    status TEXT NOT NULL CHECK (status IN ('ACTIVE','BLOCKED')),
    birth_day INTEGER,
    birth_month INTEGER,
    birthday_consent_at TEXT,
    auth_version INTEGER NOT NULL DEFAULT 1,
    reset_count INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    password_changed_at TEXT,
    created_by TEXT,
    last_login_at TEXT
);

CREATE TABLE IF NOT EXISTS remember_tokens (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id INTEGER NOT NULL,
    selector TEXT NOT NULL UNIQUE,
    token_hash TEXT NOT NULL,
    created_at TEXT NOT NULL,
    expires_at TEXT NOT NULL,
    FOREIGN KEY (user_id) REFERENCES accounts(id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_remember_tokens_user
ON remember_tokens(user_id);

CREATE INDEX IF NOT EXISTS idx_remember_tokens_expires
ON remember_tokens(expires_at);

CREATE TABLE IF NOT EXISTS audit_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    ts TEXT NOT NULL,
    actor_callsign TEXT NOT NULL,
    actor_role TEXT NOT NULL,
    action TEXT NOT NULL,
    target_callsign TEXT,
    detail TEXT NOT NULL DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS idx_audit_log_ts
ON audit_log(ts DESC);
SQL);

if ($adminCall !== '') {
    $stmt = $pdo->prepare('SELECT id FROM accounts WHERE callsign=? LIMIT 1');
    $stmt->execute([$adminCall]);
    $existing = $stmt->fetch();

    if (!$existing) {
        if ($credentialPath === '') {
            fwrite(STDERR, $say("[ERRO] Caminho para credencial inicial ausente.\n", "[ERROR] Initial credential path missing.\n"));
            exit(2);
        }

        $password = rtrim(strtr(base64_encode(random_bytes(18)), '+/', '-_'), '=');
        $hash = password_hash($password, PASSWORD_DEFAULT);
        $now = gmdate('Y-m-d\TH:i:s\Z');

        $insert = $pdo->prepare(
            'INSERT INTO accounts(
                callsign,password_hash,role,status,
                birth_day,birth_month,birthday_consent_at,
                auth_version,reset_count,created_at,updated_at,
                password_changed_at,created_by,last_login_at
             ) VALUES(?,?,"ADMIN","ACTIVE",NULL,NULL,NULL,1,0,?,?,?,"INSTALLER",NULL)'
        );

        $insert->execute([$adminCall, $hash, $now, $now, $now]);

        $contents =
            $say("XLX APRS/D-PRS — CREDENCIAL ADMINISTRATIVA INICIAL\n", "XLX APRS/D-PRS — INITIAL ADMIN CREDENTIAL\n") .
            $say("Indicativo", "Callsign") . ": {$adminCall}\n" .
            $say("Senha", "Password") . ": {$password}\n" .
            $say("Gerada em", "Generated at") . ": {$now}\n" .
            $say("Troque a senha pelo painel após o primeiro acesso.\n", "Change the password in the dashboard after the first login.\n");

        if (file_put_contents($credentialPath, $contents, LOCK_EX) === false) {
            fwrite(STDERR, $say("[ERRO] Não foi possível gravar a credencial inicial.\n", "[ERROR] Could not write the initial credential.\n"));
            exit(2);
        }

        chmod($credentialPath, 0600);
        fwrite(STDOUT, $say("[OK] ADMIN criado; credencial salva localmente em {$credentialPath}\n", "[OK] ADMIN created; credential saved locally in {$credentialPath}\n"));
    } else {
        fwrite(STDOUT, $say("[OK] ADMIN/conta já existe; nenhuma credencial foi alterada.\n", "[OK] ADMIN/account already exists; no credential was changed.\n"));
    }
}

$check = $pdo->query('PRAGMA integrity_check')->fetchColumn();
if ($check !== 'ok') {
    fwrite(STDERR, $say("[ERRO] SQLite integrity_check falhou.\n", "[ERROR] SQLite integrity_check failed.\n"));
    exit(2);
}

fwrite(STDOUT, $say("[OK] Banco de contas inicializado e íntegro.\n", "[OK] Accounts database initialized and intact.\n"));
