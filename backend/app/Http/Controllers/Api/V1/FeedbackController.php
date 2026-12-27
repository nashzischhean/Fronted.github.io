<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Controller;
use App\Models\Feedback;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
class FeedbackController extends Controller {
    public function store(Request $request): JsonResponse {
        $data = $request->validate([
            'category' => ['required', Rule::in(['opinion', 'problem', 'improvement', 'feature'])],
            'message' => ['required', 'string', 'max:5000'],
        ]);
        $feedback = Feedback::create([...$data, 'user_id' => $request->user()->id]);
        return response()->json(['data' => $feedback], 201);
    }
    public function index(Request $request): JsonResponse {
        $data = $request->validate(['status' => ['nullable', Rule::in(['new', 'reviewed', 'resolved'])]]);
        return response()->json(Feedback::with('user:id,name,email,role')->when($data['status'] ?? null, fn ($q, $status) => $q->where('status', $status))->latest()->paginate(20));
    }
    public function update(Request $request, Feedback $feedback): JsonResponse {
        $data = $request->validate([
            'status' => ['required', Rule::in(['new', 'reviewed', 'resolved'])],
            'admin_note' => ['nullable', 'string', 'max:5000'],
        ]);
        $feedback->update($data);
        return response()->json(['data' => $feedback->load('user:id,name,email,role')]);
    }
}
