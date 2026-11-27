<?php

namespace App\Http\Controllers\Api;



use App\Http\Controllers\Controller;
use App\Http\Resources\FollowUserResource;
use App\Models\User;
use App\Services\FollowService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FollowController extends Controller
{
    public function __construct(
        protected FollowService $followService
    ) {}

    public function follow(Request $request, User $user): JsonResponse
    {
        $created = $this->followService->follow(
            $request->user(),
            $user
        );

        return response()->json([
            'message' => $created
                ? 'Berhasil mengikuti pengguna.'
                : 'Kamu sudah mengikuti pengguna ini.',
            'following' => true,
        ]);
    }

    public function unfollow(Request $request, User $user): JsonResponse
    {
        $deleted = $this->followService->unfollow(
            $request->user(),
            $user
        );

        return response()->json([
            'message' => $deleted
                ? 'Berhasil berhenti mengikuti pengguna.'
                : 'Kamu belum mengikuti pengguna ini.',
            'following' => false,
        ]);
    }

    public function followers(User $user)
    {
        $users = $user->followers()->paginate(20);

        return FollowUserResource::collection($users);
    }

    public function following(User $user)
    {
        $users = $user->following()->paginate(20);

        return FollowUserResource::collection($users);
    }
}
