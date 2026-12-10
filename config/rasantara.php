<?php

return [
    // Comma-separated, lowercase email allowlist. Empty means registration is closed.
    'allowed_registration_emails' => array_values(array_filter(array_map(
        static fn (string $email): string => strtolower(trim($email)),
        explode(',', (string) env('RASANTARA_ALLOWED_EMAILS', ''))
    ))),
];
