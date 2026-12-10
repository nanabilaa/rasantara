<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Profile\UpdateProfileRequest;
use App\Http\Resources\FoodLogResource;
use App\Http\Resources\UserResource;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Throwable;

class ProfileController extends Controller
{
    /**
     * GET /api/users/{user}
     * Menampilkan profil pengguna beserta statistik.
     */
    public function show(User $user)
    {
        $user->loadCount(['followers', 'following']);

        return response()->json([
            'user' => new UserResource($user),
        ]);
    }

    /**
     * PATCH /api/profile
     * Memperbarui nama, username, bio, dan foto profil pengguna yang login.
     */
    public function update(UpdateProfileRequest $request)
    {
        $user = $request->user();
        $data = $request->validated();

        $avatar = $data['avatar'] ?? null;
        unset($data['avatar']);

        $oldAvatar = $user->avatar_path;
        $newAvatar = null;

        if ($avatar) {
            $newAvatar = $avatar->store('avatars', 'local');
            $data['avatar_path'] = $newAvatar;
        }

        try {
            $user->update($data);

            if ($newAvatar && $oldAvatar) {
                Storage::disk('local')->delete($oldAvatar);
            }
        } catch (Throwable $exception) {
            if ($newAvatar) {
                Storage::disk('local')->delete($newAvatar);
            }

            throw $exception;
        }

        return response()->json([
            'message' => 'Profil berhasil diperbarui.',
            'user' => new UserResource($user->fresh()),
        ]);
    }

    /**
     * GET /api/users/{user}/avatar
     * Menyajikan foto profil pengguna dari disk local.
     */
    public function avatar(User $user)
    {
        abort_unless(
            $user->avatar_path &&
            Storage::disk('local')->exists($user->avatar_path),
            404
        );

        return Storage::disk('local')->response($user->avatar_path);
    }

    /**
     * GET /api/users/{user}/food-logs
     * Menampilkan daftar postingan kuliner milik pengguna.
     */
    public function foodLogs(Request $request, User $user)
    {
        $query = $user->foodLogs()
            ->with('user:id,name,username,avatar_path,updated_at')
            ->withCount('likes')
            ->latest();

        if ($request->user()->id !== $user->id) {
            $query->where('visibility', 'public');
        }

        return FoodLogResource::collection($query->paginate(10));
    }
}
