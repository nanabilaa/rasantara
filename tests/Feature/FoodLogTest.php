
<?php

use App\Models\FoodLog;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Database\Eloquent\Relations\HasMany;
uses(RefreshDatabase::class);

beforeEach(function () {
    Storage::fake('local');

    $this->user = User::factory()->create();
});

test('user can create food log', function () {
    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson('/api/food-logs', [
            'food_name' => 'Gudeg',
            'place_name' => 'Yogyakarta',
            'eaten_at' => '2026-11-26',
            'rating' => 4.5,
            'review' => 'Sangat enak',
            'visibility' => 'public',
        ]);

    $response->assertCreated();

    $this->assertDatabaseHas('food_logs', [
        'user_id' => $this->user->id,
        'food_name' => 'Gudeg',
        'eaten_at' => '2026-11-26',
    ]);
});

test('food log creation validates required fields', function () {
    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson('/api/food-logs', []);

    $response->assertUnprocessable()
        ->assertJsonValidationErrors([
            'food_name',
            'eaten_at',
            'rating',
            'visibility',
        ]);
});

test('user can view own food logs', function () {
    $log = FoodLog::factory()
        ->for($this->user)
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson('/api/food-logs');

    $response->assertOk()
        ->assertJsonFragment([
            'id' => $log->id,
        ]);
});

test('user can view public food log from another user', function () {
    $owner = User::factory()->create();

    $log = FoodLog::factory()
        ->for($owner)
        ->public()
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson("/api/food-logs/{$log->id}");

    $response->assertOk()
        ->assertJsonPath('data.id', $log->id);
});

test('user cannot view private food log from another user', function () {
    $owner = User::factory()->create();

    $log = FoodLog::factory()
        ->for($owner)
        ->private()
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson("/api/food-logs/{$log->id}");

    $response->assertForbidden();
});

test('user cannot update another users food log', function () {
    $owner = User::factory()->create();

    $log = FoodLog::factory()
        ->for($owner)
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->putJson("/api/food-logs/{$log->id}", [
            'food_name' => 'Changed Food',
        ]);

    $response->assertForbidden();
});

test('user cannot delete another users food log', function () {
    $owner = User::factory()->create();

    $log = FoodLog::factory()
        ->for($owner)
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->deleteJson("/api/food-logs/{$log->id}");

    $response->assertForbidden();

    $this->assertDatabaseHas('food_logs', [
        'id' => $log->id,
    ]);
});

test('user can update own food log', function () {
    $log = FoodLog::factory()
        ->for($this->user)
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->putJson("/api/food-logs/{$log->id}", [
            'food_name' => 'Gudeg Spesial',
        ]);

    $response->assertOk();

    $this->assertDatabaseHas('food_logs', [
        'id' => $log->id,
        'food_name' => 'Gudeg Spesial',
    ]);
});

test('user can delete own food log', function () {
    $log = FoodLog::factory()
        ->for($this->user)
        ->create();

    $response = $this->actingAs($this->user, 'sanctum')
        ->deleteJson("/api/food-logs/{$log->id}");

    $response->assertOk();

    $this->assertDatabaseMissing('food_logs', [
        'id' => $log->id,
    ]);
});

test('user can upload photo when creating food log', function () {
    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson('/api/food-logs', [
            'food_name' => 'Rawon',
            'eaten_at' => '2026-11-26',
            'rating' => 5,
            'visibility' => 'public',
            'photo' => UploadedFile::fake()->image('rawon.jpg'),
        ]);

    $response->assertCreated();

    $log = FoodLog::where('food_name', 'Rawon')->firstOrFail();

Storage::disk('local')->assertExists($log->photo_path);});
test('owner can access private food log photo', function () {
    Storage::fake('local');

    $path = 'food-logs/private.jpg';
    Storage::disk('local')->put($path, 'fake-image-content');

    $log = FoodLog::factory()->for($this->user)->create([
        'visibility' => 'private',
        'photo_path' => $path,
    ]);

    $this->actingAs($this->user, 'sanctum')
        ->get("/api/food-logs/{$log->id}/photo")
        ->assertOk();
});

test('other user can access public food log photo', function () {
    Storage::fake('local');

    $owner = User::factory()->create();
    $path = 'food-logs/public.jpg';
    Storage::disk('local')->put($path, 'fake-image-content');

    $log = FoodLog::factory()->for($owner)->create([
        'visibility' => 'public',
        'photo_path' => $path,
    ]);

    $this->actingAs($this->user, 'sanctum')
        ->get("/api/food-logs/{$log->id}/photo")
        ->assertOk();
});

test('other user cannot access private food log photo', function () {
    Storage::fake('local');

    $owner = User::factory()->create();
    $path = 'food-logs/private.jpg';
    Storage::disk('local')->put($path, 'fake-image-content');

    $log = FoodLog::factory()->for($owner)->create([
        'visibility' => 'private',
        'photo_path' => $path,
    ]);

    $this->actingAs($this->user, 'sanctum')
        ->get("/api/food-logs/{$log->id}/photo")
        ->assertForbidden();
});
