<?php

namespace App\Http\Controllers\Api;


use App\Http\Controllers\Controller;
use App\Models\FoodLog;
use App\Services\LikeService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class LikeController extends Controller
{
    public function __construct(
        protected LikeService $likeService
    ) {}

    public function like(
        Request $request,
        FoodLog $foodLog
    ): JsonResponse {
        abort_unless(
            $foodLog->visibility === 'public'
            || $foodLog->user_id === $request->user()->id,
            404
        );

        $created = $this->likeService->like(
            $request->user(),
            $foodLog
        );

        return response()->json([
            'message' => $created
                ? 'Berhasil menyukai jurnal kuliner.'
                : 'Kamu sudah menyukai jurnal ini.',
            'liked' => true,
            'likes_count' => $this->likeService->count($foodLog),
        ]);
    }

    public function unlike(
        Request $request,
        FoodLog $foodLog
    ): JsonResponse {
        abort_unless(
            $foodLog->visibility === 'public'
            || $foodLog->user_id === $request->user()->id,
            404
        );

        $deleted = $this->likeService->unlike(
            $request->user(),
            $foodLog
        );

        return response()->json([
            'message' => $deleted
                ? 'Berhasil membatalkan suka.'
                : 'Kamu belum menyukai jurnal ini.',
            'liked' => false,
            'likes_count' => $this->likeService->count($foodLog),
        ]);
    }
}
