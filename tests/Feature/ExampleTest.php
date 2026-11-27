<?php

namespace Tests\Feature;

test('unauthenticated user cannot access profile', function () {
    $response = $this->getJson('/api/me');

    $response->assertUnauthorized();
});
