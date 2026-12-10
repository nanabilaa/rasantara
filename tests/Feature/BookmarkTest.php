<?php

use App\Models\FoodLog;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

beforeEach(function () {
    $this->user = User::factory()->create();
    $this->otherUser = User::factory()->create();
});

test('user can bookmark and list saved food logs', function () {
    $publicLog = FoodLog::factory()->for($this->otherUser)->create([
        'food_name' => 'Rendang Padang',
        'visibility' => 'public',
    ]);

    $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$publicLog->id}/bookmark")
        ->assertOk()
        ->assertJsonPath('bookmarked', true);

    $this->assertDatabaseHas('bookmarks', [
        'user_id' => $this->user->id,
        'food_log_id' => $publicLog->id,
    ]);

    $this->actingAs($this->user, 'sanctum')
        ->getJson('/api/bookmarks')
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $publicLog->id)
        ->assertJsonPath('data.0.is_bookmarked', true);
});

test('user can remove food log from bookmarks', function () {
    $publicLog = FoodLog::factory()->for($this->otherUser)->create([
        'visibility' => 'public',
    ]);

    $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$publicLog->id}/bookmark")
        ->assertOk();

    $this->actingAs($this->user, 'sanctum')
        ->deleteJson("/api/food-logs/{$publicLog->id}/bookmark")
        ->assertOk()
        ->assertJsonPath('bookmarked', false);

    $this->assertDatabaseMissing('bookmarks', [
        'user_id' => $this->user->id,
        'food_log_id' => $publicLog->id,
    ]);

    $this->actingAs($this->user, 'sanctum')
        ->getJson('/api/bookmarks')
        ->assertOk()
        ->assertJsonCount(0, 'data');
});

test('user cannot bookmark another users private food log', function () {
    $privateLog = FoodLog::factory()->for($this->otherUser)->create([
        'visibility' => 'private',
    ]);

    $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$privateLog->id}/bookmark")
        ->assertNotFound();
});
