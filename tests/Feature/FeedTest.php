<?php
use App\Models\FoodLog;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

beforeEach(function () {
    $this->user = User::factory()->create();
    $this->followedUser = User::factory()->create();
    $this->stranger = User::factory()->create();

    $this->user->following()->attach($this->followedUser->id);
});

test('feed shows own and followed users public food logs', function () {
    $ownLog = FoodLog::factory()
        ->for($this->user)
        ->public()
        ->create();

    $followedLog = FoodLog::factory()
        ->for($this->followedUser)
        ->public()
        ->create();

    FoodLog::factory()
        ->for($this->stranger)
        ->public()
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson('/api/feed');

    $response->assertOk()
        ->assertJsonFragment(['id' => $ownLog->id])
        ->assertJsonFragment(['id' => $followedLog->id]);
    
    $response->assertJsonMissing([
        'id' => $this->stranger->foodLogs()->first()->id,
    ]);
});

test('feed does not show private food logs', function () {
    $privateLog = FoodLog::factory()
        ->for($this->followedUser)
        ->private()
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson('/api/feed');

    $response->assertOk()
        ->assertJsonMissing([
            'id' => $privateLog->id,
        ]);
});

test('explore shows public food logs from all users', function () {
    $ownLog = FoodLog::factory()
        ->for($this->user)
        ->public()
        ->create();

    $strangerLog = FoodLog::factory()
        ->for($this->stranger)
        ->public()
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson('/api/explore/food-logs');

    $response->assertOk()
        ->assertJsonFragment(['id' => $ownLog->id])
        ->assertJsonFragment(['id' => $strangerLog->id]);
});

test('explore does not show private food logs', function () {
    $privateLog = FoodLog::factory()
        ->for($this->stranger)
        ->private()
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson('/api/explore/food-logs');

    $response->assertOk()
        ->assertJsonMissing([
            'id' => $privateLog->id,
        ]);
});

test('feed requires authentication', function () {
    $response = $this->getJson('/api/feed');

    $response->assertUnauthorized();
});

test('explore requires authentication', function () {
    $response = $this->getJson('/api/explore/food-logs');

    $response->assertUnauthorized();
});

test('feed uses pagination', function () {
    FoodLog::factory()
        ->count(12)
        ->for($this->user)
        ->public()
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson('/api/feed');

    $response->assertOk()
        ->assertJsonPath('meta.per_page', 10);
});
