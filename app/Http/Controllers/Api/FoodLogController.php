<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\FoodLog\StoreFoodLogRequest;
use App\Http\Requests\FoodLog\UpdateFoodLogRequest;
use App\Http\Resources\FoodLogResource;
use App\Models\FoodLog;
use App\Services\FoodLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class FoodLogController extends Controller
{
    protected FoodLogService $foodLogService;

    public function photo(FoodLog $foodLog)
    {
        $this->authorize('view', $foodLog);

        abort_unless(
            $foodLog->photo_path &&
            Storage::disk('local')->exists($foodLog->photo_path),
            404
        );

        return Storage::disk('local')->response(
            $foodLog->photo_path
        );
    }

    public function __construct(FoodLogService $foodLogService)
    {
        $this->foodLogService = $foodLogService;
    }

    /**
     * GET /api/food-logs
     * Menampilkan jurnal milik pengguna yang login.
     */
    public function index(Request $request)
    {
        $this->authorize('viewAny', FoodLog::class);

        $logs = FoodLog::where('user_id', $request->user()->id)
            ->with('user:id,name,username,avatar_path,updated_at')
            ->withCount('likes')
            ->latest()
            ->paginate(10);

        return FoodLogResource::collection($logs);
    }

    /**
     * POST /api/food-logs
     * Membuat catatan makanan.
     */
    public function store(StoreFoodLogRequest $request)
    {
        $this->authorize('create', FoodLog::class);

        $log = $this->foodLogService->create(
            $request->user(),
            $request->validated()
        );

        $log->load('user')->loadCount('likes');

        return (new FoodLogResource($log))
            ->additional([
                'message' => 'Catatan kuliner berhasil dibuat',
            ])
            ->response()
            ->setStatusCode(201);
    }

    /**
     * GET /api/food-logs/{foodLog}
     * Menampilkan detail catatan makanan.
     */
    public function show(FoodLog $foodLog)
    {
        $this->authorize('view', $foodLog);

        $foodLog->load('user')->loadCount('likes');

        return new FoodLogResource($foodLog);
    }

    /**
     * PUT/PATCH /api/food-logs/{foodLog}
     * Memperbarui catatan makanan.
     */
    public function update(
        UpdateFoodLogRequest $request,
        FoodLog $foodLog
    ) {
        $this->authorize('update', $foodLog);

        $updatedLog = $this->foodLogService->update(
            $foodLog,
            $request->validated()
        );

        $updatedLog->load('user')->loadCount('likes');

        return (new FoodLogResource($updatedLog))
            ->additional([
                'message' => 'Catatan kuliner berhasil diperbarui',
            ]);
    }

    /**
     * DELETE /api/food-logs/{foodLog}
     * Menghapus catatan makanan.
     */
    public function destroy(FoodLog $foodLog): JsonResponse
    {
        $this->authorize('delete', $foodLog);

        $this->foodLogService->delete($foodLog);

        return response()->json([
            'message' => 'Catatan kuliner berhasil dihapus',
        ]);
    }
}
