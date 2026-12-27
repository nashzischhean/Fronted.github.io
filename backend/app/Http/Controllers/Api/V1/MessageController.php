<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Application;
use App\Models\AppNotification;
use App\Models\Message;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class MessageController extends Controller
{
    public function conversations(Request $request): JsonResponse
    {
        $authId = $request->user()->id;

        $messages = Message::query()
            ->where(function ($q) use ($authId) {
                $q->where('sender_id', $authId)
                    ->orWhere('receiver_id', $authId);
            })
            ->with([
                'sender:id,name,role,avatar_path',
                'sender.seekerProfile:id,user_id,avatar_path',
                'receiver:id,name,role,avatar_path',
                'receiver.seekerProfile:id,user_id,avatar_path',
            ])
            ->latest()
            ->get();

        $conversations = [];
        foreach ($messages as $message) {
            $partner = $message->sender_id === $authId ? $message->receiver : $message->sender;
            if (! $partner || isset($conversations[$partner->id])) {
                continue;
            }

            $unreadCount = Message::where('sender_id', $partner->id)
                ->where('receiver_id', $authId)
                ->whereNull('read_at')
                ->count();

            $conversations[$partner->id] = [
                'user' => $partner,
                'last_message' => $message->only(['id', 'sender_id', 'receiver_id', 'body', 'read_at', 'created_at']),
                'unread_count' => $unreadCount,
            ];
        }

        $emptyPartners = DB::table('conversations')
            ->where('user_one_id', $authId)->orWhere('user_two_id', $authId)->get();
        foreach ($emptyPartners as $conversation) {
            $partnerId = $conversation->user_one_id == $authId
                ? $conversation->user_two_id : $conversation->user_one_id;
            if (! isset($conversations[$partnerId])) {
                $partner = User::with('seekerProfile:id,user_id,avatar_path')
                    ->find($partnerId, ['id', 'name', 'role', 'avatar_path']);
                if ($partner) {
                    $conversations[$partnerId] = ['user' => $partner, 'last_message' => null, 'unread_count' => 0];
                }
            }
        }

        return response()->json(['data' => array_values($conversations)]);
    }

    public function startConversation(Request $request): JsonResponse
    {
        $validated = $request->validate(['application_id' => ['required', 'integer', 'exists:applications,id']]);
        $application = Application::with('job.company', 'user')->findOrFail($validated['application_id']);
        abort_unless($request->user()->role === 'employer' && $application->job?->company?->user_id === $request->user()->id, 403);
        $applicant = $application->user;
        abort_if(! $applicant || ! $applicant->isActive() || $applicant->id === $request->user()->id, 422);
        $ids = [$request->user()->id, $applicant->id];
        sort($ids);
        DB::table('conversations')->insertOrIgnore([
            'user_one_id' => $ids[0], 'user_two_id' => $ids[1],
            'created_at' => now(), 'updated_at' => now(),
        ]);
        $partner = User::with('seekerProfile:id,user_id,avatar_path')
            ->findOrFail($applicant->id, ['id', 'name', 'role', 'avatar_path']);

        return response()->json(['data' => ['user' => $partner, 'last_message' => null, 'unread_count' => 0]]);
    }

    public function thread(Request $request, User $user): JsonResponse
    {
        $authId = $request->user()->id;

        Message::where('sender_id', $user->id)
            ->where('receiver_id', $authId)
            ->whereNull('read_at')
            ->update(['read_at' => now()]);

        $messages = Message::query()
            ->where(function ($outer) use ($authId, $user) {
                $outer->where(function ($q) use ($authId, $user) {
                    $q->where('sender_id', $authId)->where('receiver_id', $user->id);
                })->orWhere(function ($q) use ($authId, $user) {
                    $q->where('sender_id', $user->id)->where('receiver_id', $authId);
                });
            })
            ->orderBy('created_at')
            ->get();

        return response()->json([
            'partner' => [
                ...$user->only(['id', 'name', 'role']),
                'avatar_url' => $user->avatar_url,
            ],
            'data' => $messages,
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'receiver_id' => ['required', 'integer', 'exists:users,id'],
            'application_id' => ['nullable', 'integer', 'exists:applications,id'],
            'body' => ['required', 'string', 'max:2000'],
        ]);

        $sender = $request->user();
        $receiverId = (int) $validated['receiver_id'];
        if ($receiverId === $sender->id) {
            return response()->json(['message' => 'Cannot send a message to yourself.'], 422);
        }

        $receiver = User::findOrFail($receiverId);
        if (! $receiver->isActive()) {
            return response()->json(['message' => 'Cannot send a message to a suspended user.'], 422);
        }

        if (! empty($validated['application_id'])) {
            $application = Application::with('job.company')->findOrFail($validated['application_id']);
            $participants = [$application->user_id, $application->job?->company?->user_id];
            if (! in_array($sender->id, $participants, true) || ! in_array($receiver->id, $participants, true)) {
                return response()->json([
                    'message' => 'You are not authorized to link this application to the message.',
                ], 403);
            }
        }

        $message = DB::transaction(function () use ($sender, $validated) {
            $message = Message::create([
                'sender_id' => $sender->id,
                'receiver_id' => $validated['receiver_id'],
                'application_id' => $validated['application_id'] ?? null,
                'body' => $validated['body'],
            ]);

            AppNotification::create([
                'user_id' => $validated['receiver_id'],
                'type' => 'new_message',
                'title' => 'New Message',
                'body' => "{$sender->name} sent you a message.",
                'data' => ['sender_id' => $sender->id, 'message_id' => $message->id],
            ]);

            return $message;
        });

        return response()->json(['data' => $message], 201);
    }
}
