<?php


use App\Models\User;
use App\Models\FoodLog;
use Laravel\Sanctum\Sanctum;

test('user can search users by name', function () {
    $user = User::factory()->create([
        'name' => 'Nabila Kartika',
        'username' => 'nabila_kartika',
    ]);

    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/search/users?q=Nabila')
        ->assertOk()
        ->assertJsonFragment([
            'username' => 'nabila_kartika',
        ]);
});

test('user can search users by username', function () {
    User::factory()->create([
        'name' => 'Nabila Kartika',
        'username' => 'nabila_kartika',
    ]);

    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/search/users?q=nabila_kartika')
        ->assertOk()
        ->assertJsonFragment([
            'username' => 'nabila_kartika',
        ]);
});

test('user can search public food logs by food name', function () {
    $owner = User::factory()->create();

    FoodLog::factory()->for($owner)->public()->create([
        'food_name' => 'Soto Kudus',
    ]);

    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/search/food-logs?q=Soto')
        ->assertOk()
        ->assertJsonFragment([
            'food_name' => 'Soto Kudus',
        ]);
});

test('user can search public food logs by place name', function () {
    $owner = User::factory()->create();

    FoodLog::factory()->for($owner)->public()->create([
        'place_name' => 'Warung Nusantara',
    ]);

    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/search/food-logs?q=Nusantara')
        ->assertOk()
        ->assertJsonFragment([
            'place_name' => 'Warung Nusantara',
        ]);
});

test('search does not show private food logs', function () {
    $owner = User::factory()->create();

    FoodLog::factory()->for($owner)->private()->create([
        'food_name' => 'Soto Rahasia',
    ]);

    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/search/food-logs?q=Soto')
        ->assertOk()
        ->assertJsonMissing([
            'food_name' => 'Soto Rahasia',
        ]);
});

test('search requires authentication', function () {
    $this->getJson('/api/search/users?q=Nabila')
        ->assertUnauthorized();

    $this->getJson('/api/search/food-logs?q=Soto')
        ->assertUnauthorized();
});

test('search rejects missing keyword', function () {
    Sanctum::actingAs(User::factory()->create());

    $this->getJson('/api/search/users')
        ->assertUnprocessable();

    $this->getJson('/api/search/food-logs')
        ->assertUnprocessable();
});
