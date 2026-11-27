<?php

use App\Models\Comment;
use App\Models\FoodLog;
use App\Models\User;
use Laravel\Sanctum\Sanctum;

test('user can add comment to public food log', function () {
    $user = User::factory()->create();
    $foodLog = FoodLog::factory()->public()->create();

    Sanctum::actingAs($user);

    $this->postJson("/api/food-logs/{$foodLog->id}/comments", [
        'content' => 'Makanannya enak!',
    ])->assertCreated()
        ->assertJsonPath('data.content', 'Makanannya enak!');
});

test('user can view comments on public food log', function () {
    $user = User::factory()->create();
    $foodLog = FoodLog::factory()->public()->create();

    Comment::factory()->for($foodLog)->for($user)->create();

    Sanctum::actingAs($user);

    $this->getJson("/api/food-logs/{$foodLog->id}/comments")
        ->assertOk();
});

test('user can update own comment', function () {
    $user = User::factory()->create();
    $foodLog = FoodLog::factory()->public()->create();

    $comment = Comment::factory()
        ->for($foodLog)
        ->for($user)
        ->create();

    Sanctum::actingAs($user);

    $this->putJson("/api/comments/{$comment->id}", [
        'content' => 'Komentar diperbarui.',
    ])->assertOk()
        ->assertJsonPath('data.content', 'Komentar diperbarui.');
});

test('user cannot update another users comment', function () {
    $owner = User::factory()->create();
    $other = User::factory()->create();
    $foodLog = FoodLog::factory()->public()->create();

    $comment = Comment::factory()
        ->for($foodLog)
        ->for($owner)
        ->create();

    Sanctum::actingAs($other);

    $this->putJson("/api/comments/{$comment->id}", [
        'content' => 'Mencoba mengubah.',
    ])->assertForbidden();
});

test('user can delete own comment', function () {
    $user = User::factory()->create();
    $foodLog = FoodLog::factory()->public()->create();

    $comment = Comment::factory()
        ->for($foodLog)
        ->for($user)
        ->create();

    Sanctum::actingAs($user);

    $this->deleteJson("/api/comments/{$comment->id}")
        ->assertOk();

    $this->assertDatabaseMissing('comments', [
        'id' => $comment->id,
    ]);
});

test('user cannot delete another users comment', function () {
    $owner = User::factory()->create();
    $other = User::factory()->create();
    $foodLog = FoodLog::factory()->public()->create();

    $comment = Comment::factory()
        ->for($foodLog)
        ->for($owner)
        ->create();

    Sanctum::actingAs($other);

    $this->deleteJson("/api/comments/{$comment->id}")
        ->assertForbidden();
});

test('user cannot comment on another users private food log', function () {
    $user = User::factory()->create();
    $foodLog = FoodLog::factory()->private()->create();

    Sanctum::actingAs($user);

    $this->postJson("/api/food-logs/{$foodLog->id}/comments", [
        'content' => 'Komentar rahasia.',
    ])->assertNotFound();
});

test('unauthenticated user cannot comment', function () {
    $foodLog = FoodLog::factory()->public()->create();

    $this->postJson("/api/food-logs/{$foodLog->id}/comments", [
        'content' => 'Komentar.',
    ])->assertUnauthorized();
});

test('commenting on a food log creates notification for its owner', function () {
    $owner = User::factory()->create();
    $commenter = User::factory()->create();

    $foodLog = FoodLog::factory()
        ->for($owner)
        ->public()
        ->create();

    Sanctum::actingAs($commenter);

    $this->postJson("/api/food-logs/{$foodLog->id}/comments", [
        'content' => 'Makanannya enak!',
    ])->assertCreated();

    $this->assertDatabaseHas('notifications', [
        'notifiable_id' => $owner->id,
        'notifiable_type' => User::class,
        'type' => \App\Notifications\ActivityNotification::class,
    ]);
});

test('commenting on own food log does not create notification', function () {
    $user = User::factory()->create();

    $foodLog = FoodLog::factory()
        ->for($user)
        ->public()
        ->create();

    Sanctum::actingAs($user);

    $this->postJson("/api/food-logs/{$foodLog->id}/comments", [
        'content' => 'Catatan untuk diri sendiri.',
    ])->assertCreated();

    expect($user->notifications()->count())->toBe(0);
});
