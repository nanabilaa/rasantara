<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $viewer = $request->user();
        $isSelf = $viewer && $viewer->id === $this->id;

        $foodLogsCount = $isSelf
            ? ($this->food_logs_count ?? $this->foodLogs()->count())
            : $this->foodLogs()->where('visibility', 'public')->count();

        $followersCount = $this->followers_count ?? $this->followers()->count();
        $followingCount = $this->following_count ?? $this->following()->count();
        $isFollowing = ($viewer && ! $isSelf)
            ? $viewer->following()->where('followed_id', $this->id)->exists()
            : false;

        return [
            'id' => $this->id,
            'name' => $this->name,
            'username' => $this->username,
            'email' => $this->email,
            'bio' => $this->bio,
            'avatar_url' => $this->avatar_path
                ? url("/api/users/{$this->id}/avatar").'?v='.urlencode((string) ($this->updated_at?->timestamp ?? ''))
                : null,
            'food_logs_count' => (int) $foodLogsCount,
            'followers_count' => (int) $followersCount,
            'following_count' => (int) $followingCount,
            'is_following' => $isFollowing,
            'created_at' => $this->created_at,
        ];
    }
}
