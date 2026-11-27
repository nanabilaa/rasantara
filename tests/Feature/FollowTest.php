<?php

use App\Models\User;
use App\Notifications\ActivityNotification;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

beforeEach(function () {
    $this->user = User::factory()->create();
    $this->otherUser = User::factory()->create();
});

test('user can follow another user', function () {
    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/users/{$this->otherUser->id}/follow");

    $response->assertOk()
        ->assertJsonPath('following', true);

    $this->assertDatabaseHas('follows', [
        'follower_id' => $this->user->id,
        'followed_id' => $this->otherUser->id,
    ]);
});

test('user cannot follow themselves', function () {
    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/users/{$this->user->id}/follow");

    $response->assertUnprocessable();
});

test('duplicate follow does not create duplicate relationship', function () {
    $this->user->following()->attach($this->otherUser->id);

    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/users/{$this->otherUser->id}/follow");

    $response->assertOk()
        ->assertJsonPath('following', true);

    expect(
        $this->user->following()
            ->where('users.id', $this->otherUser->id)
            ->count()
    )->toBe(1);
});

test('user can unfollow another user', function () {
    $this->user->following()->attach($this->otherUser->id);

    $response = $this->actingAs($this->user, 'sanctum')
        ->deleteJson("/api/users/{$this->otherUser->id}/follow");

    $response->assertOk()
        ->assertJsonPath('following', false);

    $this->assertDatabaseMissing('follows', [
        'follower_id' => $this->user->id,
        'followed_id' => $this->otherUser->id,
    ]);
});

test('unfollowing a user who is not followed is safe', function () {
    $response = $this->actingAs($this->user, 'sanctum')
        ->deleteJson("/api/users/{$this->otherUser->id}/follow");

    $response->assertOk()
        ->assertJsonPath('following', false);
});

test('user can see their followers', function () {
    $this->otherUser->following()->attach($this->user->id);

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson("/api/users/{$this->user->id}/followers");

    $response->assertOk()
        ->assertJsonFragment([
            'id' => $this->otherUser->id,
            'username' => $this->otherUser->username,
        ]);
});

test('user can see their following list', function () {
    $this->user->following()->attach($this->otherUser->id);

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson("/api/users/{$this->user->id}/following");

    $response->assertOk()
        ->assertJsonFragment([
            'id' => $this->otherUser->id,
            'username' => $this->otherUser->username,
        ]);
});

test('unauthenticated user cannot follow another user', function () {
    $response = $this->postJson(
        "/api/users/{$this->otherUser->id}/follow"
    );

    $response->assertUnauthorized();
});

test('following a user creates notification for followed user', function () {
    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/users/{$this->otherUser->id}/follow");

    $response->assertOk();

    $this->assertDatabaseHas('notifications', [
        'notifiable_id' => $this->otherUser->id,
        'notifiable_type' => User::class,
        'type' => ActivityNotification::class,
    ]);
});

test('duplicate follow does not create duplicate notification', function () {
    $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/users/{$this->otherUser->id}/follow");

    $this->actingAs($this->user, 'sanctum')
        ->postJson("/api/users/{$this->otherUser->id}/follow");

    expect(
        $this->otherUser->notifications()
            ->where('type', ActivityNotification::class)
            ->count()
    )->toBe(1);
});
