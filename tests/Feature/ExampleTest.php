<?php

namespace Tests\Feature;

use Tests\TestCase;

test('unauthenticated user cannot access profile', function () {
    $response = $this->getJson('/api/me');

    $response->assertUnauthorized();
});
