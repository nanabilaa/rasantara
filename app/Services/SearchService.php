<?php

namespace App\Services;

use App\Models\FoodLog;
use App\Models\User;

class SearchService
{
    // Search users by name or username
    public function searchUsers(string $keyword, ?User $viewer = null)
    {
        $followingIds = $viewer
            ? $viewer->following()->pluck('users.id')->flip()
            : collect();

        $paginator = User::query()
            ->where(function ($query) use ($keyword) {
                $query->where('name', 'like', "%{$keyword}%")
                    ->orWhere('username', 'like', "%{$keyword}%");
            })
            ->select('id', 'name', 'username', 'bio', 'avatar_path', 'updated_at')
            ->latest()
            ->paginate(10);

        $paginator->through(function (User $user) use ($followingIds) {
            return [
                'id' => $user->id,
                'name' => $user->name,
                'username' => $user->username,
                'bio' => $user->bio,
                'avatar_url' => $user->avatar_path
                    ? url("/api/users/{$user->id}/avatar").'?v='.urlencode((string) ($user->updated_at?->timestamp ?? ''))
                    : null,
                'is_following' => $followingIds->has($user->id),
            ];
        });

        return $paginator;
    }

    // Search public food logs
    public function searchFoodLogs(string $keyword)
    {
        return FoodLog::query()
            ->where('visibility', 'public')
            ->where(function ($query) use ($keyword) {
                $query->where('food_name', 'like', "%{$keyword}%")
                    ->orWhere('place_name', 'like', "%{$keyword}%");
            })
            ->with('user:id,name,username,avatar_path,updated_at')
            ->withCount('likes')
            ->withCount('comments')
            ->latest()
            ->paginate(10);
    }
}
