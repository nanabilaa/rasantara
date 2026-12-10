<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\SearchService;
use Illuminate\Http\Request;

class SearchController extends Controller
{
    public function __construct(
        protected SearchService $searchService
    ) {}

    // GET /api/search/users?q=nabila
    public function users(Request $request)
    {
        $validated = $request->validate([
            'q' => 'required|string|min:2|max:100',
        ]);

        return response()->json([
            'message' => 'Pencarian pengguna berhasil.',
            'data' => $this->searchService->searchUsers(
                $validated['q'],
                $request->user()
            ),
        ]);
    }

    // GET /api/search/food-logs?q=soto
    public function foodLogs(Request $request)
    {
        $validated = $request->validate([
            'q' => 'required|string|min:2|max:100',
        ]);

        return response()->json([
            'message' => 'Pencarian jurnal kuliner berhasil.',
            'data' => $this->searchService->searchFoodLogs(
                $validated['q']
            ),
        ]);
    }
}
