<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\Response;

class EnsureUserActive
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if ($user && ! $user->isActive()) {
            return response()->json([
                'message' => 'Your account has been suspended.',
            ], 403);
        }

        if ($user && (! $user->last_active_at || $user->last_active_at->lt(now()->subMinutes(5)))) {
            $lastActiveAt = now();
            DB::table('users')->where('id', $user->id)->update(['last_active_at' => $lastActiveAt]);
            $user->setAttribute('last_active_at', $lastActiveAt);
        }

        return $next($request);
    }
}
