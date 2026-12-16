// File: backend/src/main/java/com/peaksneaker/controller/AuthController.java
package com.peaksneaker.controller;

import com.peaksneaker.dto.request.LoginRequest;
import com.peaksneaker.dto.request.RegisterRequest;
import com.peaksneaker.dto.response.ApiResponse;
import com.peaksneaker.dto.response.LoginResponse;
import com.peaksneaker.dto.response.UserResponse;
import com.peaksneaker.security.UserDetailsImpl;
import com.peaksneaker.service.AuthService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/v1/auth")
@RequiredArgsConstructor
public class AuthController {

    private final AuthService authService;

    // SD-01.2. POST /api/v1/auth/register
    @PostMapping("/register")
    public ResponseEntity<ApiResponse<Void>> register(@Valid @RequestBody RegisterRequest request) {
        // SD-01.3. register(request)
        authService.register(request);
        // SD-01.20. 201 Created
        return ResponseEntity.ok(ApiResponse.success("Đăng ký tài khoản thành công!", null));
    }

    // SD-02.2. POST /api/v1/auth/login
    @PostMapping("/login")
    public ResponseEntity<ApiResponse<LoginResponse>> login(@Valid @RequestBody LoginRequest request) {
        // SD-02.3. login(request)
        LoginResponse response = authService.login(request);
        // SD-02.15. 200 LoginResponse
        return ResponseEntity.ok(ApiResponse.success("Đăng nhập thành công!", response));
    }

    @GetMapping("/me")
    @PreAuthorize("isAuthenticated()")
    public ResponseEntity<ApiResponse<UserResponse>> getMe(@AuthenticationPrincipal UserDetailsImpl userDetails) {
        if (userDetails == null) {
            throw new IllegalArgumentException("Người dùng chưa được xác thực.");
        }
        UserResponse response = authService.getMe(userDetails.getId());
        return ResponseEntity.ok(ApiResponse.success("Lấy thông tin tài khoản thành công!", response));
    }

    // SD-02.18. POST /api/v1/auth/google
    @PostMapping("/google")
    public ResponseEntity<ApiResponse<LoginResponse>> loginWithGoogle(@Valid @RequestBody com.peaksneaker.dto.request.GoogleLoginRequest request) {
        // SD-02.19. loginWithGoogle(request)
        LoginResponse response = authService.loginWithGoogle(request.getToken());
        // SD-02.35. 200 LoginResponse
        return ResponseEntity.ok(ApiResponse.success("Đăng nhập bằng Google thành công!", response));
    }
    // SD-03.2. PUT /api/v1/auth/me
    @PutMapping("/me")
    @PreAuthorize("isAuthenticated()")
    public ResponseEntity<ApiResponse<UserResponse>> updateMe(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @Valid @RequestBody com.peaksneaker.dto.request.UpdateUserRequest request) {
        if (userDetails == null) {
            throw new IllegalArgumentException("Người dùng chưa được xác thực.");
        }
        // SD-03.3. updateMe(userId, request)
        UserResponse response = authService.updateMe(userDetails.getId(), request);
        // SD-03.11. 200 UserResponse
        return ResponseEntity.ok(ApiResponse.success("Cập nhật thông tin thành công!", response));
    }

    // SD-03.14. POST /api/v1/auth/avatar
    @PostMapping("/avatar")
    @PreAuthorize("isAuthenticated()")
    public ResponseEntity<ApiResponse<UserResponse>> updateAvatar(
            @AuthenticationPrincipal UserDetailsImpl userDetails,
            @RequestParam("file") MultipartFile file) {
        if (userDetails == null) {
            throw new IllegalArgumentException("Người dùng chưa được xác thực.");
        }
        // SD-03.15. updateAvatar(userId, file)
        UserResponse response = authService.updateAvatar(userDetails.getId(), file);
        // SD-03.25. 200 UserResponse
        return ResponseEntity.ok(ApiResponse.success("Cập nhật ảnh đại diện thành công!", response));
    }
    // SD-03.28. POST /api/v1/auth/password
    @PostMapping("/password")
    @PreAuthorize("isAuthenticated()")
    public ResponseEntity<ApiResponse<Void>> changePassword(
            @Valid @RequestBody com.peaksneaker.dto.request.ChangePasswordRequest request,
            @AuthenticationPrincipal UserDetailsImpl userDetails) {
        if (userDetails == null) {
            throw new IllegalArgumentException("Người dùng chưa được xác thực.");
        }
        // SD-03.29. changePassword(userId, request)
        authService.changePassword(userDetails.getId(), request);
        // SD-03.43. 200 OK
        return ResponseEntity.ok(ApiResponse.success("Cập nhật mật khẩu thành công!", null));
    }

    // SD-01.23. POST /api/v1/auth/verify-otp
    @PostMapping("/verify-otp")
    public ResponseEntity<ApiResponse<Void>> verifyOtp(@Valid @RequestBody com.peaksneaker.dto.request.VerifyOtpRequest request) {
        // SD-01.24. verifyOtp(request)
        authService.verifyOtp(request);
        // SD-01.38. 200 OK
        return ResponseEntity.ok(ApiResponse.success("Xác thực tài khoản thành công! Bạn có thể đăng nhập ngay bây giờ.", null));
    }

    // SD-01.44. POST /api/v1/auth/resend-otp
    @PostMapping("/resend-otp")
    public ResponseEntity<ApiResponse<Void>> resendOtp(@RequestParam String email) {
        // SD-01.45. resendOtp(email)
        authService.resendOtp(email);
        // SD-01.48. 200 OK
        return ResponseEntity.ok(ApiResponse.success("Mã OTP mới đã được gửi vào email của bạn.", null));
    }

    // SD-02.38. POST /api/v1/auth/forgot-password
    @PostMapping("/forgot-password")
    public ResponseEntity<ApiResponse<Void>> forgotPassword(@Valid @RequestBody com.peaksneaker.dto.request.ForgotPasswordRequest request) {
        // SD-02.39. forgotPassword(request)
        authService.forgotPassword(request);
        // SD-02.48. 200 OK
        return ResponseEntity.ok(ApiResponse.success("Mã khôi phục mật khẩu đã được gửi đến email của bạn.", null));
    }

    // SD-02.51. POST /api/v1/auth/reset-password
    @PostMapping("/reset-password")
    public ResponseEntity<ApiResponse<Void>> resetPassword(@Valid @RequestBody com.peaksneaker.dto.request.ResetPasswordRequest request) {
        // SD-02.52. resetPassword(request)
        authService.resetPassword(request);
        // SD-02.60. 200 OK
        return ResponseEntity.ok(ApiResponse.success("Đặt lại mật khẩu thành công! Vui lòng đăng nhập với mật khẩu mới.", null));
    }
}
