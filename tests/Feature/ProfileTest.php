<?php

use App\Models\FoodLog;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

uses(RefreshDatabase::class);

beforeEach(function () {
    Storage::fake('local');
    $this->user = User::factory()->create([
        'name' => 'Nabila Putri',
        'username' => 'nabilaputri',
    ]);
});

test('user can update name, username, bio, and upload avatar', function () {
    $avatar = UploadedFile::fake()->image('avatar.jpg', 200, 200);

    $response = $this->actingAs($this->user, 'sanctum')
        ->post('/api/profile', [
            '_method' => 'PATCH',
            'name' => 'Nabila Baru',
            'username' => 'nabila_baru',
            'bio' => 'Pecinta kuliner nusantara.',
            'avatar' => $avatar,
        ], ['Accept' => 'application/json']);

    $response->assertOk()
        ->assertJsonPath('user.name', 'Nabila Baru')
        ->assertJsonPath('user.username', 'nabila_baru')
        ->assertJsonPath('user.bio', 'Pecinta kuliner nusantara.');

    expect($response->json('user.avatar_url'))->not->toBeNull();

    $this->user->refresh();
    expect($this->user->avatar_path)->not->toBeNull();
    Storage::disk('local')->assertExists($this->user->avatar_path);
});

test('profile update validates unique username', function () {
    User::factory()->create(['username' => 'taken_user']);

    $response = $this->actingAs($this->user, 'sanctum')
        ->patchJson('/api/profile', [
            'username' => 'taken_user',
        ]);

    $response->assertUnprocessable()
        ->assertJsonValidationErrors(['username']);
});

test('user avatar endpoint returns image or 404', function () {
    $this->actingAs($this->user, 'sanctum')
        ->get("/api/users/{$this->user->id}/avatar")
        ->assertNotFound();

    $avatar = UploadedFile::fake()->image('profile.png', 100, 100);
    $path = $avatar->store('avatars', 'local');
    $this->user->update(['avatar_path' => $path]);

    $this->actingAs($this->user, 'sanctum')
        ->get("/api/users/{$this->user->id}/avatar")
        ->assertOk();
});

test('user profile includes follower, following, and posts statistics', function () {
    $other = User::factory()->create();
    $follower = User::factory()->create();

    $follower->following()->attach($other->id);
    $this->user->following()->attach($other->id);
    $other->following()->attach($this->user->id);

    FoodLog::factory()->create(['user_id' => $other->id, 'visibility' => 'public']);
    FoodLog::factory()->create(['user_id' => $other->id, 'visibility' => 'private']);

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson("/api/users/{$other->id}");

    $response->assertOk()
        ->assertJsonPath('user.followers_count', 2)
        ->assertJsonPath('user.following_count', 1)
        ->assertJsonPath('user.food_logs_count', 1)
        ->assertJsonPath('user.is_following', true);
});

test('user food logs endpoint hides private posts from other users', function () {
    $other = User::factory()->create();

    FoodLog::factory()->create([
        'user_id' => $other->id,
        'food_name' => 'Public Soto',
        'visibility' => 'public',
    ]);
    FoodLog::factory()->create([
        'user_id' => $other->id,
        'food_name' => 'Private Bakso',
        'visibility' => 'private',
    ]);

    $otherView = $this->actingAs($this->user, 'sanctum')
        ->getJson("/api/users/{$other->id}/food-logs");

    $otherView->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.food_name', 'Public Soto');

    $selfView = $this->actingAs($other, 'sanctum')
        ->getJson("/api/users/{$other->id}/food-logs");

    $selfView->assertOk()
        ->assertJsonCount(2, 'data');
});
