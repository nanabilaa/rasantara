<?php

namespace App\Http\Resources;

use App\Models\FoodLog;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

class FoodLogResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'food_name' => $this->food_name,
            'place_name' => $this->place_name,
            'eaten_at' => $this->eaten_at?->format('Y-m-d'),
            'rating' => (float) $this->rating,
            'review' => $this->review,
            'photo_url' => $this->photo_path
    ? url("/api/food-logs/{$this->id}/photo")
    : null,
            'visibility' => $this->visibility,
            'user' => $this->whenLoaded('user', function () {
                return [
                    'id' => $this->user->id,
                    'name' => $this->user->name,
                    'username' => $this->user->username,
                ];
            }),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
        test('owner can access private food log photo', function () {
            Storage::fake('local');

            $path = 'food-logs/private.jpg';

            Storage::disk('local')->put($path, 'fake-image-content');

            $log = FoodLog::factory()
                ->for($this->user)
                ->create([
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

            $log = FoodLog::factory()
                ->for($owner)
                ->create([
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

            $log = FoodLog::factory()
                ->for($owner)
                ->create([
                    'visibility' => 'private',
                    'photo_path' => $path,
                ]);

            $this->actingAs($this->user, 'sanctum')
                ->get("/api/food-logs/{$log->id}/photo")
                ->assertForbidden();
        });
    }
}
