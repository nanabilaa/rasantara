<?php

use App\Models\FoodLog;
use App\Models\Like;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

beforeEach(function () {
    $this->user = User::factory()->create();
    $this->owner = User::factory()->create();

    $this->foodLog = FoodLog::factory()
        ->for($this->owner)
        ->public()
        ->create();
});

test('user can like a public food log', function () {
    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$this->foodLog->id}/like");

    $response->assertOk()
        ->assertJson([
            'liked' => true,
            'likes_count' => 1,
        ]);

    $this->assertDatabaseHas('likes', [
        'user_id' => $this->user->id,
        'food_log_id' => $this->foodLog->id,
    ]);
});

test('user can unlike a food log', function () {
    Like::create([
        'user_id' => $this->user->id,
        'food_log_id' => $this->foodLog->id,
    ]);

    $response = $this->actingAs($this->user, 'sanctum')
        ->deleteJson("/api/food-logs/{$this->foodLog->id}/like");

    $response->assertOk()
        ->assertJson([
            'liked' => false,
            'likes_count' => 0,
        ]);

    $this->assertDatabaseMissing('likes', [
        'user_id' => $this->user->id,
        'food_log_id' => $this->foodLog->id,
    ]);
});

test('duplicate like does not increase count', function () {
    $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$this->foodLog->id}/like");

    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$this->foodLog->id}/like");

    $response->assertOk()
        ->assertJson([
            'liked' => true,
            'likes_count' => 1,
        ]);

    expect(
        Like::where('food_log_id', $this->foodLog->id)->count()
    )->toBe(1);
});

test('unlike without previous like is safe', function () {
    $response = $this->actingAs($this->user, 'sanctum')
        ->deleteJson("/api/food-logs/{$this->foodLog->id}/like");

    $response->assertOk()
        ->assertJson([
            'liked' => false,
            'likes_count' => 0,
        ]);
});

test('user cannot like private food log from another user', function () {
    $privateLog = FoodLog::factory()
        ->for($this->owner)
        ->private()
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$privateLog->id}/like");

    $response->assertNotFound();

    $this->assertDatabaseMissing('likes', [
        'user_id' => $this->user->id,
        'food_log_id' => $privateLog->id,
    ]);
});

test('user can like their own private food log', function () {
    $privateLog = FoodLog::factory()
        ->for($this->user)
        ->private()
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$privateLog->id}/like");

    $response->assertOk()
        ->assertJson([
            'liked' => true,
            'likes_count' => 1,
        ]);
});

test('unauthenticated user cannot like food log', function () {
    $response = $this->postJson(
        "/api/food-logs/{$this->foodLog->id}/like"
    );

    $response->assertUnauthorized();
});

test('like count reflects multiple users', function () {
    $anotherUser = User::factory()->create();

    $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$this->foodLog->id}/like");

    $response = $this->actingAs($anotherUser, 'sanctum')
        ->postJson("/api/food-logs/{$this->foodLog->id}/like");

    $response->assertOk()
        ->assertJson([
            'liked' => true,
            'likes_count' => 2,
        ]);
});

test('liking a food log creates notification for its owner', function () {
    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$this->foodLog->id}/like");

    $response->assertOk();

    $this->assertDatabaseHas('notifications', [
        'notifiable_id' => $this->owner->id,
        'notifiable_type' => User::class,
        'type' => \App\Notifications\ActivityNotification::class,
    ]);
});

test('duplicate like does not create duplicate notification', function () {
    $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$this->foodLog->id}/like");

    $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/food-logs/{$this->foodLog->id}/like");

    expect(
        $this->owner->notifications()
            ->where('type', \App\Notifications\ActivityNotification::class)
            ->count()
    )->toBe(1);
});
