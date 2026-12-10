<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FoodLogResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $user = $request->user();
        $likesCount = $this->likes_count ?? ($this->resource->relationLoaded('likes')
            ? $this->likes->count()
            : $this->likes()->count());

        $isLiked = false;
        $isBookmarked = false;
        if ($user) {
            $isLiked = $this->likes()->where('user_id', $user->id)->exists();
            $isBookmarked = $this->bookmarks()->where('user_id', $user->id)->exists();
        }

        return [
            'id' => $this->id,
            'user_id' => $this->user_id,
            'food_name' => $this->food_name,
            'place_name' => $this->place_name,
            'eaten_at' => $this->eaten_at?->format('Y-m-d'),
            'rating' => (float) $this->rating,
            'review' => $this->review,
            'photo_url' => $this->photo_path
                ? url("/api/food-logs/{$this->id}/photo").'?v='.urlencode((string) ($this->updated_at?->timestamp ?? ''))
                : null,
            'visibility' => $this->visibility,
            'likes_count' => (int) $likesCount,
            'is_liked' => $isLiked,
            'is_bookmarked' => $isBookmarked,
            'hashtags' => $this->relationLoaded('hashtags')
                ? $this->hashtags->pluck('display_name')->values()
                : $this->hashtags()->pluck('display_name')->values(),
            'user' => $this->whenLoaded('user', function () {
                return [
                    'id' => $this->user->id,
                    'name' => $this->user->name,
                    'username' => $this->user->username,
                    'avatar_url' => $this->user->avatar_path
                        ? url("/api/users/{$this->user->id}/avatar").'?v='.urlencode((string) ($this->user->updated_at?->timestamp ?? ''))
                        : null,
                ];
            }),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
