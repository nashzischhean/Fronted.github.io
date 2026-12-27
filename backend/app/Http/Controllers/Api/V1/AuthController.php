<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Models\Company;
use App\Models\JobSeekerProfile;
use App\Models\User;
use Illuminate\Auth\Events\PasswordReset;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    public function register(RegisterRequest $request): JsonResponse
    {
        $data = $request->validated();

        $user = DB::transaction(function () use ($data): User {
            $user = User::create([
                'name' => $data['name'],
                'email' => $data['email'],
                'password' => $data['password'],
                'role' => $data['role'],
                'status' => User::STATUS_ACTIVE,
            ]);

            if ($user->isJobSeeker()) {
                JobSeekerProfile::create([
                    'user_id' => $user->id,
                    'phone' => $data['phone'] ?? null,
                ]);
            } elseif ($user->isEmployer()) {
                Company::create([
                    'user_id' => $user->id,
                    'name' => ($data['company_name'] ?? null) ?: ($user->name.' Company'),
                ]);
            }

            return $user;
        });

        $token = $user->createToken('mobile')->plainTextToken;

        return response()->json([
            'token' => $token,
            'user' => $this->loadUserRelations($user),
        ], 201);
    }

    public function login(LoginRequest $request): JsonResponse
    {
        $data = $request->validated();

        $user = User::where('email', $data['email'])->first();

        if (! $user || ! Hash::check($data['password'], $user->password)) {
            return response()->json([
                'message' => 'Invalid email or password.',
            ], 401);
        }

        if (! $user->isActive()) {
            return response()->json([
                'message' => 'Your account has been suspended.',
            ], 403);
        }

        $tokenName = $data['device_name'] ?? 'mobile';
        $token = $user->createToken($tokenName)->plainTextToken;

        return response()->json([
            'token' => $token,
            'user' => $this->loadUserRelations($user),
        ]);
    }

    public function forgotPassword(Request $request): JsonResponse
    {
        $credentials = $request->validate([
            'email' => ['required', 'string', 'email', 'max:255'],
        ]);

        // Check the local inbox before creating a token, regardless of the address.
        $testInbox = app()->environment('local') && config('mail.default') === 'mailpit';
        if ($testInbox && ! $this->testInboxReady()) {
            return response()->json([
                'message' => 'Double-click "Start JobConnect inbox.cmd" on your PC, then try again.',
            ], 503);
        }

        // Respond identically for unknown addresses and recently issued codes.
        Password::sendResetLink($credentials);

        return response()->json([
            'message' => 'If an account exists, a reset code will be sent to that email.',
            ...($testInbox ? ['delivery' => 'mailpit'] : []),
        ]);
    }

    private function testInboxReady(): bool
    {
        try {
            return Http::withoutRedirecting()->timeout(2)->get('http://127.0.0.1:8025/readyz')->ok();
        } catch (ConnectionException) {
            return false;
        }
    }

    public function resetPassword(Request $request): JsonResponse
    {
        $credentials = $request->validate([
            'email' => ['required', 'string', 'email', 'max:255'],
            'token' => ['required', 'string', 'max:255'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        $status = DB::transaction(function () use ($credentials) {
            // Serialize simultaneous attempts to redeem the same code.
            User::where('email', $credentials['email'])->lockForUpdate()->first();

            return Password::reset($credentials, function (User $user, string $password) {
                $user->password = $password;
                $user->setRememberToken(Str::random(60));
                $user->save();
                $user->tokens()->delete();
                event(new PasswordReset($user));
            });
        });

        if ($status !== Password::PASSWORD_RESET) {
            return response()->json(['message' => 'The reset code is invalid or expired.'], 422);
        }

        return response()->json(['message' => 'Password reset successfully.']);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json([
            'message' => 'Logged out successfully.',
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json([
            'user' => $this->loadUserRelations($request->user()),
        ]);
    }

    private function loadUserRelations(User $user): User
    {
        return match ($user->role) {
            User::ROLE_JOB_SEEKER => $user->load('seekerProfile'),
            User::ROLE_EMPLOYER => $user->load('company'),
            default => $user,
        };
    }
}
