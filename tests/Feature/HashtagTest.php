<?php

use App\Models\FoodLog;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

beforeEach(function () {
    $this->user = User::factory()->create();
});

test('creating food log syncs explicit hashtags and review hashtags', function () {
    $response = $this->actingAs($this->user, 'sanctum')
        ->postJson('/api/food-logs', [
            'food_name' => 'Martabak Manis',
            'place_name' => 'Pecenongan',
            'eaten_at' => '2026-12-09',
            'rating' => 5,
            'review' => 'Enak banget buat #DessertLovers',
            'visibility' => 'public',
            'hashtags' => ['StreetFood', 'KulinerIndonesia'],
        ]);

    $response->assertCreated()
        ->assertJsonPath('data.hashtags.0', 'StreetFood')
        ->assertJsonPath('data.hashtags.1', 'KulinerIndonesia')
        ->assertJsonPath('data.hashtags.2', 'DessertLovers');
});

test('hashtags endpoint lists default featured hashtags and counts', function () {
    $this->actingAs($this->user, 'sanctum')
        ->postJson('/api/food-logs', [
            'food_name' => 'Sate Taichan',
            'eaten_at' => '2026-12-09',
            'rating' => 4,
            'visibility' => 'public',
            'hashtags' => ['StreetFood'],
        ])
        ->assertCreated();

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson('/api/hashtags');

    $response->assertOk()
        ->assertJsonFragment(['display_name' => 'StreetFood', 'posts_count' => 1])
        ->assertJsonFragment(['display_name' => 'KulinerIndonesia'])
        ->assertJsonFragment(['display_name' => 'DessertLovers']);
});

test('explore food logs by hashtag returns matching public posts only', function () {
    $other = User::factory()->create();

    $publicStreetFood = FoodLog::factory()->for($other)->create([
        'food_name' => 'Bakso Malang',
        'visibility' => 'public',
    ]);
    $privateStreetFood = FoodLog::factory()->for($other)->create([
        'food_name' => 'Private Bakso',
        'visibility' => 'private',
    ]);

    $this->actingAs($other, 'sanctum')
        ->patchJson("/api/food-logs/{$publicStreetFood->id}", [
            'hashtags' => ['StreetFood'],
        ])
        ->assertOk();

    $this->actingAs($other, 'sanctum')
        ->patchJson("/api/food-logs/{$privateStreetFood->id}", [
            'hashtags' => ['StreetFood'],
        ])
        ->assertOk();

    $response = $this->actingAs($this->user, 'sanctum')
        ->getJson('/api/hashtags/streetfood/food-logs');

    $response->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.food_name', 'Bakso Malang');
});
